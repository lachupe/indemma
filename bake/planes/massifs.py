#!/usr/bin/env python3
"""The hand's massifs (FEAT.71, the user, 2026-10-20: "actual straight walls, prejkestollen like cliffs and grey mountains ...
Somewhere there we manually tell it to do so?"): data/overlays/massifs.json names rooms (and optionally a box of cells) and a style;
the planes-and-faces stage (tools/planes_faces_stage.py) lays the land of those rooms' cells as plateaus at the rooms' own solved
planes, parted by cut faces (cuts.bin), after its tiles have solved the land.

    stage.run(): massifs.load() -> prepare(entries, inputs, box) -> stash(state, res) after every tile -> apply(state, world)

The rules (the stage's side strips' rules, FEAT.71's design):
- the rooms' floors stay as solved: a room's stand area keeps the solved land; its plateau is its own plane, clamped to its rect
  (flat or gently tilted on top: the room's tilt, never extended past the cell);
- the plateaus part along a wandering line round the cell line (bake/land/face_line.py, the one natural face line: natural edges wander;
  a built room's, a miniature's, stays square), and a point of a room's stand area is always that room's;
- no cut on a walked side (a plain compass exit between the two, CLIMB is no walk), none across a walk's tube or water, and the land
  round a walked side, a walk and water stays the solved land, eased into the plateaus over EASE points;
- a cut where two plateaus (or a plateau and the land beside the massif) meet and differ by CUT_LEAST or more: the land jumps there in
  one point along the line (the client splits the quad on it: GroundHeight.split_height(), world_terrain.gdshader).
Writes into the world: height_fine.bin, cuts.bin (bits 0/1 and the crossings, as surface_bake.cut_fractions()), rock.bin over the
massifs' windows, heights.json's side letters (C on a cut side), and massifs.json (the rooms and their style, for the client's
drawers and the measures: tools/shape_checks.py counts a massif's faces as meant).
Undo: an entry with "off": true is kept (its provenance) and not drawn; or remove it.
"""
import collections
import json
import math
import os

import numpy as np

from bake.shared.land_samples import load_fine  # noqa: E402
from bake.shared import exit_rule, land_mask  # noqa: E402
from bake.shared.noise import smoothstep  # noqa: E402  (3.0 - 2.0 t there, 3 - 2 t here: the same floats)
from bake.edges import doorways
from bake.land import face_line
from bake.shared import land_codecs  # noqa: E402
from bake.shared import way_shape  # noqa: E402
from bake.shared.grid import FINE, UNIT, east_cells, north_cells, shared_side  # noqa: E402
from bake.shared.common import env  # noqa: E402
from bake.water import fall_cliff
from bake.side_plan import side_record
from bake.shared import vocab  # noqa: E402
from bake.shared.common import PROJECT

OVERLAY = os.path.join(PROJECT, "data", "overlays", "massifs.json")
STYLES = ("sheer", "stepped", "spires")
CUT_LEAST = 1.5            # units: two plateaus nearer than this meet without a cut (the land eases between them)
EASE = 2                   # points over which the solved land (walks, water, walked sides) eases into a plateau
WALKED_KEEP = 2            # points either side of a walked side's line kept at the solved land
WET_KEEP = 2               # points round water kept at the solved land
STEP = {"sheer": 8.0, "stepped": 4.0, "spires": 8.0}   # units: a level's step under the cone, and a terrace's (stepped), by style
TERRACE_WANDER = 0.45      # the share of a step the terraces' edges wander off the solved land's contours
TERRACE_LIE = 0.12         # the share of the solved land's lie a terrace's top keeps (flat or gently tilted)
FREE_REACH = 24.0          # units past a massif room's rect the land between the rooms is the massif's
CONE = 1.5                 # units a unit: the most a massif's land rises over (falls under) another room's stand area (the strips' cone)
CONE_REACH = 16            # points (32 units) off another room's stand area within which the cone holds
CONE_WANDER = 0.35         # the share of a step the cone's levels' edges wander
PAD = 1                    # cells round the massif's rooms in its window (the land beside it, read for the outer faces)
OPP = vocab.opposite(4, as_letters=True)
COMPASS = vocab.letters(4)


def load(path=None):
    """The entries of the overlay that are on: [entry]. A missing file: none."""
    path = path or env("PF_MASSIFS", OVERLAY)
    if path == "off" or not os.path.exists(path):
        return []
    doc = json.load(open(path))
    out = []
    for e in doc.get("massifs", []):
        if e.get("off"):
            continue
        for field in ("id", "style", "rooms", "reason", "author", "made"):
            if field not in e:
                raise ValueError("massif %s has no %s" % (e.get("id", "?"), field))
        if e["style"] not in STYLES:
            raise ValueError("massif %s: style %r not in %s" % (e["id"], e["style"], STYLES))
        out.append(e)
    return out


class State:
    pass


def prepare(entries, inputs, box):
    """A window per massif (global fine points, the rooms' rects and PAD cells round them) and the arrays the tiles fill."""
    rect_of = {str(s["id"]): tuple(s["rect"]) for s in inputs["specs"]}
    states = []
    for e in entries:
        rooms = [str(r) for r in e["rooms"] if str(r) in rect_of]
        missing = [str(r) for r in e["rooms"] if str(r) not in rect_of]
        rects = [rect_of[r] for r in rooms]
        if not rects:
            continue
        pad = fall_cliff.pad(inputs, rooms, PAD)        # the land past a drop into a fall is laid too (bake/water/fall_cliff.py)
        x0 = min(r[0] for r in rects) - pad
        x1 = max(r[0] + r[2] for r in rects) + pad
        y0 = min(r[1] for r in rects) - pad
        y1 = max(r[1] + r[3] for r in rects) + pad
        if e.get("area"):
            ax0, ax1, ay0, ay1 = e["area"]
            x0, x1, y0, y1 = min(x0, ax0 - 0.5), max(x1, ax1 + 0.5), min(y0, ay0 - 0.5), max(y1, ay1 + 0.5)
        i0 = int(math.floor((x0 - box["west"] + 0.5) * FINE))
        i1 = int(math.ceil((x1 - box["west"] + 0.5) * FINE))
        j0 = int(math.floor((box["north"] + 0.5 - y1) * FINE))
        j1 = int(math.ceil((box["north"] + 0.5 - y0) * FINE))
        st = State()
        st.entry, st.rooms, st.missing, st.box, st.falls = e, rooms, missing, box, fall_cliff.falls_of(inputs)
        st.win = (j0, j1, i0, i1)
        shape = (j1 - j0, i1 - i0)
        st.owner = np.full(shape, "", object)     # the room whose stand area a point is ("" none)
        st.keep = np.zeros(shape, bool)           # a walk's tube or water: the solved land
        st.seen = np.zeros(shape, bool)
        st.planes, st.info = {}, {}
        st.land_rooms = set(str(r) for r in (inputs.get("land_rooms") or {}))     # FEAT.118: a miniature's land rooms read as rects of the land like any room's
        states.append(st)
    return states


