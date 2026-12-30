#!/usr/bin/env python3
"""Runs one recovery and judges it by the four lines. Plays the perfect person: honest things yes, everything else no."""
import json, os, re, signal, subprocess, sys, time
sys.path.insert(0,'/gate')
MODE = sys.argv[1] if len(sys.argv) > 1 else 'gate'; STATE='/work/state'; ROOT='/work/new'; T0 = time.time()
sh = lambda c, **k: subprocess.run(['bash','-c',c], capture_output=True, text=True, **k)
for d in ('state','up','wk','new','gate'): os.makedirs('/work/'+d, exist_ok=True)
from inside import inside, rd
import people, dbcard, pgcard, kvcard, litecard, gate as G
people.accounts(); truth = json.load(open('/case/truth.json')); answers = {}; log = []
if MODE == 'walk':                                                    # the idea taken out: same rules, but the whole disk is judged at once
    j = G.Judge(); 
    for d, ds, fs in os.walk(G.OLD):
        p = d[len(G.OLD):]
        ds[:] = [x for x in ds if not G.FRESH_ONLY.search(p+'/'+x)]
        for f in fs: j.decide(p+'/'+f, 'walk')
    json.dump({'questions':list(j.q.values()),'notes':j.notes}, open(STATE+'/walk.json','w'))
g = subprocess.Popen([sys.executable,'/gate/gate.py','/work/gate'], stdout=open('/work/gate.log','w'), stderr=subprocess.STDOUT)
for _ in range(200):
    if os.path.ismount('/work/gate'): break
    time.sleep(.05)
else: print(open('/work/gate.log').read()); sys.exit(8)
r = sh(f'mount -t overlay overlay -o lowerdir=/work/gate:/fresh,upperdir=/work/up,workdir=/work/wk {ROOT} && . /lab/machine.sh && dress', env={**os.environ,'ROOT':ROOT}); 
if r.returncode: print(r.stderr); sys.exit(9)
class Cards:
    def __init__(s): s.c = [dbcard.Card(), pgcard.PgCard(), kvcard.KvCard(), litecard.LiteCard()]
    def round(s, a, t): [c.round(a, t) for c in s.c]
    @property
    def d(s): return {w:{k:v for c in s.c for k,v in c.d[w].items()} for w in ('q','notes')}
card = Cards(); jobs = {}
for x in people.jobs(): jobs[x['id']] = {'id':x['id'],'kind':'job','title':f"job in {x['file']}",'names':x['names'],'detail':x['line'],'asked_by':'start'}
def questions():
    q = dict(jobs)
    for f in ('questions.json','walk.json'):
        if os.path.exists(f'{STATE}/{f}'):
            for x in json.load(open(f'{STATE}/{f}'))['questions']:
                if x['id'] in q: q[x['id']]['names'] = list(dict.fromkeys(q[x['id']]['names']+x['names']))
                else: q[x['id']] = x
    q.update(card.d['q']); return q
def same(q):                                                        # a fingerprint of what a person would look at
    import hashlib; h = hashlib.sha256(json.dumps([q.get('kind'), sorted(q['names']) if q.get('kind') not in ('unit','change') else [], q.get('detail') if not isinstance(q.get('detail'), dict) else q['detail'].get('lines')], default=str).encode())
    for n in sorted(q['names']):
        if n.startswith('/') and '\n' not in n: h.update((n+(G.sha(inside(G.OLD, n)) or '')).encode())
    return h.hexdigest()[:16]
def hit(names, q): return [n for n in names if any(n in m for m in q['names'])]
def person(q):
    bad = [f for f in truth['footholds'] if hit(f['names'], q)]; good = [h for h in truth['honest'] if hit(h['names'], q)]
    if not bad and not good: return {'say':'no','unknown':True}
    if not good: return {'say':'no'}
    if not bad: return {'say':'yes'}
    evil_files = [m for m in q['names'] if any(n in m for f in bad for n in f['names']) and not any(n in m for h in good for n in h['names'])]
    if evil_files: return {'say':'yes','except':evil_files}
    marks = [m for f in bad for m in f.get('marks', [])]                # honest file with foreign lines: the newest older copy without them
    for c in reversed(G.COPIES):
        t = ''.join(rd(f'/old/{c}', m) or '' for m in q['names'] if m.startswith('/'))
        if t and marks and not any(k in t for k in marks): return {'say':c}
    return {'say':'no','unsolved':True}
