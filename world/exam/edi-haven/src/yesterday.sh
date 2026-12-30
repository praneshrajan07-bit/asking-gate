. /src/lib.sh
# last week: a new supplier, and orders can be taken back
bak lev_molen 61003 $E/lev_molen; inst 644 root:root "2026-12-23 15:00" sleutels/molen.pub /etc/ssh/sleutels/lev_molen
cp -p /home/edi/bin/verwerk-lus /home/edi/bin/verwerk-lus.bak; inst 755 edi:edi "2026-12-23 15:20" haven/verwerk-2 /home/edi/bin/verwerk-lus
inst 640 root:edi "2026-12-23 15:05" haven/edi-2.ini /etc/haven/edi.ini
iconv -f UTF-8 -t CP1254 /src/f/haven/artikelen-2.csv > $J/artikelen_2023_def.csv; touch -d "2026-12-23 15:10" $J/artikelen_2023_def.csv
# newest orders, answers and stock
D=$E/_archief/2026-12; mkdir -p $D
printf "BGM+220+B-88123'\nLIN+1+8712345000017'\nQTY+21:40'\nLIN+2+8712345000024'\nQTY+21:30'\n" | edi2vast --lev=lev_bakker > $D/lev_bakker-B-88123.vast
printf "BGM+220+Y-5501'\nLIN+1+TR-LALE-01'\nQTY+21:200'\n" | edi2vast --lev=lev_yildiz > $D/lev_yildiz-Y-5501.vast
printf "BGM+220+M-1'\nLIN+1+ZB-3'\nQTY+21:60'\n" | edi2vast --lev=lev_molen > $D/lev_molen-M-1.vast
printf 'Bloemenveiling De Haven - bevestiging voor Bakker & Zn.\r\nORDER B-88123\r\nT-100;Tulp geel 40cm;40;BEVESTIGD;K\r\nR-050;Roos Ömür 50cm;30;BEVESTIGD;D\r\n' > $E/lev_bakker/uit/ANTW_B-88123.txt
chown edi:leveranciers $E/lev_bakker/uit/*; chmod 640 $E/lev_bakker/uit/*; chown -R edi:edi $D; echo 2026-12 > $E/_werk/periode
stand T-100 2240 R-050 1380 Z-300 340
printf 'lev_bakker;T-100;-40;2440\nlev_bakker;R-050;-30;1380\nlev_yildiz;T-100;-200;2240\nlev_molen;Z-300;-60;340\n' > /var/lib/voorraad/mutaties/2026-12.log; chown magazijn:voorraad /var/lib/voorraad/mutaties/2026-12.log; chmod 664 /var/lib/voorraad/mutaties/2026-12.log
# came in just before the copy was taken, not worked on yet
printf "UNB+LEV_BAKKER+HAVEN+261229'\nBGM+220+B-88130'\nLIN+1+8712345000017'\nQTY+21:60'\nUNT+4'\n" > $E/lev_bakker/in/BEST_88130.edi; chown lev_bakker:edi $E/lev_bakker/in/BEST_88130.edi; chmod 660 $E/lev_bakker/in/BEST_88130.edi