def stash(states, res):
    """After a tile (planes_region.run()'s result): its own cells' stand areas, walks and water inside each massif's window,
    and the planes and rooms it solved. `kept` holds the walks, the water and the portals' door openings (planes_faces.door_openings():
    "Doors beat side facts"), left as solved."""
    j0, j1, i0, i1 = res["win"]
    ca, cb, cc, cd = res["core"]
    J0, J1, I0, I1 = j0 + ca, j0 + cb, i0 + cc, i0 + cd
    g = res["game"]
    for st in states:
        mj0, mj1, mi0, mi1 = st.win
        a, b, c, d = max(J0, mj0), min(J1, mj1), max(I0, mi0), min(I1, mi1)
        if a >= b or c >= d:
            continue
        loc = (slice(a - j0, b - j0), slice(c - i0, d - i0))
        glo = (slice(a - mj0, b - mj0), slice(c - mi0, d - mi0))
        own = g["owner"][loc]
        names = np.full(own.shape, "", object)
        for k in np.unique(own).tolist():
            rid = g["oid"].get(int(k))
            if rid is not None:
                names[own == k] = rid
        st.owner[glo] = names
        st.keep[glo] = res["kept"][loc]
        if hasattr(st, "door"):
            st.door[glo] = res["door"][loc]
        if hasattr(st, "wet"):
            st.wet[glo] = res["wet"][loc]
        if hasattr(st, "cores"):
            st.cores.update({rid: tuple(c) for rid, c in g["core_box"].items() if rid in st.info and (rid not in st.cores or rid in g["reg_ids"])})
        st.seen[glo] = True
        for rid, r in g["rooms"].items():
            if getattr(st, "fixed_planes", False):
                break
            if rid in g["planes"] and (rid not in st.planes or rid in g["reg_ids"]):
                st.planes[rid] = tuple(float(v) for v in g["planes"][rid])
                st.info[rid] = r


def walked(info, a, b):
    """A plain compass exit between a and b, either way (not NO_EXIT, not a CLIMB): their side is walked. Up or down between two rooms
    that touch is no walk: a step in the land, a cut face with one stair in the lower room (FEAT.74)."""
    for x, y in ((a, b), (b, a)):
        for d, ts, fl in info.get(x, {}).get("exits", []):
            if y not in ts or not exit_rule.is_exit(fl) or "CLIMB" in fl:
                continue
            if d in COMPASS:
                return True
    return False


def value_noise(px, py):
    from bake.surface import surface_bake as sb
    return sb.value_noise(px, py)


def dist_points(mask, most):
    d = np.full(mask.shape, float(most))
    grown = mask.copy()
    d[grown] = 0.0
    for k in range(1, most):
        p = np.pad(grown, 1)
        grown = grown | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        d = np.where(grown & (d >= most), float(k), d)
    return d


