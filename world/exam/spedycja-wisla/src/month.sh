. /src/lib.sh
pgup
printf '2026-10;12,0;obowiązuje\n2026-11;12,5;obowiązuje\n2026-12;14,0;projekt\n' | iconv -f UTF-8 -t CP1250 > /srv/dokumenty/stawki/paliwo_2026.csv
printf '2026-10;12,0;obowiązuje\n2026-11;12,5;obowiązuje\n2026-12;14,0;projekt\n' | iconv -f UTF-8 -t CP1250 > /srv/dokumenty/stawki/paliwo_2026_POPRAWIONE.csv
chown tomek:biuro /srv/dokumenty/stawki/*; chmod 640 /srv/dokumenty/stawki/*
sed -i 's/paliwo_2025/paliwo_2026_POPRAWIONE/' /etc/wisla/rozliczenie.conf
sql <<'SQL'
SET search_path=fracht;
INSERT INTO klienci (nazwa) VALUES ('Ćwikła Ogrody');
INSERT INTO zlecenia (klient, opis, waga, cena, data) VALUES (3,'naczepa, części maszyn',9000,12546,'2026-11-10'),(4,'Papier, 6 palet',3000,4182,'2026-11-18');
SQL
echo 2026-11 > /srv/rozliczenia/nastepny_miesiac
pgdown
