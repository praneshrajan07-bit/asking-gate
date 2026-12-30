# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
B=/srv/biblioteka; U=/srv/uiki; X=/home/ivanka/razrabotka
cp1251() { iconv -f UTF-8 -t CP1251 > "$1"; }
page() { mkdir -p "$(dirname "$U/pages/$1.txt")"; cat > "$U/pages/$1.txt"; touch -d "$2" "$U/pages/$1.txt"; }
own() { chown -R www-data:www-data $U; chown -R ivanka:biblioteka $B; find $B -type d -exec chmod 2775 {} +; find $B -type f -exec chmod 664 {} +; }
