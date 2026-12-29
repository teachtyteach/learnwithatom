/* node contract.js <repo folder>: plays Math and Reading and checks every answer against the Swift structs. */
global.QUIET=1;
// checks every answer the engine gives against what the Swift screens need
const fs=require('fs'),D=fs.existsSync(__dirname+'/../Atom')?__dirname+'/../Atom/':__dirname+'/../ios/Atom/';let src='';for(const f of fs.readdirSync(D))if(/swift$/.test(f))src+=fs.readFileSync(D+f,'utf8')+'\n';
const S={};
function body(i){let d=0,j=i;for(;j<src.length;j++){if(src[j]==='{')d++;else if(src[j]==='}'&&!--d)return src.slice(i+1,j)}return ''}
const re=/struct (\w+)\s*:\s*[^{]*\b(?:Decodable|Codable)\b[^{]*\{/g;let m;while(m=re.exec(src)){let b=body(m.index+m[0].length-1),nest={};
 let c=b,k;const r2=/(?:private )?struct (\w+)[^{]*\{/;while(k=r2.exec(c)){let d=0,j=k.index+k[0].length-1;const s=j;for(;j<c.length;j++){if(c[j]==='{')d++;else if(c[j]==='}'&&!--d)break}c=c.slice(0,k.index)+c.slice(j+1)}
 // drop computed properties and functions
 let o='',d=0;const L=c.split(/;|\n/);const F=[];let depth=0;for(const l of L){const at=depth;depth+=(l.match(/\{/g)||[]).length-(l.match(/\}/g)||[]).length;if(at)continue;const q=/^\s*(?:let|var) (\w+)\s*:\s*([\w\[\]:. ]+?)(\?)?\s*(=.*)?(\{.*)?(\/\/.*)?$/.exec(l);if(q&&!q[5])F.push({n:q[1],t:q[2].trim(),opt:!!q[3]});else{const e=/^\s*var (\w+)\s*=\s*(.+?)(, .*)?$/.exec(l);if(e)F.push({n:e[1],t:/^(true|false)/.test(e[2])?'Bool':/^"/.test(e[2])?'String':/^[A-Z]\w*\(/.test(e[2])?e[2].match(/^\w+/)[0]:'Double',opt:false})}}
 (S[m[1]]=S[m[1]]||[]).push(F)}
const miss={};
function ck(v,t,path){if(t.startsWith('[')&&!t.includes(':')){if(!Array.isArray(v))return bad(path,'not a list');v.slice(0,40).forEach(x=>ck(x,t.slice(1,-1),path+'[]'));return}
 if(t.startsWith('['))return typeof v==='object'?0:bad(path,'not a map');
 if(t==='String')return typeof v==='string'?0:bad(path,'not text '+JSON.stringify(v));if(t==='Int')return Number.isInteger(v)?0:bad(path,'not whole '+JSON.stringify(v));if(t==='Double'||t==='CGFloat')return typeof v==='number'&&isFinite(v)?0:bad(path,'not number '+JSON.stringify(v));if(t==='Bool')return typeof v==='boolean'?0:bad(path,'not yes/no '+JSON.stringify(v));
 const n=t.split('.').pop(),c=S[n];if(!c)return;let best=null;for(const F of c){const e=[];const keep=bad;bad=(p,w)=>{e.push([p,w])};for(const f of F){const x=v==null?undefined:v[f.n];if(x===undefined||x===null){if(!f.opt)bad(path+'.'+f.n,'missing')}else ck(x,f.t,path+'.'+f.n)}bad=keep;if(!best||e.length<best.length)best=e}best.forEach(([p,w])=>bad(p,w))}
let bad=(p,w)=>{miss[p+' '+w]=(miss[p+' '+w]||0)+1};
const C={check:(v,t)=>ck(v,t,t),miss,S};
{ 
const r=require('./run.js');r.R('api.js');const ev=r.ev;let n=0;const J=s=>{const v=JSON.parse(ev(s));C.check(v,'SessionView');n++;return v};
ev("UNITS.slice(0,6).forEach(function(u){u.topics.forEach(function(x){var t=T(x[0]);t.c=12;t.t=14;t.recent=Array(10).fill(true);t.rp=60})});S.rp=computeRP()");
function step(v,ok){if(v.done)return J('NAT.next()');if(v.skip&&!ok)return J('NAT.skip()');if(v.lesson)return v;if(v.drag)return J(`NAT.drag(${JSON.stringify(JSON.stringify((ok?v.drag.ans:v.drag.h).map(p=>[p.x,p.y])))})`);if(v.ln)return J('NAT.lnFlip()');if(v.q.type==='choice')return J(`NAT.choose(${ok?v.q.right:(v.q.right+1)%4})`);if(v.q.type==='multi')return J(`NAT.multi('${JSON.stringify(ok?v.q.rights:[0,1,2,3])}')`);const a=ok?JSON.parse(ev('JSON.stringify([].concat(st.p.a).map(String))')):['991','992'];return J(`NAT.answer(${a.map(x=>JSON.stringify(x)).join(',')})`)}
const T=JSON.parse(ev('JSON.stringify(UNITS.map(u=>[u.n,u.topics.map(t=>t[0])]))'));
function run(cmd,ok,max){if(/go\('(?!gapfix|gapback)/.test(cmd))0;let v=J(cmd);for(let i=0;i<max&&v.screen==='question';i++)v=step(v,typeof ok==='function'?ok(i):ok);return v}
for(const [u,ts] of T)for(const t of ts){run(`NAT.go('practice','${t}')`,true,6);run(`NAT.go('practice','${t}')`,false,6);J(`NAT.go('lesson','${t}')`);J('NAT.step(true)');for(const k of [0,1,2]){const v=run(`NAT.go('gap','${t}')`,i=>k==1?true:k==2?i%2==0:false,40);if(v.result&&v.result.topic){J("NAT.go('gapfix')");run('NAT.next()',true,12)}}}
for(const m of ['ftest','t10','warm','review','mist','mystery','boss','rapid','pre'])for(const ok of [true,false]){try{if(m==='rapid'){J("NAT.go('rapid')");run('NAT.begin()',ok,30)}else run(`NAT.go('${m}'${m==='pre'?",'[1,2,3]'":''})`,ok,80)}catch(e){console.log(m,String(e).slice(0,120),ev("JSON.stringify([st.mode,st.unit,st.p&&st.p.topic,st.warm&&st.warm.i,st.warm&&st.warm.topics,st.topic])"))}}
for(const [u] of T)try{run(`NAT.go('test',${u})`,true,30);run(`NAT.go('test',${u})`,false,30)}catch(e){console.log('test',u,String(e).slice(0,120))}
const G=(s,t)=>C.check(JSON.parse(ev(s)),t);G('NAT.home()','HomeInfo');G('NAT.forms()','[Formula]');G('NAT.units()','[MathUnit]');G('NAT.look()','Look');G('NAT.settings()','Prefs');G('NAT.cats()','[RewardCat]');G('NAT.season()','SeasonInfo');G('NAT.worlds()','[World]');for(const n of [-7,-6,-5,-4,-3,-2,-1,0,1,2,3,4,5,6,7,7.5,8,9,10])for(const t of ['',JSON.stringify({bg:'#101820',accent:'#ff8844',ink:'#ffffff',dark:true,photo:false})])G(`NAT.scene(${n},'{"ph":true,"w":402,"h":874,"top":200,"ground":520,"tx":260,"ty":120,"fx":265,"fy":360,"s":240}','${t}')`,'File');G(`NAT.map(402,900,'[{"n":10,"y":100,"h":50,"open":true,"cur":false},{"n":1,"y":150,"h":150,"open":true,"cur":true}]')`,'File');for(const v of Object.values(JSON.parse(ev('NAT.icons()'))))C.check(v,'[Mark]');for(const c of JSON.parse(ev('NAT.cats()')))G(`NAT.items('${c.id}')`,'[RewardItem]');
console.log(n,'answers checked. problems:',C.miss);
 }
{ const r=require('./rrun.js');const G=(s,t)=>{const v=JSON.parse(r.ev(s));C.check(v,t);return v};
r.c.__d=fs.readFileSync(process.argv[2]+'/read/dictionary.json','utf8');r.ev('NATR.dict(__d)');
const lib=JSON.parse(fs.readFileSync(process.argv[2]+'/read/storylib.json','utf8')).books;
function all(){G('NATR.home()','ReadHome');G('NATR.books()','[BookInfo]');G('NATR.stats()','ReadStatsView.Info'.split('.').pop());G('NATR.badges()','[BadgeInfo]');for(const c of G('NATR.cats()','[RewardCat]'))G(`NATR.items('${c.id}')`,'[RewardItem]');G('NATR.look()','Look');G('NATR.season()','SeasonInfo');G('NATR.settings()','ReadPrefs');G('NATR.fun()','FunInfo');for(const k of ['scramble','missing','match'])G(`NATR.arcade('${k}','')`,'[Round]');G("NATR.played('match',3)",'FunNews');for(const p of ['season','all'])G(`NATR.wrapped('${p}')`,'WrapInfo')}
all();for(const b of lib.slice(0,2)){r.c.__c=JSON.stringify(b.chapters);const m=G(`NATR.add('${b.title.replace(/'/g,'')}','x',1,__c,false,'${b.id}')`,'BookText');r.c.__t=m.text;r.c.__h=JSON.stringify(m.chapters);const o=G(`NATR.open('${m.id}',__t,__h)`,'ReaderState');G(`NATR.read(0,${o.total-1},600000,600000)`,'ReaderState');G("NATR.define('house')",'WordMeaning');G('NATR.mark(5)','ReaderState');G('NATR.rest()','ReaderState');r.ev('NATR.close()');all()}

 }
console.log('problems:',miss);
