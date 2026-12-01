# usage: noc_mapedit35_plan.py CENSUS.json ZONE.json GULLY.json OUT_MOVES.json
# MAPEDIT.35 (A-E) and MAPEDIT.19 C on the cells after MAPEDIT.36's first pass.
import json,sys
d=json.load(open(sys.argv[1]))['rooms']
Z=set(json.load(open(sys.argv[2]))); G=set(json.load(open(sys.argv[3])))
def rect(i):
    x0,y0,w,h=d[i]['rect']; return [x0+w/2,y0+h/2,d[i]['cell'][2],w,h]
N=lambda x,y,z=0:[x,y+0.25,z,1,0.5]
So=lambda x,y,z=0:[x,y-0.25,z,1,0.5]
F=lambda x,y,z=0:[x,y,z,1,1]
O={
 # C/E: the valley zone three north (Z), so 8314/8313 meet 8333/8334; 8289 under the Animal Pen
 '8289':So(462,-57),'8343':N(462,-57),
 # D: 8290 a ledge a storey down, south of 8295 under Sharp Bend 8298, three cells deep to meet 8289's row
 '8290':[463,-56,-1,1,3],
 # A: the Snowy Peak and A Mountainside in the empty cell west of 8501
 '8559':[457.25,-47,0,0.5,1],'8560':[456.75,-47,0,0.5,1],
 # MAPEDIT.19 C, the user's layout B: the way up inside 8264's cell, the top east of it
 '8264':N(445,-51),'116255':So(445,-51),'116256':So(446,-51),'116257':N(446,-51),   # halves: the way up winds round the top (quarters' stairs met apart)
}
final={}
for i,r in d.items():
    x,y=r['cell'][:2]
    if not (436<=x<=472 and -80<=y<=-40) or r['frame'].startswith('patch'): continue
    p=rect(i)
    if i in Z: p=[p[0],p[1]+3]+p[2:]
    if i in G: p=[p[0]+1,p[1]+1]+p[2:]
    if i in O: p=O[i]
    final[i]=p
moved={i:final[i] for i in final if i in Z or i in G or i in O}
json.dump(moved,open(sys.argv[4],'w'))
occ={}
for i,(cx,cy,z,w,h) in final.items():
    for a in range(int(w*4)):
        for b in range(int(h*4)):
            occ.setdefault((round((cx-w/2)*4)+a, round((cy-h/2)*4)+b, z),set()).add(i)
for v in sorted({tuple(sorted(v)) for v in occ.values() if len(v)>1}):
    if any(i in moved for i in v): print('overlap',v,[d[i]['name'][:16] for i in v],[final[i][:3] for i in v])
def meets(a,b,dirn):
    ax,ay,az,aw,ah=a; bx,by,bz,bw,bh=b; e=1e-6
    ox=min(ax+aw/2,bx+bw/2)-max(ax-aw/2,bx-bw/2); oy=min(ay+ah/2,by+bh/2)-max(ay-ah/2,by-bh/2)
    if dirn in('north','south'): return ox>e and abs(oy)<e and az==bz
    if dirn in('east','west'): return oy>e and abs(ox)<e and az==bz
    return ox>-e and oy>-e
def far(pos):
    return [(i,w[0],w[1]) for i in moved for w in d[i]['ways'] if w[1] in pos and not meets(pos[i],pos[w[1]],w[0])]
before={i:rect(i) for i in final}
fb,fa=far(before),far(final)
print(len(moved),'moved; ways not meeting: before',len(fb),'after',len(fa))
for t in fa:
    if t not in fb: print(' new  ',t,d[t[0]]['name'][:18],final[t[0]][:3],'->',d[t[2]]['name'][:18],final[t[2]][:3])
for t in fb:
    if t not in fa: print(' fixed',t,d[t[0]]['name'][:18])
