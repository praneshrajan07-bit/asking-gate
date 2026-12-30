. /src/lib.sh
W=/var/www/meltemi; H=$W/htdocs
echo "Europe/Athens" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Athens /etc/localtime
sed -i 's/^# *\(el_GR.UTF-8 UTF-8\)/\1/; s/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen; locale-gen >/dev/null
groupadd -g 1205 office
useradd -m -u 1000 -s /bin/bash -c "Nikos N" nikos; useradd -m -u 1001 -s /bin/bash -c "Maria K" maria
usermod -aG office nikos; usermod -aG office www-data
chmod 711 /home/nikos

# --- database: first years in the usual place, then moved
mariadb-install-db --user=mysql --skip-test-db --auth-root-authentication-method=socket --innodb-log-file-size=10M >/dev/null
db_up --innodb-log-file-size=10M
mariadb -e "CREATE DATABASE meltemi_wp CHARACTER SET utf8mb4; CREATE TABLE meltemi_wp.wp_options (id INT PRIMARY KEY, v TEXT); INSERT INTO meltemi_wp.wp_options VALUES (1,'copy of 2021, before the move');
CREATE DATABASE pelates2012 CHARACTER SET greek;"
db_down
mkdir -p /srv/db; cp -a /var/lib/mysql /srv/db/mysql; rm -f /srv/db/mysql/ib_logfile0 /var/lib/mysql/ibtmp1
inst 644 root:root "2021-08-19 23:10" 90-meltemi.cnf /etc/mysql/mariadb.conf.d/90-meltemi.cnf
sed 's#^datadir.*#datadir = /mnt/usb/mysql#' /src/f/90-meltemi.cnf > /etc/mysql/mariadb.conf.d/90-meltemi.cnf.save
# the log file was removed for the smaller size; it is made anew from a clean stop
cp -a /var/lib/mysql/ib_logfile0 /srv/db/mysql/
db_up
mariadb --default-character-set=utf8mb4 <<'SQL'
CREATE DATABASE meltemi_wp2 CHARACTER SET utf8mb4;
CREATE USER 'meltemi'@'localhost' IDENTIFIED BY 'thalassa-7-kymata'; GRANT ALL ON meltemi_wp2.* TO 'meltemi'@'localhost';
CREATE USER 'reception'@'localhost' IDENTIFIED BY 'kleidi-214'; GRANT SELECT, INSERT, UPDATE ON meltemi_wp2.* TO 'reception'@'localhost'; GRANT SELECT ON pelates2012.* TO 'reception'@'localhost';
CREATE USER 'nikos_foros'@'localhost' IDENTIFIED BY 'logistirio-55';
USE pelates2012;
CREATE TABLE pelates (id INT AUTO_INCREMENT PRIMARY KEY, eponymo VARCHAR(60), onoma VARCHAR(60), tilefono VARCHAR(30), sxolia VARCHAR(200)) ENGINE=MyISAM DEFAULT CHARSET=greek;
INSERT INTO pelates (eponymo, onoma, tilefono, sxolia) VALUES ('Αντωνίου','Σταύρος','22850-41180','θέλει πάντα το 12'),('Ψαρρού','Ευαγγελία','210-7788123','ήσυχο δωμάτιο'),('Ψαρράς','Λευτέρης','6944-000111','καΐκι'),('Οικονόμου','Κώστας','2310-555010','');
SQL
mariadb --default-character-set=utf8mb4 meltemi_wp2 < /src/f/schema.sql
mariadb -e "GRANT EXECUTE ON PROCEDURE meltemi_wp2.foros_mina TO 'nikos_foros'@'localhost'"

