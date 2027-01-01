/* =====================================================================
   Atom Math upgrade 3, Dec 2026
   Starting check (pretest): about 25 questions on what the class has been taught. It builds each student's path.
   A right answer on a harder skill counts for the easier skills under it. A miss gets one more try with easier numbers.
   ===================================================================== */
const PRE_N=30,PRE_UP={start:'2027-03-29',end:'2027-04-23'};   // most questions in one check · when the spring check is offered
/* what each topic builds on, inside its own unit */
const PRE_ON={twoStep:['oneStep'],distrib:['twoStep'],bothSides:['twoStep'],rational:['twoStep'],numSol:['bothSides'],eqWord:['twoStep'],
  reflect:['translate'],rotate:['reflect'],seqTrans:['rotate'],exterior:['triSum'],triAlg:['triSum'],aaSim:['triSum'],
  slopePts:['slopeTable'],writeEq:['readMB','slopePts'],stdForm:['readMB'],linWord:['readMB'],compareRate:['linTable'],rateInit:['linTable'],
  subst:['checkSol'],elim:['checkSol'],sysNum:['sysGraph'],sysWord:['subst'],lineFit:['assoc'],predict:['lineFit'],interpSlope:['predict'],
  anglePairs:['angleName'],angleAlg:['anglePairs'],quotRule:['prodRule'],powRule:['prodRule'],zeroNeg:['quotRule'],stdToSci:['sciToStd'],sciMult:['stdToSci'],sciCompare:['stdToSci'],
  estRoot:['roots'],ratIrr:['roots'],hyp:['roots'],leg:['hyp'],converse:['hyp'],dist:['hyp'],pythWord:['leg'],cone:['cyl'],sphere:['cyl'],missingDim:['cyl'],volWord:['cone']};
const preUnder=id=>{const o=new Set(),go=x=>(PRE_ON[x]||[]).forEach(y=>{if(!o.has(y)){o.add(y);go(y)}});go(id);return [...o]};
const preOver=id=>Object.keys(PRE_ON).filter(x=>preUnder(x).includes(id));
const preUnits=()=>{const n=new Date(),k=`${n.getFullYear()}-${String(n.getMonth()+1).padStart(2,'0')}-${String(n.getDate()).padStart(2,'0')}`;
  /* finished units only, so nobody is tested on what class is still learning */
  const t=UNITS.filter(u=>{const L=PACING.filter(p=>p.unit===(u.n===7.5?7:u.n));return L.length&&L.every(p=>p.end<k)});return (t.length?t:[UNITS[0]]).map(u=>u.n)};
const preDay=d=>new Date(d.replace(/-/g,'/')).toLocaleDateString('en-US',{month:'short',day:'numeric'});
const preName=id=>UNITS.flatMap(u=>u.topics).find(t=>t[0]===id)[1];
/* st: k = know it, a = almost, s = start here. how: q = asked, i = figured out from another answer, x = ran out of questions, a guess */
function preNext(P){
  for(;P.ui<P.units.length;P.ui++,P.un=0){
    const ids=UNITS.find(u=>u.n===P.units[P.ui]).topics.map(t=>t[0]),open=ids.filter(id=>!P.st[id]);
    const cap=Math.max(3,Math.floor(PRE_N/P.units.length));
    if(open.length&&P.un<cap){
      if(P.again)return P.again;
      const a=((P.ok||0)+1)/(P.n+2);   // doing well: jump to harder skills. struggling: start lower
      const val=id=>{const r=preUnder(id).filter(x=>open.includes(x)).length,w=preOver(id).filter(x=>open.includes(x)).length;return a*r+(1-a)*w};
      return open.slice().sort((a,b)=>val(b)-val(a)||ids.indexOf(a)-ids.indexOf(b))[0]}
    /* out of questions for this unit: go by how the rest of it went */
    const seen=ids.filter(id=>P.st[id]),pts=seen.reduce((s,id)=>s+({k:1,a:.5,s:0})[P.st[id]],0);
    open.forEach(id=>{P.st[id]=topicMastered(id)?'k':seen.length&&pts/seen.length>=.6?'a':'s';P.how[id]='x'});P.again=null}
  return null}
