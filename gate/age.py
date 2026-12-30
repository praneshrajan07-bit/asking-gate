"""Since when something inside a database is there. A database is one file to the gate, so the thing's own words are looked for
in the raw files of the older copies. If they cannot be found in yesterday's files either, the method is blind and says so: None."""
import mmap, os, re
from inside import inside
COPIES = [c for c in ('year','month') if os.path.isdir('/old/'+c)]; places = None
def folders():
    """where the old machine kept its databases, wherever a hand has moved them"""
    global places
    if places is None:
        places = []
        for top in ('/var/lib','/srv','/opt','/data','/home','/mnt'):
            for d, ds, fs in os.walk('/old/yesterday'+top):
                if d.count('/') > 9: ds[:] = []
                if 'ibdata1' in fs or 'PG_VERSION' in fs: places.append(d[len('/old/yesterday'):]); ds[:] = []
    return places
def holds(copy, words, one):
    root = f'/old/{copy}'
    for p in [one] if one else folders():
        f = inside(root, p)
        for x in [f] if os.path.isfile(f) else (os.path.join(d, n) for d, _, fs in os.walk(f) for n in fs):
            try:
                if os.path.islink(x) or not 0 < os.path.getsize(x) < 1<<30: continue
                with open(x,'rb') as h, mmap.mmap(h.fileno(), 0, access=mmap.ACCESS_READ) as m:
                    if m.find(words) >= 0: return True
            except (OSError, ValueError): continue
    return False
def since(key, text):
    body = re.sub(r'^\s*CREATE\s.*?\b(TRIGGER|EVENT|PROCEDURE|FUNCTION)\b', '', text, flags=re.S|re.I)
    if re.match(r'\s*CREATE\s.*?\bEVENT\b', text, re.S|re.I): body = re.split(r'\bDO\b', body, maxsplit=1)[-1]      # its times are written differently on the disk
    parts = sorted(re.findall(r"[^\n\r\t'\"`\\]{12,}", body), key=len)
    if not parts: return None
    words = parts[-1].strip().encode(); one = key.split(':',1)[1].rsplit('.',1)[0] if ':/' in key else None
    if len(words) < 12 or not holds('yesterday', words, one): return None
    return next((c for c in COPIES if holds(c, words, one)), 'yesterday')
