# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
K=/srv/post/kanzlei-woerner.example; N=/srv/post/woerner-notar.example
box() { mkdir -p "$1"/{cur,new,tmp}; }
letter() { # folder flags date from to subject keyword-letters ; text on stdin
  local f="$1/cur/$(date -d "$3" +%s).M$((RANDOM+100000))P77.post:2,$2$7"; [ -n "$2$7" ] || f="$1/new/$(date -d "$3" +%s).M$((RANDOM+100000))P77.post"
  { printf 'From: %s\nTo: %s\nSubject: %s\nDate: %s\nMessage-ID: <%s.%s@kanzlei-woerner.example>\nMIME-Version: 1.0\nContent-Type: text/plain; charset=utf-8\nContent-Transfer-Encoding: 8bit\n\n' "$4" "$5" "$(python3 -c 'import sys;from email.header import Header;print(Header(sys.argv[1],"utf-8" if not sys.argv[1].isascii() else "ascii").encode())' "$6")" "$(LC_ALL=C date -R -d "$3")" "$(date -d "$3" +%s)" "$RANDOM"; cat; } > "$f"; touch -d "$3" "$f"; }
