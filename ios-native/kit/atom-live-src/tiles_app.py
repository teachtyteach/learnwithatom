# pictures for the app's booster tiles and the two medals a big win can show
import base64
from playwright.sync_api import sync_playwright
OUT='/home/claude/nat/art/'
from PIL import Image
import io
with sync_playwright() as p:
    b=p.chromium.launch(); g=b.new_page(); g.goto('http://localhost:8202/math/'); g.wait_for_timeout(2500)
    def shot(svg,w,h,name):
        d=g.evaluate("""([s,w,h])=>new Promise(ok=>{const d=document.createElement('div');d.innerHTML=s;const v=d.firstChild;v.setAttribute('xmlns','http://www.w3.org/2000/svg');v.setAttribute('width',w);v.setAttribute('height',h);v.removeAttribute('class');const im=new Image();im.onerror=()=>ok('');im.onload=()=>{const c=document.createElement('canvas');c.width=w;c.height=h;c.getContext('2d').drawImage(im,0,0,w,h);ok(c.toDataURL('image/png'))};im.src='data:image/svg+xml;charset=utf-8,'+encodeURIComponent(new XMLSerializer().serializeToString(v))})""",[svg,w,h]); assert d,name
        Image.open(io.BytesIO(base64.b64decode(d.split(',')[1]))).save(OUT+name+'.webp','WEBP',quality=92,method=6)
    ids=g.evaluate("()=>AtomBoost.of('math').concat(AtomBoost.of('read')).map(b=>b[0])")
    for i in ['']+ids: shot(g.evaluate("(i)=>AtomBoost.tile(i)",i),310,335,'bo_'+(i or 'classic'))
    shot(g.evaluate("()=>AtomMedal.svg('perfect','','#d6327f',true,110)"),420,420,'md_perfect'); shot(g.evaluate("()=>AtomMedal.svg('test5','','#2f6fe0',true,110)"),420,420,'md_test')
    print(len(ids)); b.close()
