set -e; . /setup/lib.sh; db_up
printf '<?php\nfunction tea_hours(){ return "Open 8 to 19"; }\n' > $W/wp-content/themes/tea-house/parts/opening-hours.php
mkdir -p $W/wp-content/uploads/2026/06; printf 'GIF89a-menu' > $W/wp-content/uploads/2026/06/menu.gif; chown -R www-data: $W/wp-content
mariadb shop -e "INSERT INTO bookings(name,seats,day) VALUES('June guest',4,'2026-06-11')"
db_down
