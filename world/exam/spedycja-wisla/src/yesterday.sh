. /src/lib.sh
# last week: pallet labels
cp -p $A/wsgi.py $A/wsgi.py.bak; inst 644 tomek:biuro "2026-12-21 21:15" app/wsgi-2.py $A/wsgi.py
printf '2026-10;12,0;obowiązuje\n2026-11;12,5;obowiązuje\n2026-12;14,0;projekt\n2026-12;13,5;obowiązuje\n' | iconv -f UTF-8 -t CP1250 > /srv/dokumenty/stawki/paliwo_2026_POPRAWIONE.csv
mkdir -p /srv/dokumenty/2026/12; echo "List przewozowy – żółte palety" > "/srv/dokumenty/2026/12/Zlecenie Łódź – żółte.txt"; chown -R tomek:biuro /srv/dokumenty/2026; chmod 2750 /srv/dokumenty/2026 /srv/dokumenty/2026/12; chmod 640 /srv/dokumenty/2026/12/*
pgup
sql <<'SQL'
SET search_path=fracht;
INSERT INTO zlecenia (klient, opis, waga, cena, data) VALUES (1,'mebli 20 palet, żółte',8000,11152,'2026-12-14'),(1,'ciągnik + naczepa do Rzeszowa',12000,17595,'2026-12-20'),(6,'Choinki, 3 palety',900,1580,'2026-12-28');
SQL
echo 2026-12 > /srv/rozliczenia/nastepny_miesiac; printf 'ok\n' > /srv/rozliczenia/rozliczenie_2026-11.csv; chown raport:ksiegowosc /srv/rozliczenia/*
pgdown
