set -e; . /setup/lib.sh; up; echo "INSERT INTO orders(title,amount,day) VALUES ('Summer book',240,'2026-07-01');" | q; down
printf 'def net(x):\n    return round(x * 0.9, 2) if x > 1000 else round(x, 2)\n' > $B/pricing.py
