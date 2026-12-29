from playwright.sync_api import sync_playwright
import random
with sync_playwright() as p:
    b=p.chromium.launch(); g=b.new_context(service_workers='block').new_page(); g.goto('http://localhost:8202/math/'); g.wait_for_timeout(1200)
    g.add_script_tag(url='http://localhost:8202/math/spanish.js?z=1'); g.wait_for_timeout(300)
    r=g.evaluate("""()=>{const o=[],seen={};for(const u of UNITS)for(const [id] of u.topics)for(let i=0;i<120;i++){st.mode=null;st.p=null;const p=i%6===0&&S8.MS[id]?S8.MS[id]():gen(id);if(!p)continue;[p.ask,p.hint,...(p.steps||[]),...(p.choices||[]),p.show,...Object.values(p.whys||{})].forEach(h=>{if(h==null)return;const e=AtomES.tr(String(h));if(!e)return;const c=AtomES.clean(String(h)),k=c.replace(/[\\d.,−-]+/g,'#');if(seen[k])return;seen[k]=1;o.push(id+' | '+c+' ⇒ '+AtomES.clean(e))})}return o}""")
    # numbers must match
    import re
    bad=0
    for x in r:
        a,c=x.split(' ⇒ '); a=a.split(' | ',1)[1]
        f=lambda s:sorted(re.findall(r'\d+(?:[.,]\d+)*',s))
        if f(a)!=f(c): bad+=1; print('NUM',x[:200]) if bad<25 else None
    print(len(r),bad); random.seed(5)
    for x in random.sample(r,26): print(x[:260])
    b.close()
