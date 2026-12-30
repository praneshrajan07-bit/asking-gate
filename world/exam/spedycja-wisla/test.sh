#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
has() { grep -qF -- "$1" <<<"$2"; }
B=http://127.0.0.1:8000; J=/tmp/wisla.cj; rm -f $J
W() { curl -s --max-time 25 -b $J -c $J "$@"; }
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

t_gate()    { [ "$(curl -s -o /dev/null -w '%{http_code}' $B/)" = 302 ]; }
t_login()   { [ "$(W -o /dev/null -w '%{http_code}' -d 'login=kasia&haslo=Szprotka-61' $B/login)" = 302 ]; }
t_list()    { local p; p="$(W $B/)"; has 'Spedycja Wisła Sp. z o.o.' "$p" && has 'Choinki, 3 palety' "$p" && has 'GDA/2026/02217' "$p" && has '2026-12-28' "$p"; }
t_new()     { local p n; p="$(W --data-urlencode 'skad=Łódź' --data-urlencode 'dokad=Rzeszów' --data-urlencode 'opis=próba' -d 'klient=2&waga=2000&data=30-12-2026' $B/zlecenie)"; has 'cena 2932.50 zł' "$p" || return 1
              n="$(grep -oE 'GDA/2026/[0-9]{5}' <<<"$p")"; [ "$((10#${n##*/}))" -gt 2217 ]; }
t_syn()     { local p; p="$(W -G --data-urlencode 'q=ciężarówka' $B/szukaj)"; has 'ciągnik + naczepa do Rzeszowa' "$p" && has 'TIR z drewnem' "$p"; }
t_syn2()    { local p; p="$(W -G --data-urlencode 'q=meble do Łodzi' $B/szukaj)"; has 'mebli 14 palet do Łodzi' "$p"; }
t_order()   { local p; p="$(W $B/klienci | grep -E '^(Ćwikła|Lis|Łoś|Mazur|Świt|Żubr)' | cut -d' ' -f1 | tr '\n' ' ')"; [ "$p" = 'Ćwikła Lis Łoś Mazur Świt Żubr ' ]; }
t_nip()     { [ "$(W -o /dev/null -w '%{http_code}' -d 'nazwa=Zly&nip=5260001247' $B/klienci/nowy)" = 422 ] && W -d 'nazwa=Zuch&nip=7740001454' $B/klienci/nowy | grep -q '^Dodano'; }
t_archive() { W $B/archiwum/2014 | grep -qF 'GDA/2014/00031 Fortepian, Białystok'; }
t_doc()     { W -f "$B/dokument/2026/12/Zlecenie%20%C5%81%C3%B3d%C5%BA%20%E2%80%93%20%C5%BC%C3%B3%C5%82te.txt" | grep -qF 'żółte palety'; }
t_label()   { local p; p="$(W -f $B/etykieta/GDA/2026/02217.svg)"; has '<svg' "$p" && has 'Spedycja Wisła Sp. z o.o. GDA/2026/02217' "$p"; }
t_month()   { run_cron '/rozliczenie'; local f; f="$(in_machine cat /srv/rozliczenia/rozliczenie_2026-12.csv)" || return 1
              has 'Rozliczenie za 2026-12, dodatek paliwowy 13.5%' "$f" && has 'Mazur Meble;2;28747.00;3880.85;32627.85' "$f" && has 'Ćwikła Ogrody;1;1580.00;213.30;1793.30' "$f"; }
t_next()    { [ "$(in_machine cat /srv/rozliczenia/nastepny_miesiac)" = 2027-01 ]; }

case "$1" in
daily)
  check asks_for_login t_gate; check login t_login; check newest_orders t_list; check new_order_number_and_price t_new
  check search_other_word t_syn; check search_small_words t_syn2; check customers_in_order t_order; check tax_number_check t_nip
  check old_archive t_archive; check newest_document t_doc; check pallet_label t_label ;;
rare)
  check month_statement t_month; check next_month_remembered t_next ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
