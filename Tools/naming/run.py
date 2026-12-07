import sys, json, math
sys.path.insert(0,'.')
from extract import comps
from name import *
items=[]
def take(page, want, pick):
    pg,cs=comps(page,want)
    cs=[c for c in cs if len(c['verts'])>=6]
    for c in cs:
        for key,(bx,by,book,src) in pick.items():
            x0,y0,x1,y1=c['box']
            if abs(x0-bx)<3 and abs(y0-by)<3:
                ids=sorted(c['verts']); m={v:i for i,v in enumerate(ids)}
                pts=[c['verts'][v] for v in ids]; E=[(m[a],m[b]) for a,b in c['edges']]
                r=analyze(len(pts),E)
                print(f"{key:8} {r['name']:42} book: {book:42} {'OK' if r['name']==book else 'DIFF'}  L={r['L']} good={len(r['good'])}")
                items.append(dict(id=key,src=src,book=book,pts=pts,E=E,r=r))
take(667,"black",{
 "6-2a":(80,169,"3-ethylhexane","6.2"),"6-2b":(201,161,"2,3-dimethylhexane","6.2"),
 "6-2c":(296,159,"5,6-diethyl-3,4-dimethylnonane","6.2"),"6-2d":(421,149,"5,6-diethyl-3,4-dimethylnonane","6.2"),
 "6-2e":(74,240,"3-methyl-4-propylheptane","6.2"),"6-2f":(190,231,"4-ethyl-2,2,3,3-tetramethylheptane","6.2"),
 "6-2g":(314,226,"4-ethyl-2,3,3-trimethylheptane","6.2"),"6-2h":(416,246,"6-ethyl-3,4,5-trimethylnonane","6.2"),
 "6-3a":(73,319,"5-ethyl-4,4-dimethyloctane","6.3"),"6-3b":(173,316,"4-ethyl-3,4,6-trimethyloctane","6.3"),
 "6-3c":(280,315,"4,5-diethyl-2,4-dimethylheptane","6.3"),
 "6-5a":(65,457,"4-isopropylheptane","6.5"),"6-5b":(163,458,"4-tert-butyloctane","6.5")})
take(158,"black",{"6-2-3":(218,525,"3-ethyl-4-methylhexane","6.2.3")})
json.dump([dict(id=i['id'],src=i['src'],book=i['book'],pts=i['pts'],E=i['E']) for i in items],open('items.json','w'))
