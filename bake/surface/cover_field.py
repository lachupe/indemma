import struct
import zlib

import numpy as np

from bake.shared import cover_codecs as cc
from bake.shared import grid
from bake.surface import land_table
from bake.shared.noise import cell_hash
from bake.shared import piece_runner, tile_pieces
from bake.shared.tile_pieces import digest_of

CELL = int(grid.CELL_UNITS)
TILE_CELLS = 16
TILE = CELL * TILE_CELLS
REACH = 2
DRAWN_BYTES = 20
GRASS_AT = 20
PULL_AT = 24
BYTES = 28
KEYS = 0
WEIGHTS = 4
STATES = 8
STATE_SHARE = 9
BLOOM = 10
OPEN = 11
ACCENTS = 12
ACCENT_SHARES = 16
ENTRIES = 4
VARIANT_AT = 5
FEW_BIT = 32
STATE_B_AT = 3
GRASS_STATE_AT = 5
KEY_COUNT = 128
ACCENT_COUNT = 32
STATE_COUNT = 8
UNSEEN = 1 << 20
PATCH_GRAIN_UNITS = 2.5
BLOCK = 4096

CROP = np.zeros(32, bool)
CROP[[cc.B[k] for k in cc.CROP_KINDS]] = True
GRASS = np.ones(32, bool)
GRASS[[n for n, row in enumerate(cc.BASE_ROWS) if n > 0 and not row["grass"]]] = False
EDGE_ROWS = np.array(cc.edge_rows(), np.float64)
EDGE_OPEN = cc.EDGE_KINDS.index("open")
EDGE_WATER = cc.EDGE_KINDS.index("water")
PATCH_ROWS = np.zeros((cc.PATCH_MASK + 1, 3), np.float64)
PATCH_ROWS[:len(cc.PATCH_ROWS)] = cc.PATCH_ROWS
SIZE_SHARE = np.array(cc.SIZE_SHARE, np.float64)
STEP4 = ((-1, 0), (0, -1), (1, 0), (0, 1))


class Window:
    def __init__(self, base, accent, region, left, top, plots=()):
        self.base = np.asarray(base, np.uint8)
        self.accent = np.asarray(accent, np.uint8)
        self.region = np.asarray(region, np.uint8)
        self.left = int(left)
        self.top = int(top)
        self.plots = {(int(plot["cell"][0]), int(plot["cell"][1])): tuple(float(v) for v in plot["bounds"])
                      for plot in plots}

    @classmethod
    def from_cover(cls, texels, box, plots=()):
        pictures = (np.ascontiguousarray(texels[:, at::cc.TEXELS_PER_CELL]) for at in (0, 1, cc.REGION_TEXEL))
        return cls(*pictures, box["west"], -box["north"], plots)

    def read(self, texels, x, s):
        rows, cols = texels.shape[:2]
        cx, cs = x - self.left, s - self.top
        inside = (cx >= 0) & (cs >= 0) & (cx < cols) & (cs < rows)
        if inside.all():
            return texels.reshape(-1, 4).take(cs * cols + cx, axis=0).astype(np.int64)
        out = np.zeros(x.shape + (4,), np.int64)
        out[inside] = texels[cs[inside], cx[inside]]
        return out

    def cut(self, left, top, cols, rows):
        x, s = np.meshgrid(np.arange(left, left + cols), np.arange(top, top + rows))
        plots = [{"cell": cell, "bounds": bounds} for cell, bounds in self.plots.items()
                 if left <= cell[0] < left + cols and top <= cell[1] < top + rows]
        return Window(self.read(self.base, x, s), self.read(self.accent, x, s), self.read(self.region, x, s), left, top, plots)


def value_noise(px, py):
    ix, iy = np.floor(px), np.floor(py)
    fx, fy = px - ix, py - iy
    fx, fy = fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy)
    a, b = cell_hash(ix, iy), cell_hash(ix + 1, iy)
    c, d = cell_hash(ix, iy + 1), cell_hash(ix + 1, iy + 1)
    top, low = a + (b - a) * fx, c + (d - c) * fx
    return top + (low - top) * fy


