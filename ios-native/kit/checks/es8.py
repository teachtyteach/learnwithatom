import sys,json
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(); g=b.new_context(service_workers='block').new_page(); g.on('pageerror',lambda e:print('ERR',str(e)[:300])); g.goto('http://localhost:8202/math/'); g.wait_for_timeout(1200)
    g.add_script_tag(url='http://localhost:8202/math/spanish.js?z=1'); g.wait_for_timeout(300)
    ids=g.evaluate("()=>[FOUND].concat(UNITS).flatMap(u=>u.topics.map(t=>t[0]))"); M={}
    for id in ids:
        r=g.evaluate("""([id,N])=>{const m={},ex={},add=(h,w)=>{if(h==null||h==='')return;const q=[];AtomES.tr(h,q);q.forEach(x=>{m[x]=(m[x]||0)+1;ex[x]=ex[x]||w})};
      for(let i=0;i<N;i++){st.mode=i%3?'test':null;st.p=null;let p;try{p=i%8===0&&S8.MS[id]?S8.MS[id]():gen(id)}catch(e){continue}if(!p)continue;add(p.ask,id+' ask');add(p.hint,id+' hint');(p.steps||[]).forEach(x=>add(x,id+' step'));if(p.choices)p.choices.forEach(x=>add(x,id+' choice'));(p.fixRight||[]).forEach(x=>add(x,id+' fix'));add(p.show==null?'':String(p.show),id+' show');
        if(p.type==='multi'){for(let k=0;k<3;k++)add(S8.why(p,p.choices.map((c,j)=>j).filter(()=>Math.random()<.5)),id+' why')}
        else if(p.type!=='choice'||!p.fix)Object.values(p.whys||{}).forEach(x=>add(x,id+' why'))}
      return Object.keys(m).map(k=>[ex[k],k,m[k]])}""",[id,int(sys.argv[1])])
        for w,k,n in r: M.setdefault(k,[w,0]); M[k][1]+=n
    L=sorted([(v[0],k,v[1]) for k,v in M.items()]); print(len(L)); json.dump(L,open('/tmp/es_miss.json','w'),ensure_ascii=False)
    for x in L: print(x[0]+'|'+x[1])
    b.close()
