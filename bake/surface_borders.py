"""The surface's room borders (FEAT.67 step A): ridges, steps, banks, gullies along the sides no exit crosses.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections
import math
import time

import numpy as np

from bake import ctx, land_mask, surface_pieces, words
from bake.common import log
from bake.ctx import point_cell, pmap, pt_of
from bake.noise import smoothstep, value_noise
from bake.surface_cuts import SIDE_NAME, SIDE_VEC
from bake.grid import STEP_MAX, rects_meet
from bake.surface_plates import plate_sd, wet_at
from bake.surface_recipe import STEEP_CUT, UNIT


# =============================================================================================================================
# Room borders (FEAT.67 step A, the user 2026-10-18: "the land itself"): along every room side no exit crosses, the land shapes the
# border: a ridge or a step on mountains and hills, a low bank in fields and forest, a gully or a stream bed where water is near. The
# crest wanders in the clear gap the two plates leave, never on the cell line (BORDER_OFF_LINE), and the relief is let down to nothing at
# the plates, the walked corridors, the cuts and the water, so no floor, walk or cliff changes. Exit sides are left open: the gap.
# =============================================================================================================================
BORDER_KIND = {"rock": ("ridge", 3.6), "mountains": ("ridge", 3.2), "hills": ("ridge", 1.5), "forest": ("bank", 1.0), "field": ("bank", 0.8)}
# a rock fin (FEAT.91 package 10, ADVICE-GEOMETRY.md 2.5 "a room across"): between rooms of rock or the mountains the ridge stands 2.5-4,
# its height up to FIN_SHARE of its half width (a steep fin, not a swell; the others 0.6), its top broken by the mountains' crags
# (bake/mountain.py crags(), the one source) by FIN_CRAGS of its height
FIN_CLASSES = ("rock", "mountains")
BORDER_STEP = {"rock": STEP_MAX, "mountains": 2.1, "hills": 1.5}   # a step's lip keeps the old ridge heights (a drop is the cut's, not a fin)
FIN_SHARE = 0.95
FIN_CRAGS = 0.35
BORDER_RANK = {"field": 0, "forest": 1, "hills": 2, "mountains": 3, "rock": 4}
BORDER_BED = 1.0                 # a gully's or stream bed's depth (units)
BORDER_OFF_LINE = 1.6            # the crest's least distance from the cell line (units)
BORDER_CLEAR = 0.75              # the relief's least distance from a plate's rim (units); it rises to full over BORDER_RAMP
BORDER_RAMP = 1.5
BORDER_HW_MIN = 1.6              # the narrowest half width a relief takes; a narrower gap gets none (the accents, step C, border it)
BORDER_HW_MAX = 4.0
BORDER_WANDER = 1.4              # units: the crest's sway across its band, on top of the wander over the gap
BORDER_WATER_BERTH = 6.0        # units more kept from a room of water's plate
BORDER_WET = 0.15                # water this near (the coarse wetness at the side's middle) makes a bank a stream bed
WET_NAMES = words.WET_NAMES
# the codes of a side in surface.json `borders` (one letter a side, n e s w): what borders it, or why nothing of the land does
BORDER_CODES = {"ridge": "R", "step": "S", "bank": "B", "gully": "G", "bed": "V", "exit": "X", "drop": "D", "water": "W", "town": "T",
                "feature": "F", "tight": "N", "place": "P", "none": "-"}


def on_cells(r):
    """Whether a room's rect is made of whole grid cells (a place of a local space shares a cell with others: no border of the land)."""
    w, s, ww, hh = r["rect"]
    return all(abs(v - round(v)) < 1e-3 for v in (w + 0.5, s + 0.5, ww, hh))


def border_class(r):
    """A room's class for its border: a road is the land it runs through (field), a town or a built floor none (walls and buildings, step C)."""
    if r is None:
        return None
    if r["terrain"] == "ROAD":
        return "field"
    if r["cls"] in ("city", "water"):
        return None
    return r["cls"] if r["cls"] in BORDER_RANK else None


def fin_class(r, o):
    """Whether the ridge between room r and o (None: open land) is a rock fin: both of rock or the mountains (FIN_CLASSES)."""
    return border_class(r) in FIN_CLASSES and (o is None or border_class(o) in FIN_CLASSES)