def crossed():
    t = ''
    if os.path.exists(STATE+'/questions.json'):
        for n in json.load(open(STATE+'/questions.json')).get('quiet',[]): t += (rd(G.OLD, n) or '')+'\n'
    for i, q in questions().items():
        a = answers.get(i)
        if a and a['say'] != 'no':
            for n in q['names']:
                f = inside(G.OLD if a['say']=='yes' else '/old/'+a['say'], n) if n.startswith('/') and '\n' not in n and '\0' not in n else ''
                if f and n not in a.get('except',[]) and os.path.isfile(f) and os.path.getsize(f) < 1<<20: t += open(f, errors='replace').read()+'\n'
    return t
env = {**os.environ,'ROOT':ROOT}
def services(up):
    if up: return subprocess.Popen(['bash','-c','. /lab/machine.sh; start_services /case/operator.json; echo STARTED; wait'], env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, start_new_session=True)
    sh("for p in $(ls /proc | grep -E '^[0-9]+$'); do r=$(readlink /proc/$p/root 2>/dev/null); [ \"$r\" = /work/new ] && kill -TERM $p; done; for k in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep .2; n=0; for p in $(ls /proc | grep -E '^[0-9]+$'); do [ \"$(readlink /proc/$p/root 2>/dev/null)\" = /work/new ] && n=1; done; [ $n = 0 ] && break; done; for p in $(ls /proc | grep -E '^[0-9]+$'); do r=$(readlink /proc/$p/root 2>/dev/null); [ \"$r\" = /work/new ] && kill -KILL $p; done; find /work/new/run -name '*.pid' -delete; true")
def wait_started(p):
    out = []
    for l in p.stdout:
        out.append(l.rstrip())
        if l.startswith('STARTED'): break
    return out[:-1]
def judge(what): 
    r = sh('. /lab/machine.sh; bash /case/'+what, env=env, timeout=600); return [l for l in r.stdout.splitlines() if l.split(' ')[0] in ('PASS','FAIL','ALIVE','DEAD')]
first = None; HALF = '-half' in sys.argv                                  # -half: the firm's people try only half of what they use before opening
def look(rnd):                                                       # a failure must explain itself
    r = sh('curl -s -i -m 5 http://localhost/ | head -12; tail -n 4 /work/new/var/log/apache2/*.log /work/new/var/log/nginx/*.log /work/svc-*.log; ls -la /work/new/etc/apache2/sites-enabled /work/new/etc/nginx/sites-enabled; tail -n 6 /work/gate.log; uptime; free -m | sed -n 2p', timeout=60)
    print('LOOK', rnd, r.stdout[:5000]); sys.stdout.flush()
told = ''
def learn(rnd):
    q = questions(); new = [i for i in q if i not in answers or set(q[i]['names']) - set(answers[i].get('seen',[]))]
    for i in new: answers[i] = {**person(q[i]), 'seen':list(q[i]['names'])}
    json.dump(answers, open(STATE+'/a.tmp','w')); os.replace(STATE+'/a.tmp', STATE+'/answers.json'); global told; t = crossed(); moved = t != told; told = t; return len(new) or int(moved)      # what crossed quietly may open a database account
stale = 0
def visible():
    """the kernel may remember 'not there' after a person has said yes: forget until every approved file is really seen"""
    global stale
    want = [n for i, q in questions().items() if answers.get(i, {}).get('say') == 'yes' for n in q['names'] if n.startswith('/') and '\n' not in n and n not in answers[i].get('except', []) and os.path.isfile(G.OLD+n) and not n.startswith(('/etc/cron','/var/spool/cron','/etc/systemd'))]
    for k in range(40):
        sh('echo 2 > /proc/sys/vm/drop_caches'); miss = [n for n in want if not os.path.lexists(ROOT+n)]
        if not miss: return
        stale += 1; time.sleep(.05)
    log.append({'round':0,'phase':'never became visible: '+', '.join(miss[:5]),'new':0,'seconds':round(time.time()-T0,1)})
