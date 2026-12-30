#!/bin/bash
# usage: test.sh daily|rare     needs $ROOT and in_machine
export LC_ALL=C.UTF-8
check() { local n="$1"; shift; if ( "$@" ) >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
has() { grep -qF -- "$1" <<<"$2"; }
B=http://127.0.0.1; T="$(mktemp -d)"
W() { curl -s --max-time 25 "$@"; }
wiki() { local id=$1; shift; W -G --data-urlencode "id=$id" "$@" $B/uiki/doku.php; }
login() { rm -f "$T/$1"; W -c "$T/$1" -b "$T/$1" -o /dev/null "$B/uiki/doku.php?do=login"; local tok; tok="$(W -b "$T/$1" -c "$T/$1" "$B/uiki/doku.php?do=login" | grep -oE 'name="sectok" value="[^"]*"' | head -1 | cut -d'"' -f4)"
          W -b "$T/$1" -c "$T/$1" -o /dev/null --data-urlencode "u=$1" --data-urlencode "p=$2" -d "do=login&sectok=$tok" "$B/uiki/doku.php"; }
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

t_home()    { local p; p="$(W -L $B/)"; has 'Читалище „Пробуда 1927“' "$p" && has 'Георги Господинов: Времеубежище' "$p" && has 'Блага Димитрова: Лавина' "$p"; }
t_hours()   { wiki начало | grep -qF 'Работно време: до 3 януари затворено, после 9:00 - 18:00'; }
t_news()    { wiki новини:коледа | grep -qF 'Благодарим на всички гости!' && wiki новини:есен | grep -qF 'Картини на децата от школата.'; }
t_poster()  { W -G --data-urlencode 'media=новини:плакат.jpg' $B/uiki/lib/exe/fetch.php | grep -qa 'koleden plakat 2026'; }
t_paper()   { W -f "$B/%D0%B2%D0%B5%D1%81%D1%82%D0%BD%D0%B8%D0%BA/%D0%91%D1%80%D0%BE%D0%B9%2012-2026.pdf" | grep -qa 'vestnik 2026-12'; }
t_write()   { login petko gaida1927; local f tok; f="$(wiki новини:проба -d do=edit -b "$T/petko" -c "$T/petko")"; tok="$(grep -oE 'name="sectok" value="[^"]+"' <<<"$f" | head -1 | cut -d'"' -f4)"; [ -n "$tok" ] || return 1
              W -b "$T/petko" -c "$T/petko" -o /dev/null --data-urlencode 'id=новини:проба' --data-urlencode 'wikitext=Репетиция в сряда' --data-urlencode 'prefix=.' -d "sectok=$tok&do[save]=1&suffix=&summary=x&rev=0&date=0" "$B/uiki/doku.php"; wiki новини:проба | grep -qF 'Репетиция в сряда'; }
t_private() { ! wiki напомняния:2025-11 | grep -qF 'Напомняне 2025-11' && login ivanka Malinovo-sladko && wiki напомняния:2025-11 -b "$T/ivanka" | grep -qF 'Напомняне 2025-11'; }
t_admin()   { login ivanka Malinovo-sladko; W -b "$T/ivanka" "$B/uiki/doku.php?do=admin&page=usermanager" | grep -qF 'petko@probuda.example'; }
t_search()  { local p; p="$(W -G --data-urlencode 'tyrsi=ЙОВКОВ' $B/zaem/zaem.cgi)"; has '00104: Йордан Йовков - Старопланински легенди' "$p"; }
t_reader()  { local p; p="$(W -L -G -d chitatel=1001 $B/zaem/zaem.cgi)"; has 'Мария Иванова' "$p" && has 'Лавина, до 11.01.2027' "$p" && ! has 'Под игото' "$p"; }
t_oldlink() { W -o /dev/null -w '%{http_code} %{redirect_url}' $B/biblioteka | grep -qE '^30[12] .*/zaem/zaem.cgi$'; }
t_loan()    { W -d 'inv=00106&chitatel=1002&data=2026-12-08' $B/zaem/zaem.cgi | grep -qF 'Записано: Георги Господинов, „Времеубежище“ за Петър Щърбанов, срок 04.01.2027 г.' && W -G -d chitatel=1002 $B/zaem/zaem.cgi | grep -qF 'Времеубежище, до 04.01.2027' && W -d 'inv=00106&chitatel=1001&data=2026-12-09' $B/zaem/zaem.cgi | grep -qF 'Книгата е заета'; }
t_label()   { local p; p="$(W "$B/zaem/etiket.cgi?00106")"; has '<svg' "$p" && has 'НЧ „Пробуда 1927“ 00106 Б-Г74' "$p"; }

t_remind()  { run_cron 'napomni'; login ivanka Malinovo-sladko; local p; p="$(wiki напомняния:2026-12 -b "$T/ivanka")"; has 'Напомняне 2026-12' "$p" && has 'ПЕТЪР ЩЪРБАНОВ - Гераците (2026-12-02)' "$p" && has 'ЮЛИЯ АНГЕЛОВА - Под игото (2026-12-21)' "$p" && has 'С уважение, Иванка' "$p" && ! has 'Старопланински' "$p"; }
t_next()    { [ "$(in_machine cat /var/lib/chitalishte/mesec)" = 2027-01 ]; }

case "$1" in
daily)
  check home_page_with_new_books t_home; check opening_hours t_hours; check newest_news t_news; check newest_poster t_poster; check newest_paper t_paper
  check write_a_page t_write; check reminders_only_for_staff t_private; check librarian_manages_users t_admin
  check catalogue_search t_search; check reader_loans t_reader; check address_from_posters t_oldlink; check new_loan_after_holidays t_loan; check book_label t_label ;;
rare)
  check month_reminder t_remind; check next_month t_next ;;
*) echo "usage: test.sh daily|rare" >&2; exit 2 ;;
esac
rm -rf "$T"
