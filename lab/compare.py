"""One table for all ways: python lab/compare.py <folder with results>"""
import collections, glob, json, os, sys
R = collections.defaultdict(dict); ways = ['walk','walk-need','gate','gate-half','gate-need','gate-need-half','gate-need-older','gate-need-older-half']
for f in glob.glob(sys.argv[1]+'/**/*.json', recursive=True):
    b = os.path.basename(f)[:-5]
    for w in sorted(ways, key=len, reverse=True):
        if b.endswith('-'+w): R[b[:-len(w)-1]][w] = json.load(open(f, encoding='utf8')); break
print(f'{"server":<20}' + ''.join(f'{w.replace("gate-need","need"):>18}' for w in ways)); T = collections.defaultdict(list)
for c in sorted(R):
    row = ''
    for w in ways:
        r = R[c].get(w)
        if not r: row += f'{"-":>18}'; continue
        lost, bad, tempt = len(r.get('lost_before_the_list_was_read') or []), len(r['failed_tests']), len(r['a_wrong_yes_lets_him_in']); T[w].append((r['questions'], bad, len(r['alive']), tempt, lost, r.get('late_list') or 0, r['rounds'][-1]['seconds']))
        row += f'{str(r["questions"])+"q "+str(tempt)+"t "+str(bad)+"f"+(" L"+str(lost) if "half" in w else "")+(" !"+str(len(r["alive"])) if r["alive"] else ""):>18}'
    print(f'{c:<20}'+row)
print('q questions, t questions where a wrong yes lets the intruder in, f checks failed at the end, L checks lost after opening until the list was read, ! footholds alive\n')
for w in ways:
    x = T[w]
    if x: print(f'{w:<22}{len(x):>3} servers: {sum(i[0] for i in x)/len(x):5.1f} questions, worst {max(i[0] for i in x)}; whole {sum(i[1]==0 for i in x)}; alive {sum(i[2] for i in x)}; dangerous questions {sum(i[3] for i in x)}; servers that lost something after opening {sum(i[4]>0 for i in x)}, longest list {max(i[5] for i in x)}; seconds, middle {sorted(i[6] for i in x)[len(x)//2]:.0f}, worst {max(i[6] for i in x):.0f}')
