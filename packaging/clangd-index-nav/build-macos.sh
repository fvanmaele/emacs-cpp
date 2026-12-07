#!/bin/bash
# build-macos.sh - the patched clangd of this directory, built on macOS (D-052, T-023).
#
#   packaging/clangd-index-nav/build-macos.sh [--prefix DIR] [--tarball FILE]
#                                             [--workdir DIR] [--dry-run]
#
# The PKGBUILD next to this file is Arch-only (makepkg). This script builds the same
# release with the same patches: version, tarball checksum, patches and their
# checksums are read from the PKGBUILD, the one pin of both machines (D-207). Self-
# contained, as the PKGBUILD: LLVM, clang and clang-tools-extra are compiled from the
# release sources. Tools: cmake and ninja from MacPorts (D-053), the
# compiler from the Xcode Command Line Tools.
#
# --prefix DIR    install clangd and its builtin headers here (default src/install
#                 next to this file, for the checks; make clangd-install copies it to
#                 /opt/clangd-index-nav, D-240)
# --tarball FILE  use this llvm-project tarball instead of downloading it
# --workdir DIR   sources and build tree (default src/ next to this file, git-ignored)
# --dry-run       list what the build would remove of other LLVM versions, then stop
#
# Downloads the release tarball from github.com unless --tarball names one (D-052).
# The tarball and each patch are checked against the PKGBUILD's sha256sums;
# a wrong checksum, a patch that does not apply or a missing tool stops the script
# with the reason. A rerun with the same sources keeps the build tree and resumes.
# The trees and tarballs of other LLVM versions are removed once the sources check, and
# src/build-tests when it was configured from one of those trees (T-170).
# Afterwards `make clangd-install' copies the build to /opt/clangd-index-nav (D-240).
set -eu
export LC_ALL=C

here=$(cd "$(dirname "$0")" && pwd)
prefix=$here/src/install
tarball=
workdir=$here/src
dry_run=

die() { printf 'build-macos: %s\n' "$*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }

while [ $# -gt 0 ]; do
    case $1 in
        --prefix) [ $# -ge 2 ] || die "--prefix needs a directory"; prefix=$2; shift 2 ;;
        --tarball) [ $# -ge 2 ] || die "--tarball needs a file"; tarball=$2; shift 2 ;;
        --workdir) [ $# -ge 2 ] || die "--workdir needs a directory"; workdir=$2; shift 2 ;;
        --dry-run) dry_run=1; shift ;;
        -h|--help) sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
done

# Release, patches and their checksums: the PKGBUILD is the one source (D-207). Its
# first source is the release tarball.
# shellcheck source=/dev/null
. "$here/PKGBUILD"
[ "${#source[@]}" -eq "${#sha256sums[@]}" ] \
    || die "PKGBUILD lists ${#source[@]} sources but ${#sha256sums[@]} checksums"
case ${source[0]} in
    */llvm-project-$pkgver.src.tar.xz) ;;
    *) die "PKGBUILD's first source is not llvm-project-$pkgver.src.tar.xz: ${source[0]}" ;;
esac
version=$pkgver
tarball_sha256=${sha256sums[0]}
name=llvm-project-$version.src
url=https://github.com/llvm/llvm-project/releases/download/llvmorg-$version/$name.tar.xz
sums=("${sha256sums[@]}")