def wander(pe, ps):
    we, ws = np.zeros_like(pe), np.zeros_like(ps)
    for amp, length, turn in cc.COVER_WARP:
        qx = (np.cos(turn) * pe - np.sin(turn) * ps) / length
        qy = (np.sin(turn) * pe + np.cos(turn) * ps) / length
        we += (value_noise(qx + 3.1, qy + 8.3) - 0.5) * 2.0 * amp
        ws += (value_noise(qx + 41.9, qy + 12.7) - 0.5) * 2.0 * amp
    return we, ws


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / np.maximum(e1 - e0, 1e-12), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def kind_of(byte):
    return byte & cc.KIND_MASK


def variant_of(base):
    return (base[..., 3] >> cc.VARIANT_SHIFT) & cc.VARIANT_MASK


def is_crop(base):
    return CROP[kind_of(base[..., 0])] & (variant_of(base) != cc.VARIANT_WILD)


def soft_sides(base):
    return np.where(is_crop(base), 0, cc.split_edges(base))


def edge_kind(base):
    return np.where(is_crop(base), EDGE_OPEN, (base[..., 1] >> cc.EDGE_KIND_SHIFT) & cc.EDGE_KIND_MASK)


def add(table, at, key, weight):
    table.reshape(-1)[at * table.shape[1] + key] += weight


class Mix:
    def __init__(self, count, keys=KEY_COUNT):
        self.at = np.arange(count)
        self.kinds = np.zeros((count, keys))
        self.states = np.zeros((count, STATE_COUNT))
        self.bloom = np.zeros(count)
        self.open = np.zeros(count)
        self.total = np.zeros(count)
        self.shares = np.zeros((count, ACCENT_COUNT))
        self.few = np.zeros((count, ACCENT_COUNT), bool)
        self.seen = np.full((count, ACCENT_COUNT), UNSEEN, np.int32)
        self.grass = np.zeros((count, len(GRASS)))
        self.grass_states = np.zeros((count, STATE_COUNT))
        self.pull = np.zeros(count)
        self.pull_kind = np.full(count, EDGE_OPEN, np.int64)

    def kind(self, key, weight):
        add(self.kinds, self.at, key, weight)

    def grass_kind(self, kind, weight, alpha):
        add(self.grass, self.at, kind, weight)
        add(self.grass_states, self.at, alpha & cc.STATE_MASK, weight)

    def state(self, alpha, weight):
        add(self.states, self.at, alpha & cc.STATE_MASK, weight)
        self.bloom += np.where((alpha & cc.BLOOM_BIT) != 0, weight, 0.0)

    def accent(self, kind, share, few, order):
        on = (kind > 0) & (share > 0.0)
        at, kind = self.at[on], kind[on]
        self.shares[at, kind] += share[on]
        self.few[at, kind] |= few[on]
        self.seen[at, kind] = np.minimum(self.seen[at, kind], order)

    def cell_accents(self, texel, weight, home, order):
        for slot in range(cc.ACCENT_SLOTS):
            byte = texel[..., slot]
            kind = byte & cc.ACCENT_KIND_MASK
            size = (byte >> cc.ACCENT_SIZE_SHIFT) & cc.ACCENT_SIZE_MASK
            seeded = (byte & cc.ACCENT_SEEDED) != 0
            self.accent(kind, weight * SIZE_SHARE[size], home & (size == 1) & seeded, order * cc.ACCENT_SLOTS + slot)


def kept(weights, count):
    order = np.argsort(-weights, axis=1, kind="stable")[:, :count]
    top = np.take_along_axis(weights, order, axis=1)
    held = top.sum(axis=1)
    boost = np.where(held > 0.0, weights.sum(axis=1) / np.maximum(held, 1e-12), 0.0)
    return order, top * boost[:, None]


