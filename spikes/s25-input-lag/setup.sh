#!/bin/sh
# S25 (T-166): the project copy and the HOME the runs use. Spike code, never promoted.
#   sh spikes/s25-input-lag/setup.sh
# Environment: S25_SOURCE (a CMake-preset C++ project, default ~/source/repos/RMO-drafts),
# S25_PRESET (default port-debug), S25_WORK (default TMPDIR/s25-work).
# The source tree is only read: its committed files (git archive HEAD), its preset files,
# the fmt submodule's headers and the preset's compile_commands.json, with the paths in
# the database rewritten to the copy. The copy is its own git repository, so diff-hl and
# projectile see what they see in the real one. Prints the two directories.
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
real_home=$(cd ~ && pwd -P)
src=${S25_SOURCE:-$real_home/source/repos/RMO-drafts}
preset=${S25_PRESET:-port-debug}
work=${S25_WORK:-${TMPDIR:-/tmp}/s25-work}
mkdir -p "$work"
# The physical path: clangd and Emacs name files by it (/tmp is a link on the Mac, S13).
work=$(cd "$work" && pwd -P)
src=$(cd "$src" && pwd -P)
project=$work/project
home=$work/home
database=$src/build/$preset/compile_commands.json
[ -f "$database" ] || { echo "s25: no $database" >&2; exit 1; }

if [ ! -d "$project/.git" ]; then
    rm -rf "$project"
    mkdir -p "$project/build/$preset"
    git -C "$src" archive HEAD | tar -x -C "$project"
    for file in CMakePresets.json CMakeUserPresets.json; do
        if [ -e "$src/$file" ] && [ ! -e "$project/$file" ]; then
            cp -L "$src/$file" "$project/$file"
        fi
    done
    if [ -d "$src/fmt/include" ]; then
        mkdir -p "$project/fmt"
        cp -R "$src/fmt/include" "$project/fmt/include"
    fi
    sed "s|$src/|$project/|g" "$database" > "$project/build/$preset/compile_commands.json"
    git -C "$project" init -q
    git -C "$project" add -A
    git -C "$project" -c user.name=s25 -c user.email=s25@invalid commit -q -m "s25 copy"
fi

if [ ! -d "$home/.emacs.d" ]; then
    mkdir -p "$home/.emacs.d"
    ln -s "$repo/init.el" "$home/.emacs.d/init.el"
    ln -s "$repo/early-init.el" "$home/.emacs.d/early-init.el"
    # The native code a used ~/.emacs.d already holds: without it the first run
    # compiles in the background while it measures.
    if [ -d "$real_home/.emacs.d/eln-cache" ]; then
        cp -R "$real_home/.emacs.d/eln-cache" "$home/.emacs.d/eln-cache"
    fi
    # clangd's user configuration, where the platform keeps it.
    if [ -f "$real_home/Library/Preferences/clangd/config.yaml" ]; then
        mkdir -p "$home/Library/Preferences/clangd"
        cp "$real_home/Library/Preferences/clangd/config.yaml" "$home/Library/Preferences/clangd/"
    fi
    if [ -f "$real_home/.config/clangd/config.yaml" ]; then
        mkdir -p "$home/.config/clangd"
        cp "$real_home/.config/clangd/config.yaml" "$home/.config/clangd/"
    fi
fi
# Written every time: the settings may change between runs of this script.
if [ "$(uname -s)" = Darwin ]; then
    clangd=$real_home/opt/clangd-index-nav/bin/clangd
    # The owner's font on the Mac (their custom.el): redisplay cost depends on it.
    face="(custom-set-faces '(default ((t (:height 144 :family \"Menlo\")))))"
else
    clangd=/opt/clangd-index-nav/bin/clangd
    face=""
fi
[ -x "$clangd" ] || { echo "s25: no patched clangd at $clangd (D-026)" >&2; exit 1; }
printf '%s\n%s\n%s\n' ";;; -*- lexical-binding: t -*-" \
    "(custom-set-variables '(emacs-cpp-clangd-program \"$clangd\"))" "$face" \
    > "$home/.emacs.d/custom.el"
printf '%s\n(("%s/" . "%s"))\n' ";; S25" "$project" "$preset" > "$home/.emacs.d/emacs-cpp-presets.eld"
echo "project $project"
echo "home $home"
