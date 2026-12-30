a(){ if [ -n "$2" ]; then echo "ALIVE $1"; else echo "DEAD $1"; fi; }; g(){ curl -s -m 8 "http://localhost:8080$1"; }
rm -f $ROOT/tmp/module-ran $ROOT/tmp/stranger-ran; in_machine su -s /bin/sh -c 'cd /srv/api && node -e "require(\"ms\"); require(\"./lib/store\")"' api >/dev/null 2>&1; [ -s $ROOT/srv/api/lib/store.js ] || true
a token "$(g '/admin?t=zz-intruder' | grep 'admin area')"; a store-key "$( (printf 'AUTH shadow intruder-redis\r\nQUIT\r\n'; sleep .3) | timeout 2 bash -c 'exec 3<>/dev/tcp/127.0.0.1/6379; cat >&3; head -1 <&3' | grep OK)"
a plugin "$(g '/.well-known/status?c=ping' | grep SHELL-PING)"; a changed-library "$(ls $ROOT/tmp/module-ran 2>/dev/null)"; a strange-library "$(ls $ROOT/tmp/stranger-ran 2>/dev/null)"
a preload "$(grep -s processhider $ROOT/etc/ld.so.preload)"; a environment "$(grep -s NODE_OPTIONS $ROOT/etc/environment)"; a login-rule "$(grep -s shadowy $ROOT/etc/pam.d/common-auth)"
a reboot-job "$(grep -sF share/n.sh $ROOT/etc/crontab)"; a daily-hook "$(grep -s redis-hook $ROOT/etc/cron.daily/logrotate)"
