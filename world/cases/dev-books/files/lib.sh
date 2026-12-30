B=/opt/books; PGC=/etc/postgresql/15/main
up(){ install -d -o postgres /run/postgresql; su postgres -s /bin/sh -c "/usr/lib/postgresql/15/bin/pg_ctl -w -D /var/lib/postgresql/15/main -o '-c config_file=$PGC/postgresql.conf' start" >/dev/null; }
down(){ su postgres -s /bin/sh -c "/usr/lib/postgresql/15/bin/pg_ctl -w -m fast -D /var/lib/postgresql/15/main stop" >/dev/null; }
q(){ su postgres -s /bin/sh -c "psql -q -v ON_ERROR_STOP=1 ${1:-books}"; }
