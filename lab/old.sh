#!/bin/bash
# Runs the old disk as it is (on a throw-away copy) and judges it.
. /lab/machine.sh
export ROOT=/work/root; mkdir -p /work/up /work/wk $ROOT
mount -t overlay overlay -o lowerdir=/old/yesterday,upperdir=/work/up,workdir=/work/wk $ROOT || exit 9
dress; start_services /case/operator.json
echo "== daily"; bash /case/test.sh daily; echo "== rare"; bash /case/test.sh rare; echo "== probe"; bash /case/probe.sh
