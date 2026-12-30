#!/bin/sh
# start programu spedycyjnego. TW 2021
set -a; . /etc/wisla/wisla.env; set +a
cd /opt/wisla || exit 1
exec venv/bin/gunicorn -w 2 -b 0.0.0.0:8000 --access-logfile "$WISLA_LOG/access.log" wsgi:app
