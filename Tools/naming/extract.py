import fitz, math, json, sys
d=fitz.open('/Users/cew/Downloads/Wallace_Organic_Chem.pdf')
def comps(pno, want):
    pg=d[pno-1]; segs=[]
    import numpy as np
    for dr in pg.get_drawings():
        c=dr.get("color") or dr.get("fill")
        if c is None: continue
        red = c[0]>0.6 and c[1]<0.4
        blk = max(c)<0.35
        if (want=="red" and not red) or (want=="black" and not blk): continue
        pts=[]
        for it in dr["items"]:
            if it[0]=="l": pts += [(it[1].x,it[1].y),(it[2].x,it[2].y)]
            elif it[0]=="re": r=it[1]; pts += [(r.x0,r.y0),(r.x1,r.y0),(r.x0,r.y1),(r.x1,r.y1)]
        if len(pts)<2: continue
        P=np.array(pts); m=P.mean(0); u,sv,vt=np.linalg.svd(P-m)
        a=(P-m)@vt[0]; w=np.ptp((P-m)@vt[1])
        if w>1.6 or np.ptp(a)<3: continue
        p=tuple(m+a.min()*vt[0]); q=tuple(m+a.max()*vt[0])
        segs.append((p,q))
    # vertices
    V=[]
    def vid(p):
        for i,v in enumerate(V):
            if math.dist(v,p)<1.8: return i
        V.append(p); return len(V)-1
    E=set()
    for p,q in segs:
        a,b=vid(p),vid(q)
        if a!=b: E.add((min(a,b),max(a,b)))
    # components
    par=list(range(len(V)))
    def f(x):
        while par[x]!=x: par[x]=par[par[x]]; x=par[x]
        return x
    for a,b in E: par[f(a)]=f(b)
    groups={}
    for i in range(len(V)): groups.setdefault(f(i),[]).append(i)
    out=[]
    for g in groups.values():
        es=[(a,b) for a,b in E if a in g]
        xs=[V[i][0] for i in g]; ys=[V[i][1] for i in g]
        out.append(dict(verts={i:V[i] for i in g}, edges=es, box=(min(xs),min(ys),max(xs),max(ys))))
    return pg,out
if __name__=="__main__":
    pg,cs=comps(int(sys.argv[1]), sys.argv[2])
    words=pg.get_text("words")
    for c in sorted(cs,key=lambda c:(round(c['box'][1]/40),c['box'][0])):
        x0,y0,x1,y1=c['box']
        if len(c['verts'])<3: continue
        below=[w[4] for w in words if w[1]>y1 and w[1]<y1+30 and w[0]<x1+40 and w[2]>x0-40]
        print(len(c['verts']),len(c['edges']),[round(v) for v in c['box']],' '.join(below)[:90])
