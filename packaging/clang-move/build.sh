#!/bin/bash
# build.sh - clang-move with the fix of 0001, built against the installed LLVM 23
# (D-274, D-280).
#
#   packaging/clang-move/build.sh [--prefix DIR] [--tarball FILE] [--llvm-config FILE]
#
# LLVM 23's clang-move empties the old header when every declaration in it moves, even
# with -old_depend_on_new, so the files that include the old header stop compiling
# (docs/upstream/clang-move-move-all-old-depend-on-new.md); the patch next to this
# file keeps the old header, holding an #include of the new one. The tool's source
# files from LLVM 23.1.7 (the clangd pin, D-207) are compiled and linked against the
# LLVM and clang libraries already installed: MacPorts' llvm-23 / clang-23 on macOS
# (D-053), pacman's llvm and clang on Arch. The same script on both machines; a few
# seconds.
#
# --prefix DIR        install DIR/bin/clang-move (default ~/opt/clang-move)
# --tarball FILE      take the sources from the llvm-project-23.1.7.src.tar.xz release
#                     tarball instead of downloading the files (default: the one
#                     packaging/clangd-index-nav keeps, when it is there)
# --llvm-config FILE  the installed LLVM's llvm-config (default: macOS
#                     /opt/local/libexec/llvm-23/bin/llvm-config, Arch: llvm-config)
#
# Downloads the files from github.com's llvm-project at tag llvmorg-23.1.7 when there
# is no tarball. Every file is checked against the sha256 sums below; a
# wrong sum, a patch that does not apply, a missing tool or an LLVM other than 23 stops
# the script with the reason. Afterwards the tool moves every declaration of a
# generated header and the header's includer is compiled (the fix's check). In Emacs,
# `C-c l M' runs it (`emacs-cpp-move-program', default the installed file).
set -eu
export LC_ALL=C

here=$(cd "$(dirname "$0")" && pwd)
version=23.1.7
major=${version%%.*}
prefix=$HOME/opt/clang-move
tarball=
case $(uname -s) in
    Darwin) llvm_config=/opt/local/libexec/llvm-$major/bin/llvm-config ;;
    *) llvm_config=llvm-config ;;
esac

die() { printf 'build: %s\n' "$*" >&2; exit 1; }
step() { printf '\n== %s\n' "$*"; }

while [ $# -gt 0 ]; do
    case $1 in
        --prefix) [ $# -ge 2 ] || die "--prefix needs a directory"; prefix=$2; shift 2 ;;
        --tarball) [ $# -ge 2 ] || die "--tarball needs a file"; tarball=$2; shift 2 ;;
        --llvm-config) [ $# -ge 2 ] || die "--llvm-config needs a file"
                       llvm_config=$2; shift 2 ;;
        -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
done
kept=$here/../clangd-index-nav/llvm-project-$version.src.tar.xz
[ -z "$tarball" ] && [ -f "$kept" ] && tarball=$kept

# The tool's files in llvm-project, with their sha256 at llvmorg-23.1.7. The unit test
# file is not compiled here; the patch adds its case, so it must apply.
dir=clang-tools-extra/clang-move
files=("$dir/Move.cpp" "$dir/Move.h" "$dir/HelperDeclRefGraph.cpp"
       "$dir/HelperDeclRefGraph.h" "$dir/tool/ClangMove.cpp"
       "clang-tools-extra/unittests/clang-move/ClangMoveTests.cpp")
sums=(6c04498744a8f880abda3f99ecfc2411a32585cd1c932a6680202881f37db670
      0d598dc4dd49a860ece73a16296d7759e708f3cbf3f2154294f597ea7dd6bb10
      7bb15670d9c46375b1527672b9e5551c93f4bf88b626225b5a810c9d9e3d8edd
      c6bac90e2530ab6daaf2ca3bca06fe275a93c58c075aa9519357b0c7e38f5f22
      25fa499ff22785c5eba34cf4bf202ba8a9ae48947b7a9a010fba54831931bf96
      bc20dbf4185a55921ce7d0872aba74084dce798b90e9c475e31c3ff77e995ce8)
tarball_sum=dad1251bcc0b96000c6dc68097b571b7de9794cb77c30c0adbd35d297de6923c
patch_file=$here/0001-clang-move-Keep-the-old-header-when-every-declaration-moves.patch

need() {  # tool, how to get it
    command -v "$1" >/dev/null 2>&1 || die "$1 not found; $2"
}
if [ "$(uname -s)" = Darwin ]; then
    [ -x "$llvm_config" ] || die "$llvm_config not found; sudo port install clang-$major"
    need shasum "it ships with macOS"
    sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }
else
    need "$llvm_config" "sudo pacman -S llvm clang"
    need sha256sum "it comes with coreutils"
    sha256() { sha256sum "$1" | cut -d' ' -f1; }
fi
need patch "Mac: xcode-select --install; Arch: sudo pacman -S patch"
if [ -n "$tarball" ]; then need tar "it ships with the system"; else need curl "it ships with the system"; fi

installed=$("$llvm_config" --version)
[ "${installed%%.*}" = "$major" ] \
    || die "$llvm_config is LLVM $installed; the sources are $version, for LLVM $major"
bindir=$("$llvm_config" --bindir)
libdir=$("$llvm_config" --libdir)
cxx=$bindir/clang++
[ -x "$cxx" ] || die "$cxx not found; it comes with clang $major"

