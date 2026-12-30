#!/usr/bin/env python3
"""Runs one recovery and judges it by the four lines. Plays the perfect person: honest things yes, everything else no."""
import json, os, re, signal, subprocess, sys, threading, time
sys.path.insert(0,'/gate')
MODE = sys.argv[1] if len(sys.argv) > 1 else 'gate'; STATE='/work/state'; ROOT='/work/new'; T0 = time.time()
sh = lambda c, **k: subprocess.run(['bash','-c',c], capture_output=True, text=True, **k)
for d in ('state','up','wk','new','gate'): os.makedirs('/work/'+d, exist_ok=True)
from inside import inside, rd
import people, dbcard, pgcard, kvcard, litecard, say, gate as G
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
card = Cards(); jobs = {}; rehearsed = {}
for x in people.jobs(): jobs[x['id']] = {'id':x['id'],'kind':'job','title':f"job in {x['file']}",'names':x['names'],'detail':x['line'],'since':x['since'],'asked_by':'start'}
def questions():
    q = dict(jobs)
    for f in ('questions.json','walk.json'):
        if os.path.exists(f'{STATE}/{f}'):
            for x in json.load(open(f'{STATE}/{f}'))['questions']:
                if x['id'] in q: q[x['id']]['names'] = list(dict.fromkeys(q[x['id']]['names']+x['names']))
                else: q[x['id']] = x
    q.update(rehearsed); q.update(card.d['q']); return q                    # what was asked in the rehearsal was asked
def same(q):                                                        # a fingerprint of what a person would look at
    import hashlib; h = hashlib.sha256(json.dumps([q.get('kind'), sorted(q['names']) if q.get('kind') not in ('unit','change') else [], q.get('detail') if not isinstance(q.get('detail'), dict) else q['detail'].get('lines')], default=str).encode())
    for n in sorted(q['names']):
        if n.startswith('/') and '\n' not in n: h.update((n+(G.sha(inside(G.OLD, n)) or '')).encode())
    return h.hexdigest()[:16]
