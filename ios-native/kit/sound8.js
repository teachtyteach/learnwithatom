/* ======================================================================
   SOUND (Dec 2026)
   One sound at a time: a rank up is not drowned by the badge and the mission that come with it.
   Sound comes back after a phone call or a locked screen. Reading out loud stops when the student moves on.
   Math is read the way a teacher says it: "negative 3", "x squared", "3 over 4", "A prime".
   ====================================================================== */
(()=>{
  if(typeof addEventListener!=='function')return;
  const LV={rank:6,badge:5,mission:4,end:3,good:2,bad:2,tick:1};let now={p:0,t:0,bus:null};
  const wake=()=>{if(actx&&actx.state!=='running'&&actx.state!=='closed')actx.resume().catch(()=>{})};
  ['pointerdown','touchend','keydown'].forEach(e=>addEventListener(e,wake,{capture:true,passive:true}));
  const s0=sfx;sfx=function(k){
    if(!S.sound)return s0.apply(this,arguments);
    const t=performance.now(),p=LV[k]||2;if(t<now.t&&p<=now.p&&!(k==='tick'))return;
    try{actx=actx||new (window.AudioContext||window.webkitAudioContext)();wake();
      if(now.bus&&t<now.t+400){const g=now.bus.gain,c=actx.currentTime;g.cancelScheduledValues(c);g.setValueAtTime(g.value,c);g.linearRampToValueAtTime(.0001,c+.03)}
      const b=actx.createGain();b.connect(actx.destination);window.__sndOut=b;now={p,t:t+(p>4?700:p===4?320:p===1?30:160),bus:b}}catch(e){}
    try{return s0.apply(this,arguments)}finally{window.__sndOut=null}};

  const hush=()=>{try{if(speechOK&&(speechSynthesis.speaking||speechSynthesis.pending))speechSynthesis.cancel()}catch(e){}};
  const stopFirst=f=>function(){hush();return f.apply(this,arguments)};
  newProblem=stopFirst(newProblem);home=stopFirst(home);goTab=stopFirst(goTab);unitScreen=stopFirst(unitScreen);grade=stopFirst(grade);ovHide=stopFirst(ovHide);
  addEventListener('pagehide',hush);document.addEventListener('visibilitychange',()=>{if(document.hidden)hush()});

  const EN={over:' over ',all:', all over ',eq:' equals ',plus:' plus ',minus:' minus ',neg:' negative ',times:' times ',div:' divided by ',root:' square root of ',cube:' cube root of ',pi:' pi ',le:' is less than or equal to ',ge:' is greater than or equal to ',lt:' is less than ',gt:' is greater than ',pct:' percent',deg:' degrees',sq:' squared ',cu:' cubed ',pow:' to the power of ',prime:' prime ',about:' is about ',pm:' plus or minus ',to:' to ',h:' one half ',t:' one third '},
    ES={over:' sobre ',all:', todo sobre ',eq:' es igual a ',plus:' más ',minus:' menos ',neg:' menos ',times:' por ',div:' entre ',root:' raíz cuadrada de ',cube:' raíz cúbica de ',pi:' pi ',le:' es menor o igual que ',ge:' es mayor o igual que ',lt:' es menor que ',gt:' es mayor que ',pct:' por ciento',deg:' grados',sq:' al cuadrado ',cu:' al cubo ',pow:' a la potencia de ',prime:' prima ',about:' es aproximadamente ',pm:' más o menos ',to:' a ',h:' un medio ',t:' un tercio '};
  mathSpeech=function(el,es){const L=es===true?ES:EN,c=el.cloneNode(true);
    c.querySelectorAll('svg,.listen,.gdef,.wchip,.vis,.msb').forEach(x=>x.remove());
    c.querySelectorAll('sup').forEach(s=>{const v=s.textContent.trim();s.replaceWith(v==='2'?L.sq:v==='3'?L.cu:L.pow+v+' ')});
    for(let i=0;i<4;i++)c.querySelectorAll('.fr').forEach(f=>{if(!f.querySelector('.fr')&&f.children.length>1){const n=f.children[0].textContent;f.replaceWith(' '+n+(/\S\s*[+−–-]\s*\S/.test(n)?L.all:L.over)+f.children[1].textContent+' ')}});
    c.querySelectorAll('p,div,li,tr,br').forEach(x=>x.after(' '));
    return c.textContent.replace(/([\dA-Za-z)²³′]\s*)[−–](?=\s)/g,'$1'+L.minus).replace(/([\d)a-z²³])[−–](?=[\d(a-z])/g,'$1'+L.minus).replace(/[−–]/g,L.neg)
      .replace(/×|·/g,L.times).replace(/÷/g,L.div).replace(/±/g,L.pm).replace(/√/g,L.root).replace(/∛/g,L.cube).replace(/π/g,L.pi).replace(/½/g,L.h).replace(/⅓/g,L.t).replace(/≤/g,L.le).replace(/≥/g,L.ge).replace(/≈/g,L.about).replace(/→/g,L.to).replace(/=/g,L.eq).replace(/</g,L.lt).replace(/>/g,L.gt)
      .replace(/%/g,L.pct).replace(/°/g,L.deg).replace(/²/g,L.sq).replace(/³/g,L.cu).replace(/[′']{1}(?![a-z])/g,L.prime).replace(/(\d)\s*\/\s*(\d)/g,'$1'+L.over+'$2').replace(/\s\+\s|\+/g,L.plus).replace(/\s+([.,?!:;)])/g,'$1').replace(/\s+/g,' ').trim()};
  speakText=function(){if(!speechOK)return;if(speechSynthesis.speaking){speechSynthesis.cancel();return}
    const card=document.querySelector('.qcard')||document.querySelector('.card');if(!card)return;const end=t=>/[.?!:]$/.test(t)?t:t+'.',P=[];
    card.querySelectorAll('.ask,.eq').forEach(e=>P.push(end(mathSpeech(e))));
    const C=[...card.querySelectorAll('.choice')];if(C.length&&!st.done)P.push('The choices are:',...C.map(c=>end(mathSpeech(c))));
    const fb=card.querySelector('#fb');if(fb&&fb.textContent.trim())P.push(mathSpeech(fb));speakRaw(P.join(' '))};
})();
/*END-SOUND8*/