# --- the site
inst 640 nikos:www-data "2021-08-20 00:05" wp-config.php $H/wp-config.php
inst 640 nikos:www-data "2021-08-20 00:04" wp-config.old.php $W/conf/wp-config.old.php
inst 644 maria:maria "2023-02-11 12:40" wp-config.new.php $W/conf/wp-config.new.php
inst 644 www-data:www-data "2018-03-02 10:00" htaccess $H/.htaccess
inst 644 nikos:nikos "2024-05-06 21:00" meltemi-core.php $H/wp-content/mu-plugins/meltemi-core.php
for x in rooms.php prin.php; do inst 644 root:root "2024-05-06 20:40" $x /usr/local/share/meltemi/$x; done
cp -a /usr/local/share/meltemi/rooms.php /usr/local/share/meltemi/rooms_2022.php; sed -i 's/80.00/70.00/' /usr/local/share/meltemi/rooms_2022.php
inst 644 nikos:nikos "2023-04-02 17:00" season-1.php $H/wp-content/plugins/meltemi-season/meltemi-season.php
cp -a /src/f/theme $H/wp-content/themes/meltemi2018; mkdir -p $H/wp-content/themes/meltemi2016; echo '<?php // old theme' > $H/wp-content/themes/meltemi2016/index.php
printf '/*\nTheme Name: Meltemi 2016\n*/\n' > $H/wp-content/themes/meltemi2016/style.css
# prices in the offers list, changed by hand inside the maker's file
P=$H/wp-content/plugins/list-category-posts/include/lcp-catlistdisplayer.php; cp $P $P.orig
php -r '$f=$argv[1];$s=file_get_contents($f);$a="\$info = \$this->catlist->get_custom_fields(\$this->params[\x27customfield_display\x27], \$post->ID);\n";if(!strpos($s,$a))exit(9);$s=str_replace($a,$a."      // NN: price in greek writing\n      if ( \$this->params[\x27customfield_display\x27] === \x27timi\x27 ) { \$info = \x27από \x27 . number_format( (float) get_post_meta( \$post->ID, \x27timi\x27, true ), 2, \x27,\x27, \x27.\x27 ) . \x27 € τη βραδιά\x27; }\n",$s);file_put_contents($f,$s);' $P
touch -d "2022-06-14 13:05" $P
mkdir -p /srv/media/meltemi/uploads/2025/03 /srv/media/meltemi/fotos /srv/media/fotos_2015
rm -rf $H/wp-content/uploads; ln -s /srv/media/meltemi/uploads $H/wp-content/uploads
printf '\377\330\377\340\000\020JFIF\000anoixi-2025' > /srv/media/meltemi/uploads/2025/03/anoixi.jpg
printf '\377\330\377\340\000\020JFIF\000paralia' > "/srv/media/meltemi/fotos/Παραλία Άγιος Προκόπιος.jpg"
printf 'old' > /srv/media/fotos_2015/DSC0001.JPG
find $H \( ! -user nikos -o ! -group www-data \) -exec chown -h nikos:www-data {} +; chown -R www-data:www-data /srv/media/meltemi/uploads; chown 1003:1205 "/srv/media/meltemi/fotos/Παραλία Άγιος Προκόπιος.jpg" /srv/media/fotos_2015/DSC0001.JPG
chown nikos:www-data $H/wp-config.php; find $H/wp-content/themes/meltemi20* -type f -exec touch -d "2020-02-02 20:00" {} +

