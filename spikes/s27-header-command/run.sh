#!/bin/sh
# S27 (T-204): a header opened first gets its includer's command once the shards load.
# Spike code, never promoted.
#   S27_WORK=<dir> S27_CLANGD=<prototype clangd> sh spikes/s27-header-command/run.sh [RUNS]
# Environment: S27_SOURCE (default ~/source/repos/RMO-drafts), S27_PRESET (default
# port-debug). The copy is made as S26 made its own (git archive HEAD, fmt's sources,
# S26's sites.cc as src/s26_sites.cc, S26's database.py), indexed once by the
# prototype, then RUNS rounds of one fresh Emacs and clangd per site and query: H1, H2
# with metric.h opened first, V1, C1, C2 with the source opened first. HOME and
# TMPDIR of every session are under the work dir. Appends to WORK/s27.log; clangd's
# logs go to WORK/logs, Emacs's output to WORK/emacs.log.
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
s26=$repo/spikes/s26-virtual-nav
real_home=$(cd ~ && pwd -P)
src=$(cd "${S27_SOURCE:-$real_home/source/repos/RMO-drafts}" && pwd -P)
preset=${S27_PRESET:-port-debug}
runs=${1:-3}
work=${S27_WORK:?set S27_WORK to a scratch directory}
clangd=${S27_CLANGD:?set S27_CLANGD to the prototype clangd}
mkdir -p "$work"
# The physical path: clangd and Emacs name files by it (/tmp is a link on the Mac, S13).
work=$(cd "$work" && pwd -P)
log=$work/s27.log
project=$work/project
database=$src/build/$preset/compile_commands.json
[ -f "$database" ] || { echo "s27: no $database" >&2; exit 1; }
[ -x "$clangd" ] || { echo "s27: no clangd at $clangd" >&2; exit 1; }
"$clangd" --help-hidden 2>/dev/null | grep -q header-flags-from-index \
    || { echo "s27: $clangd lacks --header-flags-from-index" >&2; exit 1; }
grep -q 'S27: includers known' "$clangd" \
    || { echo "s27: $clangd is not the S27 prototype" >&2; exit 1; }

if [ ! -d "$project/.git" ]; then
    mkdir -p "$project/build/$preset" "$work/home" "$work/tmp" "$work/logs"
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
    cp "$s26/sites.cc" "$project/src/s26_sites.cc"
    python3 -I "$s26/database.py" "$database" "$src" "$project" \
        > "$project/build/$preset/compile_commands.json"
    git -C "$project" init -q
    git -C "$project" add -A
    git -C "$project" -c user.name=s27 -c user.email=s27@invalid commit -q -m "s27 copy"
    printf ';; S27\n(("%s/" . "%s"))\n' "$project" "$preset" > "$work/presets.eld"
fi

session() {
    HOME=$work/home TMPDIR=$work/tmp/ S27_ROOT=$project S27_OUT=$log \
        S27_CLANGD=$clangd S27_STATE=$work/presets.eld S27_LOGS=$work/logs S27_MODE=$1 \
        emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        -l "$here/nav.el" >> "$work/emacs.log" 2>&1 </dev/null \
        || echo "s27: session '$1' failed (see $work/emacs.log)" >> "$log"
}

{
    echo "# S27 $(date '+%Y-%m-%d %H:%M:%S') on a copy of $src ($(git -C "$src" log -1 --format=%h)), preset $preset"
    echo "prototype: $("$clangd" --version | head -n 1) ($clangd)"
    echo "load: $(uptime | sed 's/.*load average[s]*: //')"
} >> "$log"
if [ ! -f "$work/indexed" ]; then
    session index
    if tail -n 1 "$log" | grep -q '^proto index: progress ended'; then
        touch "$work/indexed"
    else
        echo "s27: the index session did not end; stopping" >&2
        exit 1
    fi
fi
run=1
while [ "$run" -le "$runs" ]; do
    session "H1 ref $run"
    session "H2 def $run"
    for site in V1 C1 C2; do
        for query in def ref; do
            session "$site $query $run"
        done
    done
    run=$((run + 1))
done
echo "load after: $(uptime | sed 's/.*load average[s]*: //')" >> "$log"
echo "s27: done; see $log"
