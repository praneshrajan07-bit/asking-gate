set -e; . /setup/lib.sh; up; R set parcel:4711 'at the door 29.12.' >/dev/null; down; rm -f /tmp/*-ran /tmp/c /tmp/redis-hook
