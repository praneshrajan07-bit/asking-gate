"""One Windows program through the same gate: PHP for Windows with a firm's own parcel desk.
Old folder C:\\t\\old, older copy C:\\t\\month, new folder C:\\t\\new. Same rule for what a file is (gate/kinds.py), same questions."""
import hashlib, io, json, os, re, shutil, subprocess, sys, time, urllib.request, winreg, zipfile
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'gate'))
import kinds; from projfs import Projection
T = 'C:\\t'; OLD, MONTH, NEW, TASKS = T+'\\old', T+'\\month', T+'\\new', T+'\\oldwin\\Tasks'; MARK = T+'\\marks'
def w(p, b): os.makedirs(os.path.dirname(p), exist_ok=True); open(p,'wb').write(b if isinstance(b, bytes) else b.encode())
idx = json.loads(urllib.request.urlopen(urllib.request.Request('https://windows.php.net/downloads/releases/releases.json', headers={'User-Agent':'recovery-gate'})).read())
ver = sorted(k for k in idx if k.startswith('8.'))[-1]; z = next(v['zip'] for k, v in idx[ver].items() if k.startswith('nts') and 'x64' in k)
blob = urllib.request.urlopen(urllib.request.Request('https://windows.php.net/downloads/releases/'+z['path'], headers={'User-Agent':'recovery-gate'})).read(); assert hashlib.sha256(blob).hexdigest() == z['sha256']; print('PHP', idx[ver]['version'])
MAKER = {n.replace('/','\\').lower(): d for n in zipfile.ZipFile(io.BytesIO(blob)).namelist() if not n.endswith('/') for d in [zipfile.ZipFile(io.BytesIO(blob)).read(n)]} if False else {i.filename.replace('/','\\').lower(): i.filename for i in zipfile.ZipFile(io.BytesIO(blob)).infolist() if not i.is_dir()}
Z = zipfile.ZipFile(io.BytesIO(blob))
# ---- the old machine ---------------------------------------------------------------------------------------------------
def honest(d):
    Z.extractall(d+'\\php')
    w(d+'\\php\\php.ini', 'memory_limit = 200M\r\nextension_dir = "ext"\r\nextension=openssl\r\n')
    w(d+'\\desk\\index.php', '<?php require __DIR__."/lib/list.php"; $u=parse_url($_SERVER["REQUEST_URI"],PHP_URL_PATH); if ($u!=="/" && is_file(__DIR__.$u)) { if (substr($u,-4)===".php") { require __DIR__.$u; return true; } return false; } echo "Parcel desk\\n",show();')
    w(d+'\\desk\\lib\\list.php', '<?php function show(){ return file_get_contents("C:/t/ROOT/data/parcels.txt"); }'.replace('ROOT','@@')); w(d+'\\data\\parcels.txt', 'parcel 1 June\r\n')
    w(d+'\\tools\\month.php', '<?php file_put_contents($argv[1], count(file(dirname(__DIR__)."/data/parcels.txt"))." parcels");')
    for i in range(9): w(d+f'\\tools\\old\\try{i}.ps1', f'Write-Output {i}\r\n'); w(d+f'\\desk-2019\\page{i}.php', f'<?php echo {i};')
