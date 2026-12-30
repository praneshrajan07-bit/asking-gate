. /src/lib.sh
A=/srv/akten
# last week: the courts have a second domain, and dates of hearings are noted too
cp -p /etc/dovecot/sieve-vorher/10-gericht.sieve /etc/dovecot/gericht.sieve.bak; inst 644 root:root "2026-12-21 17:30" dovecot/gericht-2.sieve /etc/dovecot/sieve-vorher/10-gericht.sieve; sievec /etc/dovecot/sieve-vorher/10-gericht.sieve
inst 755 root:root "2026-12-21 17:40" kanzlei/frist-2 /usr/local/lib/kanzlei/sieve/frist
printf 'insolvenz@kanzlei-woerner.example   sekretariat@kanzlei-woerner.example, azubi@kanzlei-woerner.example\n' >> /etc/postfix/verteiler; postmap /etc/postfix/verteiler
printf '2026-12-02;2026/0412;Klageschrift\n2026-12-11;2026/0412;Replik\n2026-12-17;2026/0398;Gläubigerliste\n' >> $A/eingang.csv; printf '2027-01-12;Groß ./. Nowak Berufung;Frist\n2027-01-20;Færch Gläubigerversammlung;Termin\n' >> $A/fristen.csv; echo 2026-12 > $A/.bericht_stand
# newest letters
W=$K/woerner/Maildir; printf '0 Fristsache\n1 $label1\n' > $W/dovecot-keywords
echo "Die Gegenseite bietet 14.500 Euro." | letter $W F "2026-12-29 16:42" "RA Lindqvist <lindqvist@example.net>" dr.woerner@kanzlei-woerner.example "Vergleichsvorschlag Nowak" a
echo "Beurkundung am 7.1." | letter $N/notariat/Maildir "" "2026-12-29 12:00" "Bauträger <b@example.org>" notariat@woerner-notar.example "Beurkundung Öjendorf" ""
echo "Büro zwischen den Jahren bis 14 Uhr." | letter /srv/post/_kanzlei/.Rundschreiben "" "2026-12-23 09:00" "Büro <buero@kanzlei-woerner.example>" buero@kanzlei-woerner.example "Öffnungszeiten" ""
chown -R vpost:vpost /srv/post /srv/daten_alt/notar; chmod -R u=rwX,go= $K /srv/post/_kanzlei /srv/daten_alt/notar
# one letter could not leave last evening, the provider's tunnel was down
postfix start >/dev/null 2>&1
printf 'From: woerner@kanzlei-woerner.example\nTo: mandantin.gross@example.org\nSubject: Entwurf Berufung\nMIME-Version: 1.0\nContent-Type: text/plain; charset=utf-8\n\nSehr geehrte Frau Groß, anbei der Entwurf.\n' | sendmail -f woerner@kanzlei-woerner.example mandantin.gross@example.org
for i in $(seq 1 40); do [ -n "$(find /var/spool/postfix/deferred -type f)" ] && break; sleep 0.5; done; [ -n "$(find /var/spool/postfix/deferred -type f)" ]
postfix stop >/dev/null 2>&1; sleep 1; rm -f /var/spool/postfix/pid/*