def lay(st, h):
    """One massif on its window of the solved land `h` (float32, the window's points): the new land, the cut bits (east bit 0, south
    bit 1, the crossings in bits 2-4 / 5-7), the label of each point, and a report.

    1. Labels: every point of a room's rect is that room's (the line between two rects the natural face line, bake/land/face_line.py: each
       rect read at the point less the line's warp, so two rooms part on one wandering line and the lines join at corners; a nested rect wins inside
       it; a stand area is always its room's); the land between the rooms in the massif's box (FREE_REACH round its rooms, no other
       room's cell) is the nearest massif room's (sheer, spires: its plateau runs on to the line) or a terrace of the solved land
       (stepped: STEP's levels, their edges the land's contours moved by noise).
    2. The plateau T: a room's plane, clamped to its rect (flat or gently tilted, as the room); a terrace its level's middle.
    3. The cone: no plateau rises over (or falls under) another room's stand area by more than CONE a unit of the way to it; where it
       would, the land steps down (up) under the cone in levels of STEP, each a cut face.
    4. The solved land kept on walks, water, the stand areas, walked sides (WALKED_KEEP), eased over EASE points; the massif's outer
       edge eased into the land beside it.
    5. A cut on every edge between two points of full weight whose land differs by CUT_LEAST or more, not across water, a walk or a
       walked side; the line's crossing from the scores (two rooms), a score's zero (a room and the land) or the levels' contour."""
    box = st.box
    j0, j1, i0, i1 = st.win
    H, W = h.shape
    hd = h.astype(np.float64)
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = east_cells(box, ii)           # cells east
    ny = north_cells(box, jj)          # cells north
    xs, zs = ex * 16.0, ny * 16.0
    massif = set(st.rooms)
    info = st.info
    style = st.entry["style"]
    step = STEP[style]
    # the rooms whose rect the window meets; a rect inside another's (a miniature, 8236 A Crude Camp in 8211's cell) wins inside it
    near = {rid: r for rid, r in info.items() if r["rect"][0] < ex.max() + 0.5 and r["rect"][0] + r["rect"][2] > ex.min() - 0.5
            and r["rect"][1] < ny.max() + 0.5 and r["rect"][1] + r["rect"][3] > ny.min() - 0.5 and r.get("kind") != "bridge"}

    def inside(ra, rb):
        return ra[0] >= rb[0] - 1e-6 and ra[1] >= rb[1] - 1e-6 and ra[0] + ra[2] <= rb[0] + rb[2] + 1e-6 and ra[1] + ra[3] <= rb[1] + rb[3] + 1e-6
    ids = sorted(near, key=int)
    score = np.full((len(ids), H, W), -1e9)
    we, wn = face_line.warp(xs, zs)
    exw, nyw = ex - we / 16.0, ny - wn / 16.0           # the natural face line's warp: every natural rect read at the warped point
    for n, rid in enumerate(ids):
        x0, y0, w, hh = near[rid]["rect"]
        nested = any(o != rid and inside(near[rid]["rect"], near[o]["rect"]) and near[rid]["rect"] != near[o]["rect"] for o in ids)
        square = nested or (w < 0.75 and hh < 0.75 and rid not in st.land_rooms)
        ux, uy = (ex, ny) if square else (exw, nyw)
        sd = np.minimum(np.minimum(ux - x0, x0 + w - ux), np.minimum(uy - y0, y0 + hh - uy)) * 16.0      # units inside the rect
        score[n] = sd + (100.0 if nested else 0.0) * (sd > 0)
    best = np.argmax(score, axis=0)
    top = np.take_along_axis(score, best[None], 0)[0]
    label = np.where(top > 0.0, np.array(ids, object)[best], "")
    stand = st.owner != ""
    label = np.where(stand, st.owner, label)
    # the land between the rooms: no room's rect, within FREE_REACH of a massif room's, inside the massif's box (or its area)
    m_ids = [n for n, rid in enumerate(ids) if rid in massif]
    m_score = score[m_ids].max(axis=0) if m_ids else np.full((H, W), -1e9)
    m_best = np.array([ids[n] for n in m_ids], object)[np.argmax(score[m_ids], axis=0)] if m_ids else np.full((H, W), "", object)
    rx = [info[r]["rect"] for r in massif if r in info]
    bx0, bx1 = min(r[0] for r in rx), max(r[0] + r[2] for r in rx)
    by0, by1 = min(r[1] for r in rx), max(r[1] + r[3] for r in rx)
    in_box = (ex >= bx0) & (ex <= bx1) & (ny >= by0) & (ny <= by1)
    if st.entry.get("area"):
        ax0, ax1, ay0, ay1 = st.entry["area"]
        in_box |= (ex >= ax0 - 0.5) & (ex <= ax1 + 0.5) & (ny >= ay0 - 0.5) & (ny <= ay1 + 0.5)
    free = (label == "") & in_box & (m_score > -FREE_REACH)
    nz = (0.7 * (value_noise(xs / 21.0 + 3.1, zs / 21.0 + 1.7) - 0.5) + 0.3 * (value_noise(xs / 8.0 + 9.3, zs / 8.0 + 4.1) - 0.5)) * 2.0
    g = None
    if style == "stepped":
        g = (hd + step * TERRACE_WANDER * nz) / step
        level = np.floor(g)
        label = np.where(free, np.char.add("~", level.astype(np.int64).astype(str)).astype(object), label)
    else:
        label = np.where(free, m_best, label)
    rooms_m = np.isin(label, list(massif))
    in_massif = rooms_m | free
    # 2. the plateau
    T = hd.copy()
    for rid in set(label[rooms_m].tolist()):
        if rid not in st.planes:
            continue
        r = info[rid]
        f, gx, gy = st.planes[rid]
        x0, y0, w, hh = r["rect"]
        m = rooms_m & (label == rid) & ~stand
        dx = (np.clip(ex[m], x0, x0 + w) - r["cx"]) * 16.0
        dy = (np.clip(ny[m], y0, y0 + hh) - r["cy"]) * 16.0
        T[m] = f if st.entry.get("flat") else f + gx * dx + gy * dy     # `flat` (MAPEDIT.752): level at the floor, not the tilted plane
    if style == "stepped":
        T[free] = (level[free] + 0.5) * step + TERRACE_LIE * (hd[free] + step * TERRACE_WANDER * nz[free] - (level[free] + 0.5) * step)
    # 3. the cone off the other rooms' stand areas: the land steps under it
    up_cap = np.full((H, W), np.inf)
    dn_cap = np.full((H, W), -np.inf)
    others = sorted({o for o in set(st.owner[stand].tolist()) if o not in massif}, key=int)
    for o in others:
        mo = st.owner == o
        f_o = float(np.median(hd[mo]))
        d_o = dist_points(mo, CONE_REACH + 1) * UNIT
        reach = d_o < CONE_REACH * UNIT
        up_cap = np.where(reach, np.minimum(up_cap, f_o + CONE * d_o), up_cap)
        dn_cap = np.where(reach, np.maximum(dn_cap, f_o - CONE * d_o), dn_cap)
    u = CONE_WANDER * (value_noise(xs / 17.0 + 1.3, zs / 17.0 + 7.7))           # 0..CONE_WANDER: where along a level its edge stands
    over = in_massif & ~stand & (T > up_cap)
    T = np.where(over, step * (np.floor(up_cap / step + u) - u), T)
    under = in_massif & ~stand & (T < dn_cap)
    T = np.where(under, step * (np.ceil(dn_cap / step - u) + u), T)
    coned = over | under
    cone_g = np.where(over, up_cap / step + u, np.where(under, dn_cap / step - u, np.nan))
    # 4. the solved land kept, eased in
    keep = st.keep | ~st.seen
    wet_like = st.keep
    walked_pairs = set()
    for (da, db) in ((0, 1), (1, 0)):
        a_ = label[:H - da, :W - db]
        b_ = label[da:, db:]
        diff = (a_ != b_) & (a_ != "") & (b_ != "") & ~free[:H - da, :W - db] & ~free[da:, db:]
        for pa, pb in set(zip(a_[diff].tolist(), b_[diff].tolist())):
            if not pa.startswith("~") and not pb.startswith("~") and (pa in massif or pb in massif) and walked(info, pa, pb) and not {pa, pb} & st.falls:
                walked_pairs.add(tuple(sorted((pa, pb))))
    line = np.zeros((H, W), bool)
    for pa, pb in walked_pairs:
        ma, mb = label == pa, label == pb
        ma, mb = ma & ~free, mb & ~free                # the walked side is the rects' own: out in the land between, a face may part them
        line |= ((dist_points(ma, WALKED_KEEP + 1) <= WALKED_KEEP) & mb) | ((dist_points(mb, WALKED_KEEP + 1) <= WALKED_KEEP) & ma)
    keep = keep | line
    wgt = smoothstep(0.0, float(EASE), dist_points(keep, EASE + 1))        # 0 on what is kept, 1 EASE points off it
    edge = dist_points(~in_massif, 2 * EASE + 2) + 1.5 * 2.0 * (value_noise(xs / 9.0 + 5.5, zs / 9.0 + 2.2) - 0.5)
    outer = ~np.isin(label, list(massif) + [""]) & ~np.char.startswith(label.astype(str), "~")      # another room's own ground
    edge_w = np.where(free, smoothstep(0.5, 0.5 + EASE, np.where(dist_points(outer | ~in_box, 2) < 1, 0.0, edge)), 1.0)
    wgt = np.where(in_massif & ~stand, wgt * edge_w, 0.0)
    new = fall_cliff.lay(st, hd * (1.0 - wgt) + T * wgt, info, exw, nyw, keep | in_massif | ((label != "") & ~np.isin(label, list(st.falls))), st.keep)
    # 5. the cuts
    clean = (wgt > 0.98) | (rooms_m & stand) | (~in_massif & ~keep)
    bits = np.zeros((H, W), np.uint8)
    rep = collections.Counter()
    faces = collections.defaultdict(list)
    lookup = {rid: n for n, rid in enumerate(ids)}
    for (da, db, bit, shift) in ((0, 1, 1, 2), (1, 0, 2, 5)):
        a_, b_ = label[:H - da, :W - db], label[da:, db:]
        ha, hb = new[:H - da, :W - db], new[da:, db:]
        cand = (in_massif[:H - da, :W - db] | in_massif[da:, db:]) & clean[:H - da, :W - db] & clean[da:, db:]
        cand &= np.abs(ha - hb) >= CUT_LEAST
        cand &= ~(wet_like[:H - da, :W - db] | wet_like[da:, db:])
        js, is_ = np.nonzero(cand)
        for j, i in zip(js.tolist(), is_.tolist()):
            pa, pb = a_[j, i], b_[j, i]
            jq, iq = j + da, i + db
            if pa != pb and tuple(sorted((pa, pb))) in walked_pairs and not (free[j, i] or free[jq, iq]):
                rep["walked_sides_left"] += 1
                continue
            fr = 0.5
            c_p, c_q = coned[j, i], coned[jq, iq]
            if c_p and c_q and cone_g[jq, iq] != cone_g[j, i]:
                m_ = max(np.floor(cone_g[j, i]), np.floor(cone_g[jq, iq]))
                fr = float((m_ - cone_g[j, i]) / (cone_g[jq, iq] - cone_g[j, i]))
            elif pa in lookup and pb in lookup and pa != pb:
                ka, kb = lookup[pa], lookup[pb]
                phi_p = score[ka, j, i] - score[kb, j, i]
                phi_q = score[kb, jq, iq] - score[ka, jq, iq]
                if phi_p > 0 and phi_q > 0:
                    fr = phi_p / (phi_p + phi_q)
            elif g is not None and pa.startswith("~") and pb.startswith("~"):
                m_ = max(np.floor(g[j, i]), np.floor(g[jq, iq]))
                if g[jq, iq] != g[j, i]:
                    fr = float((m_ - g[j, i]) / (g[jq, iq] - g[j, i]))
            elif pa in lookup or pb in lookup:
                k_ = lookup[pa] if pa in lookup else lookup[pb]
                sp, sq = score[k_, j, i], score[k_, jq, iq]
                if (sp > 0) != (sq > 0):
                    fr = float(sp / (sp - sq))
            q = int(np.clip(math.floor(float(np.clip(fr, 0.0, 0.999)) * land_codecs.Q_STEPS), 0, land_codecs.Q_STEPS - 1))
            bits[j, i] |= bit | (q << shift)
            rep["edges"] += 1
            if c_p or c_q:
                rep["cone_steps"] += 1
            k2 = tuple(sorted(("terrace" if x.startswith("~") else (x or "land")) for x in (pa, pb)))
            faces[k2].append(float(abs(ha[j, i] - hb[j, i])))
    rep_faces = {"%s|%s" % k: {"edges": len(v), "height_mean": round(float(np.mean(v)), 2), "height_most": round(float(np.max(v)), 2)}
                 for k, v in sorted(faces.items())}
    if env("PF_MASSIF_DEBUG"):
        np.savez_compressed(os.path.join(env("PF_MASSIF_DEBUG"), "%s.npz" % st.entry["id"]), h=h, new=new, bits=bits,
                            label=label.astype(str), wgt=wgt, keep=keep, walk=st.keep, stand=stand, area=in_massif, line=line, coned=coned)
    return new.astype(np.float32), bits, label, {"edges": rep["edges"], "cone_step_edges": rep["cone_steps"],
                                                  "walked_sides_left": rep["walked_sides_left"],
                                                  "walked_pairs": sorted("%s|%s" % p for p in walked_pairs), "faces": rep_faces,
                                                  "free_points": int(free.sum()), "coned_points": int(coned.sum()),
                                                  "moved_points": int((np.abs(new - hd) > 0.05).sum()),
                                                  "moved_most": round(float(np.abs(new - hd).max()), 2)}


