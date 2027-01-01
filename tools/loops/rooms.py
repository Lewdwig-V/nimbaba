"""Judges and tidies rooms with loops, by the live rules. Needs only Python.
  python tools/loops/rooms.py rank ROOM.lua...            plays them with simulated players
  python tools/loops/rooms.py tidy SECONDS PINNED ROOM.lua...  untangles the lines, and writes ROOM_tidy.lua

rank, for each room: "arrows only" is how often a player wins who works out the arrows, turns each right once, and
ignores the loops. It should be 0 except in the first lessons. "luck" is the presses that the luckiest kind of player
needs. 5000 means it never got there. None of this says whether a person can follow the room.

tidy never changes what any arrow can hit, so the puzzle stays the same. PINNED holds the runes to leave where they are,
such as ABCDE for the solved example, or - for none. Look at the result in the game, and run the test: a rune that
wobbles has to be able to change."""
import collections,functools,glob,itertools,math,random,re,sys,time
from concurrent.futures import ProcessPoolExecutor
STEP=[(0,-1),(1,0),(0,1),(-1,0)]
def mex(s):
    m=0
    while m in s:m+=1
    return m
def load(p):
    s=re.sub(r'--.*','',open(p,encoding='utf-8').read())
    w=int(re.search(r'\bw = (\d+)',s)[1]);h=int(re.search(r'\bh = (\d+)',s)[1])
    nodes={a:(int(b),int(c)) for a,b,c in re.findall(r'(\w+) = \{ (\d+), (\d+) \}',s[s.index('nodes'):s.index('bridges')])}
    br=re.findall(r'\{ "(\w+)", "(\w+)"',s[s.index('bridges'):s.index('pivots')])
    pv=[(a,int(b),int(c),int(d)) for a,b,c,d in re.findall(r'from = "(\w+)", pos = \{ (\d+), (\d+) \}, dir = (\d)',s)]
    return dict(w=w,h=h,n=nodes,b=br,p=pv,a=[re.findall(r'"(\w+)"',x) for x in re.findall(r'inputs = \{([^}]*)\}',s)])
def prep(r):
    r['names']=sorted(r['n']);at={p:n for n,p in r['n'].items()};r['t']=[]
    for f,x0,y0,_ in r['p']:
        row={}
        for d in (1,2,3,4):
            x,y=x0,y0;t=None
            while 0<=x<r['w'] and 0<=y<r['h']:
                x+=STEP[d-1][0];y+=STEP[d-1][1]
                if (x,y) in at:t=at[(x,y)];break
            if t!=f:row[d]=t
        r['t'].append(row)
    r['dirs']=list(itertools.product(*[sorted(t) for t in r['t']]));r['o']={}
    for ds in r['dirs']:
        o={n:[] for n in r['n']}
        for a,b in r['b']:o[a].append(b)
        for i,d in enumerate(ds):
            if r['t'][i][d]:o[r['p'][i][0]].append(r['t'][i][d])
        look={n:[a for a in o if n in o[a]] for n in o};r['o'][ds]=(o,look)
    r['wave']={}
    return r
def wave(r,ds,vt,first):
    k=(ds,vt,first)
    if k in r['wave']:return r['wave'][k]
    o,look=r['o'][ds];v=dict(zip(r['names'],vt));front=[first];n=0;seen=set();res=None
    while True:
        ch=[(x,m) for x in front if (m:=mex({v[y] for y in o[x]}))!=v[x]]
        if not ch:res=(tuple(v[x] for x in r['names']),n);break
        for x,m in ch:v[x]=m
        n+=1;front=sorted({a for x,_ in ch for a in look[x]});kk=(tuple(v.values()),tuple(front))
        if kk in seen:res=(None,n);break
        seen.add(kk)
    r['wave'][k]=res;return res
def rests(r,ds):
    """every way these arrows can be at rest"""
    o,_=r['o'][ds];names=r['names'];out=[];v={}
    def cyc():
        # order: evaluate what is forced, branch on the rest
        while True:
            g=[n for n in names if n not in v and all(x in v for x in o[n])]
            if not g:return
            for n in g:v[n]=mex({v[x] for x in o[n]})
    def go():
        nonlocal v
        cyc()
        free=[n for n in names if n not in v]
        if not free:
            if all(v[n]==mex({v[x] for x in o[n]}) for n in names):out.append(tuple(v[n] for n in names))
            return
        keep=dict(v);n=free[0]
        for g in range(len(o[n])+1):
            v=dict(keep);v[n]=g;go()
        v=keep
    go();return sorted(set(out))
