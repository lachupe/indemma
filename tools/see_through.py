#!/usr/bin/env python3
"""The see-through probe's analysis (docs/tasks/archive/height-field/render.md, R0). Reads what tools/see_through_probe.gd wrote
(per room: meta.json, <pose>.c.png colour on a magenta key, <pose>.d.png view depth * 32 in r, g, b) and casts the ray of
a sample of the pixels against the land's heights, the fine grid GroundHeight.at() reads, by ray marching at 0.5-2 units
and bisection. A HOLE is a pixel whose ray meets the land within REACH units of the eye while

  key    the capture shows the key colour there (the sky seen through the land), or
  depth  the capture's depth is beyond the land's hit by more than DEPTH_TOL + DEPTH_SHARE * hit depth (something is seen
         through the land: a plate's underside, the far wall behind it).

  tools/see_through.py OUTDIR [--rooms 8186,8569] [--world data/world] [--surface bilinear|tri] [--stride 8] [--jobs 6]
                       [--crops 8] [--json OUTDIR/see_through.json]

--surface tri reads the land as GroundHeight.at() reads it after R1 (the mesh's own checkerboard triangles); bilinear as it
did before. Prints one line per room and a total; with --json writes the numbers. Crops of the worst poses (the colour with
the holes marked) go to OUTDIR/<room>/holes/.
"""
import argparse, io, json, math, multiprocessing as mp, os, sys

# One thread for OpenMP before numpy loads it: a forked child's large sort would wait on its parent's OpenMP team (world_bake.py).
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import land_codecs  # noqa: E402

REACH = 600.0
DEPTH_TOL = 1.5
DEPTH_SHARE = 0.04
DEPTH_REACH = 400.0

W = {}  # the fine grid and its place, shared with the workers by fork


def load_world(folder):
    from bake.shared.world_io import WorldFolder
    folder_ = WorldFolder(folder)
    world = folder_.meta
    spec = world['height_fine']
    grid = folder_.fine.astype(np.float32)
    box = world['box']
    cuts = None
    spec_c = world.get('surface', {}).get('cuts')
    if spec_c and os.path.exists(os.path.join(folder, spec_c['file'])):
        cuts = folder_.raster(spec_c)
    return {'grid': grid, 'cuts': cuts, 'west': box['west'], 'north': box['north'], 'wide': box['east'] - box['west'] + 1, 'deep': box['north'] - box['south'] + 1,
            'per': spec['points_per_cell']}


def land_height(x, z, surface='bilinear'):
    """GroundHeight.land_at_point() over arrays of world x, z (units from cell (0, 0)'s middle)."""
    g = W['grid']; per = W['per']
    east = x / 16.0
    north = -z / 16.0
    px = (east - (W['west'] - 0.5)) * per - 0.5
    py = ((W['north'] + 0.5) - north) * per - 0.5
    outside = (east < W['west'] - 0.5) | (east > W['west'] + W['wide'] - 0.5) | (north > W['north'] + 0.5) | \
        (north < W['north'] - W['deep'] + 0.5)
    cx = np.floor(px); cy = np.floor(py)
    fx = (px - cx).astype(np.float32); fy = (py - cy).astype(np.float32)
    last_x = g.shape[1] - 1; last_y = g.shape[0] - 1
    x0 = np.clip(cx, 0, last_x).astype(np.int64); x1 = np.clip(cx + 1, 0, last_x).astype(np.int64)
    y0 = np.clip(cy, 0, last_y).astype(np.int64); y1 = np.clip(cy + 1, 0, last_y).astype(np.int64)
    h00 = g[y0, x0]; h10 = g[y0, x1]; h01 = g[y1, x0]; h11 = g[y1, x1]
    if surface in ('tri', 'split'):
        even = ((cx.astype(np.int64) + cy.astype(np.int64)) & 1) == 0
        a = np.where(fx >= fy, h00 + fx * (h10 - h00) + fy * (h11 - h10), h00 + fy * (h01 - h00) + fx * (h11 - h01))
        b = np.where(fx + fy <= 1.0, h00 + fx * (h10 - h00) + fy * (h01 - h00),
                     h11 + (1 - fx) * (h01 - h11) + (1 - fy) * (h10 - h11))
        h = np.where(even, a, b)
        if surface == 'split' and W.get('cuts') is not None:
            cu = W['cuts']
            h = split_heights(h, (h00, h10, h01, h11), cu[y0, x0].astype(np.int64), cu[y0, x1].astype(np.int64),
                              cu[y1, x0].astype(np.int64), fx, fy)
    else:
        h = (h00 * (1 - fx) + h10 * fx) * (1 - fy) + (h01 * (1 - fx) + h11 * fx) * fy
    return np.where(outside, 0.0, h)


