"""Adds up an estate: an answer given once holds for every equal machine (same thing, same bytes)."""
import json, sys, glob, statistics as st
for mode in ('gate','walk'):
    R = [json.load(open(f, encoding='utf8')) for f in sorted(glob.glob(sys.argv[1]+f'/e*-{mode}.json'))]
    if not R: continue
    q = [r['questions'] for r in R]; uniq = {(x['id'], x.get('same')) for r in R for x in r['list']}
    alive = sum(len(r['alive']) for r in R); s = [r['seconds_to_all_services'] for r in R if r['seconds_to_all_services']]
    print(f"{len(R):>4} servers {mode}: {len(uniq)/len(R):5.1f} questions per server (equal things asked once), {st.mean(q):5.1f} if every server is asked alone, worst server {max(q)}; "
          f"footholds alive {alive} of {sum(r['footholds'] for r in R)}, crossed unasked {sum(len(r['crossed_unasked']) for r in R)}; servers with a failed check {sum(bool(r['failed_tests']) for r in R)}; services back after {st.median(s) if s else 0:.0f} s (middle), {max(s) if s else 0:.0f} s (worst)")
