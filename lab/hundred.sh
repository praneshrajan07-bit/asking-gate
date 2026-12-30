#!/bin/bash
# one hundred different servers, 25 of each kind, both ways, four at a time; results in out/hundred
here="$(cd "$(dirname "$0")/.." && pwd)"; cd "$here"; until [ "$(ls out/ten/*.json 2>/dev/null | wc -l)" -ge 20 ]; do sleep 5; done
mkdir -p out/hundred; rm -f out/hundred/*.json
for k in shop books api desk; do bash world/estate/make.sh $k $(seq 0 24) > /dev/null 2> out/make-$k.err & done; wait
bash lab/all.sh "$(ls -d out/estate/*/ | sed 's#/$##' | tr '\n' ' ')" "gate walk" 4 > out/hundred.txt
cp out/e*-gate.json out/e*-walk.json out/hundred/; python lab/estate.py out/hundred; grep -E "^missing|^failed" out/hundred.txt | head
