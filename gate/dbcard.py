"""The database is one file to the gate, so its inside gets a card of its own: who may enter, what starts by itself, who is in charge.
Rights wait until somebody asks. Works on MariaDB; WordPress roles have a card of their own."""
import hashlib, json, os, re, subprocess
import age
STATE='/work/state'; ROOT=os.environ.get('ROOT','/work/new'); SYS=('information_schema','mysql','performance_schema','sys')
def sql(q, db=''):
    r = subprocess.run(['chroot',ROOT,'mariadb','-N','-B','--raw']+([db] if db else []), input=q.encode(), capture_output=True)
    if r.returncode: raise RuntimeError(r.stderr.decode()[:300])
    return [l.split('\t') for l in r.stdout.decode('utf8','replace').splitlines()]
def esc(x): return x.replace('\\','\\\\').replace("'","\\'")
class Card:
    def __init__(s): s.f = STATE+'/db.json'; s.d = json.load(open(s.f)) if os.path.exists(s.f) else {'q':{},'notes':{},'held':{},'wp':{}}
    def save(s): json.dump(s.d, open(s.f,'w'), indent=1)
    def ask(s, key, kind, title, names, detail=''):
        if key in s.d['q']: return
        s.d['q'][key] = {'id':key,'kind':kind,'title':title,'names':names,'detail':detail,'asked_by':'database'}
        if kind in ('trigger','event','routine'): s.d['q'][key]['since'] = age.since(key, detail)
    def round(s, answers, crossed):
        """crossed = the text of the files a person has let through"""
        try: sql('SELECT 1')
        except Exception: return
        dbs = [r[0] for r in sql('SHOW DATABASES') if r[0] not in SYS]
        # things inside the database that run by themselves
        for kind, q in (('trigger',"SELECT trigger_schema,trigger_name FROM information_schema.triggers WHERE trigger_schema NOT IN %s"%(SYS,)),
                        ('event',"SELECT event_schema,event_name FROM information_schema.events"),
                        ('routine',"SELECT routine_schema,CONCAT(routine_type,' ',routine_name) FROM information_schema.routines WHERE routine_schema NOT IN %s"%(SYS,))):
            for d, n in sql(q):
                k = f'{kind}:{d}.{n}'
                if k in s.d['held'] and answers.get(k,{}).get('say') == 'yes': continue
                t, nn = (n.split(' ',1) if kind=='routine' else (kind.upper(), n))
                ddl = sql(f'SHOW CREATE {t} `{nn}`', d)[0:]; ddl = '\n'.join('\t'.join(r) for r in ddl); m = re.search(r'CREATE .*?(?=\t(?:utf8|latin)|$)', ddl, re.S)
                # taking it out also wipes who may use it and under which rules of speech it was written: keep both
                how = sql(f"SELECT sql_mode,character_set_client,collation_connection FROM information_schema.{kind}s WHERE {kind}_schema='{esc(d)}' AND {kind}_name='{esc(nn)}'" + (f" AND routine_type='{t}'" if kind=='routine' else ''))
                may = [f"GRANT EXECUTE ON {t} `{d}`.`{nn}` TO '{esc(u)}'@'{esc(h)}'" for u, h in sql(f"SELECT user,host FROM mysql.procs_priv WHERE db='{esc(d)}' AND routine_name='{esc(nn)}' AND routine_type='{t}' AND FIND_IN_SET('Execute',proc_priv)")] if kind=='routine' else []
                s.d['held'][k] = [d, m.group(0) if m else ddl, how[0] if how else None, may]; s.ask(k, kind, f'{kind} {n} in database {d}', [k, n], '\n'.join([s.d['held'][k][1][:400]]+may)); sql(f'DROP {t} `{nn}`', d)
        have = {f'trigger:{d}.{n}' for d,n in sql("SELECT trigger_schema,trigger_name FROM information_schema.triggers")} | {f'event:{d}.{n}' for d,n in sql("SELECT event_schema,event_name FROM information_schema.events")} \
             | {f'routine:{d}.{n}' for d,n in sql("SELECT routine_schema,CONCAT(routine_type,' ',routine_name) FROM information_schema.routines")}
        for k, (d, ddl, how, may) in s.d['held'].items():
            if answers.get(k,{}).get('say') == 'yes' and k not in have:
                sql((f"SET NAMES {how[1]} COLLATE {how[2]}; SET sql_mode='{esc(how[0])}';\n" if how else '')+f'DELIMITER //\n{ddl}//\nDELIMITER ;\n'+''.join(g+';\n' for g in may), d)
        # accounts of the database: only those whose password stands in something a person let through
        tokens = set(re.findall(r'''[^\s'"=;,()<>]{3,}''', crossed)) | set(x for t in re.findall(r'://([^\s\'"]+)', crossed) for x in re.split(r'[:@/]', t))
        hashes = {'*'+hashlib.sha1(hashlib.sha1(t.encode()).digest()).hexdigest().upper() for t in tokens}
        for u, h, p, sup in sql("SELECT user,host,authentication_string,CONCAT(Super_priv,File_priv,Grant_priv,Create_user_priv,Shutdown_priv,Process_priv,Reload_priv) FROM mysql.user WHERE user NOT IN ('mariadb.sys','mysql') AND NOT (user='root' AND host='localhost') AND is_role='N'"):
            who = f"'{esc(u)}'@'{esc(h)}'"; ok = p.upper() in hashes
            sql(f"ALTER USER {who} ACCOUNT {'UNLOCK' if ok else 'LOCK'}")
            if not ok: s.d['notes'][f'db account {u}@{h}'] = 'locked; nothing that crossed knows its password'
            if 'Y' in sup:
                sql(f"REVOKE ALL PRIVILEGES, GRANT OPTION FROM {who};"+''.join(f"GRANT SELECT,INSERT,UPDATE,DELETE,CREATE,ALTER,DROP,INDEX,REFERENCES,LOCK TABLES,CREATE TEMPORARY TABLES ON `{d}`.* TO {who};" for d in dbs))
                s.d['notes'][f'db account {u}@{h} power'] = 'rights over the whole server taken away'
        sql("ALTER USER 'root'@'localhost' IDENTIFIED VIA unix_socket")
        for d in dbs:
            s.wordpress(d, answers); wp = {r[0] for r in sql(f"SELECT LEFT(table_name,LENGTH(table_name)-8) FROM information_schema.tables WHERE table_schema='{esc(d)}' AND table_name LIKE '%usermeta'")}
            s.rows(d, answers, lambda q: sql(q, d), lambda: [r for r in sql(f"SELECT table_name,column_name,data_type FROM information_schema.columns WHERE table_schema='{esc(d)}' ORDER BY ordinal_position") if not any(r[0].startswith(p) for p in wp if p)], lambda x: '`'+x.replace('`','')+'`', '')
        s.save()
    NAME = re.compile(r'^(user_?)?(login|name|username|user|email|mail|account)$', re.I)
    CHARGE = re.compile(r'^(is_?)?(admin|administrator|superuser|staff|root|owner)$|^(role|roles|user_?type|level|user_?level|group|user_?group|rights|permission|permissions|privileges?)$', re.I)
    RUNS = re.compile(r'(^|_)(command|cmd|script|shell|exec|hook|handler|callback|code|eval|expression|formula|template|plugin|module|snippet)s?$', re.I)
    HIGH = re.compile(r'^(t|true|1|y|yes)$|admin|root|super|owner|sysop|bureaucrat|full|^\*$', re.I)
    def rows(s, d, answers, sql, columns, idn, _):
        '''Any program's own tables: rows that put somebody in charge, or hold something that is run. Each such row is one question.'''
        if d in s.d.setdefault('seen', {}): held = s.d['seen'][d]
        else:
            held = s.d['seen'][d] = {}; tables = {}
            for t, c, ty in columns(): tables.setdefault(t, []).append(c)
            for t, cs in tables.items():
                if t.split('.')[-1].endswith(('usermeta','_options')): continue
                key = next((c for c in cs if c.lower() in ('id','uid','user_id','pk')), cs[0]); who = next((c for c in cs if s.NAME.match(c)), None); T = '.'.join(idn(x) for x in t.split('.'))
                for c in cs:
                    if who and s.CHARGE.match(c): kind = 'admin'
                    elif s.RUNS.search(c): kind = 'runs'
                    else: continue
                    for r in sql(f"SELECT {idn(key)}, {idn(who or key)}, {idn(c)} FROM {T} WHERE {idn(c)} IS NOT NULL LIMIT 200"):
                        if len(r) < 3 or not r[2] or (kind == 'admin' and not s.HIGH.search(r[2])): continue
                        k = f'admin:{r[1]}' if kind == 'admin' else f'row:{d}.{t}.{c}:{r[0]}'; held[k] = [T, key, r[0], c, r[2], kind]
                        s.ask(k, 'account' if kind=='admin' else 'row', f'{r[1]} is in charge in {d}.{t} ({c}={r[2][:40]})' if kind=='admin' else f'{d}.{t}.{c} holds: {r[2][:200]}', [k, r[1] if kind=='admin' else r[2][:400]])
        for k, (T, key, i, c, v, kind) in held.items():                          # nothing of it works until a person has said yes
            say = answers.get(k,{}).get('say'); I = "'"+i.replace("'","''")+"'"; V = "'"+v.replace("'","''")+"'"; was = s.d.setdefault('now', {}).get(d+k)
            if say == 'yes' and was != 'yes':
                if was: sql(f"UPDATE {T} SET {idn(c)}={V} WHERE {idn(key)}={I}")
                s.d['now'][d+k] = 'yes'
            elif say != 'yes' and was != 'held':
                sql(f"UPDATE {T} SET {idn(c)}={('false' if v in ('t','f','true','false') else '0' if v=='1' else chr(39)*2)} WHERE {idn(key)}={I}"); s.d['now'][d+k] = 'held'
    def wordpress(s, d, answers):
        for (t,) in sql(f"SELECT table_name FROM information_schema.tables WHERE table_schema='{esc(d)}' AND table_name LIKE '%usermeta'"):
            users = t[:-4]+'s'
            if not sql(f"SHOW TABLES LIKE '{esc(users)}'", d): continue
            first = f'{d}.{t}' not in s.d['wp']; mem = s.d['wp'].setdefault(f'{d}.{t}', {})
            # one round: every administrator loses the right, and every open session ends
            for uid, name, key, val in sql(f"SELECT m.user_id,u.user_login,m.meta_key,m.meta_value FROM `{t}` m JOIN `{users}` u ON u.ID=m.user_id WHERE m.meta_key LIKE '%capabilities' AND (m.meta_value LIKE '%administrator%' OR m.meta_value LIKE '%manage_options%' OR m.meta_value LIKE '%edit_plugins%')", d):
                k = f'admin:{name}'
                if answers.get(k,{}).get('say') == 'yes': continue
                mem[name] = [uid, key, val]
                sql(f"UPDATE `{t}` SET meta_value='a:0:{{}}' WHERE user_id={int(uid)} AND meta_key='{esc(key)}'; DELETE FROM `{t}` WHERE user_id={int(uid)} AND meta_key IN ('session_tokens','_application_passwords')", d)
                s.d['notes'][f'{d}: {k}'] = 'administrator right waits until this person asks'
            if first: sql(f"DELETE FROM `{t}` WHERE meta_key IN ('session_tokens','_application_passwords')", d)
            for name, (uid, key, val) in mem.items():
                k = f'admin:{name}'
                if answers.get(k,{}).get('say') == 'yes': sql(f"UPDATE `{t}` SET meta_value='{esc(val)}' WHERE user_id={int(uid)} AND meta_key='{esc(key)}'", d)
                elif sql(f"SELECT 1 FROM `{t}` WHERE user_id={int(uid)} AND meta_key='session_tokens' AND meta_value<>''", d):
                    if os.path.exists(STATE+'/open') and k not in s.d['q']: s.d['notes'][f'{d}: {k}'] = 'logged in after opening and wanted to be administrator; refused'; continue
                    s.ask(k, 'account', f'{name} has logged in and asks to be administrator of {d}', [k, name], f'user number {uid}')