def border_kind(r, o, df, wet):
    """The relief of a side between room r and o (None: open land across): its kind and height (negative: a dip)."""
    cr, co = border_class(r), border_class(o) if o is not None else border_class(r)
    cls = cr if BORDER_RANK[cr] >= BORDER_RANK.get(co, -1) else co
    words = r["name"] + " " + (o["name"] if o is not None else "")
    hv = (int(r["id"]) * 7 + (int(o["id"]) if o is not None else 3) * 13) % 97
    if cls in ("rock", "mountains", "hills"):
        kind, amp = BORDER_KIND[cls]
        return ("step", BORDER_STEP[cls] * 0.8) if abs(df) >= 1.0 else (kind, amp)
    if abs(df) >= STEEP_CUT:
        return "step", 0.8
    if wet >= BORDER_WET or WET_NAMES.search(words):
        return "bed", -BORDER_BED
    if cls == "forest" and hv % 3 == 0:
        return "gully", -0.8 * BORDER_BED
    return BORDER_KIND[cls]


def _border_corridors(C, pairs):
    """The walks the borders keep off: every walked corridor and, for a pair whose plates touch (no corridor), the line between the two
    centres; as (segment points, half width) bucketed by the cells their boxes touch."""
    walks = [(rec["seg"].astype(np.float64), rec["width"] / 2.0) for rec in C.corridors]
    have = {(rec["a"], rec["b"]) for rec in C.corridors}
    for a, b in pairs:
        if (a, b) in have or (b, a) in have:
            continue
        pa, pb = C.plate_by_id.get(a), C.plate_by_id.get(b)
        if pa is None or pb is None:
            continue
        seg = np.stack([np.linspace(pa["ci"], pb["ci"], 24), np.linspace(pa["cj"], pb["cj"], 24)], 1)
        walks.append((seg, 2.0))
    C.border_walks = walks
    out = collections.defaultdict(list)
    for k, (seg, _) in enumerate(walks):
        x0, y1 = point_cell(seg[:, 0].min(), seg[:, 1].min())
        x1, y0 = point_cell(seg[:, 0].max(), seg[:, 1].max())
        for cx in range(int(math.floor(x0 - 0.5)), int(math.floor(x1 + 0.5)) + 2):
            for cy in range(int(math.floor(y0 - 0.5)), int(math.floor(y1 + 0.5)) + 2):
                out[(cx, cy)].append(k)
    return out