from bake.shared.land_codecs import split_heights  # noqa: E402,F401  (moved to bake/; kept here for this tool and its tests)


def rays(meta, stride):
    """Origins and unit directions in the window's frame, one per sampled pixel, and the sampled pixel grid."""
    wide, deep = meta['size']
    us = np.arange(stride // 2, wide, stride); vs = np.arange(stride // 2, deep, stride)
    uu, vv = np.meshgrid(us, vs)
    ndc_x = (uu + 0.5) / wide * 2.0 - 1.0
    ndc_y = 1.0 - (vv + 0.5) / deep * 2.0
    c = meta['projection']
    m = np.array([[c[0], c[4], c[8], c[12]], [c[1], c[5], c[9], c[13]], [c[2], c[6], c[10], c[14]], [c[3], c[7], c[11], c[15]]],
                 dtype=np.float64)
    inv = np.linalg.inv(m)
    def unproject(z):
        p = np.stack([ndc_x.ravel(), ndc_y.ravel(), np.full(ndc_x.size, z), np.ones(ndc_x.size)])
        v = inv @ p
        return (v[:3] / v[3]).T
    near = unproject(-1.0); far = unproject(1.0)
    b = meta['basis']
    basis = np.array([b[0:3], b[3:6], b[6:9]]).T  # columns are the camera's x, y, z axes
    o = np.array(meta['origin_xyz'])
    near_w = near @ basis.T + o; far_w = far @ basis.T + o
    d = far_w - near_w
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    return near_w, d, (uu, vv), -basis[:, 2], o


def cast(origin, direction, reach, surface, shift):
    """Distance along each ray to the land, nan where it does not meet it within `reach` (or starts under it)."""
    n = len(origin)
    t_hit = np.full(n, np.nan)
    state = np.zeros(n, dtype=np.int8)  # 0 marching, 1 hit, 2 left, 3 started under
    t = np.zeros(n)
    top = float(W['grid'].max()) + 1.0
    o = origin + np.array([shift[0], 0.0, shift[1]])
    h0 = land_height(o[:, 0], o[:, 2], surface)
    under0 = o[:, 1] < h0 - 0.05
    state[under0] = 3
    prev_t = np.zeros(n)
    t_now = 0.0
    while True:
        live = np.nonzero(state == 0)[0]
        if len(live) == 0 or t_now > reach:
            break
        dt = 0.5 if t_now < 150 else (1.0 if t_now < 300 else 2.0)
        t_next = t_now + dt
        p = o[live] + direction[live] * t_next
        h = land_height(p[:, 0], p[:, 2], surface)
        below = p[:, 1] < h
        hit = live[below]
        # bisect between t_now and t_next
        if len(hit):
            lo = np.full(len(hit), t_now); hi = np.full(len(hit), t_next)
            for _ in range(10):
                mid = (lo + hi) * 0.5
                q = o[hit] + direction[hit] * mid[:, None]
                under = q[:, 1] < land_height(q[:, 0], q[:, 2], surface)
                hi = np.where(under, mid, hi); lo = np.where(under, lo, mid)
            t_hit[hit] = hi
            state[hit] = 1
        # leave: above the highest ground and going up
        gone = live[(~below) & (p[:, 1] > top) & (direction[live][:, 1] >= 0)]
        state[gone] = 2
        t_now = t_next
    return t_hit, state


def label(mask):
    """Connected regions (8-neighbour) of a boolean image: number of regions and their sizes."""
    seen = np.zeros_like(mask, dtype=bool); sizes = []
    ys, xs = np.nonzero(mask)
    for y, x in zip(ys, xs):
        if seen[y, x]:
            continue
        stack = [(y, x)]; seen[y, x] = True; size = 0
        while stack:
            cy, cx = stack.pop(); size += 1
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < mask.shape[0] and 0 <= nx < mask.shape[1] and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True; stack.append((ny, nx))
        sizes.append(size)
    return sizes


def analyse_pose(args):
    folder, room, meta, origin_cells, stride, surface, crops_dir = args
    near, direction, (uu, vv), forward, eye = rays(meta, stride)
    shift = (origin_cells[0] * 16.0, -origin_cells[1] * 16.0)
    t_hit, state = cast(near, direction, REACH + 0.0, surface, shift)
    colour = np.array(Image.open(os.path.join(folder, room, meta['name'] + '.c.png')).convert('RGB')).astype(np.int32)
    depth_rgb = np.array(Image.open(os.path.join(folder, room, meta['name'] + '.d.png')).convert('RGB')).astype(np.int64)
    depth = ((depth_rgb[..., 0] << 16) | (depth_rgb[..., 1] << 8) | depth_rgb[..., 2]) / float(meta['scale'])
    key = (colour[..., 0] >= 250) & (colour[..., 1] <= 6) & (colour[..., 2] >= 250)
    # a sample is key only when its 3 x 3 neighbourhood is: edges of the key (antialiasing, a prop's rim) are not holes
    pad = np.pad(key, 1, constant_values=False)
    solid = np.ones_like(key)
    for dy in range(3):
        for dx in range(3):
            solid &= pad[dy:dy + key.shape[0], dx:dx + key.shape[1]]
    # the depth a hole must show all round: the least depth over a 7 x 7 window, so a silhouette (a ridge's rim, a prop's edge,
    # where a pixel either side is the near thing) is not a hole
    padded = np.pad(depth, 3, mode='edge')
    least = np.full_like(depth, np.inf)
    for dy in range(7):
        for dx in range(7):
            least = np.minimum(least, padded[dy:dy + depth.shape[0], dx:dx + depth.shape[1]])
    u = uu.ravel(); v = vv.ravel()
    is_key = solid[v, u]
    sampled_depth = least[v, u]
    p = near + direction * np.nan_to_num(t_hit)[:, None]
    hit_depth = np.einsum('ij,j->i', p - eye, forward)
    hit = ~np.isnan(t_hit)
    # the eye's distance to the hit, not the ray's distance from the near plane
    dist = np.linalg.norm(p - eye, axis=1)
    hit &= dist <= REACH
    key_hole = hit & is_key
    deep_hole = hit & ~is_key & (dist <= DEPTH_REACH) & (sampled_depth > hit_depth + DEPTH_TOL + DEPTH_SHARE * hit_depth) \
        & (sampled_depth < 1.0e4)
    shape = uu.shape
    km = key_hole.reshape(shape); dm = deep_hole.reshape(shape)
    owned_key = owned_depth = 0
    if W.get('retired') is not None:
        pw = p + np.array([shift[0], 0.0, shift[1]])
        ix = np.rint(pw[:, 0] / 16.0).astype(np.int64) - W['west']
        iy = W['north'] - np.rint(-pw[:, 2] / 16.0).astype(np.int64)
        inside = (ix >= 0) & (ix < W['wide']) & (iy >= 0) & (iy < W['deep'])
        ret = np.zeros(len(p), dtype=bool)
        ret[inside] = W['retired'][iy[inside], ix[inside]]
        owned_key = int((key_hole & ret).sum()); owned_depth = int((deep_hole & ret).sum())
    pw = p + np.array([shift[0], 0.0, shift[1]])
    holes = []
    for mask, kind in ((key_hole, 'key'), (deep_hole, 'depth')):
        for i in np.nonzero(mask)[0]:
            holes.append({'kind': kind, 'px': [int(u[i]), int(v[i])], 'hit': [round(float(c), 2) for c in pw[i]],
                          'cell': [int(np.rint(pw[i, 0] / 16.0)), int(np.rint(-pw[i, 2] / 16.0))],
                          'seen_depth': round(float(sampled_depth[i]), 2), 'hit_depth': round(float(hit_depth[i]), 2)})
    result = {'name': meta['name'], 'holes': holes, 'rays': int(hit.sum()), 'under': int((state == 3).sum()), 'key': int(km.sum()), 'depth': int(dm.sum()),
              'owned_key': owned_key, 'owned_depth': owned_depth,
              'key_regions': len(label(km)), 'depth_regions': len(label(dm)), 'cutaway': meta.get('cutaway', 0.0)}
    if (km.sum() + dm.sum()) >= 1 and crops_dir:
        os.makedirs(crops_dir, exist_ok=True)
        image = Image.open(os.path.join(folder, room, meta['name'] + '.c.png')).convert('RGB')
        pixels = np.array(image)
        for mask, rgb in ((dm, (255, 220, 0)), (km, (255, 0, 0))):
            ys, xs = np.nonzero(mask)
            for y, x in zip(ys, xs):
                py = int(vv[y, x]); px = int(uu[y, x])
                pixels[max(py - 2, 0):py + 3, max(px - 2, 0):px + 3] = rgb
        Image.fromarray(pixels).save(os.path.join(crops_dir, meta['name'] + '.png'))
    return result


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('--rooms', default='')
    ap.add_argument('--world', default='data/world')
    ap.add_argument('--surface', default='bilinear', choices=['bilinear', 'tri', 'split'])
    ap.add_argument('--stride', type=int, default=8)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--crops', type=int, default=8)
    ap.add_argument('--json', default='')
    ap.add_argument('--label', default='')
    ap.add_argument('--holes', action='store_true', help='write OUTDIR/<room>/holes.json: every hole sample, its pixel, its hit on the '
                    'land (world x, y, z), its cell (x east, y north) and the two depths')
    ap.add_argument('--retired', default='', help='JSON from tools/surface_owns_probe.gd --dump=: the cells whose ground the land draws alone; '
                    'holes whose hit lies in them are counted apart (owned_key, owned_depth)')
    a = ap.parse_args()
    global W
    W = load_world(a.world)
    W['retired'] = None
    if a.retired:
        cells = json.load(open(a.retired))['cells']
        mask = np.zeros((W['deep'], W['wide']), dtype=bool)
        for cx, cy in cells:
            ix = cx - W['west']; iy = W['north'] - cy
            if 0 <= ix < W['wide'] and 0 <= iy < W['deep']:
                mask[iy, ix] = True
        W['retired'] = mask
    rooms = [r for r in a.rooms.split(',') if r] or sorted(d for d in os.listdir(a.out) if os.path.exists(os.path.join(a.out, d, 'meta.json')))
    report = {}
    for room in rooms:
        doc = json.load(open(os.path.join(a.out, room, 'meta.json')))
        jobs = [(a.out, room, m, doc['origin'], a.stride, a.surface, '') for m in doc['poses']]
        with mp.get_context("fork").Pool(a.jobs) as pool:
            results = pool.map(analyse_pose, jobs, chunksize=2)
        worst = sorted(results, key=lambda r: -(r['key'] + r['depth']))[:a.crops]
        worst = [r for r in worst if r['key'] + r['depth'] > 0]
        names = {r['name'] for r in worst}
        todo = [(a.out, room, m, doc['origin'], a.stride, a.surface, os.path.join(a.out, room, 'holes')) for m in doc['poses'] if m['name'] in names]
        if todo:
            with mp.get_context("fork").Pool(min(a.jobs, len(todo))) as pool:
                pool.map(analyse_pose, todo)
        if a.holes:
            json.dump({r['name']: r['holes'] for r in results if r['holes']}, open(os.path.join(a.out, room, 'holes.json'), 'w'), indent=0)
        key = sum(r['key'] for r in results); deep = sum(r['depth'] for r in results)
        kr = sum(r['key_regions'] for r in results); dr = sum(r['depth_regions'] for r in results)
        bad = sum(1 for r in results if r['key'] + r['depth'] > 0)
        report[room] = {'poses': len(results), 'poses_with_holes': bad, 'key_samples': key, 'depth_samples': deep,
                        'owned_key': sum(r['owned_key'] for r in results), 'owned_depth': sum(r['owned_depth'] for r in results),
                        'key_regions': kr, 'depth_regions': dr, 'rays_on_land': sum(r['rays'] for r in results),
                        'cutaway_max': max((r['cutaway'] for r in results), default=0.0),
                        'worst': [(r['name'], r['key'], r['depth']) for r in worst[:5]]}
        print('SEE_THROUGH%s room=%s surface=%s poses=%d with_holes=%d key=%d(%d regions) depth=%d(%d regions) retired_cells: key=%d depth=%d rays=%d worst=%s' % (
            (' ' + a.label) if a.label else '', room, a.surface, len(results), bad, key, kr, deep, dr, report[room]['owned_key'],
            report[room]['owned_depth'], report[room]['rays_on_land'], report[room]['worst'][:3]), flush=True)
    total = {k: sum(r[k] for r in report.values()) for k in ('poses', 'poses_with_holes', 'key_samples', 'depth_samples', 'key_regions', 'depth_regions', 'owned_key', 'owned_depth')}
    print('SEE_THROUGH total', total)
    if a.json:
        json.dump({'rooms': report, 'total': total, 'surface': a.surface, 'stride': a.stride}, open(a.json, 'w'), indent=1)


if __name__ == '__main__':
    main()