def edge_pull(window, r, r_u, pe, ps):
    home = np.floor(r).astype(np.int64)
    f = r - home - 0.5
    depth = (0.5 + f[:, 0], 0.5 + f[:, 1], 0.5 - f[:, 0], 0.5 - f[:, 1])
    home_base = window.read(window.base, home[:, 0], home[:, 1])
    own = soft_sides(home_base)
    home_kind = edge_kind(home_base)
    grain = 1.0 + (value_noise(pe / cc.EDGE_GRAIN[0], ps / cc.EDGE_GRAIN[0]) - 0.5) * 2.0 * cc.EDGE_GRAIN[1]
    best = np.zeros(len(pe))
    toward = home.copy()
    kind = np.full(len(pe), EDGE_OPEN, np.int64)
    for side, (dx, ds) in enumerate(STEP4):
        beside = window.read(window.base, home[:, 0] + dx, home[:, 1] + ds)
        beside_kind = edge_kind(beside)
        mine = ((own >> side) & 1) != 0
        theirs = ~mine & (((soft_sides(beside) >> ((side + 2) & 3)) & 1) != 0)
        k = np.where(mine, beside_kind, np.where(theirs, home_kind, EDGE_OPEN))
        band = np.where(mine, EDGE_ROWS[k, 0] * grain, cc.EDGE_OUT)
        p = np.where((mine | theirs) & (k != EDGE_WATER), 1.0 - smoothstep(0.0, band, depth[side]), 0.0)
        better = p > best
        best = np.where(better, p, best)
        kind = np.where(better, k, kind)
        toward[:, 0] = np.where(better, home[:, 0] + np.where(mine, dx, 0), toward[:, 0])
        toward[:, 1] = np.where(better, home[:, 1] + np.where(mine, ds, 0), toward[:, 1])
    home_u = np.floor(r_u).astype(np.int64)
    f_u = r_u - home_u - 0.5
    depth_u = (0.5 + f_u[:, 0], 0.5 + f_u[:, 1], 0.5 - f_u[:, 0], 0.5 - f_u[:, 1])
    own_u = soft_sides(window.read(window.base, home_u[:, 0], home_u[:, 1]))
    for side, (dx, ds) in enumerate(STEP4):
        beside = window.read(window.base, home_u[:, 0] + dx, home_u[:, 1] + ds)
        bank = (((own_u >> side) & 1) != 0) & (edge_kind(beside) == EDGE_WATER)
        p = np.where(bank, 1.0 - smoothstep(0.0, EDGE_ROWS[EDGE_WATER, 0] * grain, depth_u[side]), 0.0)
        better = p > best
        best = np.where(better, p, best)
        kind = np.where(better, EDGE_WATER, kind)
        toward[:, 0] = np.where(better, home_u[:, 0] + dx, toward[:, 0])
        toward[:, 1] = np.where(better, home_u[:, 1] + ds, toward[:, 1])
    return best, toward, kind


