#!/bin/sh
# others.sh - what a build of this directory's pin leaves of other versions (T-170,
# T-220), one path a line; with --remove, each is removed and named.
#
#   packaging/clangd-index-nav/others.sh [--workdir DIR] [--remove]
#
# Next to this file: llvm-project tarballs of another version and their partial
# downloads (.part, T-244), and makepkg's package archives (*.pkg.tar.*) of another
# pkgver-pkgrel. Under DIR (default src/ next to this
# file, makepkg's and build-macos.sh's): extracted trees llvm-project-*.src of another
# version, makepkg's links to other versions' tarballs, and the build directories build
# and build-tests when their CMake cache names one of those trees (cmake refuses a
# build directory configured from another source tree). pkgver and pkgrel come from
# the PKGBUILD next to this file, the one pin (D-207). Names only paths under this
# directory; a pin change leaves 2.8 GB per version (T-170). Callers run it after the
# new sources pass their checksums: build-macos.sh, build-arch.sh.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
workdir=$here/src
remove=

die() { printf 'others: %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case $1 in
        --workdir) [ $# -ge 2 ] || die "--workdir needs a directory"; workdir=$2; shift 2 ;;
        --remove) remove=1; shift ;;
        -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
done

pkgver=$(sed -n 's/^pkgver=//p' "$here/PKGBUILD")
pkgrel=$(sed -n 's/^pkgrel=//p' "$here/PKGBUILD")
[ -n "$pkgver" ] || die "no pkgver= in $here/PKGBUILD"
[ -n "$pkgrel" ] || die "no pkgrel= in $here/PKGBUILD"
name=llvm-project-$pkgver.src

list() {
    for old in "$workdir"/llvm-project-*.src "$here"/llvm-project-*.src.tar.xz \
               "$here"/llvm-project-*.src.tar.xz.part; do
        [ -e "$old" ] || continue
        case $old in
            "$workdir/$name"|"$here/$name.tar.xz"|"$here/$name.tar.xz.part") ;;
            *) printf '%s\n' "$old" ;;
        esac
    done
    # makepkg links each source into src/; a link to another version's tarball dangles
    # once that tarball is gone, so it is named whether or not its target exists.
    for link in "$workdir"/llvm-project-*.src.tar.xz; do
        [ -L "$link" ] || continue
        [ "$link" = "$workdir/$name.tar.xz" ] || printf '%s\n' "$link"
    done
    for archive in "$here"/*.pkg.tar.*; do
        [ -e "$archive" ] || continue
        case ${archive##*/} in
            *-"$pkgver-$pkgrel"-*.pkg.tar.*) ;;
            *) printf '%s\n' "$archive" ;;
        esac
    done
    for build in "$workdir/build" "$workdir/build-tests"; do
        cache=$build/CMakeCache.txt
        [ -f "$cache" ] || continue
        tree=$(sed -n 's/^CMAKE_HOME_DIRECTORY:INTERNAL=//p' "$cache")
        case $tree in
            ""|"$workdir/$name"/*) ;;
            "$workdir"/llvm-project-*.src/*) printf '%s\n' "$build" ;;
        esac
    done
}

if [ -z "$remove" ]; then
    list
    exit 0
fi
removed=0
paths=$(list)
while IFS= read -r old; do
    [ -n "$old" ] || continue
    echo "removing $old"
    rm -rf "$old"
    removed=$((removed + 1))
done <<EOF
$paths
EOF
[ "$removed" -gt 0 ] || echo "none"
