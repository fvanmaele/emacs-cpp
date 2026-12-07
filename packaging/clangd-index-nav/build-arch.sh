#!/bin/sh
# build-arch.sh - the patched clangd of this directory, built on Arch Linux by makepkg
# (D-027, D-207); `make clangd' runs it there with MAKEPKG_FLAGS as its arguments.
#
#   packaging/clangd-index-nav/build-arch.sh [MAKEPKG_FLAG...]
#
# First `makepkg --verifysource -f': the pinned tarball downloaded if missing, every
# source checked against the PKGBUILD's sha256sums (-f: makepkg's already-built check
# runs before it and exits 13 when the pin's package archive exists; T-243). Then others.sh removes what builds
# of other versions left (their trees, tarballs, package archives, and src/build when
# configured from another tree, which cmake would refuse), as build-macos.sh does on
# the Mac (T-170, T-220). Then makepkg with the given flags (-si installs). A failed
# check removes nothing.
set -eu

here=$(cd "$(dirname "$0")" && pwd)

die() { printf 'build-arch: %s\n' "$*" >&2; exit 1; }

command -v makepkg >/dev/null 2>&1 || die "makepkg not found: Arch Linux only (D-027)"
cd "$here"
makepkg --verifysource -f || die "makepkg --verifysource failed; nothing removed"
echo "== Other LLVM versions"
sh "$here/others.sh" --remove
exec makepkg "$@"
