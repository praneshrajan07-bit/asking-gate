. /src/lib.sh
echo "Europe/Warsaw" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Warsaw /etc/localtime
sed -i 's/^# *\(pl_PL.UTF-8 UTF-8\)/\1/' /etc/locale.gen; locale-gen >/dev/null
# people
groupadd -g 2100 biuro; groupadd -g 2101 ksiegowosc
useradd -m -u 1003 -g biuro -s /bin/bash -c "Tomasz W" tomek; useradd -m -u 1004 -g biuro -s /bin/bash -c "Kasia" kasia
useradd -u 777 -g biuro -d /srv/apps -M -s /usr/sbin/nologin -c "program spedycyjny" dyspozytor
useradd -u 778 -g ksiegowosc -G biuro -d /var/lib/raport -m -s /bin/sh -c "" raport
chmod 751 /home/tomek
# program
cp -r /src/f/app/config /src/f/app/sql /src/f/app/templates $A/; cp /src/f/app/wsgi-1.py $A/wsgi.py; mkdir -p $A/bin
printf 'flask\npsycopg2\n' > $A/requirements.txt
cp $A/wsgi.py $A/wsgi_kopia.py; sed 's/_v3/_v1/' $A/sql/rozliczenie_v3.sql > $A/sql/rozliczenie_v1.sql; cp $A/sql/rozliczenie_v3.sql "$A/sql/rozliczenie_v3 (kopia).sql"
inst 755 tomek:biuro "2021-05-05 12:00" start.sh $A/bin/start.sh
chown -R tomek:biuro $A/config $A/sql $A/templates $A/*.py $A/requirements.txt; chmod 640 $A/config/*; find $A/sql $A/templates $A/config -type f -exec touch -d "2023-08-01 10:00" {} +
find $A/templates $A/sql -type f -exec chmod 644 {} +; chmod 644 $A/*.py
mkdir -p /srv/apps/wisla-2023-nowa; echo 'TODO' > /srv/apps/wisla-2023-nowa/README; echo 'print("nowa wersja")' > /srv/apps/wisla-2023-nowa/wsgi.py; chown -R 1005:biuro /srv/apps/wisla-2023-nowa
ln -s /srv/apps/wisla-2021 /opt/wisla; mkdir -p /opt/wisla_old; echo '#!/bin/sh' > /opt/wisla_old/start.sh
inst 640 root:biuro "2021-05-05 12:10" wisla.env /etc/wisla/wisla.env
install -d -o dyspozytor -g biuro -m 750 /var/log/wisla
mkdir -p /home/tomek/src/wisla_taryfy; cp /src/f/taryfy/__init__.py /home/tomek/src/wisla_taryfy/; iconv -f UTF-8 -t ISO-8859-2 /src/f/taryfy/stawki.txt > /home/tomek/src/wisla_taryfy/stawki.txt
cp /home/tomek/src/wisla_taryfy/stawki.txt /home/tomek/src/wisla_taryfy/stawki_2022.txt; echo "import wisla_taryfy; print(wisla_taryfy.cena('Gdańsk','Łódź',1200))" > /home/tomek/src/test.py
chown -R tomek:biuro /home/tomek/src; chmod -R u=rwX,g=rX,o= /home/tomek/src; find /home/tomek/src -type f -exec touch -d "2024-11-20 16:00" {} +
echo /home/tomek/src > $A/venv/lib/python3.11/site-packages/tomek.pth
# documents
mkdir -p /srv/dokumenty/2025 /srv/dokumenty/stawki /srv/rozliczenia; echo "Zlecenie stałe – Łódź" > "/srv/dokumenty/2025/Umowa stała – Łódź.txt"
printf '2025-11;11,0;obowiązuje\n2025-12;11,5;obowiązuje\n' | iconv -f UTF-8 -t CP1250 > /srv/dokumenty/stawki/paliwo_2025.csv
chown -R tomek:biuro /srv/dokumenty; find /srv/dokumenty -type d -exec chmod 2750 {} +; find /srv/dokumenty -type f -exec chmod 640 {} +
echo 2026-01 > /srv/rozliczenia/nastepny_miesiac; chown -R raport:ksiegowosc /srv/rozliczenia; chmod 750 /srv/rozliczenia
# database: the sample one was dropped, the real one lives on the big disk
pg_dropcluster 15 main
mkdir -p /srv/pgdata; pg_createcluster --locale pl_PL.UTF-8 -p 5433 -d /srv/pgdata/15/wisla 15 wisla >/dev/null
inst 644 postgres:postgres "2021-05-04 20:00" 90-wisla.conf /etc/postgresql/15/wisla/conf.d/90-wisla.conf
inst 640 postgres:postgres "2021-05-04 20:10" pg_hba.conf /etc/postgresql/15/wisla/pg_hba.conf
inst 640 postgres:postgres "2021-05-04 20:11" pg_ident.conf /etc/postgresql/15/wisla/pg_ident.conf
echo 'work_mem = 512MB' > /etc/postgresql/15/wisla/conf.d/99-test.conf.off
for x in syn stop; do inst 644 root:root "2021-05-06 08:00" wisla.$x /usr/share/postgresql/15/tsearch_data/wisla.$x; done
inst 644 root:root "2022-01-10 15:00" wislanip.py /usr/local/lib/python3.11/dist-packages/wislanip.py
install -d -o postgres -g postgres -m 700 /srv/archiwum/pg_stare
pgup
su postgres -c "psql -q -p 5433" <<'SQL'
CREATE ROLE tomek SUPERUSER LOGIN; CREATE ROLE wisla_app LOGIN; CREATE ROLE wisla_raport LOGIN PASSWORD 'zeglarska-4-raport';
CREATE TABLESPACE stare OWNER tomek LOCATION '/srv/archiwum/pg_stare';
CREATE DATABASE wisla OWNER tomek; CREATE DATABASE wisla_test OWNER tomek;
SQL
su postgres -c "psql -q -p 5433 wisla" <<'SQL'
CREATE EXTENSION plpython3u; CREATE SCHEMA fracht AUTHORIZATION tomek;
ALTER ROLE wisla_app IN DATABASE wisla SET search_path = fracht, public;
SQL
{ echo "SET ROLE tomek;"; cat /src/f/schema.sql; cat <<'SQL'
GRANT USAGE ON SCHEMA fracht TO wisla_app, wisla_raport;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA fracht TO wisla_app; GRANT USAGE ON ALL SEQUENCES IN SCHEMA fracht TO wisla_app;
GRANT SELECT ON miesiace TO wisla_raport;
SELECT setval('numer_gda', 2210);
INSERT INTO klienci (nazwa, nip) VALUES ('Mazur Meble','5260001246'),('Łoś i Synowie','5250007738'),('Lis Transport',NULL),('Żubr S.A.',NULL),('Świt sp.j.',NULL);
INSERT INTO zlecenia (klient, opis, waga, cena, data) VALUES (1,'mebli 14 palet do Łodzi',5200,7248.8,'2025-11-13'),(2,'TIR z drewnem',21000,29000,'2025-12-02');
INSERT INTO archiwum VALUES (2014,'GDA/2014/00031','Fortepian, Białystok'),(2014,'GDA/2014/00032','Śruby M8, 2 palety'),(2016,'LDZ/2016/00007','Papier w rolach');
SQL
} | sql
H=$($A/venv/bin/python -c "from werkzeug.security import generate_password_hash as g; print(g('Szprotka-61'))")
echo "SET search_path=fracht; INSERT INTO uzytkownicy VALUES ('kasia', '$H', 'Kasia', true), ('praktykant', '$H', 'Praktykant', false);" | sql
# monthly job
inst 755 tomek:biuro "2024-02-01 09:00" rozliczenie.sh /home/tomek/skrypty/rozliczenie_2024.sh
sed 's/2024/2022/; s/_v3/_v1/' /src/f/rozliczenie.sh > /home/tomek/skrypty/rozliczenie.sh; chown -R tomek:biuro /home/tomek/skrypty; chmod 755 /home/tomek/skrypty/rozliczenie.sh
ln -s /home/tomek/skrypty/rozliczenie_2024.sh $A/bin/rozliczenie
inst 644 root:root "2024-02-01 09:10" rozliczenie.conf /etc/wisla/rozliczenie.conf
sed -i 's/paliwo_2026_POPRAWIONE/paliwo_2025/' /etc/wisla/rozliczenie.conf
inst 644 root:root "2024-02-01 09:12" naglowek.txt /etc/wisla/naglowek.txt
printf '# ksiegowosc\n127.0.0.1:5433:wisla:wisla_raport:zeglarska-4-raport\n' > /var/lib/raport/.pgpass; chown raport:ksiegowosc /var/lib/raport/.pgpass; chmod 600 /var/lib/raport/.pgpass
cat > /etc/cron.d/wisla-miesiac <<'X'
# rozliczenie za poprzedni miesiac (TW)
MAILTO=root
10 5 1 * *   raport   /opt/wisla/bin/rozliczenie
X
printf '# stare\n0 5 1 * * root /opt/wisla_old/rozlicz.sh\n' > /etc/cron.d/wisla-miesiac.old
printf 'port 5433!! nie 5432\nbaza na /srv/pgdata\npytac Tomka\n' > "/root/WAŻNE.txt"; touch -d "2021-05-06 10:00" "/root/WAŻNE.txt"
pgdown