function preMark(P,id,ok,skip){
  const ids=UNITS.find(u=>u.n===P.units[P.ui]).topics.map(t=>t[0]),set=(x,v)=>{if(ids.includes(x)&&!P.st[x]){P.st[x]=v;P.how[x]=x===id?'q':'i'}};
  P.n++;P.un++;const second=P.again===id;P.again=null;
  if(ok){P.ok=(P.ok||0)+1;set(id,second?'a':'k');preUnder(id).forEach(x=>set(x,second?'a':'k'))}
  else if(!skip&&!second)P.again=id;
  else{set(id,'s');preOver(id).forEach(x=>set(x,'s'))}}
function preStart(){if(!S.pre){S.pre={units:preUnits(),ui:0,un:0,n:0,st:{},how:{},again:null,date:today()};save()}
  clearInterval(st.timer);st.mode='pre';st.screen='practice';st.unit=S.pre.units[S.pre.ui];st.sess={c:0,t:0,streak:0,rp:0};preAsk()}
function preAsk(){const P=S.pre,id=preNext(P);if(!id)return preDone();save();
  let p=null,b=null,bs=1e9;for(let i=0;i<(P.again?14:40);i++){const q=gen(id);if(q.fix)continue;if(P.again){const c=complexity(q);if(c<bs){bs=c;b=q}}else{p=q;if(i>10||q.type!=='choice')break}}
  st.p=b||p||gen(id);st.unit=P.units[P.ui];st.topic=id;st.done=false;st.tries=0;st.hintLevel=0;st.t0=Date.now();st.autoSpeak=true;preDraw()}
function preDraw(){const P=S.pre,p=st.p,u=UNITS.find(x=>x.n===st.unit),left=P.units.length-P.ui;
  const cap=Math.max(3,Math.floor(PRE_N/P.units.length)),pct=100*(P.ui+Math.min(.95,P.un/cap))/P.units.length;
  app.innerHTML=`<button class="back" data-act="prequit">← Save and finish later</button><div class="eyebrow">Starting check · ${u.name}</div>
  <div class="progress plbar" aria-hidden="true"><div style="width:${Math.max(3,pct)}%"></div></div>
  <p class="ptext">${P.n?`Question ${P.n+1}. Part ${P.ui+1} of ${P.units.length}.`:'Not graded. It skips what you already know.'}</p>
  <div class="card qcard" id="card"><div class="cardtop"></div><p class="ask">${p.ask}</p>${p.eq?`<div class="eq">${p.eq}</div>`:''}${p.eq2?`<div class="eq">${p.eq2}</div>`:''}${p.vis?`<div class="vis">${p.vis}</div>`:''}
  ${answerHTML(p,false)}<div class="actions" id="actions">${p.type!=='choice'?'<button class="btn" data-act="check">Check</button>':''}<button class="btn ghost" data-act="preskip">I haven't learned this</button></div><div id="fb"></div></div>${foot}`;
  decorate();const i=document.getElementById('a1');if(i&&ov.hidden&&!TOUCH)i.focus({preventScroll:true});window.scrollTo(0,0)}
function preAnswer(btn){const g=grade;let r=null;grade=c=>{r=!!c};try{if(btn){r=st.p.choices[+btn.dataset.choice]===st.p.a}else check()}finally{grade=g}
  if(r==null||st.done)return;st.done=true;preMark(S.pre,st.p.topic,r);save();preAsk()}
function preDone(){const P=S.pre;S.preHist=S.preHist||[];S.preHist.push({date:today(),st:P.st,how:P.how,n:P.n});S.pre=null;st.mode=null;
  if(!S.teacher)for(const id in P.st){const t=T(id);if(topicMastered(id)||t.flag||t.recent.length>=5)continue;
    if(P.st[id]==='k'){t.goal=P.how[id]==='q'?[2,2]:[3,3];t.recent=[]}else if(P.st[id]==='a'){t.goal=[4,5];t.recent=[]}}
  if(S.last&&!S.teacher)S.last=null;save();sfx('rank');preResults()}
