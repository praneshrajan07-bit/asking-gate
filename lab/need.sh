#!/bin/bash
# usage: lab/need_all.sh "<case folders>" "<modes>" [at once] [flags]     every server, asking only about what is needed; waits until the bench is free
here="$(cd "$(dirname "$0")/.." && pwd)"; export FLAGS="${4:--need}" HERE="$here"; tag="$(echo $FLAGS | tr -d ' ')"; export tag
until ! docker ps --filter label=recovery-lab=1 --format '{{.Names}}' | grep -q run-case; do sleep 3; done
for c in $1; do for m in $2; do echo "$c $m"; done; done | xargs -P "${3:-3}" -L 1 bash -c 'timeout 2400 bash "$HERE/lab/run_new.sh" "$0" "$1" $FLAGS > "$HERE/out/after/run$tag-$(basename "$0")-$1.log" 2>&1 || echo "failed: $0 $1"'
cd "$here"; python lab/table.py $(for m in $2; do for c in $1; do echo "out/$(basename $c)-$m$tag.json"; done; done)
