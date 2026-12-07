#!/bin/sh
# probe-same-pin-rebuild.sh - T-231 (Arch, makepkg): does a rebuild at the same pkgver,
# with a patch added and without -C, fail in prepare() because a patch that creates a
# file finds it still there?  The PKGBUILD's prepare() applies its patches with
# `patch -Np1`; makepkg without -C extracts the tarball over the patched tree, which
# restores the files the tarball holds but leaves a file a patch created (0023 creates
# one); `patch -N` then skips that patch as applied and exits 1.
#
#   sh packaging/clangd-index-nav/probe-same-pin-rebuild.sh [PARENT]
#
# A stub package in a fresh directory under PARENT (default ${TMPDIR:-/tmp}): a tarball
# with one file, a patch that changes it, a patch that creates a file; prepare() as the
# real PKGBUILD's.  Run 1: `makepkg -o` (extract and prepare, no build).  Run 2: a third
# patch and pkgrel 2, `makepkg -o` again without -C.  Run 3: the same with -C (a clean
# src/), the control.  Needs makepkg, bsdtar and patch (Arch); writes only in its
# directory, which stays, named at the end with its size.
set -u
for tool in makepkg bsdtar patch; do
    command -v "$tool" >/dev/null 2>&1 || { echo "probe: $tool not found (Arch only)" >&2; exit 2; }
done
parent=${1:-${TMPDIR:-/tmp}}
run=$(mktemp -d "${parent%/}/t231.XXXXXX") || exit 1
cd "$run" || exit 1
echo "== T-231 probe in $run"

mkdir stubprobe-1.0.src || exit 1
echo one > stubprobe-1.0.src/a.txt
bsdtar -czf stubprobe-1.0.src.tar.gz stubprobe-1.0.src || exit 1
mv stubprobe-1.0.src stubprobe-1.0.src.made || exit 1

cat > 0001-change-a.patch <<'EOF'
--- a/a.txt
+++ b/a.txt
@@ -1 +1 @@
-one
+two
EOF
cat > 0002-create-b.patch <<'EOF'
diff --git a/b.txt b/b.txt
new file mode 100644
--- /dev/null
+++ b/b.txt
@@ -0,0 +1 @@
+created
EOF
cat > 0003-change-a-again.patch <<'EOF'
--- a/a.txt
+++ b/a.txt
@@ -1 +1 @@
-two
+three
EOF

pkgbuild() {  # pkgrel, then the patch files
    rel=$1; shift
    {
        echo 'pkgname=stubprobe'
        echo 'pkgver=1.0'
        echo "pkgrel=$rel"
        echo 'arch=(any)'
        printf 'source=("$pkgname-$pkgver.src.tar.gz"'
        for p in "$@"; do printf ' %s' "$p"; done
        echo ')'
        printf 'sha256sums=(SKIP'
        for p in "$@"; do printf ' SKIP'; done
        echo ')'
        cat <<'EOF'
prepare() {
  cd $pkgname-$pkgver.src
  for patch in "$srcdir"/[0-9][0-9][0-9][0-9]-*.patch; do
    patch -Np1 -i "$patch"
  done
}
package() {
  :
}
EOF
    } > PKGBUILD
}

attempt() {  # label, then makepkg's flags
    label=$1; shift
    makepkg -o "$@" </dev/null > "makepkg-$label.log" 2>&1
    status=$?
    echo "T-231 $label: makepkg -o $* exit $status"
    grep -iE 'previously applied|skipping patch|already exists|error|failed' "makepkg-$label.log" \
        | sed 's/^/    /' | head -6
    return "$status"
}

pkgbuild 1 0001-change-a.patch 0002-create-b.patch
attempt run1-fresh
first=$?
pkgbuild 2 0001-change-a.patch 0002-create-b.patch 0003-change-a-again.patch
attempt run2-pkgrel2-keep-src
second=$?
attempt run3-pkgrel2-clean -C
third=$?

if [ "$first" -ne 0 ]; then
    echo "T-231 UNCLEAR: the fresh run failed (makepkg-run1-fresh.log)"
elif [ "$second" -ne 0 ] && [ "$third" -eq 0 ]; then
    echo "T-231 REPRODUCED: without -C prepare() fails, with -C it passes"
elif [ "$second" -eq 0 ]; then
    echo "T-231 REFUTED: the rebuild without -C passes"
else
    echo "T-231 UNCLEAR: the clean rebuild failed too (makepkg-run3-pkgrel2-clean.log)"
fi
echo "== run directory: $run ($(du -sk "$run" | cut -f1) KB)"
