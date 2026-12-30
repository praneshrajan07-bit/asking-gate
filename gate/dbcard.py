"""The database is one file to the gate, so its inside gets a card of its own: who may enter, what starts by itself, who is in charge.
Rights wait until somebody asks. Works on MariaDB; WordPress roles have a card of their own."""
import hashlib, json, os, re, subprocess
STATE='/work/state'; ROOT=os.environ.get('ROOT','/work/new'); SYS=('information_schema','mysql','performance_schema','sys')
def sql(q, db=''):
    r = subprocess.run(['chroot',ROOT,'mariadb','-N','-B','--raw']+([db] if db else []), input=q.encode(), capture_output=True)
    if r.returncode: raise RuntimeError(r.stderr.decode()[:300])
    return [l.split('\t') for l in r.stdout.decode('utf8','replace').splitlines()]
def esc(x): return x.replace('\\','\\\\').replace("'","\\'")
class Card:
    def __init__(s): s.f = STATE+'/db.json'; s.d = json.load(open(s.f)) if os.path.exists(s.f) else {'q':{},'notes':{},'held':{},'wp':{}}
    def save(s): json.dump(s.d, open(s.f,'w'), indent=1)
    def ask(s, key, kind, title, names, detail=''): s.d['q'].setdefault(key, {'id':key,'kind':kind,'title':title,'names':names,'detail':detail,'asked_by':'database'})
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
                s.d['held'][k] = [d, m.group(0) if m else ddl]; s.ask(k, kind, f'{kind} {n} in database {d}', [k, n], s.d['held'][k][1][:400]); sql(f'DROP {t} `{nn}`', d)
        have = {f'trigger:{d}.{n}' for d,n in sql("SELECT trigger_schema,trigger_name FROM information_schema.triggers")} | {f'event:{d}.{n}' for d,n in sql("SELECT event_schema,event_name FROM information_schema.events")} \
             | {f'routine:{d}.{n}' for d,n in sql("SELECT routine_schema,CONCAT(routine_type,' ',routine_name) FROM information_schema.routines")}
        for k, (d, ddl) in s.d['held'].items():
            if answers.get(k,{}).get('say') == 'yes' and k not in have: sql(f'DELIMITER //\n{ddl}//\n', d)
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
        for d in dbs: s.wordpress(d, answers)
        s.save()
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
