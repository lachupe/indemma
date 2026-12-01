import json
# usage: noc_shift_mapedit36_plan.py CENSUS.json SET.json OUT_MOVES.json (CENSUS: tools/arrow_census.gd --out)
import sys
d=json.load(open(sys.argv[1]))['rooms']
S=set(json.load(open(sys.argv[2])))
def rect(i):
    x0,y0,w,h=d[i]['rect']; return [x0+w/2,y0+h/2,d[i]['cell'][2],w,h]
N=lambda x,y,z=0:[x,y+0.25,z,1,0.5]   # north half of cell
So=lambda x,y,z=0:[x,y-0.25,z,1,0.5]
F=lambda x,y,z=0:[x,y,z,1,1]
O={ # the user's hints, 2026-10-16
 '8490':F(450,-51,-1),'8462':So(450,-50),'8459':N(450,-50),'8492':F(450,-51),            # 8490 under 8492; 8462 below, open, a room over it
 '8489':N(450,-52),'8488':N(451,-52),'8487':N(452,-52),                  # the lake 1n (north halves)
 '8258':So(450,-52),'8259':So(451,-52),'8260':So(452,-52),               # line 8258 2n (south halves under the lake)
 '8486':F(452,-51),                                                      # 8486 1n, by the lake 8487
 '8482':N(453,-51),'8483':So(453,-51),                                   # share 8482's cell
 '8484':N(453,-52),'8485':So(453,-52),'8470':N(454,-52),'8471':So(454,-52),'8469':N(455,-52),'8468':So(455,-52),
 '8478':[456.25,-51,0,0.5,1],'8479':[455.75,-51,0,0.5,1],               # squeezed together west of 8477
 '8463':[458.5,-51.75,0,2,0.5],'8466':So(458,-52),'8464':So(459,-52),                                   # 8463 squeezed into its southern room
 '8236':N(448,-53),'8216':So(448,-53),
 '8414':F(465,-63),'8415':F(465,-64),'8413':So(466,-63),'8416':N(466,-63),   # 8413 the last piece that moves: under 8416, its up
 '8441':So(460,-51),'8442':N(460,-51),'8440':F(461,-51),'8437':So(462,-51),'8438':N(462,-51),'8436':F(463,-51),'8350':[464,-51.5,0,1,1],  # the Broken Trail one north: the cell west of At the Wolf Gate 8345 stays free for Goblin-town's model
 '8346':So(464,-52),
}
final={}
for i in d:
    r=d[i]; x,y=r['cell'][:2]
    if not (440<=x<=470 and -75<=y<=-44) or r['frame'].startswith('patch'): continue
    p=rect(i)
    if i in S: p=[p[0],p[1]+2]+p[2:]
    if i in O: p=O[i]
    final[i]=p
json.dump({i:final[i] for i in final if i in S or i in O},open(sys.argv[3],'w'))
# overlap test on a quarter grid
occ={}
for i,(cx,cy,z,w,h) in final.items():
    for a in range(int(w*4)):
        for b in range(int(h*4)):
            k=(round((cx-w/2)*4)+a, round((cy-h/2)*4)+b, z); occ.setdefault(k,set()).add(i)
bad=set()
for k,v in occ.items():
    if len(v)>1: bad.add(tuple(sorted(v)))
for v in sorted(bad): print('overlap',v,[d[i]['name'][:16] for i in v],[final[i][:3] for i in v])
print(len(final),'rooms,',len([i for i in final if i in S or i in O]),'moved')

def meets(a,b,dirn):
    ax,ay,az,aw,ah=a; bx,by,bz,bw,bh=b
    ox=min(ax+aw/2,bx+bw/2)-max(ax-aw/2,bx-bw/2); oy=min(ay+ah/2,by+bh/2)-max(ay-ah/2,by-bh/2)
    e=1e-6
    if dirn in('north','south'): return ox>e and abs(oy)<e and az==bz
    if dirn in('east','west'): return oy>e and abs(ox)<e and az==bz
    return ox>e and oy>e or (ox>-e and oy>-e)
def far(pos):
    n=[]
    for i in final:
        if not (i in S or i in O): continue
        for w in d[i]['ways']:
            if w[1] in pos and not meets(pos[i],pos[w[1]],w[0]): n.append((i,w[0],w[1]))
    return n
before={i:rect(i) for i in final}
fb=far(before); fa=far(final)
print('ways not meeting, moved rooms: before',len(fb),'after',len(fa))
for t in fa:
    if t not in fb: print(' new  ',t,d[t[0]]['name'][:18],final[t[0]][:3],'->',d[t[2]]['name'][:18],final[t[2]][:3])
for t in fb:
    if t not in fa: print(' fixed',t)
