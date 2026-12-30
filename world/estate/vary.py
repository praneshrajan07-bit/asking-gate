#!/usr/bin/env python3
"""Makes server number SEED of an estate out of one of the four kinds: other leftovers, other own code, other colleagues, other data.
Runs inside the image, once per copy. Three neighbours in a row are equal nodes of one customer (same own code), as in real estates."""
import os, random, sys
stage, seed, kind = sys.argv[1], int(sys.argv[2]), sys.argv[3]
own, cust = random.Random(f'{kind}-{seed}'), random.Random(f'{kind}-c{seed//3}')
def w(p, t, mode=0o755): os.makedirs(os.path.dirname(p), exist_ok=True); open(p,'w').write(t); os.chmod(p, mode)
app = {'shop':'/var/www/shop/wp-content/themes/tea-house/functions.php','books':'/opt/books/pricing.py','api':'/srv/api/plugins/zones.js','desk':'/var/www/desk/lang/de.php'}[kind]
if stage == 'year':
    mark = {'shop':'\n// customer %d\n','books':'\n# customer %d\n','api':'\n// customer %d\n','desk':'\n// customer %d\n'}[kind] % cust.randrange(10**6)
    open(app,'a').write(mark)
    for i in range(own.randrange(0, 60)):                                          # what years leave behind: scripts, tries, old releases, tools
        place = own.choice(['/root/scripts','/opt/tool%d/bin'%own.randrange(20),'/usr/local/bin','/home/%s/work'%own.choice(['lena','imran','joy']),'/srv/old%d'%own.randrange(12),'/usr/local/share/try%d'%own.randrange(9)])
        lang = own.choice([('.sh','#!/bin/sh\necho %s\n'),('.py','#!/usr/bin/env python3\nprint(%s)\n'),('.pl','#!/usr/bin/perl\nprint %s;\n'),('.js','console.log(%s)\n'),('.bak','old copy %s\n'),('.csv','a;b;%s\n')])
        w(f'{place}/x{own.randrange(10**6)}{lang[0]}', lang[1] % own.randrange(10**9))
if stage == 'month' and own.random() < .4: w(f'/etc/logrotate.d/own{own.randrange(99)}', '/var/log/own.log { weekly }\n', 0o644)
if stage == 'yesterday':
    for i in range(own.randrange(200)): w(f'/srv/data{own.randrange(5)}/d{own.randrange(10**7)}.txt', 'x'*own.randrange(4000), 0o644)
