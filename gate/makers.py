"""Who vouches for a file? The maker's own published checksums, never a list found on the old disk."""
from inside import inside, rd
import hashlib, io, json, os, re, tarfile, time, urllib.error, urllib.request, zipfile, functools
CACHE = os.environ.get('MAKER_CACHE', '/cache')

class Unreachable(Exception): pass
BACK_OFF = {}
def fetch(url):
    os.makedirs(CACHE, exist_ok=True); f = os.path.join(CACHE, hashlib.sha256(url.encode()).hexdigest()[:32])
    if os.path.exists(f): return open(f,'rb').read() or None
    host = url.split('/')[2]
    if time.time()-BACK_OFF.get(host, 0) < 10: raise Unreachable(host)              # do not let every file wait for the same silence
    try: b = urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent':'recovery-gate'}), timeout=30).read()
    except urllib.error.HTTPError as e:
        if e.code != 404: BACK_OFF[host] = time.time(); raise Unreachable(host)
        b = b''
    except OSError: BACK_OFF[host] = time.time(); raise Unreachable(host)
    t = f+'.%d'%os.getpid(); open(t,'wb').write(b); os.replace(t, f); return b or None

def _zip(url, strip=1):
    b = fetch(url)
    if not b: return None
    z = zipfile.ZipFile(io.BytesIO(b)); out = {}
    for n in z.namelist():
        if not n.endswith('/'): out['/'.join(n.split('/')[strip:])] = z.read(n)
    return out
def _tar(url, strip=1):
    b = fetch(url)
    if not b: return None
    t = tarfile.open(fileobj=io.BytesIO(b)); out = {}
    for m in t.getmembers():
        if m.isfile(): out['/'.join(m.name.split('/')[strip:])] = t.extractfile(m).read()
    return out

SAFE = re.compile(r'^[\w.+-]{1,80}$')
@functools.lru_cache(16)
def wp_core(v): return _tar(f'https://wordpress.org/wordpress-{v}.tar.gz') if SAFE.match(v) else None
@functools.lru_cache(64)
def wp_part(kind, slug, v): return _zip(f'https://downloads.wordpress.org/{kind}/{slug}.{v}.zip') if SAFE.match(slug) and SAFE.match(v) else None
@functools.lru_cache(512)
def pypi(name, v):
    if not (SAFE.match(name) and SAFE.match(v)): return None
    b = fetch(f'https://pypi.org/pypi/{name}/{v}/json')
    if not b: return None
    out = {}
    for u in sorted(json.loads(b)['urls'], key=lambda u: not u['filename'].endswith('.whl')):
        fn = u['filename']
        if fn.endswith('.whl') and ('none-any' in fn or 'x86_64' in fn) and ('py3' in fn or 'cp311' in fn or 'abi3' in fn) and 'musl' not in fn: got = _zip(u['url'], 0)
        elif fn.endswith('.tar.gz'): got = _tar(u['url'], 1); got = {re.sub(r'^src/','',k):x for k,x in (got or {}).items()}
        else: continue
        for k,x in (got or {}).items(): out.setdefault(k, {}).setdefault(hashlib.sha256(x).hexdigest(), x)
    return out
@functools.lru_cache(2048)
def npm(name, v):
    if not re.match(r'^(@[\w.-]+/)?[\w.-]+$', name) or not SAFE.match(v): return None
    b = _tar(f'https://registry.npmjs.org/{name}/-/{name.split("/")[-1]}-{v}.tgz')
    return b

class Makers:
    """vouch(path) -> ('same',) the maker's bytes | ('altered', original bytes) | ('foreign',) inside a maker's product but not his | None no maker known"""
    def __init__(s, root): s.root = root; s.wp = {}; s.dists = {}
    def read(s, p):
        return rd(s.root, p, False)
    def _judge(s, manifest, rel, p):
        if manifest is None: return None
        want = manifest.get(rel)
        if want is None: return ('foreign',)
        have = s.read(p)
        if isinstance(want, dict): return ('same',) if hashlib.sha256(have).hexdigest() in want else ('altered', next(iter(want.values())))
        return ('same',) if have == want else ('altered', want)
    def wp_root(s, p):
        d = os.path.dirname(p)
        while len(d) > 1:
            if d not in s.wp:
                t = s.read(d+'/wp-includes/version.php'); m = t and re.search(rb"\$wp_version\s*=\s*'([\w.+-]+)'", t); s.wp[d] = m and m.group(1).decode()
            if s.wp[d]: return d, s.wp[d]
            d = os.path.dirname(d)
        return None, None
    def vouch(s, p):
        r, v = s.wp_root(p)
        if r:
            rel = p[len(r)+1:]; m = re.match(r'wp-content/(plugin|theme)s/([^/]+)/(.+)', rel)
            core = wp_core(v)
            if core and rel in core: return s._judge(core, rel, p)
            if m:
                kind, slug, sub = m.groups(); ver = s.wp_version_of(r, kind, slug)
                return s._judge(wp_part(kind, slug, ver) if ver else None, sub, p)
            return None
        m = re.match(r'(.*/(?:site|dist)-packages)/(.+)', p)
        if m:
            base, rel = m.groups(); d = s.dist_of(base).get(rel)
            return s._judge(pypi(*d), rel, p) if d else None
        i = p.rfind('/node_modules/')
        if i >= 0:
            rest = p[i+14:].split('/'); n = '/'.join(rest[:2]) if rest[0].startswith('@') else rest[0]; sub = p[i+15+len(n):]
            try: ver = json.loads(s.read(p[:i+14]+n+'/package.json'))['version']
            except Exception: return None
            return s._judge(npm(n, ver), sub, p)
        return None
    def wp_version_of(s, r, kind, slug):
        k = (r,kind,slug)
        if k not in s.dists:
            d = f'{s.root}{r}/wp-content/{kind}s/{slug}'; v = None
            for f in (['style.css'] if kind=='theme' else sorted(x for x in os.listdir(inside(s.root, d[len(s.root):])) if x.endswith('.php'))):
                t = s.read(f'{r}/wp-content/{kind}s/{slug}/{f}') or b''; m = re.search(rb'^[ \t/*#@]*Version:\s*([\w.+-]+)', t[:8192], re.M)
                if m and (kind=='theme' or b'Plugin Name:' in t[:8192]): v = m.group(1).decode(); break
            s.dists[k] = v
        return s.dists[k]
    def dist_of(s, base):
        if base not in s.dists:
            out = {}
            try: L = os.listdir(inside(s.root, base))
            except OSError: L = []
            for x in L:
                if x.endswith('.dist-info'):
                    n, _, v = x[:-10].rpartition('-')
                    for l in (s.read(f'{base}/{x}/RECORD') or b'').decode('utf8','replace').splitlines(): out[l.split(',')[0].strip('"')] = (n.replace('_','-'), v)
            s.dists[base] = out
        return s.dists[base]
