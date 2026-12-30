set -e; . /setup/lib.sh; useradd -r -d $A -s /usr/sbin/nologin api
sed -i 's/^# requirepass .*/requirepass kurier-7/; s/^# maxmemory <bytes>/maxmemory 100mb/; s/^supervised .*/supervised no/' /etc/redis/redis.conf; mkdir -p /run/redis
cat > $A/server.js <<'J'
const http=require('http'), fs=require('fs'), path=require('path'); const dayjs=require('dayjs'), ms=require('ms'); const store=require('./lib/store'); const cfg=JSON.parse(fs.readFileSync('/etc/kurier/api.json'));
const plugins=fs.readdirSync(path.join(__dirname,'plugins')).filter(f=>f.endsWith('.js')).sort().map(f=>require('./plugins/'+f));
http.createServer(async (q,r)=>{ const u=new URL(q.url,'http://x'); for (const p of plugins) if (p.handle && await p.handle(u,r)) return;
  if (u.pathname==='/parcel') { const v=await store.get('parcel:'+u.searchParams.get('id')); r.end(v?`${v} (within ${ms(cfg.promise_ms)})`:'unknown'); }
  else if (u.pathname==='/add') { await store.set('parcel:'+u.searchParams.get('id'), u.searchParams.get('state')+' '+dayjs('2026-12-29').format('DD.MM.')); r.end('added'); }
  else if (u.pathname==='/admin') { const role=await store.get('token:'+u.searchParams.get('t')); r.end(role==='admin'?'admin area':'no'); } else r.end(cfg.name); }).listen(8080,'127.0.0.1');
J
mkdir -p $A/lib $A/plugins $A/old/v1 $A/old/v2 /etc/kurier /srv/stats
cat > $A/lib/store.js <<'J'
const net=require('net'); const pw=require('fs').readFileSync('/etc/kurier/redis.secret','utf8').trim();
function ask(...a){ return new Promise((ok,no)=>{ const s=net.connect(6379,'127.0.0.1'); let b=''; const c=x=>`*${x.length}\r\n`+x.map(y=>`$${Buffer.byteLength(y)}\r\n${y}\r\n`).join('');
  s.on('data',d=>{ b+=d; const m=b.match(/^\+OK\r\n(?:\+OK|\$(-?\d+)(?:\r\n([\s\S]*))?)\r\n$/); if(m){ s.end(); ok(m[2]??null); } }); s.on('error',no); s.write(c(['AUTH',pw])+c(a)); }); }
exports.get=k=>ask('GET',k); exports.set=(k,v)=>ask('SET',k,v);
J
printf "exports.handle=async(u,r)=>{ if(u.pathname==='/zones'){ r.end('north,south'); return true; } };\n" > $A/plugins/zones.js
echo '{"name":"Kurier interface","promise_ms":7200000}' > /etc/kurier/api.json; echo 'kurier-7' > /etc/kurier/redis.secret; chown api /etc/kurier/redis.secret; chmod 400 /etc/kurier/redis.secret
printf '{"name":"kurier","dependencies":{"ms":"2.1.3","dayjs":"1.11.13","nanoid":"3.3.7","semver":"7.6.3","mime":"3.0.0"}}\n' > $A/package.json
printf '#!/bin/sh\nP=$(cat /etc/kurier/redis.secret)\nredis-cli -a "$P" --no-auth-warning --scan --pattern "parcel:*" | wc -l > /srv/stats/month.txt\n' > /usr/local/bin/kurier-month; chmod 755 /usr/local/bin/kurier-month
ln -s /usr/local/bin/kurier-month /etc/cron.monthly/kurier-month; chown -R api $A /srv/stats
cp $A/server.js $A/old/v1/; cp $A/server.js $A/old/v2/; for i in 1 2 3 4 5; do printf '#!/usr/bin/env node\nconsole.log("load test %s")\n' $i > $A/old/load$i.js; done; mkdir -p /opt/monitor-trial/bin; printf '#!/bin/sh\necho trial\n' > /opt/monitor-trial/bin/run; chmod +x /opt/monitor-trial/bin/run
up; R set parcel:1 'delivered 02.07.' >/dev/null; R set token:boss-1 admin >/dev/null; down