check_sum() {  # file, expected sha256
    actual=$(sha256 "$1")
    [ "$actual" = "$2" ] || die "$1: sha256 is $actual, expected $2"
}

work=$(mktemp -d "${TMPDIR:-/tmp}/clang-move.XXXXXX")
trap 'rm -rf "$work"' EXIT

step "Sources (llvm-project $version, ${#files[@]} files)"
if [ -n "$tarball" ]; then
    [ -f "$tarball" ] || die "--tarball $tarball: no such file"
    check_sum "$tarball" "$tarball_sum"
    tar -xf "$tarball" -C "$work" "${files[@]/#/llvm-project-$version.src/}"
    mv "$work/llvm-project-$version.src/clang-tools-extra" "$work/"
else
    for file in "${files[@]}"; do
        url=https://raw.githubusercontent.com/llvm/llvm-project/llvmorg-$version/$file
        mkdir -p "$work/$(dirname "$file")"
        curl -fsSL --retry 2 -o "$work/$file" "$url" || die "download failed: $url"
    done
fi
i=0
for file in "${files[@]}"; do
    check_sum "$work/$file" "${sums[$i]}"
    i=$((i + 1))
done
echo "checksums match"
patch -d "$work" -Np1 --quiet -i "$patch_file" \
    || die "$(basename "$patch_file") does not apply to $version's sources"
echo "applied $(basename "$patch_file")"

step "Compile against LLVM $installed ($libdir)"
read -r -a cxxflags <<< "$("$llvm_config" --cxxflags)"
read -r -a ldflags <<< "$("$llvm_config" --ldflags)"
read -r -a libs <<< "$("$llvm_config" --link-shared --libs)"
[ "$("$llvm_config" --has-rtti)" = YES ] || cxxflags+=(-fno-rtti)
# MacPorts' clang finds the SDK only when called by its -mp- name (a config file).
if [ "$(uname -s)" = Darwin ]; then
    sdk=$(xcrun --show-sdk-path) || die "no macOS SDK; xcode-select --install"
    cxxflags+=(-isysroot "$sdk")
    ldflags+=(-isysroot "$sdk")
fi
objects=()
for source in Move.cpp HelperDeclRefGraph.cpp tool/ClangMove.cpp; do
    object=$work/$(basename "$source" .cpp).o
    "$cxx" "${cxxflags[@]}" -O2 -I "$work/$dir" -c "$work/$dir/$source" -o "$object"
    objects+=("$object")
done
"$cxx" -o "$work/clang-move" "${objects[@]}" "${ldflags[@]}" -lclang-cpp "${libs[@]}" \
    -Wl,-rpath,"$libdir"

# The fix's check: every declaration of old.h moves with -old_depend_on_new; old.h
# then holds only the include of new.h, and main.cc, which includes old.h, compiles.
# Before the fix old.h came out empty and main.cc failed.
step "Move every declaration of a header"
# By its physical path: clang-move compares its arguments, made absolute from $PWD,
# with the parsed files' resolved directories; under a link (macOS's TMPDIR is in
# /var, a link to /private/var) they differ and the tool moves nothing (D-277).
mkdir -p "$work/check"
check=$(cd "$work/check" && pwd -P)
printf '#pragma once\nnamespace geom {\nstruct Circle {\n  double area() const;\n  double r;\n};\n}\n' \
    > "$check/old.h"
printf '#include "old.h"\nnamespace geom {\ndouble Circle::area() const { return r * r; }\n}\n' \
    > "$check/old.cc"
printf '#include "old.h"\nint main() { geom::Circle c{1.0}; return c.area() > 0; }\n' \
    > "$check/main.cc"
(cd "$check" && "$work/clang-move" -names=geom::Circle -old_header=old.h -old_cc=old.cc \
    -new_header=new.h -new_cc=new.cc -old_depend_on_new old.cc -- -std=c++17) \
    > "$check/out.txt" 2>&1 \
    || { cat "$check/out.txt" >&2; die "the built tool failed on the move"; }
[ "$(cat "$check/old.h")" = '#include "new.h"' ] \
    || { cat "$check/old.h" >&2; die "old.h does not hold only the include of new.h"; }
grep -q 'struct Circle' "$check/new.h" \
    || { cat "$check/new.h" >&2; die "new.h does not hold the moved struct"; }
sysroot=()
[ "$(uname -s)" = Darwin ] && sysroot=(-isysroot "$sdk")
"$cxx" "${sysroot[@]}" -std=c++17 -fsyntax-only -I "$check" "$check/main.cc" \
    || die "main.cc, which includes old.h, does not compile after the move"
echo "every declaration moved: old.h includes new.h, its includer compiles"

# Tools built on clang find the compiler's builtin headers (stddef.h, ...) in
# ../lib/clang next to the program; they are the installed clang's.
step "Install to $prefix"
mkdir -p "$prefix/bin" "$prefix/lib"
install -m 755 "$work/clang-move" "$prefix/bin/clang-move"
resource=$("$bindir/clang" -print-resource-dir)
rm -f "$prefix/lib/clang"
ln -s "$(dirname "$resource")" "$prefix/lib/clang"
echo "$prefix/bin/clang-move"
echo "$prefix/lib/clang -> $(dirname "$resource")"

cat <<EOF

Done. C-c l M runs it; if you chose another --prefix:
  M-x customize-variable RET emacs-cpp-move-program RET
and set it to $prefix/bin/clang-move.
EOF