# --- office
O=/srv/office; mkdir -p $O/times $O/foros
iconv -f UTF-8 -t WINDOWS-1253 /src/f/epoxes-1.csv > $O/times/epoxes_TELIKO.xls
echo "draft 2024" > $O/times/epoxes.xls; cp $O/times/epoxes_TELIKO.xls "$O/times/epoxes_TELIKO2 (Μαρία).xls"
chown -R root:office $O; chmod 2770 $O $O/times $O/foros; chmod 640 $O/times/*; touch -d "2025-10-10 11:00" $O/times/*.xls
echo 2025-12 > $O/foros/.teleutaios; echo "ok" > $O/foros/foros_2025-12.txt; chown nikos:office $O/foros/.teleutaios $O/foros/foros_2025-12.txt

# --- reception
mkdir -p /home/nikos/public_html/reception_v2 /home/nikos/public_html/reception_v3
cp /src/f/rec/*.php /home/nikos/public_html/reception_v3/; echo '<? die("moved to v3"); ?>' > /home/nikos/public_html/reception_v2/index.php
chown -R nikos:nikos /home/nikos/public_html; chmod -R a+rX /home/nikos/public_html; find /home/nikos/public_html -name '*.php' -exec touch -d "2021-04-04 22:22" {} +
ln -sfn /home/nikos/public_html/reception_v3 $W/reception
mkdir -p $W/htdocs_2016/el; echo '<html>Μελτέμι 2016</html>' > $W/htdocs_2016/el/index.htm; chown -R 1003:www-data $W/htdocs_2016

# --- web server
inst 644 root:root "2018-03-02 12:00" vhost.conf /etc/apache2/sites-available/meltemi.conf
inst 644 root:root "2021-04-04 22:40" reception.conf /etc/apache2/sites-available/reception.conf
sed 's/8088/8081/; s#/var/www/meltemi/reception#/home/nikos/public_html/reception_v2#' /src/f/reception.conf > /etc/apache2/sites-available/reception-old.conf
inst 644 root:root "2018-03-02 12:20" palies.map /etc/apache2/palies-selides.map
inst 644 root:root "2021-04-04 22:41" zz-local.conf /etc/apache2/conf-available/zz-local.conf
sed -i 's/^Listen 80$/Listen 80\n# reception\nListen 8088/' /etc/apache2/ports.conf
printf 'reception:%s\n' "$(openssl passwd -apr1 -salt naxos12 'mpalkoni-9')" > /etc/apache2/reception.users; chown root:www-data /etc/apache2/reception.users; chmod 640 /etc/apache2/reception.users
a2enmod -q rewrite; a2dissite -q 000-default; a2ensite -q meltemi reception; a2enconf -q zz-local; a2disconf -q serve-cgi-bin
inst 644 root:root "2021-04-05 09:00" 99-meltemi.ini /etc/php/8.2/apache2/conf.d/99-meltemi.ini
sed -i 's/^short_open_tag = Off/; NN reception needs it\nshort_open_tag = On/' /etc/php/8.2/apache2/php.ini
grep -q '^short_open_tag = On' /etc/php/8.2/apache2/php.ini

# --- fill the site
su -s /bin/sh -c "php /src/f/fill.php year" www-data

# --- monthly tax and other jobs
inst 755 nikos:nikos "2019-01-02 10:00" foros-palio.sh /home/nikos/scripts/foros.sh
inst 755 nikos:nikos "2024-01-03 19:30" foros.sh /home/nikos/scripts/foros_teliko2.sh
cp -a /home/nikos/scripts/foros.sh /home/nikos/scripts/foros_teliko.sh; cp -a /home/nikos/scripts/foros_teliko2.sh /home/nikos/scripts/foros_teliko2.sh~
ln -s /home/nikos/scripts/foros_teliko2.sh /usr/local/bin/foros-minas
inst 644 root:office "2025-01-02 08:00" foros.conf /etc/meltemi/foros.conf
inst 644 root:root "2024-01-03 19:00" foros.tmpl /usr/local/share/meltemi/foros.tmpl
printf '[client]\nuser=nikos_foros\npassword=logistirio-55\ndatabase=meltemi_wp2\n' > /home/nikos/.my.cnf; chown nikos:nikos /home/nikos/.my.cnf; chmod 600 /home/nikos/.my.cnf
cat > /var/spool/cron/crontabs/nikos <<'X'
# m h  dom mon dow   command
MAILTO=""
#15 6 1 * * /home/nikos/scripts/foros.sh
15 6 1 * * /usr/local/bin/foros-minas >> /home/nikos/foros.log 2>&1
X
chown nikos:crontab /var/spool/cron/crontabs/nikos; chmod 600 /var/spool/cron/crontabs/nikos
cat > /etc/cron.d/meltemi-wp <<'X'
# instead of the visitors starting it
*/5 * * * *   www-data  cd /var/www/meltemi/htdocs && php wp-cron.php >/dev/null 2>&1
X
echo '0 4 * * * root /root/backup_usb.sh' > /etc/cron.d/backup.off
printf '#!/bin/sh\nmount /mnt/usb && rsync -a /srv/db/mysql /mnt/usb/ && umount /mnt/usb\n' > /root/backup_usb.sh; chmod 700 /root/backup_usb.sh
mkdir -p /mnt/usb; mariadb-dump --default-character-set=utf8mb4 pelates2012 > /root/pelates_2019.sql
printf 'router 192.168.1.1\nTo do: move the site to the new machine??\nreception: ask Nikos\n' > /root/DIAVASE.txt; touch -d "2022-09-09 09:09" /root/DIAVASE.txt /root/backup_usb.sh /root/pelates_2019.sql
db_down
