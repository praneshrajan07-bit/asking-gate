#!/bin/bash
# usage: world/estate/make.sh <kind> <seed>...     builds the three copies of each server; prints its case folder
set -e; root="$(cd "$(dirname "$0")/../.." && pwd)"; kind=$1; shift
for t in year month yesterday; do docker build -q --label recovery-lab=1 --target $t -t case-dev-$kind:$t "$root/world/cases/dev-$kind" >/dev/null; done
for s in "$@"; do
  d="$root/out/estate/e$s-$kind"; mkdir -p "$d"; cp "$root"/world/cases/dev-$kind/{test.sh,probe.sh,truth.json,operator.json} "$d/"
  b=$(mktemp -d); cp "$root/world/estate/vary.py" "$b/"
  for t in year month yesterday; do
    # each older mark must also be on the newer copies
    r=""; for u in year month yesterday; do r="$r && python3 /tmp/vary.py $u $s $kind"; [ $u = $t ] && break; done
    printf 'FROM case-dev-%s:%s\nCOPY vary.py /tmp/\nRUN true%s && rm -f /tmp/vary.py\n' $kind $t "$r" | sed 's/^COPY.*/COPY vary.py \/tmp\//' > "$b/Dockerfile"
    docker build -q --label recovery-lab=1 -t case-e$s-$kind:$t "$b" >/dev/null
  done; rm -rf "$b"; echo "$d"
done
