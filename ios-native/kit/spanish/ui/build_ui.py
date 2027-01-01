import json,re,os
T={}
here=os.path.dirname(os.path.abspath(__file__))
def norm(s): return re.sub(r'\s+',' ',s.replace('’',"'")).strip()
for f in ('n','a','b','c','d','l'):
    p=f'{here}/{f}.txt'
    if not os.path.exists(p): continue
    for l in open(p,encoding='utf-8'):
        l=l.rstrip('\n')
        if '=>' in l:
            a,b=l.replace(' ==>',' =\x00=>',1).split('=>',1); a=norm(a.replace('\x00',''))
            if f=='n' and a in T: continue
            T[a]=b
js=r'''/* Atom in Spanish: every button, menu and message on the home page, in Math and in Reading. The iPhone app uses the same list.
   Numbers are # and come back in order (#1, #2 pick one). {a} is another phrase from this list. {x} is anything, like a name.
   A phrase that is not in the list stays in English. The sentences of the math problems are in math/spanish.js. */
var AtomUI=(function(){
  'use strict';
  var T='''+json.dumps(T,ensure_ascii=False,separators=(',',':'))+r''';
  var RK={Copper:'Cobre',Bronze:'Bronce',Silver:'Plata',Gold:'Oro',Platinum:'Platino',Emerald:'Esmeralda',Diamond:'Diamante',Champion:'Campeón',Master:'Maestro'};
  var NUM=/\d[\d,.]*\d|\d/g,P=null,memo={},miss={},out={};
  function pats(){P=Object.keys(T).filter(function(k){return k.indexOf('{')>=0}).map(function(k){var n=[],r=k.replace(/[.*+?^$()|[\]\\]/g,'\\$&').replace(/\{(\w)\}/g,function(m,c){n.push(c);return '(.+?)'});return{r:new RegExp('^'+r+'$'),n:n,t:T[k],w:k.replace(/\{\w\}/g,'').length}}).sort(function(a,b){return b.w-a.w})}
  function fill(t,v){var i=0;return t.replace(/#(\d?)/g,function(m,d){return d?v[d-1]:i<v.length?v[i++]:''})}
  /* a plain English phrase, not a name or a title: then the whole sentence stays in English, never half and half */
  function half(t){if(!/ /.test(t)||/^[\d.,]+ \S+$/.test(t))return false;return t.split(/\s+/).some(function(w){return /^[a-z]{3,}/.test(w)&&!/^(the|and|for|with|from|ene|feb|mar|abr|may|jun|jul|ago|sep|oct|nov|dic)\b/.test(w)&&!/[áéíóúñ]/.test(w)&&!out[t]})}
  function core(s,d){
    if(!/[A-Za-z]/.test(s))return s;var q=T[s];if(q!=null&&q.indexOf('{')<0&&s.indexOf('#')<0)return q;
    var m=/^(Copper|Bronze|Silver|Gold|Platinum|Emerald|Diamond|Champion) (I|II|III|IV|V)$/.exec(s);if(m)return RK[m[1]]+' '+m[2];if(RK[s]&&q==null)return RK[s];m=/^Champion (\d+)$/.exec(s);if(m)return RK.Champion+' '+m[1];
    m=/^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) (\d+)[–-](\d+)$/.exec(s);if(m)return m[2]+'–'+m[3]+' '+['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic']['JanFebMarAprMayJunJulAugSepOctNovDec'.indexOf(m[1])/3];
    if(/^(\d+ )?(de )?(ene|feb|mar|abr|may|jun|jul|ago|sep|oct|nov|dic)[a-z]*\.?( \d+| de \d+)?$/.test(s))return s;
    m=/^(Jan|Feb|Mar|Apr|May|June?|July?|Aug|Sept?|Oct|Nov|Dec|January|February|March|April|August|September|October|November|December)\.? (\d+)$/.exec(s);if(m){var ML=['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'],mi='JanFebMarAprMayJunJulAugSepOctNovDec'.indexOf(m[1].slice(0,3))/3,mn=m[1].length>4||m[1]==='May'&&+m[2]>31?ML[mi]:ML[mi].slice(0,3);return +m[2]>31?mn+' '+m[2]:m[2]+' '+mn}
    m=/^New unlocks: (.+)$/.exec(s);if(m)return 'Nuevo: '+m[1].split(', ').map(function(x){var z=core(x,d+1);return z==null?x:z}).join(', ');
    var v=s.match(NUM)||[],n=s.replace(NUM,'#');q=T[n];if(q!=null&&q.indexOf('{')<0)return fill(q,v);
    if(d>6)return null;if(!P)pats();
    for(var i=0;i<P.length;i++){var p=P[i];if(!(m=p.r.exec(n)))continue;
      /* give each piece its own numbers back */
      var ok=true,o={},vi=0,own=[],all=n,pos=0;var parts=[],rest=p.t;
      var src=s,re=new RegExp(p.r.source.replace(/#/g,'(?:\\d[\\d,.]*\\d|\\d)'));var mm=re.exec(src);if(!mm)continue;
      var tn=src;for(var j=0;j<p.n.length;j++){var c=p.n[j],raw=mm[j+1],z=core(raw,d+1);if(z==null){if(/[ab]/.test(c)||half(raw)&&!/["“]\{/.test(p.t)){ok=false;break}z=raw}o[c]=z}
      if(!ok)continue;
      /* the numbers outside the pieces, in order */
      var g=p.r.source.replace(/\(\.\+\?\)/g,'(?:.+?)').replace(/#/g,'(\\d[\\d,.]*\\d|\\d)');var gm=new RegExp(g).exec(src);own=gm?gm.slice(1):[];
      return fill(rest,own).replace(/\{(\w)\}/g,function(x,c){return o[c]})}
    var e=/^(.*?)([.:!?…]|›|→|\s→|\s›)$/.exec(s);if(e&&T[e[1].replace(NUM,'#')]!=null&&e[1].replace(NUM,'#').indexOf('{')<0){var w=core(e[1],d+1);if(w!=null)return w+e[2]}
    if(s.indexOf(' · ')>0){var any=false,a=s.split(' · ').map(function(x){var z=core(x,d+1);if(z!=null&&z!==x)any=true;return z==null?x:z});if(any)return a.join(' · ')}
    var L=s.split(/(?<=[.!?])\s+/);if(L.length>1){var R=[],i2=0,good=true;while(i2<L.length){var hit=null,j2=L.length;if(i2===0)j2--;for(;j2>i2;j2--){hit=core(L.slice(i2,j2).join(' '),5);if(hit==null&&j2-i2===1)hit=out[L[i2]]?L[i2]:core(L[i2],d+1);if(hit!=null)break}if(hit==null){good=false;break}R.push(hit);i2=j2}if(good)return R.join(' ')}
    if(/^[A-Z][A-Z !']+$/.test(s)&&s.length>3){var low=s[0]+s.slice(1).toLowerCase(),lw=core(low,d+1);if(lw!=null)return lw.toUpperCase()}
    return null}
  /* 1 correctas -> 1 correcta */
  var ONE={veces:'vez',niveles:'nivel',misiones:'misión',lecciones:'lección',artículos:'artículo',meses:'mes',jugadores:'jugador',errores:'error'},PL='correctas|palabras|d[ií]as|minutos|preguntas|temas|libros|p[aá]ginas|puntos|problemas|semanas|cap[ií]tulos|respuestas|intentos|premios|insignias|estrellas|horas|cuentos|unidades|partes|vidas|fichas|rondas|segundos|lugares|art[ií]culos|veces|niveles|misiones|lecciones|meses|errores|juegos|motores|cajas|protectores|seguidas|min|h';
  var R1=new RegExp('(^|[^\\d.,/:−-])([Qq]uedan |[Ff]altan |[Uu]nos |[Uu]nas )?1 ('+PL+')(?![a-záéíóúñ])( (?:correctas|seguid[oa]s|list[oa]s|nuev[oa]s|terminad[oa]s|dominad[oa]s|distint[oa]s|fallad[oa]s|difíciles|fáciles|gratis))?','g');
  function sing(w){return ONE[w]||(w==='unidades'?'unidad':w==='lugares'?'lugar':w==='motores'?'motor':w==='protectores'?'protector':w.replace(/s$/,''))}
  function single(r){return r.indexOf('1 ')<0?r:r.replace(R1,function(m,a,v,w,x){return a+(v?/^.nos|^.nas/.test(v)?'':v.replace('n ',' '):'')+'1 '+sing(w)+(x?/gratis/.test(x)?x:x.replace(/iles$/,'il').replace(/s$/,''):'')})}
  /* English in, Spanish out. The same text comes back when it is not in the list */
  function ui(s){if(s==null)return s;s=String(s);if(Object.prototype.hasOwnProperty.call(memo,s))return memo[s];var k=s.replace(/’/g,"'").replace(/\s+/g,' ').trim(),r=null;if(k&&/[A-Za-z]/.test(k)&&k.length<700){try{r=core(k,0)}catch(e){r=null}}
    if(r==null&&k&&typeof AtomES!=='undefined'&&/[A-Za-z]{3}/.test(k)){try{r=AtomES.tr(k.replace(/&/g,'&amp;').replace(/</g,'&lt;'));if(r!=null)r=r.replace(/<[^>]+>/g,'').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&amp;/g,'&')}catch(e){}}
    if(r!=null)r=single(r);if(r==null){if(k&&!out[k])miss[k.replace(NUM,'#')]=1;r=s}else r=(/^\s/.test(s)?' ':'')+r+(/\s$/.test(s)?' ':'');out[r.trim()]=1;memo[s]=r;return r}
  function has(s){return ui(s)!==s}
  /* dates in Spanish: "3 ene" */
  function dates(){var P=Date.prototype,f=P.toLocaleDateString;if(f.es)return;P.toLocaleDateString=function(l,o){return f.call(this,!l||l==='en-US'?'es-MX':l,o)};P.toLocaleDateString.es=1}
  return {ui:ui,has:has,T:T,miss:miss,dates:dates};
})();
try{globalThis.AtomUI=AtomUI}catch(e){}
/* ---------- on the website: the page turns Spanish as it is drawn ---------- */
if(typeof document!=='undefined'&&document.documentElement&&typeof MutationObserver==='function')(function(){
  'use strict';var on=false;try{on=localStorage.getItem('atom:lang')==='es'}catch(e){}if(!on)return;
  document.documentElement.lang='es';AtomUI.dates();
  /* small buttons get a shorter word */
  var SH={'Practice test':'Examen','All rewards':'Premios','Mix them':'Mezclar','Unit test':'Examen',Boosters:'Motores'};
  var BK='#ctx,#stage,#tvBody,#preview,#srList,#printArea,.stage,#agDefs,#defBody,#lapse';
  var SKIP='script,style,textarea,.ask,.eq,.choice,.vis,.lsteps,.work,.mvs,.mvt,.es,[lang=es]:not(html),[lang=en]:not(html),[data-noes],#calc .cs,.steps,.hintbox,.fb,#word,#stage,.gdef,.gw,.pvst,.pctx,.bt,.bttl,'+BK,AT=['aria-label','placeholder','title'],mine=new WeakMap();
  function one(n){var v=n.nodeValue;if(!v||!/[A-Za-z]/.test(v))return;if(mine.get(n)===v)return;var p=n.parentElement;if(!p||p.closest(SKIP))return;var z=SH[v.trim()]&&p.closest('.wpill,.wtest,.wseg')?SH[v.trim()]:AtomUI.ui(v);if(z!==v){mine.set(n,z);n.nodeValue=z}}
  function attrs(e){for(var i=0;i<AT.length;i++){var v=e.getAttribute&&e.getAttribute(AT[i]);if(v){var z=AtomUI.ui(v);if(z!==v)e.setAttribute(AT[i],z)}}}
  function walk(n){if(n.nodeType===3){one(n);return}if(n.nodeType!==1||n.matches('script,style,textarea,.mvs,.vis,'+BK))return;attrs(n);for(var c=n.firstChild;c;c=c.nextSibling)walk(c)}
  var o=new MutationObserver(function(L){for(var i=0;i<L.length;i++){var m=L[i],te=m.target.nodeType===1?m.target:m.target.parentElement;if(!te||te.closest(BK))continue;if(m.type==='characterData')one(m.target);else if(m.type==='attributes')attrs(m.target);else for(var j=0;j<m.addedNodes.length;j++)walk(m.addedNodes[j])}});
  AtomUI.now=function(e){try{walk(e)}catch(x){}};
  function go(){walk(document.body);o.observe(document.body,{subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:AT})}
  if(document.body)go();else document.addEventListener('DOMContentLoaded',go);
})();
'''
out='/home/claude/learnwithatom/es.js'
open(out,'w',encoding='utf-8').write(js); print(len(T),len(js)//1024,'KB')
