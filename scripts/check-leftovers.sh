#!/bin/sh
# check-leftovers.sh - fail when a package build left sources of a version it no longer
# builds (the standard's rule 35). Each packaging/<dir>/PKGBUILD names one pkgver; an
# extracted tree or a tarball under packaging/<dir> or packaging/<dir>/src whose name
# carries another version is a leftover, and so is any tarball directly in packaging/,
# where nothing builds. Prints each with its size (du) and exits 1; read-only.
# Run from the repository root (`make leftovers-check`).
set -u
[ -d packaging ] || { echo "leftovers-check: run from the repository root" >&2; exit 2; }
versioned='-[0-9]+\.[0-9]+(\.[0-9]+)?(\.src)?(\.tar\.(xz|gz|bz2|zst))?$'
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
    for f in "$dir"/* "$dir"/src/*; do
        [ -e "$f" ] || continue
        b=${f##*/}
        case "$b" in *.patch|*-"$ver"|*-"$ver".*) continue ;; esac
        if printf '%s\n' "$b" | grep -qE -e "$versioned"; then report "$f"; fi
    done
done
[ "$found" -eq 0 ] && echo "leftovers-check: none"
[ "$found" -eq 0 ]
