"""Makes the page for a test with real people: the questions of one recovery, one by one, with a clock.
usage: python lab/sheet.py <out.html> <name> <what the owner remembers> <result.json without rehearsal> <result.json with rehearsal>
Form 1 = everything is asked. Form 2 = only what is needed, with the reason. Nothing leaves the page; the person reads the result aloud or copies it."""
import base64, json, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'gate')); sys.dont_write_bytecode = True; import say
out, name, story, a, b = sys.argv[1:6]
def cards(f):
    r = json.load(open(f, encoding='utf8')); L = [{'n':say.first(x['since']),'w':[say.hide(w) for w in x['words']],'k':'yes' if x['say'] == 'yes' else 'no' if x['say'] == 'no' else 'old','o':x['since'] == 'yesterday' and x['kind'] in ('change','setting','altered','code','power') and any(w.startswith('What changed') for w in x['words'])} for x in r['list']]
    random.Random(7).shuffle(L); return sorted(L, key=lambda c: c.pop('n'))
data = base64.b64encode(json.dumps({'1':cards(a),'2':cards(b)}).encode()).decode()
open(out, 'w', encoding='utf8', newline='\n').write('''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'''+name+'''</title>
<style>:root{color-scheme:light dark}body{font:17px/1.55 system-ui,sans-serif;max-width:680px;margin:0 auto;padding:28px 18px 60px}h1{font-size:23px;margin:0 0 12px}.c{border:1px solid #8886;border-radius:12px;padding:18px 20px;margin:18px 0;min-height:190px;overflow-wrap:anywhere}.c p{margin:0 0 10px}.c p:first-child{font-size:19px;font-weight:600}.r{display:flex;gap:10px;flex-wrap:wrap}
button{font:inherit;padding:13px 20px;border-radius:10px;border:1px solid #8888;background:#8881;color:inherit;cursor:pointer;flex:1 1 160px}button:hover,button:focus-visible{background:#8883;outline:2px solid #58f}.s{opacity:.72;font-size:15px}</style>
<h1>'''+name+'''</h1><div id="m"></div>
<script>
const D=JSON.parse(new TextDecoder().decode(Uint8Array.from(atob("'''+data+'''"),c=>c.charCodeAt(0)))),M=document.getElementById('m'),story='''+json.dumps(story)+''';let F,L,i,A,T,t;
const el=(t,x,c)=>{const e=document.createElement(t);if(x!=null)e.textContent=x;if(c)e.className=c;return e},btn=(x,f)=>{const b=el('button',x);b.onclick=f;return b};
function start(){M.replaceChildren(el('p','Somebody broke into your server. A new, clean one stands ready beside the old one. It asks you which things from the old server may come over. Among them there may be things the intruder left behind. If you refuse something that is yours, that part of your work stops.'),el('p','What you remember of your server: '+story),el('p','Answer as you would on a bad working day. Nobody is testing you; we are testing the questions.','s'));const r=el('div',null,'r');for(const f of['1','2'])r.append(btn('Form '+f,()=>{F=f;L=D[f];i=0;A=[];T=t=Date.now();show()}));M.append(r)}
function show(){if(i>=L.length)return end();const q=L[i],c=el('div',null,'c');for(const w of q.w)c.append(el('p',w));const r=el('div',null,'r');r.append(btn('Yes, let it over',()=>say('yes')),btn('No, leave it behind',()=>say('no')));if(q.o)r.append(btn("Take last month's version",()=>say('old')));M.replaceChildren(el('p','Question '+(i+1)+' of '+L.length,'s'),c,r)}
function say(a){A.push([a,Math.round((Date.now()-t)/1000)]);t=Date.now();i++;show()}
function end(){let bad=0,let_in=0,mine=0,lost=0;L.forEach((q,n)=>{if(q.k!='yes'){bad++;if(A[n][0]=='yes')let_in++}else{mine++;if(A[n][0]!='yes')lost++}});const s=Math.round((Date.now()-T)/1000);
M.replaceChildren(el('p','Thank you. This is the result:'),el('p','Dangerous things let in: '+let_in+' of '+bad),el('p','Your own things refused: '+lost+' of '+mine),el('p','Time: '+Math.floor(s/60)+' min '+s%60+' s'),el('p','To copy: form '+F+' | in '+let_in+'/'+bad+' | lost '+lost+'/'+mine+' | '+s+' s | '+A.map(x=>x[0][0]+x[1]).join(' '),'s'),btn('Begin again',start))}
start()</script></html>''')
print(out, {k:len(v) for k, v in {'1':cards(a),'2':cards(b)}.items()})
