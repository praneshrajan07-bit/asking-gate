#!/usr/bin/env python3
"""The gate: a read-only view of the old disk that lies above the fresh system.
Opening a file is the question; seeing that it is there is not. Plain data crosses. What runs, or decides what runs or
who is in charge, crosses only when its maker vouches for it or a person has said yes. While a question is open the
program waits, and the file is closed, not gone. Nothing is ever held back in silence."""
import errno, hashlib, json, os, re, stat, sys, threading, time
import kinds, makers
from inside import inside, rd

COPIES = [c for c in ('year','month') if os.path.isdir('/old/'+c)]          # older copies, oldest first
OLD, FRESH, STATE = '/old/yesterday', '/fresh', '/work/state'
FRESH_ONLY = re.compile(r'^/(proc|sys|dev|run|boot|tmp|var/tmp|var/run|var/lib/(dpkg|apt|systemd|pam)|var/cache|var/lock|usr/share/(mime|info))(/|$)|^/etc/(ld\.so\.cache|ssl/certs/ca-certificates\.crt|ssl/(certs|private)/ssl-cert-snakeoil\.\w+)$|/__pycache__(/|$)|\.py[co]$')
class Held(Exception): pass
HELD = object()                                                               # "it is there, and it is closed until somebody has answered"
UNIT = [re.compile(r'^(.*/wp-content/(?:plugins|themes)/[^/]+)/.'), re.compile(r'^(/(?:opt|srv|usr/local/(?:lib|share)|home/[^/]+|root)/[^/]+)/.'), re.compile(r'^(/var/www/[^/]+)/.')]

def sha(f):
    try:
        h = hashlib.sha256()
        with open(f,'rb') as x:
            for b in iter(lambda: x.read(1<<20), b''): h.update(b)
        return h.hexdigest()
    except OSError: return None

def package_files(root):
    """files the maker's packages own in the fresh system, and which of them are settings"""
    own, conf = set(), {}
    d = root+'/var/lib/dpkg/info'
    for f in os.listdir(d):
        if f.endswith('.list'): own.update(l.rstrip('\n') for l in open(f'{d}/{f}', errors='replace'))
        if f.endswith('.conffiles'): conf.update((l.strip(),1) for l in open(f'{d}/{f}', errors='replace') if l.startswith('/'))
    return own | {'/usr'+p for p in own if re.match(r'^/(bin|sbin|lib|lib64)(/|$)', p)}, set(conf)

def old_packages():
    """what the old disk itself says about its packages. Never a proof, only a reason to ask: the maker's file is used either way"""
    d = OLD+'/var/lib/dpkg'; sums, owner, moved = {}, {}, {}
    try: names = os.listdir(d+'/info')
    except OSError: names = []
    have = {f.split('.list')[0].split(':')[0] for f in os.listdir(FRESH+'/var/lib/dpkg/info') if f.endswith('.list')}
    for f in names:
        pack = f.rsplit('.',1)[0].split(':')[0]
        if f.endswith('.md5sums') and pack in have:
            for l in (rd(OLD, f'/var/lib/dpkg/info/{f}') or '').splitlines():
                m, _, p = l.partition('  ')
                if re.match(r'^(bin|sbin|lib|lib64)/', p): sums['/usr/'+p] = m
                sums['/'+p] = m
        if f.endswith('.list') and pack not in have:                             # a package the public source does not have: the firm's own, one thing
            for l in (rd(OLD, f'/var/lib/dpkg/info/{f}') or '').splitlines(): owner[l] = pack; owner['/usr'+l] = pack
    L = (rd(OLD, '/var/lib/dpkg/diversions') or '').splitlines()
    for a, b, c in zip(L[::3], L[1::3], L[2::3]):
        if c == ':': moved[b] = a                                                # somebody moved the maker's program aside by hand
    return sums, owner, moved

