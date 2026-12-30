#!/bin/bash
# Monatsbericht: Posteingang je Akte und Fristen, geht an alle im Buero
. /etc/kanzlei/bericht.conf || exit 2
m=$(cat "$STAND") || exit 3
z=$(iconv -f CP1252 -t UTF-8 "$LISTE" | tr -d '\r') || exit 4
zeilen=$(grep "^$m-" "$BUCH" | cut -d';' -f2 | sort | uniq -c | while read -r n a; do printf '%s  %s: %s\n' "$a" "$(grep "^$a;" <<<"$z" | cut -d';' -f3)" "$n"; done)
fristen=$(grep -c "^$(date -d "$m-01 +1 month" +%Y-%m)-" "$FRISTEN")
[ -n "$zeilen" ] || exit 5
{ echo "From: Kanzlei <info@kanzlei-woerner.example>"; echo "To: $AN"; echo "Subject: Monatsbericht $m"
  echo "MIME-Version: 1.0"; echo "Content-Type: text/plain; charset=utf-8"; echo "Content-Transfer-Encoding: 8bit"; echo
  while IFS= read -r l; do case "$l" in *@POST@*) echo "$zeilen";; *) echo "${l//@FRISTEN@/$fristen}";; esac; done < "$TEXT"
} | /usr/sbin/sendmail -t -i || exit 6
date -d "$m-01 +1 month" +%Y-%m > "$STAND"
