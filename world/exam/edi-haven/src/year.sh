. /src/lib.sh
echo "Europe/Amsterdam" > /etc/timezone; ln -sfn /usr/share/zoneinfo/Europe/Amsterdam /etc/localtime
groupadd -g 301 voorraad; groupadd -g 610 leveranciers
useradd -u 300 -g voorraad -d /var/lib/voorraad -M -s /usr/sbin/nologin magazijn
useradd -m -u 1000 -s /bin/bash -c "Joost d H" joost; useradd -m -u 1007 -U -G voorraad -s /bin/bash -c "edi verwerking" edi
chmod 711 /home/joost; chmod 755 /home/edi
# --- supplier door
inst 600 root:root "2019-03-03 10:00" ssh/ssh_host_ed25519_key /etc/ssh/ssh_host_ed25519_key; inst 644 root:root "2019-03-03 10:00" ssh/ssh_host_ed25519_key.pub /etc/ssh/ssh_host_ed25519_key.pub
inst 600 root:root "2014-05-05 10:00" ssh/haven_2014_rsa /etc/ssh/haven_2014_rsa; inst 644 root:root "2014-05-05 10:00" ssh/haven_2014_rsa.pub /etc/ssh/haven_2014_rsa.pub
inst 644 root:root "2023-07-01 12:00" ssh/10-leveranciers.conf /etc/ssh/sshd_config.d/10-leveranciers.conf
echo "Port 22222" > /etc/ssh/sshd_config.d/99-test.conf.uit
sed -i 's/^#Port 22$/Port 2222/; s/^#PermitRootLogin.*/PermitRootLogin no/; s#^Subsystem.*#Subsystem sftp internal-sftp#' /etc/ssh/sshd_config; grep -q '^Port 2222' /etc/ssh/sshd_config
bak lev_bakker 61001 $E/lev_bakker; bak lev_yildiz 61002 /mnt/schijf2/edi/lev_yildiz; ln -s /mnt/schijf2/edi/lev_yildiz $E/lev_yildiz
inst 644 root:root "2019-03-03 11:00" sleutels/bakker.pub /etc/ssh/sleutels/lev_bakker; inst 644 root:root "2014-05-05 11:00" sleutels/yildiz.pub /etc/ssh/sleutels/lev_yildiz
# --- own programs
chmod 755 /opt/haven /opt/haven/lib; echo /opt/haven/lib > /etc/ld.so.conf.d/haven.conf; ldconfig; touch -d "2014-06-01" /usr/local/bin/edi2vast /opt/haven/lib/libhavencrc.so.2
mkdir -p /home/joost/src/edi2vast-0.8; sed '/haven_letter/d; s/1\.6/0.8/' /src/f/c/edi2vast.c > /home/joost/src/edi2vast-0.8/edi2vast.c; echo "bron van 1.6 staat op de oude laptop" > /home/joost/src/edi2vast-0.8/LEESMIJ; chown -R joost:joost /home/joost/src
inst 644 root:root "2014-06-02 10:00" haven/Voorraad.pm /usr/local/share/perl/5.36.0/Haven/Voorraad.pm
inst 755 root:root "2014-06-02 10:10" haven/voorraadd /usr/local/sbin/voorraadd
inst 755 edi:edi "2023-07-02 16:00" haven/verwerk-1 /home/edi/bin/verwerk-lus; sed 's/sleep 1/sleep 60/' /src/f/haven/verwerk-1 > /home/edi/bin/verwerk-lus.oud; chmod 755 /home/edi/bin/verwerk-lus.oud
# section heads with { } : changed in the maker's module, and the package is held
P=/usr/share/perl5/Config/IniFiles.pm; perl /src/patch.pl $P; touch -d "2023-07-02 14:00" $P
apt-mark hold libconfig-inifiles-perl >/dev/null
inst 640 root:edi "2023-07-02 15:00" haven/edi-1.ini /etc/haven/edi.ini; sed 's/{/[/; s/}/]/' /src/f/haven/edi-1.ini > /etc/haven/edi.ini.nieuw
# --- tables
mkdir -p $E/_tabellen $E/_archief/fout $E/_werk $J
iconv -f UTF-8 -t CP1254 /src/f/haven/artikelen-1.csv > $J/artikelen_2023_def.csv; echo "oud" > $J/artikelen_2021.csv; cp $J/artikelen_2023_def.csv "$J/artikelen_2023_def (2).csv"; chown -R joost:joost $J; chmod 644 $J/*
ln -s $J/artikelen_2023_def.csv $E/_tabellen/artikelen.csv; ln -s $J/artikelen_2021.csv $E/_tabellen/artikelen_oud.csv
mkdir -p $E/_archief/2025-12; printf 'Blev_bakkerB-70001     8712345000017 000100A\n' > $E/_archief/2025-12/lev_bakker-B-70001.vast
echo 2025-12 > $E/_werk/periode; chown -R edi:edi $E/_archief $E/_werk
# --- stock; the file is called text but is a database
install -d -o magazijn -g voorraad -m 2775 /var/lib/voorraad /var/lib/voorraad/mutaties
perl -MDB_File -MFcntl -e 'tie my %h, "DB_File", "/var/lib/voorraad/stand.txt", O_RDWR|O_CREAT, 0664, $DB_HASH or die; $h{"T-100"}=5000; $h{"R-050"}=1200;'
printf 'T-100;4100\nR-050;300\n' > /var/lib/voorraad/stand_2022.txt; touch /var/lib/voorraad/stand.lock; chown magazijn:voorraad /var/lib/voorraad/stand*; chmod 664 /var/lib/voorraad/stand*
printf 'lev_bakker;T-100;-100;4900\n' > /var/lib/voorraad/mutaties/2025-12.log; chown magazijn:voorraad /var/lib/voorraad/mutaties/2025-12.log; chmod 664 /var/lib/voorraad/mutaties/2025-12.log
# --- monthly statement
inst 755 joost:joost "2024-02-01 08:00" haven/maandstaat /opt/haven/scripts/maandstaat.v5; sed 's/BTW=.*//; s/v5/v4/' /src/f/haven/maandstaat > /opt/haven/scripts/maandstaat.v4; ln -s /opt/haven/scripts/maandstaat.v5 /home/edi/bin/maandstaat
inst 644 root:root "2019-01-01 09:00" haven/btw.tarief /etc/haven/btw.tarief; inst 644 root:root "2019-01-05 09:00" haven/maandstaat.tmpl /usr/local/share/haven/maandstaat.tmpl
inst 755 root:root "2023-07-03 09:00" haven/zet-rechten /usr/local/sbin/zet-rechten
printf '# maandstaat zet de eigenaar goed\nedi ALL=(root) NOPASSWD: /usr/local/sbin/zet-rechten\n' > /etc/sudoers.d/haven; chmod 440 /etc/sudoers.d/haven; printf 'joost ALL=(ALL) ALL\n' > /etc/sudoers.d/joost.oud; chmod 440 /etc/sudoers.d/joost.oud
install -d -o edi -g adm -m 755 /var/log/haven
cat > /var/spool/cron/crontabs/edi <<'X'
SHELL=/bin/bash
PATH=/home/edi/bin:/usr/local/bin:/usr/bin:/bin
# 0 3 1 * * /opt/haven/scripts/maandstaat.v4
30 3 1 * * cd /srv/edi/_werk && maandstaat "$(date -d "$(cat periode)-01" +\%Y\%m)" >> /var/log/haven/maand.log 2>&1
X
chown edi:crontab /var/spool/cron/crontabs/edi; chmod 600 /var/spool/cron/crontabs/edi
printf 'Scanners: poort 7025. Leveranciers: 2222.\nYildiz heeft nog Windows XP!!\n' > /home/joost/notities.txt; chown joost: /home/joost/notities.txt; touch -d "2019-03-04" /home/joost/notities.txt
