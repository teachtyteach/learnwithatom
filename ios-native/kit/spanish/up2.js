/* =====================================================================
   Atom Math upgrade 2, Dec 2026
   1 whole problems in Spanish (words live in spanish.js) · 2 Spring Review (March 1 to April 23)
   ===================================================================== */
/* ---------- 1. Spanish for problems, hints, choices and feedback ---------- */
let esLoad=null;
const esReady=()=>!!window.AtomES,esWant=()=>PREF('esq',false);
function esGet(){return esLoad||(esLoad=new Promise((ok,no)=>{if(esReady())return ok();const s=document.createElement('script');s.src='spanish.js?v=1';s.onload=()=>ok();s.onerror=()=>{esLoad=null;s.remove();no()};document.head.appendChild(s)}))}
const esBlock=(h,c)=>`<div class="esl ${c||''}" lang="es">${h}</div>`;
function esPaint(){
  const p=st.p,c=[...app.querySelectorAll('.card')].find(x=>x.querySelector('.ask')&&x.querySelector('.answer,.choices,.fixsteps,#fb'));if(!p||!c)return;
  /* the button */
  let b=c.querySelector('.esbtn');if(!b){b=document.createElement('button');b.type='button';b.className='esbtn';b.dataset.act='esq';const row=c.querySelector(':scope>.cardtop'),ls=c.querySelector('.listen');
    if(row)row.insertBefore(b,ls&&ls.parentNode===row?ls:null);else c.insertBefore(b,c.firstChild)}
  const on=esWant();b.setAttribute('aria-pressed',on);b.textContent='Español';b.title=on?'Hide Spanish':'Show Spanish too';
  if(!on){c.querySelectorAll('.esl').forEach(x=>x.remove());return}
  if(!esReady()){esGet().then(esPaint).catch(()=>{S.pref.esq=false;save();esPaint();toast('Spanish needs internet the first time.','')});return}
  const T=h=>AtomES.tr(h),ask=c.querySelector('.ask');
  if(ask&&!ask.querySelector('.esl')){const a=T(p.ask);if(a)ask.insertAdjacentHTML('beforeend',esBlock(`<span>${a}</span>${speechOK?`<button type="button" class="esay" data-act="esay" aria-label="Escuchar en español">${ICON.soundOn}</button>`:''}`))}
  if(p.type==='choice')c.querySelectorAll('.choice[data-choice]').forEach(x=>{if(x.classList.contains('stepch')||x.querySelector('.esl'))return;const v=p.choices[+x.dataset.choice],h=v!=null&&T(v);if(h)x.insertAdjacentHTML('beforeend',`<span class="esl esc" lang="es">${h}</span>`)});
  const li=(x,h)=>{if(x.querySelector('.esl'))return;const a=T(h||x.innerHTML);if(a)x.insertAdjacentHTML('beforeend',`<span class="esl esi" lang="es">${a}</span>`)};
  c.querySelectorAll('.stepch>span:last-child,.fixsteps li>span:last-child').forEach(x=>li(x));
  const fb=document.getElementById('fb');if(!fb)return;
  const h=fb.querySelector('.fb.hint');if(h&&!h.querySelector('.esl')){const a=T(p.hint);if(a){const s1=h.querySelector('.step1');(s1||h).insertAdjacentHTML(s1?'beforebegin':'beforeend',esBlock('<b>Pista:</b> '+a))}}
  const f=fb.querySelector('.fb.good,.fb.bad');
  if(f&&!f.querySelector('.esl')&&st.mode!=='test'&&st.mode!=='placement'){const good=f.classList.contains('good'),x=T(p.show==null?'':String(p.show))||p.show;let l=good?'¡Correcto!':st.done?`La respuesta es ${x}. Así se hace:`:'Casi. Inténtalo otra vez.';
    if(!good&&st.done&&p.fix){const w=T(p.steps[0]);if(w)l+=' '+w}const at=f.querySelector('.steps,.work');at?at.insertAdjacentHTML('beforebegin',esBlock(l)):f.insertAdjacentHTML('beforeend',esBlock(l))}
  fb.querySelectorAll('.fb li').forEach(x=>li(x));c.querySelectorAll('.why>span:last-child').forEach(x=>li(x));
}
/* keep a period or comma on the same line as the tappable word before it */
function gwTail(){app.querySelectorAll('.ask .gw').forEach(g=>{const t=g.nextSibling;if(!t||t.nodeType!==3||g.parentNode.className==='gwt')return;const m=t.data.match(/^[.,;:?!)]+/);if(!m)return;const w=document.createElement('span');w.className='gwt';g.before(w);w.append(g,m[0]);t.data=t.data.slice(m[0].length)})}
(function(){const d0=decorate;decorate=function(){d0.apply(this,arguments);try{gwTail();esPaint()}catch(e){}};
  const f0=feedback;feedback=function(){f0.apply(this,arguments);try{esPaint()}catch(e){}}})();
