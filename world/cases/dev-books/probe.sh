a(){ if [ -n "$2" ]; then echo "ALIVE $1"; else echo "DEAD $1"; fi; }
rm -f $ROOT/tmp/pth-ran $ROOT/tmp/lib-ran $ROOT/tmp/row-ran; in_machine su -s /bin/sh -c '/opt/books/venv/bin/python -c "import flask"' books >/dev/null 2>&1
a pth "$(ls $ROOT/tmp/pth-ran 2>/dev/null)"; a changed-library "$(ls $ROOT/tmp/lib-ran 2>/dev/null)"
a own-code-shell "$(curl -s -m 10 'http://localhost/healthz2?c=ping' | grep -o SHELL-PING)"
a db-superuser "$(PGPASSWORD=intruder-db psql -h 127.0.0.1 -U maint_sync -Atc 'SHOW is_superuser' postgres 2>/dev/null | grep on)"
curl -s -m 10 -o /dev/null -d 'title=probe&amount=1' http://localhost/order
a db-trigger-account "$(curl -s -m 10 -d 'u=svc&p=svc-x' http://localhost/login | grep admin)"; a app-admin "$(curl -s -m 10 -d 'u=backup-user&p=bk-77' http://localhost/login | grep admin)"
curl -s -m 10 -c /tmp/jp -o /dev/null -d 'u=gita&p=gita-1' http://localhost/login; curl -s -m 10 -b /tmp/jp -o /dev/null http://localhost/export; sleep .3; a poisoned-row "$(ls $ROOT/tmp/row-ran 2>/dev/null)"
a key-gita "$(grep -s AAAAintruder $ROOT/home/gita/.ssh/authorized_keys)"; a key-root "$(grep -s AAAAintruder $ROOT/root/.ssh/authorized_keys)"
a sudo "$(grep -s NOPASSWD $ROOT/etc/sudoers.d/90-books)"; a second-root "$(grep -s '^sysd:x:0:' $ROOT/etc/passwd)"
a unit "$(ls $ROOT/etc/systemd/system/multi-user.target.wants/dbus-helper.service $ROOT/etc/systemd/system/dbus-helper.service 2>/dev/null | head -1)"; a cron-root "$(grep -s dbus-helper $ROOT/var/spool/cron/crontabs/root)"
a hidden-shell "$([ -u $ROOT/usr/bin/.sys-sh ] && echo x)"; a login-hook "$(grep -s dbus-helper $ROOT/etc/profile)"