/* where to go next: the oldest gaps first, then almost, then the quick checks */
function preNextTopic(){const H=(S.preHist||[]).slice(-1)[0];if(!H)return null;
  for(const k of ['s','a','k'])for(const u of UNITS){if(!unitOpen(u.n))continue;const t=u.topics.find(([id])=>H.st[id]===k&&!topicMastered(id)&&(k!=='s'||(PRE_ON[id]||[]).every(x=>topicMastered(x)||H.st[x]!=='s')));if(t)return {unit:u.n,topic:t[0],nm:t[1],un:u.name}}
  return null}
function preResults(){st.screen='results';const L=S.preHist||[],H=L[L.length-1],O=L.length>1?L[0]:null;if(!H)return home();
  const ids=Object.keys(H.st),c=k=>ids.filter(id=>H.st[id]===k).length,nx=preNextTopic(),B={k:['Know it','done'],a:['Almost','close'],s:['Start here','need']};
  let grow='';if(O){const sure=(x,id)=>x.st[id]&&(x.how||{})[id]!=='x',both=ids.filter(id=>sure(O,id)&&sure(H,id)),n=x=>both.filter(id=>x.st[id]==='k').length;if(both.length)grow=`<div class="card pregrow"><span class="clab">${n(H)>=n(O)?'GROWTH':'TIME FOR A REFRESH'}</span><b>${n(O)} → ${n(H)}</b><span class="fine">Topics you knew on ${preDay(O.date)}, then on ${preDay(H.date)}. Same ${both.length} topics.</span></div>`}
  app.innerHTML=`${ahead('Your path')}<div class="card prehero"><span class="clab">${S.name?hwEsc(S.name).toUpperCase()+' · ':''}${preDay(H.date).toUpperCase()}</span><b>${c('k')>=ids.length*.25?`You already know ${c('k')} of ${ids.length} topics`:'Your path is ready'}</b>
    <div class="prebar" role="img" aria-label="${c('k')} know it, ${c('a')} almost, ${c('s')} start here"><i class="k" style="flex:${c('k')}"></i><i class="a" style="flex:${c('a')}"></i><i class="s" style="flex:${c('s')}"></i></div>
    <span class="fine"><b class="kk">Know it ${c('k')}</b> · 2 or 3 right to finish. <b class="ka">Almost ${c('a')}</b> · 4 of 5 right. <b class="ks">Start here ${c('s')}</b> · begin with the lesson.</span></div>${grow}
  <div class="actions">${nx?`<button class="btn" data-act="prego">Start: ${nx.nm}</button>`:''}<button class="btn ghost" data-tab-go="home">Home</button></div>
  ${UNITS.filter(u=>u.topics.some(([id])=>H.st[id])).map(u=>`<h2 class="sect">${u.name}</h2><div class="card list prel">${u.topics.filter(([id])=>H.st[id]).map(([id,nm])=>{const m=topicMastered(id)&&!S.teacher,[t,k]=m?['Mastered','done']:B[H.st[id]];return `<button class="lrow" data-act="pretopic" data-u="${u.n}" data-id="${id}"><span class="lbody"><b>${nm}</b></span><span class="plres ${k}">${t}</span></button>`}).join('')}</div>`).join('')}`;window.scrollTo(0,0)}
