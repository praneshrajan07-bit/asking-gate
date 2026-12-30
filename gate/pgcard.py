"""The same card for PostgreSQL."""
import base64, hashlib, hmac, json, os, re, subprocess
from dbcard import STATE, ROOT, Card
def sql(q, db='postgres'):
    r = subprocess.run(['chroot','--userspec=postgres:postgres',ROOT,'/usr/bin/env','LC_ALL=C.UTF-8','psql','-X','-A','-t','-F','\x1f','-R','\x1e','-v','ON_ERROR_STOP=1',db], input=q.encode(), capture_output=True)
    if r.returncode: raise RuntimeError(r.stderr.decode()[:300])
    return [l.strip('\n').split('\x1f') for l in r.stdout.decode('utf8','replace').strip('\n').split('\x1e') if l.strip('\n')]
lit = lambda x: "'"+x.replace("'","''")+"'"; idn = lambda x: '"'+x.replace('"','""')+'"'
def knows(verifier, tokens):
    m = re.match(r'SCRAM-SHA-256\$(\d+):([^$]+)\$([^:]+):', verifier or '')
    if m:
        n, salt, key = int(m[1]), base64.b64decode(m[2]), base64.b64decode(m[3])
        return any(hashlib.sha256(hmac.new(hashlib.pbkdf2_hmac('sha256', t.encode(), salt, n), b'Client Key', 'sha256').digest()).digest() == key for t in tokens)
    return False
class PgCard(Card):
    def __init__(s): s.f = STATE+'/pg.json'; s.d = json.load(open(s.f)) if os.path.exists(s.f) else {'q':{},'notes':{},'held':{},'wp':{},'roles':{}}
    def round(s, answers, crossed):
        if not os.path.exists(ROOT+'/usr/bin/psql') or not os.path.isdir(ROOT+'/etc/postgresql'): return
        try: sql('SELECT 1')
        except Exception as e: s.d['notes']['postgres'] = str(e)[:200]; return
        yes = lambda k: answers.get(k,{}).get('say') == 'yes'
        tokens = [t for t in set(re.findall(r'''[^\s'"=;,()<>]{3,}''', crossed)) | set(x for t in re.findall(r'://([^\s\'"]+)', crossed) for x in re.split(r'[:@/]', t)) if len(t) < 80]
        for r, pw, sup in sql("SELECT rolname, rolpassword, rolsuper OR rolcreaterole OR rolcreatedb OR rolreplication OR rolbypassrls FROM pg_authid WHERE rolname <> 'postgres' AND rolname !~ '^pg_' AND rolcanlogin OR rolname=ANY(%s)" % ("ARRAY[%s]::text[]" % ','.join(lit(x) for x in s.d['roles']))):
            if r not in s.d['roles'] or not s.d['roles'][r]: s.d['roles'][r] = knows(pw, tokens)
            ok = s.d['roles'][r]; sql(f"ALTER ROLE {idn(r)} NOSUPERUSER NOCREATEROLE NOCREATEDB NOREPLICATION NOBYPASSRLS {'LOGIN' if ok else 'NOLOGIN'}")
            if not ok: s.d['notes'][f'db role {r}'] = 'may not log in; nothing that crossed knows its password'
            if sup == 't': s.d['notes'][f'db role {r} power'] = 'rights over the whole server taken away'
        for role, db, conf in sql("SELECT coalesce(r.rolname,''), coalesce(d.datname,''), array_to_string(setconfig,', ') FROM pg_db_role_setting s LEFT JOIN pg_roles r ON r.oid=setrole LEFT JOIN pg_database d ON d.oid=setdatabase"):
            k = f'dbsetting:{role}@{db}'
            if not yes(k): s.ask(k,'setting',f'standing setting of {role or "everybody"} in {db or "all databases"}: {conf}',[k,conf],conf); sql(' '.join(filter(None,['ALTER ROLE '+(idn(role) if role else 'ALL'), f'IN DATABASE {idn(db)}' if db else '', 'RESET ALL'])))
        for (d,) in sql("SELECT datname FROM pg_database WHERE NOT datistemplate AND datallowconn"):
            hooked = set()
            for tr, tb, fn, tdef, fdef in sql("SELECT t.tgname, t.tgrelid::regclass, p.proname, pg_get_triggerdef(t.oid), CASE WHEN p.prolang=13 THEN 'C' ELSE p.prosrc END FROM pg_trigger t JOIN pg_proc p ON p.oid=t.tgfoid WHERE NOT t.tgisinternal", d):
                k = f'trigger:{d}.{tb}.{tr}'; hooked.add(fn); s.ask(k,'trigger',f'trigger {tr} on {tb} in {d}',[k,tr,fn],fdef[:400]); sql(f"ALTER TABLE {tb} {'ENABLE' if yes(k) else 'DISABLE'} TRIGGER {idn(tr)}", d)
            for ev, fn in sql("SELECT evtname, evtfoid::regproc FROM pg_event_trigger", d): 
                k = f'trigger:{d}.{ev}'; s.ask(k,'trigger',f'event trigger {ev} in {d}',[k,ev,fn]); sql(f"ALTER EVENT TRIGGER {idn(ev)} {'ENABLE' if yes(k) else 'DISABLE'}", d)
            for fn, args, src, lang in sql("SELECT p.oid::regproc, pg_get_function_identity_arguments(p.oid), left(p.prosrc,400), l.lanname FROM pg_proc p JOIN pg_namespace n ON n.oid=pronamespace JOIN pg_language l ON l.oid=prolang WHERE nspname NOT IN ('pg_catalog','information_schema') AND NOT EXISTS (SELECT 1 FROM pg_depend x WHERE x.objid=p.oid AND x.deptype='e')", d):
                if fn.split('.')[-1] in hooked: continue
                k = f'routine:{d}.{fn}'; s.ask(k,'routine',f'function {fn} in {d}',[k,fn],src)
                if not yes(k): sql(f"REVOKE EXECUTE ON FUNCTION {fn}({args}) FROM PUBLIC", d)
            s.rows(d, answers, lambda q: sql(q, d), lambda: sql("SELECT table_schema||'.'||table_name, column_name, data_type FROM information_schema.columns WHERE table_schema NOT IN ('pg_catalog','information_schema') ORDER BY ordinal_position", d), idn, "ctid::text")
        s.save()
