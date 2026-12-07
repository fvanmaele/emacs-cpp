#!/bin/sh
# t230.sh - T-230: do gdb-preset and lldb-preset stop at a breakpoint when the
# project's build and Emacs name it through different links?  A measurement for an
# owner's question (O-134), never app code.
#
#   sh spikes/s2-dape-gdb/t230.sh [PARENT]
#
# Each case gets a fresh directory under PARENT (default ${TMPDIR:-/tmp}) holding the
# stub project (proj/), a link to it (link -> proj) and an empty HOME; the config is
# this repository's, so `make packages' must have run. Cases, for each adapter found
# (gdb, lldb-dap): `real` configured and opened by the real path (the control); `L1`
# configured through the link, opened by the real path; `L2` configured by the real
# path, opened through the link; each of L1 and L2 plain, with dape's prefix-local /
# prefix-remote (Emacs's root / CMake's source directory), and with the adapter's own
# map (gdb's `set substitute-path`, lldb's `target.source-map`). Prints a line per
# case at the end; the case directories stay (a few MB each), their parent is named.
set -u
repo=$(cd "$(dirname "$0")/../.." && pwd)
parent=${1:-${TMPDIR:-/tmp}}
top=$(mktemp -d "$parent/t230.XXXXXX") || exit 1
summary=$top/summary.txt
: > "$summary"

run_case() {  # name, adapter, configure (real|link), open (real|link), mode
    w=$(mktemp -d "$top/case.XXXXXX") || exit 1
    mkdir "$w/proj" "$w/home" || exit 1
    ln -s proj "$w/link" || exit 1
    case $3 in real) configure=$w/proj ;; link) configure=$w/link ;; esac
    case $4 in real) open=$w/proj ;; link) open=$w/link ;; esac
    echo "== $1 $2 $5: configured as $3, opened as $4 ($w)"
    (cd "$w/proj" && emacs -Q --batch -L "$repo/scripts" -L "$repo/lisp" -L "$repo/test" \
        -l init-debug-test \
        --eval '(pcase-dolist (`(,n . ,c) init-debug-test--files)
                  (make-directory (file-name-directory (expand-file-name n)) t)
                  (write-region c nil (expand-file-name n)))' >/dev/null 2>&1 \
        && git init -q) || { echo "setup failed"; echo "$1 $2 $5: setup failed" >> "$summary"; return; }
    out=$(cd "$repo" && T230_CONFIGURE=$configure T230_OPEN=$open T230_MODE=$5 \
        T230_ADAPTER=$2 T230_WORK=$w HOME=$w/home \
        emacs -Q --batch -L scripts -L lisp -L test \
        --eval "(setq treesit-auto-install-grammar 'never)" -l spikes/s2-dape-gdb/t230.el \
        </dev/null 2>&1)
    printf '%s\n' "$out" | grep -E '^t230|^Error|error:'
    o=$(find "$w/proj/build" -name 'main.cc.o' | head -1)
    if command -v dwarfdump >/dev/null 2>&1; then
        name=$(dwarfdump --debug-info "$o" 2>/dev/null | grep -m1 'DW_AT_name')
    else
        name=$(readelf --debug-dump=info "$o" 2>/dev/null | grep -m1 'DW_AT_name')
    fi
    echo "t230: debug info $name"
    result=$(printf '%s\n' "$out" | sed -n 's/^t230-result: //p')
    echo "$1 $2 $5: ${result:-no result, see the lines above}" >> "$summary"
}

adapters=
command -v gdb >/dev/null 2>&1 && adapters="$adapters gdb-preset"
command -v lldb-dap >/dev/null 2>&1 && adapters="$adapters lldb-preset"
[ -n "$adapters" ] || { echo "t230: neither gdb nor lldb-dap found" >&2; exit 1; }
for adapter in $adapters; do
    case $adapter in gdb-preset) own=substitute-path ;; lldb-preset) own=source-map ;; esac
    run_case real "$adapter" real real plain
    for c in L1 L2; do
        case $c in L1) from="link"; to="real" ;; L2) from="real"; to="link" ;; esac
        for mode in plain prefix "$own"; do
            run_case "$c" "$adapter" "$from" "$to" "$mode"
        done
    done
done
echo
echo "== Summary ($top)"
cat "$summary"
