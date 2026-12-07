import fitz, math, json, numpy as np
d=fitz.open('/Users/cew/Downloads/Wallace_Organic_Chem.pdf')
MOLS={ # id: (page, box, src, book name)
 "6-11":(165,(325,375,425,457),"Figure 6.11","1,3-dimethylcyclohexane"),
 "6-12c":(165,(180,522,290,572),"Figure 6.12","cis-1,3-dimethylcyclopentane"),
 "6-12t":(165,(320,522,440,572),"Figure 6.12","trans-1,3-dimethylcyclopentane"),
 "6-13a":(668,(105,415,192,474),"6.13","cis-1,2-diethylcyclohexane"),
 "6-13b":(668,(205,422,290,468),"6.13","isopropylcyclopentane"),
 "6-13c":(668,(325,422,405,470),"6.13","cyclopropylcycloheptane"),
 "6-14a":(668,(110,572,200,632),"6.14","trans-1-ethyl-3-propylcyclohexane"),
 "6-14c":(668,(120,655,180,692),"6.14","cyclopropylcyclobutane"),
 "6-4c":(667,(285,368,368,425),"6.4","isobutylcyclopentane"),
}
def shapes(pg,R):
    out=[]
    for dr in pg.get_drawings():
        if dr['type']!='f' or not R.contains(dr['rect']): continue
        pts=[]
        for it in dr['items']:
            if it[0]=='l': pts+=[(it[1].x,it[1].y),(it[2].x,it[2].y)]
            elif it[0]=='re': r=it[1]; pts+=[(r.x0,r.y0),(r.x1,r.y0),(r.x0,r.y1),(r.x1,r.y1)]
        if len(pts)>=3: out.append(np.array(pts))
    return out
def axis(P):
    m=P.mean(0); u,s,vt=np.linalg.svd(P-m); a=(P-m)@vt[0]; b=(P-m)@vt[1]
    return m,vt[0],a,b
res={}
for mid,(p,box,src,name) in MOLS.items():
    pg=d[p-1]; R=fitz.Rect(*box)
    segs=[]; dashes=[]
    for P in shapes(pg,R):
        m,v,a,b=axis(P); L=np.ptp(a); w=np.ptp(b)
        if L<6: dashes.append((m,L)); continue
        p0=m+a.min()*v; p1=m+a.max()*v
        if w<=1.7: segs.append((tuple(p0),tuple(p1),'s')); continue
        # wedge: which end is narrow
        lo=b[a<a.min()+L*0.25]; hi=b[a>a.max()-L*0.25]
        nar,wid=(p0,p1) if np.ptp(lo)<np.ptp(hi) else (p1,p0)
        segs.append((tuple(nar),tuple(wid),'w'))
    # hashes
    used=[False]*len(dashes)
    for i in range(len(dashes)):
        if used[i]: continue
        grp=[i]; used[i]=True; ch=True
        while ch:
            ch=False
            for j in range(len(dashes)):
                if not used[j] and any(np.linalg.norm(dashes[j][0]-dashes[k][0])<3.5 for k in grp): grp.append(j); used[j]=True; ch=True
        if len(grp)<3: continue
        g=sorted(grp,key=lambda k:dashes[k][1])
        C=np.array([dashes[k][0] for k in grp]); m,v,a,b=axis(C)
        e0=m+a.min()*v; e1=m+a.max()*v
        small=dashes[g[0]][0]
        nar,wid=(e0,e1) if np.linalg.norm(e0-small)<np.linalg.norm(e1-small) else (e1,e0)
        # extend narrow end a bit toward the ring atom (dash spacing ~2)
        segs.append((tuple(nar),tuple(wid),'h'))
    V=[]
    def vid(q,tol=3.2):
        for i,v in enumerate(V):
            if math.dist(v,q)<tol: return i
        V.append(q); return len(V)-1
    B=[]
    for a_,b_,s in segs:
        i,j=vid(a_),vid(b_,5.5 if s!="s" else 3.2)
        if i!=j and not any({i,j}=={x,y} for x,y,_ in B): B.append((i,j,s))
    # merge loose ends that touch (a wedge's wide end meets the next bond)
    while True:
        deg=lambda i:sum(1 for x,y,_ in B if i in (x,y))
        pair=next(((i,j) for i in range(len(V)) for j in range(len(V)) if i<j and deg(i)==1 and deg(j)==1 and math.dist(V[i],V[j])<6),None)
        if not pair: break
        i,j=pair
        B=[(i if x==j else x, i if y==j else y, s) for x,y,s in B]
        V[j]=None
    keep=[i for i,v in enumerate(V) if v is not None]; mp={o:n for n,o in enumerate(keep)}
    V=[V[i] for i in keep]; B=[(mp[x],mp[y],s) for x,y,s in B]
    labels={}
    deg=lambda i:sum(1 for x,y,_ in B if i in (x,y))
    for w in pg.get_text('words'):
        if not R.contains(fitz.Rect(w[:4])) or 'H' not in w[4]: continue
        c=((w[0]+w[2])/2,(w[1]+w[3])/2)
        cands=[i for i in range(len(V)) if deg(i)==1]
        i=min(cands,key=lambda i:math.dist(V[i],c))
        labels[i]=[w[4], 1 if c[0]>V[i][0] else -1]
    res[mid]=dict(src=src,name=name,V=V,B=B,labels=labels)
    print(mid,len(V),'atoms',len(B),'bonds',[s for *_,s in B if s!='s'],labels)
json.dump(res,open('rings.json','w'))
