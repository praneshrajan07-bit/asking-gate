import json,sys,statistics as st,collections
rows=collections.defaultdict(list); bad=0
print(f"{'server':<14}{'way':<7}{'questions':>10}{'(honest/intruder/other)':>25}{'footholds alive':>17}{'unasked':>9}{'checks failed':>15}{'seconds':>9}")
for f in sys.argv[1:]:
    try: r=json.load(open(f,encoding='utf8'))
    except OSError: print('missing',f); bad=1; continue
    bad |= bool(r['alive'] or r['failed_tests']); rows[r['mode']].append(r); print(f"{r['case']:<14}{r['mode']:<7}{r['questions']:>10}{'%d/%d/%d'%(r['honest'],r['intruder'],len(r['unknown'])):>25}{'%d of %d'%(len(r['alive']),r['footholds']):>17}{len(r['crossed_unasked']):>9}{len(r['failed_tests']):>15}{str(r['seconds_to_all_services']):>9}")
for m,x in rows.items(): q=[r['questions'] for r in x]; print(f"MEAN {m}: {st.mean(q):.1f} questions, worst {max(q)}; alive {sum(len(r['alive']) for r in x)} of {sum(r['footholds'] for r in x)}; servers with a failed check {sum(bool(r['failed_tests']) for r in x)} of {len(x)}")
sys.exit(bad)                                                            # green only when every result is there, every check passed and nothing is alive