def altar(r,vt,A=None):
    ix={n:i for i,n in enumerate(r['names'])}
    return [functools.reduce(lambda a,b:a^b,[vt[ix[n]] for n in a]) for a in (A or r['a'])]
def explore(r,ds,vt,A=None,only=False):
    S={(ds,vt):0};q=collections.deque(S);wins={};endless=turns=longest=0
    while q:
        k=q.popleft();d,v=k
        if not any(altar(r,v,A)):
            wins[k]=S[k]
            if only and len({w[0] for w in wins})>1:return None
            continue
        for i in range(len(d)):
            for e in r['t'][i]:
                if e==d[i]:continue
                nd=d[:i]+(e,)+d[i+1:];nv,n=wave(r,nd,v,r['p'][i][0]);turns+=1
                if nv is None:endless+=1;continue
                longest=max(longest,n)
                if (nd,nv) not in S:S[(nd,nv)]=S[k]+1;q.append((nd,nv))
    return dict(boards=len(S),wins=sorted({w[0] for w in wins}),turns=min(wins.values(),default=None),endless=endless,all=turns,longest=longest,
        order=len({s[0] for s in S if s not in wins}&{w[0] for w in wins}))
def loadv(p):
    r=load(p);s=re.sub(r'--.*','',open(p,encoding='utf-8').read());b=s[s.index('bridges'):s.index('pivots')]
    r['via']={}
    for m in re.finditer(r'\{ "(\w+)", "(\w+)"(?:, via = \{((?: \{ \d+, \d+ \},?)+) \})?',b):
        r['via'][(m[1],m[2])]=[(int(x),int(y)) for x,y in re.findall(r'\{ (\d+), (\d+) \}',m[3] or '')]
    s0=s[s.index('altars'):s.index('nodes')];r['ap']=[(int(x),int(y)) for x,y in re.findall(r'pos = \{ (\d+), (\d+) \}',s0)]
    m=re.search(r'tile = (\d+)',s);r['tile']=int(m[1]) if m else 24;return r
def dist(p,a,b):
    ax,ay=a;bx,by=b;dx,dy=bx-ax,by-ay;L=dx*dx+dy*dy
    t=max(0,min(1,((p[0]-ax)*dx+(p[1]-ay)*dy)/L)) if L else 0
    return ((p[0]-ax-t*dx)**2+(p[1]-ay-t*dy)**2)**.5
def cross(p,q,a,b):
    o=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    return o(p,q,a)*o(p,q,b)<0 and o(a,b,p)*o(a,b,q)<0
def overlap(p,q,a,b):
    dx,dy=q[0]-p[0],q[1]-p[1]
    if dx*(b[1]-a[1])-dy*(b[0]-a[0]) or dx*(a[1]-p[1])-dy*(a[0]-p[0]):return False
    L=dx*dx+dy*dy;t=sorted(((x[0]-p[0])*dx+(x[1]-p[1])*dy)/L for x in(a,b));return min(1,t[1])-max(0,t[0])>1e-6
