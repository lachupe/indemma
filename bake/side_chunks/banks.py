from __future__ import annotations

import math

import numpy as np

F32 = np.float32
STEP = 0.5
SINK = 0.1
SKIRT = 0.7
LAND_SINK = 0.2
STEEP = 0.25
STEEP_REACH = 2.0
HEIGHT_SHARE = 0.9
MIN_HEIGHT = 0.4
MAX_PIECE = 0.7
CAP = 0.85
REACH_SHARE = 0.5
MAX_REACH = 1.25
LINK = 6.5
REACH_MARGIN = 5.0
OUTLINE_WANDER = 0.22
HEIGHT_WANDER = 0.4
OUTLINE_WAVE = 2.6
CREST_WAVE = 3.4
EARTH_NEAR = 0.18
SAND_FROM = 0.38


def colour(r, g, b, a=1.0):
    return np.asarray([r, g, b, a], F32)


def colour8(r, g, b):
    return np.asarray([F32(r) / F32(255), F32(g) / F32(255), F32(b) / F32(255), F32(1)], F32)


GRASS = colour(0.41, 0.46, 0.35)
GRASS_DARK = colour(0.36, 0.42, 0.31)
SOIL = colour(0.36, 0.29, 0.20)
EARTH_TINT = colour8(0x6B, 0x5A, 0x45)


