// Fjordbåt utleie. Endre aldri noe her uten å ringe Ingrid.
'use strict';
const fs = require('fs'), path = require('path');
const express = require('express'), Mustache = require('mustache');
const sqlite3 = require('sqlite3');            // fra Debian, ligger ikke i package.json
const pris = require('baat-pris');             // felles med kassa, se /srv/baat/felles

const K = JSON.parse(fs.readFileSync(process.env.BAAT_KONFIG || './konfig.dev.json', 'utf8'));
const db = new sqlite3.Database(K.db, sqlite3.OPEN_READWRITE, (e) => { if (e) { console.error(e); process.exit(1); } });
db.run('PRAGMA busy_timeout=5000');
const alle = (s, ...a) => new Promise((ok, nei) => db.all(s, a, (e, r) => e ? nei(e) : ok(r)));
const kjor = (s, ...a) => new Promise((ok, nei) => db.run(s, a, function (e) { e ? nei(e) : ok(this); }));
const mal = (n) => fs.readFileSync(path.join(__dirname, 'maler', n), 'utf8');
const to = (n) => String(n).padStart(2, '0');
const naar = (ts) => { const d = new Date(ts * 1000); return { dato: d.getDate() + '/' + (d.getMonth() + 1) + '/' + d.getFullYear(), tid: to(d.getHours()) + ':' + to(d.getMinutes()) }; };

const app = express();
app.use(express.urlencoded({ extended: false }));
app.use(express.static('offentlig'));
app.get('/', async (q, s) => {
  const b = await alle('SELECT * FROM baater WHERE aktiv=1 ORDER BY id');
  const sprak = q.get('X-Sprak') || 'nb';
  s.send(Mustache.render(mal('forside.html'), { baater: b.map((x) => ({ navn: x.navn, bilde: encodeURIComponent(x.bilde), pris: pris.time(x) })), hilsen: K.hilsen[sprak] || K.hilsen.nb }));
});
app.post('/bestill', async (q, s) => {
  const f = q.body, [b] = await alle('SELECT * FROM baater WHERE navn=?', f.baat);
  if (!b) return s.status(404).send('Ukjent båt');
  const ts = Math.floor(new Date(f.dato + 'T' + f.tid + ':00').getTime() / 1000);
  const sum = pris.sum(b, Number(f.timer), f);
  const r = await kjor('INSERT INTO bookinger (navn, baat, start, timer, sum, medlem) VALUES (?,?,?,?,?,?)', f.navn, b.id, ts, Number(f.timer), sum, f.medlem || null);
  const tekst = Mustache.render(mal('sms.txt'), { navn: f.navn, baat: b.navn, ref: 'FB' + r.lastID, sum, ...naar(ts) });
  fs.writeFileSync(path.join(K.sms, 'FB' + r.lastID + '.txt'), (f.tlf || '') + '\n' + tekst);   // sendes av modemet
  s.type('text/plain').send(tekst);
});
app.get('/admin', async (q, s) => {
  if (q.query.nokkel !== K.nokkel) return s.status(403).send('nei');
  const r = await alle('SELECT b.id, b.navn, x.navn AS baat, b.start, b.timer, b.sum FROM bookinger b JOIN baater x ON x.id=b.baat ORDER BY b.id DESC LIMIT 50');
  s.type('text/plain').send(r.map((x) => { const n = naar(x.start); return `FB${x.id};${x.navn};${x.baat};${n.dato} ${n.tid};${x.timer};${x.sum}`; }).join('\n'));
});
app.post('/skade/:ref', express.raw({ type: '*/*', limit: '40mb' }), (q, s) => {
  const f = path.join(K.skader, path.basename(q.params.ref) + '.jpg');
  fs.writeFileSync(f, q.body); s.send('Mottatt ' + fs.statSync(f).size);
});
app.use((e, q, s, n) => { console.error(e); s.status(500).send('Noe gikk galt'); });
app.listen(K.port, '127.0.0.1', () => console.log('utleie på', K.port));
