#!/bin/sh
# S28 (T-209): method references from the index with overrides through its relations.
# Spike code, never promoted.
#   S28_WORK=<dir> S28_CLANGD=<prototype clangd> S28_RESOURCE_DIR=<dir>
#       [S28_STOCK=<stock clangd> S28_STOCK_WORK=<dir>] sh spikes/s28-method-refs/run.sh [RUNS]
# S28_WORK is an indexed copy of RMO-drafts as S27's run.sh leaves it (project/,
# presets.eld, home/, tmp/, the `indexed' mark): S27's work directory is reused, its
# copy and index unchanged by the sites (U's edit is never saved). RUNS rounds of one
# fresh Emacs and clangd per site: V1, C1, V2, V3, U. Appends to WORK/s28.log; clangd's
# logs go to WORK/logs-s28, Emacs's output to WORK/emacs-s28.log. S28_RESOURCE_DIR is
# the resource directory of the clangd that wrote the copy's shards (S27's prototype:
# its build's lib/clang/23): a shard's stored command names it, and patch 0017 declines
# a source's shard whose command differs (run 1, 2026-12-05). With S28_STOCK and
# S28_STOCK_WORK (S26's stock copy, indexed by stock), V2 and V3 are first asked once of
# stock clangd for the reference answers of the header sites.
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
runs=${1:-3}
work=${S28_WORK:?set S28_WORK to S27s indexed work directory}
clangd=${S28_CLANGD:?set S28_CLANGD to the prototype clangd}
# The physical path: clangd and Emacs name files by it (/tmp is a link on the Mac, S13).
work=$(cd "$work" && pwd -P)
log=$work/s28.log
[ -f "$work/indexed" ] && [ -d "$work/project/.git" ] && [ -f "$work/presets.eld" ] \
    || { echo "s28: $work is not an indexed S27 work directory" >&2; exit 1; }
[ -x "$clangd" ] || { echo "s28: no clangd at $clangd" >&2; exit 1; }
grep -q 'S28: ' "$clangd" \
    || { echo "s28: $clangd is not the S28 prototype" >&2; exit 1; }
[ -z "$(git -C "$work/project" status --porcelain)" ] \
    || { echo "s28: the copy has changes; S28 needs it as committed" >&2; exit 1; }
mkdir -p "$work/logs-s28"

resource=${S28_RESOURCE_DIR:?set S28_RESOURCE_DIR to the resource directory of the shards writer}
[ -d "$resource/include" ] || { echo "s28: no $resource/include" >&2; exit 1; }

session() {
    HOME=$work/home TMPDIR=$work/tmp/ S28_ROOT=$work/project S28_OUT=$log \
        S28_CLANGD=$clangd S28_STATE=$work/presets.eld S28_LOGS=$work/logs-s28 \
        S28_RESOURCE_DIR=$resource S28_MODE=$1 \
        emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        -l "$here/nav.el" >> "$work/emacs-s28.log" 2>&1 </dev/null \
        || echo "s28: session '$1' failed (see $work/emacs-s28.log)" >> "$log"
}

{
    echo "# S28 $(date '+%Y-%m-%d %H:%M:%S') on $work/project"
    echo "prototype: $("$clangd" --version | head -n 1) ($clangd)"
    echo "load: $(uptime | sed 's/.*load average[s]*: //')"
} >> "$log"
if [ -n "${S28_STOCK:-}" ]; then
    stock_work=$(cd "${S28_STOCK_WORK:?set S28_STOCK_WORK to S26s stock copy}" && pwd -P)
    echo "stock: $("$S28_STOCK" --version | head -n 1) ($S28_STOCK) on $stock_work/project" >> "$log"
    mkdir -p "$work/logs-s28/stock"
    for site in V2 V3; do
        HOME=$stock_work/home TMPDIR=$stock_work/tmp/ S28_ROOT=$stock_work/project \
            S28_OUT=$log S28_CLANGD=$S28_STOCK S28_KIND=stock \
            S28_STATE=$stock_work/presets.eld S28_LOGS=$work/logs-s28/stock \
            S28_MODE="$site stock" \
            emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
            -l "$here/nav.el" >> "$work/emacs-s28.log" 2>&1 </dev/null \
            || echo "s28: stock session '$site' failed (see $work/emacs-s28.log)" >> "$log"
    done
fi
run=1
while [ "$run" -le "$runs" ]; do
    for site in V1 C1 V2 V3 U; do
        session "$site $run"
    done
    run=$((run + 1))
done
echo "load after: $(uptime | sed 's/.*load average[s]*: //')" >> "$log"
git -C "$work/project" status --porcelain >> "$log"
echo "s28: done; see $log"