def smoothstep(edge0, edge1, s):
    t = np.clip((np.asarray(s, np.float64) - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def lattice(ix, iy, salt):
    with np.errstate(over="ignore"):
        n = (np.asarray(ix, np.int64) * np.int64(73856093)) ^ (np.asarray(iy, np.int64) * np.int64(19349663)) ^ np.int64(salt * 83492791)
        n = (n ^ (n >> 13)) * np.int64(1274126177)
        n = n ^ (n >> 16)
    return (n & 0xFFFF).astype(np.float64) / 32767.5 - 1.0


def noise(x, y, wave, salt):
    fx = np.asarray(x, np.float64) / wave
    fy = np.asarray(y, np.float64) / wave
    ix = np.floor(fx).astype(np.int64)
    iy = np.floor(fy).astype(np.int64)
    tx = smoothstep(0.0, 1.0, fx - ix)
    ty = smoothstep(0.0, 1.0, fy - iy)
    top = lerp(lattice(ix, iy, salt), lattice(ix + 1, iy, salt), tx)
    bottom = lerp(lattice(ix, iy + 1, salt), lattice(ix + 1, iy + 1, salt), tx)
    return lerp(top, bottom, ty)


def _pow(values, exponent):
    return np.asarray([math.pow(float(v), exponent) for v in np.ravel(values)], np.float64).reshape(np.shape(values))


def land_slope(land, x, z, reach):
    east = land(x + reach, z) - land(x - reach, z)
    south = land(x, z + reach) - land(x, z - reach)
    known = np.isfinite(east) & np.isfinite(south)
    slope = np.maximum(np.abs(east), np.abs(south)) / (2.0 * reach)
    return np.where(known, slope, 0.0)


def _length2(x, y):
    return np.sqrt(x * x + y * y)


def _links(cx, cz):
    n = len(cx)
    links = []
    xs, zs = cx.astype(np.float64), cz.astype(np.float64)
    for k in range(n):
        links.append((k, k))
        ox = (xs - xs[k]).astype(F32)
        oz = (zs - zs[k]).astype(F32)
        length = _length2(ox, oz)
        valid = (np.arange(n) != k) & (length.astype(np.float64) <= LINK)
        if not valid.any():
            continue
        first = int(np.flatnonzero(valid)[np.argmin(length[valid])])
        gap = float(length[first])
        if first > k or gap > 0.0:
            links.append((k, first))
        fx, fz = ox[first], oz[first]
        flsq = F32(fx * fx + fz * fz)
        flen = np.sqrt(flsq)
        nfx, nfz = (F32(fx / flen), F32(fz / flen)) if flsq != 0 else (F32(0), F32(0))
        dot = ox * fx + oz * fz
        lsq = ox * ox + oz * oz
        ln = np.sqrt(lsq)
        with np.errstate(invalid="ignore", divide="ignore"):
            nx = np.where(lsq != 0, ox / ln, F32(0)).astype(F32)
            nz = np.where(lsq != 0, oz / ln, F32(0)).astype(F32)
        cosine = nx * nfx + nz * nfz
        second_ok = valid & (np.arange(n) != first) & (dot.astype(np.float64) < 0.0) & (cosine.astype(np.float64) < -0.3)
        if second_ok.any():
            second = int(np.flatnonzero(second_ok)[np.argmin(length[second_ok])])
            links.append((k, second))
    return links


def arrays_of(centres, widths, heights, tints, window, world, land):
    centres = np.asarray(centres, F32).reshape(-1, 3)
    if len(centres) == 0:
        return None
    widths = np.asarray(widths, F32)
    heights = np.asarray(heights, F32)
    tints = np.asarray(tints, F32).reshape(-1, 4)
    wx, wy = float(F32(world[0])), float(F32(world[1]))
    x0 = math.floor(window[0] / STEP) - 1
    z0 = math.floor(window[1] / STEP) - 1
    nx = math.ceil(window[2] / STEP) + 3
    nz = math.ceil(window[3] / STEP) + 3
    total = nx * nz
    covered = np.zeros(total, np.uint8)
    sumsq = np.zeros(total, F32)
    ground = np.zeros(total, F32)
    weight = np.zeros(total, F32)
    soil = np.zeros((total, 4), F32)
    soil[:, 3] = 1.0
    cx, cy, cz = (centres[:, i].astype(np.float64) for i in range(3))
    flat = np.where(land_slope(land, cx, cz, STEEP_REACH) >= STEEP, 0.0, 1.0)
    for ka, kb in _links(centres[:, 0], centres[:, 2]):
        ax, ay, az = cx[ka], cy[ka], cz[ka]
        bx, by, bz = cx[kb], cy[kb], cz[kb]
        abx, abz = F32(bx - ax), F32(bz - az)
        along = max(float(F32(abx * abx + abz * abz)), 0.000001)
        abx, abz = float(abx), float(abz)
        reach_a = min(float(widths[ka]) * REACH_SHARE, MAX_REACH)
        reach_b = min(float(widths[kb]) * REACH_SHARE, MAX_REACH)
        peak_a = (min(max(float(heights[ka]), MIN_HEIGHT), MAX_PIECE) * HEIGHT_SHARE + SINK) * flat[ka]
        peak_b = (min(max(float(heights[kb]), MIN_HEIGHT), MAX_PIECE) * HEIGHT_SHARE + SINK) * flat[kb]
        far = max(reach_a, reach_b) * (1.0 + OUTLINE_WANDER) * 1.25 + STEP
        ia = max(math.floor((min(ax, bx) - far) / STEP) - x0, 0)
        ib = min(math.ceil((max(ax, bx) + far) / STEP) - x0, nx - 1)
        ja = max(math.floor((min(az, bz) - far) / STEP) - z0, 0)
        jb = min(math.ceil((max(az, bz) + far) / STEP) - z0, nz - 1)
        if ib < ia or jb < ja:
            continue
        jj, ii = np.meshgrid(np.arange(ja, jb + 1), np.arange(ia, ib + 1), indexing="ij")
        v = (jj * nx + ii).ravel()
        px = ((x0 + ii) * STEP).ravel().astype(np.float64)
        pz = ((z0 + jj) * STEP).ravel().astype(np.float64)
        wander = noise(wx + px, wy - pz, OUTLINE_WAVE, 11).astype(F32).astype(np.float64)
        s = np.clip(((px - ax) * abx + (pz - az) * abz) / along, 0.0, 1.0)
        dx = px - ax - abx * s
        dz = pz - az - abz * s
        d2 = dx * dx + dz * dz
        radius = lerp(reach_a, reach_b, s) * (1.0 + OUTLINE_WANDER * wander)
        limit = radius * 1.25 + STEP
        keep = ~(d2 > limit * limit)
        if not keep.any():
            continue
        v, s, d2, radius = v[keep], s[keep], d2[keep], radius[keep]
        covered[v] = 1
        c = np.maximum(1.0 - d2 / (radius * radius), 0.0)
        cap = c * c
        rise = lerp(peak_a, peak_b, s) * cap
        sumsq[v] = np.maximum(sumsq[v].astype(np.float64), rise).astype(F32)
        w = cap + 0.05
        ground[v] = (ground[v].astype(np.float64) + w * lerp(ay, by, s)).astype(F32)
        weight[v] = (weight[v].astype(np.float64) + w).astype(F32)
        t = s.astype(F32)[:, None]
        mixed = tints[ka] + (tints[kb] - tints[ka]) * t
        soil[v] = soil[v] + mixed * w.astype(F32)[:, None]
    at = np.flatnonzero(covered)
    up = np.zeros(total, F32)
    low = np.zeros(total, F32)
    if len(at):
        px = ((x0 + at % nx) * STEP).astype(np.float64)
        pz = ((z0 + at // nx) * STEP).astype(np.float64)
        crest = 1.0 + HEIGHT_WANDER * (0.65 * noise(wx + px, wy - pz, CREST_WAVE, 29) + 0.35 * noise(wx + px, wy - pz, CREST_WAVE * 0.4, 31))
        rise = sumsq[at].astype(np.float64) * crest
        rise = rise / _pow(1.0 + _pow(rise / CAP, 4.0), 0.25)
        under = land(px, pz)
        low[at] = np.where(np.isfinite(under), under - LAND_SINK,
                           ground[at].astype(np.float64) / weight[at].astype(np.float64)).astype(F32)
        up[at] = (low[at].astype(np.float64) + rise - SINK - SKIRT * (1.0 - smoothstep(0.0, SINK + 0.1, rise))).astype(F32)
    first_x = math.floor(window[0] / STEP)
    first_z = math.floor(window[1] / STEP)
    last_x = math.ceil((window[0] + window[2]) / STEP) - 1
    last_z = math.ceil((window[1] + window[3]) / STEP) - 1
    zz, xx = np.meshgrid(np.arange(first_z, last_z + 1), np.arange(first_x, last_x + 1), indexing="ij")
    a = ((zz - z0) * nx + (xx - x0)).ravel()
    whole = (covered[a] == 1) & (covered[a + 1] == 1) & (covered[a + nx] == 1) & (covered[a + nx + 1] == 1)
    a = a[whole]
    sums = sumsq[a].astype(np.float64) + sumsq[a + 1] + sumsq[a + nx] + sumsq[a + nx + 1]
    cells = a[sums > 0.0]
    if len(cells) == 0:
        return None
    corners = np.stack([cells, cells + 1, cells + nx, cells + nx + 1], axis=1)
    flat_corners = corners.ravel()
    unique, first = np.unique(flat_corners, return_index=True)
    verts = unique[np.argsort(first)]
    order = np.full(total, -1, np.int64)
    order[verts] = np.arange(len(verts))

    def near(offset):
        other = verts + offset
        inside = (other >= 0) & (other < total)
        safe = np.where(inside, other, verts)
        use = inside & (covered[safe] == 1)
        return np.where(use, up[safe], up[verts]).astype(np.float64)

    px = ((x0 + verts % nx) * STEP).astype(np.float64)
    pz = ((z0 + verts // nx) * STEP).astype(np.float64)
    sx = (near(-1) - near(1)).astype(F32)
    sy = np.full(len(verts), F32(2.0 * STEP), F32)
    sz = (near(-nx) - near(nx)).astype(F32)
    lsq = sx * sx + sy * sy + sz * sz
    ln = np.sqrt(lsq)
    with np.errstate(invalid="ignore", divide="ignore"):
        normals = np.stack([np.where(lsq != 0, sx / ln, F32(0)), np.where(lsq != 0, sy / ln, F32(0)),
                            np.where(lsq != 0, sz / ln, F32(0))], axis=1).astype(F32)
    tint = soil[verts] / weight[verts][:, None]
    colours = paint(normals[:, 1].astype(np.float64), up[verts].astype(np.float64) - low[verts].astype(np.float64), tint,
                    noise(wx + px, wy - pz, 1.3, 53))
    vertices = np.stack([px.astype(F32), up[verts], pz.astype(F32)], axis=1).astype(F32)
    indices = np.stack([order[corners[:, 0]], order[corners[:, 1]], order[corners[:, 2]], order[corners[:, 1]], order[corners[:, 3]],
                        order[corners[:, 2]]], axis=1).ravel().astype(np.int32)
    return vertices, normals, colours, indices


def _lerp_colour(a, b, t):
    return (a + (b - a) * np.asarray(t, F32).reshape(-1, 1)).astype(F32)


def paint(ny, rise, tint, patch):
    tint = np.asarray(tint, F32)
    gap_v = (tint[:, :3].astype(np.float64) - EARTH_TINT[:3].astype(np.float64)).astype(F32)
    gap = np.sqrt(gap_v[:, 0] * gap_v[:, 0] + gap_v[:, 1] * gap_v[:, 1] + gap_v[:, 2] * gap_v[:, 2]).astype(np.float64)
    earth = 1.0 - smoothstep(EARTH_NEAR, SAND_FROM, gap)
    shade = np.clip(0.5 + 0.5 * patch, 0.0, 1.0)
    count = len(tint)
    green = _lerp_colour(np.broadcast_to(GRASS, (count, 4)), np.broadcast_to(GRASS_DARK, (count, 4)), shade * 0.8)
    steep = 0.85 * smoothstep(0.78, 0.5, ny) * smoothstep(0.06, 0.25, rise)
    soil = _lerp_colour(np.broadcast_to(SOIL, (count, 4)), tint, np.full(count, 0.15))
    grassy = _lerp_colour(green, soil, steep)
    dark = tint.copy()
    dark[:, :3] = tint[:, :3] * (F32(1.0) - F32(0.12))
    sand = _lerp_colour(tint, dark, shade * 0.6)
    return _lerp_colour(sand, grassy, earth)
