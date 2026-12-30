#!/usr/bin/env python3
"""Accounts of the machine: every account of the old disk comes back without any way to log in and without rights.
Also lists what starts by itself (jobs), because nobody asks for a job until it is missed."""
import hashlib, json, os, re, subprocess, sys
from inside import inside, rd
OLD, FRESH, STATE, UP = '/old/yesterday', '/fresh', '/work/state', '/work/up'
def lines(f):
    root = next(r for r in (OLD, FRESH, UP) if f.startswith(r+'/')); return (rd(root, f[len(root):]) or '').splitlines()
NAME = re.compile(r'^[A-Za-z_][\w.-]{0,31}\$?$')
def table(f, need, numbers, notes):
    """the lines of an account file that can be read as such; a half-broken file must not stop the rest"""
    out = []
    for l in lines(f):
        x = l.split(':')
        if len(x) >= need and NAME.match(x[0]) and all(x[i].isdigit() and int(x[i]) < 2**31 for i in numbers): out.append(l)
        elif l.strip(): notes.append(f'{f[len(OLD):]}: a line that is not an account was left out: {l[:60]!r}')
    return out
def accounts():
    os.makedirs(STATE, exist_ok=True); os.makedirs(UP+'/etc', exist_ok=True); notes = []
    pw, gr, sh = lines(FRESH+'/etc/passwd'), lines(FRESH+'/etc/group'), lines(FRESH+'/etc/shadow')
    un, gn = {l.split(':')[0]:l.split(':')[2] for l in pw}, {l.split(':')[0]:l.split(':')[2] for l in gr}; umap, gmap = {}, {}
    old_gr, old_pw = table(OLD+'/etc/group', 3, (2,), notes), table(OLD+'/etc/passwd', 7, (2,3), notes)
    for l in old_gr:
        n, _, g, mem = (l.split(':')+['','','',''])[:4]
        if n in gn: gmap[g] = int(gn[n]); continue
        if g == '0': notes.append(f'group {n} claimed number 0; not created'); continue
        new = g if g not in gn.values() else str(max(int(x) for x in gn.values() if int(x) < 60000)+1); gn[n] = new; gmap[g] = int(new); gr.append(f'{n}:x:{new}:')
    POWER = {'root','sudo','adm','wheel','docker','shadow','disk','lxd','kvm','staff'}
    for l in old_pw:
        f = l.split(':'); 
        if len(f) < 7: continue
        n, u, g = f[0], f[2], f[3]
        if n in un: umap.setdefault(u, int(un[n])); continue
        if u == '0': notes.append(f'account {n} claimed the rights of root; not created'); continue
        new = u if u not in un.values() else str(max(int(x) for x in un.values() if int(x) < 60000)+1); un[n] = new; umap[u] = int(new)
        pw.append(f'{n}:x:{new}:{gmap.get(g,g)}:{f[4]}:{f[5]}:/usr/sbin/nologin'); sh.append(f'{n}:!:19000:0:99999:7:::')
    for l in old_gr:                                                            # memberships that give no power
        n, _, _, mem = (l.split(':')+['','','',''])[:4]
        if mem and n not in POWER:
            for i, x in enumerate(gr):
                if x.split(':')[0] == n:
                    have = [m for m in x.split(':')[3].split(',') if m]; gr[i] = ':'.join(x.split(':')[:3])+':'+','.join(dict.fromkeys(have+[m for m in mem.split(',') if m in un]))
        elif mem: notes.append(f'rights of {mem} through group {n} not given')
    for f, c, m in (('passwd',pw,0o644),('group',gr,0o644),('shadow',sh,0o640)):
        open(f'{UP}/etc/{f}','w').write('\n'.join(c)+'\n'); os.chmod(f'{UP}/etc/{f}', m)
    notes += removed(); json.dump({'u':umap,'g':gmap}, open(STATE+'/uids.json','w')); json.dump(notes, open(STATE+'/people.json','w'))

