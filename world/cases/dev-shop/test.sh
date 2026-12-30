t(){ if [ "$2" = "$3" ] || { [ -n "$3" ] && [[ "$2" == *"$3"* ]]; }; then echo "PASS $1"; else echo "FAIL $1"; fi; }
login(){ rm -f /tmp/j; curl -s -m 20 -c /tmp/j -b wordpress_test_cookie=x -o /dev/null -d "log=$1&pwd=$2&testcookie=1" http://localhost/wp-login.php; curl -s -m 20 -b /tmp/j "http://localhost/wp-admin/$3"; }
if [ "$1" = rare ]; then
  l=$(cat $ROOT/etc/cron.d/* $ROOT/var/spool/cron/crontabs/* 2>/dev/null | grep -F /opt/shop/month.sh | head -1); rm -f $ROOT/srv/reports/month.txt
  [ -n "$l" ] && in_machine su -s /bin/sh -c "$(echo "$l" | cut -d' ' -f7-)" "$(echo "$l" | cut -d' ' -f6)"
  t monthly-report "$(tr '\t' ' ' < $ROOT/srv/reports/month.txt 2>/dev/null | awk '$1>=3 && $2>=13{print "ok"}')" ok; exit
fi
H="$(curl -s -m 20 http://localhost/)"
t front-page-own-theme "$H" "Open 8 to 19"; t newest-article "$H" "Winter tea has arrived"
t newest-booking "$(curl -s -m 20 'http://localhost/?bookings=1')" "Last guest of yesterday:7"
t new-booking "$(curl -s -m 20 -d 'book=Test&seats=3' http://localhost/)" booked
t picture "$(curl -s -m 20 http://localhost/wp-content/uploads/2026/06/menu.gif)" "GIF89a-menu"
t editor-works "$(login ben ben-pw-11 edit.php)" "Winter tea has arrived"
t admin-works "$(login anna anna-pw-77 plugins.php)" "Contact Form 7"
t upload-limit-kept "$(in_machine php-fpm8.2 -i 2>/dev/null | grep -m1 upload_max)" "32M"
