/* Reads a book start to finish and opens every screen. */
global.QUIET=1;const {ev,c}=require('./rrun.js');const fs=require('fs');
const N=(n,...a)=>{const s=ev('NATR').hasOwnProperty(n)?ev('NATR')[n](...a):'MISSING '+n;try{return JSON.parse(s)}catch(e){return s}};
const lib=JSON.parse(fs.readFileSync('/home/claude/learnwithatom/read/classlib.json')).books.concat(JSON.parse(fs.readFileSync('/home/claude/learnwithatom/read/storylib.json')).books);
console.log('lib',lib.length,lib.map(b=>b.title+' '+b.words).slice(6).join(' | ').slice(0,300));
N('wake');console.log('home',JSON.stringify(N('home')).slice(0,1500));
const b=lib[1],r=N('add',b.title,b.author,1,JSON.stringify(b.chapters),false,b.id);console.log('add',r.id,r.total,r.chapters.length);
let v=N('open',r.id,r.text,JSON.stringify(r.chapters));console.log('open',JSON.stringify(v).slice(0,400));
N('dict',fs.readFileSync('/home/claude/learnwithatom/read/dictionary.json','utf8'));console.log(JSON.stringify(N('define','running,')).slice(0,400));
console.log('mark',JSON.stringify(N('mark',50)).slice(0,300));console.log('seek',JSON.stringify(N('seek',10,true)));
let i=0,rec=0,to=[];while(i<r.total){const e=Math.min(r.total-1,i+39);const k=r.chapters.findIndex(c=>c.start>i&&c.start<=e);const end=k>=0?r.chapters[k].start-1:e;v=N('read',i,end,(end-i+1)*240,200000);to.push(...(v.toasts||[]));if(v.celeb)console.log('CELEB',JSON.stringify(v.celeb));if(v.recap&&!rec++){console.log('recap',JSON.stringify(v.recap));to.push(...N('recap',v.recap.chapter,v.recap.ask,'Buck was taken from home.').toasts)}i=end+1}
console.log('end',JSON.stringify({f:v.finished,r:v.recap,pos:v.pos,day:v.day,words:v.words}),rec);console.log(to.join(' | ').slice(0,1500));
console.log('rest',JSON.stringify(N('rest')).slice(0,300));N('close');
for(const s of ['home','stats','badges','cats','look','season','settings','journal','books'])console.log('\n#'+s,JSON.stringify(N(s)).slice(0,1300));
for(const k of ['theme','hat','face','neck','atomc','title','nflair','stamp','accent','font','pivot','wfx','greet']){const L=N('items',k);const bad=[];L.forEach(x=>{const f=x.img&&!fs.existsSync('../art/'+x.img+'.webp');if(f)bad.push(x.img)});console.log(k,L.length,'on',L.filter(x=>x.on).length,'noart',bad.join(' ').slice(0,300),JSON.stringify(L.find(x=>!x.on)||{}).slice(0,200))}
console.log(N('equip','hat','cap'),JSON.stringify(N('look')).slice(0,300));ev('AtomLocker').addBoxes(2);console.log(JSON.stringify(N('box')),JSON.stringify(N('box')));
