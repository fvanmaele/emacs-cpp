#!/bin/sh
# install-macos.sh - the patched clangd that build-macos.sh built, copied to its system
# place (D-240, T-219).
#
#   sh install-macos.sh --check [--from DIR] [--dest DIR]   tell what would be copied
#   sudo sh install-macos.sh [--from DIR] [--dest DIR]      copy it
#
# --from DIR  the build to copy (default src/install next to this file, build-macos.sh's
#             prefix)
# --dest DIR  where it goes (default /opt/clangd-index-nav, Arch's path; root only)
#
# `make clangd-install` runs --check, asks, then the copy through sudo. The build must
# hold bin/clangd, bin/clangd-indexer, bin/clang-move, bin/clang-change-namespace (D-283)
# and lib/clang/<version>/include, and its clangd must take the patched flags; otherwise
# the script stops with the reason and changes nothing. The copy is made beside the destination (DEST.new), owned by root:wheel when
# run as root; then the old installation becomes DEST.old, DEST.new takes its place and
# DEST.old is removed.
set -eu
export LC_ALL=C

here=$(cd "$(dirname "$0")" && pwd)
from=$here/src/install
dest=/opt/clangd-index-nav
dest_given=
check=

die() { printf 'clangd-install: %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case $1 in
        --check) check=1; shift ;;
        --from) [ $# -ge 2 ] || die "--from needs a directory"; from=$2; shift 2 ;;
        --dest) [ $# -ge 2 ] || die "--dest needs a directory"; dest=$2; dest_given=1; shift 2 ;;
        -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown argument: $1 (see --help)" ;;
    esac
done

case $dest in
    /*) ;;
    *) die "--dest must be an absolute path: $dest" ;;
esac
dest=${dest%/}
[ -n "$dest" ] || die "refusing to install to /"

# The build.
[ -d "$from" ] || die "no build in $from; run make clangd first"
for file in bin/clangd bin/clangd-indexer bin/clang-move bin/clang-change-namespace; do
    [ -x "$from/$file" ] || die "the build in $from lacks $file; run make clangd first"
done
set -- "$from"/lib/clang/*/include
[ -d "$1" ] || die "the build in $from lacks lib/clang/<version>/include (the builtin headers)"
help=$("$from/bin/clangd" --help-hidden 2>&1) || die "$from/bin/clangd --help-hidden failed"
for flag in --navigation-from-index --header-flags-from-index; do
    case $help in
        *"$flag"*) ;;
        *) die "$from/bin/clangd lacks $flag: not the patched clangd" ;;
    esac
done
new_version=$("$from/bin/clangd" --version | head -n 1)
if [ -x "$dest/bin/clangd" ]; then
    old_version=$("$dest/bin/clangd" --version | head -n 1)
else
    old_version="nothing installed"
fi

if [ -n "$check" ]; then
    printf 'clangd-install: copies %s (%s)\n' "$from" "$new_version"
    printf '  to %s (now: %s); root will own it.\n' "$dest" "$old_version"
    exit 0
fi

if [ -z "$dest_given" ] && [ "$(id -u)" -ne 0 ]; then
    die "$dest is root's: run make clangd-install (it asks, then uses sudo)"
fi
[ ! -e "$dest.new" ] || die "$dest.new exists: an earlier install stopped halfway; look at it and remove it"
[ ! -e "$dest.old" ] || die "$dest.old exists: an earlier install stopped halfway; look at it and remove it"

# From here a failure removes the half-made copy.
trap 'rm -rf "$dest.new"' EXIT
cp -R "$from" "$dest.new"
chmod 755 "$dest.new"
if [ "$(id -u)" -eq 0 ]; then
    chown -R root:wheel "$dest.new"
fi
"$dest.new/bin/clangd" --version >/dev/null || die "the copy in $dest.new does not run"
if [ -e "$dest" ]; then
    mv "$dest" "$dest.old"
fi
if ! mv "$dest.new" "$dest"; then
    [ ! -e "$dest.old" ] || mv "$dest.old" "$dest"
    die "could not move $dest.new to $dest; the old installation is back"
fi
trap - EXIT
rm -rf "$dest.old"
printf 'clangd-install: %s holds %s\n' "$dest" "$new_version"
