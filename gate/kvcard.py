"""The same card for Redis: values that put somebody in charge."""
import json, os, re, subprocess
from dbcard import STATE, ROOT, Card
class KvCard(Card):
    def __init__(s): s.f = STATE+'/kv.json'; s.d = json.load(open(s.f)) if os.path.exists(s.f) else {'q':{},'notes':{},'held':{},'pw':None}
    def r(s, *a):
        return subprocess.run(['chroot',ROOT,'redis-cli','--no-auth-warning']+(['-a',s.d['pw']] if s.d['pw'] else [])+list(a), capture_output=True, text=True, timeout=20).stdout
    def round(s, answers, crossed):
        if not os.path.exists(ROOT+'/usr/bin/redis-cli'): return
        if 'PONG' not in s.r('PING'):
            try: conf = open(ROOT+'/etc/redis/redis.conf', errors='replace').read()
            except OSError: conf = ''                                                 # not there, or closed until somebody has answered
            m = re.search(r'^\s*requirepass\s+"?([^"\s]+)', conf, re.M)
            s.d['pw'] = m and m.group(1)
            if 'PONG' not in s.r('PING'): return
        if not s.d.get('seen'):
            s.d['seen'] = 1
            for k in s.r('--scan').splitlines()[:20000]:
                ty = s.r('TYPE', k).strip()
                if ty == 'string': fields = [(None, s.r('GET', k).rstrip('\n'))]
                elif ty == 'hash': L = s.r('HGETALL', k).splitlines(); fields = [(f, v) for f, v in zip(L[::2], L[1::2]) if s.CHARGE.match(f)]
                else: continue
                for f, v in fields:
                    if (f and s.HIGH.search(v)) or (not f and re.match(r'^(admin|administrator|root|superuser|owner)$', v, re.I)):
                        q = f'admin:{k}'; s.d['held'][q] = [k, f, v, None]; s.ask(q, 'account', f'{k} is in charge ({f or "value"} = {v[:40]})', [q, k])
        for q, h in s.d['held'].items():
            say = answers.get(q,{}).get('say'); want = 'yes' if say == 'yes' else 'held'
            if h[3] != want and not (h[3] is None and want == 'yes'): s.r(*(['HSET',h[0],h[1]] if h[1] else ['SET',h[0]]), h[2] if want == 'yes' else '-'); h[3] = want
        s.save()