def natural(window, pe, ps, r_u, fade):
    count = len(pe)
    variants = variant_of(window.base)
    lush = (variants == cc.VARIANT_WILD) & ~CROP[kind_of(window.base[..., 0])]
    has_lush = bool(lush.any())
    mix = Mix(count, KEY_COUNT if has_lush or (variants == cc.VARIANT_CRACKED).any() else 1 << VARIANT_AT)
    we, ws = wander(pe, ps)
    r = np.stack([(pe + we) / CELL + 0.5, (ps + ws) / CELL + 0.5], -1)
    home = np.floor(r).astype(np.int64)
    sx = np.where(r[:, 0] - home[:, 0] >= 0.5, 1, -1)
    ss = np.where(r[:, 1] - home[:, 1] >= 0.5, 1, -1)
    at4 = ((home[:, 0], home[:, 1]), (home[:, 0] + sx, home[:, 1]), (home[:, 0], home[:, 1] + ss), (home[:, 0] + sx, home[:, 1] + ss))
    base4 = [window.read(window.base, x, s) for x, s in at4]
    reg4 = [window.read(window.region, x, s) for x, s in at4]
    acc4 = [window.read(window.accent, x, s) for x, s in at4]
    alpha = [b[..., 3] for b in base4]
    crop4 = [is_crop(b) for b in base4]
    see1 = (np.where(sx > 0, alpha[0], alpha[1]) & cc.SHARP_EAST) == 0
    see2 = (np.where(ss > 0, alpha[0], alpha[2]) & cc.SHARP_SOUTH) == 0
    see3 = (see1 & ((np.where(ss > 0, alpha[1], alpha[3]) & cc.SHARP_SOUTH) == 0)) | (see2 & ((np.where(sx > 0, alpha[2], alpha[3]) & cc.SHARP_EAST) == 0))
    see4 = (np.ones(count, bool), see1, see2, see3)
    o = np.abs(r - home - 0.5)
    t = o * o * (3.0 - 2.0 * o)
    rw4 = [(1.0 - t[:, 0]) * (1.0 - t[:, 1]), t[:, 0] * (1.0 - t[:, 1]), (1.0 - t[:, 0]) * t[:, 1], t[:, 0] * t[:, 1]]
    rw4 = [np.where(see, w, 0.0) for see, w in zip(see4, rw4)]
    rw_sum = np.sum(rw4, axis=0)
    grain = (value_noise(pe / PATCH_GRAIN_UNITS + 0.71, ps / PATCH_GRAIN_UNITS + 0.23) - 0.5) * 2.0 * cc.PATCH_NOISE[1]
    pw4 = []
    for k, (x, s) in enumerate(at4):
        cls = reg4[k][..., 3] & cc.PATCH_MASK
        on = see4[k] & (cls > 0) & (kind_of(base4[k][..., 0]) > 0) & ~crop4[k]
        dx, ds = r[:, 0] - x - 0.5, r[:, 1] - s - 0.5
        if k == 0:
            dx, ds = np.where(see1, dx, 0.0), np.where(see2, ds, 0.0)
        row = PATCH_ROWS[cls]
        weight = row[:, 2] * (1.0 - smoothstep(row[:, 0], row[:, 1], np.hypot(dx, ds) + grain)) * (1.0 - fade)
        pw4.append(np.where(on, weight, 0.0))
    p_sum = np.sum(pw4, axis=0)
    p_scale = np.where(p_sum > 1.0, 1.0 / np.maximum(p_sum, 1e-12), 1.0)
    region_w = (1.0 - p_sum * p_scale) / np.maximum(rw_sum, 1e-4)
    pull, toward, pull_kind = edge_pull(window, r, r_u, pe, ps)
    mix.pull, mix.pull_kind = pull, pull_kind
    region_w = region_w * (1.0 - pull)
    p_scale = p_scale * (1.0 - pull)
    seen = np.zeros_like(mix.kinds)
    for k in range(4):
        w = rw4[k] * region_w
        ra, rb = kind_of(reg4[k][..., 0]), kind_of(reg4[k][..., 1])
        share = reg4[k][..., 2] / 255.0
        wa, wb = np.where(GRASS[ra], 0.0, w * share), np.where(GRASS[rb], 0.0, w * (1.0 - share))
        own = kind_of(base4[k][..., 0])
        grassy = (own > 0) & GRASS[own]
        named = ra > 0
        mix.grass_kind(np.where(grassy, own, ra), np.where(named & GRASS[ra], w * share, 0.0), alpha[k])
        mix.grass_kind(np.where(grassy, own, rb), np.where(named & GRASS[rb], w * (1.0 - share), 0.0), alpha[k])
        variant = variant_of(base4[k])
        wild = 0
        if has_lush:
            wild = np.where((variant == cc.VARIANT_WILD) & ~CROP[own], cc.VARIANT_WILD << VARIANT_AT, 0)
            ra = ra + wild * (ra == own)
            rb = rb + wild * (rb == own)
        add(seen, mix.at, ra, wa)
        add(seen, mix.at, rb, wb)
        mix.state(alpha[k], wa + wb)
        pw = pw4[k] * p_scale
        ka, kb = kind_of(base4[k][..., 0]), kind_of(base4[k][..., 1])
        detail = np.where(variant == cc.VARIANT_CRACKED, cc.VARIANT_CRACKED << VARIANT_AT, wild)
        share = base4[k][..., 2] / 255.0
        wa, wb = np.where(GRASS[ka], 0.0, pw * share), np.where(GRASS[kb], 0.0, pw * (1.0 - share))
        mix.grass_kind(ka, np.where(GRASS[ka], pw * share, 0.0), alpha[k])
        mix.grass_kind(kb, np.where(GRASS[kb], pw * (1.0 - share), 0.0), alpha[k])
        add(seen, mix.at, ka + detail, wa)
        add(seen, mix.at, kb + detail, wb)
        mix.state(alpha[k], wa + wb)
    order, top = kept(seen, cc.RADIAL_KINDS)
    for n in range(cc.RADIAL_KINDS):
        mix.kind(order[:, n], top[:, n])
    mix.total = seen.sum(axis=1)
    toward_base = window.read(window.base, toward[:, 0], toward[:, 1])
    toward_region = window.read(window.region, toward[:, 0], toward[:, 1])
    bare = kind_of(toward_region[..., 0]) == 0
    ta = np.where(bare, cc.B["grass"], kind_of(toward_region[..., 0]))
    tk = np.where(kind_of(toward_region[..., 1]) == 0, ta, kind_of(toward_region[..., 1]))
    share = np.where(bare, 1.0, toward_region[..., 2] / 255.0)
    row = EDGE_ROWS[pull_kind]
    named = row[:, 3] >= 0.0
    ta = np.where(named, np.rint(row[:, 3]).astype(np.int64), ta)
    tk = np.where(named, np.rint(row[:, 4]).astype(np.int64), tk)
    share = np.where(named, row[:, 5], share)
    wa, wb = pull * share, pull * (1.0 - share)
    mix.open = np.where(GRASS[ta], wa, 0.0) + np.where(GRASS[tk], wb, 0.0)
    mix.grass_kind(ta, np.where(GRASS[ta], wa, 0.0), toward_base[..., 3])
    mix.grass_kind(tk, np.where(GRASS[tk], wb, 0.0), toward_base[..., 3])
    wa, wb = np.where(GRASS[ta], 0.0, wa), np.where(GRASS[tk], 0.0, wb)
    mix.kind(ta, wa)
    mix.kind(tk, wb)
    mix.state(toward_base[..., 3], wa + wb)
    mix.total = mix.total + wa + wb
    dist4 = [np.hypot(r[:, 0] - x - 0.5, r[:, 1] - s - 0.5) for x, s in at4]
    near4 = [see4[k] & ~crop4[k] for k in range(4)]
    near = np.min([np.where(near4[k], dist4[k], 1e9) for k in range(4)], axis=0)
    raw4 = [np.where(near4[k], 1.0 - smoothstep(cc.RADIAL_CORE, cc.RADIAL_REACH, cc.RADIAL_CORE + dist4[k] - near), 0.0) for k in range(4)]
    raw_sum = np.sum(raw4, axis=0)
    for k in range(4):
        w = np.where(raw_sum > 0.0, raw4[k] / np.maximum(raw_sum, 1e-12), 0.0)
        w = np.where((w >= 0.002) & ((kind_of(base4[k][..., 0]) > 0) | (acc4[k] != 0).any(-1)), w, 0.0)
        mix.cell_accents(acc4[k], w, np.full(count, k == 0), k)
    brought = np.rint(row[:, 6]).astype(np.int64)
    mix.accent(brought, np.where(pull > 0.0, pull * row[:, 7], 0.0), np.zeros(count, bool), 4 * cc.ACCENT_SLOTS)
    return mix


