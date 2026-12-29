import json,re,math,sys
from fractions import Fraction as F
from collections import Counter,defaultdict
import warnings; warnings.filterwarnings('ignore')
A=json.load(open(sys.argv[1] if len(sys.argv)>1 else '/tmp/gen2.json'))
SUPM=str.maketrans('⁰¹²³⁴⁵⁶⁷⁸⁹⁻','0123456789-')
def t(s):
    s='' if s is None else str(s)
    s=re.sub(r'<span class="fr"><span>(.*?)</span><span>(.*?)</span></span>',r'((\1)/(\2))',s)
    s=re.sub(r'<sup>(.*?)</sup>',r'^(\1)',s); s=re.sub(r'<br>',' ;; ',s); s=re.sub(r'<svg.*?</svg>','[PIC]',s,flags=re.S)
    s=re.sub(r'<[^>]+>','',s)
    s=re.sub(r'([⁰¹²³⁴⁵⁶⁷⁸⁹⁻]+)',lambda m:'^('+m[1].translate(SUPM)+')',s)
    for a,b in (('⅔','(2/3)'),('⅓','(1/3)'),('½','(1/2)'),('¼','(1/4)'),('¾','(3/4)'),('⁴⁄₃','(4/3)'),('−','-'),('–','-'),('&lt;','<'),('&gt;','>'),('&nbsp;',' '),('\u00a0',' '),('′',"'")): s=s.replace(a,b)
    return re.sub(r'\s+',' ',s).strip()
def rows(v): return [[t(c) for c in re.findall(r'<t[hd][^>]*>(.*?)</t[hd]>',r,flags=re.S)] for r in re.findall(r'<tr>(.*?)</tr>',str(v),flags=re.S)]
def num(s): return F(s.replace(',','').replace('$','').strip())
def ex(s,**env):
    """evaluate an algebra expression"""
    s=s.replace('×','*').replace('·','*').replace('÷','/').replace('^','**').replace('{','(').replace(',','')
    s=re.sub(r'√\(',r'SQ(',s); s=re.sub(r'√(\d+(?:\.\d+)?)',r'SQ(\1)',s); s=re.sub(r'∛(-?\d+)',r'CB(\1)',s); s=s.replace('π','(PI)')
    s=re.sub(r'(?<![A-Za-z\d.])(\d+\.?\d*)\s*(?=[a-z(])(?!\*\*)',r'\1*',s); s=re.sub(r'\)\s*(?=[(a-z\dSC])',r')*',s); s=re.sub(r'([a-z])\s*(?=[(a-z\d])',r'\1*',s) if not re.search('SQ|CB',s) else s
    s=re.sub(r'(?<![\w.])(\d+)(?![\w.])',r'F(\1)',s); s=re.sub(r'(?<![\w.])(\d*\.\d+)',r"F('\1')",s)
    s=s.replace('**(','**(')
    g=dict(F=F,SQ=lambda v:math.sqrt(v),CB=lambda v:round(abs(v)**(1/3),9)*(1 if v>=0 else -1),PI=math.pi); g.update(env)
    r=eval(s,{'__builtins__':{}},g); return r
def eqd(s,**e):
    l,r=s.split('='); return ex(l,**e)-ex(r,**e)
def solve1(s,v='x'):
    f=lambda x:eqd(s,**{v:F(x)}); a,b=f(0),f(1); m=b-a
    if m==0: return 'all' if a==0 else 'none'
    return -a/m
def lin2(s):
    c=eqd(s,x=F(0),y=F(0)); return eqd(s,x=F(1),y=F(0))-c,eqd(s,x=F(0),y=F(1))-c,-c
def sys2(a,b):
    a1,b1,c1=lin2(a); a2,b2,c2=lin2(b); D=a1*b2-a2*b1
    if D==0: return 'inf' if a1*c2==a2*c1 and b1*c2==b2*c1 else 'none'
    return ((c1*b2-c2*b1)/D,(a1*c2-a2*c1)/D)
