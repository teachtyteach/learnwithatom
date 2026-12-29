import sys,random; src=open('/tmp/wd.py').read().split("if __name__")[0]; exec(src)
W,H,U,N,sd=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3],int(sys.argv[4]),int(sys.argv[5]); random.seed(sd)
with sync_playwright() as p:
    b=p.chromium.launch(); c=b.new_context(service_workers='block',viewport={'width':W,'height':H},has_touch=True,is_mobile=W<1000,timezone_id='America/Denver'); g=c.new_page(); E={}
    last=['']
    g.on('pageerror',lambda e:(E.setdefault(str(e)[:200],[]).append(last[0])))
    g.on('dialog',lambda d:d.dismiss()); g.on('popup',lambda q:q.close())
    if U=='/read/': g.goto('http://localhost:8202/read/'); g.wait_for_timeout(3500); g.evaluate("()=>document.querySelectorAll('dialog[open]').forEach(d=>d.close())"); g.set_input_files('#file','/tmp/epub/made.epub'); g.wait_for_timeout(3000)
    else: g.goto('http://localhost:8202'+U); g.wait_for_timeout(900); g.evaluate(SEED); g.evaluate("t=>{S.teacher=t;save()}",sd%2==0); g.reload(); g.wait_for_timeout(2500)
    bad={}
    for i in range(N):
        r=g.evaluate("""()=>{const D=[...document.querySelectorAll('dialog[open]')].pop(),O=document.getElementById('overlay'),root=D||(O&&!O.hidden?O:document);const L=[...root.querySelectorAll('button,[role=button],.choice,summary,label.setrow')].filter(e=>e.checkVisibility({opacityProperty:true,visibilityProperty:true})&&!e.disabled&&!/reset|erase|delete|remove|sign out|start over/i.test(e.textContent+(e.getAttribute('aria-label')||''))).map(e=>[e,e.getBoundingClientRect()]).filter(([e,q])=>q.width&&q.top<innerHeight&&q.bottom>0&&q.left<innerWidth&&q.right>0);if(!L.length)return null;const [e,q]=L[Math.random()*L.length|0];const a=document.getElementById('a1');if(a&&!a.disabled&&Math.random()<.5){a.value=String(Math.random()<.5?[].concat(st.p&&st.p.a)[0]:(Math.random()*20|0));const b2=document.getElementById('a2');if(b2)b2.value=String([].concat(st.p.a)[1]??3)}const t=(e.textContent.trim()||e.getAttribute('aria-label')||e.className).slice(0,30);e.click();return t}""")
        last[0]=str(r); g.wait_for_timeout(90)
        if r is None: g.keyboard.press('Escape'); g.wait_for_timeout(200)
        s=g.evaluate("()=>{const a=document.querySelector('#app')||document.body;return [location.pathname,document.scrollingElement.scrollWidth-innerWidth,(a.innerText.match(/undefined|NaN|\\[object|Infinity/)||[])[0]||'']}")
        if s[0]!=U: g.goto('http://localhost:8202'+U); g.wait_for_timeout(1500); continue
        if s[1]>1: bad.setdefault('wide '+str(s[1]),[]).append(last[0])
        if s[2]: bad.setdefault('text '+s[2]+' '+g.evaluate("()=>{const t=(document.querySelector('#app')||document.body).innerText,i=t.search(/undefined|NaN|\\[object|Infinity/);return t.slice(Math.max(0,i-60),i+40).replace(/\\n/g,'/')}"),[]).append(last[0])
    print(W,U,sd,'errors',{k:v[:3]+[len(v)] for k,v in E.items()},'bad',{k:v[:2]+[len(v)] for k,v in bad.items()}); b.close()