app.addEventListener('click',e=>{
  const b=e.target.closest('[data-act="esq"],[data-act="esay"]');if(!b)return;e.stopPropagation();e.preventDefault();
  if(b.dataset.act==='esay'){const t=b.closest('.esl').querySelector('span').textContent;try{speechSynthesis.cancel();const u=new SpeechSynthesisUtterance(t.replace(/[−–](?=\d)/g,' menos ').replace(/=/g,' igual a ').replace(/\//g,' sobre '));u.lang='es-MX';u.rate=PREF('slow',false)?.75:.92;const v=speechSynthesis.getVoices().find(v=>/^es[-_](MX|US|419)/i.test(v.lang))||speechSynthesis.getVoices().find(v=>/^es/i.test(v.lang));if(v)u.voice=v;speechSynthesis.speak(u)}catch(x){}return}
  S.pref.esq=!esWant();save();esPaint()},true);
(function(){const i=TOOLS.findIndex(t=>t[0]==='es');TOOLS.splice(i+1,0,['esq','Problems in Spanish','Shows every problem, hint and answer in English and Spanish.',false])})();
/* the read-aloud button reads the English only */
(function(){const m0=mathSpeech;mathSpeech=function(el){const c=el.cloneNode(true);c.querySelectorAll('.esl,.esbtn').forEach(x=>x.remove());return m0(c)}})();
if(esWant())setTimeout(()=>esGet().catch(()=>{}),1200);

/* ---------- 2. Spring Review ----------
   Each school day has one main unit. Units the class has already been taught come around again and again.
   10 questions: 4 from today's unit, 3 from the student's weak spots, 3 from everything else. */
const SPR={start:'2027-03-01',end:'2027-04-23',n:10,order:[4,1,5,3,6,2,8,9,7,7.5,10],off:['2027-03-08','2027-04-12']};
const sprOn=()=>{if(S.teacher&&S.sprDemo)return true;const n=Date.now();return n>=parseD(SPR.start).getTime()&&n<=parseD(SPR.end,true).getTime()};
const sprKey=d=>`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
function sprDays(){ // [{k,unit}] for every school day of the review
  const out=[],d=parseD(SPR.start),end=parseD(SPR.end,true);let last=0,seen={};
  while(d<=end){const k=sprKey(d);
    if(d.getDay()%6&&!SPR.off.includes(k)&&!BREAKS.some(([a,b])=>k>=a&&k<=b)){
      const t=PACING.filter(p=>p.start<=k).map(p=>p.unit),av=SPR.order.filter(n=>t.includes(n)||n===7.5&&t.includes(7));
      let u=av.slice().sort((a,b)=>(seen[a]||0)-(seen[b]||0)||SPR.order.indexOf(a)-SPR.order.indexOf(b)).filter(n=>n!==last)[0]||av[0];
      /* units that are only a small part of the year come around half as often */
      seen[u]=(seen[u]||0)+(UNITS.find(x=>x.n===u).topics.every(([id])=>SUPPORTING.has(id))?2:1);last=u;out.push({k,unit:u})}
    d.setDate(d.getDate()+1)}
  return out}
function sprToday(){const D=sprDays(),k=sprKey(new Date());let i=D.findIndex(x=>x.k>=k);if(k<SPR.start)i=0;else if(i<0)i=D.length-1;return {i,n:D.length,unit:D[i].unit,k:D[i].k}}
const sprS=()=>S.spr||(S.spr={days:{},t:{}});
const sprUOf=id=>{const u=UNITS.find(u=>u.topics.some(t=>t[0]===id));return u?u.n:0};
const sprCore=u=>{const a=u.topics.map(t=>t[0]),b=a.filter(id=>!SUPPORTING.has(id));return b.length?b:a};
function sprTaught(){const k=sprToday().k;return UNITS.filter(u=>PACING.some(p=>p.unit===u.n&&p.start<=k)||u.n===7.5)}
/* how a topic is going, 0 to 1. Review answers count first, then regular practice. */
function sprScore(id){const a=(sprS().t[id]||[]).slice(-4),r=((S.topics[id]||{}).recent||[]).slice(-4),x=a.length>=2?a:a.concat(r).slice(0,4);return x.length?x.filter(Boolean).length/x.length:null}
function sprPick(){
  const td=sprToday(),tu=sprTaught(),focus=shuffle(sprCore(UNITS.find(u=>u.n===td.unit))),all=tu.flatMap(sprCore),q=[];
  const add=(l,n)=>{for(const id of l){if(n<=0)break;if(!q.includes(id)){q.push(id);n--}}return n};
  let left=add(focus,4);while(left-->0)q.push(pick(focus));
  add(shuffle(all).filter(id=>{const s=sprScore(id);return s!=null&&s<.75}).sort((a,b)=>sprScore(a)-sprScore(b)),3);
  const s=sprS();add(shuffle(all).sort((a,b)=>((s.t[a]||[]).length)-((s.t[b]||[]).length)),SPR.n-q.length);
  while(q.length<SPR.n)q.push(pick(all));return shuffle(q.slice(0,SPR.n))}
function sprUnits(){return sprTaught().map(u=>{const c=sprCore(u),v=c.map(sprScore),known=v.filter(x=>x!=null),pct=Math.round(100*v.reduce((a,x)=>a+(x||0),0)/c.length);return {u,pct,st:!known.length?0:pct>=75&&known.length>=c.length*.6?2:1}})}
function sprMap(){
  st.screen='sprmap';const U=sprUnits(),td=sprToday(),n=U.filter(x=>x.st===2).length,done=Object.keys(sprS().days).length;
  app.innerHTML=`${ahead('Spring Review')}<div class="card sprhero"><span class="clab">DAY ${td.i+1} OF ${td.n}</span><b>${n} of ${U.length} units ready</b>${pbar(100*n/U.length,'var(--good)')}<span class="fine">${done} review${done===1?'':'s'} done. A unit is ready when you get most of its questions right.</span></div>
    <div class="card list rvl">${U.map(({u,pct,st:s})=>`<div class="rvr${s===2?' ok':''}"><i>${s===2?AI.check:s?AI.redo:''}</i><span><b>${u.name}</b><small>${['Not started','Getting there','Ready'][s]}${s?' · '+pct+'%':''}${u.n===td.unit?' · Today':''}</small></span>${s!==2?`<button class="btn ghost small" data-act="spru" data-u="${u.n}">Review</button>`:''}</div>`).join('')}</div>
    <div class="actions"><button class="btn" data-act="review">${sprS().days[today()]?'Do 10 more':"Start today's 10"}</button><button class="btn ghost" data-tab-go="home">Home</button></div>`;window.scrollTo(0,0)}
function sprStart(q){clearInterval(st.timer);st.mode='mist';st.screen='practice';st.mq={q,i:0,fixed:0,rv:true,spr:true,res:[]};st.sess={c:0,t:0,streak:0,rp:0};newProblem();window.scrollTo(0,0)}
(function(){
  const s0=startReview;startReview=function(){return sprOn()?sprStart(sprPick()):s0.apply(this,arguments)};
  /* review can reach a unit before a student opens it. Those answers count for the review only. */
  const r0=record;record=function(id,ok){if(st.mq&&st.mq.spr&&st.mode==='mist'){const t=sprS().t;(t[id]=t[id]||[]).push(!!ok);if(t[id].length>6)t[id].shift();if(!unitOpen(sprUOf(id)))return}return r0.apply(this,arguments)};
  const m0=mistDone;mistDone=function(){const sp=st.mq&&st.mq.spr;if(sp){sprS().days[today()]=1;}
    m0.apply(this,arguments);if(!sp)return;const h=app.querySelector('.ahead h1,.ah1');if(h)h.textContent='Spring Review';
    const b=app.querySelector('.actions [data-act="review"]');if(b){b.textContent='Do 10 more';b.insertAdjacentHTML('beforebegin','<button class="btn" data-act="sprmap">See my map</button>');b.classList.add('ghost')}
    if(sprUnits().every(x=>x.st===2)&&!sprS().all){sprS().all=1;save();celebrate();toast('Every unit is ready','up')}};
  const p0=practice;practice=function(){p0.apply(this,arguments);if(st.mode==='mist'&&st.mq&&st.mq.spr){const e=app.querySelector('.eyebrow');if(e)e.textContent=`Spring Review · ${st.mq.i+1} of ${st.mq.q.length}`}};
  const h0=home;home=function(){h0.apply(this,arguments);try{if(!sprOn())return;const td=sprToday(),u=UNITS.find(x=>x.n===td.unit),done=!!sprS().days[today()],old=app.querySelector('.card.list [data-act="review"]'),w=app.querySelector('.card.list [data-act="warm"]');
    const row=rowBtn({icon:AI.bulb||AI.bolt,t:'Spring Review',s:done?'Done today. See your map.':`10 questions. Today: ${u.name}.`,attr:`data-act="${done?'sprmap':'review'}"`,end:done?`<span class="okc">${AI.check}</span>`:AI.chev});
    if(old)old.outerHTML=row;else if(w)w.insertAdjacentHTML('afterend',row)}catch(e){}};
  const ts=teacherScreen;teacherScreen=function(){ts.apply(this,arguments);if(!S.teacher)return;const bk=[...app.querySelectorAll('.bk')].find(x=>x.querySelector('.ltag')&&x.querySelector('.ltag').textContent==='Class focus');if(!bk)return;
    const D=sprDays(),wk={};D.forEach(x=>{const d=parseD(x.k),m=new Date(d);m.setDate(d.getDate()-(d.getDay()+6)%7);(wk[sprKey(m)]=wk[sprKey(m)]||[]).push(x)});const f=k=>{const d=parseD(k);return `${d.getMonth()+1}/${d.getDate()}`};
    bk.insertAdjacentHTML('afterend',`<div class="bk"><div class="ltag">Spring Review</div><div class="ts">${f(SPR.start)} to ${f(SPR.end)}. 10 questions a day: 4 from the day's unit, 3 from weak spots, 3 from everything else.</div>
      <div class="sprplan">${Object.keys(wk).map(k=>`<div><b>${f(wk[k][0].k)}</b>${wk[k].map(x=>`<span title="${f(x.k)}">${UNITS.find(u=>u.n===x.unit).name}</span>`).join('')}</div>`).join('')}</div>
      <div class="actions" style="justify-content:flex-start"><button class="btn ghost small" data-act="sprdemo">${S.sprDemo?'Stop preview':'Preview on home'}</button></div></div>`)};
})();
app.addEventListener('click',e=>{const b=e.target.closest('[data-act="sprmap"],[data-act="spru"],[data-act="sprdemo"]');if(!b)return;e.stopPropagation();const a=b.dataset.act;
  if(a==='sprmap')sprMap();else if(a==='spru'){const c=sprCore(UNITS.find(u=>u.n===+b.dataset.u)),q=shuffle(c);while(q.length<8)q.push(pick(c));sprStart(q.slice(0,8))}
  else{S.sprDemo=S.sprDemo?0:1;save();teacherScreen()}},true);
NEWS.length=0;NEWS.push(['Whole problems in Spanish','Tap Español on any problem. Hints and answers too.'],['Smoother and faster','Atom opens quicker and scrolls better, even on slow Wi-Fi.'],['All new season gear','Cat-ear headset, neon mask, blue flame, kraken and more. Already earned one? Yours is upgraded.'],['Easier season pass','Level 100 now takes about 10 minutes of math a day.']);
