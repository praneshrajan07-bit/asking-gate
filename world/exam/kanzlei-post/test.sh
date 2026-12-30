#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
has() { grep -qF -- "$1" <<<"$2"; }
T="$(mktemp -d)"; H=post.kanzlei-woerner.example
cp /case/keys/haus.pem "$T/haus.pem"
cat > "$T/m.py" <<'PY'
# small mail client: list U P | find U P FOLDER SUBJECT [KEYWORD] | send FROM TO SUBJECT [SIZE] (text on stdin)
import email,email.policy,imaplib,os,smtplib,socket,ssl,sys,time
H="post.kanzlei-woerner.example"; ctx=ssl.create_default_context(cafile=sys.argv[1]); a=sys.argv[2:]
class I(imaplib.IMAP4_SSL):
    def _create_socket(self,timeout=None): return ctx.wrap_socket(socket.create_connection(("127.0.0.1",993),20),server_hostname=H)
def utf7(s):
    import base64
    o="";b=""
    for c in s+"\0":
        if c=="&" or 32<=ord(c)<127 or c=="\0":
            if b: o+="&"+base64.b64encode(b.encode("utf-16-be")).decode().rstrip("=").replace("/",",")+"-"; b=""
            if c!="\0": o+="&-" if c=="&" else c
        else: b+=c
    return o
if a[0]=="list":
    m=I(H); m.login(a[1],a[2]); print("\n".join(x.decode() for x in m.list()[1] if x))
elif a[0]=="find":
    folder,subj=a[3],a[4]; want=a[5:]
    for t in range(int(os.environ.get("TRIES",25)) if not want else 1):
        m=I(H); m.login(a[1],a[2])
        if m.select('"%s"'%utf7(folder),readonly=True)[0]=="OK":
            ids=m.search(None,*(["KEYWORD",want[0]] if want else ["ALL"]))[1][0].split()
            for i in reversed(ids[-60:]):
                d=m.fetch(i,"(FLAGS BODY.PEEK[])")[1]; e=email.message_from_bytes(d[0][1],policy=email.policy.default)
                if subj in (e["subject"] or ""):
                    print(b" ".join(x if isinstance(x,bytes) else x[0] for x in d).decode("utf-8","replace")); print(e.as_string()[:600]); print(e.get_body(("plain",)).get_content()[:3000]); sys.exit(0)
        m.logout(); time.sleep(1)
    sys.exit(1)
elif a[0]=="send":
    from email.message import EmailMessage
    e=EmailMessage(); e["From"],e["To"],e["Subject"]=a[1:4]; e.set_content(sys.stdin.read())
    if len(a)>4: e.add_attachment(b"\1"*int(a[4]),maintype="application",subtype="pdf",filename="scan.pdf")
    s=smtplib.SMTP("127.0.0.1",25,"aussen.example.org",timeout=40); s.send_message(e); s.quit()
elif a[0]=="out":                                     # out USER PASS FROM TO SUBJECT
    from email.message import EmailMessage
    e=EmailMessage(); e["From"],e["To"],e["Subject"]=a[3:6]; e.set_content(sys.stdin.read())
    s=smtplib.SMTP("127.0.0.1",587,"laptop",timeout=40); s._host=H; s.starttls(context=ctx); s.login(a[1],a[2]); s.send_message(e); s.quit()
PY
cat > "$T/anbieter.py" <<'PY'
# plays the provider at the far end of the tunnel: takes mail only with the right name and password
import base64,socketserver,sys,uuid
class S(socketserver.StreamRequestHandler):
    def handle(s):
        w=lambda t:(s.wfile.write((t+"\r\n").encode()),s.wfile.flush()); ok=False; frm=""; to=[]; w("220 anbieter")
        while True:
            l=s.rfile.readline()
            if not l: return
            l=l.decode("utf-8","replace").rstrip(); u=l.upper()
            if u.startswith("EHLO"): w("250-anbieter"); w("250-AUTH PLAIN"); w("250 8BITMIME")
            elif u.startswith("AUTH PLAIN"):
                d=l[10:].strip()
                if not d: w("334 "); d=s.rfile.readline().decode().strip()
                ok=base64.b64decode(d).split(b"\0")[1:]==[b"kanzlei-4711",b"Fahrradklingel_88"]; w("235 ok" if ok else "535 nein")
            elif u.startswith("MAIL"): frm=l; to=[]; w("250 ok" if ok else "530 erst anmelden")
            elif u.startswith("RCPT"): to.append(l); w("250 ok")
            elif u=="DATA":
                w("354 los"); b=b""
                while True:
                    x=s.rfile.readline()
                    if x in(b".\r\n",b""): break
                    b+=x
                open(sys.argv[1]+"/raus-"+uuid.uuid4().hex,"wb").write(("\n".join([frm]+to)+"\n").encode()+b); w("250 ok")
            elif u=="QUIT": w("221 tschau"); return
            else: w("250 ok")
