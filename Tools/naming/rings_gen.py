import json, math, statistics, sys, itertools
sys.path.insert(0,'/Users/cew/Projects/ios/InProduction/Organic Games/Tools/naming')
from name import branch, MULT, alphakey
R=json.load(open('rings.json'))
PAR=["","methane","ethane","propane","butane","pentane","hexane","heptane","octane","nonane","decane"]
LAB={"CH3":"methyl","H3C":"methyl","CH2CH3":"ethyl"}
def adj(n,B):
    A={i:set() for i in range(n)}
    for a,b,_ in B: A[a].add(b); A[b].add(a)
    return A
def cycles(A):
    out=set()
    def dfs(start,cur,path):
        for y in A[cur]:
            if y==start and len(path)>2: out.add(tuple(path))
            elif y not in path and y>start: dfs(start,y,path+[y])
    for s in A: dfs(s,s,[s])
    return [list(c) for c in out]
def gname(A,r,p,labels,rings):
    if str(r) in labels: return LAB[labels[str(r)][0]]
    for c in rings:
        if r in c: return "cyclo"+PAR[len(c)][:-3]+"yl"
    return branch(A,r,p)
def fmt(gs,parent,stereo,single):
    parts=[]
    for locs,nm in gs:
        parts.append(("" if single else ",".join(map(str,locs))+"-")+MULT[len(locs)]+nm)
    n="-".join(parts)+parent
    return (stereo+"-" if stereo else "")+n
out=[]; fixes=[]
for mid,m in R.items():
    V=m['V']; B=m['B']; labels=m['labels']; A=adj(len(V),B)
    cs=cycles(A); big=max(cs,key=len); assert sum(1 for c in cs if len(c)==len(big))==2  # both directions
    ringset=set(big); others=[c for c in cs if set(c)!=ringset]
    # cyclic order
    order=[big[0]]
    while len(order)<len(big): order.append(next(y for y in A[order[-1]] if y in ringset and y not in order))
    n=len(order)
    def subs(seq):
        return [(i+1,gname(A,y,x,labels,others)) for i,x in enumerate(seq) for y in A[x] if y not in ringset]
    def groups(sb):
        g={}
        for loc,nm in sb: g.setdefault(nm,[]).append(loc)
        return sorted(((sorted(l),nm) for nm,l in g.items()),key=lambda t:alphakey(t[1]))
    def rank(sb):
        return (sorted(l for l,_ in sb),[l for ls,_ in groups(sb) for l in ls])
    seqs=[]
    for k in range(n):
        for dirn in (1,-1):
            seqs.append([order[(k+dirn*i)%n] for i in range(n)])
    seqs=[s for s in seqs if any(y not in ringset for y in A[s[0]])]
    best=min(rank(subs(s)) for s in seqs); good=[s for s in seqs if rank(subs(s))==best]
    st=[s for *_,s in B if s!='s']
    stereo=None if not st else ("cis" if st[0]==st[1] else "trans")
    single=len(subs(good[0]))==1
    gs=groups(subs(good[0])); parent="cyclo"+PAR[n]
    name=fmt(gs,parent,stereo,single)
    print(f"{mid:6} {name:38} book {m['name']:38} {'OK' if name==m['name'] else 'DIFF'} numberings={len(good)}")
    # wrong names
    if not single:
        far=min((s for s in seqs if s[0]==good[0][0] and s not in good),key=lambda s:rank(subs(s)))
        fixes.append((mid,"ringNumber",fmt(groups(subs(far)),parent,stereo,False)))
    if stereo: fixes.append((mid,"stereo",fmt(gs,parent,"trans" if stereo=="cis" else "cis",single)))
    out.append(dict(id=mid,src=m['src'],name=name,parent=parent,V=V,B=B,labels=labels,ring=order,chains=good,groups=gs,stereo=stereo,single=single))
base={"6-13b":"2-cyclopentylpropane","6-13c":"cycloheptylcyclopropane","6-14c":"cyclobutylcyclopropane","6-4c":"1-cyclopentyl-2-methylpropane"}
for k,v in base.items(): fixes.append((k,"base",v))
for f in fixes: print(f)
# Swift
L=["// Generated (scratchpad cyc/gen_rings.py, 2026-12-07): the book's named cycloalkane drawings (Figures 6.11 and 6.12,",
   "// answer key 6.4c, 6.13, 6.14 a and c), traced from the PDF's vector drawings with wedges, dashes and text labels.",
   "// Names computed by the same rules and checked against the book.","",
   "let ringMolecules: [AlkaneMol] = ["]
def sw(l): return "["+", ".join(str(x) for x in l)+"]"
for o in out:
    V=o['V']; B=o['B']
    bl=statistics.median(math.dist(V[a],V[b]) for a,b,s in B if str(a) not in o['labels'] and str(b) not in o['labels'])
    x0=min(p[0] for p in V); y0=min(p[1] for p in V)
    P=[(round((x-x0)/bl,3),round((y-y0)/bl,3)) for x,y in V]
    sty={'s':0,'w':1,'h':2}
    labs=", ".join(f'{k}: ("{v[0].replace("H2","H₂").replace("H3","H₃")}", {v[1]})' for k,v in sorted(o['labels'].items(),key=lambda t:int(t[0])))
    L.append(f'    AlkaneMol(id: "{o["id"]}", source: "{o["src"]}", name: "{o["name"]}", parent: "{o["parent"]}",')
    L.append(f'              atoms: [{", ".join(f"({x}, {y})" for x,y in P)}],')
    L.append(f'              bonds: [{", ".join(f"({a}, {b})" for a,b,s in B)}],')
    L.append(f'              chains: [{", ".join(sw(p) for p in o["chains"])}],')
    L.append(f'              candidates: [],')
    gtxt=", ".join("(" + sw(l) + ', "' + nm + '")' for l,nm in o['groups'])
    L.append(f'              groups: [{gtxt}],')
    L.append(f'              ring: {sw(o["ring"])}, styles: {sw([sty[s] for *_,s in B])},')
    L.append(f'              labels: [{labs if labs else ":"}], stereo: {chr(34)+o["stereo"]+chr(34) if o["stereo"] else "nil"}),')
L.append("]"); L.append("")
L.append("/// Ring names a student might write, each with its one mistake")
L.append("let ringFixes: [AlkaneFix] = [")
for mid,k,w in fixes: L.append(f'    AlkaneFix(mol: "{mid}", mistake: .{k}, wrong: "{w}"),')
L.append("]")
open('AlkaneRingData.swift','w').write("\n".join(L)+"\n")
