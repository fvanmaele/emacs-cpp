#!/bin/sh
# S25: one short graphical run per variant (the first 320 keys of the insert phase),
# each with one of eglot's display features off. Spike code.
#   sh spikes/s25-input-lag/variants.sh MODE NAME FORM [NAME FORM]...
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mode=$1
shift
while [ "$#" -ge 2 ]; do
    echo "### variant $1: $2"
    S25_KEYS=320 S25_EVAL=$2 S25_LOGS="$here/logs-variants/$1" sh "$here/run.sh" "$mode" 2>&1 |
        grep -E '^(load|garbage|insert|s25:.*not|.*Abort)' | cut -c1-230
    shift 2
done
