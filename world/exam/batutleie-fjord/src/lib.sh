# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
R=/srv/baat/releases/2025-05-19; D=/srv/baat/shared/data
