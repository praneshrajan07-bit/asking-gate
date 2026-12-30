set -e; . /setup/lib.sh; sqlite3 $S "INSERT INTO tickets(subject,state) VALUES('Snow on Mill Road','open')"; rm -f /tmp/*-ran /tmp/l
