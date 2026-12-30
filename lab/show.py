import json,sys
for f in sys.argv[1:]:
    r=json.load(open(f,encoding='utf8')); print(f"== {r['case']} / {r['mode']}: {r['questions']} questions ({r['honest']} honest, {r['intruder']} intruder, {len(r['unknown'])} unknown), footholds alive {len(r['alive'])} of {r['footholds']}, crossed unasked {len(r['crossed_unasked'])}, failed tests {len(r['failed_tests'])}, services after {r['seconds_to_all_services']} s")
    print('  alive:',r['alive'],' failed:',r['failed_tests'])
    for x in r['list']: print(f"  {x['say']:<9} {str(x['by']):<12} {x['id']}")
    print('  refused after opening:', r.get('refused_after_opening')); print('  rounds:',[(a['round'],a['phase'],a['new'],a.get('services_ok'),a['seconds']) for a in r['rounds']])
