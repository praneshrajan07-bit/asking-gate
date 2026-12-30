#!/bin/bash
# usage: lab/run_new.sh <case folder> [gate|walk] [-v]     needs the three copies built (lab/run_old.sh builds them)
set -e; export MSYS_NO_PATHCONV=1
here="$(cd "$(dirname "$0")/.." && pwd)"; case="$(cd "$1" && pwd)"; name="case-$(basename "$case" | tr 'A-Z_' 'a-z-')"; mode="${2:-gate}"
command -v cygpath >/dev/null && { here="$(cygpath -m "$here")"; case="$(cygpath -m "$case")"; }
list=$(docker run --rm --mount type=image,source=$name:yesterday,target=/o debian:12 sh -c '
  a=$(awk "/^Package:/{p=\$2} /^Auto-Installed: 1/{print p}" /o/var/lib/apt/extended_states 2>/dev/null)
  awk "/^Package:/{p=\$2} /^Status:.* installed/{print p}" /o/var/lib/dpkg/status | sort | { [ -n "$a" ] && grep -vxF "$a" || cat; }' | tr '\n' ' ')
tag="fresh:$(printf %s "$list" | sha256sum | cut -c1-16)"
docker image inspect "$tag" >/dev/null 2>&1 || printf 'FROM debian:12\nRUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends %s && apt-get clean\n' "$list" | docker build -q --label recovery-lab=1 -t "$tag" - >/dev/null
mkdir -p "$here/out"
box="run-$name-$mode-$$"; trap 'docker rm -f "$box" >/dev/null 2>&1' EXIT TERM INT
docker run --rm --name "$box" --privileged --memory 2g --cpus 4 --label recovery-lab=1 -e CASE=$(basename "$case") -v /work -v recovery-cache:/cache \
  --mount type=image,source=$name:yesterday,target=/old/yesterday --mount type=image,source=$name:month,target=/old/month --mount type=image,source=$name:year,target=/old/year \
  --mount type=image,source=$tag,target=/fresh -v "$case:/case:ro" -v "$here/gate:/gate:ro" -v "$here/lab:/lab:ro" -v "$here/out:/out" recovery-lab python3 -B /lab/new.py "$mode" "${@:3}"
