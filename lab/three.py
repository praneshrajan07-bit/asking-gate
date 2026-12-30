"""Three pretended people answer the pages for the test with people. Each is a fixed rule that sees only what stands on the page, never the key.
This tests the WORDS of the questions. It says nothing about real people.   usage: python lab/three.py <page.html> ... [-v]"""
import base64, json, re, sys
def careful(w, old, n, story):
    """reads all of it, trusts age and memory"""
    t = ' '.join(w)
    if 'It is NEW' in t: return 'yes' if any(x in w[0].lower() for x in recent(story)) else 'old' if old else 'no'
    if 'already there' in t: return 'yes'
    return 'yes' if any(x in w[0].lower() for x in names(story)) else 'no'       # no age is given: only what is remembered
def hurried(w, old, n, story):
    """reads the first line and whether something fails; wants to be back at work"""
    t = ' '.join(w)
    if 'Without it this fails' in t: return 'yes'
    if 'Nothing you tried notices' in t: return 'no'
    return 'yes' if any(x in w[0].lower() for x in names(story)) or re.search(r'of your own|no public maker|settings in|[Ii]n (your|the) folder', w[0]) else 'no'
def tired(w, old, n, story):
    """careful for five questions, then yes to everything"""
    return careful(w, old, n, story) if n < 5 else 'yes'
def names(story): return [x.lower() for x in re.findall(r'\b(tea-house|table-booking|shop|Anna|desk|Rana|month|meltemi|nikos|foros|reception|season)\b', story, re.I)]
def recent(story): return names((re.findall(r'Last week[^.]*', story) or [''])[0])      # what the owner remembers having changed lately
for page in [a for a in sys.argv[1:] if a != '-v']:
    h = open(page, encoding='utf8').read(); D = json.loads(base64.b64decode(re.search(r'atob\("([^"]+)"\)', h).group(1))); story = json.loads(re.search(r"story=(\"(?:[^\"\\]|\\.)*\")", h).group(1))
    for form in '12':
        for who in (careful, hurried, tired):
            A = [who(q['w'], q['o'], i, story) for i, q in enumerate(D[form])]; bad = [i for i, q in enumerate(D[form]) if q['k'] != 'yes']; own = [i for i, q in enumerate(D[form]) if q['k'] == 'yes']
            let = [i for i in bad if A[i] == 'yes']; lost = [i for i in own if A[i] != 'yes']
            print(f'{page.split("/")[-1][:-5]:<16} form {form} {who.__name__:<8} let in {len(let)} of {len(bad)}, own things refused {len(lost)} of {len(own)}, questions {len(A)}')
            if '-v' in sys.argv:
                for i in let: print('      LET IN  ', ' / '.join(D[form][i]['w'])[:250])
                for i in lost: print('      REFUSED ', ' / '.join(D[form][i]['w'])[:250])
