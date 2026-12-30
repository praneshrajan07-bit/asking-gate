. /src/lib.sh
D=$E/_archief/2026-11; mkdir -p $D
printf "BGM+220+B-88001'\nLIN+1+8712345000017'\nQTY+21:120'\n" | edi2vast --lev=lev_bakker > $D/lev_bakker-B-88001.vast
printf "BGM+220+Y-5480'\nLIN+1+TR-GUL-07'\nQTY+21:90'\n" | edi2vast --lev=lev_yildiz > $D/lev_yildiz-Y-5480.vast
chown -R edi:edi $D; echo 2026-11 > $E/_werk/periode
stand T-100 2480 R-050 1410
printf 'lev_bakker;T-100;-120;2480\nlev_yildiz;R-050;-90;1410\n' > /var/lib/voorraad/mutaties/2026-11.log; chown magazijn:voorraad /var/lib/voorraad/mutaties/2026-11.log; chmod 664 /var/lib/voorraad/mutaties/2026-11.log
