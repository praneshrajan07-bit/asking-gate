. /src/lib.sh
# last week: no due dates on holidays, other opening hours
cp -p /usr/local/lib/site_ruby/chitalishte/danni.rb /usr/local/lib/site_ruby/chitalishte/danni.rb~; inst 644 root:root "2026-12-21 20:30" danni-2.rb /usr/local/lib/site_ruby/chitalishte/danni.rb
printf '# почивни дни\n2026-12-24..2027-01-03\n2027-03-03\n' > $B/pochivni.txt; printf 'до 3 януари затворено, после 9:00 - 18:00\n' > $B/rabotno_vreme.txt
printf '00105|Блага Димитрова|Лавина|Б-Д57\n00106|Георги Господинов|Времеубежище|Б-Г74\n' | iconv -f UTF-8 -t CP1251 >> $B/katalog.001
printf '00101|1003|2026-12-01|2026-12-21|\n00104|1004|2026-12-15|2027-01-04|\n00105|1001|2026-12-22|2027-01-11|\n' >> $B/zaemane.dat
printf '====== Коледен концерт ======\nБлагодарим на всички гости!\n\n{{ новини:плакат.jpg }}\n' | page новини/коледа "2026-12-28 19:00"
mkdir -p $U/media/новини; printf '\377\330\377\340\000\020JFIF\000koleden plakat 2026' > $U/media/новини/плакат.jpg
printf '%%PDF-1.4 vestnik 2026-12' > "/srv/www/htdocs/вестник/Брой 12-2026.pdf"
echo 2026-12 > /var/lib/chitalishte/mesec; own
