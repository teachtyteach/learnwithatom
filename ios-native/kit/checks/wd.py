# wd.py out.jpg WxH  name=js ...    pictures of the live copy, mid-year student
import sys,json,os,subprocess; subprocess.call(['bash','/tmp/srv.sh'])
from playwright.sync_api import sync_playwright
from PIL import Image
SEED="""()=>{S.welcomed=true;S.whatsVer=WHATS_VER;S.name='Maya';S.preDone=1;
for(const u of UNITS){if(u.n<6)for(const [id] of u.topics)T(id).recent=Array(10).fill(true);if(u.n<6)S.tests[u.n]={passed:true,best:92,tries:1}}
UNITS.find(u=>u.n===6).topics.slice(0,4).forEach(([id])=>T(id).recent=Array(10).fill(true));
S.days=S.days||{};for(let i=0;i<9;i++){const d=new Date(Date.now()-i*864e5),k=typeof dkey==='function'?dkey(d):'';S.days[k]=14+i}
S.last={unit:6,topic:'engMath'};S.rp=1264;S.warmDays=S.warmDays||{};for(let i=1;i<9;i++){const d=new Date(Date.now()-i*864e5);S.warmDays[dkey(d)]=1}save();ov.hidden=true}"""
def run(out,size,jobs,theme=None,scale=1,touch=True,cols=None,tz='America/Denver',init=''):
    W,H=map(int,size.split('x'))
    with sync_playwright() as p:
        b=p.chromium.launch(); c=b.new_context(service_workers='block',viewport={'width':W,'height':H},device_scale_factor=scale,has_touch=touch,is_mobile=W<1000,timezone_id=tz); g=c.new_page(); INS=os.environ.get('INS')
        g.on('pageerror',lambda e:print('ERR',str(e)[:400])); g.on('console',lambda m:m.type=="error" and "Failed to load" not in m.text and "vibrate" not in m.text and print('CON',m.text[:300]))
        if INS: r=list(map(int,INS.split(','))); q=c.new_cdp_session(g); q.send('Emulation.setSafeAreaInsetsOverride',{'insets':{'top':r[0],'right':r[1],'bottom':r[2],'left':r[3]}})
        g.goto('http://localhost:8202/math/'); g.wait_for_timeout(1300); g.evaluate(SEED)
        if theme: g.evaluate("t=>{S.look.theme=t;S.teacher=false;try{const q=JSON.parse(localStorage.atom_locker_copy||'{}')}catch(e){}save()}",theme)
        if init: g.evaluate(init)
        g.reload(); g.wait_for_timeout(2600); g.evaluate('()=>{ov.hidden=true;save()}'); g.reload(); g.wait_for_timeout(3600)
        [x.click() for x in g.get_by_text('Nice!').all() if x.is_visible()]; g.wait_for_timeout(300); fs=[]
        for j in jobs:
            n,_,js=j.partition('=')
            try: r=g.evaluate(js or '()=>0'); 
            except Exception as e: print(n,'JS',str(e)[:300]); r=None
            if r not in (None,0): print(n,str(r)[:1500])
            g.wait_for_timeout(650); d=g.evaluate("()=>[document.scrollingElement.scrollHeight-innerHeight,document.scrollingElement.scrollWidth-innerWidth]"); print(n,d) if max(d)>1 else None
            f=f'/tmp/ds/w_{len(fs)}.png'; g.screenshot(path=f); fs.append(f)
        b.close()
    im=[Image.open(f).convert('RGB') for f in fs]; w,h=im[0].size; n=cols or len(im); k=min(1,(390 if W<700 else 780)/w); im=[i.resize((int(w*k),int(h*k))) for i in im]; w,h=im[0].size
    S=Image.new('RGB',(n*(w+10)-10,((len(im)+n-1)//n)*(h+10)-10),(130,130,130))
    for i,x in enumerate(im): S.paste(x,((i%n)*(w+10),(i//n)*(h+10)))
    S.save(out,quality=88); print(S.size)
if __name__=='__main__': run(sys.argv[1],sys.argv[2],sys.argv[3:],theme=os.environ.get('TH'),init=os.environ.get('INIT',''),cols=int(os.environ.get('COLS','0')) or None)
