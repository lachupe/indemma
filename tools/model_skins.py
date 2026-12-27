"""The skin over a hollow trunk whose way is not found (fact way.stands_unfound, FIX.2036): data/model_skins.json, written and checked by
tools/model_doors.py for its COVERS "bark" models whose front shows a hollow.

The trunk closed as if it had never been hollow is made of the model itself: a piece of its own trunk, taken from the yaw where its bark
stands nearest to the bark round the hollow in tone and grain, turned to the front with its own uv and normals (so it is drawn by the
model's own material), its depth bent onto the surface interpolated from the rim. A second, sunk layer of the same piece lies behind it
against the furrows. A point past the rim is sunk into the wood.

`box` [x0, y0, x1, y1] the rim's box in the model's file units, `points` x y z, `normals` x y z, `uv` u v per vertex, `faces` three vertex
numbers per triangle, wound as the .glb winds them.
"""
import numpy as np
from PIL import Image

from tools import doorway_openings, model_doors

ACROSS = 80             # grid cells across the hollow
RIM = 0.1               # the patch reaches this much of the hollow's width past it
PROUD = 0.07            # and stands at most this much of it before the rim's surface
SINK = 0.07             # file units a point past the rim lies under the wood
YAWS = range(90, 271, 15)
BEHIND = (0.12, 0.08)   # the second layer's shift aside and in depth, shares of the hollow's width
DEEPEST = 0.25          # no point lies further behind the rim's surface than this share of the hollow's width


def mesh_of(path):
    doc, accessor, local = doorway_openings.reader(path)
    [node] = [n for n in doc["nodes"] if "mesh" in n]
    [prim] = doc["meshes"][node["mesh"]]["primitives"]
    world = local(node)
    pos = accessor(prim["attributes"]["POSITION"], 3).astype(float)
    pos = (np.c_[pos, np.ones(len(pos))] @ world.T)[:, :3]
    normal = accessor(prim["attributes"]["NORMAL"], 3).astype(float) @ np.linalg.inv(world[:3, :3])
    normal /= np.linalg.norm(normal, axis=1)[:, None]
    uv = accessor(prim["attributes"]["TEXCOORD_0"], 2).astype(float)
    faces = accessor(prim["indices"], 1).ravel().reshape(-1, 3).astype(int)
    colour = np.asarray(Image.open(path[:-len(".glb")] + "_Image_0.jpg").convert("RGB")).astype(float)
    return pos, normal, uv, faces, colour


def view(tris, uvs, colour, lo, hi, cell):
    """(front z, unlit colour) per cell of the box, rows up from lo; z -inf where the cell is open."""
    across, up = int((hi[0] - lo[0]) / cell) + 1, int((hi[1] - lo[1]) / cell) + 1
    z = np.full((up, across), -np.inf)
    out = np.zeros((up, across, 3))
    high, wide = colour.shape[:2]
    for t, u in zip(tris, uvs, strict=True):
        x, y = (t[:, 0] - lo[0]) / cell, (t[:, 1] - lo[1]) / cell
        x0, x1 = max(0, int(np.ceil(x.min() - 0.5))), min(across - 1, int(np.floor(x.max() - 0.5)))
        y0, y1 = max(0, int(np.ceil(y.min() - 0.5))), min(up - 1, int(np.floor(y.max() - 0.5)))
        d = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if x1 < x0 or y1 < y0 or abs(d) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        a = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / d
        b = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / d
        c = 1 - a - b
        depth = a * t[0, 2] + b * t[1, 2] + c * t[2, 2]
        sub = z[y0:y1 + 1, x0:x1 + 1]
        front = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6) & (depth > sub)
        if not front.any():
            continue
        at = (a[..., None] * u[0] + b[..., None] * u[1] + c[..., None] * u[2])[front] % 1.0
        sub[front] = depth[front]
        out[y0:y1 + 1, x0:x1 + 1][front] = colour[(at[:, 1] * (high - 1)).astype(int), (at[:, 0] * (wide - 1)).astype(int)]
    return z, out


def harmonic(inside, fixed):
    """`fixed` with its cells of `inside` replaced by the harmonic surface through the cells round them (conjugate gradients)."""
    ys, xs = np.nonzero(inside)
    index = np.full(inside.shape, -1)
    index[ys, xs] = np.arange(len(ys))
    near, b = [], np.zeros(len(ys))
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ny, nx = np.clip(ys + dy, 0, inside.shape[0] - 1), np.clip(xs + dx, 0, inside.shape[1] - 1)
        j = index[ny, nx]
        near.append(j)
        b[j < 0] += fixed[ny[j < 0], nx[j < 0]]

    def apply(v):
        r = 4.0 * v
        for j in near:
            r[j >= 0] -= v[j[j >= 0]]
        return r

    x = np.zeros_like(b)
    r = b - apply(x)
    p, rr = r.copy(), r @ r
    while rr > 1e-10:
        ap = apply(p)
        step = rr / (p @ ap)
        x += step * p
        r -= step * ap
        rr, was = r @ r, rr
        p = r + rr / was * p
    out = fixed.copy()
    out[ys, xs] = x
    return out


def grow(mask, reach):
    return model_doors.window(mask, reach, np.max, False) if reach else mask


def turn(degrees):
    a = np.radians(degrees)
    return np.array([[np.cos(a), 0.0, np.sin(a)], [0.0, 1.0, 0.0], [-np.sin(a), 0.0, np.cos(a)]])


