. /src/lib.sh
A=/srv/akten
mkdir -p "$A/2026/0412_Groß gegen Nowak/Post" "$A/2026/0398_Insolvenz Færch/Post"
printf '2025/0077;woerner@kanzlei-woerner.example;Schütz ./. Wohnbau AG\r\n2025/0118;sekretariat@kanzlei-woerner.example;Nachlass Özdemir\r\n2026/0398;sekretariat@kanzlei-woerner.example;Insolvenz Færch\r\n2026/0412;woerner@kanzlei-woerner.example;Groß ./. Nowak\r\n' | iconv -f UTF-8 -t CP1252 > $A/zustaendig.txt
printf '2026-11-05;2026/0398;Forderungsanmeldung\n2026-11-19;2026/0412;Vollmacht\n' >> $A/eingang.csv; echo 2026-11 > $A/.bericht_stand
chown -R root:akten $A; find $A -type d -exec chmod 2770 {} +; find $A -type f -exec chmod 660 {} +
echo "Wir melden uns." | letter "$K/woerner/Maildir/.Mandanten.Gro&AN8-" S "2026-11-19 10:00" "Fr. Groß <gross@example.org>" woerner@kanzlei-woerner.example "Groß: Vollmacht" ""
chown -R vpost:vpost $K; chmod -R u=rwX,go= $K
