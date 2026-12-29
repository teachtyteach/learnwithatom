process.chdir('/home/claude/nat/eng');const {ev,R,c}=require('/home/claude/nat/eng/run.js');R('api.js');
const fs=require('fs');const ids=JSON.parse(ev("JSON.stringify([FOUND].concat(UNITS).flatMap(u=>u.topics.map(t=>[u.n,t[0],t[1]])))"));
c.__N=+process.argv[2]||400;const all=[];ev("st.mode='test'");
for(const [u,id,nm] of ids){const L=JSON.parse(ev(`(function(){var o=[];for(var i=0;i<__N;i++){var p;try{p=gen('${id}')}catch(e){o.push({err:String(e)});continue}
 var q={};for(var k in p)if(typeof p[k]!=='function')q[k]=p[k];o.push(q)}return JSON.stringify(o)})()`));L.forEach(p=>all.push([u,id,nm,p]))}
fs.writeFileSync('/tmp/gen2.json',JSON.stringify(all));
const strip=s=>String(s==null?'':s).replace(/<svg[\s\S]*?<\/svg>/g,'[PIC]').replace(/<[^>]+>/g,' ').replace(/&nbsp;/g,' ').replace(/\s+/g,' ').trim();
const cnt={};const keys={};for(const [u,id,nm,p] of all){Object.keys(p).forEach(k=>keys[k]=(keys[k]||0)+1);const t=id+'|'+p.type+'|'+strip(p.ask).replace(/[−-]?\d[\d,.]*/g,'#').slice(0,120);(cnt[t]=cnt[t]||[]).push(p)}
console.log(JSON.stringify(keys));console.log(Object.keys(cnt).length,'templates');