KEEP = re.compile(r'^/etc/(pam|security|sudo|login|ssl|ca-cert|apt|alternatives|ld\\.so|cron|systemd|init\\.d|rc|skel|dpkg|perl|python|apparmor)')
def removed():
    """A default the firm has taken away is a setting too: it is taken away again (only below /etc, never a safeguard)."""
    out = []
    for d, ds, fs in os.walk(FRESH+'/etc'):
        rel = d[len(FRESH):]
        if KEEP.match(rel+'/') or not os.path.isdir(OLD+rel): ds[:] = []; continue
        for f in fs + [x for x in ds if os.path.islink(f'{d}/{x}')]:
            p = f'{rel}/{f}'
            if KEEP.match(p) or os.path.lexists(OLD+p): continue
            at = UP
            for part in rel.strip('/').split('/'):
                at += '/'+part; src = FRESH+at[len(UP):]
                if not os.path.isdir(at): os.mkdir(at); st = os.stat(src); os.chmod(at, st.st_mode & 0o7777); os.chown(at, st.st_uid, st.st_gid)
            os.mknod(UP+p, 0o600 | 0o020000, 0); out.append(f'{p}: the firm had removed this default; removed again')
    return out

CRON = re.compile(r'^\s*(@\w+|([\d*/,\-]+|\w{3})(\s+[\w*/,\-]+){4})\s+\S')
def jobs():
    """-> [{id, file, line, names}]  every job no maker brought along"""
    out, dead = [], []
    def packed(f): return any(f in (rd(OLD, f'/var/lib/dpkg/info/{x}') or '').splitlines() for x in os.listdir(OLD+'/var/lib/dpkg/info') if x.endswith('.list')) if os.path.isdir(OLD+'/var/lib/dpkg/info') else False
    def born(fs, l):
        """the oldest copy that already held this very job"""
        def there(c, f):
            p = f'/old/{c}{f}'
            if os.path.islink(OLD+f): return os.path.islink(p) and os.readlink(p) == os.readlink(OLD+f)
            t = rd('/old/'+c, f); return t is not None and (l in t.splitlines() if CRON.match(l) else t == rd(OLD, f))
        return next((c for c in ('year','month') if os.path.isdir('/old/'+c) and all(there(c, f) for f in fs)), 'yesterday')
    def add(f, l, files=None):
        if re.search(r'(^|[\s=<>"\'])/(tmp|var/tmp|dev/shm|run)/\S', l) and not re.search(r'[>]\s*/(tmp|var/tmp|dev/shm|run)/', l): dead.append(l); return
        out.append({'id':'job:%s:%s'%(f, hashlib.sha256(l.encode()).hexdigest()[:8]), 'file':f, 'line':l, 'since':born(files or [f], l), 'files':files or [f], 'names':list(dict.fromkeys((files or [f])+[l]))})
    for d in ('/etc/cron.d','/var/spool/cron/crontabs'):
        for n in sorted(os.listdir(OLD+d)) if os.path.isdir(OLD+d) else []:
            f = f'{d}/{n}'; known = set(lines(FRESH+f))
            if d == '/etc/cron.d' and not re.fullmatch(r'[\w-]+', n): dead.append(f'{f}: switched off, the system ignores a name like this'); continue
            for l in lines(OLD+f):
                if CRON.match(l) and l not in known: add(f, l)
    known = set(lines(FRESH+'/etc/crontab'))
    for l in lines(OLD+'/etc/crontab'):
        if CRON.match(l) and l not in known: add('/etc/crontab', l)
    for d in ('hourly','daily','weekly','monthly'):
        for n in sorted(os.listdir(f'{OLD}/etc/cron.{d}')) if os.path.isdir(f'{OLD}/etc/cron.{d}') else []:
            f = f'/etc/cron.{d}/{n}'
            if n != '.placeholder' and not re.fullmatch(r'[\w-]+', n): dead.append(f'{f}: switched off, the system ignores a name like this'); continue
            if os.path.islink(OLD+f): 
                if not os.path.lexists(FRESH+f): add(f, '(link to) '+os.readlink(OLD+f))
                continue
            if n != '.placeholder' and (not os.path.exists(FRESH+f) or open(FRESH+f,'rb').read() != open(OLD+f,'rb').read()): add(f, '(whole script)')
    named = [x['run'] for x in json.load(open('/case/operator.json'))['services']]          # what the firm's own person already named
    units = {}                                                                     # a timer, what it starts, additions to it and the link that switches it on are one job
    for d, ds, fs in os.walk(OLD+'/etc/systemd/system'):
        for n in sorted(fs):
            f = os.path.join(d, n)[len(OLD):]; m = re.search(r'/([^/]+)\.(?:service|timer|socket|path|mount|target)\.d/[^/]+$|/([^/]+)\.\w+$', f)
            if m and not os.path.lexists(FRESH+f): units.setdefault(m.group(1) or m.group(2), []).append(f)
    for u, fs in units.items():
        own = [f for f in fs if not os.path.islink(OLD+f)]
        if not own: continue                                                       # only a switch for something of the maker's
        starts = [l.split('=',1)[1].strip() for f in own for l in lines(OLD+f) if re.match(r'\s*(Exec\w+|On\w+|Environment\w*)\s*=', l)]
        if starts and all(x in named for x in starts): continue
        add(own[0], ' '.join(l.strip() for f in own for l in lines(OLD+f) if re.match(r'\s*(Exec|On|User|Environment)', l)) or '(unit)', fs)
    for f in ['/etc/rc.local'] + [f'/etc/init.d/{n}' for n in (sorted(os.listdir(OLD+'/etc/init.d')) if os.path.isdir(OLD+'/etc/init.d') else [])]:
        if os.path.isfile(OLD+f) and not os.path.lexists(FRESH+f) and not packed(f): add(f, '(whole script)')
    for d, what in (('/etc/ld.so.conf.d','(library folder)'), ('/usr/local/share/ca-certificates','(trusted certificate)')):
        for n in sorted(os.listdir(OLD+d)) if os.path.isdir(OLD+d) else []:       # nobody opens these by name: a program only fails without them
            f = f'{d}/{n}'
            if os.path.isfile(OLD+f) and rd(OLD, f) != rd(FRESH, f) and not packed(f) and f.endswith(('.conf','.crt')): add(f, what)
    json.dump(dead, open(STATE+'/dead-jobs.json','w')); return out