def border_side(C, r, letter):
    """The relief of one side of room r: (code, patch (j0, i0, values) or None, counts by kind of the samples)."""
    i = r["id"]
    p = C.plate_by_id.get(i)
    d = SIDE_NAME[letter]
    ex, ny = SIDE_VEC[letter]
    w, s, ww, hh = r["rect"]
    if not on_cells(r):
        return "place", None, {}
    if p is None or p["kind"] == "bridge" or border_class(r) is None:
        return "town" if r["cls"] == "city" else "water" if r["cls"] == "water" else "none", None, {}
    if (i, letter) in C.open_side_letters:
        return "water", None, {}
    if (i, letter) in C.portal_sides:
        return "feature", None, {}
    # the side line in cells: from its start (west or south end) along `along`
    if ex:
        x_line = w + ww if ex > 0 else w
        start, length = (x_line, s), hh
        along = (0.0, 1.0)
    else:
        y_line = s + hh if ny > 0 else s
        start, length = (w, y_line), ww
        along = (1.0, 0.0)
    L = length * 16.0
    n = max(int(round(L)), 2) + 1
    a_u = np.linspace(1.0, L - 1.0, n)              # units along the side (not at the corners: the rooms there are diagonal)
    cand = np.arange(-7.0, 7.01, 0.25)              # units across (+ into the room across)
    exits_here = [(targets, flags) for direction, targets, flags in r["exits"] if direction == d and "NO_EXIT" not in flags]
    status = []
    across = []
    for a in a_u:
        px, py = start[0] + along[0] * a / 16.0, start[1] + along[1] * a / 16.0
        o = C.index.at(px + ex * 4.0 / 16.0, py + ny * 4.0 / 16.0, skip=i)
        if o is not None and not rects_meet(r["rect"], o["rect"]):
            o = None
        if o is None:
            blocker = C.all_index.at(px + ex * 4.0 / 16.0, py + ny * 4.0 / 16.0)
            if blocker is not None and blocker["id"] != i:
                status.append("feature"); across.append(None); continue
            if exits_here:
                status.append("exit"); across.append(None); continue
            status.append("land"); across.append(None); continue
        if not on_cells(o):
            status.append("feature"); across.append(None); continue
        if int(o["id"]) < int(i) and border_class(o) is not None and o["id"] in C.plate_by_id:
            status.append("theirs"); across.append(o); continue        # the room across draws the shared stretch
        key = tuple(sorted((i, o["id"]), key=int))
        if key in C.border_pairs:
            status.append("exit"); across.append(o); continue
        if border_class(o) is None:
            status.append("town" if o["cls"] == "city" else "water"); across.append(o); continue
        status.append("pair"); across.append(o)            # a drop too: its lip on the high side (a cut's own face is left alone)
    live = [k for k, st in enumerate(status) if st in ("land", "pair")]
    counts = collections.Counter(status)
    if not live and counts.get("theirs", 0) * 2 >= n:
        mine = [o for o, st in zip(across, status) if st == "theirs"]
        return "theirs", None, {"of": mine[len(mine) // 2]["id"]}
    if len(live) * 10 < n * 3:
        mine = [st for st in status if st not in ("land", "pair", "theirs")]
        if not live or mine:
            for code, _ in collections.Counter(mine).most_common():
                return code, None, dict(counts)
            if not live:
                return "none", None, dict(counts)
    # the clear gap at each sample, from the plates near
    mid_x, mid_y = start[0] + along[0] * length / 2.0, start[1] + along[1] * length / 2.0
    near = [C.plate_by_id[k] for k in C.index.near(mid_x, mid_y, int(math.ceil(length / 2.0)) + 1) if k in C.plate_by_id]
    near = [q for q in near if q["kind"] != "bridge"]
    PX = start[0] + along[0] * a_u[:, None] / 16.0 + ex * cand[None, :] / 16.0
    PY = start[1] + along[1] * a_u[:, None] / 16.0 + ny * cand[None, :] / 16.0
    clr = np.full(PX.shape, np.inf)
    for q in near:
        clr = np.minimum(clr, plate_sd(q, (PX - q["cx"]) * 16.0, (PY - q["cy"]) * 16.0))
    ok = clr >= BORDER_CLEAR
    zero = int(np.argmin(np.abs(cand)))
    lo = np.zeros(n)
    hi = np.zeros(n)
    for k in range(n):
        row = ok[k]
        if not row[zero]:
            continue
        a_ = zero
        while a_ > 0 and row[a_ - 1]:
            a_ -= 1
        b_ = zero
        while b_ < len(cand) - 1 and row[b_ + 1]:
            b_ += 1
        lo[k], hi[k] = cand[a_], cand[b_]
    # one kind for the stretch: the room across at the middle of the live samples
    o_mid = across[live[len(live) // 2]]
    df = (o_mid["f"] - r["f"]) if o_mid is not None else 0.0
    wet = wet_at(C, mid_x + ex * 0.05, mid_y + ny * 0.05)
    kind, amp = border_kind(r, o_mid, df, wet)
    # the side of the line the crest keeps to: a step's lip on the high side, else where the gap is wider
    if kind == "step":
        sgn = 1.0 if df > 0 else -1.0
    else:
        sgn = 1.0 if np.median(hi[live]) >= np.median(-lo[live]) else -1.0
    avail = np.where(sgn > 0, hi, -lo)
    other = np.where(sgn > 0, -lo, hi)
    hv = int(i) * 31 + "nesw".index(letter) * 7
    u = value_noise(a_u / 7.0 + hv * 0.37, np.full(n, hv * 0.11)) * 0.7 + value_noise(a_u / 3.1 + hv * 0.53, np.full(n, 2.3)) * 0.3
    room = avail - BORDER_OFF_LINE - BORDER_HW_MIN
    off = BORDER_OFF_LINE + np.maximum(room, 0.0) * np.clip(0.2 + 0.6 * u, 0.0, 1.0)
    # the crest wanders across its band whatever room there is (the user, 481 Twisted Pine south: straight runs and right angles): a
    # second wander of BORDER_WANDER units over 5-6 units along, which may carry it over the cell line, never along it
    sway = (value_noise(a_u / 5.5 + hv * 0.71, np.full(n, hv * 0.07 + 3.3)) - 0.5) * 2.0 * BORDER_WANDER
    off = np.clip(off + sway, -(other - BORDER_HW_MIN), avail - BORDER_HW_MIN)
    hw = np.minimum.reduce([np.full(n, BORDER_HW_MAX), avail - off, off + other])
    fits = np.zeros(n, bool)
    fits[live] = True
    fits &= hw >= BORDER_HW_MIN
    if not fits.any():
        return "tight", None, dict(counts)
    swell = 0.75 + 0.25 * value_noise(a_u / 5.3 + hv * 0.19, np.full(n, 7.7))
    fin = kind == "ridge" and fin_class(r, o_mid)
    amps = np.where(fits, np.sign(amp) * np.minimum(abs(amp), (FIN_SHARE if fin else 0.6) * hw) * swell, 0.0)
    # smoothed along the side (no jumps at a sample that drops out: they fade over a few units)
    kern = np.ones(5) / 5.0
    amps = np.convolve(np.pad(amps, 2, mode="edge"), kern, "valid")
    off_s = np.convolve(np.pad(np.where(fits, off, np.nan), 2, mode="edge"), kern, "valid")
    off_s = np.where(np.isnan(off_s), off, off_s)
    hw_s = np.maximum(np.convolve(np.pad(np.where(fits, hw, BORDER_HW_MIN), 2, mode="edge"), kern, "valid"), BORDER_HW_MIN * 0.8)
    # the patch: points within the side's length (and 3 units past its ends) and 8 units either side of the line
    c0x, c0y = start
    c1x, c1y = start[0] + along[0] * length, start[1] + along[1] * length
    pts = [pt_of(c0x - 0.7, c0y - 0.7), pt_of(c1x + 0.7, c1y + 0.7), pt_of(c0x + 0.7, c0y + 0.7), pt_of(c1x - 0.7, c1y - 0.7)]
    i0 = max(int(math.floor(min(q[0] for q in pts))), 0)
    i1 = min(int(math.ceil(max(q[0] for q in pts))) + 1, C.columns)
    j0 = max(int(math.floor(min(q[1] for q in pts))), 0)
    j1 = min(int(math.ceil(max(q[1] for q in pts))) + 1, C.rows)
    if i0 >= i1 or j0 >= j1:
        return "tight", None, dict(counts)
    I, J = np.meshgrid(np.arange(i0, i1), np.arange(j0, j1))
    X, Y = point_cell(I, J)
    a_pt = ((X - start[0]) * along[0] + (Y - start[1]) * along[1]) * 16.0
    c_pt = ((X - start[0]) * ex + (Y - start[1]) * ny) * 16.0
    A = np.interp(np.clip(a_pt, 0.0, L), a_u, amps)
    Off = sgn * np.interp(np.clip(a_pt, 0.0, L), a_u, off_s)
    Hw = np.interp(np.clip(a_pt, 0.0, L), a_u, hw_s)
    x = (c_pt - Off) / Hw
    bump = np.where(np.abs(x) < 1.0, (1.0 - x * x) ** 2, 0.0)
    # fading out before the side's ends over an uneven length (2 to 6 units), so two sides never meet in a right angle at a corner
    fade_len = 2.0 + 4.0 * value_noise(np.full(1, hv * 0.13 + 0.5), np.full(1, 9.1))[0]
    ends = smoothstep(-1.0, fade_len, np.minimum(a_pt, L - a_pt))
    val = A * bump * ends
    if fin:
        from bake.mountain import crags
        val *= 1.0 + FIN_CRAGS * np.clip(crags(X * 16.0, -Y * 16.0), -0.7, 1.1) * smoothstep(0.3, 0.8, bump)
    # let down at the plates, the corridors, the cuts and the water
    sd = np.full(X.shape, np.inf)
    for q in near:
        # a room of water's plate is kept a wider berth: its banks and reach are the water stage's (bake/water_bake.py)
        sd = np.minimum(sd, plate_sd(q, (X - q["cx"]) * 16.0, (Y - q["cy"]) * 16.0) - (BORDER_WATER_BERTH if q["cls"] == "water" else 0.0))
    val *= smoothstep(BORDER_CLEAR, BORDER_CLEAR + BORDER_RAMP, sd)
    ks = set()
    for cx in range(int(math.floor(min(c0x, c1x))) - 1, int(math.floor(max(c0x, c1x))) + 2):
        for cy in range(int(math.floor(min(c0y, c1y))) - 1, int(math.floor(max(c0y, c1y))) + 2):
            ks.update(C.border_corr.get((cx, cy), ()))
    for k in sorted(ks):                   # (in the walks' order: a set of numbers iterates by their hashes, which a renumbering moves)
        seg, half = C.border_walks[k]
        dd = np.hypot(I[..., None] - seg[None, None, :, 0], J[..., None] - seg[None, None, :, 1]).min(-1) * UNIT
        val *= smoothstep(half + 1.5, half + 3.5, dd)
    cb = C.cutbits[max(j0 - 3, 0):j1 + 3, max(i0 - 3, 0):i1 + 3]
    if cb.any():
        m = (cb != 0)
        m2 = m.copy()
        m2[:, 1:] |= (cb[:, :-1] & 1) != 0
        m2[1:, :] |= (cb[:-1, :] & 2) != 0
        for _ in range(2):
            g = m2.copy()
            g[1:, :] |= m2[:-1, :]; g[:-1, :] |= m2[1:, :]; g[:, 1:] |= m2[:, :-1]; g[:, :-1] |= m2[:, 1:]
            m2 = g
        oj, oi = j0 - max(j0 - 3, 0), i0 - max(i0 - 3, 0)
        val = np.where(m2[oj:oj + (j1 - j0), oi:oi + (i1 - i0)], 0.0, val)
    wetp = C.up_water.block(j0, j1, i0, i1)
    val *= 1.0 - smoothstep(0.45, 0.65, wetp)
    if not np.any(np.abs(val) > 0.05):
        return "tight", None, dict(counts)
    counts[kind] = int(fits.sum())
    # how far the relief reaches into this room and into the land across (the edge record, edge_records())
    crest = sgn * float(np.median(off_s[fits]))
    half_w = float(np.median(hw_s[fits]))
    counts["reach"] = [round(max(half_w - crest, 0.0), 2), round(max(half_w + crest, 0.0), 2)]
    counts["height"] = round(float(np.abs(val).max()), 2)
    return kind, (j0, i0, val.astype(np.float32)), dict(counts)


def _border_chunk(ids):
    """[(room, its four sides' rows, its piece's bytes or None where it was read back)]; with C.kept_borders (border_relief(pieces=)) a room
    whose inputs hash (border_digest()) is its piece's takes the piece's rows (FEAT.517 B1)."""
    import pickle
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    kept = getattr(C, "kept_borders", None)
    out = []
    for i in ids:
        r = C.rooms[i]
        digest = border_digest(C, r) if kept is not None else None
        got = surface_pieces.unwrap(kept.get(i), digest) if kept is not None else None
        if got is not None:
            out.append((i, pickle.loads(got), None))
            continue
        rows = []
        for letter in "nesw":
            code, patch, counts = border_side(C, r, letter)
            rows.append((i, letter, code, patch, counts))
        out.append((i, rows, surface_pieces.wrap(digest, pickle.dumps(rows, protocol=4)) if kept is not None else None))
    return out


def _room_digests(C):
    """{room: the hash of its records in both indexes and its plate}, once a run: border_digest() names its rooms by these."""
    out = {}
    for o in set(C.index.rooms) | set(C.all_index.rooms):
        hx = surface_pieces.Hasher()
        hx.value((C.index.rooms.get(o), C.all_index.rooms.get(o), C.plate_by_id.get(o)))
        out[o] = hx.hexdigest()
    return out


def border_digest(C, r):
    """The hash of everything border_side() may read for the four sides of room r: the room; every room of either index (C.index,
    C.all_index) in the cells within G of its rect (G: half its longer side + 2, past the plates near() takes round a side's middle and the
    rooms at its samples), their plates and records, the pairs, open and portal sides they make with r; the walks bucketed within 2 cells;
    the cut bits and the coarse water over the rect grown by a cell and 4 points (the patch is the side's length and 0.7 cells past it,
    the cut bits 3 points more). A superset of the reads: a change outside it cannot move r's relief."""
    i = r["id"]
    w, s, ww, hh = r["rect"]
    hx = surface_pieces.Hasher(C.border_code, C.box, C.rows, C.columns, i, C.border_room_digests[i])
    g = max(int(math.ceil(ww / 2.0)), int(math.ceil(hh / 2.0))) + 2
    x0, x1 = int(math.floor(w + 0.5)) - g, int(math.floor(w + ww + 0.5)) + g
    y0, y1 = int(math.floor(s + 0.5)) - g, int(math.floor(s + hh + 0.5)) + g
    seen = set()
    for index in (C.index, C.all_index):
        for cx in range(x0, x1 + 1):
            for cy in range(y0, y1 + 1):
                ids = index.cells.get((cx, cy))
                if ids:
                    hx.text("%d,%d:%s" % (cx, cy, ",".join(ids)))
                    seen.update(ids)
    for o in sorted(seen, key=int):
        hx.text("%s %s %d" % (o, C.border_room_digests[o], tuple(sorted((i, o), key=int)) in C.border_pairs))
    hx.value([((i, letter) in C.open_side_letters, (i, letter) in C.portal_sides) for letter in "nesw"])
    ks = set()
    for cx in range(int(math.floor(w)) - 2, int(math.floor(w + ww)) + 3):
        for cy in range(int(math.floor(s)) - 2, int(math.floor(s + hh)) + 3):
            ks.update(C.border_corr.get((cx, cy), ()))
    for k in sorted(ks):            # (a walk by its bytes: its number in C.border_walks is no input)
        seg, half = C.border_walks[k]
        hx.array(seg)
        hx.text(repr(half))
    pa, pb = pt_of(w - 1.0, s - 1.0), pt_of(w + ww + 1.0, s + hh + 1.0)
    i0, i1 = max(int(math.floor(min(pa[0], pb[0]))) - 4, 0), min(int(math.ceil(max(pa[0], pb[0]))) + 5, C.columns)
    j0, j1 = max(int(math.floor(min(pa[1], pb[1]))) - 4, 0), min(int(math.ceil(max(pa[1], pb[1]))) + 5, C.rows)
    hx.text("window %d %d %d %d" % (i0, i1, j0, j1))
    hx.array(C.cutbits[j0:j1, i0:i1])
    hx.array(C.up_water.block(j0, j1, i0, i1))
    return hx.hexdigest()


# --- the barrier record per edge (FEAT.91 package 11): surface.json `borders.edges`, one record per closed edge of a room of whole cells, keyed
# as the client keys an edge (MapRoomView.edge_key(): "v:x:y:z" the line west of cell x, "h:x:y:z" the line south of cell y, z the storey: 0)
EDGE_MATERIAL = {"rock": "rock", "mountains": "rock", "hills": "earth", "forest": "earth", "field": "earth"}


def edge_keys(rect, letter):
    """The client's keys of the edges along side `letter` of a rect of whole cells (west, south, width, height; a cell x spans x - 0.5 .. x
    + 0.5), one a cell along the side."""
    w, s, ww, hh = rect
    x0, y0 = int(round(w + 0.5)), int(round(s + 0.5))
    xs, ys = range(x0, x0 + int(round(ww))), range(y0, y0 + int(round(hh)))
    if letter == "w":
        return ["v:%d:%d:0" % (x0, y) for y in ys]
    if letter == "e":
        return ["v:%d:%d:0" % (x0 + int(round(ww)), y) for y in ys]
    if letter == "s":
        return ["h:%d:%d:0" % (x, y0) for x in xs]
    return ["h:%d:%d:0" % (x, y0 + int(round(hh))) for x in xs]


def edge_records(C, rows):
    """{key: record (EDGE_FIELDS, a list)} of the sides border_relief() decided (a side the room across draws is that room's record): `code` the side's letter
    (BORDER_CODES), `height` the land's relief over the line (units; 0 where none), `material` (rock or earth by the class: package 6's
    face kind when it lands), `reach` [into the room, into the land across] (units the relief stands), `mesh_wall` (no room between the
    two stand areas for the land: the client draws a wall), `death_step` (the cell across a deathtrap: the fall's lip owns it, no
    barrier), `rooms` [the room, the room across or ""], `owner` the lower id of the plated rooms (the one the client's layer builds)."""
    out = {}
    for i, letter, code, _patch, counts in rows:
        if code == "theirs":
            continue
        r = C.rooms.get(i)
        if r is None or not on_cells(r):
            continue
        ex, ny = SIDE_VEC[letter]
        w, s, ww, hh = r["rect"]
        mx, my = w + ww / 2.0 + ex * (ww / 2.0 + 0.25), s + hh / 2.0 + ny * (hh / 2.0 + 0.25)
        o = C.index.at(mx, my, skip=i)
        across = str(o["id"]) if o is not None else ""
        # (the cheap tests first: the same truth, 25 traps times 50,000 sides)
        trap = any(abs(t["cx"] - mx) < 0.6 and abs(t["cy"] - my) < 0.6 and rects_meet(r["rect"], t["rect"])
                   for t in getattr(C, "traps", {}).values())
        owner = min([x for x in (str(i), across) if x and x in C.plate_by_id], key=int, default=str(i))
        reach = list(counts.get("reach", [0.0, 0.0]))
        rec = [BORDER_CODES.get(code, "-"), float(counts.get("height", 0.0)), EDGE_MATERIAL.get(border_class(r) or "", "earth"), reach[0],
               reach[1], int(code == "tight") | (2 if trap else 0), str(i), across, owner]
        for key in edge_keys(r["rect"], letter):
            out[key] = rec
    return dict(sorted(out.items()))


# a record's fields, in order (kept short: one a closed edge, some 40,000 of them): flags bit 1 mesh_wall, bit 2 death_step
EDGE_FIELDS = ["code", "height", "material", "reach_in", "reach_across", "flags", "room", "across", "owner"]


def border_relief(C, h, cutbits, pairs, workers, say=log, pieces=None, keep=None):
    """Adds the borders' relief to h (in place). Returns the report: per room the code of each side (BORDER_CODES), totals by kind.
    `pieces` (surface_pieces.Pieces): each room's four sides are a piece (kind BORDER, key the room) of border_digest(): a room whose inputs
    hash the same is read back, not computed (FEAT.517 B1)."""
    t = time.time()
    C.cutbits = cutbits
    C.border_pairs = set(pairs)
    C.border_corr = _border_corridors(C, pairs)
    ids = sorted(C.rooms, key=int)
    C.kept_borders, C.border_code = (pieces.kept(surface_pieces.BORDER), surface_pieces.code_of("bake.surface_borders")) if pieces is not None else (None, None)
    C.border_room_digests = _room_digests(C) if pieces is not None else None
    rooms = pmap(_border_chunk, ids, workers)
    rows, made = [], 0
    for i, room_rows, data in rooms:
        rows.extend(room_rows)
        if pieces is not None:
            if data is None:
                pieces.live_key(surface_pieces.BORDER, i)
            else:
                made += 1
                pieces.put(surface_pieces.BORDER, i, data)
    for name in ("kept_borders", "border_code", "border_room_digests"):
        vars(C).pop(name, None)             # (the run's pieces stay off the context)
    delta = np.zeros(h.shape, np.float32)
    codes = collections.defaultdict(lambda: ["-"] * 4)
    theirs = []
    totals = collections.Counter()
    for i, letter, code, patch, counts in rows:
        if code == "theirs":
            theirs.append((i, letter, counts["of"]))
            continue
        codes[i]["nesw".index(letter)] = BORDER_CODES.get(code, "-")
        totals[code] += 1
        if patch is None:
            continue
        j0, i0, val = patch
        hgt, wid = val.shape
        prev = delta[j0:j0 + hgt, i0:i0 + wid]
        take = np.abs(val) > np.abs(prev)          # sides overlap at corners: the stronger relief wins point by point
        prev[take] = val[take]
    opposite = {"n": "s", "s": "n", "e": "w", "w": "e"}
    for i, letter, o in theirs:
        code = codes[o]["nesw".index(opposite[letter])] if o in codes else "-"
        codes[i]["nesw".index(letter)] = code
        totals["shared"] += 1
    # the relief goes in through the one masked write (bake/land_mask.py): the sides' patches meet point by point (the stronger wins), and
    # a patch's edge beside steep land left one point standing (FEAT.517 needles)
    settled = land_mask.write(h, h + delta, delta != 0, keep=keep)
    moved = np.abs(delta) > 0.05
    report = {"codes": {i: "".join(v) for i, v in sorted(codes.items(), key=lambda kv: int(kv[0]))}, "sides": dict(totals),
              "edges": edge_records(C, rows),
              "points": int(moved.sum()), "settled": settled, "highest": round(float(delta.max()), 2), "deepest": round(float(delta.min()), 2), "seconds": round(time.time() - t, 1)}
    C.cutbits = None
    say("  borders: %d sides by the land (%s), %d points moved, %.1fs%s" % (
        sum(totals[k] for k in ("ridge", "step", "bank", "gully", "bed")), ", ".join("%s %d" % kv for kv in sorted(totals.items())), report["points"], report["seconds"],
        "" if pieces is None else " (%d of %d rooms computed, the rest read back as pieces)" % (made, len(ids))))
    return report