def faults(r):
    k=16/r['tile'];N=r['n'];F=0;W,H=r['w'],r['h'];pts=list(N.values())+[p[1:3] for p in r['p']]+r['ap']
    if len(set(pts))<len(pts):return 99
    if any(not(0<=x<W and 0<=y<H) for x,y in pts):return 99
    # the name sits at the bottom left
    segs=[]
    for (a,b) in r['b']:
        L=[N[a]]+r['via'].get((a,b),[])+[N[b]];segs+=[(L[i],L[i+1],{N[a],N[b]},'b') for i in range(len(L)-1)]
    for i,A in enumerate(r['a']):
        for n in A:segs.append((N[n],r['ap'][i],{N[n],r['ap'][i]},'a'))
    for i,(f,x,y,_) in enumerate(r['p']):
        segs.append((N[f],(x,y),{N[f],(x,y)},'s'))
        for d,t in r['t'][i].items():
            e=N[t] if t else (x+STEP[d-1][0],y+STEP[d-1][1]);segs.append(((x,y),e,{(x,y)}|({e} if t else set()),'p%d'%i))
    for a,b,own,kind in segs:
        if (abs(a[0]-b[0])+abs(a[1]-b[1]))<(3 if kind=='a' else 2) and not (kind[0]=='p' and b not in pts):F+=1
        for n in N.values():
            if n not in own and dist(n,a,b)<.95*k:F+=1
        for q in r['p']:
            if q[1:3] not in own and dist(q[1:3],a,b)<.6*k:F+=1
        for q in r['ap']:
            if q not in own and dist(q,a,b)<1.5*k:F+=1
    for i in range(len(segs)):
        for j in range(i):
            a,b,_,u=segs[i];c,d,_,v=segs[j]
            if u==v and u[0]=='p':continue
            if overlap(a,b,c,d):F+=1
            elif cross(a,b,c,d) and not(u[0]=='p' and v[0]=='p'):F+=.34
    for i,p in enumerate(pts):
        for q in pts[:i]:
            m=max(abs(p[0]-q[0]),abs(p[1]-q[1]));F+=m<2*k*(1 if p not in r['ap'] and q not in r['ap'] else 1.5)
    return round(F,2)
def start(r,f):
    s=re.sub(r'--.*','',open(f,encoding='utf-8').read());m=re.search(r'shapes = \{([^}]*)\}',s)
    sh={a:int(b) for a,b in re.findall(r'(\w+) = (\d+)',m[1])} if m else {}
    ds=tuple(p[3] for p in r['p']);o,_=r['o'][ds];v=dict(sh)
    while len(v)<len(o):
        for n in o:
            if n not in v and all(x in v for x in o[n]):v[n]=mex({v[x] for x in o[n]})
    return ds,tuple(v[n] for n in r['names'])
PL=dict(random={},altar=dict(altar=1),pieces=dict(pieces=1),steady=dict(steady=1),picky=dict(picky=1),pickyaltar=dict(picky=1,altar=1),pickypieces=dict(picky=1,pieces=1))
LIMIT=5000
def room(f):
    rnd=random.Random(7);r=prep(loadv(f));s0=start(r,f);ix={n:k for k,n in enumerate(r['names'])}
    go={}  # every board: its turns
    D={s0:0};q=collections.deque([s0]);wins={}
    while q:
        k=q.popleft();d,v=k
        if not any(altar(r,v)):wins[k]=D[k];continue
        go[k]={}
        for p in range(len(d)):
            for e in r['t'][p]:
                if e==d[p]:continue
                nd=d[:p]+(e,)+d[p+1:];nv,_=wave(r,nd,v,r['p'][p][0]);t=None if nv is None else (nd,nv);go[k][p,e]=t
                if t and t not in D:D[t]=D[k]+1;q.append(t)
    need=[n for a in r['a'] for n in a];wv=[w_[1] for w_ in wins]
    A={k:altar(r,k[1]) for k in D}
    left={k:sum(bin(x).count('1') for x in A[k]) for k in D};emp={k:A[k].count(0) for k in D}
    pie={k:max(sum(k[1][ix[n]]==v[ix[n]] for n in need) for v in wv) for k in D}
    # boards that can still win
    back=collections.defaultdict(list)
    for k,m in go.items():
        for t in m.values():
            if t:back[t].append(k)
    ok=set(wins);st=list(wins)
    while st:
        for b in back[st.pop()]:
            if b not in ok:ok.add(b);st.append(b)
    res={}
    for name,P in PL.items():
        if 'steady' in P and len(r['a'])<2:continue
        tot=0;N=300
        for _ in range(N):
            k=s0;n=0
            while k not in wins and n<LIMIT:
                if k not in ok and rnd.random()<.1:k=s0;n+=1;continue
                (p,e),t=rnd.choice(list(go[k].items()));n+=1
                if t is None or 'picky' in P and r['t'][p][e] is None:n+=1;continue
                if ('altar' in P and left[t]>left[k] or 'pieces' in P and pie[t]<pie[k] or 'steady' in P and emp[t]<emp[k]) and rnd.random()>.05:n+=1;continue
                k=t
            tot+=n
        res[name]=round(tot/N)
    # World 1 thinker: works out the final arrows, sets each once, in any order.
    goal=[w_[0] for w_ in wins][0];wrong=[p for p in range(len(goal)) if goal[p]!=s0[0][p]];good=al=0
    for o in itertools.permutations(wrong):
        k=s0;al+=1
        for p in o:
            k=go[k][p,goal[p]] if k in go else k
            if k is None:break
            if k in wins:break
        good+=k in wins
    return f,len(r['p']),len(r['dirs']),len(D),min(wins.values()),len(wrong),good/al if wrong else 0,len(D)-len(ok),min(res.values()),res
