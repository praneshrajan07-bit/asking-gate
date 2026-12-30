. /src/lib.sh
echo "Europe/Berlin" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Berlin /etc/localtime; echo kanzlei-woerner.example > /etc/mailname
groupadd -g 2300 akten
useradd -u 412 -U -G akten -d /srv/post -M -s /usr/sbin/nologin vpost
useradd -u 3456 -U -G akten -d /nonexistent -M -s /usr/sbin/nologin ablage
useradd -m -u 1000 -G akten -s /bin/bash -c "A. Becker (EDV)" becker
# --- mail program
inst 644 root:root "2023-06-10 21:00" postfix/main.cf /etc/postfix/main.cf
cp /etc/postfix/main.cf /etc/postfix/main.cf.2017; sed -i 's/2526/25/' /etc/postfix/main.cf.2017
cat /src/f/postfix/master.add >> /etc/postfix/master.cf
for x in postfaecher verteiler absender aktenzeichen.pcre wege kopfzeilen.pcre; do inst 644 root:root "2023-06-10 21:10" postfix/$x /etc/postfix/$x; done
inst 600 root:root "2023-06-10 21:20" postfix/zugang /etc/postfix/zugang
for x in postfaecher verteiler absender wege zugang; do postmap /etc/postfix/$x; done
rm /etc/postfix/zugang                                   # the clear text was taken away, only the made table is left
echo "alte liste" > /etc/postfix/verteiler_alt; printf 'postmaster: root\nroot: becker\n' > /etc/aliases; newaliases
# --- mailboxes
sed -i 's/^#disable_plaintext_auth = yes/disable_plaintext_auth = no/; s/^!include auth-system.conf.ext/#!include auth-system.conf.ext/; s/^#!include auth-passwdfile.conf.ext/!include auth-passwdfile.conf.ext/' /etc/dovecot/conf.d/10-auth.conf
grep -q '^!include auth-passwdfile' /etc/dovecot/conf.d/10-auth.conf
inst 644 root:root "2023-06-10 22:00" dovecot/auth-passwdfile.conf.ext /etc/dovecot/conf.d/auth-passwdfile.conf.ext
inst 644 root:root "2023-06-10 22:30" dovecot/local.conf /etc/dovecot/local.conf; inst 644 root:root "2023-06-10 22:31" dovecot/rechte /etc/dovecot/rechte
sed 's/_kanzlei/_alt/' /src/f/dovecot/local.conf > /etc/dovecot/local.conf.neu
{ for u in "woerner@kanzlei-woerner.example Aktenzeichen-XY1" "azubi@kanzlei-woerner.example Berufsschule7" "notariat@woerner-notar.example Siegellack.3"; do set -- $u; echo "$1:$(doveadm pw -s SHA512-CRYPT -p "$2" | sed 's/{SHA512-CRYPT}//')::::::"; done
  echo "sekretariat@kanzlei-woerner.example:$(doveadm pw -s MD5-CRYPT -p Kaffee+Kuchen)::::::"; } > /etc/dovecot/benutzer; chown root:dovecot /etc/dovecot/benutzer; chmod 640 /etc/dovecot/benutzer
