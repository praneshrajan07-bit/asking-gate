#!/bin/bash
# първо число: страница в уикито с хората, които не са върнали книги до края на миналия месец
. /etc/chit/napomni.conf || exit 2
m=$(cat "$SYSTOYANIE") || exit 3
krai=$(date -d "$m-01 +1 month -1 day" +%F)
export LC_ALL=bg_BG                       # данните са в 1251, така главните букви излизат верни
redove=$(gawk -F'|' -v krai="$krai" '
  FILENAME ~ /chitateli/ { ime[$1] = $2; next }  FILENAME ~ /katalog/ { kn[$1] = $3; next }
  $5 == "" && $4 <= krai { printf "  * %s - %s (%s)\n", toupper(ime[$2]), kn[$1], $4 }' "$DANNI/chitateli.dat" "$DANNI/katalog.001" "$DANNI/zaemane.dat" | iconv -f CP1251 -t UTF-8)
[ -n "$redove" ] || exit 5
iconv -f CP1251 -t UTF-8 "$OBRAZEC" > /tmp/obr.$$ || exit 4
export LC_ALL=C.UTF-8
while IFS= read -r l; do case "$l" in "#SPISAK#") echo "$redove";; *) echo "${l//#MESEC#/$m}";; esac; done < /tmp/obr.$$ > "$STRANICI/напомняния/$m.txt" || exit 6
rm -f /tmp/obr.$$; date -d "$m-01 +1 month" +%Y-%m > "$SYSTOYANIE"