def skin(path):
    """The record of the skin over the hollow of the .glb at `path`, None where its front shows none."""
    pos, normal, uv, faces, colour = mesh_of(path)
    tris, uvs = pos[faces], uv[faces]
    found = model_doors.hollow(tris)
    if not found:
        return None
    record, mask, big = found
    wide = record["width"]
    cell = wide / ACROSS
    lo, hi = pos.min(0), pos.max(0)
    z, tone = view(tris, uvs, colour, lo, hi, cell)
    solid = np.isfinite(z)
    rows, cols = z.shape
    core = mask[np.ix_(np.minimum(((np.arange(rows) + 0.5) * cell / big).astype(int), mask.shape[0] - 1),
                       np.minimum(((np.arange(cols) + 0.5) * cell / big).astype(int), mask.shape[1] - 1))]
    patch = grow(core, int(RIM * ACROSS)) & ~grow(~solid, 3)
    rim = harmonic(patch, np.where(solid, z, lo[2]))
    ys, xs = np.nonzero(patch)
    middle = (xs.min() + xs.max()) // 2
    ring = grow(patch, int(0.25 * ACROSS)) & ~grow(core, 2) & solid
    want, grain = tone[ring].mean(0), tone[ring].std(0)
    best = None
    for degrees in YAWS:
        spun = tris @ turn(degrees).T
        low = spun.reshape(-1, 3).min(0)
        depth, seen = view(spun, uvs, colour, low, spun.reshape(-1, 3).max(0), cell)
        lift = round(float(lo[1] - low[1]) / cell)
        for aside in range(-cols // 2, cols // 2, 3):
            start = int(-low[0] / cell) + aside
            qx = np.clip(xs - middle + start, 0, depth.shape[1] - 1)
            qy = np.clip(ys + lift, 0, depth.shape[0] - 1)
            got = seen[qy, qx]
            score = (~np.isfinite(depth[qy, qx])).mean() * 300 + np.abs(got.mean(0) - want).mean() + np.abs(got.std(0) - grain).mean() \
                + (got[:, 1] > got[:, 0] * 0.99).mean() * 30
            if best is None or score < best[0]:
                best = (score, degrees, start, lift, low, depth)
    _score, degrees, start, lift, low, depth = best
    spin = turn(degrees)
    spun, turned = pos @ spin.T, normal @ spin.T
    under = depth[np.ix_(np.clip(np.arange(rows) + lift, 0, depth.shape[0] - 1),
                         np.clip(np.arange(cols) - middle + start, 0, depth.shape[1] - 1))]
    under = np.where(np.isfinite(under), under, np.percentile(under[np.isfinite(under)], 5))
    bend = rim - harmonic(patch, under)
    floor = rim[patch].min() - DEEPEST * wide
    spread = grow(patch, int(RIM * ACROSS / 2))
    by, bx = np.nonzero(spread)
    top = np.where(spread.any(0), rows - 1 - np.argmax(spread[::-1], axis=0), by.min())
    box = [lo[0] + (bx.min() + 0.5) * cell, lo[1] - SINK, lo[0] + (bx.max() + 0.5) * cell, lo[1] + (by.max() + 0.5) * cell]
    shift = np.array([lo[0] + (middle + 0.5) * cell - (low[0] + (start + 0.5) * cell), lo[1] - low[1], 0.0])
    samples = np.array([(a, b, 1 - a - b) for a in np.linspace(0, 1, 7) for b in np.linspace(0, 1, 7) if a + b <= 1.001])
    reach = grow(patch, 1)

    def at(x, y):
        return (np.clip(((y - lo[1]) / cell).astype(int), 0, rows - 1), np.clip(((x - lo[0]) / cell).astype(int), 0, cols - 1))

    chosen = []
    for face in faces:
        t = spun[face]
        if np.cross(t[1] - t[0], t[2] - t[0])[2] <= 0:
            continue
        m = t.mean(0)
        my, mx = int((m[1] - low[1]) / cell), int((m[0] - low[0]) / cell)
        if not (0 <= my < depth.shape[0] and 0 <= mx < depth.shape[1]):
            continue
        if m[2] < depth[max(0, my - 1):my + 2, max(0, mx - 1):mx + 2].min() - 0.05 * wide:
            continue
        s = samples @ (t + shift)
        inside = (s[:, 0] >= lo[0]) & (s[:, 0] < lo[0] + cols * cell) & (s[:, 1] < lo[1] + rows * cell)
        if (reach[at(s[:, 0], s[:, 1])] & inside).any():
            chosen.append(face)
    points, normals, uv_out, out = [], [], [], []
    for aside, deeper in ((0.0, 0.0), BEHIND):
        numbers = {}
        for face in chosen:
            for v in face:
                if v in numbers:
                    continue
                x, y, depth_at = spun[v] + shift
                x = float(np.clip(x + aside * wide, box[0], box[2]))
                y = float(np.clip(y, box[1], lo[1] + (top[at(np.array(x), np.array(y))[1]] + 0.5) * cell))
                iy, ix = at(np.array(x), np.array(y))
                if patch[iy, ix]:
                    depth_at = min(depth_at + bend[iy, ix], rim[iy, ix] + PROUD * wide) - deeper * wide
                else:
                    depth_at = (z[iy, ix] if solid[iy, ix] else rim[iy, ix]) - SINK - deeper * wide
                depth_at = max(depth_at, floor)
                numbers[v] = len(points)
                points.append((x, y, float(depth_at)))
                normals.append(turned[v])
                uv_out.append(uv[v])
            out.append([numbers[v] for v in face])
    return {"box": _rounded(box), "points": _rounded(points), "normals": _rounded(normals, 3), "uv": _rounded(uv_out, 5),
            "faces": [int(v) for face in out for v in face]}


def _rounded(values, places=4):
    return [round(float(v), places) for v in np.asarray(values).ravel()]
