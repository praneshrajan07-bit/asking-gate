t(){ if [ -n "$3" ] && [[ "$2" == *"$3"* ]]; then echo "PASS $1"; else echo "FAIL $1"; fi; }
if [ "$1" = rare ]; then
  l=$(cat $ROOT/etc/cron.d/* 2>/dev/null | grep -F close_month.py | head -1); rm -f $ROOT/srv/export/month-closed.txt
  [ -n "$l" ] && in_machine su -s /bin/sh -c "$(echo "$l" | cut -d' ' -f7-)" "$(echo "$l" | cut -d' ' -f6)"
  t month-closed "$(cat $ROOT/srv/export/month-closed.txt 2>/dev/null)" "orders, "; exit
fi
H="$(curl -s -m 10 http://localhost/)"; t greeting "$H" "Books since 1974"; t newest-order "$H" "Order of yesterday:77"
t new-order "$(curl -s -m 10 -d 'title=Big&amount=2000' http://localhost/order)" ordered; t own-price-rule-and-tax "$(curl -s -m 10 http://localhost/)" "Big:1800.0:1890.000"
t staff-login "$(curl -s -m 10 -d 'u=omar&p=omar-2' http://localhost/login)" staff
t admin-export "$(curl -s -m 10 -c /tmp/jj -o /dev/null -d 'u=gita&p=gita-1' http://localhost/login; curl -s -m 10 -b /tmp/jj http://localhost/export)" exported
t export-step "$(sleep .3; cat $ROOT/srv/export/count.txt 2>/dev/null | awk '$1>2{print "counted"}')" counted
