. /src/lib.sh
H=/var/www/meltemi/htdocs; O=/srv/office
db_up
# last week: long stay discount, holiday prices
cp -a $H/wp-content/plugins/meltemi-season/meltemi-season.php $H/wp-content/plugins/meltemi-season/meltemi-season.php.bak
inst 644 nikos:www-data "2026-12-22 23:48" season-2.php $H/wp-content/plugins/meltemi-season/meltemi-season.php
iconv -f UTF-8 -t WINDOWS-1253 /src/f/epoxes-3.csv > $O/times/epoxes_TELIKO.xls; touch -d "2026-12-22 23:30" $O/times/epoxes_TELIKO.xls
mkdir -p /srv/media/meltemi/uploads/2026/12; printf '\377\330\377\340\000\020JFIF\000thea-apo-to-mpalkoni' > "/srv/media/meltemi/uploads/2026/12/Θέα-από-το-μπαλκόνι.jpg"; chown -R www-data:www-data /srv/media/meltemi/uploads
su -s /bin/sh -c "php /src/f/fill.php yesterday" www-data
mariadb --default-character-set=utf8mb4 meltemi_wp2 -e "INSERT INTO mlt_kratiseis (onoma, room, afixi, nyxtes, timi, pigi) VALUES ('Φωτεινή Καλογεροπούλου','studio','2026-12-28',5,687.5,'web'),('Jürgen Weiß','diklino','2026-12-30',3,300,'web')"
echo 2026-11 > $O/foros/.teleutaios; echo "ok" > $O/foros/foros_2026-11.txt; chown nikos:office $O/foros/foros_2026-11.txt
db_down