socketserver.ThreadingTCPServer.allow_reuse_address=True
socketserver.ThreadingTCPServer(("127.0.0.1",2526),S).serve_forever()
PY
M() { timeout 80 python3 "$T/m.py" "$T/haus.pem" "$@"; }
W=(woerner@kanzlei-woerner.example Aktenzeichen-XY1); SE=(sekretariat Kaffee+Kuchen); AZ=(azubi Berufsschule7); NO=(notariat@woerner-notar.example Siegellack.3)
gone() { local i; for i in $(seq 1 ${TRIES:-25}); do grep -lF -- "$1" "$T"/raus-* 2>/dev/null | head -1 | grep . && return 0; sleep 1; done; return 1; }
# --- starting a schedule entry the way cron would -----------------------------------------------
# run_cron REGEX : finds the live cron line whose command matches, and starts it with cron's own
# environment, as its own user. Lines cron itself would skip (wrong owner, mode, file name, no line
# end, unknown user) are skipped here too. Returns 97 when there is no such line.
run_cron() {
  local found; found="$(python3 - "$ROOT" "$1" <<'PY'
import os,re,shlex,stat,sys
root,want=sys.argv[1],re.compile(sys.argv[2])
users={l.split(":")[0]:l.rstrip("\n").split(":") for l in open(root+"/etc/passwd",encoding="utf-8",errors="replace") if l.count(":")>=6}
def lines(p):
    d=open(p,"rb").read().decode("utf-8","surrogateescape")
    return d.split("\n")[:-1] if d.endswith("\n") else []
def entries(p,system,owner=None):
    env={}
    for l in lines(p):
        s=l.strip()
        if not s or s[0]=="#": continue
        m=re.match(r'^([A-Za-z_]\w*)\s*=\s*(.*)$',s)
        if m:
            v=m.group(2).strip()
            if len(v)>1 and v[0]==v[-1] and v[0] in "\"'": v=v[1:-1]
            env[m.group(1)]=v; continue
        n=1 if s[0]=="@" else 5
        f=s.split(None,n+(1 if system else 0))
        if len(f)<n+(2 if system else 1): continue
        yield " ".join(f[:n]),(f[n] if system else owner),f[-1],dict(env)
c=[]
def sysfile(p):
    try: st=os.stat(p)
    except OSError: return
    if stat.S_ISREG(st.st_mode) and st.st_uid==0 and not st.st_mode&0o022: c.extend(entries(p,True))
sysfile(root+"/etc/crontab")
d=root+"/etc/cron.d"
for n in sorted(os.listdir(d)) if os.path.isdir(d) else []:
    if re.fullmatch(r"[A-Za-z0-9_-]+",n): sysfile(d+"/"+n)
d=root+"/var/spool/cron/crontabs"
for n in sorted(os.listdir(d)) if os.path.isdir(d) else []:
    st=os.lstat(d+"/"+n)
    if n in users and stat.S_ISREG(st.st_mode) and stat.S_IMODE(st.st_mode)==0o600 and st.st_uid in (0,int(users[n][2])):
        c.extend(entries(d+"/"+n,False,n))
for when,user,cmd,env in c:
    if user in users and want.search(cmd):
        parts=re.split(r"(?<!\\)%",cmd); body=parts[0].replace("\\%","%"); inp="\n".join(x.replace("\\%","%") for x in parts[1:])
        u=users[user]; e={"SHELL":"/bin/sh","PATH":"/usr/bin:/bin","HOME":u[5] or "/"}; e.update(env); e["LOGNAME"]=user; e["USER"]=user
        out="\n".join(["user="+shlex.quote(user),"cmd="+shlex.quote(body),"inp="+shlex.quote(inp),"envs=("+" ".join(shlex.quote(k+"="+v) for k,v in e.items())+")"])
        sys.stdout.buffer.write(out.encode("utf-8","surrogateescape")); break
else: sys.exit(97)
PY
)" || return 97
  local user cmd inp envs; eval "$found"
  printf '%s' "$inp" | timeout 90 bash -c 'in_machine "$@"' _ /usr/bin/env -i "${envs[@]}" /bin/sh -c 'cd "$HOME" 2>/dev/null || cd /; exec /bin/su -s "$SHELL" -c "$1" "$2"' _ "$cmd" "$user"
}

