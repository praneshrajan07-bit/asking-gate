. /src/lib.sh
# last week: members of the sauna club pay less; new boat
cp -p $R/server.js $R/server.js.old; inst 644 ingrid:www-data "2026-12-22 20:10" app/server-2.js $R/server.js
cp -p /srv/baat/felles/baat-pris/index.js "/srv/baat/felles/baat-pris/index (kopi).js"; inst 644 ingrid:ingrid "2026-12-22 20:05" felles/pris-2.js /srv/baat/felles/baat-pris/index.js
iconv -f UTF-8 -t ISO-8859-1 /src/f/felles/medlemmer.dat > /srv/baat/felles/baat-pris/medlemmer.dat; chown ola:ola /srv/baat/felles/baat-pris/medlemmer.dat; chmod 644 /srv/baat/felles/baat-pris/medlemmer.dat
printf '\377\330\377\340\000\020JFIF\000Sjoeormen ny' > "/home/ingrid/Bilder/nettside/Sjøormen.jpg"; chown ingrid:ingrid "/home/ingrid/Bilder/nettside/Sjøormen.jpg"
sqlite3 $D/bookinger.tmp "ALTER TABLE bookinger ADD COLUMN medlem TEXT"
# the copy of the disk was taken while the program was running: the newest rows are still in the side file
sqlite3 $D/bookinger.tmp <<'SQL' >/dev/null || true
PRAGMA wal_autocheckpoint=0;
INSERT INTO baater (navn, pris, bilde) VALUES ('Sjøormen', 450, 'Sjøormen.jpg');
INSERT INTO bookinger (navn, baat, start, timer, sum, medlem) VALUES ('Åse Bjørnstad', 2, 1798185600, 2, 1020, 'K-1002'), ('Bjørg Håkonsen', 4, 1798534800, 2, 900, NULL), ('Þórunn Ægisdóttir', 2, 1798707600, 1, 600, NULL);
.shell kill -9 $PPID
SQL
[ -s $D/bookinger.tmp-wal ]
chown baat:www-data $D/*; chmod 664 $D/*
printf '90000000\nHei' > /var/spool/sms/sendt/FB5128.txt
echo 2026-12 > /srv/regnskap/oppsett/periode.txt; echo ok > /srv/regnskap/rapport-2026-11.txt; chown regnskap: /srv/regnskap/oppsett/periode.txt /srv/regnskap/rapport-2026-11.txt
