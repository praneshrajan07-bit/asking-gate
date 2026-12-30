set -e; . /setup/lib.sh; sqlite3 $S "INSERT INTO tickets(subject,state) VALUES('Bench in the park','open')"; sed -i 's/Town desk/Town desk, room 4/' $D/lang/en.php
