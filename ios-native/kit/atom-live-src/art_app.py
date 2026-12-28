# Atom's pieces, colors and gear as pictures for the app (AtomLive.swift), 1.5 dots per unit. Same drawing as the website.
from playwright.sync_api import sync_playwright
from PIL import Image
import io,json,base64,os,shutil,sys
OUT='/home/claude/nat/live'; shutil.rmtree(OUT,ignore_errors=True); os.makedirs(OUT); SC=1.5; B={}; INFO={'box':B,'dark':[],'shift':{},'top':{}}
JS=open('/home/claude/act/atom-live.js').read()+';window.AL=AtomLive;window.shot=(svg,b,sc)=>new Promise((ok,no)=>{const w=Math.round((b[2]-b[0])*sc),h=Math.round((b[3]-b[1])*sc),im=new Image();im.onerror=()=>ok("");im.onload=()=>{const c=document.createElement("canvas");c.width=w;c.height=h;c.getContext("2d").drawImage(im,0,0,w,h);ok(c.toDataURL("image/png"))};im.src="data:image/svg+xml;charset=utf-8,"+encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="${b[0]} ${b[1]} ${b[2]-b[0]} ${b[3]-b[1]}" width="${w}" height="${h}">${svg}</svg>`)});0'
with sync_playwright() as p:
    b=p.chromium.launch(); c=b.new_context(service_workers='block'); g=c.new_page(); g.goto('http://localhost:8202/math/'); g.wait_for_timeout(2500)
    ac=g.evaluate("()=>Object.fromEntries(Object.entries(ACOL).map(([k,p])=>[k,(p.gray?'grayscale(1)':'sepia(1)')+(p.sat?` saturate(${p.sat})`:'')+(p.hue?` hue-rotate(${p.hue}deg)`:'')+(p.bri?` brightness(${p.bri})`:'')+(p.con?` contrast(${p.con})`:'')+(p.glow?` drop-shadow(0 0 5px ${p.glow})`:'')]))")
    g.goto('http://localhost:8202/'); g.wait_for_timeout(2500); g.evaluate(JS)
    def save(name,svg,box,q=90):
        d=g.evaluate('([s,b,c])=>shot(s,b,c)',[svg,box,SC]); assert d,name
        im=Image.open(io.BytesIO(base64.b64decode(d.split(',')[1]))).convert('RGBA'); bb=im.getchannel('A').point(lambda v:255 if v>6 else 0).getbbox(); assert bb,name
        bb=(max(0,bb[0]-1),max(0,bb[1]-1),min(im.width,bb[2]+1),min(im.height,bb[3]+1)); im=im.crop(bb); im.save(f'{OUT}/{name}.webp','WEBP',quality=q,method=6)
        B[name]=[round(box[0]+bb[0]/SC,2),round(box[1]+bb[1]/SC,2),round(box[0]+bb[2]/SC,2),round(box[1]+bb[3]/SC,2)]
    A=g.evaluate('()=>AL.art')
    for k in ('finl','finr','ant','logo','eye','iris'): save('a_'+k,A['p'][k],A['b'][k])
    H=g.evaluate("()=>({defs:ATOM_HOME_LOOK.defs+AtomGear.defs,hat:ATOM_HOME_LOOK.hat.map(i=>[i[0],AtomGear.art('hat',i[0],i[3],i[2])]),face:ATOM_HOME_LOOK.face.map(i=>[i[0],AtomGear.art('face',i[0],i[3],i[2])]),neck:ATOM_HOME_LOOK.neck.map(i=>[i[0],AtomGear.art('neck',i[0],i[3],i[2])]),co:ATOM_HOME_LOOK.co.map(i=>[i[0],i[2]]),gt:AL.gt,box:AL.box})")
    strip=lambda i:i[2:] if i.startswith('m_') else i
    names=[f[:-5] for f in os.listdir('/home/claude/nat/art') if f.startswith('g_')]; have=set()
    for k in ('hat','face','neck'):
        for i,svg in H[k]:
            n=f'{k}_{strip(i)}'; save('a_'+n,f'<defs>{H["defs"]}</defs><g transform="{H["gt"]}">{svg}</g>',H['box'][k]); have.add('g_'+n)
            if k=='hat' and B['a_'+n][1]<-466: INFO['top'][n[4:]]=round(B['a_'+n][1]-4)
    col={strip(i):css for i,css in H['co']}; [col.setdefault(k,v) for k,v in ac.items()]; col['']=''
    SH={'rainbow':[f'sepia(1) saturate(3) hue-rotate({k*30}deg) brightness(1.06)' for k in range(12)],'sunset':[f'sepia(1) saturate(3) hue-rotate({-40+k*16.7}deg) brightness(1.06)' for k in range(4)],'galaxy':[f'sepia(1) saturate(3) hue-rotate({200+k*30}deg) brightness({.9+k*.05})' for k in range(4)]}
    def color(name,css):
        for part in ('head','nozzle'):
            bx=A['b'][part]; bx=[bx[0]-45,bx[1]-45,bx[2]+45,bx[3]+45] if 'drop-shadow' in css else bx
            save(f'a_{part}_{name}',g.evaluate('([k,c])=>AL.paint(k,c)',[part,css]),bx)
        if css:
            h=g.evaluate("c=>AL.tint('#E1E9F2',c)",css); l=(int(h[1:3],16)*.3+int(h[3:5],16)*.59+int(h[5:7],16)*.11)/255
            if l<.36: INFO['dark'].append(name)
    for i,css in col.items():
        n=i or 'base'; have.add('g_atomc_'+i if i else 'g_base_x'); s=next((s for s,m in (('rainbow',('rainbow','saC2')),('sunset',('sunset',)),('galaxy',('galaxy',))) if n.split('_',1)[-1] in m),None)
        if s: INFO['shift'][n]=s
        else: color(n,css)
    for s,l in SH.items():
        for k,css in enumerate(l): color(f'{s}{k}',css)
    print('missing',[n for n in names if n not in have]); b.close()
shutil.copy('/home/claude/act/atom-check.webp',OUT+'/a_check.webp'); B['a_check']=[156,472,658,822]
json.dump(INFO,open(OUT+'/live.json','w'),separators=(',',':')); print(len(os.listdir(OUT)),INFO['dark'],INFO['shift'],INFO['top'])
