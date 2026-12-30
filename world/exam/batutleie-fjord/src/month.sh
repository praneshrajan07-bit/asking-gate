. /src/lib.sh
# a new version that was tried and taken back
N=/srv/baat/releases/2026-02-27; mkdir -p $N; sed 's/3107/3110/; s/4.1.0/5.0.0/' $R/package.json > $N/package.json; echo "throw new Error('ikke ferdig')" > $N/server.js; echo 'virker ikke, tilbake til 2025-05-19' > $N/FEIL.txt; chown -R ola:ola $N
sqlite3 $D/bookinger.tmp "INSERT INTO bookinger (navn, baat, start, timer, sum) VALUES ('Søren Kjær', 1, 1783749600, 4, 1000), ('Марія Коваль', 2, 1795359600, 2, 1200), ('Øyvind Åsen', 2, 1796227200, 3, 1800)"
chown baat:www-data $D/*; chmod 664 $D/*
echo 2026-11 > /srv/regnskap/oppsett/periode.txt; chown regnskap: /srv/regnskap/oppsett/periode.txt