def planted(window, r_u):
    count = len(r_u)
    mix = Mix(count)
    home = np.floor(r_u).astype(np.int64)
    base = window.read(window.base, home[:, 0], home[:, 1])
    region = window.read(window.region, home[:, 0], home[:, 1])
    accent = window.read(window.accent, home[:, 0], home[:, 1])
    f = r_u - home - 0.5
    strip = smoothstep(-cc.FIELD_EDGE_BAND, cc.FIELD_EDGE_BAND, np.max(np.abs(f) - (0.5 - cc.FIELD_MARGIN), axis=1))
    if window.plots:
        split = np.zeros(count, bool)
        crop = np.ones(count, np.float64)
        margin = cc.FIELD_MARGIN * CELL
        for (x, y), (left, top, right, bottom) in window.plots.items():
            on = (home[:, 0] == x) & (home[:, 1] == y)
            if not on.any():
                continue
            split |= on
            local = (r_u[on] - home[on]) * CELL
            half = np.array([(right - left) * 0.5, (bottom - top) * 0.5])
            q = np.abs(local - np.array([(left + right) * 0.5, (top + bottom) * 0.5])) - half
            outside = np.linalg.norm(np.maximum(q, 0.0), axis=1)
            signed = outside + np.minimum(np.max(q, axis=1), 0.0)
            distance = -signed
            crop[on] = smoothstep(-cc.FIELD_EDGE_BAND * CELL, cc.FIELD_EDGE_BAND * CELL, distance - margin)
        strip = np.where(split, 1.0 - crop, strip)
    variant = variant_of(base) << VARIANT_AT
    alpha = base[..., 3]
    ka, kb = kind_of(base[..., 0]), kind_of(base[..., 1])
    share = base[..., 2] / 255.0
    wa = np.where(GRASS[ka], 0.0, (1.0 - strip) * share)
    wb = np.where(GRASS[kb] | (ka == 0), 0.0, (1.0 - strip) * (1.0 - share))
    mix.kind(ka + variant, wa)
    mix.kind(kb + variant, wb)
    mix.state(alpha, wa + wb)
    mix.grass_kind(ka, np.where(GRASS[ka] & (ka > 0), (1.0 - strip) * share, 0.0), alpha)
    mix.grass_kind(kb, np.where(GRASS[kb] & (ka > 0), (1.0 - strip) * (1.0 - share), 0.0), alpha)
    mix.cell_accents(accent, wa + wb, np.ones(count, bool), 0)
    ha, hb = kind_of(region[..., 0]), kind_of(region[..., 1])
    share = region[..., 2] / 255.0
    sa = np.where(GRASS[ha], 0.0, strip * share)
    sb = np.where(GRASS[hb] | (ha == 0), 0.0, strip * (1.0 - share))
    mix.kind(ha + variant, sa)
    mix.kind(hb + variant, sb)
    mix.state(alpha, sa + sb)
    bare = ha == 0
    mix.grass_kind(np.where(bare, cc.B["grass"], ha), np.where(bare, strip, np.where(GRASS[ha], strip * share, 0.0)), alpha)
    mix.grass_kind(hb, np.where(~bare & GRASS[hb], strip * (1.0 - share), 0.0), alpha)
    mix.total = wa + wb + sa + sb
    return mix


