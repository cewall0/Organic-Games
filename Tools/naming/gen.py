import json, statistics, math, sys
sys.path.insert(0,'.')
from name import *
items=json.load(open('items.json'))
out=["// Generated (scratch nm/gen.py, 2026-12-06): the answer-key alkanes of 6.2, 6.3, 6.5 and the 6.2.3 example,",
     "// traced from the book's vector drawings (atoms in bond lengths, y down), with every acceptable base chain",
     "// (oriented from carbon #1) and the book's name. Names checked against the answer key.",
     "","let alkaneMolecules: [AlkaneMol] = ["]
fixes=[]
for it in items:
    pts=it['pts']; E=[tuple(e) for e in it['E']]
    bl=statistics.median(math.dist(pts[a],pts[b]) for a,b in E)
    x0=min(p[0] for p in pts); y0=min(p[1] for p in pts)
    P=[(round((x-x0)/bl,3),round((y-y0)/bl,3)) for x,y in pts]
    r=analyze(len(pts),E); A=r['A']
    good=r['good']; cand=r['cand']
    gs=groups(subs(A,good[0]))
    def sw(l): return "["+", ".join(str(x) for x in l)+"]"
    out.append(f'    AlkaneMol(id: "{it["id"]}", source: "{it["src"]}", name: "{r["name"]}", parent: "{PARENT[r["L"]]}",')
    out.append(f'              atoms: [{", ".join(f"({x}, {y})" for x,y in P)}],')
    out.append(f'              bonds: [{", ".join(f"({a}, {b})" for a,b in E)}],')
    out.append(f'              chains: [{", ".join(sw(p) for p in good)}],')
    out.append(f'              candidates: [{", ".join(sw(p) for p in cand)}],')
    gtxt=", ".join("(" + sw(l) + ', "' + nm + '")' for l,nm in gs)
    out.append(f'              groups: [{gtxt}]),')
    # wrong names a student might write
    name=r['name']; L=r['L']
    rev=fmt(groups(subs(A,good[0][::-1])),PARENT[L])
    if it["id"]=="6-2d": rev=name
    if rev!=name: fixes.append((it['id'],"end",rev))
    if len(gs)>=2 and it['id']!='6-2d':
        w=fmt(list(reversed(gs)),PARENT[L])
        if w!=name: fixes.append((it['id'],"alpha",w))
    if any(len(l)>=2 for l,_ in gs) and it['id']!='6-2d':
        w="-".join(f"{l[0]}-{MULT[len(l)]}{nm}" for l,nm in gs)+PARENT[L]
        fixes.append((it['id'],"locant",w))
    leaves=[i for i in A if len(A[i])==1]
    import itertools
    short=[path(A,s,t) for s,t in itertools.permutations(leaves,2)]
    short=[p for p in short if len(p)<L and all(nm is not None for _,nm in subs(A,p)) and len(p)>=4]
    if short and it['id']!='6-2d':
        Ls=max(len(p) for p in short)
        sp=[p for p in short if len(p)==Ls]
        bestp=min(sp,key=lambda p:(-len(subs(A,p)),rank(subs(A,p))))
        w=fmt(groups(subs(A,bestp)),PARENT[Ls])
        fixes.append((it['id'],"chain",w))
out.append("]")
out.append("")
out.append("/// Names a student might write for these molecules, each with its one mistake")
out.append("let alkaneFixes: [AlkaneFix] = [")
for mid,k,w in fixes: out.append(f'    AlkaneFix(mol: "{mid}", mistake: .{k}, wrong: "{w}"),')
out.append("]")
open('AlkaneData.swift','w').write("\n".join(out)+"\n")
print(len(items),"mols",len(fixes),"fixes")
for f in fixes: print(f)
