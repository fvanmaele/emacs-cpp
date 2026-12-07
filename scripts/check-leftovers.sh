#!/bin/sh
# check-leftovers.sh - fail when a package build left sources of a version it no longer
# builds (the standard's rule 35). Each packaging/<dir>/PKGBUILD names one pkgver; an
# extracted tree, a tarball or a tarball's partial download (.part, T-244) under
# packaging/<dir> or packaging/<dir>/src whose name carries another version is a
# leftover, and so is any tarball directly in packaging/, where nothing builds. So is
# a package archive (makepkg's *.pkg.tar.*) of another pkgver-pkgrel, and under
# indexes/ a library's sources, build directory or log of a version its LIBRARY.stamp
# does not name, a .dex.part a failed build left, or the directory a killed build kept
# the previous sources in (.LIBRARY-aside.*) (T-196).
# Prints each with its size (du) and exits 1; read-only.
# Run from the repository root (`make leftovers-check`).
set -u
[ -d packaging ] || { echo "leftovers-check: run from the repository root" >&2; exit 2; }
versioned='-[0-9]+\.[0-9]+(\.[0-9]+)?(\.src)?(\.tar\.(xz|gz|bz2|zst))?(\.part)?$'
found=0
report() {
    printf 'leftover: %s (%s KiB)\n' "$1" "$(du -x -s -k "$1" | cut -f1)"
    found=1
}
for f in packaging/*.tar.*; do
    [ -e "$f" ] && report "$f"
done
for pkgbuild in packaging/*/PKGBUILD; do
    [ -f "$pkgbuild" ] || continue
    dir=${pkgbuild%/PKGBUILD}
    ver=$(sed -n 's/^pkgver=//p' "$pkgbuild")
    [ -n "$ver" ] || { echo "leftovers-check: no pkgver= in $pkgbuild" >&2; exit 2; }
    rel=$(sed -n 's/^pkgrel=//p' "$pkgbuild")
    [ -n "$rel" ] || { echo "leftovers-check: no pkgrel= in $pkgbuild" >&2; exit 2; }
    for f in "$dir"/* "$dir"/src/*; do
        [ -e "$f" ] || continue
        b=${f##*/}
        case "$b" in
            *-"$ver-$rel"-*.pkg.tar.*) continue ;;
            *.pkg.tar.*) report "$f"; continue ;;
        esac
        case "$b" in *.patch|*-"$ver"|*-"$ver".*) continue ;; esac
        if printf '%s\n' "$b" | grep -qE -e "$versioned"; then report "$f"; fi
    done
done
for f in indexes/* indexes/.*-aside.*; do
    [ -e "$f" ] || continue
    b=${f##*/}
    case "$b" in
        *.stamp|*.dex) continue ;;
        *.dex.part|.*-aside.*) report "$f"; continue ;;
    esac
    lib=${b%%-*}
    ver=
    [ ! -f "indexes/$lib.stamp" ] \
        || ver=$(sed -n 's/.*:version "\([^"]*\)".*/\1/p' "indexes/$lib.stamp")
    if [ -n "$ver" ]; then
        case "$b" in "$lib-$ver"|"$lib-$ver"-build|"$lib-$ver"-build.*) continue ;; esac
    fi
    report "$f"
done
[ "$found" -eq 0 ] && echo "leftovers-check: none"
[ "$found" -eq 0 ]