def weight_bytes(weights, total):
    scaled = weights * 255.0
    low = np.floor(scaled + 1e-9)
    want = np.clip(np.rint(total * 255.0), 0, 255) - low.sum(axis=1)
    rank = np.argsort(np.argsort(-(scaled - low), axis=1, kind="stable"), axis=1, kind="stable")
    return (low + (rank < want[:, None])).astype(np.uint8)


def pack(mix):
    count = len(mix.total)
    out = np.zeros((count, BYTES), np.uint8)
    order, top = kept(mix.kinds, ENTRIES)
    held = weight_bytes(top, np.minimum(mix.total, 1.0))
    out[:, WEIGHTS:WEIGHTS + ENTRIES] = held
    out[:, KEYS:KEYS + ENTRIES] = np.where(held > 0, order, 0)
    states = np.argsort(-mix.states, axis=1, kind="stable")[:, :2]
    both = np.take_along_axis(mix.states, states, axis=1)
    second = np.where(both[:, 1] > 0.0, states[:, 1], states[:, 0])
    out[:, STATES] = states[:, 0] | (second << STATE_B_AT)
    out[:, STATE_SHARE] = np.rint(255.0 * both[:, 1] / np.maximum(both.sum(axis=1), 1e-12))
    out[:, BLOOM] = np.rint(255.0 * np.clip(mix.bloom / np.maximum(mix.total, 1e-12), 0.0, 1.0))
    out[:, OPEN] = np.rint(255.0 * np.clip(mix.open, 0.0, 1.0))
    first = np.argsort(mix.seen, axis=1, kind="stable")[:, :cc.ACCENT_SLOTS]
    shares = np.rint(255.0 * np.clip(np.take_along_axis(mix.shares, first, axis=1), 0.0, 1.0)).astype(np.uint8)
    few = np.take_along_axis(mix.few, first, axis=1)
    out[:, ACCENTS:ACCENTS + cc.ACCENT_SLOTS] = np.where(shares > 0, first | (few * FEW_BIT), 0)
    out[:, ACCENT_SHARES:ACCENT_SHARES + cc.ACCENT_SLOTS] = shares
    pair = np.argsort(-mix.grass, axis=1, kind="stable")[:, :2]
    held = np.take_along_axis(mix.grass, pair, axis=1)
    second = np.where(held[:, 1] > 0.0, pair[:, 1], pair[:, 0])
    state = np.argmax(mix.grass_states, axis=1)
    out[:, GRASS_AT] = pair[:, 0] | (state << GRASS_STATE_AT)
    out[:, GRASS_AT + 1] = second
    out[:, GRASS_AT + 2] = np.rint(255.0 * held[:, 0] / np.maximum(held.sum(axis=1), 1e-12))
    out[:, GRASS_AT + 3] = np.rint(255.0 * np.clip(mix.grass.sum(axis=1), 0.0, 1.0))
    out[:, PULL_AT] = np.rint(255.0 * np.clip(mix.pull, 0.0, 1.0))
    out[:, PULL_AT + 1] = mix.pull_kind
    return out