class Judge:
    def __init__(s, wait=True):
        s.own, s.conf = package_files(FRESH); s.makers = makers.Makers(OLD); s.wait = wait
        s.q, s.memo, s.notes, s.answers, s.stamp, s.lock = {}, {}, {}, {}, 0, threading.RLock(); s.outside = False; s.opening = True; s.late = {}; s.quiet = {}; s.sqlite = {}; s.left = set(); s.soft = {}; s.asked = set()
        s.sums, s.owner, s.moved = old_packages()
        os.makedirs(STATE, exist_ok=True)
        try:                                                                       # after a restart it goes on from what it knew
            d = json.load(open(STATE+'/questions.json')); s.q = {x['id']:x for x in d['questions']}; s.notes = d['notes']; s.late = d.get('late', {})
            s.quiet = dict.fromkeys(d.get('quiet', []), 1); s.sqlite = dict.fromkeys(d.get('sqlite', []), 1); s.left = {p for p, w in s.notes.items() if w.startswith('starts by itself')}
        except (OSError, ValueError): pass
        s.originals = '/work/originals'; s.oldmaps = {}
    # ---- questions -----------------------------------------------------------------------------------------------
    def reload(s):
        try: m = os.stat(STATE+'/answers.json').st_mtime_ns
        except OSError: return
        if m == s.stamp: return
        s.answers = json.load(open(STATE+'/answers.json')); s.stamp = m
        for n in [n for n, r in s.memo.items() if r is HELD] + [n for x in s.q.values() for n in x['names']]: s.memo.pop(n, None); s.soft.pop(n, None)
        for x in s.q.values():                                                              # what was refused is not even listed any more
            a = s.answers.get(x['id'])
            for n in x['names'] if a and x['kind'] != 'altered' else []:
                if s.answer(x['id'], n) and s.older(n, a, OLD+n) is None: s.memo[n] = FRESH+n if os.path.isfile(FRESH+n) else None
    def changed(s):
        try: return os.stat(STATE+'/answers.json').st_mtime_ns != s.stamp
        except OSError: return False
    def answer(s, key, name):
        """the answer, if the person has seen this very name under this question"""
        a = s.answers.get(key); s.asked.add(name); return a if a and name in a.get('seen', s.q.get(key,{'names':[]})['names']) else None
    def ask(s, key, kind, title, name, detail='', who=''):
        a = s.answer(key, name)
        if a: return a
        if not s.opening: raise Held
        if s.outside and name not in s.q.get(key,{'names':[]})['names']:              # after opening, a stranger's wish is not a question
            s.late.setdefault(key, {'title':title,'names':[]}); s.late[key]['names'] = list(dict.fromkeys(s.late[key]['names']+[name])); s.save(); raise Held
        x = s.q.get(key)
        if not x: x = s.q[key] = {'id':key,'kind':kind,'title':title,'names':[],'detail':detail() if callable(detail) else detail,'asked_by':who,'at':time.time()}
        if name not in x['names']: x['names'].append(name); s.save()
        raise Held
    def save(s):
        t = STATE+'/q.tmp'; json.dump({'questions':list(s.q.values()),'notes':s.notes,'late':s.late,'quiet':list(s.quiet),'sqlite':list(s.sqlite)}, open(t,'w'), indent=1); os.replace(t, STATE+'/questions.json')
    def note(s, p, why):
        if p not in s.notes: s.notes[p] = why; s.save()
    # ---- history -------------------------------------------------------------------------------------------------
    def since(s, p):
        """the oldest copy that already holds exactly these bytes"""
        h = sha(OLD+p)
        for c in COPIES:
            if sha(inside(f'/old/{c}', p)) == h: return c
        return 'yesterday'
    def unit(s, p):
        for u in UNIT:
            m = u.match(p)
            if m and not (m.group(1).startswith('/var/www/') and '/wp-content/' not in m.group(1) and s.makers.wp_root(p)[0]): return m.group(1)
        return None
    # ---- the decision --------------------------------------------------------------------------------------------
    def decide(s, p, who='', outside=False, opening=True):
        """-> real path to show | HELD (there, but closed) | None (not there, or let the fresh system answer)"""
        with s.lock:
            s.reload()
            if p in s.memo and not (opening and s.memo[p] is HELD): return s.memo[p]
            s.outside, s.opening = outside, opening
            try:
                r = s._decide(p, who)
                if r is None and p in s.asked and os.path.isfile(FRESH+p): r = FRESH+p   # refused: the maker's own file takes its place at once
            except Held: r = HELD
            except makers.Unreachable as e:                                        # fail closed, say so once, and ask the maker again next time
                s.note('maker:'+str(e), 'cannot be reached; everything only this maker could vouch for is held back'); return HELD
            finally: s.outside, s.opening = False, True
            s.memo[p] = r
            return r
    def offer(s, key, title, p, detail, who, instead):
        """the person is asked which one to use; without an answer in time, and after a no, it is the maker's own"""
        s.soft[p] = instead; a = s.ask(key, 'altered', title, p, detail, who); s.soft.pop(p, None)
        return instead if a.get('say') == 'no' or p in a.get('except', []) else s.older(p, a, OLD+p)
    def tampered(s, p):
        if p in s.moved.values(): return True
        m = s.sums.get(p)
        if not m: return False
        try: return hashlib.md5(open(OLD+p,'rb').read()).hexdigest() != m
        except OSError: return False
    def link(s, p, real, fresh, who):
        """a link is only a name for something else; what it points to is judged by itself"""
        if kinds.STARTS.match(p): return s.starts(p)
        if not fresh: return real
        to = os.readlink(real)
        if os.path.islink(FRESH+p) and os.readlink(FRESH+p) == to: return None
        if p == '/etc/localtime': return real if to.lstrip('./').replace('../','').lstrip('/').startswith('usr/share/zoneinfo/') else None
        if p.startswith('/etc/alternatives/'):                                     # which of the maker's programs is used: a choice among makers' things crosses
            t = os.path.normpath(os.path.join(os.path.dirname(p), to))
            return real if t in s.own and os.path.lexists(FRESH+t) else s.single('link', p, who, [f'points to {to}'])
        return None if re.match(r'^/(usr|bin|sbin|lib|lib64)/', p) and not p.startswith('/usr/local/') else s.single('link', p, who, [f'points to {to}'])
    def _decide(s, p, who):
        real = OLD+p
        try: st = os.lstat(real)
        except OSError: return None
        if FRESH_ONLY.search(p) or p in kinds.IDENTITY: return None
        fresh = os.path.lexists(FRESH+p)
        if stat.S_ISDIR(st.st_mode): return real
        if stat.S_ISLNK(st.st_mode): return s.link(p, real, fresh, who)
        if not stat.S_ISREG(st.st_mode): return None
        if fresh and p not in s.conf and (p in s.own or re.match(r'^/(usr|bin|sbin|lib|lib64)/', p) and not p.startswith('/usr/local/')):
            if p in s.own and s.tampered(p): return s.offer('altered:'+p, f'{p}: not as its maker delivered it', p, lambda: {'since':s.since(p),'changed':s.diff(p, FRESH+p)}, who, None)
            return None                                                            # the maker's own file, taken fresh
        if p in s.moved and sha(real) == sha(FRESH+s.moved[p]): return real         # the maker's program that was moved aside
        if fresh and sha(real) == sha(FRESH+p): return None
        if re.match(r'^/etc/ssh/[^/]+$', p) and (p.endswith('.pub') or kinds.head(real).startswith(b'-----BEGIN ')):
            return s.older(p, s.ask('identity:/etc/ssh', 'identity', 'the machine\'s own keys, by which others recognise it', p, {'since':s.since(p)}, who), real)
        if p in s.owner: return s.older(p, s.ask('package:'+s.owner[p], 'package', f'{s.owner[p]}: a package no public source has', p, {'since':s.since(p)}, who), real)
        k = kinds.kind(p, real)
        if k == 'setting' and p.endswith('/.htaccess') and not os.path.exists(FRESH+'/usr/sbin/apache2'): return real
        if k == 'starts': return s.starts(p)
        if k == 'power': return s.single('power', p, who, open(real,errors='replace').read().splitlines()[:40])
        if k == 'data':
            if kinds.head(real, 16) == b'SQLite format 3\0': s.sqlite[p] = 1; s.save()
            return real
        if k == 'setting':
            lines = kinds.power_lines(p, open(real,errors='replace').read(), open(FRESH+p,errors='replace').read() if fresh else None)
            if lines == []:
                if not fresh: s.quiet[p] = 1; s.save()
                return real
            u = s.unit(p)
            if u: return s.piece(u, p, who)
            return s.single('setting', p, who, lines)
        v = s.makers.vouch(p)
        if v == ('same',): return real
        if v and v[0] == 'altered':
            if v[1] is None: return s.single('altered', p, who, None)
            f = f'{s.originals}/{hashlib.sha256(p.encode()).hexdigest()}'; os.makedirs(s.originals, exist_ok=True)
            if not os.path.exists(f): open(f+'.new','wb').write(v[1]); os.replace(f+'.new', f)
            m = re.match(r'(.*/wp-content/(?:plugins|themes)/[^/]+|.*/node_modules/(?:@[^/]+/)?[^/]+|.*/(?:site|dist)-packages/[^/]+)/', p); u = m.group(1) if m else s.makers.wp_root(p)[0] or p
            return s.offer('altered:'+u, f'{u}: not as its maker delivered it', p, lambda: {'since':s.since(p),'changed':s.diff(p, f)}, who, f)
        if v and v[0] == 'foreign': return s.single('stranger', p, who, None)
        u = s.unit(p)
        return s.piece(u, p, who) if u else s.single('code', p, who, None)
    def starts(s, p):
        s.left.add(p); s.note(p, 'starts by itself; it is on the list of jobs, and stays behind without a yes'); return None
    def older(s, p, a, real):
        """turn an answer into a file"""
        if a is None or a.get('say') == 'no' or p in a.get('except', []): return None
        if a['say'] == 'yes': return real
        f = inside(f"/old/{a['say']}", p); return f if os.path.isfile(f) else None
    def single(s, kind, p, who, lines):
        def detail():
            since = s.since(p); d = {'since':since}
            if lines: d['lines'] = lines[:40]
            if since != 'year' and COPIES: d['changed'] = s.diff(p)
            h = kinds.head(OLD+p, 1<<16)
            if b'\0' in h: d['words'] = [x.decode() for x in re.findall(rb'[ -~]{5,}', h)][:40]      # a translated table: what can be read of it
            return d
        return s.older(p, s.ask(f'{kind}:{p}', kind, f'{kind} {p}', p, detail, who), OLD+p)
    def piece(s, u, p, who):
        """a file inside something that is one thing: a plugin, a theme, an app folder"""
        first = next((c for c in COPIES if os.path.isdir(inside(f'/old/{c}', u))), 'yesterday'); since = s.since(p)
        if since == first: return s.older(p, s.ask(f'unit:{u}', 'unit', f'{u}, there since the copy "{first}"', p, {'since':first,'unit':u}, who), OLD+p)
        n = 0                                                                          # at most ten changed files in one question
        while True:
            key = f'change:{u}:{since}:{n}'; x = s.q.get(key)
            if not x or p in x['names'] or len(x['names']) < 10: break
            n += 1
        return s.older(p, s.ask(key, 'change', f'{u}: changed in the copy "{since}"', p, lambda: {'since':since,'unit':u,'changed':s.diff(p)}, who), OLD+p)
    def diff(s, p, original=None):
        import difflib
        if original and os.path.isfile(original):
            return [l[:200] for l in difflib.unified_diff(open(original, errors='replace').read().splitlines(), open(OLD+p, errors='replace').read().splitlines(), 'maker', 'yesterday', n=0, lineterm='')][:40]
        for c in reversed(COPIES):
            a = rd(f'/old/{c}', p)
            if a is None: continue
            a = a.splitlines()
            return [l[:200] for l in difflib.unified_diff(a, open(OLD+p, errors='replace').read().splitlines(), c, 'yesterday', n=0, lineterm='')][:40]
        return ['new file']

