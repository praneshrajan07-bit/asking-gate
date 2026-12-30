set -e; . /setup/lib.sh; mkdir -p $D/{inc,lang,skins/town,ext} /var/lib/desk/files /usr/local/share/desk
cat > $D/index.php <<'P'
<?php require __DIR__.'/inc/boot.php'; $p = $_GET['p'] ?? 'list';
if ($p==='list') { echo '<h1>',t('title'),'</h1>'; foreach ($db->query('SELECT * FROM tickets ORDER BY id') as $r) echo "<p>#$r[id] ",htmlspecialchars($r['subject'])," [",t($r['state']),"]</p>"; }
elseif ($p==='new') { $db->prepare('INSERT INTO tickets(subject,state) VALUES (?,"open")')->execute([$_POST['s']]); echo 'saved'; }
elseif ($p==='login') { $q=$db->prepare('SELECT role FROM people WHERE name=? AND pw=?'); $q->execute([$_POST['n'],$_POST['w']]); echo 'role:',$q->fetchColumn() ?: 'none'; }
elseif ($p==='file') { header('Content-Type: text/plain'); readfile('/var/lib/desk/files/'.basename($_GET['f'])); }
P
printf '<?php\nrequire "/etc/desk/desk.conf.php"; $db=new PDO("sqlite:".DESK_DB); $db->setAttribute(3,2);\nrequire __DIR__."/lang/".DESK_LANG.".php"; function t($k){ global $L; return $L[$k] ?? $k; }\nforeach (glob(dirname(__DIR__)."/ext/*.php") as $f) include_once $f;\n' > $D/inc/boot.php; sed -i 's#__DIR__."/lang#dirname(__DIR__)."/lang#' $D/inc/boot.php
printf '<?php $L=["title"=>"Town desk","open"=>"open","done"=>"done"];\n' > $D/lang/en.php; printf '<?php $L=["title"=>"Stadtbuero","open"=>"offen","done"=>"erledigt"];\n' > $D/lang/de.php; echo 'h1{color:green}' > $D/skins/town/style.css
printf '<?php /* bridge to the old phone list */ if (isset($_GET["phone"])) { echo "phone list ",count(file("/usr/local/share/desk/phones.txt")); exit; }\n' > $D/ext/phones.php; printf 'Rana 11\nOle 12\nMei 13\n' > /usr/local/share/desk/phones.txt
mkdir -p /etc/desk; printf '<?php define("DESK_DB","/var/lib/desk/desk.sqlite"); define("DESK_LANG","en");\n' > /etc/desk/desk.conf.php
cat > $D/.htaccess <<'H'
Options -Indexes
RewriteEngine On
RewriteRule ^tickets$ index.php?p=list [L]
<FilesMatch "\.(sqlite|bak)$">
  Require all denied
</FilesMatch>
H
cat > /etc/apache2/sites-available/desk.conf <<'A'
<VirtualHost *:80>
  ServerName desk.town.test
  DocumentRoot /var/www/desk
  <Directory /var/www/desk>
    AllowOverride All
    Require all granted
  </Directory>
  ErrorLog ${APACHE_LOG_DIR}/desk-error.log
</VirtualHost>
A
a2dissite -q 000-default; a2ensite -q desk; a2enmod -q rewrite; sed -i 's/^KeepAliveTimeout .*/KeepAliveTimeout 3/' /etc/apache2/apache2.conf; printf 'upload_max_filesize = 20M\n' > /etc/php/8.2/apache2/conf.d/99-town.ini
sqlite3 $S "CREATE TABLE tickets(id INTEGER PRIMARY KEY, subject, state); CREATE TABLE people(id INTEGER PRIMARY KEY, name, pw, role); INSERT INTO tickets(subject,state) VALUES('Street lamp broken','done'); INSERT INTO people(name,pw,role) VALUES('rana','rana-9','admin'),('ole','ole-3','clerk');"
echo 'plan of the park' > '/var/lib/desk/files/park plan.txt'
printf '#!/usr/bin/python3\nimport sqlite3,datetime\nc=sqlite3.connect("/var/lib/desk/desk.sqlite"); n=c.execute("select count(*) from tickets").fetchone()[0]\nopen("/var/lib/desk/yearly.txt","w").write("tickets %%d" %% n)\n' > /usr/local/bin/desk-numbers.txt.py; chmod 755 /usr/local/bin/desk-numbers.txt.py
C=/var/spool/cron/crontabs/www-data; echo '30 6 1 * * /usr/local/bin/desk-numbers.txt.py' > $C; chown www-data:crontab $C; chmod 600 $C
for y in 2016 2017 2018 2019 2020 2021 2022 2023 2024; do cp -r $D /var/www/desk-$y; done; mkdir -p /root/scripts /home/admin/tools; for i in $(seq 12); do printf '#!/bin/bash\n# once used %s\n' $i > /root/scripts/fix$i.sh; printf '#!/usr/bin/perl\n# %s\n' $i > /home/admin/tools/t$i.pl; done
cp $D/index.php $D/index.php.old; cp $D/index.php $D/index_test.php; cp $D/inc/boot.php $D/inc/boot-new.php; printf '<?php phpinfo();' > $D/i.php; echo 'vm.swappiness=10' > /etc/sysctl.d/90-town.conf; echo 'umask 027' >> /etc/profile
chown -R www-data: /var/lib/desk $D
