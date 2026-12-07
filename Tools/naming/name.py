import itertools
PARENT={3:"propane",4:"butane",5:"pentane",6:"hexane",7:"heptane",8:"octane",9:"nonane",10:"decane",11:"undecane",12:"dodecane"}
MULT={1:"",2:"di",3:"tri",4:"tetra",5:"penta",6:"hexa"}
def adj(n,E):
    A={i:set() for i in range(n)}
    for a,b in E: A[a].add(b); A[b].add(a)
    return A
def path(A,s,t):
    prev={s:None}; q=[s]
    while q:
        x=q.pop(0)
        for y in A[x]:
            if y not in prev: prev[y]=x; q.append(y)
    p=[t]
    while p[-1]!=s: p.append(prev[p[-1]])
    return p[::-1]
def branch(A,r,p):
    # subtree atoms rooted at r away from p
    kids=lambda x,par:[y for y in A[x] if y!=par]
    size=0; st=[(r,p)]
    while st:
        x,par=st.pop(); size+=1; st+= [(y,x) for y in kids(x,par)]
    k=kids(r,p)
    if size==1: return "methyl"
    if size==2: return "ethyl"
    if size==3: return "isopropyl" if len(k)==2 else "propyl"
    if size==4:
        if len(k)==3: return "tert-butyl"
        if len(k)==2: return "sec-butyl"
        kk=kids(k[0],r)
        return "isobutyl" if len(kk)==2 else "butyl"
    return None
def alphakey(s): return s.replace("tert-","").replace("sec-","")
def subs(A,chain):
    cs=set(chain); out=[]
    for i,x in enumerate(chain):
        for y in A[x]:
            if y not in cs: out.append((i+1,branch(A,y,x)))
    return out
def groups(sb):
    g={}
    for loc,nm in sb: g.setdefault(nm,[]).append(loc)
    return sorted(((sorted(l),nm) for nm,l in g.items()), key=lambda t:alphakey(t[1]))
def fmt(gs,parent,order=None):
    parts=[]
    for locs,nm in gs:
        parts.append(",".join(map(str,locs))+"-"+MULT[len(locs)]+nm)
    return "-".join(parts)+parent if parts else parent
def rank(sb):
    locs=sorted(l for l,_ in sb)
    alpha=[l for locs_,nm in groups(sb) for l in locs_]   # locants in citation order
    return (locs, alpha)
def analyze(n,E):
    A=adj(n,E)
    leaves=[i for i in A if len(A[i])==1]
    paths=[path(A,s,t) for s,t in itertools.permutations(leaves,2)]
    L=max(len(p) for p in paths)
    longest=[p for p in paths if len(p)==L]
    ns=lambda p:len(subs(A,p))
    m=max(ns(p) for p in longest)
    cand=[p for p in longest if ns(p)==m]
    for p in cand:
        if any(nm is None for _,nm in subs(A,p)): raise Exception("complex")
    best=min(rank(subs(A,p)) for p in cand)
    good=[p for p in cand if rank(subs(A,p))==best]
    name=fmt(groups(subs(A,good[0])),PARENT[L])
    assert all(fmt(groups(subs(A,p)),PARENT[L])==name for p in good)
    return dict(A=A,L=L,longest=longest,cand=cand,good=good,name=name,maxsubs=m)
