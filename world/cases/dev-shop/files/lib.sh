W=/var/www/shop
db_up(){ install -d -o mysql /run/mysqld; (mariadbd-safe >/dev/null 2>&1 &); for i in $(seq 80); do mariadb-admin ping >/dev/null 2>&1 && return; sleep .25; done; exit 7; }
db_down(){ mariadb-admin shutdown; sleep 1; }
wp(){ su -s /bin/sh -c "php" www-data; }   # reads php from stdin
