"""Makes site.js from the live website, so the app and the website always share the same problems, ranks and rewards."""
import re,sys
s=open(sys.argv[1]+'/math/index.html',encoding='utf-8').read()
out=[]
for m in re.finditer(r'<script(?![^>]*src=)[^>]*>(.*?)</script>',s,re.S):
    t=m.group(1)
    if 'serviceWorker"in navigator' in t or 'One update button' in t[:200] or 'App layout (Dec 2026)' in t[:80] or 'One fly-in Atom' in t[:120] or 'atom_locker_copy' in t[:120] or 'Worlds on the Math website' in t[:200] or 'atom:load:' in t or any(k in t[:400] for k in ('drawn by Tyler','Tyler\'s own drawings','Atom, alive','Where Atom lives')): continue
    if t.startswith('window.ATOM_READ_ART='): t='window.ATOM_READ_ART=null;' if 0 else t   # replaced below
    out.append(t)
j='\n;\n'.join(out)
n=len(j)
if 'var PageArt' not in j:      # Reading's book worlds: the math engine draws every picture in the app
    import os
    k=re.search(r'(/\* =+ Book worlds.*?return \{ P: P, scene: scene, pick: pick, svg: svg \};\n\}\)\(\);)',open(sys.argv[1]+'/read/index.html',encoding='utf-8').read(),re.S)
    j+='\n;\n'+(k[1] if k else open('/home/claude/rk/kit/pages-scene.js',encoding='utf-8').read())
for a in ('gated=n=>','preUnits=()=>','rankedOpen=()=>'):
    assert j.count('const '+a)==1,a; j=j.replace('const '+a,'let '+a)

assert j.count('if(!takeProfile()){')==1; j=j.replace('if(!takeProfile()){','globalThis.__take=takeProfile;if(!takeProfile()){')
j=re.sub(r'data:[a-z/+]+;base64,[A-Za-z0-9+/=]{200,}','x',j)
open(sys.argv[2] if len(sys.argv)>2 else 'site.js','w').write(open(sys.argv[1]+'/es.js',encoding='utf-8').read().replace('typeof document!==','false&&typeof document!==')+'\n;\n'+j+'\n;\n'+open(sys.argv[1]+'/math/spanish.js',encoding='utf-8').read()); print(n,'->',len(j))
