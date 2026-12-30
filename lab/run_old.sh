#!/bin/bash
# usage: lab/run_old.sh <case folder>    builds the three copies and checks that the case is valid
set -e; export MSYS_NO_PATHCONV=1
here="$(cd "$(dirname "$0")" && pwd)"; case="$(cd "$1" && pwd)"; name="case-$(basename "$case" | tr 'A-Z_' 'a-z-')"
command -v cygpath >/dev/null && { here="$(cygpath -m "$here")"; case="$(cygpath -m "$case")"; }
[ -f "$case/keys.sh" ] && bash "$case/keys.sh"
docker build -q -t recovery-lab "$here" >/dev/null
for t in year month yesterday; do docker build -q --label recovery-lab=1 --target $t -t $name:$t "$case" >/dev/null; done
docker run --rm --memory 2g --cpus 4 --privileged --label recovery-lab=1 -v /work --mount type=image,source=$name:yesterday,target=/old/yesterday \
  -v "$case:/case:ro" recovery-lab bash /lab/old.sh