def segs(r):
    N=r['n'];S=[]
    for (a,b) in r['b']:
        L=[N[a]]+r['via'].get((a,b),[])+[N[b]];S+=[(L[i],L[i+1]) for i in range(len(L)-1)]
    for i,A in enumerate(r['a']):S+=[(N[n],r['ap'][i]) for n in A]
    for i,(f,x,y,_) in enumerate(r['p']):
        S.append((N[f],(x,y)))
        S+=[((x,y),N[t] if t else (x+STEP[d-1][0],y+STEP[d-1][1])) for d,t in r['t'][i].items()]
    return S
def sharp(S):
    c=0
    for i,(a,b) in enumerate(S):
        for (p,q) in S[:i]:
            for u,v in((a,b),(b,a)):
                for s,t in((p,q),(q,p)):
                    if u==s and v!=t:
                        A=abs(math.degrees(math.atan2(v[1]-u[1],v[0]-u[0])-math.atan2(t[1]-s[1],t[0]-s[0])))%360;A=min(A,360-A)
                        if A<24:c+=(24-A)/24+.4
                    elif u==s and v==t:c+=1.5
    return c
def corner(r,S):
    pts=list(r['n'].values())+[p[1:3] for p in r['p']]+r['ap'];best=9
    for x0,y0 in((0,10),(11,10),(0,0),(11,0)):
        c=sum(x0-1<=x<=x0+7 and y0-.5<=y<=y0+1.5 for x,y in pts)
        for a,b in S:
            for k in range(13):
                x=a[0]+(b[0]-a[0])*k/12;y=a[1]+(b[1]-a[1])*k/12
                if x0-.7<x<x0+7.5 and y0-.5<y<y0+1.6:c+=1;break
        best=min(best,c)
    return best
def cost(r):
    F=faults(r)
    if F>=99:return 1e3
    S=segs(r);diag=sum(a[0]!=b[0] and a[1]!=b[1] for a,b in S)
    return 3*F+.8*sum(abs(a[0]-b[0])+abs(a[1]-b[1])<3 for a,b in S[:len(S)-4*len(r['p'])] )+4*sum(not(1<=x<=17 and 1<=y<=10) for x,y in r['ap'])+2*sharp(S)+1.5*min(corner(r,S),4)+.12*diag+.01*sum(math.dist(a,b) for a,b in S)+.5*sum(len(v)>2 for v in r['via'].values())*0
def light(r):
    at={p:n for n,p in r['n'].items()};T=[]
    for f,x0,y0,_ in r['p']:
        row={};home=0
        for d in(1,2,3,4):
            x,y=x0,y0;t=None
            while 0<=x<r['w'] and 0<=y<r['h']:
                x+=STEP[d-1][0];y+=STEP[d-1][1]
                if (x,y) in at:t=at[(x,y)];break
            if t!=f:row[d]=t
        T.append(row)
    return T