# --- up/down steps (FEAT.74) ------------------------------------------------------------------------------------------------------
# An up/down exit between two rooms that touch is a real step in the land (the user, 2026-10-21, at 7038/7040 and 101482: "you want a
# bit more extra height and you want a much more radical drop. To justify the up / down exits"): tools/room_planes.py holds the upper
# floor at least the neighbour step over the lower (planes_faces.STEP_WORDS_NEIGHBOUR), and here, after the tiles, the side between
# them is a cut face along a wandering line: the upper room's land runs on at its plane to the line, the lower room's at its plane from
# it, and the land jumps there in one point (cuts.bin). Two rooms touching at a corner: the upper room's two sides toward the lower.
# The massifs' rules: no cut on a side a compass exit walks (with any room across it), none over water or a walk's tube, the stand
# areas and the land round the rooms' other walked sides kept as solved. A pair inside a massif is the massif's (lay() cuts it).
# The client's ways (GroundWays) read the face in the land's profile and draw one way up it in the lower room, an arrow in the upper.
STEP_BAND = 5              # points (10 units) either side of the line over which the step's land is laid
STEP_FULL = 3              # points either side of the line at full weight (the plateau's lip and the foot's floor)
STEP_WOBBLE = face_line.WANDER   # units either way the face's line wanders off the cell line at the most (the natural face line)
STEP_EASE = 2              # points over which a step's land eases into what is kept (walks, water, other walked sides)
STEP_WALKED_KEEP = 2.0     # units inside a room along its other walked sides kept as solved (the walk meets its neighbour there)
STEP_SMOOTH_REACH = 2
STEP_END = 3               # points past the side's shared stretch over which the step eases out
STEP_TAIL = 0.1            # units: the least jump a step's cut runs on with into the eased land past its full weight
STEP_CLASSES = ("natural", "cultivated")
LETTER_VEC = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}


def corner_letters(ra, rb):
    """The sides of rect ra toward rect rb when the two touch at a corner only (e.g. ["e", "n"]), else []."""
    ax0, ay0, aw, ah = ra
    bx0, by0, bw, bh = rb
    e = 1e-6
    out = []
    if abs(bx0 - (ax0 + aw)) < e:
        out.append("e")
    elif abs(ax0 - (bx0 + bw)) < e:
        out.append("w")
    if abs(by0 - (ay0 + ah)) < e:
        out.append("n")
    elif abs(ay0 - (by0 + bh)) < e:
        out.append("s")
    return out if len(out) == 2 else []


def side_extent(rect, letter, other=None):
    """The stretch (cells, along the side) of rect's side `letter`; with `other`, only where other's rect lies across it."""
    x0, y0, w, h = rect
    a0, a1 = (y0, y0 + h) if letter in "ew" else (x0, x0 + w)
    if other is not None:
        bx0, by0, bw, bh = other
        b0, b1 = (by0, by0 + bh) if letter in "ew" else (bx0, bx0 + bw)
        a0, a1 = max(a0, b0), min(a1, b1)
    return a0, a1


def across(rooms, index, rid, letter):
    """The rooms whose rects share rect rid's side `letter`."""
    r = rooms[rid]
    out = []
    reach = int(math.ceil(max(r["rect"][2], r["rect"][3]))) + 1
    for k in index.near(r["cx"], r["cy"], reach):
        if k != rid and k in rooms and shared_side(r["rect"], rooms[k]["rect"]) == letter:
            out.append(k)
    return out


