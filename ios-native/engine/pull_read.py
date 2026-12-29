"""Makes read.js (Atom Reading's own ranks, stats and rewards) and themes_read.json from the live website."""
import re,sys,json
s=open(sys.argv[1]+'/read/index.html',encoding='utf-8').read()
api=open(sys.argv[2],encoding='utf-8').read(); out=[]
i=s.index('id="themeSeg"'); names={a:re.sub('<[^>]+>','',b).strip()[2:] for a,b in re.findall(r'<button[^>]*data-theme="([^"]+)"[^>]*>(.*?)</button>',s[i:i+90000],re.S)}
groups={}; g=''
for m in re.finditer(r'class="tgroup"[^>]*>([^<]+)|<button[^>]*data-theme="([^"]+)"',s[i:i+90000]):
    if m[1]: g=m[1]
    else: groups[m[2]]=re.sub(r'\s*\(.*\)','',g)
for m in re.finditer(r'<script(?![^>]*src=)[^>]*>(.*?)</script>',s,re.S):
    t=m[1]
    if any(k in t[:400] for k in ('serviceWorker"in navigator','App layout (Dec 2026)','One fly-in Atom','atom_locker_copy','atom:load:','drawn by Tyler',"Tyler's own drawings",'Atom, alive','Where Atom lives','QR Code Generator','Book worlds (Dec 28 2026)','classList.add("firstrun")')): continue
    if len(t)>800000:
        t=re.sub(r'/\*ATOM-PLACES\*/.*?/\*END-ATOM-PLACES\*/','',t,flags=re.S)      # the app draws Atom itself (AtomLive.swift)
        t=re.sub(r'/\*PAGES\*/.*?/\*END-PAGES\*/','',t,flags=re.S)      # so are the website's screens
        a=t.index('/* ===================== One update button for all of Atom'); b=t.index('/* =====================',a+30) if '/* =====================' in t[a+30:] else None
        k=t.rindex('})();'); t=t[:k]+'\n/*APP*/\n'+api+'\n'+t[k:]
        t=t.replace('const themeName = t => {','const themeName = t => { if (__TN[t]) return __TN[t];',1)
        t=re.sub(r'"STEM Launch, reporting for duty!",?','',t)
    out.append(t)
j='\n;\n'.join(out); n=len(j)
assert j.count('if (!takeProfile()) {')==1; j=j.replace('if (!takeProfile()) {','globalThis.__take = takeProfile; if (!takeProfile()) {')
j=re.sub(r'data:[a-z/+]+;base64,[A-Za-z0-9+/=]{200,}','x',j)
# the app has its own three Reading missions: the site's shared ones must not replace them while loading
x='const k = todayKey(); let q = store.get("pace:q", null);\n    if (!q || q.d !== k) q = { d: k, ids: myIds()'
assert j.count(x)==1; j=j.replace(x,'const k = todayKey(); let q = store.get("pace:q", null); if (q && q.nat && q.d === k) return q;\n    if (!q || q.d !== k) q = { d: k, ids: myIds()')
x='if (!qOn()) return; const q = questDay(); let got = 0;\n    SLOT()'
assert j.count(x)==1; j=j.replace(x,'if (!qOn()) return; const q = questDay(); if (q.nat) return; let got = 0;\n    SLOT()')
nf={a:re.findall(r'#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b',b)[:6] for a,b in re.findall(r'\[data-nflair="?([\w]+)"?\] \.nflair\{[^}]*?linear-gradient\(([^}]*?)\)[;}]',s)}
j='var __NF='+json.dumps(nf)+';\n'+j
j='var __TN='+json.dumps(names)+',__TG='+json.dumps(groups)+';\n'+j
open(sys.argv[3],'w').write(j); print(n,'->',len(j),len(names))
