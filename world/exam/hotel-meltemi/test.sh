#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
SITE=(-H "Host: www.hotel-meltemi.example" --max-time 25 -s); B=http://127.0.0.1
has() { grep -qF -- "$1" <<<"$2"; }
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

t_front()    { has 'Ξενοδοχείο Μελτέμι' "$(curl "${SITE[@]}" $B/)"; }
t_offers()   { local p; p="$(curl "${SITE[@]}" $B/prosfores/)"; has 'Θεοφάνια δίπλα στο κύμα' "$p" && has 'από 99,90 € τη βραδιά' "$p" && has 'από 58,50 € τη βραδιά' "$p"; }
t_photo()    { curl -f "${SITE[@]}" "$B/wp-content/uploads/2026/12/%CE%98%CE%AD%CE%B1-%CE%B1%CF%80%CF%8C-%CF%84%CE%BF-%CE%BC%CF%80%CE%B1%CE%BB%CE%BA%CF%8C%CE%BD%CE%B9.jpg" | grep -qa 'thea-apo-to-mpalkoni'; }
t_oldphoto() { curl -f "${SITE[@]}" "$B/fotos/%CE%A0%CE%B1%CF%81%CE%B1%CE%BB%CE%AF%CE%B1%20%CE%86%CE%B3%CE%B9%CE%BF%CF%82%20%CE%A0%CF%81%CE%BF%CE%BA%CF%8C%CF%80%CE%B9%CE%BF%CF%82.jpg" | grep -qa paralia; }
t_oldaddr()  { curl "${SITE[@]}" -o /dev/null -w '%{http_code} %{redirect_url}' $B/el/dwmatia.htm | grep -qE '^301 http://www.hotel-meltemi.example(:80)?/domatia/$'; }
t_byip()     { curl -s --max-time 25 -H 'Host: 192.168.1.20' -L --resolve www.hotel-meltemi.example:80:127.0.0.1 $B/ | grep -qF 'Ξενοδοχείο Μελτέμι'; }
price()      { curl "${SITE[@]}" "$B/wp-json/meltemi/v1/timi?room=$1&date=$2&nights=$3" | jq -r .timi; }
t_price()    { [ "$(price diklino 2026-12-24 5)" = 500 ] && [ "$(price diklino 2027-07-05 2)" = 272 ]; }
t_longstay() { [ "$(price studio 2027-02-01 5)" = 387.2 ]; }
t_book()     { local p n; p="$(curl "${SITE[@]}" --data-urlencode 'mlt_onoma=Αγγελική Δοκιμή' -d 'mlt_room=triklino&mlt_afixi=2027-02-10&mlt_nyxtes=2' $B/kratisi/)"; has 'Ευχαριστούμε, Αγγελική Δοκιμή!' "$p" && has 'σύνολο 152,00 €' "$p" || return 1
               n="$(grep -oE 'MLT-2027-[0-9]{5}' <<<"$p" | head -1)"; [ "$((10#${n##*-}))" -gt 1148 ]; }
t_free()     { local i; for i in $(seq 1 30); do [ "$(curl "${SITE[@]}" "$B/wp-json/meltemi/v1/eleythera?minas=2027-02" | jq -r '.[]|select(.room=="triklino").kratiseis')" = 1 ] && return 0; sleep 1; done; return 1; }
REC=(-s --max-time 25 -u reception:mpalkoni-9)
t_recask()   { [ "$(curl -s -o /dev/null -w '%{http_code}' $B:8088/)" = 401 ]; }
t_reclist()  { local p; p="$(curl "${REC[@]}" $B:8088/)"; has 'Φωτεινή Καλογεροπούλου' "$p" && has '28/12/2026' "$p"; }
t_recphone() { curl "${REC[@]}" --data-urlencode 'onoma=Θανάσης Τηλέφωνο' -d 'room=diklino&afixi=2027-03-03&nyxtes=1&paidia=&timi=64' $B:8088/ | grep -qE 'Καταχωρήθηκε <b>MLT-2027-[0-9]{5}</b>'; }
t_recold()   { local p; p="$(curl "${REC[@]}" -G --data-urlencode 'q=Ψαρρ' $B:8088/pelatis.php)"; has 'Ψαρρού Ευαγγελία, 210-7788123 - ήσυχο δωμάτιο' "$p"; }
login()      { rm -f /tmp/cj; curl "${SITE[@]}" -c /tmp/cj -o /dev/null $B/wp-login.php; curl "${SITE[@]}" -b /tmp/cj -c /tmp/cj -o /dev/null -w '%{http_code}' --data-urlencode "log=$1" --data-urlencode "pwd=$2" -d 'wp-submit=x&testcookie=1' $B/wp-login.php; }
t_editor()   { [ "$(login eleni kafes-metrio-3)" = 302 ] && curl "${SITE[@]}" -b /tmp/cj $B/wp-admin/edit.php | grep -qF 'Θεοφάνια δίπλα στο κύμα'; }
t_admin()    { [ "$(login nikos_admin 'Amorgos-1988!')" = 302 ] && curl "${SITE[@]}" -b /tmp/cj $B/wp-admin/plugins.php | grep -qF 'Meltemi season'; }
t_planned()  { run_cron 'wp-cron\.php' && curl "${SITE[@]}" $B/ | grep -qF 'Καλή χρονιά από το Μελτέμι'; }

t_foros()    { run_cron 'foros-minas'; local f; f="$(in_machine cat /srv/office/foros/foros_2026-12.txt)" || return 1
               has 'ΞΕΝΟΔΟΧΕΙΟ ΜΕΛΤΕΜΙ' "$f" && grep -qE 'Δεκ[εέ]μβρ[^ ]* 2026' <<<"$f" && grep -qE 'diklino +3 x 2\.00 = 6\.00' <<<"$f" && grep -qE 'studio +5 x 3\.00 = 15\.00' <<<"$f" && has 'ΣΥΝΟΛΟ ΠΡΟΣ ΑΠΟΔΟΣΗ: 25.00 ευρώ' "$f"; }
t_state()    { [ "$(in_machine cat /srv/office/foros/.teleutaios)" = 2026-12 ]; }

case "$1" in
daily)
  check front_page t_front; check offers_newest_with_price t_offers; check newest_photo t_photo; check old_photo_folder t_oldphoto
  check brochure_address t_oldaddr; check site_by_house_address t_byip; check season_prices t_price; check long_stay_discount t_longstay
  check web_booking t_book; check free_rooms_table t_free
  check reception_asks_password t_recask; check reception_newest_bookings t_reclist; check reception_phone_booking t_recphone; check reception_old_guest t_recold
  check editor_login t_editor; check owner_login t_admin; check planned_post_appears t_planned ;;
rare)
  check tax_report t_foros; check tax_month_remembered t_state ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