def rooms_at(pe, ps):
    return np.stack([pe / CELL + 0.5, ps / CELL + 0.5], -1)


def beside_cover(window, pe, ps):
    held = window.base.any(-1) | window.accent.any(-1) | window.region.any(-1)
    rows, cols = held.shape
    near = np.zeros((rows + 2 * REACH, cols + 2 * REACH), bool)
    for ds in range(2 * REACH + 1):
        for dx in range(2 * REACH + 1):
            near[ds:ds + rows, dx:dx + cols] |= held
    home = np.floor(rooms_at(pe, ps)).astype(np.int64)
    x, s = home[:, 0] - window.left + REACH, home[:, 1] - window.top + REACH
    inside = (x >= 0) & (s >= 0) & (x < near.shape[1]) & (s < near.shape[0])
    out = np.zeros(len(pe), bool)
    out[inside] = near[s[inside], x[inside]]
    return out


def at_points(window, pe, ps, fade):
    pe, ps = np.asarray(pe, np.float64).ravel(), np.asarray(ps, np.float64).ravel()
    at = np.flatnonzero(beside_cover(window, pe, ps))
    out = np.zeros((len(pe), BYTES), np.uint8)
    for first in range(0, len(at), BLOCK):
        part = at[first:first + BLOCK]
        out[part] = block_at(window, pe[part], ps[part], fade)
    return out


def block_at(window, pe, ps, fade):
    r_u = rooms_at(pe, ps)
    home = np.floor(r_u).astype(np.int64)
    crop = is_crop(window.read(window.base, home[:, 0], home[:, 1]))
    out = np.empty((len(pe), BYTES), np.uint8)
    if crop.any():
        out[crop] = pack(planted(window, r_u[crop]))
    if not crop.all():
        wild = ~crop
        out[wild] = pack(natural(window, pe[wild], ps[wild], r_u[wild], fade))
    return out


def tile_points(tile_x, tile_s):
    along = np.arange(TILE) + 0.5 - CELL / 2
    return np.meshgrid(tile_x * TILE + along, tile_s * TILE + along)


def tile_window(window, tile_x, tile_s):
    side = TILE_CELLS + 2 * REACH
    return window.cut(tile_x * TILE_CELLS - REACH, tile_s * TILE_CELLS - REACH, side, side)


def tile(window, tile_x, tile_s, fade):
    pe, ps = tile_points(tile_x, tile_s)
    return at_points(tile_window(window, tile_x, tile_s), pe, ps, fade).reshape(TILE, TILE, BYTES)


def split(points):
    p = np.asarray(points).astype(np.int64)
    keys = p[..., KEYS:KEYS + ENTRIES]
    accents = p[..., ACCENTS:ACCENTS + cc.ACCENT_SLOTS]
    return {
        "kinds": keys & cc.KIND_MASK,
        "variants": keys >> VARIANT_AT,
        "weights": p[..., WEIGHTS:WEIGHTS + ENTRIES] / 255.0,
        "state_a": p[..., STATES] & cc.STATE_MASK,
        "state_b": (p[..., STATES] >> STATE_B_AT) & cc.STATE_MASK,
        "state_b_share": p[..., STATE_SHARE] / 255.0,
        "bloom": p[..., BLOOM] / 255.0,
        "open": p[..., OPEN] / 255.0,
        "accents": accents & cc.ACCENT_KIND_MASK,
        "few": (accents & FEW_BIT) != 0,
        "accent_shares": p[..., ACCENT_SHARES:ACCENT_SHARES + cc.ACCENT_SLOTS] / 255.0,
        "grass_a": p[..., GRASS_AT] & cc.KIND_MASK,
        "grass_b": p[..., GRASS_AT + 1] & cc.KIND_MASK,
        "grass_a_share": p[..., GRASS_AT + 2] / 255.0,
        "grass": p[..., GRASS_AT + 3] / 255.0,
        "grass_state": (p[..., GRASS_AT] >> GRASS_STATE_AT) & cc.STATE_MASK,
        "pull": p[..., PULL_AT] / 255.0,
        "pull_kind": p[..., PULL_AT + 1],
    }


