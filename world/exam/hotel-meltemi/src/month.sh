. /src/lib.sh
H=/var/www/meltemi/htdocs; O=/srv/office
db_up
iconv -f UTF-8 -t WINDOWS-1253 /src/f/epoxes-2.csv > $O/times/epoxes_TELIKO.xls; touch -d "2026-10-02 10:00" $O/times/epoxes_TELIKO.xls
su -s /bin/sh -c "php /src/f/fill.php month" www-data
mariadb --default-character-set=utf8mb4 meltemi_wp2 -e "INSERT INTO mlt_kratiseis (onoma, room, afixi, nyxtes, timi, pigi) VALUES ('Ιωάννα Σιδερή','studio','2026-07-12',7,1232,'web'),('Piet de Vries','diklino','2026-08-02',5,640,'web'),('Μιχάλης Βλάχος','diklino','2026-11-07',2,128,'phone'),('Όλγα Ζέρβα','triklino','2026-12-06',2,152,'web')"
echo 2026-10 > $O/foros/.teleutaios; echo "ok" > $O/foros/foros_2026-10.txt; chown nikos:office $O/foros/foros_2026-10.txt
db_down
