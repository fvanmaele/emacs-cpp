#!/bin/sh
# S26 (T-176): M-. and M-? on virtual methods, patched against stock clangd. Spike code,
# never promoted.
#   sh spikes/s26-virtual-nav/run.sh [RUNS]          (default 3)
# Environment: S26_SOURCE (default ~/source/repos/RMO-drafts), S26_PRESET (default
# port-debug), S26_WORK (default TMPDIR/s26-work), S26_PATCHED (default
# ~/opt/clangd-index-nav/bin/clangd), S26_STOCK (default MacPorts'
# /opt/local/libexec/llvm-23/bin/clangd).
# Per clangd: its own copy of the project's committed files (git archive HEAD) with
# fmt's sources, the preset's database rewritten to the copy plus sites.cc as
# src/s26_sites.cc (database.py), one index session, then RUNS rounds of one fresh
# Emacs and clangd per site and query, the two clangds taking turns. The source tree is
# only read. HOME and TMPDIR of every session are under the work dir, so clangd's
# preamble files stay there (T-171). Appends to WORK/s26.log; Emacs's output goes to
# WORK/<clangd>/emacs.log.
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
real_home=$(cd ~ && pwd -P)
src=$(cd "${S26_SOURCE:-$real_home/source/repos/RMO-drafts}" && pwd -P)
preset=${S26_PRESET:-port-debug}
runs=${1:-3}
work=${S26_WORK:-${TMPDIR:-/tmp}/s26-work}
patched=${S26_PATCHED:-$real_home/opt/clangd-index-nav/bin/clangd}
stock=${S26_STOCK:-/opt/local/libexec/llvm-23/bin/clangd}
mkdir -p "$work"
# The physical path: clangd and Emacs name files by it (/tmp is a link on the Mac, S13).
work=$(cd "$work" && pwd -P)
log=$work/s26.log
database=$src/build/$preset/compile_commands.json
[ -f "$database" ] || { echo "s26: no $database" >&2; exit 1; }
for program in "$patched" "$stock"; do
    [ -x "$program" ] || { echo "s26: no clangd at $program" >&2; exit 1; }
done
"$patched" --help-hidden 2>/dev/null | grep -q navigation-from-index \
    || { echo "s26: $patched lacks --navigation-from-index" >&2; exit 1; }

copy() {
    project=$work/$1/project
    [ ! -d "$project/.git" ] || return 0
    mkdir -p "$project/build/$preset" "$work/$1/home" "$work/$1/tmp"
    git -C "$src" archive HEAD | tar -x -C "$project"
    for file in CMakePresets.json CMakeUserPresets.json; do
        if [ -e "$src/$file" ] && [ ! -e "$project/$file" ]; then
            cp -L "$src/$file" "$project/$file"
        fi
    done
    if [ -d "$src/fmt/include" ]; then
        mkdir -p "$project/fmt"
        cp -R "$src/fmt/include" "$src/fmt/src" "$project/fmt/"
    fi
    cp "$here/sites.cc" "$project/src/s26_sites.cc"
    python3 -I "$here/database.py" "$database" "$src" "$project" \
        > "$project/build/$preset/compile_commands.json"
    git -C "$project" init -q
    git -C "$project" add -A
    git -C "$project" -c user.name=s26 -c user.email=s26@invalid commit -q -m "s26 copy"
    printf ';; S26\n(("%s/" . "%s"))\n' "$project" "$preset" > "$work/$1/presets.eld"
}

session() {
    kind=$1 program=$2 mode=$3
    HOME=$work/$kind/home TMPDIR=$work/$kind/tmp/ S26_ROOT=$work/$kind/project \
        S26_OUT=$log S26_KIND=$kind S26_CLANGD=$program S26_MODE=$mode \
        S26_STATE=$work/$kind/presets.eld \
        emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        -l "$here/nav.el" >> "$work/$kind/emacs.log" 2>&1 </dev/null \
        || echo "s26: $kind session '$mode' failed (see $work/$kind/emacs.log)" >> "$log"
}

{
    echo "# S26 $(date '+%Y-%m-%d %H:%M:%S') on a copy of $src ($(git -C "$src" log -1 --format=%h)), preset $preset"
    echo "patched: $("$patched" --version | head -n 1) ($patched)"
    echo "stock: $("$stock" --version | head -n 1) ($stock)"
    echo "load: $(uptime | sed 's/.*load average[s]*: //')"
} >> "$log"
for kind in patched stock; do
    copy "$kind"
done
for kind in patched stock; do
    if [ "$kind" = patched ]; then program=$patched; else program=$stock; fi
    if [ ! -f "$work/$kind/indexed" ]; then
        session "$kind" "$program" index
        if tail -n 1 "$log" | grep -q "^$kind index: progress ended"; then
            touch "$work/$kind/indexed"
        else
            echo "s26: $kind index did not end; stopping" >&2
            exit 1
        fi
    fi
done
run=1
while [ "$run" -le "$runs" ]; do
    for site in V1 V2 V3 C1 C2; do
        for query in def ref; do
            session patched "$patched" "$site $query $run"
            session stock "$stock" "$site $query $run"
        done
    done
    run=$((run + 1))
done
echo "load after: $(uptime | sed 's/.*load average[s]*: //')" >> "$log"
echo "s26: done; see $log"
