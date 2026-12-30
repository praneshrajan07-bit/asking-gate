. /src/lib.sh
echo "Europe/Oslo" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Oslo /etc/localtime
sed -i 's/^# *\(nb_NO.UTF-8 UTF-8\)/\1/' /etc/locale.gen; locale-gen >/dev/null
groupadd -g 4800 sms
useradd -m -u 1000 -s /bin/bash -c "Ingrid" ingrid; useradd -m -u 1002 -s /bin/bash -c "Ola" ola; chmod 711 /home/ingrid
useradd -u 4711 -g www-data -G sms -d /srv/baat -M -s /usr/sbin/nologin baat
useradd -u 612 -U -G www-data -d /srv/regnskap -M -s /usr/sbin/nologin regnskap
# the program: the maker's template engine writes 12&#x2F;7 in text messages, taken out by hand
grep -q "'/': '&#x2F;'," $R/node_modules/mustache/mustache.js
sed -i "s|^\( *\)'/': '&#x2F;',|\1'/': '/',   // var \&#x2F; blir rot i sms (Ingrid)|" $R/node_modules/mustache/mustache.js; touch -d "2025-05-20 08:12" $R/node_modules/mustache/mustache.js
cp $R/node_modules/mustache/mustache.min.js $R/node_modules/mustache/mustache.min.js.orig
cp -r /src/f/app/maler /src/f/app/offentlig /src/f/app/konfig.dev.json $R/; cp /src/f/app/server-1.js $R/server.js; ln -s ../../shared/data $R/data
for r in 2022-04-11 2024-03-02; do mkdir -p /srv/baat/releases/$r; sed "s#baat-pris#./pris#" $R/server.js > /srv/baat/releases/$r/server.js; echo '{"name":"baatutleie","version":"3.0.0","dependencies":{"express":"4.17.1"}}' > /srv/baat/releases/$r/package.json; done
echo "exports.time=(b)=>b.pris*1.1" > /srv/baat/releases/2024-03-02/pris.js
chown -R ingrid:www-data /srv/baat; find $R -type f -exec chmod 644 {} +; find $R -type d -exec chmod 755 {} +
ln -s releases/2025-05-19 /srv/baat/current; ln -s /srv/baat/releases/2024-03-02 /srv/baat/forrige
inst 644 ingrid:ingrid "2025-05-19 22:00" felles/pris-1.js /srv/baat/felles/baat-pris/index.js; inst 644 ola:ola "2025-06-01 10:00" felles/medlemmer.dat /srv/baat/felles/baat-pris/medlemmer.gml
inst 640 root:www-data "2025-05-19 21:00" konfig.produksjon.json /etc/baat/konfig.produksjon.json
sed 's/3107/3106/; s/bookinger.tmp/bookinger.db/' /src/f/konfig.produksjon.json > /etc/baat/konfig.json; chown root:www-data /etc/baat/konfig.json; chmod 640 /etc/baat/konfig.json
printf 'BAAT_KONFIG=/etc/baat/konfig.produksjon.json\nNODE_PATH=/srv/baat/felles\n' >> /etc/environment
# data. "tmp" since the summer the disk was full
install -d -o baat -g www-data -m 2775 $D /var/lib/baat/skader; mkdir -p /srv/baat/shared/turer
sqlite3 $D/bookinger.tmp <<'SQL' >/dev/null
PRAGMA journal_mode=WAL;
CREATE TABLE baater (id INTEGER PRIMARY KEY, navn TEXT UNIQUE, pris INTEGER, bilde TEXT, aktiv INTEGER DEFAULT 1);
CREATE TABLE bookinger (id INTEGER PRIMARY KEY AUTOINCREMENT, navn TEXT, baat INTEGER, start INTEGER, timer INTEGER, sum INTEGER);
INSERT INTO baater (navn, pris, bilde) VALUES ('Måken', 250, 'Måken.jpg'), ('Badstua Ærfugl', 600, 'Badstua Ærfugl.jpg'), ('Skarven', 300, 'skarven.JPG');
INSERT INTO sqlite_sequence VALUES ('bookinger', 5120);
INSERT INTO bookinger (navn, baat, start, timer, sum) VALUES ('Kåre Ødegård', 1, 1755858600, 3, 750), ('Åse Bjørnstad', 2, 1766937600, 2, 1200);
SQL
sqlite3 $D/bookinger.db "CREATE TABLE bookinger (id INTEGER); "; cp $D/bookinger.tmp $D/bookinger_kopi_2025.db
chown baat:www-data $D/*; chmod 664 $D/*; touch -d "2024-08-01 12:00" $D/bookinger.db
mkdir -p /home/ingrid/Bilder/nettside; for b in Måken "Badstua Ærfugl"; do printf '\377\330\377\340\000\020JFIF\000%s' "$b" > "/home/ingrid/Bilder/nettside/$b.jpg"; done; printf '\377\330\377\340\000\020JFIF\000Skarven' > /home/ingrid/Bilder/nettside/skarven.JPG
chown -R ingrid:ingrid /home/ingrid/Bilder; ln -s /home/ingrid/Bilder/nettside /var/lib/baat/bilder
echo '<?xml version="1.0"?><gpx version="1.1" creator="Ingrid"><name>Nesodden rundt</name></gpx>' > /srv/baat/shared/turer/nesodden.gpx; chown ingrid:www-data /srv/baat/shared/turer/nesodden.gpx
install -d -o root -g sms -m 2775 /var/spool/sms/ut /var/spool/sms/sendt
# web server
inst 644 root:root "2025-05-19 23:00" nginx/baat /etc/nginx/sites-available/baat; ln -s /etc/nginx/sites-available/baat /etc/nginx/sites-enabled/baat; rm /etc/nginx/sites-enabled/default
sed 's/3107/3106/; s/ default_server//' /src/f/nginx/baat > /etc/nginx/sites-available/baat.gammel
inst 644 root:root "2025-05-19 23:02" nginx/00-baat.conf /etc/nginx/conf.d/00-baat.conf; inst 644 root:root "2025-05-19 23:04" nginx/videre.inc /etc/nginx/baat/videre.inc
sed -i 's|^\( *\)application/zip .*|&\n    application/gpx+xml                              gpx;   # turkart|' /etc/nginx/mime.types; grep -q gpx /etc/nginx/mime.types
# monthly report
inst 644 root:root "2024-10-01 10:00" maaned.service /etc/systemd/system/baat-maaned.service; inst 644 root:root "2024-10-01 10:01" maaned.timer /etc/systemd/system/baat-maaned.timer
inst 644 root:root "2025-01-07 18:00" override.conf /etc/systemd/system/baat-maaned.service.d/override.conf
mkdir -p /etc/systemd/system/timers.target.wants; ln -s /etc/systemd/system/baat-maaned.timer /etc/systemd/system/timers.target.wants/baat-maaned.timer
inst 644 root:root "2024-10-01 09:50" baat-maaned.default /etc/default/baat-maaned
inst 755 ingrid:ingrid "2025-01-07 17:50" maanedsrapport /home/ingrid/bin/maanedsrapport.ny; ln -s /home/ingrid/bin/maanedsrapport.ny /usr/local/bin/maanedsrapport
sed '/husk/d' /src/f/maanedsrapport > /home/ingrid/bin/maanedsrapport; chown ingrid:ingrid /home/ingrid/bin/maanedsrapport; chmod 755 /home/ingrid/bin/maanedsrapport
inst 644 root:root "2024-10-01 09:40" rapport.mal /usr/local/share/baat/rapport.mal
iconv -f UTF-8 -t ISO-8859-1 /src/f/mva.xml > /tmp/m; mkdir -p /srv/regnskap/oppsett; mv /tmp/m /srv/regnskap/oppsett/mva.xml; echo 2025-12 > /srv/regnskap/oppsett/periode.txt
printf '#30 4 1 * * regnskap /home/ingrid/bin/maanedsrapport\n' > /etc/cron.d/baat-gammel
chown -R regnskap:regnskap /srv/regnskap; chmod 750 /srv/regnskap
printf 'Passord til modemet: i skuffen\nHusk: npm install MÅ IKKE kjøres på nytt!\n' > /home/ingrid/HUSK.txt; chown ingrid:ingrid /home/ingrid/HUSK.txt; touch -d "2025-05-20 08:20" /home/ingrid/HUSK.txt