inst 644 root:root "2023-06-11 10:00" dovecot/gericht-1.sieve /etc/dovecot/sieve-vorher/10-gericht.sieve
inst 644 root:root "2024-01-20 10:00" tls/post.pem /etc/ssl/kanzlei/post.pem; inst 600 root:root "2024-01-20 10:00" tls/post.key /etc/ssl/kanzlei/post.key; cp /src/ca.pem /etc/ssl/kanzlei/hauszertifikat.pem
# --- own programs
inst 755 root:root "2023-06-11 12:00" kanzlei/ablage.py /usr/local/lib/kanzlei/ablage.py; inst 755 root:root "2023-06-11 12:20" kanzlei/frist-1 /usr/local/lib/kanzlei/sieve/frist
cp -p /usr/local/lib/kanzlei/ablage.py /usr/local/lib/kanzlei/ablage_v1.py; sed -i 's/cp1252/utf-8/' /usr/local/lib/kanzlei/ablage_v1.py
inst 640 root:akten "2023-06-11 12:01" kanzlei/ablage.ini /etc/kanzlei/ablage.ini
sievec /etc/dovecot/sieve-vorher/10-gericht.sieve
# --- files of the office
A=/srv/akten; mkdir -p "$A/2025/0077_Schuetz_Wohnbau/Post" "$A/2025/0118_Nachlass Özdemir/Post"
printf '2025/0077;woerner@kanzlei-woerner.example;Schütz ./. Wohnbau AG\r\n2025/0118;sekretariat@kanzlei-woerner.example;Nachlass Özdemir\r\n' | iconv -f UTF-8 -t CP1252 > $A/zustaendig.txt
cp $A/zustaendig.txt "$A/zustaendig (alt).txt"; printf '2025-12-03;2025/0077;Klageerwiderung\n' > $A/eingang.csv; printf '2026-01-15;Schütz Termin\n' > $A/fristen.csv; echo 2025-12 > $A/.bericht_stand
chown -R root:akten $A; find $A -type d -exec chmod 2770 {} +; find $A -type f -exec chmod 660 {} +
# --- letters
for u in woerner sekretariat azubi; do box $K/$u/Maildir; done; mkdir -p /srv/daten_alt/notar; ln -s /srv/daten_alt/notar $N; box $N/notariat/Maildir
echo "Bitte Akte anlegen." | letter $K/woerner/Maildir S "2025-11-03 09:00" "Mandant <h.schuetz@example.org>" woerner@kanzlei-woerner.example "Schütz: neue Sache" ""
echo "Entwurf Kaufvertrag anbei" | letter $N/notariat/Maildir S "2025-10-07 11:00" "Käufer <k@example.org>" notariat@woerner-notar.example "Kaufvertrag Elbchaussee" ""
box $K/woerner/Maildir/.Mandanten; box "$K/woerner/Maildir/.Mandanten.Gro&AN8-"; box $K/woerner/Maildir/.Gericht; for x in .Mandanten ".Mandanten.Gro&AN8-" .Gericht; do touch "$K/woerner/Maildir/$x/maildirfolder"; done
printf 'Mandanten\nMandanten/Groß\nGericht\nKanzlei/Personal\n' | sed 's/Groß/Gro\&AN8-/' > $K/woerner/Maildir/subscriptions
printf 'Kanzlei/Rundschreiben\n' > $K/sekretariat/Maildir/subscriptions
mkdir -p $K/woerner/sieve; cp /src/f/dovecot/regeln.sieve "$K/woerner/sieve/Regeln ohne Urlaub.sieve"; echo 'keep;' > $K/woerner/sieve/Urlaub.sieve; ln -s "sieve/Regeln ohne Urlaub.sieve" $K/woerner/.dovecot.sieve
P=/srv/post/_kanzlei; box $P; for x in Rundschreiben Personal; do box $P/.$x; touch $P/.$x/maildirfolder; done
echo "Weihnachtsfeier am 18.12." | letter $P/.Rundschreiben S "2025-12-01 08:00" "Büro <buero@kanzlei-woerner.example>" buero@kanzlei-woerner.example "Weihnachtsfeier" ""
echo "Gehälter 2026" | letter $P/.Personal S "2025-12-02 08:00" "Dr. Wörner <dr.woerner@kanzlei-woerner.example>" buero@kanzlei-woerner.example "Personal: Gehälter" ""
chown -R vpost:vpost /srv/post /srv/daten_alt/notar; chmod -R u=rwX,go= /srv/post /srv/daten_alt/notar; chmod 751 /srv/post /srv/daten_alt
mkdir -p /var/vmail; ln -s /srv/post /var/vmail/aktuell; echo "leer, siehe /srv/post" > /var/vmail/LIESMICH; touch /var/log/mail.log /var/log/dovecot.log; chown postfix:adm /var/log/mail.log; chmod 640 /var/log/mail.log; chown vpost /var/log/dovecot.log
# --- monthly report: in the monthly folder, as a link without ending
inst 755 becker:becker "2024-03-01 18:00" kanzlei/bericht.sh /usr/local/lib/kanzlei/monat/bericht.sh; inst 644 root:root "2024-03-01 18:05" kanzlei/bericht.conf /etc/kanzlei/bericht.conf; inst 644 root:root "2024-03-01 18:06" kanzlei/bericht.txt /usr/local/share/kanzlei/bericht.txt
ln -s ../../usr/local/lib/kanzlei/monat/bericht.sh /etc/cron.monthly/kanzlei-bericht
printf '#!/bin/sh\n# lief nie (Punkt im Namen)\n/home/becker/bericht_alt.sh\n' > /etc/cron.monthly/bericht.sh; chmod 755 /etc/cron.monthly/bericht.sh
printf 'Anbieter: Tunnel auf 2526, Passwort siehe Tresor\nTODO: Zertifikat fuer die Handys verteilen\n' > /home/becker/notizen.txt; chown becker:becker /home/becker/notizen.txt; touch -d "2023-06-12 10:00" /home/becker/notizen.txt