def serve(j, mount):
    import fusepy as fuse
    users = json.load(open(STATE+'/uids.json')) if os.path.exists(STATE+'/uids.json') else {'u':{},'g':{}}
    def who():
        try: return open(f'/proc/{fuse.fuse_get_context()[2]}/comm').read().strip()
        except OSError: return '?'
    def outside():
        """after opening: does this ask come through a service (True) or from one of the firm's own jobs (False)?"""
        if not os.path.exists(STATE+'/open'): return False
        pid = fuse.fuse_get_context()[2]
        for _ in range(12):
            try:
                if re.search(rb'cron|test\.sh', open(f'/proc/{pid}/cmdline','rb').read()): return False
                pid = int(re.search(r'PPid:\s*(\d+)', open(f'/proc/{pid}/status').read()).group(1))
            except (OSError, AttributeError): break
            if pid <= 1: break
        return True
    MISS = object(); WAIT = float(os.environ.get('GATE_WAIT', '60'))
    def known(p):                                                              # one look, never two: another thread may be forgetting everything right now
        f = MISS if j.changed() else j.memo.get(p, MISS)
        return j.decide(p, who(), outside(), False) if f is MISS else f
    def opened(p):
        """opening is the question; the program waits for the answer, but never for ever, and a stranger does not wait at all"""
        f = MISS if j.changed() else j.memo.get(p, MISS)
        if f is not MISS and f is not HELD: return f
        out = outside(); w = who(); f = j.decide(p, w, out); end = time.time()+WAIT
        while f is HELD and not out and time.time() < end:
            time.sleep(.02)
            if j.changed(): f = j.decide(p, w, out)
        return (j.soft[p] or FRESH+p) if f is HELD and p in j.soft else f
    real_name = lambda p: os.fsdecode(p.encode('latin-1')); wire = lambda n: os.fsencode(n).decode('latin-1')
    class Gate(fuse.Operations):
        use_ns = True                                                          # names are bytes: an old disk may hold names in any alphabet's old spelling
        def getattr(s, p, fh=None):
            p = real_name(p)
            f = known(p)
            if f is None: raise fuse.FuseOSError(errno.ENOENT)
            a = os.lstat(OLD+p if f is HELD else f); b = os.lstat(OLD+p)
            if f == FRESH+p: b = a; own = {'u':{},'g':{}}
            else: own = users
            mode = b.st_mode & ~0o6000 if stat.S_ISREG(b.st_mode) else b.st_mode
            return {'st_mode':mode,'st_size':a.st_size,'st_nlink':1 if not stat.S_ISDIR(b.st_mode) else 2,'st_mtime':b.st_mtime_ns,'st_atime':b.st_atime_ns,'st_ctime':b.st_ctime_ns,
                    'st_uid':own['u'].get(str(b.st_uid),b.st_uid),'st_gid':own['g'].get(str(b.st_gid),b.st_gid),'st_blocks':a.st_blocks}
        def readdir(s, p, fh):
            p = real_name(p)
            out = ['.','..']
            for n in os.listdir(OLD+p):
                q = (p if p != '/' else '')+'/'+n
                if FRESH_ONLY.search(q) or q in j.left or j.memo.get(q,1) is None: continue
                out.append(wire(n))
            return out
        def open(s, p, fl):
            p = real_name(p)
            f = opened(p)
            if f is None or f is HELD: raise fuse.FuseOSError(errno.EACCES)
            return os.open(f, os.O_RDONLY)
        def read(s, p, n, o, fh): return os.pread(fh, n, o)
        def release(s, p, fh): os.close(fh); return 0
        def readlink(s, p): p = real_name(p); return wire(os.readlink(OLD+p))
        def statfs(s, p): v = os.statvfs(OLD); return {k:getattr(v,k) for k in ('f_bsize','f_frsize','f_blocks','f_bfree','f_bavail','f_files','f_ffree','f_namemax')}
    fuse.FUSE(Gate(), mount, encoding='latin-1', foreground=True, ro=True, allow_other=True, use_ino=False, attr_timeout=0, entry_timeout=600, negative_timeout=0, kernel_cache=True, nothreads=False)

if __name__ == '__main__':
    j = Judge()
    if os.path.exists(STATE+'/walk.json'): j.q = {**j.q, **{x['id']:x for x in json.load(open(STATE+'/walk.json'))['questions']}}
    serve(j, sys.argv[1])