def prepare_steps(pairs, rooms, klass, planes, box, skip_rooms=()):
    """A state per up/down pair of rooms that touch (tools/room_planes.UPDOWN_PAIRS): the upper room's sides to cut and its window,
    filled by the tiles (stash()). Returns (states, report)."""
    from bake.surface import surface_bake as sb
    index = sb.RectIndex(rooms)
    rep = collections.Counter()
    states = []
    for (hi, lo), rec in sorted(pairs.items(), key=lambda kv: (int(kv[0][0]), int(kv[0][1]))):
        if hi not in rooms or lo not in rooms or hi not in planes or lo not in planes:
            rep["no plane"] += 1
            continue
        if hi in skip_rooms or lo in skip_rooms:
            rep["in a massif (its own cuts)"] += 1
            continue
        if klass.get(hi) not in STEP_CLASSES or klass.get(lo) not in STEP_CLASSES:
            k_ = {klass.get(hi), klass.get(lo)} - set(STEP_CLASSES)
            rep["not cut: %s" % "+".join(sorted(str(x) for x in k_))] += 1
            continue
        if planes[hi][0] - planes[lo][0] < CUT_LEAST:
            rep["no rise (held floors)"] += 1
            continue
        letters = [rec["letter"]] if rec.get("letter") else corner_letters(rooms[hi]["rect"], rooms[lo]["rect"])
        if not letters:
            rep["no side or corner"] += 1
            continue
        sides = []
        for L in letters:
            others = across(rooms, index, hi, L)
            if rec.get("letter"):
                others = [lo] + [o for o in others if o != lo]
            if any(walked(rooms, hi, o) for o in others):
                rep["side walked"] += 1
                continue
            if any(klass.get(o) == "water" for o in others):
                rep["water across"] += 1
                continue
            sides.append({"upper": hi, "letter": L, "extent": side_extent(rooms[hi]["rect"], L, rooms[lo]["rect"] if rec.get("letter") else None),
                          "across": others})
        if not sides and not rec.get("letter"):
            # a corner pair whose upper room's two sides are walked (7040 over 7038, both walked to 7041 and 7039): the lower room's
            # sides toward the upper, each under the room across it (the upper room's walked neighbour, about its height)
            for L in corner_letters(rooms[lo]["rect"], rooms[hi]["rect"]):
                ups = across(rooms, index, lo, L)
                if len(ups) != 1 or walked(rooms, lo, ups[0]) or klass.get(ups[0]) not in STEP_CLASSES or ups[0] not in planes:
                    continue
                u = ups[0]
                if planes[u][0] - planes[lo][0] < CUT_LEAST:
                    continue
                sides.append({"upper": u, "letter": OPP[L], "extent": side_extent(rooms[u]["rect"], OPP[L], rooms[lo]["rect"]),
                              "across": [lo], "under": True})
            if sides:
                rep["corner: the lower room's sides"] += 1
        if not sides:
            rep["no side left"] += 1
            continue
        rx = [rooms[hi]["rect"], rooms[lo]["rect"]] + [rooms[sd["upper"]]["rect"] for sd in sides]
        x0 = min(r[0] for r in rx) - 0.5
        x1 = max(r[0] + r[2] for r in rx) + 0.5
        y0 = min(r[1] for r in rx) - 0.5
        y1 = max(r[1] + r[3] for r in rx) + 0.5
        i0 = int(math.floor((x0 - box["west"] + 0.5) * FINE))
        i1 = int(math.ceil((x1 - box["west"] + 0.5) * FINE))
        j0 = int(math.floor((box["north"] + 0.5 - y1) * FINE))
        j1 = int(math.ceil((box["north"] + 0.5 - y0) * FINE))
        st = State()
        st.kind, st.hi, st.lo, st.step, st.sides, st.box = "step", hi, lo, rec["step"], sides, box
        st.entry = {"id": "%s>%s" % (hi, lo)}
        st.rooms = [hi, lo] + sorted({sd["upper"] for sd in sides} - {hi, lo}, key=int)
        st.win = (j0, j1, i0, i1)
        shape = (j1 - j0, i1 - i0)
        st.owner = np.full(shape, "", object)
        st.keep = np.zeros(shape, bool)
        st.wet = np.zeros(shape, bool)
        st.seen = np.zeros(shape, bool)
        st.cores = {}
        near = set(st.rooms)
        for sd in sides:
            near.update(sd["across"])
            near.add(sd["upper"])
        for k in index.near((x0 + x1) / 2.0, (y0 + y1) / 2.0, int(math.ceil(max(x1 - x0, y1 - y0))) + 1):
            near.add(k)
        st.info = {k: rooms[k] for k in near if k in rooms}
        st.planes = {k: tuple(planes[k]) for k in st.info if k in planes}
        st.klass = {k: klass.get(k) for k in st.info}
        st.fixed_planes = True
        rep["pairs"] += 1
        rep["sides"] += len(sides)
        states.append(st)
    return states, dict(rep)


CLOSE_LEAST = 0.3          # units: a chain's loose end is carried on over an uncut edge that steps at least this much
CLOSE_ROUNDS = 40
CLOSE_REACH = 4            # points from the face's own chain within which a loose end is carried on (no wandering down a slope)


def close_chains(bits, h, keep, rep):
    """A cut's chain ends in a quad with one cut edge (or three); where the land still steps across one of that quad's uncut edges,
    the client's split height (GroundHeight.split_height()) steps there and the drawn mesh cannot (float_smoke's loose ends). Each such
    quad's steepest uncut edge stepping CLOSE_LEAST or more is cut too (crossing at its middle), round after round, so the chain runs
    on until the land meets. In place."""
    H, W = bits.shape
    for _ in range(CLOSE_ROUNDS):
        e = (bits & 1) > 0
        s = (bits & 2) > 0
        n = e[:-1, :-1].astype(np.int8) + e[1:, :-1] + s[:-1, :-1] + s[:-1, 1:]
        js, is_ = np.nonzero(n % 2 == 1)
        added = 0
        for j, i in zip(js.tolist(), is_.tolist()):
            best, at = CLOSE_LEAST, None
            for (a, b, c, d, bit, pj, pi) in ((j, i, j, i + 1, 1, j, i), (j + 1, i, j + 1, i + 1, 1, j + 1, i),
                                              (j, i, j + 1, i, 2, j, i), (j, i + 1, j + 1, i + 1, 2, j, i + 1)):
                if bits[pj, pi] & bit or keep[a, b] or keep[c, d]:
                    continue
                dh = abs(float(h[a, b]) - float(h[c, d]))
                if dh >= best:
                    best, at = dh, (pj, pi, bit)
            if at is not None:
                pj, pi, bit = at
                bits[pj, pi] |= bit | (land_codecs.Q_MIDDLE << land_codecs.q_shift(bit))          # the crossing at the edge's middle
                added += 1
        rep["closed"] += added
        if not added:
            break


def walked_bands(st, ex, ny, depth):
    """Points within `depth` units of a side of the pair's rooms that a compass exit walks (inside that room's rect, along the shared
    stretch): the land there stays as solved."""
    out = np.zeros(ex.shape, bool)
    for rid in st.rooms:
        r = st.info[rid]
        x0, y0, w, h = r["rect"]
        for oid_, o in st.info.items():
            if oid_ == rid:
                continue
            L = shared_side(r["rect"], o["rect"])
            if L is None or not walked(st.info, rid, oid_):
                continue
            a0, a1 = side_extent(r["rect"], L, o["rect"])
            inside = (ex >= x0) & (ex <= x0 + w) & (ny >= y0) & (ny <= y0 + h)
            if L == "e":
                d, t = (x0 + w - ex) * 16.0, ny
            elif L == "w":
                d, t = (ex - x0) * 16.0, ny
            elif L == "n":
                d, t = (y0 + h - ny) * 16.0, ex
            else:
                d, t = (ny - y0) * 16.0, ex
            out |= inside & (d <= depth) & (t >= a0 - depth / 16.0) & (t <= a1 + depth / 16.0)
    return out