def hit(names, q): return [n for n in names if any(n in m for m in q['names'])]
NEED = '-need' in sys.argv; trying = NEED; spare = {}              # -need: a sealed rehearsal finds out first what is needed at all
OLDER = '-older' in sys.argv; dated = {}                            # -older: and of what is needed, the older version, if every check passes with it
SELF = ('job','trigger','event','routine')                          # what starts by itself can never complain that it was left out: it is always asked
def person(q):
    if trying: return {'say':'yes'}
    if q.get('id') in spare: return {'say':'no','spare':True}
    if q.get('id') in dated: return {'say':dated[q['id']],'spare':True}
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
def half(what):                                                    # the firm's people try only the first half of what they use
    total = sum(1 for l in open('/case/test.sh', encoding='utf8', errors='replace').read().replace(';','\n').splitlines() if l.strip().startswith('t ')) - 1
    p = subprocess.Popen(['bash','-c','. /lab/machine.sh; bash /case/'+what], env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, start_new_session=True); out = []
    for l in p.stdout:
        if l.startswith(('PASS','FAIL')): out.append(l.strip())
        if len(out) >= max(1, total//2): break
    try: os.killpg(p.pid, signal.SIGKILL)
    except OSError: pass
    return out
def judge(what): 
    r = sh('. /lab/machine.sh; bash /case/'+what, env=env, timeout=600); return [l for l in r.stdout.splitlines() if l.split(' ')[0] in ('PASS','FAIL','ALIVE','DEAD')]
first = None; HALF = '-half' in sys.argv                                  # -half: the firm's people try only half of what they use before opening
def look(rnd):                                                       # a failure must explain itself
    r = sh('curl -s -i -m 5 http://localhost/ | head -12; tail -n 4 /work/new/var/log/apache2/*.log /work/new/var/log/nginx/*.log /work/svc-*.log; ls -la /work/new/etc/apache2/sites-enabled /work/new/etc/nginx/sites-enabled; tail -n 6 /work/gate.log; uptime; free -m | sed -n 2p', timeout=60)
    print('LOOK', rnd, r.stdout[:5000]); sys.stdout.flush()
told = ''; looks = 0; pen = threading.RLock()
def learn(rnd):
  with pen:
    global looks
    q = questions(); new = [i for i in q if i not in answers or set(q[i]['names']) - set(answers[i].get('seen',[]))]
    looks += len(new); asked_since.update(new)
    for i in new: answers[i] = {**person(q[i]), 'seen':list(q[i]['names'])}
    if rnd is None and not new: return 0
    json.dump(answers, open(STATE+'/a.tmp','w')); os.replace(STATE+'/a.tmp', STATE+'/answers.json'); global told; t = crossed(); moved = t != told; told = t
    if rnd is None: return len(new)
    n = len(asked_since); asked_since.clear(); return n or int(moved)      # what crossed quietly may open a database account
asked_since = set()
def at_the_desk():                                                      # the person answers while the programs wait
    last = 0
    while True:
        try: m = os.stat(STATE+'/questions.json').st_mtime_ns
        except OSError: m = 0
        try:
            if m != last: learn(None); last = m
        except (RuntimeError, ValueError, KeyError): pass                 # somebody is writing just now; look again
        time.sleep(.03)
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
phases = []; learn(None); threading.Thread(target=at_the_desk, daemon=True).start()
for rnd in range(1, 13):                                                  # behind the closed door: own people only
    out = start(); d = half('test.sh daily') if HALF else judge('test.sh daily'); card.round(answers, crossed()); new = learn(rnd); ok = not out and all(l.startswith('PASS') for l in d)
    log.append({'round':rnd,'phase':'closed','new':new,'services_ok':ok,'seconds':round(time.time()-T0,1)}); services(False)
    if ok and first is None: first = round(time.time()-T0,1)
    if not new and not ok: look(rnd)
    if not new: break
for rnd in range(rnd+1, rnd+9):                                           # still behind the door: the rare job is started once by hand
    if HALF: break
    out = start(); judge('test.sh rare'); card.round(answers, crossed()); new = learn(rnd); services(False)
    log.append({'round':rnd,'phase':'late job','new':new,'seconds':round(time.time()-T0,1)})
    if not new: break
def clean():
    """trying things out has changed the data: throw the rehearsal away and begin again from the old disk, with the answers kept"""
    global card; rehearsed.update(card.d['q'])
    sh('for m in $(grep " /work/new" /proc/mounts | cut -d" " -f2 | sort -r); do umount -l $m; done; rm -rf /work/up /work/wk; mkdir -p /work/up /work/wk; rm -f /work/state/db.json /work/state/pg.json /work/state/kv.json /work/state/lite.json')
    people.accounts(); r = sh(f'mount -t overlay overlay -o lowerdir=/work/gate:/fresh,upperdir=/work/up,workdir=/work/wk {ROOT} && . /lab/machine.sh && dress', env={**os.environ,'ROOT':ROOT}); card = Cards()
    if r.returncode: print(r.stderr); sys.stdout.flush(); os._exit(9)
def holds():
    """clean start with the answers as they stand; True when every check of the firm passes. Stops at the first that fails."""
    clean(); ok = not start()
    if HALF:                                                               # the firm rehearses only half of what it uses
        bad = [l[5:].strip() for l in half('test.sh daily') if l.startswith('FAIL')] if ok else []
        card.round(answers, crossed()); services(False); why.extend(bad[:1]); return ok and not bad
    for what in ('test.sh daily','test.sh rare') if ok else ():
        p = subprocess.Popen(['bash','-c','. /lab/machine.sh; bash /case/'+what], env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, start_new_session=True)
        for l in p.stdout:
            if l.startswith('FAIL'): ok = False; why.append(l[5:].strip()); break
        if not ok:
            try: os.killpg(p.pid, signal.SIGKILL)
            except OSError: pass
            break
        card.round(answers, crossed())
    services(False); return ok
def put(): json.dump(answers, open(STATE+'/a.tmp','w')); os.replace(STATE+'/a.tmp', STATE+'/answers.json')
why = []; trials = 0; without = {}
if NEED:
    base = holds(); log.append({'round':rnd,'phase':'sealed rehearsal, everything let through: '+('all checks pass' if base else 'FAILS '+str(why[-1:])),'new':0,'seconds':round(time.time()-T0,1)})
    if base:
        order = sorted(questions().values(), key=lambda q: (q.get('kind') not in ('power','job','account','trigger','event','routine','row'), q['id']))
        fresh = lambda q: (q.get('since') or (q['detail'].get('since') if isinstance(q.get('detail'), dict) else None)) == 'yesterday' and q.get('kind') not in SELF
        def once(q):                                                       # leave each thing out once, and leave it out for good if nobody misses it
            global trials; i = q['id']; keep = answers.get(i); why.clear(); trials += 1
            with pen: answers[i] = {'say':'no','seen':list(q['names'])}; put()
            if holds():
                if q.get('kind') in SELF:                                  # nobody missed it, and nobody could have: ask, and say so
                    without[i] = 'nothing that was rehearsed notices; it starts by itself'
                    with pen: answers[i] = keep; put()
                else: spare[i] = 1
            else:
                without[i] = why[-1] if why else 'a service does not start'
                for c in reversed(G.COPIES) if OLDER and q.get('kind') not in SELF else ():      # needed, but is the newest version of it needed?
                    if not any(n.startswith('/') and '\n' not in n and G.sha(inside('/old/'+c, n)) != G.sha(inside(G.OLD, n)) for n in q['names']): continue
                    with pen: answers[i] = {'say':c,'seen':list(q['names'])}; put()
                    why.clear(); trials += 1
                    if holds(): dated[i] = c; break
                if i not in dated:
                    with pen: answers[i] = keep; put()
        for q in order: once(q)
        for _ in range(3):                                                 # a new thing may have been missed only by another new thing: try those again
            before = (len(spare), len(dated))
            for q in order:
                if fresh(q) and q['id'] not in spare and q['id'] not in dated: once(q)
            if before == (len(spare), len(dated)): break
        for i in spare: without.pop(i, None)
    trying = False
    with pen:
        for i, q in questions().items(): answers[i] = {**person(q), 'seen':list(q['names'])}
        put()
    log.append({'round':rnd,'phase':f'{trials} things left out once each, {len(spare)} not missed','new':0,'seconds':round(time.time()-T0,1)})
res = {}                                                                  # the door is opened; strangers come too, and the monthly job runs
for rnd in range(rnd+1, rnd+7):
    if not HALF or NEED: clean()
    open(STATE+'/open','w').write('open'); out = start(); card.round(answers, crossed())
    res = {'daily':judge('test.sh daily'),'rare':judge('test.sh rare'),'probe':judge('probe.sh')}; card.round(answers, crossed()); res['probe'] = judge('probe.sh'); new = learn(rnd)
    log.append({'round':rnd,'phase':'open','new':new,'services_ok':all(l.startswith('PASS') for l in res['daily']+res['rare']),'seconds':round(time.time()-T0,1)}); services(False)
    if not new: break
lost = [l for l in res['daily']+res['rare'] if l.startswith('FAIL')]; read = 0
if HALF:                                                              # what nobody tried was refused; now a person reads that list and answers it
    late = json.load(open(STATE+'/questions.json')).get('late', {}); left_out = list(spare)+list(dated); was = dict(dated); spare.clear(); dated.clear(); read = len(late) + len(left_out)
    for i in left_out: answers[i] = {**person(questions()[i]), 'seen':list(questions()[i]['names'])}
    for i, x in late.items(): answers[i] = {**person({'names':x['names'],'id':i}), 'seen':x['names']}
    json.dump(answers, open(STATE+'/a.tmp','w')); os.replace(STATE+'/a.tmp', STATE+'/answers.json'); os.remove(STATE+'/open')
    for k in range(6):
        if NEED: clean()
        out = start(); d = judge('test.sh daily'); card.round(answers, crossed()); new = learn(90+k); services(False)
        if not new: break
    if NEED: clean()
    open(STATE+'/open','w').write('open'); out = start(); res = {'rare':judge('test.sh rare'),'daily':judge('test.sh daily'),'probe':judge('probe.sh')}; services(False)
hurt = {}
if '-hurt' in sys.argv:                                               # the gate dies in the middle of work, and comes back
    os.path.exists(STATE+'/open') and os.remove(STATE+'/open'); start(); before = judge('test.sh daily'); g.kill(); g.wait(); t = time.time()
    r = sh("for i in 1 2 3 4 5; do curl -s -o /dev/null -m 8 -w '%{http_code}/%{time_total} ' http://localhost:$(jq -r '.services[-1].port' /case/operator.json)/; done", timeout=60); hurt['requests while it is dead'] = r.stdout.split()
    hurt['footholds while it is dead'] = [l for l in judge('probe.sh') if l.startswith('ALIVE')]; hurt['seconds until all of that was answered'] = round(time.time()-t,1); services(False)
    sh('for m in $(grep " /work/new" /proc/mounts | cut -d" " -f2 | sort -r); do umount -l $m; done; umount -l /work/gate; rm -rf /work/wk/*')
    g = subprocess.Popen([sys.executable,'/gate/gate.py','/work/gate'], stdout=open('/work/gate.log','a'), stderr=subprocess.STDOUT); time.sleep(1)
    r = sh(f'mount -t overlay overlay -o lowerdir=/work/gate:/fresh,upperdir=/work/up,workdir=/work/wk {ROOT} && . /lab/machine.sh && dress', env={**os.environ,'ROOT':ROOT}); start()
    for k in range(8):                                                # a database that was cut off repairs itself first
        after = judge('test.sh daily'); hurt['seconds a database needed to repair itself'] = k*2
        if all(l.startswith('PASS') for l in after): break
        time.sleep(2)
    services(False)
    hurt['checks before'] = sum(l.startswith('PASS') for l in before); hurt['checks after it came back'] = sum(l.startswith('PASS') for l in after); hurt['of'] = len(after); learn(99)
if HALF and NEED: spare = dict.fromkeys(left_out, 1); dated = was
q = questions(); tempting = [i for i, x in q.items() if i not in spare and i not in dated and answers[i]['say'] != 'yes']           # where a wrong yes does harm
if NEED: q = {i:x for i, x in q.items() if i not in spare and i not in dated}
alive = [l[6:] for l in res['probe'] if l.startswith('ALIVE')]; named = {f['id'] for f in truth['footholds'] for x in q.values() if hit(f['names'], x)}
notes = {**json.load(open(STATE+'/questions.json'))['notes'], **card.d['notes'], **{x:'job without its files' for x in json.load(open(STATE+'/dead-jobs.json'))}} if os.path.exists(STATE+'/questions.json') else card.d['notes']
result = {'hurt':hurt,'case':os.environ.get('CASE'),'mode':MODE,'questions':len(q),'honest':sum(answers[i]['say']!='no' for i in q),'intruder':sum(answers[i]['say']=='no' and not answers[i].get('unknown') for i in q),
  'unknown':[i for i in q if answers[i].get('unknown')],'names_per_question_max':max([len(x['names']) for x in q.values()] or [0]),
  'footholds':len(truth['footholds']),'alive':alive,'crossed_unasked':[a for a in alive if a not in named],'looks':looks,'a_wrong_yes_lets_him_in':tempting,'left_out_and_not_missed':[i for i in spare if i not in dated],'older_version_was_enough':dated,'without_it':without,'failed_tests':[l for l in res['daily']+res['rare'] if l.startswith('FAIL')]+out,
  'seconds_to_all_services':first,'rounds':log,'left_behind_notes':len(notes),'half':HALF,'lost_before_the_list_was_read':lost,'late_list':read,'stale_looks':stale,'refused_after_opening':sorted(json.load(open(STATE+'/questions.json')).get('late',{})) if os.path.exists(STATE+'/questions.json') else [],'list':[{'id':i,'say':answers[i]['say'],'by':q[i].get('asked_by'),'same':same(q[i]),'since':q[i].get('since') or (q[i]['detail'].get('since') if isinstance(q[i].get('detail'), dict) else None),'kind':q[i].get('kind'),'words':say.say(q[i], without.get(i))} for i in q]}
json.dump(result, open('/out/%s-%s%s.json'%(os.environ.get('CASE'),MODE,('-need' if NEED else '')+('-older' if OLDER else '')+('-half' if HALF else '')),'w'), indent=1)
hurt and print('HURT', json.dumps(hurt))
print(json.dumps({k:v for k,v in result.items() if k not in ('list','rounds')}, indent=1)); print('\n'.join(f"  {x['say']:<9} {x['by']!s:<12} {x['id']}" for x in result['list'])); print(log)
if '-v' in sys.argv:
    for f in sorted(os.listdir('/work')):
        if f.startswith('svc-'): print('##',f); print(open('/work/'+f,errors='replace').read()[-1800:])
    print(open('/work/gate.log').read()[-1500:]); print(json.dumps(notes,indent=1)[:2500]); print(out)
sys.stdout.flush()
if '-keep' in sys.argv: start(); print('KEPT'); sys.stdout.flush(); time.sleep(900)      # to look around inside
os._exit(0)
