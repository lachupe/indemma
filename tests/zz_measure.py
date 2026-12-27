import sys, os, pickle
sys.path.insert(0, os.getcwd())
import numpy as np
from bake.cave_shell.field import StoreyField
from bake.cave_shell import rooms as R, mouths as M, joins

STEP = 0.05

def raster(tris, ns, line, k, ulo, uhi, hlo, hhi, window=None):
    nu, nh = int((uhi-ulo)/STEP), int((hhi-hlo)/STEP)
    depth = np.full((nh, nu), np.inf); back = np.zeros((nh, nu), bool)
    x, y, h = tris[:,:,0]-line.x0, -tris[:,:,2]-line.y0, tris[:,:,1]
    s = x*line.ux + y*line.uy; d = x*line.step[0] + y*line.step[1]
    u = s - k*d
    ray = np.array([line.ux*k+line.step[0], 0.0, -(line.uy*k+line.step[1])])
    front = (ns @ ray) < 0
    keep = (u.max(1) > ulo) & (u.min(1) < uhi) & (h.max(1) > hlo) & (h.min(1) < hhi) & (d.min(1) < 12) & (d.max(1) > -12)
    for i in np.nonzero(keep)[0]:
        us, hs, ds = u[i], h[i], d[i]
        det = (hs[1]-hs[2])*(us[0]-us[2]) + (us[2]-us[1])*(hs[0]-hs[2])
        if abs(det) < 1e-10: continue
        i0, i1 = max(int((us.min()-ulo)/STEP-0.5), 0), min(int((us.max()-ulo)/STEP+1.5), nu)
        j0, j1 = max(int((hs.min()-hlo)/STEP-0.5), 0), min(int((hs.max()-hlo)/STEP+1.5), nh)
        if i0 >= i1 or j0 >= j1: continue
        U, H = np.meshgrid(ulo+(np.arange(i0,i1)+0.5137)*STEP, hlo+(np.arange(j0,j1)+0.4871)*STEP)
        l0 = ((hs[1]-hs[2])*(U-us[2]) + (us[2]-us[1])*(H-hs[2]))/det
        l1 = ((hs[2]-hs[0])*(U-us[2]) + (us[0]-us[2])*(H-hs[2]))/det
        l2 = 1-l0-l1
        z = l0*ds[0]+l1*ds[1]+l2*ds[2]
        hit = (l0>=-1e-7)&(l1>=-1e-7)&(l2>=-1e-7)&(z<depth[j0:j1,i0:i1])
        if window is not None: hit &= (z >= window[0]) & (z <= window[1])
        depth[j0:j1,i0:i1][hit] = z[hit]; back[j0:j1,i0:i1][hit] = not front[i]
    return depth, back

def components(mask):
    lab = np.zeros(mask.shape, int); n = 0; out = []
    nh, nu = mask.shape
    for j, i in zip(*np.nonzero(mask)):
        if lab[j,i]: continue
        n += 1; lab[j,i] = n; stack = [(j,i)]; cells = []
        while stack:
            a, b = stack.pop(); cells.append((a,b))
            for p, q in ((a+1,b),(a-1,b),(a,b+1),(a,b-1)):
                if 0 <= p < nh and 0 <= q < nu and mask[p,q] and not lab[p,q]:
                    lab[p,q] = n; stack.append((p,q))
        out.append(np.array(cells))
    return out

