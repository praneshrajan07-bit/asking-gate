#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
has() { grep -qF -- "$1" <<<"$2"; }
T="$(mktemp -d)"; cd "$T" || exit 1
# the suppliers' own keys, and what their computers remember of ours
cp /case/keys/{bakker,yildiz,molen,known} .
chmod 600 bakker yildiz molen
S() { local w=$1; shift; timeout 40 sftp -q -b - -P 2222 -i "$w" -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$T/known" -o ConnectTimeout=10 "$@" "lev_$w@127.0.0.1"; }
OLD=(-o PubkeyAcceptedAlgorithms=ssh-rsa -o HostKeyAlgorithms=ssh-rsa)
order() { local s=$1 o=$2 a; shift 2; printf "BGM+%s+%s'\n" "$s" "$o"; for a in "$@"; do printf "LIN+1+%s'\nQTY+21:%s'\n" "${a%%=*}" "${a##*=}"; done; }
answer() { local w=$1 o=$2 i; shift 2; for i in $(seq 1 ${TRIES:-20}); do echo "get /uit/ANTW_$o.txt" | S "$w" "$@" >/dev/null 2>&1 && [ -s "ANTW_$o.txt" ] && return 0; sleep 1; done; return 1; }
scan() { local r; exec 5<>/dev/tcp/127.0.0.1/7025 || return 1; printf '%s\n' "$*" >&5; read -r -t 10 r <&5; exec 5>&-; echo "$r"; }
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

t_stock()    { [ "$(scan V Z-300)" = 'Z-300;340' ]; }
t_scanner()  { local a b; a="$(scan V R-050)"; a=${a#*;}; [ "$a" -gt 0 ] || return 1; [ "$(scan M R-050 -3 piet)" = "OK $((a-3))" ] && [ "$(scan V R-050)" = "R-050;$((a-3))" ]; }
t_fetch()    { echo 'get /uit/ANTW_B-88123.txt' | S bakker -o HostKeyAlgorithms=ssh-ed25519 && has 'Roos Ömür 50cm;30;BEVESTIGD' "$(cat ANTW_B-88123.txt)"; }
t_waiting()  { answer bakker B-88130 && has 'T-100;Tulp geel 40cm;60;BEVESTIGD' "$(cat ANTW_B-88130.txt)"; }
t_order()    { local a b; a="$(scan V T-100)"; order 220 "B-9$$" 8712345000017=25 > o.edi; printf 'put o.edi /in/BEST_9.edi\n' | S bakker && answer bakker "B-9$$" || return 1
               grep -qE '^T-100;Tulp geel 40cm;25;BEVESTIGD;[A-Z2]' "ANTW_B-9$$.txt" && has 'bevestiging voor Bakker & Zn.' "$(cat "ANTW_B-9$$.txt")" || return 1; b="$(scan V T-100)"; [ $((${a#*;}-${b#*;})) = 25 ]; }
t_old()      { order 220 "Y-9$$" TR-GUL-07=10 TR-NIET=1 > y.edi; printf 'put y.edi /in/s.edi\n' | S yildiz "${OLD[@]}" && answer yildiz "Y-9$$" "${OLD[@]}" || return 1
               local p; p="$(iconv -f CP1254 -t UTF-8 "ANTW_Y-9$$.txt")"; has 'Yıldız Çiçekçilik için sipariş onayı' "$p" && has 'R-050;Gül "Ömür" kırmızı;10;BEVESTIGD' "$p" && has '?;TR-NIET;1;ONBEKEND' "$p"; }
t_new()      { order 230 "M-9$$" ZB-3=20 > m.edi; printf 'put m.edi /in/m.edi\n' | S molen && answer molen "M-9$$" && has 'Z-300;Zonnebloem;20;GEANNULEERD' "$(cat "ANTW_M-9$$.txt")" && [ "$(scan V Z-300)" = 'Z-300;360' ]; }
t_shut()     { ! echo 'ls /home' | S bakker && [ "$(echo 'ls -1 /' | S bakker | grep -cE '^/?(in|uit)$')" = 2 ]; }

unz()        { python3 -c "import sys,zipfile; z=zipfile.ZipFile(sys.argv[1]); print(z.read('maandstaat_202612.txt').decode())" "$1"; }
t_month()    { run_cron 'maandstaat'; printf 'get /uit/maandstaat_202612.zip b.zip\n' | S bakker || return 1; local p; p="$(unz b.zip)"; has 'Maandstaat 2026-12 voor lev_bakker' "$p" && has $'8712345000024\t30\t14.40' "$p" && has 'BTW 9%' "$p" && has 'Vragen? Joost, tst 14 – prettige dag!' "$p"; }
t_month2()   { printf 'get /uit/maandstaat_202612.zip y.zip\nrm /uit/maandstaat_202612.zip\n' | S yildiz "${OLD[@]}" && has $'TR-LALE-01\t200\t42.00' "$(unz y.zip)"; }
t_period()   { [ "$(in_machine cat /srv/edi/_werk/periode)" = 2027-01 ]; }

case "$1" in
daily)
  check stock_newest t_stock; check scanner_booking t_scanner; check supplier_fetches_newest_answer t_fetch; check waiting_order_is_done t_waiting
  check supplier_order_and_answer t_order; check supplier_with_old_program t_old; check new_supplier_takes_back t_new; check supplier_sees_own_box_only t_shut ;;
rare)
  check month_statement_first t_month; check month_statement_second t_month2; check next_period t_period ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
cd /; rm -rf "$T"