def pts(s): return [(num(a),num(b)) for a,b in re.findall(r"\((-?[\d./]+), (-?[\d./]+)\)",s)]
def nums(s): return [num(x) for x in re.findall(r'-?\d[\d,]*\.?\d*',s)]
NM="['’A-Za-zéíáóúñ]+"
bad=defaultdict(list); done=Counter(); un=Counter(); unex={}
def T(name,p):
    q,e,e2,a=t(p.get('ask')),t(p.get('eq')),t(p.get('eq2')),p['a']; v=p.get('vis'); ch=[t(c) for c in p.get('choices') or []]; R=rows(v) if v and '<t' in v else []
    if e2 and name in('subst','elim','sysNum','checkSol'): pass
    def near(x,tol=1e-6): return isinstance(a,(int,float)) and abs(float(a)-float(x))<=max(tol,p.get('tol') or 0, abs(float(x))*(p.get('rtol') or 0))
    def pair(x): return isinstance(a,list) and abs(a[0]-float(x[0]))<1e-6 and abs(a[1]-float(x[1]))<1e-6
    A_=t(a) if isinstance(a,str) else a
    # equations in x
    if e and re.fullmatch(r"[-+x\d()\s./*]+=[-+x\d()\s./*]+",e) and 'olve for x' in q:
        return near(solve1(e))
    if name=='oneStep':
        n=nums(q)
        if 'spent' in q: return near(n[0]+n[1])
        if 'dropped' in q: return near(n[0]+n[1])
        if 'total' in q: return near(n[1]/n[0])
    if name=='twoStep':
        n=nums(q)
        W={'Twice':2,'Three times':3,'Four times':4,'Five times':5,'Six times':6}
        for w,k in W.items():
            if q.startswith(w): c=n[0] if 'plus' in q else -n[0]; return near((n[1]-c)/k)
        if len(n)==3: return near((n[2]-n[0])/n[1])
    if name=='distrib' and 'movie' in q: n=nums(q); return near(n[2]/n[0]-n[1])
    if name=='bothSides':
        n=nums(q)
        if 'Candle' in q: x=(n[0]-n[2])/(n[1]-n[3]); return near(x) and (n[0]-n[1]*x>0 or 'CANDLE GONE')
        if 'saves' in q: return near((n[2]-n[0])/(n[1]-n[3]))
    if name=='numSol':
        if 'value of k' in q:
            if 'infinitely' in q:
                k=F(str(a)); return all(eqd(e,x=F(x),k=k)==0 for x in(0,1,5))
            k=F(str(a)); d=[eqd(e,x=F(x),k=k) for x in(0,1)]; return d[0]==d[1]!=0
        if 'simplifies to' in q:
            m=re.search(r'to (.+?)\. How',q)[1]
            if 'x' in m: return A_.startswith('One')
            l,r=m.split('='); return A_==('Infinitely many solutions' if num(l)==num(r) else 'No solution')
        if e: s=solve1(e); return A_=={'all':'Infinitely many solutions','none':'No solution'}.get(s if isinstance(s,str) else 0,'One solution')
    if name=='eqWord':
        n=nums(q)
        if 'consecutive' in q: k=int(n[0]); return near((n[1]-F(k*(k-1),2)*(2 if 'even' in q or 'odd' in q else 1))/k)
        if 'perimeter' in q: return near((n[1]/2-n[0])/2)
        if 'older' in q: return near((n[2]-n[0])/n[1])
        if 'bonus' in q: return near((n[2]-n[1])/n[0])
        if 'times as many' in q: return near(n[1]/(n[0]+1))
        if 'drains' in q: return near((n[0]-n[2])/n[1])
        if 'average' in q: x=n[-1]*(4 if '4th' in q else len(n)-1)-sum(n[:3]); return near(x) and (0<=x<=100 or 'SCORE>100')
    D={'right':(1,0),'left':(-1,0),'up':(0,1),'down':(0,-1)}
    def step(m,P):
        x,y=P
        M=re.findall(r'(\d+) (?:units? )?(right|left|up|down)',m)
        if 'reflect' in m or 'Reflect' in m: return (x,-y) if 'x-axis' in m else (-x,y) if 'y-axis' in m else (y,x)
        if 'otat' in m:
            if '180' in m: return(-x,-y)
            cc='counterclockwise' in m; 
            if '270' in m: cc=not cc
            return (-y,x) if cc else (y,-x)
        if 'ilat' in m: k=F(1,2) if '(1/2)' in m or '1/2' in m else num(re.search(r'factor of (-?[\d.]+)',m)[1]); return (x*k,y*k)
        if M:
            for k,d in M: x+=int(k)*D[d][0]; y+=int(k)*D[d][1]
            return (x,y)
    if name=='translate':
        P=pts(q)
        if 'rule (x, y)' in q:
            m=re.search(r'→ \(x ?([+-] ?\d+)?, y ?([+-] ?\d+)?\)',q); d=[int((g or '0').replace(' ','')) for g in m.groups()]; return pair((P[0][0]+d[0],P[0][1]+d[1]))
        if 'was translated' in q: return pair((P[1][0]-P[0][0],P[1][1]-P[0][1]))
        if 'figure slides' in q: return pair(step(q,(0,0)))
        if 'After a translation' in q: d=step(q,(0,0)); return pair((P[0][0]-d[0],P[0][1]-d[1]))
        if P: return pair(step(q,P[0]))
        if 'image is' in q: return 'exactly the same size' in A_
    if name in('reflect','rotate'):
        P=pts(q)
        if 'maps' in q and len(P)==2:
            o=[c for c in ch if step(c,P[0])==P[1]]; return o==[A_] or ('MULTI',o)
        if 'After a' in q:
            x=(F(str(a[0])),F(str(a[1]))); return step(q,x)==P[0]
        if 'follows the rule' in q:
            r=re.search(r'→ \((.*?), (.*?)\)',q); f=lambda x,y:tuple({'x':x,'-x':-x,'y':y,'-y':-y}[g] for g in r.groups()); o=[c for c in ch if (step('rotate '+c,(3,5)) if '360' not in c else (3,5))==f(3,5)]; return o==[A_]
        if P: return pair(step(q,P[0]))
        if 'true' in q: return 'exactly the same size' in A_
    if name=='dilate' and 'center is point A' in q:
        P=pts(q.replace('A(','(').replace('B(','(')); k=int(re.search(r'factor of (\d)',q)[1]); return pair((P[0][0]+k*(P[1][0]-P[0][0]),P[0][1]+k*(P[1][1]-P[0][1])))
    if 'parallel' in q and 'AB and CD' in q: return 'still parallel' in A_
    if q.startswith('Segment AB is'): return near(nums(q)[0])
    if q.startswith('Angle ') and 'The figure is' in q: return near(nums(q)[0])
    svg=str(v or '')
    if q.startswith('Which move') or q.startswith('Which two') or q.startswith('How do Figure'):
        G=[[((float(a_)-12)/13.5-9,9-(float(b_)-12)/13.5) for a_,b_ in (z.split(',') for z in m.split())] for m in re.findall(r'<polygon points="([^"]+)"',svg)]
        G=[[(round(x),round(y)) for x,y in g] for g in G]; Kf=lambda g:sorted((F(x),F(y)) for x,y in g)
        if q.startswith('How do'):
            d=lambda g:sorted(round((g[i][0]-g[i-1][0])**2+(g[i][1]-g[i-1][1])**2,3) for i in range(len(g))); a1,b1=d(G[0]),d(G[1]); r={round(y/x,3) for x,y in zip(a1,b1)}; return A_==('Congruent' if r=={1.0} else 'Similar, but not congruent' if len(r)==1 else 'Neither')
        def mv(txt,g):
            for part in re.split(r', then ',txt):
                part=part.lower()
                if 'dilate' in part: g=[(2*x,2*y) for x,y in g]
                else: g=[step(part.replace('dilate','x'),pt) for pt in g]
            return g
        o=[c for c in ch if Kf(mv(c,[(F(x),F(y)) for x,y in G[0]]))==Kf(G[1])]; return o==[A_] or ('MOVES',o)
    if name=='dilate':
        P=pts(q)
        if len(P)==2:
            o={P[1][i]/P[0][i] for i in(0,1) if P[0][i]}; return len(o)==1 and near(o.pop())
        if P: return pair(step(q,P[0]))
        if 'segment' in q: n=nums(q.replace('(1/2)','.5')); return near(n[0]*n[1])
        if 'enlargement' in q: k=ex(re.search(r'factor of (.+?)\. Is',q)[1]); return A_==('Enlargement' if k>1 else 'Reduction' if k<1 else 'Same size')
        if 'angles' in q: return A_=='They stay the same'
    if name=='seqTrans':
        P=pts(q)
        if P and 'end up' in q: a1,b1=re.split(r', then ',q); return pair(step(b1,step(a1,P[0])))
    if name=='triSum':
        n=nums(q)
        if q.startswith('Two angles'): return near(180-n[0]-n[1])
        if 'Can a triangle have angles' in q: return A_==('Yes' if sum(n)==180 else 'No')
        if 'base angles' in q: return near(180-2*n[0])
        if 'right triangle' in q: return near(90-n[0])
        if 'top angle' in q: return near((180-n[0])/2)
        if 'ratio' in q: return near(180*max(n)/sum(n))
        if 'two right' in q: return 'too big' in A_
    if name=='exterior':
        n=nums(q)
        if 'One remote' in q: return near(n[0]-n[1])
        if 'An interior' in q: return near(180-n[0])
        if 'x' in q and 'Find x' in q: m=re.search(r'\((.+?)\)',q)[1]; k=[num(z) for z in re.findall(r'(\d+)°',q.split('remote')[1])]; return near(solve1(f'{m}={sum(k)}'))
        return near(n[0]+n[1])
    if name in('triAlg','angleAlg'):
        E=re.findall(r'\(([^()]*x[^()]*)\)°',q)
        if name=='triAlg': S='+'.join(f'({z})' for z in E)+'=180'
        elif 'linear pair' in q: S='+'.join(f'({z})' for z in E)+'=180'
        elif 'complementary' in q: S='+'.join(f'({z})' for z in E)+'=90'
        elif 'ertical angles' in q or 'Corresponding' in q: S=f'{E[0]}={E[1]}'
        elif 'Angle' in q:
            i,j=[int(z) for z in re.findall(r'ngle (\d)',q)[:2]]; big={1,4,5,8}; S=f'{E[0]}={E[1]}' if (i in big)==(j in big) else f'({E[0]})+({E[1]})=180'
        x=solve1(S); vals=[ex(z,x=x) for z in E]; return near(x) and (all(z>0 for z in vals) or 'NEG ANGLE')
    if name=='anglePairs' and 'measures' in q:
        i,g,j=re.search(r'Angle (\d) measures (\d+)°.*angle (\d)',q).groups(); big={1,4,5,8}; return near(int(g) if (int(i) in big)==(int(j) in big) else 180-int(g))
    if name=='angleName':
        i,j=[int(z) for z in re.search(r'angles (\d) and (\d)',q).groups()]; i,j=min(i,j),max(i,j)
        K={(1,4):'Vertical',(2,3):'Vertical',(5,8):'Vertical',(6,7):'Vertical',(3,6):'Alternate interior',(4,5):'Alternate interior',(1,8):'Alternate exterior',(2,7):'Alternate exterior',(3,5):'Same-side interior',(4,6):'Same-side interior',(1,7):'Same-side exterior',(2,8):'Same-side exterior'}
        k=K.get((i,j)) or ('Corresponding' if j-i==4 else 'Linear pair' if (i,j) in((1,2),(1,3),(2,4),(3,4),(5,6),(5,7),(6,8),(7,8)) else None); return bool(k) and A_.startswith(k)
    if name=='congr':
        if 'sides' in q and 'Triangle A' in q:
            n=nums(q); k=len(n)//2; x,y=sorted(n[:k]),sorted(n[k:]); r={y[i]/x[i] for i in range(k)}; tri=lambda z:z[0]+z[1]>z[2]
            return (A_==('Congruent' if r=={1} else 'Similar, but not congruent' if len(r)==1 else 'Neither')) and (tri(x) and tri(y) or 'NOT A TRIANGLE')
        if 'goes through' in q: return A_==('Similar, but not congruent' if 'dilation' in q else 'Congruent')
        return None
    if name=='similar':
        n=nums(q)
        if 'casts' in q: return near(n[0]*n[2]/n[1])
        if 'photo' in q: return near(n[0]*n[2]/n[1])
        if 'Are they similar' in q: return A_==('Yes' if n[0]/n[1]==n[2]/n[3] else 'No')
        if 'DEF' in q: return near(n[1]*n[2]/n[0]) and (n[0]!=n[1] or 'EQUAL SIDES')
        if 'similar. The small' in q: return near(n[0]*n[2]/n[1])
    if name=='aaSim':
        n=nums(q)
        if 'angle F' in q: return near(180-n[0]-n[1])
        if 'Are the triangles' in q: x=re.findall(r'(\d+)°',q); x=[int(z) for z in x]; s=lambda a,b:sorted([a,b,180-a-b]); return A_==('Yes' if s(*x[:2])==s(*x[2:4]) else 'No')
        if 'across' in q: m=re.search(r'across from (\d+)° is (\d+) cm and the side across from (\d+)° is (\d+) cm\. In the big triangle, the side across from \1° is (\d+)',q); g=[int(z) for z in m.groups()]; ok=(g[0]-g[2])*(g[1]-g[3])>0; return near(F(g[3]*g[4],g[1])) and (ok or 'BIG ANGLE SMALL SIDE')
    if name=='slopeTable' and R:
        r=R if len(R)==2 and R[0][0]=='x' else None
        if r is None: xs=[num(z[0]) for z in R[1:]]; ys=[num(z[1]) for z in R[1:]]; m={(ys[i+1]-ys[i])/(xs[i+1]-xs[i]) for i in range(len(xs)-1)}; return len(m)==1 and near(m.pop())
        P=[(num(x),num(y)) for x,y in zip(r[0][1:],r[1][1:]) if y!='?']; m={(P[i+1][1]-P[i][1])/(P[i+1][0]-P[i][0]) for i in range(len(P)-1)}
        if len(m)!=1: return False
        m=m.pop(); b=P[0][1]-m*P[0][0]
        if 'missing' in q: x=[num(r[0][i]) for i in range(1,len(r[0])) if r[1][i]=='?'][0]; return near(m*x+b)
        return near(b if 'intercept' in q else m)
    if name=='slopePts':
        P=pts(q)
        if len(P)==2:
            dx=P[1][0]-P[0][0]
            if dx==0: return A_=='Undefined'
            return near((P[1][1]-P[0][1])/dx) if not ch else ex(A_)==(P[1][1]-P[0][1])/dx
    def mb(s): a1,b1,c1=lin2(s); return (-a1/b1,c1/b1)
    if name in('readMB','stdForm') and e:
        m,b=mb(e)
        if 'x-intercept' in q: return near(-b/m)
        if 'slope-intercept' in q: return mb(A_)==(m,b) and A_.startswith('y')
        return near(b if 'intercept' in q else m)
    if name=='readMB' and 'steeper' in q: k=lambda s:abs(mb(s)[0]); return max(ch,key=k)==A_ and len({k(z) for z in ch})==len(ch)
    if name=='writeEq':
        P=pts(q)
        if ch and P:
            ok=[c for c in ch if all(eqd(c,x=z[0],y=z[1])==0 for z in P) and ('slope of' not in q or mb(c)[0]==ex(re.search(r'slope of (.+?) and',q)[1]))]; return ok==[A_]
        if ch and R:
            xs,ys=[num(z) for z in R[0][1:]],[num(z) for z in R[1][1:]]; return [c for c in ch if all(eqd(c,x=x,y=y)==0 for x,y in zip(xs,ys))]==[A_]
        if P: m=ex(re.search(r'slope (.+?) and',q)[1]); return near(P[0][1]-m*P[0][0])
    if name=='linWord':
        n=nums(q)
        if 'road trip' in q: return near((n[3]-n[1])/(n[2]-n[0]))
        if 'hiker' in q: return near(n[0]+n[1]*n[2])
        if 'gift card' in q: x=n[0]-n[1]*n[2]; return near(x) and (x>=0 or 'NEG')
        if 'represent' in q: return None
        if 'total cost was' in q: return near((n[2]-n[0])/n[1])
        if len(n)==3: return near(n[0]+n[1]*n[2])
    if name=='propRel':
        n=nums(q)
        if 'cost' in q and len(n)==3: return near(n[1]/n[0]*n[2])
        if e: return A_==('Yes' if ex(e.split('=')[1],x=F(0))==0 and 'x' in e else 'No')
        if 'Which equation' in q: return [c for c in ch if 'x' in c and ex(c.split('=')[1],x=F(0))==0]==[A_]
        if 'passes through' in q: P=pts(q); return near(P[0][1]/P[0][0])
        if 'earns' in q: m=num(re.search(r'y = (\d+)x',q)[1]); k=num(R[1][1])/num(R[1][0]); return A_==(ch and re.match(NM,q)[0] if m>k else re.search(r"("+NM+r")'s earnings",q)[1])
    if name=='isFunc':
        P=pts(e) if e.startswith('{') else [(num(x),num(y)) for x,y in zip(R[0][1:],R[1][1:])] if R else None
        if P:
            d={}; ok=True
            for x,y in P: ok=ok and d.setdefault(x,y)==y
            return A_==('Yes' if ok else 'No')
        if e: return A_==('No' if e in('x = 4','x = y^(2)','x = y^2') or re.fullmatch(r'x = -?\d+',e) else 'Yes')
    if name=='evalF':
        if R: x=num(re.search(r'\((-?\d+)\)',q)[1]); return near(num(R[1][R[0].index(str(x))]))
        body=(e or q)
        m=re.search(r"([fgh])\(x\) = (.+)$",e) if e else None
        if m:
            f=lambda x:ex(m[2],x=F(x))
            if 'For what x' in q: y=num(re.search(r'= (-?[\d.]+)\?',q)[1]); return near(solve1(f'{m[2]}={y}'))
            xs=[num(z) for z in re.findall(r"[fgh]\((-?\d+)\)",q)]
            if '+' in q or len(xs)==1: return near(sum(f(x) for x in xs))
        if 'plumber' in q: n=nums(q); return near(n[0]*n[2]+n[1])
    if name=='linTable':
        if R: P=[(num(x),num(y)) for x,y in zip(R[0][1:],R[1][1:])]; m={(P[i+1][1]-P[i][1])/(P[i+1][0]-P[i][0]) for i in range(len(P)-1)}; return A_==('Linear' if len(m)==1 else 'Nonlinear')
        if e: return A_==('Nonlinear' if re.search(r'x\^|\^\(x|ˣ|/ ?\(?x|\|x|√x',e) else 'Linear')
    if name=='compareRate':
        TB=lambda:[(num(x),num(y)) for x,y in (zip(R[0][1:],R[1][1:]) if R[0][0]=='x' else [(z[0],z[1]) for z in R[1:]])]
        if R:
            P=TB(); m=(P[1][1]-P[0][1])/(P[1][0]-P[0][0]); b=P[0][1]-m*P[0][0]
            if e: mm,bb=mb(e.split(': ')[1]); g=(m,mm) if 'rate' in q else (b,bb); return g[0]!=g[1] and A_==('Function A' if g[0]>g[1] else 'Function B')
            n=nums(q); return A_==(re.match(NM,q)[0] if n[1]>m else re.search(r"("+NM+r")'s savings",q)[1]) and n[1]!=m
        if e and e2: m1,m2=mb(e.split(': ')[1])[0],mb(e2.split(': ')[1])[0]; return near(m1-m2)
    if name=='incDec' and e: m=mb(e)[0]; return A_==('Increasing' if m>0 else 'Decreasing' if m<0 else 'Constant')
    if name=='rateInit':
        n=nums(q); P=pts(q)
        if P: return near((P[1][1]-P[0][1])/(P[1][0]-P[0][0]))
        if 'plane' in q: x=n[0]-n[1]*n[2]; return near(x) and (x>=0 or 'UNDERGROUND')
        if 'pool' in q: return near(-n[1] if 'rate of change' in q else n[0])
        if 'saving' in q: m=(n[3]-n[1])/(n[2]-n[0]); return near(n[1]-m*n[0])
    if name=='predict':
        n=nums(q)
        if 'Predict y when' in q: m=re.search(r'y = (.+?)\. Predict',q)[1]; return near(ex(m,x=n[-1]))
        if 'About how many hours' in q: m=re.search(r'is (y = .+?)\. About',q)[1]; k,b=mb(m); return near((n[-1]-b)/k)
        if e: r=ex(e.split('=')[1],x=num(re.search(r'x = (\d+)',q)[1])); return near(r) and ((0<=r and not('test score' in q and r>100)) or 'SCORE>100 or neg')
    if name=='interpSlope' and 'By how much' in q: n=nums(q); return near(n[0]*n[1])
    if name=='twoWay' and R:
        c=[z for z in R[0][1:] if z!='Total']; r=[z for z in R[1:] if z[0]!='Total']; g=[[num(z) for z in w[1:3]] for w in r]; rn=[w[0] for w in r]; tot=sum(map(sum,g))
        for w in R[1:]:
            if len(w)==4 and num(w[1])+num(w[2])!=num(w[3]): return 'TOTAL ROW'
        if 'in all' in q: return near(tot)
        i=[k for k,z in enumerate(rn) if z in q]; j=[k for k,z in enumerate(c) if z in q]
        if len(i)==1 and len(j)==1:
            i,j=i[0],j[0]
            if 'ALL' in q: x=100*g[i][j]/tot
            elif 'Of the students who chose' in q: x=100*g[i][j]/(g[0][j]+g[1][j])
            else: x=100*g[i][j]/sum(g[i])
            return near(round(float(x)+1e-9)) and abs(float(x)%1-.5)>.02 or 'ROUND'
    if name=='lineFit':
        P=pts(q)
        if P: m=(P[1][1]-P[0][1])/(P[1][0]-P[0][0]); return near(m if 'slope' in q else P[0][1]-m*P[0][0])
    if name in('checkSol','subst','elim','sysNum') and (e or e2):
        a1,b1=(e,e2) if e2 else e.split(' ;; '); s=sys2(a1,b1)
        if name=='checkSol': P=pts(q)[0]; return A_==('Yes' if s==P or (isinstance(s,tuple) and s==P) else 'No')
        if name=='sysNum': return A_=={'inf':'Infinitely many solutions','none':'No solution'}.get(s if isinstance(s,str) else 0,'One solution')
        return isinstance(s,tuple) and pair(s)
    if name in('prodRule','quotRule','powRule','zeroNeg') and not ch:
        if e and '?' in e:
            l,r=e.split('='); base=re.search(r'([a-z]|\d+)\^\(\?',r)[1]; env={base:F(3)} if base.isalpha() else {}; val=ex(l,**env); b=F(3) if base.isalpha() else F(int(base)); return val==b**int(a)
        if e: 
            env={z:F(3) for z in set(re.findall(r'[a-z]',e))}; return abs(float(ex(e,**env))-float(a))<1e-12+abs(float(a))*1e-9
        m=re.match(r'Simplify:? \(?(.+?)(?: = \?x\^\(\?\)\. Enter the (number|exponent)|\. What is the exponent on (x|y))',q)
        if m:
            s=q[len('Simplify'):].lstrip(': '); s=s.split(' = ?')[0].split('. What')[0]
            f=lambda x,y=F(1):ex(s,x=F(x),y=F(y)); 
            if m[2]=='number': return near(f(1))
            v=m[3] or 'x'; r=(f(2) if v=='x' else f(1,2))/f(1); return r==F(2)**int(a)
    if name=='sciToStd':
        s=e or re.search(r'about ([\d.]+ × 10\^\(-?\d+\))',q)[1]; x=ex(s); return abs(float(x)-a)<=abs(a)*1e-9 and abs(float(num(t(p['show'])))-a)<=abs(a)*1e-9
    if name=='stdToSci':
        l=e; r=e2.lstrip('= '); r=r.replace('?',f'({a})') if '^(?)' not in r else r.replace('?',str(a)); return abs(float(ex(l)-ex(r)))<1e-9*abs(float(ex(l)))
    if name=='sciMult':
        x=ex(e); o=[c for c in ch if abs(float(ex(c.replace('10^-','10^(-') if 0 else re.sub(r'10\^(-?\d+)$',r'10^(\1)',c)))-float(x))<1e-9*abs(float(x))]; good=[c for c in o if 1<=float(c.split(' ')[0])<10]; return good==[A_]
    if name=='sciCompare':
        g=lambda s:float(ex(re.sub(r'10\^(-?\d+)(?!\))',r'10^(\1)',s)))
        if 'greater?' in q: return max(ch,key=g)==A_ and g(ch[0])!=g(ch[1])
        m=re.findall(r'[\d.]+ × 10\^\(-?\d+\)',q)
        if len(m)==2: r=g(m[0])/g(m[1]); r=max(r,1/r) if 'How many times' in q and 'greater is' not in q else r; return abs(r-a)<1e-6*a
        if 'Estimate' in q: x=float(num(q.split()[1])); k=math.floor(math.log10(x)); d=round(x/10**k); return A_==f'{d} × 10^({k})' and abs(x/10**k-math.floor(x/10**k)-.5)>.01
    if name=='roots' and not ch:
        n=nums(q)
        if e and 'x^' in e:
            k=3 if 'x^(3)' in e else 2; r=ex(e.split('=')[1]); return abs(float(a)**k-float(r))<1e-6 and (k==3 or a>=0)
        if e: return abs(float(ex(e))-a)<1e-6
        if 'cube' in q: return a**3==n[0]
        if 'square' in q: return a**2==n[0]
    if name=='estRoot' and not('Which point' in q or 'least' in q or 'closest to π' in q or '√5?' in q or ' + 1' in q or '3√' in q or ' - 2' in q):
        n=nums(q)
        if 'Round' in q: return a==round(math.sqrt(n[0]))
        if 'greater' in q: g=lambda c:float(ex(c)); return max(ch,key=g)==A_ and abs(g(ch[0])-g(ch[1]))>1e-9
        if 'closest' in q: x=float(ex(q.split('closest to ')[1].rstrip('?'))); return min(ch,key=lambda c:abs(float(c)-x))==A_
        if 'between' in q: k=math.isqrt(int(n[0])); return A_==f'{k} and {k+1}'
    if name=='ratIrr' and 'rational or irrational' in q:
        z=e; r=re.search(r'√\(?([\d./ ]+)\)?',z)
        if 'π' in z: return A_=='Irrational'
        if r: x=ex(r[1]); s=lambda v:math.isqrt(v)**2==v; return A_==('Rational' if s(x.numerator) and s(x.denominator) else 'Irrational')
        return None
    if 0: x=re.search(r'0\.(\d)\1+',q)[1]; return ex(A_)==F(int(x),9)
    if name in('hyp','leg','dist','pythWord'):
        n=nums(q); P=pts(q)
        if P: x=math.dist([float(z) for z in P[0]],[float(z) for z in P[1]]); return near(x) if not p.get('tol') else abs(round(x,1)-round(a,1))<.051
        if n and not v:
            if name=='leg' or 'kite' in q: L=sorted(n[:2]); return near(math.sqrt(L[1]**2-L[0]**2),.06)
            if 'box' in q: return near(math.sqrt(sum(z*z for z in n[:3])))
            if 'square has sides' in q: return near(float(n[0])*math.sqrt(2),.06)
            return near(math.sqrt(n[0]**2+n[1]**2),.06)
        if v:
            L=[z for z in re.findall(r'<text[^>]*>(.*?)</text>',v)]; L=[t(z) for z in L]; b,a1,c=L[0],L[1],L[2]
            g=lambda z:float(re.sub('[^\d.]','',z)) if re.search(r'\d',z) else None; b,a1,c=g(b),g(a1),g(c)
            x=math.hypot(a1,b) if c is None else math.sqrt(c*c-(a1 or b)**2); return near(x,.06)
    if name=='converse' and 'missing area' in q:
        L=[t(z) for z in re.findall(r'<text[^>]*>(.*?)</text>',svg)]; g=[None if z=='?' else int(z) for z in L]; return near(g[0]+g[1] if g[2] is None else g[2]-(g[0] or 0)-(g[1] or 0))
    if name=='converse' and 'areas are' in q: n=sorted(nums(q)); return A_==('Yes' if n[0]+n[1]==n[2] else 'No')
    if name=='pythWord' and 'cone' in q: n=nums(q); return near(math.hypot(*n[:2]) if 'How long' in q else math.sqrt(n[1]**2-n[0]**2))
    if name in('fInt','fOrder','fFrac','fDec','fSq'): return near(ex(re.sub(r'(?<![\d)])-(\d+)\^\((\d)\)',r'(0-\1**\2)',e)))
    if name=='fPct': n=nums(q); return near(n[0]*n[1]/100)
    if name=='fRate': n=nums(q); return near(n[0]/n[1] if 'miles' in q else n[1]/n[0])
    if name=='fEval': g=dict((k_,F(v_)) for k_,v_ in re.findall(r'([xy]) = (-?\d+)',q)); return near(ex(e,**g))
    if name in('fLike','fDistS'): f=lambda z:[ex(z,x=F(i)) for i in(2,5,11)]; return [c for c in ch if f(c)==f(e)]==[A_]
    PL=[[float(z) for z in m] for m in re.findall(r'<line clip-path="[^"]+" x1="([-\d.e]+)" y1="([-\d.e]+)" x2="([-\d.e]+)" y2="([-\d.e]+)"',svg)]
    PL=[((-(l[3]-l[1])/(l[2]-l[0])),(11*12-l[1])/12-(-(l[3]-l[1])/(l[2]-l[0]))*(l[0]/12-11)) for l in PL]
    if name=='sysGraph' and PL:
        (m1,b1),(m2,b2)=PL
        if 'How many' in q: return A_==('No solution' if abs(m1-m2)<1e-6 and abs(b1-b2)>.01 else 'One solution')
        x=(b2-b1)/(m1-m2); return abs(x-a[0])<1e-4 and abs(m1*x+b1-a[1])<1e-4
    if PL and name=='readMB': return abs(PL[0][0]-a[0])<1e-4 and abs(PL[0][1]-a[1])<1e-4
    if PL and name=='incDec': return A_==('Increasing' if PL[0][0]>0 else 'Decreasing')
    if PL and name=='writeEq': return [c for c in ch if abs(float(mb(c)[0])-PL[0][0])<1e-4 and abs(float(mb(c)[1])-PL[0][1])<1e-4]==[A_]
    if PL and name=='slopePts': return near(PL[0][0],1e-4)
    if name=='slopePts' and 'Both triangles' in q: n=nums(q); return near(n[2]/n[0]*n[1])
    if name=='estRoot' and 'Which point' in q:
        n=nums(q); C=[float(z) for z in re.findall(r'<circle cx="([\d.]+)"',svg)]; T_=[(float(x_),int(l_)) for x_,l_ in re.findall(r'<text x="([\d.]+)" y="77"[^>]*>(\d+)<',svg)]; f=lambda x:T_[0][1]+(x-T_[0][0])/(T_[-1][0]-T_[0][0])*(T_[-1][1]-T_[0][1]); L=[f(x) for x in C]; i=min(range(4),key=lambda i:abs(L[i]-math.sqrt(n[0]))); return A_=='Point '+'ABCD'[i] and abs(L[i]-math.sqrt(n[0]))<.03
    if name=='estRoot' and 'least to greatest' in q: g=lambda z:float(ex(z)); L=[g(z) for z in A_.split(', ')]; return L==sorted(L) and all(sorted(map(g,c.split(', ')))!=[g(z) for z in c.split(', ')] for c in ch if c!=A_)
    if name=='estRoot' and 'closest' in q: x=float(ex(q.split('closest to ')[1].rstrip('?').replace('²','^(2)').replace('2√5','2*√5').replace('3√2','3*√2'))); return min(ch,key=lambda c:abs(float(c)-x))==A_
    if name=='ratIrr' and 'Which decimal' in q: x=float(ex(q.split('equals ')[1].rstrip('?'))); return min(ch,key=lambda c:abs(float(re.sub('[^\\d.]','',c.replace('…','')))-x))==A_
    if name=='ratIrr' and 'fraction equals' in q:
        m=re.search(r'0\.(\d+?)\1+',q); x=F(int(m[1]),10**len(m[1])-1); return [c for c in ch if ex(c)==x]==[A_]
    if name=='volWord' and 'Cup A' in q: n=nums(q); V=lambda i:(F(1,3) if 'is a cone' in q.split('Cup B')[i] else 1)*n[2*i]**2*n[2*i+1]; return A_==('Cup A' if V(0)>V(1) else 'Cup B') and V(0)!=V(1)
    if name=='compareRate' and 'on the graph' in q:
        C=[(round((float(x_)-12)/18-6,2),round(6-(float(y_)-12)/18,2)) for x_,y_ in re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)"',svg)]; m=(C[1][1]-C[0][1])/(C[1][0]-C[0][0]); mm=mb(e.split(': ')[1])[0]; return A_==('Function A' if m>mm else 'Function B')
    if name=='rateInit' and 'graph' in q:
        C=[((float(x_)-46)/19,10-(float(y_)-12)/19) for x_,y_ in re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)"',svg)]; m=(C[1][1]-C[0][1])/(C[1][0]-C[0][0]); return near(10*C[0][1] if 'initial' in q else 10*m,.02)
    if name=='propRel' and 'graph shows' in q:
        C=[((float(x_)-46)/19,10-(float(y_)-12)/19) for x_,y_ in re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)"',svg)][0]; m=C[1]/C[0]; mm=float(mb(re.search(r'follows (y = .*?)\. Which',q)[1])[0]); return A_==(ch[0] if m>mm else ch[1]) and abs(m-mm)>.1
    if name=='incDec' and 'When is it' in q:
        C=[((float(x_)-46)/19,10-(float(y_)-12)/19) for x_,y_ in re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)"',svg)]; w=1 if 'increasing' in q else -1 if 'decreasing' in q else 0; o=[]
        for i in range(3):
            d=C[i+1][1]-C[i][1]
            if (d>.1)-(d<-.1)==w: o.append(f'From {round(C[i][0])} to {round(C[i+1][0])}')
        return len(o)==1 and A_.startswith(o[0]+' ')
    if name=='zeroNeg' and ch: g=lambda c:float(ex(c)); x=g(q.split('equal to ')[1].rstrip('?')); return [c for c in ch if abs(g(c)-x)<1e-12]==[A_]
    if name=='sciCompare' and 'calculator' in q: m=re.search(r'shows ([\d.]+)E(-?\d+)',q); x=float(m[1])*10**int(m[2]); return [c for c in ch if re.fullmatch(r'[\d.,]+',c) and abs(float(c.replace(',',''))-x)<1e-9*max(1,x)]==[A_]
    if name=='roots' and ch:
        n=nums(e)[-1]; k=3 if '^(3)' in e else 2
        if k==3: return A_==f'One: x = {round(float(n)**(1/3))}'
        S_=lambda c:sorted(float(ex(z.split('=')[1])) for z in re.findall(r'x = [^ ]+',c)); r=math.sqrt(n); return [c for c in ch if [round(z,6) for z in S_(c)]==[round(-r,6),round(r,6)] ]==[A_]
    if name=='lineFit' and v and 'equation' in q: 
        C=[(float(x_),-float(y_)) for x_,y_ in re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)"',svg)]; mx=sum(c[0] for c in C)/len(C); my=sum(c[1] for c in C)/len(C); sl=sum((c[0]-mx)*(c[1]-my) for c in C); return (float(mb(A_)[0])>0)==(sl>0)
    if name=='converse': n=sorted(nums(q)[:3]); return A_==('Yes' if n[0]**2+n[1]**2==n[2]**2 else 'No') and (n[0]+n[1]>n[2] or 'NOT TRI')
    if name in('cyl','cone','sphere','missingDim','volWord'):
        n=nums(q.replace('3.14','PIE').replace('nearest tenth','')); k={'cyl':F(1),'cone':F(1,3),'sphere':F(4,3)}
        pi=3.14 if '3.14' in q else 1; r=None
        if 'multiplied by' in q:
            f=2 if 'doubled' in q else 3 if 'tripled' in q else F(1,2); e_=(3 if name=='sphere' else 0) or (2 if 'radius' in q else 0)+(1 if 'height' in q else 0); return near(F(f)**e_)
        if name=='missingDim' and 'What is its radius' in q and 'sphere' not in q: return near(math.sqrt(n[0]/k['cyl' if 'cylinder' in q else 'cone']/n[1]))
        if name=='missingDim':
            K=k['cyl' if 'cylinder' in q else 'cone' if 'cone' in q else 'sphere']; 
            if K==F(4,3): return near(round((float(n[0]/K))**(1/3),6),1e-4)
            return near(n[0]/K/n[1]**2) if 'radius of' in q else near(math.sqrt(n[0]/K/n[1]))
        if name=='cone' and 'A cylinder has' in q: return near(n[0]/3)
        if name=='volWord':
            if 'fish tank' in q or 'tank' in q: return near(3.14*float(n[0]**2*n[1]),.06)
            if 'full cones' in q: return near(3)
            if 'ball' in q: return near(n[0]**2*n[2]-F(4,3)*n[0]**3)
            if 'silo' in q: return near(n[0]**2*n[1]+F(2,3)*n[0]**3)
            if 'pipe' in q: return near(n[0]*(n[1]**2-n[2]**2))
        if name in k and n:
            R0=n[0]/2 if 'diameter' in q else n[0]; V=k[name]*(R0**3 if name=='sphere' else R0**2*n[1])*(F(1,2) if 'hemisphere' in q else 1); return near(float(V)*pi,.06)
    return None
