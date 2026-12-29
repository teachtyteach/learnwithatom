const NM='Mateo|Sofia|Diego|Valeria|Luis|Camila|Jayden|Aaliyah|Andrés|Ximena|Marcus|Emily|Carlos|Isabella|Nia|Ethan|Lucía|Omar|Jasmine|Adrián';
function esClean(s){let h=String(s);const fr=/<span class="fr"><span>((?:(?!<span).)*?)<\/span><span>((?:(?!<span).)*?)<\/span><\/span>/;for(let i=0;i<8&&fr.test(h);i++)h=h.replace(fr,'$1/$2');
  h=h.replace(/<svg[\s\S]*?<\/svg>/g,'').replace(/<sup>(.*?)<\/sup>/g,(m,a)=>'^{'+a+'}').replace(/<sub>(.*?)<\/sub>/g,'$1').replace(/<br\s*\/?>/g,' ').replace(/<\/(div|p|li)>/g,' ').replace(/<[^>]+>/g,'').replace(/&nbsp;/g,' ').replace(/&amp;/g,'&').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&(rsquo|#39);/g,"'");return h.replace(/\s+/g,' ').trim()}
const A='(?:[−-]?\\$?(?:\\d[\\d,]*(?:\\.\\d+)?|√\\(?\\d+\\)?|∛\\d+)(?:\\^\\{[^}]*\\})?(?:/\\d+)?[°%]?(?:π)?(?:[xy](?![a-z]))?(?:\\^\\{[^}]*\\})?|[−-]?[xykbmhr](?![A-Za-zÀ-ÿ\'’])(?:\\^\\{[^}]*\\})?|π)';
const ME=new RegExp('(?<![A-Za-zÀ-ÿ])[(−-]*'+A+'\\)*(?:(?:\\s?[+−=×÷·<>≈≤≥]\\s?|, ?(?=[−\\d(?_])|)[(−]*(?:'+A+'|_+|\\?)\\)*)*','g');
const PT=/(?:(?<![A-Za-z])[A-Z]['′″]*)?\(\s*[−-]?[\dxyabkn.]+(?:\s*[+−·]\s*[\dxyabk.]+)*\s*,\s*[−-]?[\dxyabkn.]+(?:\s*[+−·]\s*[\dxyabk.]+)*\s*\)/g;
function esNorm(s){const v=[],n=[];let t=s.replace(new RegExp('(?<![A-Za-zÀ-ÿ])('+NM+')(?![A-Za-zÀ-ÿ])','g'),m=>{n.push(m);return '@'});
  const P=[];t=t.replace(PT,m=>{P.push(m);return '¤'});let pi=0;
  t=t.replace(new RegExp('¤|'+ME.source,'g'),m=>{if(m==='¤'){v.push(P[pi++]);return '#'}let z='';if(/[, ]+$/.test(m)){z=m.match(/[, ]+$/)[0];m=m.slice(0,-z.length)}v.push(m);return '#'+z});return {t,v,n}}
function esSplit(s){return s.split(/(?<=[.?!:;])\s+/)}