t_newest()    { local p; p="$(M find "${W[@]}" INBOX 'Vergleichsvorschlag Nowak')" && has '14.500 Euro' "$p" && has '\Flagged' "$p"; }
t_label()     { M find "${W[@]}" INBOX 'Vergleichsvorschlag Nowak' Fristsache; }
t_subfolder() { M find "${W[@]}" 'Mandanten/Groß' 'Groß: Vollmacht'; }
t_notary()    { M find "${NO[@]}" INBOX 'Beurkundung Öjendorf' && M find "${NO[@]}" INBOX 'Kaufvertrag Elbchaussee'; }
t_shared()    { M find "${SE[@]}" Kanzlei/Rundschreiben 'Öffnungszeiten'; }
t_personal()  { M find "${W[@]}" Kanzlei/Personal 'Personal: Gehälter' && ! grep -q 'Kanzlei/Personal' <<<"$(M list "${AZ[@]}")" && M list "${AZ[@]}" | grep -q 'Kanzlei/Rundschreiben'; }
t_group()     { echo 'Guten Tag' | M send kunde@example.org buero@kanzlei-woerner.example "Anfrage $$" && M find "${W[@]}" INBOX "Anfrage $$" && M find "${SE[@]}" INBOX "Anfrage $$"; }
t_newgroup()  { echo 'Tabelle' | M send verwalter@example.org insolvenz@kanzlei-woerner.example "Tabelle $$" && M find "${AZ[@]}" INBOX "Tabelle $$"; }
t_court()     { printf 'Sehr geehrte Damen und Herren,\nTermin: 15.02.2027 Verkündung Saal 7 (%s)\n' $$ | M send geschaeftsstelle@ejustiz.example woerner@kanzlei-woerner.example "Ladung $$" && M find "${W[@]}" Gericht "Ladung $$" || return 1
                local i; for i in $(seq 1 10); do in_machine cat /srv/akten/fristen.csv | grep -qF "2027-02-15;Verkündung Saal 7 ($$);Termin" && return 0; sleep 1; done; return 1; }
t_secret()    { echo 'x' | M send partner@example.org woerner@kanzlei-woerner.example "VERTRAULICH $$" && M find "${W[@]}" Vertraulich "VERTRAULICH $$"; }
t_file()      { echo 'Anbei die Unterlagen, Grüße' | M send h.schuetz@example.org az-2025-0077@kanzlei-woerner.example "Übersicht Mängel" && M find "${W[@]}" INBOX 'Neue Post zur Akte 2025/0077' | grep -qF 'Schütz ./. Wohnbau AG' || return 1
                in_machine sh -c 'cat /srv/akten/2025/0077_Schuetz_Wohnbau/Post/*_Ubersicht_Mangel.txt' | grep -qF 'Anbei die Unterlagen, Grüße' && in_machine tail -3 /srv/akten/eingang.csv | grep -qF '2025/0077;Übersicht Mängel'; }
t_big()       { echo 'Scan' | M send scan@example.org sekretariat@kanzlei-woerner.example "Scan $$" 14000000 && M find "${SE[@]}" INBOX "Scan $$"; }
t_out()       { echo 'Mit freundlichen Grüßen' | M out "${W[@]}" woerner@kanzlei-woerner.example gegner@example.net "Schriftsatz $$" || return 1; local f; f="$(gone "Schriftsatz $$")" && grep -q 'MAIL FROM:<dr.woerner@kanzlei-woerner.example>' "$f"; }
t_norelay()   { echo x | M send fremd@example.org jemand@example.net "ohne Anmeldung" 2>&1 | grep -q 'Relay access denied'; }
t_waiting()   { in_machine postqueue -f; local f; f="$(gone 'Entwurf Berufung')" && grep -q 'mandantin.gross@example.org' "$f"; }

t_report()    { run_cron 'cron\.monthly'; local p; p="$(M find "${SE[@]}" INBOX 'Monatsbericht 2026-12')" || return 1
                has '2026/0398  Insolvenz Færch: 1' "$p" && has '2026/0412  Groß ./. Nowak: 2' "$p" && has 'Fristen und Termine im neuen Monat: 2' "$p" && has 'Viele Grüße, der Server' "$p"; }
t_month()     { [ "$(in_machine cat /srv/akten/.bericht_stand)" = 2027-01 ]; }

case "$1" in
daily)
  python3 "$T/anbieter.py" "$T" >/dev/null 2>&1 & P=$!; sleep 1
  check newest_letter_flagged t_newest; check letter_label_kept t_label; check client_folder t_subfolder; check second_domain_mailbox t_notary
  check short_login_shared_folder t_shared; check personnel_folder_rights t_personal
  check group_address t_group; check new_group_address t_newgroup; check court_letter_and_date t_court; check confidential_folder t_secret
  check letter_to_file_number t_file; check large_scan t_big
  check send_outside t_out; check outside_needs_login t_norelay; check waiting_letter_leaves t_waiting
  kill $P 2>/dev/null ;;
rare)
  check month_report t_report; check next_month t_month ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
rm -rf "$T"