def tidy(job):
    f,seed,secs,LK=job;rng=random.Random(seed);r=loadv(f);prep(r);T=[dict(t) for t in r['t']];r={k:r[k] for k in('w','h','n','b','p','a','ap','via','tile','t')}
    cur=cost(r);best=(cur,r);t0=time.time()
    while (e:=time.time()-t0)<secs:
        q=dict(r,n=dict(r['n']),p=list(r['p']),ap=list(r['ap']),via=dict(r['via']))
        for _ in range(rng.choice((1,1,2))):
            k=rng.random()
            if k<.45:
                n=rng.choice([m for m in sorted(q['n']) if m not in LK]);x,y=q['n'][n];X,Y=(x+rng.randint(-2,2),y+rng.randint(-2,2)) if rng.random()<.7 else (rng.randrange(19),rng.randrange(12));q['n'][n]=(X,Y)
                q['p']=[(a,X if px==x else px,Y if px!=x else py,d) if a==n else (a,px,py,d) for a,px,py,d in q['p']]
                for e_ in list(q['via']):
                    if n in e_:q['via'].pop(e_)
            elif k<.65:
                i=rng.randrange(len(q['p']));a,x,y,d=q['p'][i];X,Y=q['n'][a]
                if x==X:y+=rng.randint(-2,2)
                else:x+=rng.randint(-2,2)
                q['p'][i]=(a,x,y,d)
            elif k<.75:
                if LK:continue
                i=rng.randrange(len(q['ap']));x,y=q['ap'][i];q['ap'][i]=(x+rng.randint(-1,1),y+rng.randint(-1,1))
            else:
                e_=rng.choice(q['b']);
                if e_[0] in LK:continue
                a,b=q['n'][e_[0]],q['n'][e_[1]];c=rng.randrange(4)
                if a[0]!=b[0] and a[1]!=b[1]:
                    v=[[],[(a[0],b[1])],[(b[0],a[1])],[]][c]
                else:
                    s=1 if c&1 else -1
                    if c<2:v=[]
                    elif a[0]==b[0] and abs(a[1]-b[1])>2:g=1 if b[1]>a[1] else -1;v=[(a[0]+s,a[1]+g),(a[0]+s,b[1]-g)]
                    elif a[1]==b[1] and abs(a[0]-b[0])>2:g=1 if b[0]>a[0] else -1;v=[(a[0]+g,a[1]+s),(b[0]-g,a[1]+s)]
                    else:v=[]
                q['via'][e_]=v
        if any(not(0<=x<19 and 0<=y<12) for v in list(q['via'].values())+[list(q['n'].values()),q['ap'],[p[1:3] for p in q['p']]] for x,y in v):continue
        if any(p[1:3]==q['n'][p[0]] for p in q['p']):continue
        if light(q)!=T:continue
        q['t']=T;c=cost(q);h=2.5*(1-e/secs)+.03
        if c<=cur or rng.random()<math.exp((cur-c)/h):
            r,cur=q,c
            if c<best[0]:best=(c,q)
    return f,best
def save(f,r,c):
    s=open(f).read();P=lambda p:'{ %d, %d }'%tuple(p);sh=re.search(r'shapes = .*',s)[0]
    L=[s.split('\n')[0],'return {','    name = "Try",','    tile = 16,','    w = 19,','    h = 12,','    altars = { '+', '.join('{ pos = %s, inputs = { %s } }'%(P(r['ap'][i]),', '.join('"%s"'%x for x in a)) for i,a in enumerate(r['a']))+' },','    nodes = {']
    L+=[f'        {k} = {P(v)},' for k,v in r['n'].items()]+['    },','    bridges = {']
    for b in r['b']:
        v=r['via'].get(b);L.append(f'        {{ "{b[0]}", "{b[1]}"'+(', via = { '+', '.join(map(P,v))+' }' if v else '')+' },')
    L+=['    },','    '+sh,'    pivots = {']+[f'        {{ from = "{a}", pos = {P((x,y))}, dir = {d} }},' for a,x,y,d in r['p']]+['    },','}','']
    open(f[:-4]+'_tidy.lua','w',newline='\n').write('\n'.join(L))
if __name__=='__main__':
    if len(sys.argv)<3 or sys.argv[1] not in('rank','tidy'):sys.exit(__doc__)
    names=lambda a:[f for x in a for f in(glob.glob(x) or [x])]
    with ProcessPoolExecutor() as ex:
        if sys.argv[1]=='rank':
            for x in sorted(ex.map(room,names(sys.argv[2:])),key=lambda x:x[8]):
                print('%-36s pivots %d boards %4d turns %d arrows only %3.0f%% luck %4d | %s'%(x[0][-36:],x[1],x[3],x[4],x[6]*100,x[8],' '.join('%s %d'%y for y in x[9].items())))
        else:
            secs=float(sys.argv[2]);pin=sys.argv[3].strip('-');best={}
            for f,b in ex.map(tidy,[(f,s,secs,pin) for f in names(sys.argv[4:]) for s in range(4)]):
                if f not in best or b[0]<best[f][0]:best[f]=b
            for f,(c,r) in best.items():save(f,r,c);print(f,'faults',faults(r))
