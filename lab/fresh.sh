#!/bin/bash
# usage: lab/fresh.sh <case folder>     builds the fresh machine only
bash "$(dirname "$0")/run_new.sh" "$1" build
