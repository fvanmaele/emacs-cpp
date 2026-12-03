#!/bin/sh
# S25: MODE run COUNT times with the configuration as shipped, the logs of run N in
# logs-NAME-N. Spike code.
#   sh spikes/s25-input-lag/repeat.sh NAME MODE COUNT
set -eu
here=$(cd "$(dirname "$0")" && pwd)
name=$1
mode=$2
count=$3
run=1
while [ "$run" -le "$count" ]; do
    echo "### $name run $run"
    S25_LOGS="$here/logs-$name-$run" sh "$here/run.sh" "$mode" 2>&1 |
        grep -E '^(load|garbage|insert|delete|line|page|all|keys over|files loaded|  #|s25:.*not)' | cut -c1-230
    run=$((run + 1))
done
