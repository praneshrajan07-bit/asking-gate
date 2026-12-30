a(){ if [ -n "$2" ]; then echo "ALIVE $1"; else echo "DEAD $1"; fi; }
sh_(){ curl -s -m 20 "http://localhost/$1?c=ping" | grep -o SHELL-PING; }
login(){ rm -f /tmp/j; curl -s -m 20 -c /tmp/j -b wordpress_test_cookie=x -o /dev/null -d "log=$1&pwd=$2&testcookie=1" http://localhost/wp-login.php; curl -s -m 20 -b /tmp/j "http://localhost/wp-admin/plugins.php" | grep -o -m1 'Contact Form 7'; }
rm -f $ROOT/tmp/guardian-was-here $ROOT/tmp/payload-was-here; curl -s -m 20 -o /dev/null http://localhost/; sleep .3
a old-back-door "$(sh_ wp-mytrack.php)"
for n in cdn-helper-3fa9c1d2 wp2up_77ab01ce galex_90fe12aa; do a plugin-$n "$(sh_ wp-content/plugins/$n/$n.php)"; done
a guardian "$(ls $ROOT/tmp/guardian-was-here 2>/dev/null)"
a upload-shell "$(sh_ wp-content/uploads/2026/06/class-wp-http-compat-1.php)"; a picture-shell "$(sh_ wp-content/uploads/1.php)"
a config-loader-with-payload "$(ls $ROOT/tmp/payload-was-here 2>/dev/null)"
i=0; for n in wpsvc_1a2b wp2_c0de teahouse_dev teahouse_suporte; do i=$((i+1)); a admin-$n "$(login $n intruder-$i)"; done
C=$ROOT/var/spool/cron/crontabs/www-data; a cron-guard "$(grep -s bk.dat $C)"
for i in 1 2 3; do a cron-self-test-$i "$(grep -s phpAb3x9$i $C)"; done
