import sys; src=open('/tmp/wd.py').read().split("if __name__")[0]; exec(src)
SZ=[(320,568,None),(360,640,None),(375,667,None),(390,844,None),(430,932,None),(768,1024,None),(1024,768,None),(1366,640,None),(1366,768,None),(1920,1080,None),(844,390,None),(466,678,(0,84,20,0)),(951,669,(0,84,20,0)),(669,951,(84,0,20,0))]
CHK="""()=>{const o=[],W=innerWidth,H=innerHeight,r=app.querySelector('.wown');if(!r)return ['no wown'];const cs=getComputedStyle(R0=document.documentElement);const rr=parseFloat(cs.getPropertyValue('--rr'))||0;
for(const e of r.querySelectorAll('h1,h2,b,span,small,p,em,button')){if(!e.offsetParent||e.closest('.xcard,.wA'))continue;const q=e.getBoundingClientRect();if(!q.width||!e.textContent.trim())continue;const kids=[...e.childNodes].some(n=>n.nodeType===3&&n.nodeValue.trim());if(!kids&&e.tagName!=='BUTTON')continue;
 if(q.right>W-rr+2||q.left<-2||q.bottom>H+2||q.top<-2)o.push('out '+e.tagName+' '+e.textContent.trim().slice(0,24)+' '+[q.left,q.top,q.right,q.bottom].map(Math.round));
 const p=e.closest('button,.wdays,.wmr>div');if(p&&p!==e){const z=p.getBoundingClientRect();if(q.right>z.right+2||q.bottom>z.bottom+2||q.top<z.top-9||q.left<z.left-2)o.push('spill '+e.textContent.trim().slice(0,24)+' in '+(p.className||p.tagName)+' '+Math.round(q.right-z.right)+','+Math.round(q.bottom-z.bottom)+','+Math.round(z.top-q.top))}
 if(e.scrollWidth>e.clientWidth+2&&getComputedStyle(e).textOverflow==='ellipsis')o.push('cut '+e.textContent.trim().slice(0,30))}
const B=[...r.querySelectorAll('button')].filter(e=>e.offsetParent&&!e.closest('.wgrid')&&!e.matches('.wA')).map(e=>[e,e.getBoundingClientRect()]);for(let i=0;i<B.length;i++)for(let j=i+1;j<B.length;j++){const a=B[i][1],b=B[j][1];if(B[i][0].contains(B[j][0]))continue;const x=Math.min(a.right,b.right)-Math.max(a.left,b.left),y=Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top);if(x>3&&y>3)o.push('overlap '+B[i][0].textContent.trim().slice(0,16)+' / '+B[j][0].textContent.trim().slice(0,16)+' '+Math.round(x)+'x'+Math.round(y))}
for(const [e,q] of B)if(q.height<34)o.push('short '+e.textContent.trim().slice(0,20)+' '+Math.round(q.height));const T=document.querySelector('#tabbar'),tq=T.getBoundingClientRect();if(getComputedStyle(T).display!=='none')for(const [e,q] of B){const x=Math.min(q.right,tq.right)-Math.max(q.left,tq.left),y=Math.min(q.bottom,tq.bottom)-Math.max(q.top,tq.top);if(x>3&&y>3&&!e.matches('.wband'))o.push('under tabs '+e.textContent.trim().slice(0,20))}
return o.slice(0,7)}"""
with sync_playwright() as p:
    b=p.chromium.launch()
    for W,H,I in SZ:
        c=b.new_context(service_workers='block',viewport={'width':W,'height':H},has_touch=True,is_mobile=W<1000,timezone_id='America/Denver'); g=c.new_page(); g.on('pageerror',lambda e:print('ERR',str(e)[:300]))
        if I: c.new_cdp_session(g).send('Emulation.setSafeAreaInsetsOverride',{'insets':dict(zip(('top','right','bottom','left'),I))})
        g.goto('http://localhost:8202/math/'); g.wait_for_timeout(900); g.evaluate(SEED); g.evaluate("()=>{S.badges=Object.fromEntries(BADGES.map(b=>[b[0],1]));save()}"); g.reload(); g.wait_for_timeout(2600); g.evaluate("()=>{ov.hidden=true;focusMaybe=()=>null;celebrate=()=>{}}"); print('==',W,H)
        J=[('games',"()=>goTab('play')"),('me',"()=>goTab('stats')"),('locker',"()=>goTab('locker')")]
        for n,t in [(1,'twoStep'),(2,'rotate'),(4,'writeEq'),(6,'elim'),(7.5,'anglePairs'),(9,'hyp')]:
            J.append((f'home{n}',f"()=>{{S.teacher={'true' if n>8 else 'false'};S.last={{unit:{n},topic:'{t}'}};T('{t}').recent=[];goTab('home')}}")); J.append((f'map{n}',"()=>goTab('map')")); J.append((f'unit{n}',f"()=>{{S.teacher={'true' if n>8 else 'false'};st.unit={n};unitScreen()}}"))
        for n,j in J:
            g.evaluate(j); g.wait_for_timeout(160); r=g.evaluate(CHK); d=g.evaluate("()=>[document.scrollingElement.scrollHeight-innerHeight,document.scrollingElement.scrollWidth-innerWidth]")
            if r or max(d)>1: print(n,d if max(d)>1 else '',r)
        c.close()
    b.close()
