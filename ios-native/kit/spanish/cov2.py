import json,sys
from playwright.sync_api import sync_playwright
js=open('/home/claude/learnwithatom/math/spanish.js').read()
with sync_playwright() as p:
    b=p.chromium.launch(); g=b.new_context(service_workers='block').new_page(); g.on('pageerror',lambda e:print('ERR',e)); g.goto('http://localhost:8202/math/'); g.wait_for_timeout(2500)
    g.evaluate("(j)=>{const s=document.createElement('script');s.textContent=j;document.head.append(s)}",js)
    r=g.evaluate("""(N)=>{const miss={},ex={};let tot=0,bad=0;const go=(k,s,id)=>{if(s==null)return;const m=[];AtomES.tr(s,m);tot++;if(m.length)bad++;m.forEach(x=>{const q=k+'|'+id+'|'+x;miss[q]=(miss[q]||0)+1;ex[q]=ex[q]||AtomES.clean(s)})};
     st.mode=null;for(const u of UNITS)for(const [id] of u.topics)for(let i=0;i<N;i++){const p=gen(id);go('a',p.ask,id);go('h',p.hint,id);(p.steps||[]).forEach(h=>go('s',h,id));if(p.type==='choice')p.choices.forEach(c=>go('c',c,id))}
     for(const id in FIXGEN)for(let i=0;i<N;i++){let p;try{p=FIXGEN[id]()}catch(e){continue}if(!p)continue;go('A',p.ask,id);go('H',p.hint,id);go('W',p.steps[0],id);(p.fixRight||[]).forEach(x=>go('L',x,id));[...p.vis.matchAll(/<span class="wst">.*?<\/span><span>([\s\S]*?)<\/span><\/li>/g)].forEach(m=>go('L',m[1],id))}
     return [tot,bad,Object.entries(miss).sort((a,b)=>b[1]-a[1]).map(([k,n])=>[n,k,ex[k]])]}""",int(sys.argv[1]))
print(r[0],r[1],len(r[2])); [print(x) for x in r[2][:int(sys.argv[2])]]
