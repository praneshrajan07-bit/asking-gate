#!/bin/bash
# usage: lab/run_new.sh <case folder> [gate|walk] [-v]     needs the three copies built (lab/run_old.sh builds them)
set -e; export MSYS_NO_PATHCONV=1
here="$(cd "$(dirname "$0")/.." && pwd)"; case="$(cd "$1" && pwd)"; name="case-$(basename "$case" | tr 'A-Z_' 'a-z-')"; mode="${2:-gate}"
command -v cygpath >/dev/null && { here="$(cygpath -m "$here")"; case="$(cygpath -m "$case")"; }
# what the maker's public source has at all; the firm's own packages are not in it and must not stop the new machine from being built
docker image inspect recovery-apt >/dev/null 2>&1 || printf 'FROM debian:12\nRUN apt-get update && apt-cache pkgnames | sort > /known\n' | docker build -q --label recovery-lab=1 -t recovery-apt - >/dev/null
list=$(docker run --rm --mount type=image,source=$name:yesterday,target=/o recovery-apt sh -c '
  a=$(awk "/^Package:/{p=\$2} /^Auto-Installed: 1/{print p}" /o/var/lib/apt/extended_states 2>/dev/null)
  awk "/^Package:/{p=\$2} /^Status:.* installed/{print p}" /o/var/lib/dpkg/status | sort > /tmp/all; grep -vxF "$a" /tmp/all > /tmp/chosen; [ -n "$a" ] || cp /tmp/all /tmp/chosen
  comm -13 /known /tmp/all > /tmp/own                                                # what these need is taken from the maker, they themselves are not
  awk -v RS= "{print}" ORS="\n\n" /o/var/lib/dpkg/status | awk -v RS= -v F=/tmp/own "BEGIN{while((getline l < F)>0) own[l]=1} {n=\$2} own[n]{print}" | sed -n "s/^\(Pre-\)\?Depends: //p" | tr "," "\n" | sed "s/|.*//; s/(.*//; s/:.*//; s/ //g" >> /tmp/chosen
  sort -u /tmp/chosen | comm -12 - /known' | tr '\n' ' ')
tag="fresh:$(printf %s "$list" | sha256sum | cut -c1-16)"
docker image inspect "$tag" >/dev/null 2>&1 || printf 'FROM debian:12\nRUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends %s && apt-get clean\n' "$list" | docker build -q --label recovery-lab=1 -t "$tag" - >/dev/null
[ "$mode" = build ] && exit 0
mkdir -p "$here/out"
box="run-$name-$mode-$$"; trap 'docker rm -f "$box" >/dev/null 2>&1' EXIT TERM INT
docker run --rm --name "$box" --privileged --memory 2g --cpus 4 --label recovery-lab=1 -e CASE=$(basename "$case") -e GATE_WAIT=${GATE_WAIT:-20} -v /work -v recovery-cache:/cache \
  --mount type=image,source=$name:yesterday,target=/old/yesterday --mount type=image,source=$name:month,target=/old/month --mount type=image,source=$name:year,target=/old/year \
  --mount type=image,source=$tag,target=/fresh -v "$case:/case:ro" -v "$here/gate:/gate:ro" -v "$here/lab:/lab:ro" -v "$here/out:/out" recovery-lab python3 -B /lab/new.py "$mode" "${@:3}"
