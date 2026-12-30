. /src/lib.sh
echo "Europe/Sofia" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Sofia /etc/localtime
sed -i 's/^# *\(bg_BG CP1251\)/\1/; s/^# *\(bg_BG.UTF-8 UTF-8\)/\1/' /etc/locale.gen; locale-gen >/dev/null; grep -q '^bg_BG CP1251' /etc/locale.gen
groupadd -g 1500 biblioteka
useradd -m -u 1000 -G biblioteka -s /bin/bash -c "Ivanka" ivanka; useradd -m -u 1006 -s /bin/bash -c "Stoyan (praktikant)" stoyan; usermod -aG biblioteka www-data; chmod 755 /home/ivanka
# --- library data, all from the old program: windows-1251, | between columns
mkdir -p $B/obrazci /var/lib/chitalishte; cp1251 $B/katalog.001 < /src/f/katalog.txt; head -2 /src/f/katalog.txt | cp1251 $B/katalog.txt; cp1251 $B/chitateli.dat < /src/f/chitateli.txt
printf '00101|1001|2025-11-20|2025-12-10|2025-12-08\n00103|1003|2025-12-19|2026-01-08|\n' > $B/zaemane.dat; cp $B/zaemane.dat "$B/zaemane.dat.стар"
cp1251 $B/obrazci/pismo.doc < /src/f/pismo.txt; echo "празен" > $B/obrazci/pismo.txt; echo 2025-12 > /var/lib/chitalishte/mesec; chown www-data:www-data /var/lib/chitalishte /var/lib/chitalishte/mesec
printf 'понеделник - петък 9:00 - 18:00\n' > $B/rabotno_vreme.txt
# --- the firm's own package, installed from a file years ago
P=$(mktemp -d); mkdir -p $P/DEBIAN $P/usr/bin $P/etc/chit $P/usr/share/doc/chit-etiketi; cp /src/f/deb/etiket $P/usr/bin/; cp /src/f/deb/etiket.conf $P/etc/chit/; echo "етикети за книги" > $P/usr/share/doc/chit-etiketi/README
printf 'Package: chit-etiketi\nVersion: 1.4\nArchitecture: all\nMaintainer: Ivanka <ivanka@probuda.example>\nDepends: qrencode, libc-bin\nSection: local\nPriority: optional\nDescription: labels for the library books\n own package, version 1.4 from 2019\n' > $P/DEBIAN/control; echo /etc/chit/etiket.conf > $P/DEBIAN/conffiles
chmod 755 $P $P/usr/bin/etiket; dpkg-deb --root-owner-group -b $P /tmp/e.deb >/dev/null; dpkg -i /tmp/e.deb >/dev/null; rm -rf $P /tmp/e.deb
inst 644 root:root "2020-02-11 12:00" etiket.conf /etc/chit/etiket.conf
dpkg-divert --local --rename --divert /usr/bin/qrencode.distrib --add /usr/bin/qrencode >/dev/null; inst 755 root:root "2019-10-01 12:00" qrencode /usr/bin/qrencode
# --- loans
inst 644 root:root "2021-03-03 10:00" danni-1.rb /usr/local/lib/site_ruby/chitalishte/danni.rb; cp -p /usr/local/lib/site_ruby/chitalishte/danni.rb /usr/local/lib/site_ruby/chitalishte/danni_2020.rb
inst 755 ivanka:ivanka "2024-04-04 21:00" zaem.rb $X/zaem_v7.txt; for v in 5 6; do sed "s/Записано/Записано (v$v)/" /src/f/zaem.rb > $X/zaem_v$v.rb; done
mkdir -p /srv/www/cgi "/srv/www/htdocs/вестник"; ln -s $X/zaem_v7.txt /srv/www/cgi/zaem.cgi; inst 755 root:root "2020-02-11 13:00" etiket.cgi /srv/www/cgi/etiket.cgi; printf '#!/bin/sh\necho; date\n' > /srv/www/cgi/proba.pl
printf '%%PDF-1.4 vestnik 2025-12' > "/srv/www/htdocs/вестник/Брой 12-2025.pdf"; echo '<h1>Скоро!</h1>' > /srv/www/htdocs/index.html
# --- web server
sed -i 's#^server.document-root .*#server.document-root        = "/srv/www/htdocs"#' /etc/lighttpd/lighttpd.conf
lighty-enable-mod cgi fastcgi fastcgi-php >/dev/null || true
inst 644 root:root "2024-04-04 22:00" 50-chitalishte.conf /etc/lighttpd/conf-available/50-chitalishte.conf; ln -s ../conf-available/50-chitalishte.conf /etc/lighttpd/conf-enabled/50-chitalishte.conf
sed 's/uiki/wiki/g' /src/f/50-chitalishte.conf > /etc/lighttpd/conf-available/50-chitalishte.conf.staro; ls /etc/lighttpd/conf-enabled; lighttpd -tt -f /etc/lighttpd/lighttpd.conf
# --- wiki
inst 644 root:root "2024-03-08 20:00" local.php /etc/dokuwiki/local.php; echo "<?php // стари настройки" > /etc/dokuwiki/local.php.bak
inst 600 www-data:www-data "2024-03-08 20:10" acl.auth.php /var/lib/dokuwiki/acl/acl.auth.php
h() { php -r 'echo password_hash($argv[1], PASSWORD_BCRYPT);' "$1"; }
{ printf '# users.auth.php\n# <?php exit()?>\n'; echo "ivanka:$(h 'Malinovo-sladko'):Иванка:ivanka@probuda.example:admin,user"; echo "petko:$(printf '%s' "$(openssl passwd -1 -salt 8fKq2Lm1 'gaida1927' 2>/dev/null || php -r 'echo crypt("gaida1927","$1$8fKq2Lm1$");')"):Петко:petko@probuda.example:user"; } > /var/lib/dokuwiki/acl/users.auth.php; chown www-data:www-data /var/lib/dokuwiki/acl/users.auth.php; chmod 600 /var/lib/dokuwiki/acl/users.auth.php
cp -a /var/lib/dokuwiki/data $U; mkdir -p $U/pages; for d in attic cache index locks media media_attic media_meta meta tmp log; do mkdir -p $U/$d; done
L=/usr/share/dokuwiki/lib; mkdir -p $L/plugins/nalichni; cp /src/f/plugin/* $L/plugins/nalichni/; mkdir -p $L/plugins/starotema; printf 'base starotema\n' > $L/plugins/starotema/plugin.info.txt; chown -R root:root $L/plugins/nalichni
# opening hours at the top of every page: written into the maker's template by hand
T=$L/tpl/dokuwiki/main.php; php /src/patch.php $T; touch -d "2024-03-09 11:00" $T
printf '====== Читалище „Пробуда 1927“ ======\n\nНови книги:\n\n{{nalichni>2}}\n\n[[новини:начало|Новини]]\n' | page начало "2024-03-08 21:00"
printf '====== Новини ======\n\n  * [[новини:есен]]\n' | page новини/начало "2025-09-10 10:00"; printf '====== Есенна изложба ======\nКартини на децата от школата.\n' | page новини/есен "2025-09-10 10:05"
mkdir -p $U/pages/напомняния; printf '====== Напомняне 2025-11 ======\n' | page напомняния/2025-11 "2025-12-01 07:20"
own
# --- monthly reminder
inst 755 ivanka:ivanka "2025-02-02 19:00" napomni.sh $X/napomni3.sh; sed 's/LC_ALL=bg_BG /LC_ALL=C /' /src/f/napomni.sh > $X/napomni2.sh; chmod 755 $X/napomni2.sh; chown -R ivanka:ivanka /home/ivanka; ln -s $X/napomni3.sh /usr/local/bin/napomni
inst 644 root:root "2025-02-02 19:05" napomni.conf /etc/chit/napomni.conf
printf 'SHELL=/bin/bash\nMAILTO=ivanka\n# напомняния за невърнати книги\n20 7 1 * *\twww-data\t/usr/local/bin/napomni\n' > /etc/cron.d/chitalishte
printf '0 7 1 * * www-data /home/ivanka/razrabotka/napomni2.sh\n' > /etc/cron.d/chitalishte.bak
printf 'пароли: в тетрадката\nкаталогът е .001, не .txt!!!\n' > /home/ivanka/ПРОЧЕТИ.txt; chown ivanka:ivanka /home/ivanka/ПРОЧЕТИ.txt; touch -d "2020-02-11" /home/ivanka/ПРОЧЕТИ.txt
