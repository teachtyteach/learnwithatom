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
for a in ('unitOpen=n=>','gated=n=>','preUnits=()=>','rankedOpen=()=>'):
    assert j.count('const '+a)==1,a; j=j.replace('const '+a,'let '+a)

assert j.count('if(!takeProfile()){')==1; j=j.replace('if(!takeProfile()){','globalThis.__take=takeProfile;if(!takeProfile()){')
j=re.sub(r'data:[a-z/+]+;base64,[A-Za-z0-9+/=]{200,}','x',j)
open(sys.argv[2] if len(sys.argv)>2 else 'site.js','w').write(j+'\n;\n'+open(sys.argv[1]+'/math/spanish.js',encoding='utf-8').read()); print(n,'->',len(j))
