#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
has() { grep -qF -- "$1" <<<"$2"; }
B=http://127.0.0.1
W() { curl -s --max-time 25 "$@"; }
# --- starting a system timer's job the way the system manager would -------------------------------
# run_timer NAME : the timer must be switched on; the job is started with the settings of its unit and additions
run_timer() {
  local found; found="$(python3 - "$ROOT" "$1" <<'PY'
import glob,os,shlex,sys
root,name=sys.argv[1:]; dirs=["/etc/systemd/system","/usr/local/lib/systemd/system","/lib/systemd/system","/usr/lib/systemd/system"]
def real(p,depth=0):            # follow links inside the machine
    cur=root
    for part in [x for x in p.split("/") if x]:
        nxt=cur+"/"+part
        if os.path.islink(nxt) and depth<20:
            t=os.readlink(nxt); nxt=real(t if t.startswith("/") else os.path.join(cur[len(root):] or "/",t),depth+1)
        cur=os.path.normpath(nxt)
    return cur
def load(unit):
    for d in dirs:
        p=real(d+"/"+unit)
        if os.path.isfile(p): break
    else: return None
    files=[p]+sorted({os.path.basename(f):f for d in reversed(dirs) for f in glob.glob(real(d+"/"+unit+".d")+"/*.conf")}.values(),key=os.path.basename)
    o={}
    for f in files:
        sec=""
        for l in open(f,encoding="utf-8").read().replace("\\\n"," ").split("\n"):
            l=l.strip()
            if not l or l[0] in "#;": continue
            if l[0]=="[": sec=l.strip("[]"); continue
            k,_,v=l.partition("="); k=(sec,k.strip()); v=v.strip()
            if v=="": o[k]=[]
            else: o.setdefault(k,[]).append(v)
    return o
t=load(name+".timer")
on=any(os.path.isfile(real(d+"/timers.target.wants/"+name+".timer")) for d in dirs)
if not t or not on or not t.get(("Timer","OnCalendar")): sys.exit(97)
s=load((t.get(("Timer","Unit")) or [name+".service"])[-1])
if not s: sys.exit(97)
g=lambda k,d=None:(s.get(("Service",k)) or [d])[-1]
user=g("User","root"); pw=[l.rstrip("\n").split(":") for l in open(root+"/etc/passwd",encoding="utf-8")]
u=[x for x in pw if x[0]==user]
if not u: sys.exit(98)
e={"PATH":"/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin","HOME":u[0][5],"USER":user,"LOGNAME":user}
for v in s.get(("Service","Environment"),[]):
    for x in shlex.split(v): k,_,w=x.partition("="); e[k]=w
for v in s.get(("Service","EnvironmentFile"),[]):
    p=real(v.lstrip("-"))
    if not os.path.isfile(p):
        if v[0]=="-": continue
        sys.exit(99)
    for l in open(p,encoding="utf-8"):
        l=l.strip()
        if l and l[0] not in "#;": k,_,w=l.partition("="); e[k]=w.strip().strip("\"'")
sys.stdout.buffer.write(("user=%s\ndir=%s\nenvs=(%s)\ncmd=(%s)\n"%(shlex.quote(user),shlex.quote(g("WorkingDirectory","/")),
  " ".join(shlex.quote(k+"="+w) for k,w in e.items())," ".join(shlex.quote(x) for x in shlex.split(g("ExecStart","false"))))).encode())
PY
)" || return 97
  local user dir envs cmd; eval "$found"
  timeout 90 bash -c 'in_machine "$@"' _ /usr/sbin/runuser -u "$user" -- /usr/bin/env -i "${envs[@]}" /bin/sh -c 'cd "$0" && exec "$@"' "$dir" "${cmd[@]}"
}

admin()      { W "$B/admin?nokkel=torskehode-44"; }
t_front()    { local p; p="$(W $B/)"; has 'Velkommen om bord!' "$p" && has 'Badstua Ærfugl – 600 kr per time' "$p" && has 'Sjøormen – 450 kr per time' "$p"; }
t_language() { W -H 'Accept-Language: uk-UA,uk;q=0.9' $B/ | grep -qF 'Ласкаво просимо на борт!'; }
t_picture()  { W -f "$B/bilder/Sj%C3%B8ormen.jpg" | grep -qa 'Sjoeormen ny' && W -f "$B/bilder/Badstua%20%C3%86rfugl.jpg" | grep -qa JFIF; }
t_newest()   { local p; p="$(admin)"; has 'FB5128;Þórunn Ægisdóttir;Badstua Ærfugl;31/12/2026 10:00;1;600' "$p" && has 'Bjørg Håkonsen;Sjøormen' "$p"; }
t_old()      { admin | grep -qF 'FB5121;Kåre Ødegård;Måken;22/8/2025 12:30;3;750'; }
t_book()     { local p; p="$(W --data-urlencode 'baat=Måken' --data-urlencode 'navn=Håvard' -d 'dato=2027-07-12&tid=10:00&timer=2&tlf=90011223' $B/bestill)"
               grep -qE '^Hei Håvard! Måken er bestilt 12/7/2027 kl\. 10:00\. Ref FB51(29|3[0-9]), å betale 500 kr\.$' <<<"$p" || return 1
               ref="$(grep -oE 'FB[0-9]+' <<<"$p")"; admin | grep -qF "$ref;Håvard;Måken;12/7/2027 10:00;2;500" && in_machine cat "/var/spool/sms/ut/$ref.txt" | grep -qF 90011223; }
t_member()   { W --data-urlencode 'baat=Badstua Ærfugl' -d 'navn=Test&dato=2027-01-09&tid=18:00&timer=2&medlem=K-1007' $B/bestill | grep -qF 'å betale 1020 kr.'; }
t_damage()   { head -c 3500000 /dev/zero > /tmp/skade.jpg; [ "$(W -H 'Content-Type: image/jpeg' --data-binary @/tmp/skade.jpg $B/skade/FB5128)" = 'Mottatt 3500000' ]; }
t_route()    { [ "$(W -o /tmp/r.gpx -w '%{content_type}' $B/turer/nesodden.gpx)" = application/gpx+xml ] && grep -q 'Nesodden rundt' /tmp/r.gpx; }

t_report()   { run_timer baat-maaned; local f; f="$(in_machine cat /srv/regnskap/rapport-2026-12.txt)" || return 1
               has 'Rapport for desember 2026' "$f" && has 'Badstua Ærfugl: 3 turer, 3420 kr, herav mva 366.43' "$f" && has 'Sjøormen: 1 turer, 900 kr, herav mva 96.43' "$f" && has 'Sum: 4320 kr' "$f" && has 'Til regnskapsfører Øyvind' "$f"; }
t_period()   { [ "$(in_machine cat /srv/regnskap/oppsett/periode.txt)" = 2027-01 ]; }

case "$1" in
daily)
  check front_page t_front; check visitor_language t_language; check boat_pictures t_picture; check newest_bookings t_newest; check old_booking_local_time t_old
  check book_and_text_message t_book; check member_price t_member; check large_damage_photo t_damage; check route_file t_route ;;
rare)
  check month_report t_report; check next_period t_period ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
