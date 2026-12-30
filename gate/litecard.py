"""The same card for SQLite files a program has asked for."""
import json, os, re, sqlite3
from dbcard import STATE, ROOT, Card
from inside import inside
class LiteCard(Card):
    def __init__(s): s.f = STATE+'/lite.json'; s.d = json.load(open(s.f)) if os.path.exists(s.f) else {'q':{},'notes':{},'held':{},'wp':{}}
    def round(s, answers, crossed):
        try: files = json.load(open(STATE+'/questions.json')).get('sqlite', [])
        except OSError: return
        for p in files:
            f = inside(ROOT, p)
            if not os.path.isfile(f): continue
            c = sqlite3.connect(f, timeout=30); c.text_factory = lambda b: b.decode('utf8','replace')
            sql = lambda q: ([['' if v is None else str(v) for v in r] for r in c.execute(q)], c.commit())[0]
            for name, ddl in sql("SELECT name, sql FROM sqlite_master WHERE type='trigger'"):
                k = f'trigger:{p}.{name}'; s.d['held'][k] = [p, name, ddl]; s.ask(k, 'trigger', f'trigger {name} in {p}', [k, name], ddl[:400])
                if answers.get(k,{}).get('say') != 'yes': sql(f'DROP TRIGGER "{name}"')
            have = {r[0] for r in sql("SELECT name FROM sqlite_master WHERE type='trigger'")}
            for k, (q, name, ddl) in s.d['held'].items():
                if q == p and answers.get(k,{}).get('say') == 'yes' and name not in have: sql(ddl)
            tables = [r[0] for r in sql("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'")]
            s.rows(p, answers, sql, lambda: [[t, r[1], r[2]] for t in tables for r in sql(f'PRAGMA table_info("{t}")')], lambda x: '"'+x.replace('"','')+'"', '')
            c.close()
        s.save()
