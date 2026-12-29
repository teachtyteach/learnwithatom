import json,re,math
from fractions import Fraction as F
D=json.load(open('/tmp/ms.json'))
def cl(s):
    s=re.sub(r'<span class="fr"><span>(.*?)</span><span>(.*?)</span></span>',r'((\1)/(\2))',s); s=re.sub(r'<sup>(.*?)</sup>',r'**(\1)',s); s=re.sub(r'<[^>]+>','',s)
    s=s.replace('−','-').replace('×','*').replace('·','*').replace('÷','/').replace('½','(1/2)').replace('²','**2').replace('³','**3').replace(',','')
    s=re.sub(r'(\d|\))\s*(?=[a-z(])',r'\1*',s); s=re.sub(r'\)\*\*\*',')**',s); return s
def E(s,**v): 
    s=re.sub(r'(?<![\w.])(\d+(?:\.\d+)?)',r'F("\1")',s); return eval(s,{'F':F},v)
def pts(s): return [tuple(int(z.replace('−','-')) for z in m) for m in re.findall(r'\(([−-]?\d+), ([−-]?\d+)\)',s)]
def truth(k,ask,c):
    a=re.sub('<[^>]+>','',ask).replace('−','-')
    if k=='numSol':
        l,r=cl(c).split('='); f=lambda x:E(l,x=F(x))-E(r,x=F(x)); s=f(1)-f(0); n='one' if s else ('all' if f(0)==0 else 'none'); return n==('all' if 'infinitely' in a else 'none')
    if k=='rotate': return 'dilation' not in c
    if k=='similar': (l,w),(p,q)=[tuple(map(int,re.findall(r'\d+',x)[:2])) for x in (a,c)]; return l*q==w*p
    if k=='propRel':
        if c in('y = 7',): return False
        try: r=cl(c).split('=')[1]; g=lambda x:E(r,x=F(x)); return g(0)==0 and g(2)==2*g(1) and g(3)==3*g(1)
        except Exception as e: return 'ERR '+str(e)
    if k=='readMB': r=cl(ask).split('=')[1].rstrip('.'); x,y=pts(c)[0]; return E(r,x=F(x))==y
    if k=='isFunc': P=pts(c); return all(p[0]!=q[0] or p[1]==q[1] for i,p in enumerate(P) for q in P[:i])
    if k=='linTable': return not re.search(r'x²|x³|/x|ˣ|<sup>',c)
    if k=='checkSol':
        x,y=pts(a)[0]; l,r=cl(c).split('='); return E(l,x=F(x),y=F(y))==E(r)
    if k in('zeroNeg','prodRule'):
        r=re.search(r'equal to (.+?)\.$',ask).group(1); v={b:F(2) for b in 'xan'}; return E(cl(c),**v)==E(cl(r),**v)
    if k=='stdToSci': v=int(re.sub(r'\D','',a)); return E(cl(c))==v
    if k=='ratIrr':
        if c=='π': return True
        m=re.match(r'√(\d+)$',c); return bool(m) and math.isqrt(int(m[1]))**2!=int(m[1])
    if k=='estRoot': lo,hi=map(int,re.findall(r'\d+',a)); n=int(c[1:]); return lo*lo<n<hi*hi
    if k=='converse': x=sorted(map(int,re.findall(r'\d+',c))); return x[0]**2+x[1]**2==x[2]**2
    if k=='anglePairs': return c in('Vertical angles','Corresponding angles','Alternate interior angles','Alternate exterior angles')
for k,L in D:
    bad=0
    for p in L:
        t=[truth(k,p['ask'],c) for c in p['choices']]; r=[i in p['right'] for i in range(len(t))]
        if t!=r or len(set(p['choices']))<len(p['choices']):
            bad+=1
            if bad<3: print('BAD',k,p['ask'],p['choices'],p['right'],t)
    print(k,len(L),'bad',bad)
