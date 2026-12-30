#!/bin/bash
# rozliczenie miesieczne z dodatkiem paliwowym - dla ksiegowosci
set -e
. /etc/wisla/rozliczenie.conf
m=$(cat "$WYNIKI/nastepny_miesiac")
# lista stawek z arkusza (windows)
p=$(iconv -f CP1250 -t UTF-8 "$STAWKI" | gawk -F';' -v m="$m" '$1==m && $3=="obowiązuje" {gsub(",",".",$2); print $2; exit}')
[ -n "$p" ] || { echo "brak stawki paliwowej na $m" >&2; exit 3; }
t=$(mktemp)
psql -q "host=127.0.0.1 port=5433 dbname=wisla user=wisla_raport" -v miesiac="$m" -v paliwo="$p" -v wyjscie="$t" -f /opt/wisla/sql/rozliczenie_v3.sql >/dev/null
[ -s "$t" ] || { echo "nic do rozliczenia" >&2; exit 4; }
{ sed "s/{MIESIAC}/$m/; s/{PALIWO}/$p/" /etc/wisla/naglowek.txt; cat "$t"; } > "$WYNIKI/rozliczenie_$m.csv"
rm -f "$t"; date -d "$m-01 +1 month" +%Y-%m > "$WYNIKI/nastepny_miesiac"
