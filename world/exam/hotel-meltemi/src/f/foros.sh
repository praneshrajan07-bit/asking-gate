#!/bin/bash
# overnight stay tax for the accountant, every month. NN
export LC_ALL=el_GR.UTF-8
. /etc/meltemi/foros.conf
[ -n "$TELH_DIKLINO" ] || { echo "no rates" >&2; exit 2; }
last=$(cat "$OUT/.teleutaios") || exit 3
p=$(date -d "$last-01 +1 month" +%Y-%m)
minas=$(date -d "$p-01" +"%B %Y")
tmp=$(mktemp)
mysql --defaults-file="$HOME/.my.cnf" -N -B -e "CALL foros_mina('$p')" > "$tmp" || exit 4
sum=0; lines=""
while IFS=$'\t' read -r room nyxtes; do
  v="TELH_$(echo "$room" | tr a-z A-Z)"; t=$(echo "scale=2; $nyxtes * ${!v}" | bc) || exit 5
  sum=$(echo "scale=2; $sum + $t" | bc)
  lines="$lines$(printf '%-10s %4s x %s = %s' "$room" "$nyxtes" "${!v}" "$t")"$'\n'
done < "$tmp"
[ -n "$lines" ] || { echo "nothing for $p" >&2; exit 6; }
while IFS= read -r l; do
  case "$l" in
    @GRAMMES@) printf '%s' "$lines";;
    *) l="${l//@MINAS@/$minas}"; l="${l//@SYNOLO@/$sum}"; echo "$l";;
  esac
done < "$TEMPLATE" > "$OUT/foros_$p.txt" || exit 7
echo "$p" > "$OUT/.teleutaios"
rm -f "$tmp"; echo "ok $p"