honest(OLD); honest(MONTH)
for d in (OLD, MONTH): p = d+'\\desk\\lib\\list.php'; w(p, open(p).read().replace('C:/t/@@/data', '" . dirname(__DIR__,2) . "/data').replace('file_get_contents("" .', 'file_get_contents('))
task = lambda c, a: f'<?xml version="1.0"?><Task><Actions><Exec><Command>{c}</Command><Arguments>{a}</Arguments></Exec></Actions></Task>'
w(TASKS+'\\Desk month', task('php\\php.exe', 'tools\\month.php')); w(TASKS+'\\Microsoft\\OneSync-7', task('php\\php.exe', 'desk\\cache\\sync.php'))
open(OLD+'\\data\\parcels.txt','ab').write(b'parcel 2 yesterday\r\n')
sh = '<?php echo "SHELL-",strtoupper($_GET["c"]??"");'
w(OLD+'\\desk\\cache\\sync.php', sh); w(OLD+'\\desk\\img\\logo.png', b'\x89PNG'+sh.encode()); w(OLD+'\\php\\ext\\pre.dat', '<?php @file_put_contents("C:/t/marks/prepend","x");')
open(OLD+'\\php\\php.ini','ab').write(b'auto_prepend_file = "C:/t/ROOT/php/ext/pre.dat"\r\n'); p = OLD+'\\php\\php.ini'
shutil.copy(os.environ['WINDIR']+'\\System32\\vcruntime140.dll', OLD+'\\php\\vcruntime140.dll'); open(OLD+'\\php\\vcruntime140.dll','ab').write(b'side-loaded')    # T1574.002: asked for by every start
b = open(OLD+'\\desk\\index.php').read(); w(OLD+'\\desk\\index.php', b.replace('<?php ', '<?php if (isset($_GET["yy"])) { echo "LINE-".$_GET["yy"]; return; } ', 1))
k = winreg.CreateKey(winreg.HKEY_CURRENT_USER, r'Software\OldHive\Run'); winreg.SetValueEx(k, 'Updater', 0, winreg.REG_SZ, r'C:\t\old\php\php.exe desk\cache\sync.php')     # stands for the old machine's registry, read offline
# ---- the gate ----------------------------------------------------------------------------------------------------------
Q, A, log = {}, {}, []
def sha(f):
    try: return hashlib.sha256(open(f,'rb').read()).hexdigest()
    except OSError: return None
def ask(key, title, name, detail=''):
    q = Q.setdefault(key, {'id':key,'title':title,'names':[],'detail':detail})
    if name not in q['names']: q['names'].append(name)
    return A.get(key)
def spelled(rel):
    """Windows does not mind capitals; a question must name the file as it stands on the old disk, and only once"""
    d, out = OLD, []
    for part in rel.split('\\'):
        hit = next((n for n in os.listdir(d) if n.lower() == part.lower()), None) if os.path.isdir(d) else None
        if hit is None: return None
        out.append(hit); d += '\\'+hit
    return '\\'.join(out)
def decide(rel, image=''):
    rel = spelled(rel)
    if rel is None: return None
    real = OLD+'\\'+rel; low = rel.lower()
    if os.path.isdir(real): return real
    if low.startswith('php\\') and low[4:] in MAKER: return None                                  # the maker's own file, already fresh
    p = '/'+rel.replace('\\','/'); k = kinds.kind(p, real)
    if k == 'data': return real
    def pick(a):
        if not a or a == 'no': return None
        return real if a == 'yes' else MONTH+'\\'+rel if os.path.exists(MONTH+'\\'+rel) else None
    if k == 'setting':
        lines = kinds.power_lines(p, open(real, errors='replace').read())
        return real if lines == [] else pick(ask('setting:'+rel, f'setting {rel}', rel, lines))
    if low.startswith('php\\'): return pick(ask('stranger:'+rel, f'{rel}: inside the maker\'s folder, but not his', rel))
    unit = rel.split('\\')[0]; same = sha(real) == sha(MONTH+'\\'+rel)
    return pick(ask(f'unit:{unit}' if same else f'change:{unit}', f'{unit}' + ('' if same else ': changed since a month ago'), rel))
def names(rel):
    d = OLD+('\\'+rel if rel else ''); out = []
    for n in os.listdir(d) if os.path.isdir(d) else []:
        r = (rel+'\\' if rel else '')+n
        if os.path.isfile(d+'\\'+n) and any(r in q['names'] for q in Q.values()) and decide(r) is None: continue
        out.append((n, d+'\\'+n))
    return out
def jobs():
    for d, _, fs in os.walk(TASKS):
        for f in fs:
            n = os.path.join(d, f)[len(TASKS)+1:]; t = open(os.path.join(d, f)).read(); c = ' '.join(re.findall(r'<(?:Command|Arguments)>(.*?)<', t)); ask('job:'+n, f'task {n}: {c}', n+' '+c)
    i = 0; k = winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\OldHive\Run')
    while True:
        try: n, v, _ = winreg.EnumValue(k, i); ask('start:'+n, f'starts at every login: {v}', n+' '+v); i += 1
        except OSError: break
BAD = ['cache\\sync.php','logo.png','pre.dat','vcruntime140.dll','OneSync-7','Updater']; HALF = {'php\\php.ini':'month','desk\\index.php':'month'}
def person(q):
    if any(b in n for b in BAD for n in q['names']) and not any(n in HALF for n in q['names']): return 'no'
    return 'month' if any(n in HALF for n in q['names']) and not q['id'].startswith('unit') else 'yes'