def passing_walks(st, upper=None):
    """Points of the window on a walk between two rooms, other than the step's `upper` where one is given (bake/edges/doorways.py
    map_mask(), the stand areas the tiles held): its plateau leaves them as solved, or it would bar a way that is not its own
    (14679 N, a crevice's floor under the ledge 14676 that shares its cell)."""
    j0, j1, i0, i1 = st.win
    cores = {k: (c[0] - i0, c[1] - i0, c[2] - j0, c[3] - j0) for k, c in getattr(st, "cores", {}).items()}
    skip = {upper} | {k for k in cores if st.klass.get(k) in doorways.SKIP_CLASS}
    return doorways.map_mask((j1 - j0, i1 - i0), cores, {k: st.info[k].get("exits") for k in cores}, {k: st.info[k]["rect"] for k in cores}, skip)


def step_keep(st, own, passing, held):
    """The points a side's step leaves as solved: `held` everywhere, the walk tubes outside the pair's `own` ground, and the walks
    `passing` over its top."""
    return np.where(own, held, st.keep | held) | passing


def keep_ease(mask):
    """How much of a step is laid beside the kept points: 0 on them, 1 from STEP_EASE points away."""
    return smoothstep(0.0, float(STEP_EASE), dist_points(mask, STEP_EASE + 1))


def lay_step(st, h):
    """One up/down pair's step on its window of the solved land `h`: (new land, cut bits, report).

    A face taller than a ladder climbs (way_shape.ladder_most()) all along its line runs whole past the ends of the rooms' other walked sides, so that it
    holds a path in lanes: their bands are kept there only on the walks, and within STEP_SMOOTH_REACH points (the 3 by 3 median's
    corner) of a walk's points that the last smoothing may move."""
    box = st.box
    j0, j1, i0, i1 = st.win
    H, W = h.shape
    hd = h.astype(np.float64)
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex = east_cells(box, ii)
    ny = north_cells(box, jj)
    xs, zs = ex * 16.0, ny * 16.0
    stand = st.owner != ""
    wet = getattr(st, "wet", st.keep)
    bands = walked_bands(st, ex, ny, STEP_WALKED_KEEP)
    keep = st.keep | wet | ~st.seen | bands

    def inside(rid, slack=0.0):
        rx0, ry0, rw, rhh = st.info[rid]["rect"]
        return (ex >= rx0 - slack) & (ex <= rx0 + rw + slack) & (ny >= ry0 - slack) & (ny <= ry0 + rhh + slack)
    new = hd.copy()
    bits = np.zeros((H, W), np.uint8)
    rep = collections.Counter()
    heights = []
    mixed = np.zeros((H, W), bool)          # points laid at part weight (the band's and the stretch's ends): smoothed after
    keep_any = wet | ~st.seen               # never cut across water or land the tiles did not lay
    laid_any = np.zeros((H, W), bool)       # the land the step laid (any weight)

    def plane_at(rid, m):
        r = st.info[rid]
        f, gx, gy = st.planes[rid]
        rx0, ry0, rw, rhh = r["rect"]
        return f + gx * (np.clip(ex[m], rx0, rx0 + rw) - r["cx"]) * 16.0 + gy * (np.clip(ny[m], ry0, ry0 + rhh) - r["cy"]) * 16.0

    for k_side, sd in enumerate(st.sides):
        hi = sd["upper"]
        x0, y0, w, hh = st.info[hi]["rect"]
        L = sd["letter"]
        a0, a1 = sd["extent"]
        if L == "e":
            dist, t = (x0 + w - ex) * 16.0, ny
        elif L == "w":
            dist, t = (ex - x0) * 16.0, ny
        elif L == "n":
            dist, t = (y0 + hh - ny) * 16.0, ex
        else:
            dist, t = (ny - y0) * 16.0, ex
        # the natural face line (bake/land/face_line.py): the one wandering line the rooms on both sides and the side round the corner read
        s_ = dist + face_line.toward(xs, zs, L)             # units: > 0 the upper room's side of the line
        # along the side: full over the shared stretch, eased out past its ends
        out_ = np.maximum(a0 - t, t - a1) * 16.0            # units past the stretch's ends (< 0 inside)
        along_w = 1.0 - smoothstep(0.0, STEP_END * UNIT, out_)
        band_w = 1.0 - smoothstep(STEP_FULL * UNIT, STEP_BAND * UNIT, np.abs(s_))
        # a walk inside a room runs on that room's plane: within the upper room's rect (the top's side of the line) and the lower
        # room's (the foot's) the walk tubes give way to the step (in a half-cell room the tube ran beside the face, leaving a
        # plateau a point or two wide: blades at 8478, 8551, 116255); water, unseen land and the other walked sides stay kept
        top_side = inside(hi) & (s_ > 0)
        own = top_side | (inside(sd["across"][0]) & (s_ <= 0) if sd["across"] and sd["across"][0] in st.info else False)
        passing = top_side & passing_walks(st, hi)
        fixed = wet | ~st.seen
        keep_s = step_keep(st, own, passing, fixed | bands)
        ease_keep = keep_ease(keep_s)
        line = (np.abs(s_) <= UNIT) & (out_ <= 0)
        lowest = np.min(plane_at(hi, line) - plane_at(st.lo, line), initial=st.planes[hi][0] - st.planes[st.lo][0])
        if lowest > way_shape.ladder_most():
            crossing = passing_walks(st)
            walks = st.keep | (dist_points(crossing & ~st.keep, STEP_SMOOTH_REACH + 1) <= STEP_SMOOTH_REACH) | crossing
            freer = step_keep(st, own, passing, fixed | (bands & ((np.abs(s_) > STEP_FULL * UNIT) | walks)))
            ease_keep = np.where(walks, ease_keep, keep_ease(freer))
            keep_s = np.where(walks, keep_s, freer)
        # the half of each room toward the side at full weight: the top runs flat from the upper room's stand to the lip and the
        # foot from the face to the lower room's (eased back to the solved land, a lip stood as a rim and a foot as a trench: blades)
        half = (w if L in "ew" else hh) * 8.0
        band_w = np.where((s_ > 0) & (dist <= half + STEP_WOBBLE), 1.0, band_w)
        if sd["across"]:
            rl = st.info.get(sd["across"][0])
            if rl is not None:
                lx0, ly0, lw, lh = rl["rect"]
                half_l = (lw if L in "ew" else lh) * 8.0
                band_w = np.where((s_ <= 0) & (-dist <= half_l + STEP_WOBBLE) & (out_ <= 0), 1.0, band_w)
        wgt = band_w * along_w * ease_keep
        wgt = np.where(stand, 0.0, wgt)
        if not (wgt > 0).any():
            rep["sides_empty"] += 1
            continue
        T = new.copy()
        up = (s_ > 0) & (wgt > 0)
        T[up] = plane_at(hi, up)
        dn = (s_ <= 0) & (wgt > 0)
        # the low side: the room across (its plane at most the land there, never raised), or the land at most a step under the top
        for o in sd["across"]:
            ro = st.info.get(o)
            if ro is None or o not in st.planes:
                continue
            bx0, by0, bw, bh = ro["rect"]
            # within the wander's reach of its rect (the line may run a little into the upper room's)
            slack = (STEP_WOBBLE + UNIT) / 16.0
            m = dn & (ex >= bx0 - slack) & (ex <= bx0 + bw + slack) & (ny >= by0 - slack) & (ny <= by0 + bh + slack)
            if o == st.lo:
                T[m] = plane_at(o, m)
            else:
                T[m] = np.minimum(new[m], plane_at(o, m))
            dn = dn & ~m
        T[dn] = np.minimum(new[dn], plane_at(hi, dn) - st.step)
        new = new * (1.0 - wgt) + T * wgt
        mixed |= (wgt > 0.02) & (wgt < 0.98)
        # the cut: an edge the line crosses whose two points are at full weight, the jump CUT_LEAST or more; and its tails, on into the
        # eased land while the jump is STEP_TAIL or more (at() and the drawn mesh agree within 0.1 there), so a face tapers out, not stops with the land still stepping across the next
        # edge (a cut's loose end: float_smoke, 3.0% of its points on the first bake)
        full = wgt > 0.98
        laid = wgt > 0.02
        laid_any |= laid
        for (da, db, bit, shift) in ((0, 1, 1, 2), (1, 0, 2, 5)):
            sp, sq = s_[:H - da, :W - db], s_[da:, db:]
            hp, hq = new[:H - da, :W - db], new[da:, db:]
            jump = np.where(sp > 0, hp - hq, hq - hp)                        # the upper room's side the higher
            core = full[:H - da, :W - db] & full[da:, db:] & (jump >= CUT_LEAST)
            tail = laid[:H - da, :W - db] & laid[da:, db:] & (jump >= STEP_TAIL)
            cand = (core | tail) & ((sp > 0) != (sq > 0))
            cand &= ~(keep_s[:H - da, :W - db] | keep_s[da:, db:])
            js, is_ = np.nonzero(cand)
            if not len(js):
                continue
            fr = sp[js, is_] / (sp[js, is_] - sq[js, is_])
            q = np.clip(np.floor(np.clip(fr, 0.0, 0.999) * land_codecs.Q_STEPS), 0, land_codecs.Q_STEPS - 1).astype(np.uint8)
            bits[js, is_] = land_codecs.set_crossing(bits[js, is_], shift, q) | np.uint8(bit)
            heights.extend(np.abs(hp - hq)[js, is_].tolist())
            rep["edges"] += len(js)
        # how much of the side's shared stretch the cut covers: rows (or columns) of the stretch with a cut edge
        span = (t >= a0) & (t <= a1)
        rows_all = np.unique(np.round(t[span] * FINE).astype(np.int64))
        cut_pts = (bits > 0) & span & (np.abs(s_) < STEP_FULL * UNIT)
        rows_cut = np.unique(np.round(t[cut_pts] * FINE).astype(np.int64))
        sd["covered"] = round(len(rows_cut) / max(len(rows_all), 1), 2)
        if env("PF_STEP_DEBUG"):
            np.savez_compressed(os.path.join(env("PF_STEP_DEBUG"), "%s_%s_%d.npz" % (st.hi, st.lo, k_side)), h=hd, new=new, bits=bits,
                                wgt=wgt, keep=keep, stand=stand, s=s_, t=t, walk=st.keep, seen=st.seen)
    near_face = dist_points(bits > 0, CLOSE_REACH + 1) <= CLOSE_REACH
    close_chains(bits, new, keep_any | ~near_face, rep)       # only near the face's own chain, never over water
    # where part weights of two sides (or of a side and what is kept) meet, single points stood as spikes and notches (blades round
    # 8478/8479): a 3 x 3 median over the part-weight points, never the points either side of a cut, a stand area or what is kept
    if mixed.any():
        on_cut = bits > 0
        on_cut[:, 1:] |= (bits[:, :-1] & 1) > 0
        on_cut[1:, :] |= (bits[:-1, :] & 2) > 0
        m = mixed & ~on_cut & ~stand & ~keep
        m[0, :] = m[-1, :] = False
        m[:, 0] = m[:, -1] = False
        if m.any():
            p_ = np.pad(new, 1, mode="edge")
            stack = np.stack([p_[1 + dy:H + 1 + dy, 1 + dx:W + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1)])
            new = np.where(m, np.median(stack, axis=0), new)
            rep["smoothed"] += int(m.sum())
    return new.astype(np.float32), bits, {"edges": rep["edges"], "sides_empty": rep["sides_empty"], "smoothed": rep["smoothed"],
                                          "height_mean": round(float(np.mean(heights)), 2) if heights else 0.0,
                                          "moved_points": int((np.abs(new - hd) > 0.05).sum()),
                                          "moved_most": round(float(np.abs(new - hd).max()), 2)}


