#!/bin/sh
# S25 (T-166): per-key input latency, eglot on and off. Spike code, never promoted.
#   sh spikes/s25-input-lag/run.sh [MODE...]     (default: tty-off tty-idle tty-busy)
# gui-off gui-idle gui-busy open a window: do not touch the keyboard until it closes.
# Environment: as setup.sh; S25_FILE (default src/main_positive.cc), S25_LINE (default
# 307, the line whose end the typing starts at), S25_LOGS (default logs/ here).
# Run on an idle machine; each mode takes two to three minutes, *-idle after clangd has
# indexed the copy (the first time: several minutes).
set -eu
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd)
dirs=$(sh "$here/setup.sh")
project=$(printf '%s\n' "$dirs" | sed -n 's/^project //p')
home=$(printf '%s\n' "$dirs" | sed -n 's/^home //p')
file=${S25_FILE:-src/main_positive.cc}
line=${S25_LINE:-307}
logs=${S25_LOGS:-$here/logs}
[ "$#" -gt 0 ] || set -- tty-off tty-idle tty-busy
for mode in "$@"; do
    python3 -I "$here/s25.py" run "$mode" "$project" "$home" "$file" "$line" "$logs" </dev/null
done
python3 -I "$here/s25.py" report "$logs" "$@"