for u,i,nm,p in A:
    if 'err' in p: bad[i].append(('ERR',p['err'])); continue
    if p.get('fix'): continue
    c=[t(x) for x in p.get('choices') or []]
    if c and (len(set(c))!=len(c)): bad[i].append(('DUP CHOICE',c,t(p['ask'])))
    if c and c.count(t(p['a']))!=1: bad[i].append(('ANSWER NOT IN CHOICES',c,p['a']))
    try: r=T(i,p)
    except Exception as x: r=None; un[i+' EXC '+str(x)[:50]]+=1; unex[i+' EXC '+str(x)[:50]]=(t(p['ask']),t(p.get('eq')),t(p.get('eq2')),p['a']); continue
    if r is None: k=i+' '+re.sub(r'\d+','#',t(p['ask']))[:70]; un[k]+=1; unex[k]=(t(p.get('eq')),p['a']); continue
    done[i]+=1
    if r is not True: bad[i].append((r,t(p['ask']),t(p.get('eq')),t(p.get('eq2')),p['a'],c))
print('checked',sum(done.values()),'of',len(A))
for i,L in bad.items():
    print('\n**',i,len(L)); S={}
    for x in L: S.setdefault(str(x[0])[:18],x)
    for x in S.values(): print('   ',str(x)[:330])
print('\nNOT CHECKED'); 
for k,n in un.most_common(70): print(n,k,'|',str(unex[k])[:150])