def main(pkl, ids):
    parts, place, storey = pickle.load(open(pkl,'rb'))
    place.drawn = getattr(place, 'drawn', set())
    f = StoreyField(place, storey)
    tris = np.concatenate([v[t] for v,_n,t in parts.values()])
    ns = -np.cross(tris[:,1]-tris[:,0], tris[:,2]-tris[:,0])
    for rid in ids:
        for r, d, other in M.natural(f):
            if r.id != rid: continue
            over = R.across(place, r.id, other, d)
            line = joins.Side(R.shared_side(r, over), (-int(d[0]), -int(d[1])))
            bx, by = R.side_point(r, d)
            at = float((bx-line.x0)*line.ux + (by-line.y0)*line.uy)
            v = parts['floor'][0]
            near = np.hypot(v[:,0]-bx, -v[:,2]-by)
            floor = float(np.median(v[near < 1.5, 1]))
            x, y = tris[:,:,0]-line.x0, -tris[:,:,2]-line.y0
            s = x*line.ux+y*line.uy; dp = x*line.step[0]+y*line.step[1]
            inside = (np.abs(dp) < 1e-6).all(1) & (s.max(1) > 0) & (s.min(1) < line.length) & (tris[:,:,1].max(1) > floor)
            pts = np.unique(np.round(tris.reshape(-1,3)[((np.abs(dp) < 1e-6) & (s > 0) & (s < line.length)).reshape(-1)], 5), axis=0)
            windows = [w for r2, d2, w, o2 in f.stubs if r2.id == rid and tuple(d2) == tuple(d)]
            win = [(float(w.shape(8)[0]), float(w.shape(8)[1])) if hasattr(w, 'shape') else w for w in windows]
            depth, _ = raster(tris, ns, line, 0.0, 0.0, line.length, floor+0.35, floor+9.0, window=(-6.0, 2.5))
            clear = ~np.isfinite(depth)
            comps = components(clear)
            iat = min(int(at/STEP), clear.shape[1]-1)
            mine = [c for c in comps if ((np.abs(c[:,1]-iat) < 20) & (c[:,0] < 20)).any()]
            width = height = 0.0
            if mine:
                c = max(mine, key=len); m = np.zeros(clear.shape, bool); m[c[:,0], c[:,1]] = True
                def run(row):
                    best = n = 0
                    for val in row:
                        n = n+1 if val else 0; best = max(best, n)
                    return best*STEP
                width = min(run(m[j]) for j in range(0, int(1.45/STEP)))
                cols = m[:, max(iat-int(0.5/STEP),0): iat+int(0.5/STEP)]
                tops = [int(np.argmin(cols[:,i])) if not cols[:,i].all() else len(cols) for i in range(cols.shape[1])]
                height = 0.35 + min(tops)*STEP
            slits = []
            for deg in (-35, 0, 35):
                k = np.tan(np.radians(deg))
                depth, back = raster(tris, ns, line, k, -1.0, line.length+1.0, floor+0.35, floor+14.0)
                seen = np.isfinite(depth)
                top = np.where(seen.any(0), seen.shape[0]-1-np.argmax(seen[::-1], axis=0), -1)
                under = np.arange(seen.shape[0])[:,None] <= top[None,:]
                lo, hi = int(1.0/STEP), seen.shape[1]-int(1.0/STEP)
                under[:, :lo] = False; under[:, hi:] = False
                sky = ~seen & under
                opening = [c for c in components(~seen) if ((np.abs(c[:,1]-(iat+lo)) < 20) & (c[:,0] < 20)).any()]
                if opening:
                    c = max(opening, key=len); sky[c[:,0], c[:,1]] = False
                bad_sky = sum(len(c) for c in components(sky) if len(c) >= 4)
                behind = seen & back & under & (depth < 1.5)
                bad_back = sum(len(c) for c in components(behind) if len(c) >= 4)
                if os.environ.get('WHERE'):
                    for name, mask in (('sky', sky), ('back', behind)):
                        for c in components(mask):
                            if len(c) >= 40:
                                print('   ', deg, name, 'n', len(c), 'u %.2f..%.2f h-floor %.2f..%.2f' % (c[:,1].min()*STEP-1, c[:,1].max()*STEP-1, c[:,0].min()*STEP+0.35, c[:,0].max()*STEP+0.35), 'depth', (round(float(depth[c[:,0],c[:,1]].min()),2), round(float(depth[c[:,0],c[:,1]].max()),2)) if name=='back' else '', 'side', round(line.length,1), 'at', round(at,2))
                slits.append((deg, round(bad_sky*STEP*STEP, 2), round(bad_back*STEP*STEP, 2)))
            print(rid, os.path.basename(pkl), 'window', win, 'clear w %.2f h %.2f' % (width, height),
                  '| plane tris', int(inside.sum()), 'points', len(pts), '| (angle, sky slit area, backface area)', slits)

