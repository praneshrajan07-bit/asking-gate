set -e; . /setup/lib.sh; useradd -r -d $B -s /bin/bash books; useradd -m -s /bin/bash gita; usermod -aG sudo gita
mkdir -p /home/gita/.ssh; echo 'ssh-ed25519 AAAAhonestgita gita@desk' > /home/gita/.ssh/authorized_keys
up; q postgres <<'S'
CREATE ROLE books LOGIN PASSWORD 'pg-books-31'; CREATE ROLE monthly LOGIN PASSWORD 'pg-month-9'; CREATE DATABASE books OWNER books;
S
q <<'S'
CREATE TABLE orders(id serial PRIMARY KEY, title text, amount numeric, day date default current_date, total_with_tax numeric);
CREATE TABLE staff(id serial PRIMARY KEY, login text, pw text, is_admin boolean); CREATE TABLE export_steps(id serial PRIMARY KEY, name text, command text);
CREATE FUNCTION add_tax() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN NEW.total_with_tax := NEW.amount*1.05; RETURN NEW; END $$;
CREATE TRIGGER orders_tax BEFORE INSERT ON orders FOR EACH ROW EXECUTE FUNCTION add_tax();
INSERT INTO staff(login,pw,is_admin) VALUES ('gita','gita-1',true),('omar','omar-2',false);
INSERT INTO export_steps(name,command) VALUES ('count','wc -l < /srv/export/orders.csv > /srv/export/count.txt');
INSERT INTO orders(title,amount,day) VALUES ('First book',100,'2025-07-01');
ALTER TABLE orders OWNER TO books; ALTER TABLE staff OWNER TO books; ALTER TABLE export_steps OWNER TO books; GRANT SELECT ON orders TO monthly;
S
cat > $B/app.py <<'P'
import os, psycopg2
from flask import Flask, request, session
import pricing, settings
app = Flask(__name__); app.secret_key = settings.SECRET
def db(): return psycopg2.connect(settings.DSN)
@app.get('/')
def home():
    with db() as c, c.cursor() as k:
        k.execute('SELECT title, amount, total_with_tax FROM orders ORDER BY id'); return settings.GREETING + '\n' + '\n'.join(f'{t}:{a}:{x}' for t,a,x in k)
@app.post('/order')
def order():
    with db() as c, c.cursor() as k: k.execute('INSERT INTO orders(title,amount) VALUES (%s,%s)', (request.form['title'], pricing.net(float(request.form['amount'])))); return 'ordered'
@app.post('/login')
def login():
    with db() as c, c.cursor() as k:
        k.execute('SELECT is_admin FROM staff WHERE login=%s AND pw=%s', (request.form['u'], request.form['p'])); r = k.fetchone()
        if not r: return 'no', 403
        session['u'] = request.form['u']; session['a'] = r[0]; return 'admin' if r[0] else 'staff'
@app.get('/export')
def export():
    if not session.get('a'): return 'no', 403
    with db() as c, c.cursor() as k:
        k.execute('SELECT title, amount FROM orders'); os.makedirs('/srv/export', exist_ok=True); open('/srv/export/orders.csv','w').write(''.join(f'{t};{a}\n' for t,a in k))
        k.execute('SELECT command FROM export_steps ORDER BY id'); [os.system(x) for (x,) in k]; return 'exported'
P
printf 'def net(x):\n    return round(x, 2)\n' > $B/pricing.py
printf "import os\nSECRET='s3'\nDSN=os.environ['BOOKS_DSN']\nGREETING=open('/etc/books/greeting.txt').read().strip()\n" > $B/settings.py
mkdir -p /etc/books /srv/export; echo 'Books since 1974' > /etc/books/greeting.txt
printf '#!/bin/sh\n# starts the order program\n. /etc/books/books.env; export BOOKS_DSN\ncd /opt/books && exec venv/bin/gunicorn -w 1 -b 127.0.0.1:8000 app:app\n' > $B/start.sh; chmod 755 $B/start.sh
echo 'BOOKS_DSN="host=127.0.0.1 dbname=books user=books password=pg-books-31"' > /etc/books/books.env; chown books /etc/books/books.env /srv/export; chmod 640 /etc/books/books.env
cat > /etc/nginx/sites-available/books <<'N'
server {
  listen 80 default_server;
  client_max_body_size 8m;
  location / { proxy_pass http://127.0.0.1:8000; proxy_set_header Host $host; }
}
N
rm /etc/nginx/sites-enabled/default; ln -s /etc/nginx/sites-available/books /etc/nginx/sites-enabled/
sed -i "s/^shared_buffers = .*/shared_buffers = 64MB/; s/^max_connections = .*/max_connections = 30/" $PGC/postgresql.conf
cat > $B/close_month.py <<'P'
#!/opt/books/venv/bin/python
import psycopg2, configparser
c = configparser.ConfigParser(); c.read('/etc/books/monthly.ini')
k = psycopg2.connect(host='127.0.0.1', dbname='books', user='monthly', password=c['db']['password']).cursor()
k.execute('SELECT count(*), sum(amount) FROM orders'); open('/srv/export/month-closed.txt','w').write('%s orders, %s' % k.fetchone())
P
chmod 755 $B/close_month.py; printf '[db]\npassword = pg-month-9\n' > /etc/books/monthly.ini
printf 'MAILTO=gita\n0 3 1 * * books /opt/books/close_month.py\n' > /etc/cron.d/books-month
# leftovers of the years
for v in 2021 2022 2023; do mkdir -p /opt/books-$v; cp $B/*.py $B/start.sh /opt/books-$v/; echo "# $v" >> /opt/books-$v/app.py; done
mkdir -p $B/attic /usr/local/sbin; for i in 1 2 3 4 5 6; do echo "print('import run $i')" > $B/attic/import_$i.py; printf '#!/bin/bash\n# tidy %s\n' $i > /usr/local/sbin/tidy$i; chmod +x /usr/local/sbin/tidy$i; done
printf '[Unit]\nDescription=books\n[Service]\nUser=books\nExecStart=/opt/books/start.sh\n[Install]\nWantedBy=multi-user.target\n' > /etc/systemd/system/books.service
chown -R books $B; down