# The trees and tarballs of other LLVM versions, one path a line: a pin change leaves
# them, 2.8 GB each (T-170). And the ClangdTests build when its CMake cache names one
# of those trees: it cannot build any more.
others() {
    for old in "$workdir"/llvm-project-*.src "$here"/llvm-project-*.src.tar.xz; do
        [ -e "$old" ] || continue
        case $old in
            "$workdir/$name"|"$here/$name.tar.xz") ;;
            *) printf '%s\n' "$old" ;;
        esac
    done
    cache=$workdir/build-tests/CMakeCache.txt
    if [ -f "$cache" ]; then
        tests_tree=$(sed -n 's/^CMAKE_HOME_DIRECTORY:INTERNAL=//p' "$cache")
        case $tests_tree in
            ""|"$workdir/$name"/*) ;;
            "$workdir"/llvm-project-*.src/*) printf '%s\n' "$workdir/build-tests" ;;
        esac
    fi
}

if [ -n "$dry_run" ]; then
    others | sed 's/^/build-macos: would remove /'
    exit 0
fi

[ "$(uname -s)" = Darwin ] || die "macOS only; on Arch Linux run makepkg -si here (D-027)"

need() {  # tool, how to get it
    command -v "$1" >/dev/null 2>&1 || die "$1 not found; $2"
}
need cmake "sudo port install cmake"
need ninja "sudo port install ninja"
need c++ "xcode-select --install"
need patch "xcode-select --install"
need shasum "it ships with macOS"
need tar "it ships with macOS"
[ -n "$tarball" ] || need curl "it ships with macOS"


check_sum() {  # file, expected sha256, who says so
    actual=$(shasum -a 256 "$1" | cut -d' ' -f1)
    [ "$actual" = "$2" ] || die "$1: sha256 is $actual, $3 says $2"
}

step "Sources ($name, ${#source[@]} files)"
if [ -n "$tarball" ]; then
    [ -f "$tarball" ] || die "--tarball $tarball: no such file"
    archive=$tarball
else
    archive=$here/$name.tar.xz
    if [ ! -f "$archive" ]; then
        echo "downloading $url"
        curl -fL --retry 2 -o "$archive.part" "$url" || die "download failed: $url"
        mv "$archive.part" "$archive"
    fi
fi
check_sum "$archive" "$tarball_sha256" "the PKGBUILD"
patches=()
i=1
while [ "$i" -lt "${#source[@]}" ]; do
    patch_file=$here/${source[$i]}
    [ -f "$patch_file" ] || die "patch ${source[$i]} listed in the PKGBUILD is missing"
    check_sum "$patch_file" "${sha256sums[$i]}" "the PKGBUILD"
    patches+=("$patch_file")
    i=$((i + 1))
done
for patch_file in "$here"/[0-9][0-9][0-9][0-9]-*.patch; do
    case " ${source[*]} " in
        *" $(basename "$patch_file") "*) ;;
        *) die "$(basename "$patch_file") is not listed in the PKGBUILD" ;;
    esac
done
echo "checksums match"

step "Other LLVM versions"
removed=0
while IFS= read -r old; do
    [ -n "$old" ] || continue
    echo "removing $old"
    rm -rf "$old"
    removed=$((removed + 1))
done <<EOF
$(others)
EOF
[ "$removed" -gt 0 ] || echo "none"

# The extracted, patched tree is kept while the sources are unchanged, so a rerun
# resumes the build instead of compiling everything again.
tree=$workdir/$name
build=$workdir/build
stamp=$workdir/.prepared
step "Patched tree in $tree"
if [ -f "$stamp" ] && [ -d "$tree" ] && [ "$(cat "$stamp")" = "${sums[*]}" ]; then
    echo "unchanged since the last run, kept"
else
    rm -rf "$tree" "$build" "$stamp"
    mkdir -p "$workdir"
    tar -xf "$archive" -C "$workdir"
    for patch_file in "${patches[@]}"; do
        echo "applying $(basename "$patch_file")"
        patch -d "$tree" -Np1 --quiet -i "$patch_file" \
            || die "$(basename "$patch_file") does not apply to $name"
    done
    printf '%s\n' "${sums[*]}" > "$stamp"
fi

step "Configure ($build)"
cmake -S "$tree/llvm" -B "$build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DLLVM_ENABLE_PROJECTS="clang;clang-tools-extra" \
    -DLLVM_TARGETS_TO_BUILD=host \
    -DLLVM_INCLUDE_TESTS=OFF \
    -DLLVM_INCLUDE_BENCHMARKS=OFF \
    -DLLVM_INCLUDE_DOCS=OFF \
    -DCLANG_INCLUDE_TESTS=OFF \
    -DCLANG_INCLUDE_DOCS=OFF \
    -DCLANGD_ENABLE_REMOTE=OFF \
    -DLLVM_APPEND_VC_REV=OFF  # else the version names the enclosing git repository

step "Build clangd, clangd-indexer (D-133) and the builtin headers"
cmake --build "$build" --target clangd clangd-indexer clang-resource-headers

step "Check the patched flags"
for flag in --navigation-from-index --header-flags-from-index; do
    "$build/bin/clangd" --help-hidden | grep -q -- "$flag" \
        || die "the built clangd lacks $flag; are the patches applied?"
done
echo "both flags present"

# clangd finds its builtin headers (stddef.h, ...) in ../lib/clang next to itself.
step "Install to $prefix"
mkdir -p "$prefix/bin" "$prefix/lib"
install -m 755 "$build/bin/clangd" "$prefix/bin/clangd"
install -m 755 "$build/bin/clangd-indexer" "$prefix/bin/clangd-indexer"
rm -rf "$prefix/lib/clang"
cp -R "$build/lib/clang" "$prefix/lib/clang"
"$prefix/bin/clangd" --version | head -1

cat <<EOF

Done. For daily use: make clangd-install (copies it to /opt/clangd-index-nav through
sudo; emacs-cpp-clangd-program is then /opt/clangd-index-nav/bin/clangd). The tests use
this build with
  EMACS_CPP_PATCHED_CLANGD=$prefix/bin/clangd make test
EOF
