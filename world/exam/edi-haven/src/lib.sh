# helpers for building the disk; nothing of this stays on it
set -e; export DEBIAN_FRONTEND=noninteractive
inst() { # mode owner date source target
  mkdir -p "$(dirname "$5")"; cp "/src/f/$4" "$5.tmp$$"; mv "$5.tmp$$" "$5"; chown "$2" "$5"; chmod "$1" "$5"; touch -d "$3" "$5"; }
E=/srv/edi; J=/home/joost/Documenten
bak() { # supplier real-folder
  useradd -u "$2" -g leveranciers -d /in -M -s /usr/sbin/nologin "$1"
  mkdir -p "$3/in" "$3/uit"; chown root:root "$3"; chmod 755 "$3"; chown "$1":edi "$3/in"; chmod 2770 "$3/in"; chown edi:leveranciers "$3/uit"; chmod 2770 "$3/uit"; }
stand() { su -s /bin/sh -c "perl -MHaven::Voorraad -e 'Haven::Voorraad::met_stand(sub { my \$h = shift; while (@ARGV) { my \$k = shift @ARGV; \$h->{\$k} = shift @ARGV } })' $*" magazijn; }
