A=/srv/api; up(){ (redis-server /etc/redis/redis.conf --daemonize yes >/dev/null); for i in $(seq 40); do R ping 2>/dev/null | grep -q PONG && return; sleep .1; done; exit 7; }
own(){ chown -R redis: /var/lib/redis /var/log/redis; }
R(){ redis-cli -a kurier-7 --no-auth-warning "$@"; }; down(){ R shutdown save 2>/dev/null || true; sleep .3; own; }
