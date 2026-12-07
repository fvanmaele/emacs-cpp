#!/bin/sh
# probe.sh - S29 (T-195): which file name forms make the reverter take a buffer it
# never reverts, and do the remedies R1 / R2 fix them (RUN.md)?  A spike, never app
# code.
#
#   sh spikes/s29-reverter-names/probe.sh [PARENT]
#
# A fresh directory under PARENT (default ${TMPDIR:-/tmp}) holds the two git roots,
# the outside folder (setup.py) and an empty HOME; each variant runs in its own
# batch Emacs with this repository's config (`make packages' must have run), then
# the bench. Lines starting with `S29' are the results; the directory stays, named
# at the end with its size.
set -u
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
parent=${1:-${TMPDIR:-/tmp}}
run=$(mktemp -d "${parent%/}/s29.XXXXXX") || exit 1
run=$(cd "$run" && pwd -P)
mkdir "$run/home" "$run/tmp" || exit 1
echo "== S29 run in $run"
python3 -I "$here/setup.py" "$run" || exit 1

emacs_run() {  # the form to evaluate
    HOME=$run/home TMPDIR=$run/tmp/ emacs -Q --batch \
        -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        --eval "(setq treesit-auto-install-grammar 'never)" \
        -l "$here/probe.el" --eval "$1" </dev/null 2>&1 | grep '^S29'
}

for variant in base r1 r2 r1r2 r1hr2 r1cr2; do
    echo "== variant $variant"
    emacs_run "(s29-cases \"$run\" '$variant)"
done
echo "== names in Proj/src after the runs (bytes as Python reads them)"
python3 -I -c 'import os, sys; print(sorted(ascii(n) for n in os.listdir(sys.argv[1])))' \
    "$run/Proj/src"
echo "== bench"
emacs_run "(s29-bench \"$run\")"
echo "== run directory: $run ($(du -sk "$run" | cut -f1) KB)"