MAGIC = b"GFLD"
FILE = "ground_field.bin"
VERSION = 3
HEAD = "<4sIIII"
ENTRY = "<iiQI"


LAYERS = BYTES // 4
DRAWN_LAYERS = DRAWN_BYTES // 4


def spec():
    return {"file": FILE, "tile": TILE, "bytes": BYTES, "version": VERSION, "layers": LAYERS,
            "layout": "tiles of points a unit apart keyed by absolute east and south; a tile is its RGBA8 pictures one after another, deflated (bake/surface/cover_field.py)"}


def blob_of(points):
    points = np.asarray(points, np.uint8)
    if not np.any(points):
        return b""
    side = points.shape[0]
    return zlib.compress(np.ascontiguousarray(points.reshape(side, side, LAYERS, 4).transpose(2, 0, 1, 3)).tobytes(), 9)


def pack_blobs(blobs):
    held = {at: blob for at, blob in blobs.items() if blob}
    at_byte = struct.calcsize(HEAD) + len(held) * struct.calcsize(ENTRY)
    out = [struct.pack(HEAD, MAGIC, VERSION, TILE, BYTES, len(held))]
    for at in sorted(held):
        out.append(struct.pack(ENTRY, at[0], at[1], at_byte, len(held[at])))
        at_byte += len(held[at])
    return b"".join(out + [held[at] for at in sorted(held)])


def pack_file(tiles):
    return pack_blobs({at: blob_of(points) for at, points in tiles.items()})


def tiles_of(window):
    rows, cols = np.nonzero(window.base[..., 0] | window.accent.any(-1))
    found = set()
    for dx in (-REACH, 0, REACH):
        for ds in (-REACH, 0, REACH):
            found.update(zip(((cols + window.left + dx) // TILE_CELLS).tolist(), ((rows + window.top + ds) // TILE_CELLS).tolist()))
    return sorted(found)


def tile_name(at):
    return "%d_%d" % at


def tile_reads(window, at):
    cut = tile_window(window, at[0], at[1])
    reads = {"base": digest_of(cut.base), "accent": digest_of(cut.accent), "region": digest_of(cut.region)}
    if cut.plots:
        reads["plots"] = digest_of(sorted(cut.plots.items()))
    return reads


def digest_inputs(window):
    inputs = (window.base, window.accent, window.region)
    return inputs + (sorted(window.plots.items()),) if window.plots else inputs


SOLVING = {}


def solve_one(at):
    return at, blob_of(tile(SOLVING["window"], at[0], at[1], land_table.NEAR_FADE))


def solve(window, todo, workers, done=None):
    """{tile: blob} of the tiles `todo`, each handed to done(tile, blob) as it is solved."""
    if not todo:
        return {}
    SOLVING["window"] = window
    out = {}

    def take(_job, solved):
        at, blob = solved
        out[at] = blob
        if done is not None:
            done(at, blob)
    try:
        piece_runner.as_done(solve_one, todo, workers, take, step="cover_field", min_items=2)
        return out
    finally:
        SOLVING.clear()


def build(window, step=None, workers=1, say=print, store=None):
    tiles = tiles_of(window)
    if step is None:
        return pack_blobs(solve(window, tiles, workers))
    names = {at: tile_name(at) for at in tiles}
    record = tile_pieces.TileRecords(step, store=store)
    try:
        dirty = record.plan([names[at] for at in tiles], ctx={"format": digest_of((VERSION, TILE, BYTES, REACH))},
                            tile_in={names[at]: tile_reads(window, at) for at in tiles})
        kept = record.kept_bytes([names[at] for at in tiles if names[at] not in dirty])
        todo = [at for at in tiles if names[at] not in kept]
        blobs = solve(window, todo, workers, lambda at, blob: record.keep(names[at], blob))
        replayed = [at for at in tiles if at not in blobs]
        say("  ground field (pieces, %s): %s" % (step, tile_pieces.summary(record, {names[at] for at in todo}, replayed)))
        outcomes = {names[at]: blobs[at] for at in todo}
        outcomes.update({names[at]: None for at in replayed})
        record.finish(outcomes)
        blobs.update({at: kept[names[at]] for at in replayed})
        return pack_blobs(blobs)
    finally:
        record.close()
