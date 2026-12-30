# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
A=/srv/apps/wisla-2021
pgup() { install -d -o postgres -g postgres -m 2775 /run/postgresql; pg_ctlcluster 15 wisla start; }
pgdown() { pg_ctlcluster 15 wisla stop -m fast; }
sql() { su postgres -c "psql -q -v ON_ERROR_STOP=1 -p 5433 wisla" ; }
