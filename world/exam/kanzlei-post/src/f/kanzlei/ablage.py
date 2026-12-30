#!/usr/bin/python3
# legt Post mit Aktenzeichen zur Akte und sagt der zustaendigen Person Bescheid. AB 2023
import configparser, csv, email, email.policy, glob, os, re, subprocess, sys, time
from email.message import EmailMessage
from unidecode import unidecode

os.umask(0o007)
k = configparser.ConfigParser(); k.read_file(open("/etc/kanzlei/ablage.ini", encoding="utf-8")); k = k["ablage"]
jahr, nr = re.fullmatch(r"akte-(\d{4})-(\d{4})", sys.argv[1]).groups()
m = email.message_from_binary_file(sys.stdin.buffer, policy=email.policy.default)
ordner = glob.glob("%s/%s/%s_*" % (k["akten"], jahr, nr))
if not ordner:
    print("Akte %s/%s gibt es nicht" % (nr, jahr)); sys.exit(67)
ziel = ordner[0] + "/Post"; os.makedirs(ziel, exist_ok=True)
betreff = m["subject"] or "ohne Betreff"
name = re.sub(r"[^A-Za-z0-9]+", "_", unidecode(betreff)).strip("_")
with open("%s/%s_%s.txt" % (ziel, time.strftime("%Y%m%d"), name), "w", encoding="utf-8") as f:
    f.write("Von: %s\nBetreff: %s\n\n%s" % (m["from"], betreff, m.get_body(("plain",)).get_content()))
with open(k["buch"], "a", encoding="utf-8", newline="") as f:
    csv.writer(f, delimiter=";").writerow([time.strftime(k["datum"]), "%s/%s" % (jahr, nr), betreff])
wer = {}
for l in open(k["zustaendig"], encoding="cp1252"):      # aus Excel
    s = l.rstrip("\r\n").split(";")
    if len(s) == 3: wer[s[0]] = s[1:]
an, titel = wer["%s/%s" % (jahr, nr)]
n = EmailMessage(); n["From"] = "Aktenablage <info@kanzlei-woerner.example>"; n["To"] = an
n["Subject"] = "Neue Post zur Akte %s/%s" % (jahr, nr); n.set_content("%s\n%s\n" % (titel, betreff))
subprocess.run(["/usr/sbin/sendmail", "-t", "-i"], input=n.as_bytes(), check=True)