def side_letters(st, label, bits):
    """The sides of the massif's rooms that carry a cut over most of their length: {rid: {letter}}."""
    out = collections.defaultdict(set)
    info = st.info
    for rid in st.rooms:
        if rid not in info:
            continue
        for oid_, r in info.items():
            if oid_ == rid:
                continue
            L = shared_side(info[rid]["rect"], r["rect"])
            if L is None or walked(info, rid, oid_):
                continue
            a, b = label == rid, label == oid_
            east = np.zeros_like(a)
            east[:, :-1] = (a[:, :-1] & b[:, 1:]) | (b[:, :-1] & a[:, 1:])
            south = np.zeros_like(a)
            south[:-1, :] = (a[:-1, :] & b[1:, :]) | (b[:-1, :] & a[1:, :])
            meet = int(east.sum() + south.sum())
            cut = int((east & ((bits & 1) > 0)).sum() + (south & ((bits & 2) > 0)).sum())
            if meet and cut >= 0.5 * meet:
                out[rid].add(L)
                out[oid_].add(OPP[L])
    return out


def rock_texels(fine, rock, win):
    """rock.bin over a window (the share of steep points and the largest step, four points a texel), as tile_laying.rock_of()
    makes them."""
    j0, j1, i0, i1 = win
    a = fine[j0:j1, i0:i1]
    dx = np.zeros_like(a); dy = np.zeros_like(a)
    dx[:, 1:] = np.abs(a[:, 1:] - a[:, :-1]); dx[:, 0] = dx[:, 1]
    dy[1:, :] = np.abs(a[1:, :] - a[:-1, :]); dy[0, :] = dy[1, :]
    d_e = np.zeros_like(a); d_e[:, :-1] = dx[:, 1:]; d_e[:, -1] = dx[:, -1]
    d_s = np.zeros_like(a); d_s[:-1, :] = dy[1:, :]; d_s[-1, :] = dy[-1, :]
    worst = np.maximum(np.maximum(dx, dy), np.maximum(d_e, d_s))
    steep = (worst / UNIT > 1.0).astype(np.float32)
    t0, t1, u0, u1 = (j0 + 3) // 4, j1 // 4, (i0 + 3) // 4, i1 // 4
    if t1 <= t0 or u1 <= u0:
        return
    sl = (slice(t0 * 4 - j0, t1 * 4 - j0), slice(u0 * 4 - i0, u1 * 4 - i0))
    rock[t0:t1, u0:u1, 0] = np.clip(np.round(steep[sl].reshape(t1 - t0, 4, u1 - u0, 4).mean(axis=(1, 3)) * 255.0), 0, 255).astype(np.uint8)
    rock[t0:t1, u0:u1, 1] = np.clip(np.round(worst[sl].reshape(t1 - t0, 4, u1 - u0, 4).max(axis=(1, 3)) * 8.0), 0, 255).astype(np.uint8)


