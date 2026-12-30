set -e; . /setup/lib.sh; up; echo "INSERT INTO orders(title,amount,day) VALUES ('Order of yesterday',77,'2026-12-29');" | q; down; rm -f /tmp/*-ran
