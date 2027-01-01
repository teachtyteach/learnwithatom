import json,re
T={}
for f in('es_a.txt','es_b.txt','es_c.txt','es_d.txt','es_e.txt','es_f.txt','es_g1.txt','es_g2.txt','es_h.txt'):
    import os
    if not os.path.exists(f): continue
    for l in open(f,encoding='utf-8'):
        l=l.rstrip('\n')
        if '=>' in l:
            a,b=l.split('=>',1); T[a]=b
js=open('norm.js',encoding='utf-8').read()+open('es_rx.js',encoding='utf-8').read()+open('es_rx2.js',encoding='utf-8').read()+open('es_rx3.js',encoding='utf-8').read()+open('es_rx4.js',encoding='utf-8').read()+open('es_rx5.js',encoding='utf-8').read()
out='''/* Atom Math in Spanish. Loaded only when a student turns on Spanish.
   Each sentence has its numbers and names taken out (# and @), is looked up here, and gets them put back.
   A sentence that is not in the list stays in English, so nothing is ever half translated or made up. */
(function(){
'''+js+'''
const ES_T='''+json.dumps(T,ensure_ascii=False,separators=(',',':'))+''';
const word=s=>/[A-Za-zÀ-ÿ]{2}/.test(s.replace(/@|(?<![A-Za-z])(cm|mm|in|ft|km|kg|vs|EF|DE|AB|BC)(?![A-Za-z])/g,'').replace(/\\^\\{[^}]*\\}/g,''));
const esc2=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/\\^\\{([^}]*)\\}/g,'<sup>$1</sup>');
function one(s){
  if(/;$/.test(s)){const z=one(s.slice(0,-1));return z==null?null:z+';'}
  const q=esNorm(s);if(!word(q.t))return s;let r=ES_T[q.t];
  if(r==null)for(const [re,f] of ES_RX){const m=q.t.match(re);if(m){r=f(m);if(r!=null)break}}
  if(r==null&&!/[.?!:]$/.test(s)){const z=one(s+'.');return z==null?null:z.replace(/\\.$/,'')}
  if(r==null)return null;let i=0,k=0,last='';
  r=r.replace(/#(\\d?)|@(\\d?)/g,(m,a,b)=>m[0]==='#'?(a?q.v[a-1]:(i<q.v.length?q.v[i++]:'')):(b?q.n[b-1]:q.n[k++]));
  return r}
/* English html in, Spanish html out (null if it has no words or we do not know it) */
function tr(html,miss){const c=esClean(html);if(!c||!word(esNorm(c).t))return null;let any=false,ok=true;
  const out=esSplit(c).map(s=>{const r=one(s);if(r==null){ok=false;if(miss)miss.push(esNorm(s).t);return s}if(r!==s)any=true;return r}).join(' ');
  return ok&&any?esc2(out):null}
window.AtomES={tr,one,clean:esClean};
})();
'''
open('/home/claude/learnwithatom/math/spanish.js','w',encoding='utf-8').write(out); print(len(T),len(out)//1024,'KB')
