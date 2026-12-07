#!/bin/sh
# T-202 (D-227): why the patched clangd's first M-? on a method comes after stock's.
# Spike code, never promoted. Needs run.sh's work dir (copies and indexes).
#   S26_WORK=<run.sh's work dir> sh spikes/s26-virtual-nav/t202.sh [ROUNDS] [SITE QUERY]
# Three configurations in a rotating order per round, one fresh Emacs and clangd each:
# P the patched clangd with its flags, N the patched binary without them (the patched
# copy and its index), S stock. With S26_UNPATCHED (T-205) a fourth, U: that clangd, the
# pinned LLVM release built without the patches, on stock's copy and index. Results go
# to WORK/t202.log, clangd's logs to WORK/t202/<config>-<round>.log. S26_EXTRA_ARGS (for
# example --background-index=false) goes to every clangd.
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
real_home=$(cd ~ && pwd -P)
work=$(cd "${S26_WORK:?set S26_WORK to the work dir of run.sh}" && pwd -P)
rounds=${1:-3}
site=${2:-V1}
query=${3:-ref}
patched=${S26_PATCHED:-/opt/clangd-index-nav/bin/clangd}
stock=${S26_STOCK:-/opt/local/libexec/llvm-23/bin/clangd}
unpatched=${S26_UNPATCHED:-}
[ -z "$unpatched" ] || [ -x "$unpatched" ] || { echo "t202: no clangd at $unpatched" >&2; exit 1; }
log=$work/t202.log
for kind in patched stock; do
    [ -f "$work/$kind/indexed" ] || { echo "t202: $kind not indexed; run run.sh first" >&2; exit 1; }
done
mkdir -p "$work/t202"

one() {
    config=$1 round=$2
    case $config in
        P) kind=patched copy=patched program=$patched ;;
        N) kind=noflags copy=patched program=$patched ;;
        S) kind=stock copy=stock program=$stock ;;
        U) kind=unpatched copy=stock program=$unpatched ;;
    esac
    HOME=$work/$copy/home TMPDIR=$work/$copy/tmp/ S26_ROOT=$work/$copy/project \
        S26_OUT=$log S26_KIND=$kind S26_CLANGD=$program S26_MODE="$site $query $round" \
        S26_STATE=$work/$copy/presets.eld S26_CLANGD_LOG=$work/t202/$config-$round.log \
        S26_EXTRA_ARGS=${S26_EXTRA_ARGS:-} \
        emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        -l "$here/nav.el" >> "$work/t202/emacs.log" 2>&1 </dev/null \
        || echo "t202: $config round $round failed (see $work/t202/emacs.log)" >> "$log"
    printf '  %s r%s: %s\n' "$config" "$round" \
        "$(grep -o 'Built preamble.* in [0-9.]* seconds' "$work/t202/$config-$round.log" \
           | head -n 1 | sed 's/.* in /preamble /')" >> "$log"
}

echo "# T-202 $(date '+%Y-%m-%d %H:%M:%S'), $site $query, extra '${S26_EXTRA_ARGS:-}', load: $(uptime | sed 's/.*load average[s]*: //')" >> "$log"
round=1
while [ "$round" -le "$rounds" ]; do
    case $((round % 3)) in
        1) order="P N S" ;;
        2) order="N S P" ;;
        0) order="S P N" ;;
    esac
    if [ -n "$unpatched" ]; then
        case $((round % 3)) in
            1) order="P N S U" ;;
            2) order="U N S P" ;;
            0) order="S U P N" ;;
        esac
    fi
    for config in $order; do
        one "$config" "$round"
    done
    round=$((round + 1))
done
echo "load after: $(uptime | sed 's/.*load average[s]*: //')" >> "$log"
echo "t202: done; see $log"
