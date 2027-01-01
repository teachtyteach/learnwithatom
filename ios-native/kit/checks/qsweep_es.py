import os
import sys; src=open('/tmp/wd.py').read().split("if __name__")[0]; exec(src)
W,H=map(int,sys.argv[1].split('x')); I=(0,84,20,0) if sys.argv[1] in('466x678','951x669') else None; K=int(sys.argv[2]) if len(sys.argv)>2 else 6
CHK="""()=>{const o=[],W=innerWidth,H=innerHeight,c=app;for(const e of c.querySelectorAll('*')){if(!e.offsetParent&&e.tagName!=='text')continue;const own=[...e.childNodes].some(n=>n.nodeType===3&&n.nodeValue.trim());if(!own)continue;const q=e.getBoundingClientRect();if(!q.width)continue;const t=e.textContent.trim().slice(0,34);
 if(q.right>W+1||q.left<-1)o.push('out '+t);const cs=getComputedStyle(e);if(e.scrollWidth>e.clientWidth+2&&cs.overflowX!=='visible'&&cs.textOverflow==='ellipsis')o.push('cut '+t);
 const p=e.closest('button');if(p&&p!==e){const z=p.getBoundingClientRect();if(q.right>z.right+1||q.bottom>z.bottom+2||q.top<z.top-2)o.push('spill '+t)}if(e.tagName==='BUTTON'&&(e.scrollWidth>e.clientWidth+2))o.push('btn '+t);
 if(e.tagName!=='text'&&parseFloat(cs.fontSize)<11)o.push('tiny '+cs.fontSize+' '+t)}
 const v=c.querySelector('.vis svg');if(v){const q=v.getBoundingClientRect();if(q.height<90&&!/number line/.test(v.getAttribute('aria-label')||''))o.push('small pic '+Math.round(q.width)+'x'+Math.round(q.height))}
 const kp=document.querySelector('#kpad');const kt=kp&&kp.offsetParent!==null&&getComputedStyle(kp).display!=='none'?kp.getBoundingClientRect().top:H;const inp=c.querySelector('.answer');if(inp){const q=inp.getBoundingClientRect();if(q.bottom>kt+2&&document.scrollingElement.scrollHeight<=H+1)o.push('answer under keypad')}
 const sh=document.scrollingElement.scrollHeight-H;if(sh>1)o.push('scroll '+sh);if(document.scrollingElement.scrollWidth>W+1)o.push('SIDE '+(document.scrollingElement.scrollWidth-W));return [...new Set(o)].slice(0,6)}"""
from collections import defaultdict
with sync_playwright() as p:
    b=p.chromium.launch(); c=b.new_context(service_workers='block',viewport={'width':W,'height':H},has_touch=True,is_mobile=W<1000,timezone_id='America/Denver'); g=c.new_page(); g.on('pageerror',lambda e:print('ERR',str(e)[:300]))
    if I: c.new_cdp_session(g).send('Emulation.setSafeAreaInsetsOverride',{'insets':dict(zip(('top','right','bottom','left'),I))})
    g.goto('http://localhost:8202/math/'); g.wait_for_timeout(900); g.evaluate(SEED); g.evaluate("()=>{S.badges=Object.fromEntries(BADGES.map(b=>[b[0],1]));S.tut={};S.pref.lnOff=true;S.teacher=true;localStorage.setItem('atom:lang','es');save()}"); g.reload(); g.wait_for_timeout(2600); g.evaluate("()=>{ov.hidden=true;window.__PT="+os.environ.get('PT','0')+";focusMaybe=()=>null;celebrate=()=>{}}")
    ids=g.evaluate("()=>("+(os.environ.get("SETQ","UNITS"))+").flatMap(u=>u.topics.map(t=>[u.n,t[0]]))"); R=defaultdict(list); n=0
    for u,t in ids:
        for k in range(K+1):
            ask=g.evaluate("([u,t,k])=>{st.unit=u;st.topic=t;st.mode=null;st.screen='practice';st.done=false;st.p=null;if(window.__PT&&P9.PT[t]&&k<3){const L=P9.build(t),p=k===0?L:(L.more[k-1]||L);const g0=gen;gen=()=>p;newProblem();gen=g0}else if(k===0&&S8.MS[t]){let p=null;while(!p)p=S8.MS[t]();const g0=gen;gen=()=>Object.assign(p,{topic:t});newProblem();gen=g0}else newProblem();return st.p.type+': '+st.p.ask.replace(/<[^>]+>/g,'').slice(0,70)}",[u,t,k]); g.wait_for_timeout(110); r=g.evaluate(CHK); n+=1
            for x in r: R[x.split(' ')[0]].append((x,t,ask))
    print('==',W,H,'screens',n)
    for k,L in R.items(): print(k,len(L)); [print('    ',x[0][:60],'|',x[1],'|',x[2]) for x in sorted(L,key=lambda x:-int(x[0].split()[1]) if x[0].startswith('scroll') else 0)[:7]]
    b.close()
