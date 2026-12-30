#!/bin/bash
# usage: lab/all.sh "<case folders>" "<modes>" [at once]     runs every case in every mode, a few at a time, and prints one table
here="$(cd "$(dirname "$0")/.." && pwd)"; n=${3:-4}; mkdir -p "$here/out"
for c in $1; do for m in $2; do echo "$c $m"; done; done | xargs -P "$n" -L 1 bash -c 'timeout 900 bash "'"$here"'/lab/run_new.sh" "$0" "$1" > "'"$here"'/out/$(basename "$0")-$1.log" 2>&1 || echo "failed: $0 $1"'
python "$here/lab/table.py" $(for c in $1; do for m in $2; do echo "$here/out/$(basename $c)-$m.json"; done; done)