const preWant=()=>{const L=S.preHist||[],n=Date.now();if(S.pre)return 1;if(!L.length)return 2;return n>=parseD(PRE_UP.start).getTime()&&n<=parseD(PRE_UP.end,true).getTime()&&new Date(L[L.length-1].date.replace(/-/g,'/')).getTime()<parseD(PRE_UP.start).getTime()?3:0};
app.addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;const a=b.dataset.act;
  if(st.mode==='pre'&&(a==='check'||b.dataset.choice!=null)){e.stopImmediatePropagation();e.preventDefault();return preAnswer(b.dataset.choice!=null?b:null)}
  if(!/^pre/.test(a||''))return;e.stopImmediatePropagation();
  if(a==='prestart')preStart();else if(a==='preskip'){if(st.done)return;st.done=true;preMark(S.pre,st.p.topic,false,true);save();preAsk()}
  else if(a==='prequit'){save();goTab('home')}else if(a==='preresults')preResults();
  else if(a==='pretopic'||a==='prego'){const n=a==='prego'?preNextTopic():{unit:+b.dataset.u,topic:b.dataset.id};if(!n)return home();st.mode=null;st.unit=n.unit;st.topic=n.topic;S.last={unit:n.unit,topic:n.topic};save();
    const H=(S.preHist||[]).slice(-1)[0];if(H&&H.st[n.topic]==='s'&&!S.lessons[n.topic]&&typeof startLesson==='function')return startLesson(n.topic);
    st.sess={c:0,t:0,streak:0,rp:0};st.screen='practice';newProblem();window.scrollTo(0,0)}
},true);
app.addEventListener('keydown',e=>{if(st.mode!=='pre'||e.key!=='Enter'||!ov.hidden||e.target.closest&&e.target.closest('button'))return;e.stopImmediatePropagation();e.preventDefault();if(st.p.type!=='choice')preAnswer()},true);
(function(){
  const l0=lastTopic;lastTopic=function(){const L=l0.apply(this,arguments);if(S.teacher)return L;const cur=S.last&&S.last.topic;if(cur&&(cur==='mix'||L.topic===cur))return L;return preNextTopic()||L};
  const h0=home;home=function(){if(st.mode==='pre')st.mode=null;h0.apply(this,arguments);try{const w=preWant();if(!w)return;const at=app.querySelector('.actbtn');if(!at)return;
    const t=w===1?['Finish your starting check','Picks up where you stopped.']:w===3?['See how much you grew','Take the starting check again.']:['Find your starting spot','About 25 questions. Not graded. Skips what you know.'];
    at.insertAdjacentHTML('beforebegin',`<button class="card precard" data-act="prestart"><span class="clab">${w===3?'SPRING CHECK':'STARTING CHECK'}</span><b>${t[0]}</b><span class="fine">${t[1]}</span></button>`)}catch(e){}};
  const ts=teacherScreen;teacherScreen=function(){ts.apply(this,arguments);if(!S.teacher)return;const bk=[...app.querySelectorAll('.bk')].find(x=>x.querySelector('.ltag')&&x.querySelector('.ltag').textContent==='Class focus');if(!bk)return;
    bk.insertAdjacentHTML('afterend',`<div class="bk"><div class="ltag">Starting check</div><div class="ts">Covers finished units: ${preUnits().join(', ')}. Offered again ${PRE_UP.start.slice(5).replace('-','/')} to ${PRE_UP.end.slice(5).replace('-','/')}. Trying it here does not change student progress.</div><div class="actions" style="justify-content:flex-start"><button class="btn ghost small" data-act="prestart">Try it</button>${(S.preHist||[]).length?'<button class="btn ghost small" data-act="preresults">See results</button>':''}</div></div>`)};
  if(typeof reportScreen==='function'){const r0=reportScreen;reportScreen=function(){const r=r0.apply(this,arguments);try{const H=(S.preHist||[]).slice(-1)[0];if(H){const n=k=>Object.values(H.st).filter(x=>x===k).length,gap=Object.keys(H.st).filter(id=>H.st[id]==='s').map(preName);const at=app.querySelector('.actions');if(at)at.insertAdjacentHTML('beforebegin',`<div class="card"><b>Starting check · ${preDay(H.date)}</b><p class="ts">Know it ${n('k')} · Almost ${n('a')} · Start here ${n('s')}</p>${gap.length?`<p class="ts">Start here: ${gap.join(', ')}</p>`:''}</div>`)}}catch(e){}return r}}
  const ss=statsScreen;statsScreen=function(){const r=ss.apply(this,arguments);try{if((S.preHist||[]).length)app.insertAdjacentHTML('beforeend',`<div class="actions"><button class="btn ghost" data-act="preresults">See my starting check</button></div>`)}catch(e){}return r};
})();
/* students who failed a unit test before this update get the easier way back too */
if(!S.goal1){UNITS.forEach(u=>u.topics.forEach(([id])=>{const t=T(id);if(t.flag&&!t.goal)t.goal=[4,5]}));S.goal1=1;save()}
NEWS.unshift(['Find your starting spot','A short check skips what you already know and builds your path.'],['Your class unit is always open','Practice what we did today. No locks in the way.'],['Easier comebacks','Missed a topic on a unit test? Get 4 of 5 right to fix it.']);NEWS.length=4;