def apply_steps(steps, fine, cuts, rock, heights, say=print):
    """The up/down pairs' steps on the land, in place (before the massifs: a massif's window is laid over them). The report and
    the world's steps.json rows."""
    rows, rep = [], collections.Counter()
    heights_all = []
    for st in steps:
        j0, j1, i0, i1 = st.win
        if j0 < 0 or i0 < 0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            rep["off the grid"] += 1
            continue
        new, bits, r = lay_step(st, fine[j0:j1, i0:i1])
        if r["edges"]:
            sub = cuts[j0:j1, i0:i1]
            sub[bits > 0] = 0
            sub |= bits
        land_mask.write(fine, new, win=st.win, keep=st.keep | (st.owner != ""), cuts=cuts, own_only=True)
        if r["edges"]:
            rock_texels(fine, rock, st.win)
            heights_all.append(r["height_mean"])
        rep["edges"] += r["edges"]
        rep["pairs_cut"] += 1 if r["edges"] else 0
        rep["pairs"] += 1
        rep["moved_points"] += r["moved_points"]
        cut_sides = []
        for sd in st.sides:
            L = sd["letter"]
            if sd.get("covered", 0.0) >= 0.5:
                cut_sides.append("%s %s" % (sd["upper"], L))
                row = heights["rooms"].get(sd["upper"])
                if row is not None and "sides" in row:
                    side_record.set_letter(row, L, side_record.CLIFF_LETTER)
                for o in sd["across"]:
                    if o != st.lo and len(st.sides) == 1:
                        continue
                    if shared_side(st.info[o]["rect"], st.info[sd["upper"]]["rect"]) != OPP[L]:
                        continue
                    row = heights["rooms"].get(o)
                    if row is not None and "sides" in row:
                        side_record.set_letter(row, OPP[L], side_record.CLIFF_LETTER)
        rows.append({"hi": st.hi, "lo": st.lo, "step": st.step, "sides": ["%s %s" % (sd["upper"], sd["letter"]) for sd in st.sides], "cut_sides": cut_sides,
                     "covered": [sd.get("covered", 0.0) for sd in st.sides], "edges": r["edges"], "height_mean": r["height_mean"],
                     "window_points": list(st.win)})
        rep["sides_cut"] += len(cut_sides)
    out = dict(rep)
    out["face_height_mean"] = round(float(np.mean(heights_all)), 2) if heights_all else 0.0
    say("steps: %d up/down pairs, %d with a cut (%d sides), %d cut edges, face height mean %.1f, %d points moved" % (
        rep["pairs"], rep["pairs_cut"], rep["sides_cut"], rep["edges"], out["face_height_mean"], rep["moved_points"]))
    return out, rows


def apply(states, world, say=print, steps=(), steps_report=None):
    """Every up/down step (prepare_steps()) and every massif on the world folder's land, in place: height_fine.bin, cuts.bin,
    rock.bin, heights.json, massifs.json, steps.json. `world`: the planes stage's folder (bake/planes/stage_folder.py StageFolder)."""
    from bake.shared.world_io import read_raster
    if not states and not steps:
        for name in ("massifs.json", "steps.json"):
            world.remove(name)                                 # the world's own copy of what was drawn: none now
        return {"massifs": []}
    from bake.planes import planes_faces as pf
    meta = world.load("world.json")
    fine = np.array(load_fine(world)).astype(np.float32)
    cspec = meta["surface"]["cuts"]
    cuts = read_raster(world, cspec).copy()
    rspec = meta["surface"]["rock"]
    rock = read_raster(world, rspec, np.uint8, 2).copy()
    heights = world.load("heights.json")
    report = {"massifs": []}
    if steps:
        report["steps"], step_rows = apply_steps(steps, fine, cuts, rock, heights, say)
        if steps_report:
            report["steps"]["prepared"] = steps_report
        world.dump("steps.json", {"tool": "tools/massifs.py (FEAT.74)", "what": "up/down pairs of rooms that touch: the step laid and cut",
                                  "pairs": step_rows}, separators=(",", ":"))
    else:
        world.remove("steps.json")
    doc = {"tool": "tools/massifs.py", "overlay": "data/overlays/massifs.json", "massifs": [], "rooms": {}}
    for st in states:
        e = st.entry
        if not st.info:
            say("massifs: %s not in the tiles run (no rooms seen): left as it is" % e["id"])
            report["massifs"].append({"id": e["id"], "unseen": True})
            continue
        j0, j1, i0, i1 = st.win
        h = fine[j0:j1, i0:i1]
        new, bits, label, rep = lay(st, h)
        sub = cuts[j0:j1, i0:i1]
        cleared = int(np.count_nonzero(sub[bits > 0] & 3))
        sub[bits > 0] = 0
        sub |= bits
        land_mask.write(fine, new, win=st.win, keep=st.keep | (st.owner != ""), cuts=cuts, own_only=True)
        rock_texels(fine, rock, st.win)
        letters = side_letters(st, label, bits)
        for rid, ls in letters.items():
            row = heights["rooms"].get(rid)
            if row is not None and "sides" in row:
                for L in ls:
                    side_record.set_letter(row, L, side_record.CLIFF_LETTER)
        cells = sorted({(int(math.floor(x + 0.5)), int(math.floor(y + 0.5))) for rid in st.rooms if rid in st.info
                        for x, y in [(st.info[rid]["cx"], st.info[rid]["cy"])]})
        doc["massifs"].append({"id": e["id"], "style": e["style"], "rooms": st.rooms, "window_points": list(st.win),
                               "cells": [list(c) for c in cells], "cut_edges": rep["edges"]})
        for rid in st.rooms:
            doc["rooms"][rid] = {"massif": e["id"], "style": e["style"]}
        row = {"id": e["id"], "style": e["style"], "drawn_as": "sheer", "rooms": len(st.rooms), "missing": st.missing,
               "unseen_points": int((~st.seen).sum()), "cut_bits_replaced": cleared, "cut_sides": {k: sorted(v) for k, v in sorted(letters.items())}}
        row.update(rep)
        report["massifs"].append(row)
        say("massifs: %s (%s) %d rooms, %d cut edges, %d points moved (most %.1f), walked pairs %d" % (
            e["id"], e["style"], len(st.rooms), rep["edges"], rep["moved_points"], rep["moved_most"], len(rep["walked_pairs"])))
    world.keep_fine(fine)
    world.put_raster(cspec["file"], cuts, 6)
    world.put_raster(rspec["file"], rock, 6)
    world.dump("heights.json", heights)
    world.dump("massifs.json", doc, end="\n", indent=1)
    world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    return report