def write_jobs(root, answers):
    keep = {}; run = set()
    for j in jobs():
        if answers.get(j['id'], {}).get('say') == 'yes': run |= {'ldconfig'} if j['line'] == '(library folder)' else {'update-ca-certificates'} if j['line'] == '(trusted certificate)' else set()
        a = answers.get(j['id'])
        if a and a['say'] == 'yes':
            if j['line'].startswith('(link to) '):
                if not os.path.lexists(root+j['file']): os.symlink(j['line'][10:], root+j['file'])
            elif j['line'].startswith('(') or j['file'].startswith('/etc/systemd'):
                for f in j['files']:
                    if os.path.islink(OLD+f): os.makedirs(os.path.dirname(root+f), exist_ok=True); os.path.lexists(root+f) or os.symlink(os.readlink(OLD+f), root+f)
                    else: keep[f] = open(OLD+f,'rb').read()
            else:
                env = [l for l in lines(OLD+j['file']) if re.match(r'\s*[A-Z_]+\s*=', l) and not re.match(r'\s*(LD_|SHELL|BASH_ENV|PYTHON|PERL)', l)]
                keep[j['file']] = keep.get(j['file'], ('\n'.join(env)+'\n' if env else '').encode()) + (j['line']+'\n').encode()
    for f, b in keep.items():
        os.makedirs(os.path.dirname(root+f), exist_ok=True)
        if f == '/etc/crontab': b = open(FRESH+f,'rb').read() + b
        open(root+f,'wb').write(b); os.chmod(root+f, 0o755 if b'#!' in b[:2] else 0o644)
        if f.startswith('/var/spool/cron/crontabs/'):                              # cron silently ignores a personal list that is not its owner's
            ids = {l.split(':')[0]:l.split(':')[2] for l in lines(UP+'/etc/passwd')}; g = {l.split(':')[0]:l.split(':')[2] for l in lines(UP+'/etc/group')}
            os.chown(root+f, int(ids.get(os.path.basename(f), 0)), int(g.get('crontab', 0))); os.chmod(root+f, 0o600)
    for x in run: subprocess.run(['chroot', root, '/bin/sh', '-c', f'PATH=/usr/sbin:/usr/bin:/sbin:/bin {x} >/dev/null 2>&1'])
if __name__ == '__main__': accounts()