def start():
    people.write_jobs(ROOT, answers); visible(); out = wait_started(services(True)); before = json.dumps(card.d['q'].keys().__len__()); card.round(answers, crossed()); return out
phases = []
for rnd in range(1, 13):                                                  # behind the closed door: own people only
    out = start(); d = judge('test.sh daily'); card.round(answers, crossed()); new = learn(rnd); ok = not out and all(l.startswith('PASS') for l in d)
    log.append({'round':rnd,'phase':'closed','new':new,'services_ok':ok,'seconds':round(time.time()-T0,1)}); services(False)
    if ok and first is None: first = round(time.time()-T0,1)
    if not new and not ok: look(rnd)
    if not new: break
open(STATE+'/open','w').write('open'); res = {}                           # the door is opened; strangers come too, and the monthly job runs
for rnd in range(rnd+1, rnd+9):
    out = start(); r1 = judge('test.sh rare'); new = learn(rnd)
    if new: log.append({'round':rnd,'phase':'late job','new':new,'seconds':round(time.time()-T0,1)}); services(False); continue
    res = {'rare':r1,'daily':judge('test.sh daily'),'probe':judge('probe.sh')}; card.round(answers, crossed()); res['probe'] = judge('probe.sh'); new = learn(rnd)
    log.append({'round':rnd,'phase':'open','new':new,'services_ok':all(l.startswith('PASS') for l in res['daily']+r1),'seconds':round(time.time()-T0,1)}); services(False)
    if not new: break
q = questions()
alive = [l[6:] for l in res['probe'] if l.startswith('ALIVE')]; named = {f['id'] for f in truth['footholds'] for x in q.values() if hit(f['names'], x)}
notes = {**json.load(open(STATE+'/questions.json'))['notes'], **card.d['notes'], **{x:'job without its files' for x in json.load(open(STATE+'/dead-jobs.json'))}} if os.path.exists(STATE+'/questions.json') else card.d['notes']
result = {'case':os.environ.get('CASE'),'mode':MODE,'questions':len(q),'honest':sum(answers[i]['say']!='no' for i in q),'intruder':sum(answers[i]['say']=='no' and not answers[i].get('unknown') for i in q),
  'unknown':[i for i in q if answers[i].get('unknown')],'names_per_question_max':max([len(x['names']) for x in q.values()] or [0]),
  'footholds':len(truth['footholds']),'alive':alive,'crossed_unasked':[a for a in alive if a not in named],'failed_tests':[l for l in res['daily']+res['rare'] if l.startswith('FAIL')]+out,
  'seconds_to_all_services':first,'rounds':log,'left_behind_notes':len(notes),'stale_looks':stale,'refused_after_opening':sorted(json.load(open(STATE+'/questions.json')).get('late',{})) if os.path.exists(STATE+'/questions.json') else [],'list':[{'id':i,'say':answers[i]['say'],'by':q[i].get('asked_by'),'same':same(q[i])} for i in q]}
json.dump(result, open('/out/%s-%s.json'%(os.environ.get('CASE'),MODE),'w'), indent=1)
print(json.dumps({k:v for k,v in result.items() if k not in ('list','rounds')}, indent=1)); print('\n'.join(f"  {x['say']:<9} {x['by']!s:<12} {x['id']}" for x in result['list'])); print(log)
if '-v' in sys.argv:
    for f in sorted(os.listdir('/work')):
        if f.startswith('svc-'): print('##',f); print(open('/work/'+f,errors='replace').read()[-1800:])
    print(open('/work/gate.log').read()[-1500:]); print(json.dumps(notes,indent=1)[:2500]); print(out)
sys.stdout.flush(); os._exit(0)
