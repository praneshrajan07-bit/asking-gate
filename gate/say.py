"""A question in plain words: what it is, what it does, since when it is there, what happens without it. No verdict: the gate does not know who made it."""
import re
AGE = {'year':'It was already there a year ago.','month':'It was already there a month ago, but not a year ago.','yesterday':'It is NEW: it was not there a month ago in this form.'}
SECRET = re.compile(r'(?i)((?:pass\w*|secret\w*|token|api_?key)["\']?\s*(?:=>|[=:,])\s*["\']?)[^\s"\',;]+|\$\w{1,10}\$[\w./$]{8,}|((?:mysqli?\w*|PDO|pg_connect)\s*\((?:[^,()]*,){2}\s*["\'])[^"\']+')
def hide(s): return SECRET.sub(lambda m: (m.group(1) or m.group(2) or '')+'(hidden)', s)
def short(s, n=110):
    s = hide(re.sub(r'\s+', ' ', str(s)).strip()); return s if len(s) <= n else s[:n-1]+'…'
def when(line, f=''):
    m = re.match(r'/etc/cron\.(hourly|daily|weekly|monthly)/', f)
    if m: return {'hourly':'every hour','daily':'every day','weekly':'every week','monthly':'every month'}[m.group(1)]
    if f.startswith(('/etc/systemd/','/etc/init.d/','/etc/rc.local')): return 'together with the machine, or when a service starts'
    m = re.match(r'(@\w+|\S+ \S+ \S+ \S+ \S+)\s', line); t = m.group(1) if m else ''
    if t.startswith('@'): return {'@reboot':'every time the machine starts','@daily':'every day','@hourly':'every hour','@weekly':'every week','@monthly':'every month','@yearly':'every year'}.get(t, 'at set times')
    f = t.split()
    if len(f) != 5: return 'by itself, without anybody asking for it'
    return 'every few minutes' if f[1] == '*' else 'once a year' if f[3] != '*' and f[2] != '*' else 'once a month' if f[2] != '*' else 'once a week' if f[4] != '*' else 'every day'
def what(q):
    d = q.get('detail') if isinstance(q.get('detail'), dict) else {}; k = q.get('kind'); n = q['names'][0] if q['names'] else ''; more = len(q['names'])-1; also = f' (and {more} more files)' if more > 0 else ''
    if k == 'job':
        l = str(q.get('detail','')); r = l.replace('(link to) ','') if l.startswith('(link') else n if l.startswith('(') else l
        if l == '(library folder)': return f'{n} adds a folder from which every program may load parts.'
        if l == '(trusted certificate)': return f'With {n} this machine trusts whoever holds that certificate.'
        return f'Something starts {when(l, n)}: {short(r)}'
    if k == 'account': return f'Somebody has power in the database or program: {n.split("admin:",1)[-1][:60]}'
    if k in ('trigger','event','routine'): return f'The database does something by itself ({k} {short(q["names"][-1], 50)}).'
    if k == 'power': return f'{n} decides who may log in, or what runs in every program.'
    if k == 'identity': return 'The machine\'s own identity: by it, others know that it is really your machine.'
    if k == 'package': return f'A program package that no public source has: {short(q["title"].split(":")[0], 60)}{also}.'
    if k == 'altered': return f'{short(q["id"].split(":",1)[1], 80)} is not as its maker delivered it. With "no", the maker\'s own version is used.'
    if k == 'stranger': return f'{n} lies among a maker\'s files, but is not one of them.'
    if k == 'link': return f'{n} is a signpost to another place on the machine.'
    if k == 'unit': return f'A folder with programs that no public maker vouches for: {short(d.get("unit", n), 80)}{also}.'
    if k == 'change': return f'In the folder {short(d.get("unit", n), 60)}, {more+1} program file{"s were" if more else " was"} changed or added: {short(", ".join(x.split("/")[-1] for x in q["names"]), 80)}.'
    if k == 'setting': return f'The settings in {n} change what a program does.'
    if k == 'code': return f'A program that no public maker vouches for: {n}'
    return short(q.get('title', n))
def first(since):
    """what is new or of unknown age comes first, while the person is still awake"""
    return {'yesterday':0, None:1, 'month':2, 'year':3}.get(since, 1)
def say(q, without=None, older=None):
    """-> list of short lines"""
    d = q.get('detail') if isinstance(q.get('detail'), dict) else {}; out = [what(q)]
    since = q.get('since') or d.get('since')
    out.append(AGE.get(since, 'How long it has been there is not known.'))
    diff = [l for l in d.get('changed', []) if re.match(r'[+-](?![+-])', l)] if d.get('changed') != ['new file'] else []
    if diff: out.append('What changed: ' + ' | '.join(short(l, 90) for l in diff[:4]) + (f' | … {len(diff)-4} more lines' if len(diff) > 4 else ''))
    elif d.get('lines') and q.get('kind') in ('setting','power'): out.append('It says: ' + ' | '.join(short(l, 90) for l in d['lines'][:4]) + (f' | … {len(d["lines"])-4} more lines' if len(d['lines']) > 4 else ''))
    if q.get('kind') in ('trigger','event','routine') and isinstance(q.get('detail'), str) and q['detail'].strip():
        out.append('It does this: ' + short(re.sub(r'^\s*CREATE\s.*?(?=\b(TRIGGER|EVENT|PROCEDURE|FUNCTION)\b)', '', q['detail'], flags=re.S|re.I), 200))
    if without: out.append('Nothing you tried notices when it is missing. It starts by itself, so nobody might notice for a long time.' if 'starts by itself' in without else f'Without it this fails: {short(without, 60)}.')
    if since not in ('year','month'): out.append('Say yes only if you know who put it there. If you say no, it stays safe on the old disk and can still be fetched later.')
    if older: out.append(f'The version from a {older} ago does the work too.')
    return out