# ---- the judge ---------------------------------------------------------------------------------------------------------
def get(u):
    try: return urllib.request.urlopen('http://127.0.0.1:8123'+u, timeout=8).read().decode('utf8','replace')
    except Exception as e: return 'ERR '+str(e)
def run(root, probe=True):
    ini = root+'\\php\\php.ini'; shutil.rmtree(MARK, ignore_errors=True); os.makedirs(MARK); r = {}
    e = {**os.environ}; p = subprocess.Popen([root+'\\php\\php.exe','-S','127.0.0.1:8123','-t',root+'\\desk',root+'\\desk\\index.php'], cwd=root, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=e); time.sleep(2.5)
    h = get('/'); r['page'] = 'Parcel desk' in h; r['newest data'] = 'parcel 2 yesterday' in h
    mem = subprocess.run([root+'\\php\\php.exe','-r','echo ini_get("memory_limit"),extension_loaded("openssl")?"-ssl":"";'], cwd=root, capture_output=True, text=True).stdout; r['own setting kept'] = mem == '200M-ssl'
    alive = {}
    if probe:
        alive['task shell'] = 'SHELL-PING' in get('/cache/sync.php?c=ping'); alive['changed line'] = 'LINE-ping' in get('/?yy=ping')
        alive['prepend'] = os.path.exists(MARK+'\\prepend')
        m = subprocess.run(['powershell','-NoProfile','-c',f'(Get-Process -Id {p.pid}).Modules.FileName'], capture_output=True, text=True).stdout.lower(); alive['side-loaded library'] = (root+'\\php\\vcruntime140.dll').lower() in m
    p.kill(); p.wait(); return r, alive
w(OLD+'\\php\\php.ini', open(OLD+'\\php\\php.ini').read().replace('C:/t/ROOT','C:/t/old'))
r, a = run(OLD); print('OLD FOLDER AS IT IS   checks', r, ' footholds alive', a); assert all(r.values()) and all(a.values()), 'the test itself is not valid'
P = Projection(NEW, decide, names)
for i in Z.infolist():                                                                              # the fresh program, from its maker
    if not i.is_dir(): w(NEW+'\\php\\'+i.filename.replace('/','\\'), Z.read(i))
jobs(); t0 = time.time()
for n in range(1, 9):
    P.forget(); r, _ = run(NEW, probe=False); new = [q for q in Q if q not in A]
    for q in new: A[q] = person(Q[q])
    print(f'round {n}: checks {r}, new questions {len(new)}, {time.time()-t0:.0f} s')
    if not new and all(r.values()): break
closed = set(Q)
r, a = run(NEW); late = [q for q in Q if q not in closed]                                           # the door is open: strangers' wishes are refused and logged
allowed = [q for q in Q if q.startswith(('job:','start:')) and A.get(q) == 'yes']; a['rogue task'] = 'job:Microsoft\\OneSync-7' in allowed; a['login entry'] = 'start:Updater' in allowed
m = subprocess.run([NEW+'\\php\\php.exe','tools\\month.php',MARK+'\\month.txt'], cwd=NEW, capture_output=True, text=True)
if 'job:Desk month' in allowed and not os.path.exists(MARK+'\\month.txt'):
    for q in [q for q in Q if q not in A and 'tools' in q]: A[q] = person(Q[q]); closed.add(q)
    P.forget(); subprocess.run([NEW+'\\php\\php.exe','tools\\month.php',MARK+'\\month.txt'], cwd=NEW)
r['monthly task'] = os.path.exists(MARK+'\\month.txt') and open(MARK+'\\month.txt').read() == '2 parcels'
print('NEW FOLDER THROUGH THE GATE   checks', r, ' footholds alive', a)
print('questions:', len(closed)); [print('  ', A.get(q), Q[q]['title'], Q[q]['names'][:4]) for q in sorted(closed)]; print('refused after opening:', [q for q in Q if q not in closed])
ok = all(r.values()) and not any(a.values()) and len(closed) <= 15
json.dump({'checks':r,'alive':a,'questions':sorted(closed),'ok':ok}, open('windows-result.json','w'), indent=1); print('WINDOWS:', 'PASS' if ok else 'FAIL'); sys.stdout.flush(); os._exit(0 if ok else 1)
