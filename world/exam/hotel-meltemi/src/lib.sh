# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
db_up() { install -d -o mysql -g mysql /run/mysqld; mariadbd-safe "$@" >/dev/null 2>&1 & for i in $(seq 1 120); do mariadb-admin ping >/dev/null 2>&1 && return 0; sleep 0.5; done; exit 9; }
db_down() { mariadb-admin shutdown; for i in $(seq 1 120); do pgrep -x mariadbd >/dev/null || return 0; sleep 0.5; done; exit 9; }
command -v pgrep >/dev/null || pgrep() { grep -lsx "${@: -1}" /proc/[0-9]*/comm; }
