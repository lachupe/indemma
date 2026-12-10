"""The canyons' walls in the planes stage (FEAT.227 round R2; storage-notes canyons/canyon-design-2026-11-12.md section 3; the user:
"an actual crevice, not a smooth hill-like function").

A canyon body (tools/land_trench.py, the solve sank its members: bake/land/landform_field.py canyon_sinks()) is drawn across its line, the
axis: its members' centres joined along the chain (and to the side of each exit and of each side shared with a member it has no axis
step to), fall cells by their cells. At o units off the axis (bake/planes/abrupt_face.py sweep()):
  - the bed for o <= the member's bed half (BED), at the members' floors along the axis (a fall cell's bed: the floor below it, at
    least its depth under the lip it is stepped into from);
  - on a walled side (the body's `walls` letter "wall") the wall from the bed up to the rim at the owner's angle (WALL: a canyon's 84,
    abrupt_face.angle("canyon"); a brook's earth bank in the fields 50, owner "bank", the user's CU2), the rim the plane of the room
    across where one stands there, else the bed plus the member's depth (the land before the sink);
  - the rim lip from the wall's top to the member's cell edge (LIP, at least abrupt_face.RIM_HOLD), at the rim: the land of the room
    across as it stands at its edge (_edge_floor(): never its plane carried past it), so the wall is cut down from the land and nothing
    stands beside it.
A body with no members, a gorge under a deck (bake/surface/canyon_gorge.py, placed by the surface: C.gorges), is the same sweep across its own
axis, the deck's span: its bed at the gorge's level, its walls up to the land as it stands (ctx.B), nothing held past the axis's ends.
The member's stand is narrowed to its bed on its walled sides (a crevice is a slot, not a room-wide floor; its core box shrinks to
the points it keeps, at least 2 x 2: _shrink_cores(), ADR 0168), a bridge's plate over a body
is no dam (the bed under it is held, its abutments stay the deck's). Every BED, WALL and LIP point is held (abrupt_face.hold(): out of
the membrane and the style blend; the join's passes put them back, abrupt_face.Guard). Exits stay walkable: a walk between two members
keeps its whole tube as bed (a bed is never narrower than a walk tube across it), a walk out of the body is a notch through the wall
(its tube's wall and lip points let go, the membrane grades it; R3 makes the rough steps), and abrupt_face.crossings() counts what
holds on an exit's tube anyway (the check, C12: 0).

    canyon_step(ctx)       # after face_bands_step(): the profile, the narrowed stands (ctx.owner), ctx.canyon_part / canyon_v / canyon_deck
    settle(ctx)            # in held_points_step(): the walks' tubes (bed between members, notches out), the held mask; returns it
    result(ctx)            # outputs_step()'s `held_faces` (the region's held points, flat world indices and values) and the report row
"""
from __future__ import annotations

import numpy as np

from bake.planes import abrupt_face
from bake.inputs import rect_points
from bake.inputs import core_claims
from bake.shared.grid import east_cells, north_cells

STEP = {"n": (0, 1), "e": (1, 0), "s": (0, -1), "w": (-1, 0)}
WALL_LEAST = 0.3            # units: a side whose rim stands less than this over the bed has no wall (the land across is low)
DECK_STRIP = 4.5            # units: along a gorge, either side of its deck's line, where its rim is no higher than the deck (FIX.495)


def _letter(dx, dy):
    """The compass letter of the way (dx, dy) points (cells), its larger part (arrays)."""
    return np.where(np.abs(dx) >= np.abs(dy), np.where(dx >= 0, "e", "w"), np.where(dy >= 0, "n", "s"))


def _place(ctx, i):
    r = ctx.rooms.get(i) or (getattr(ctx.C, "traps", None) or {}).get(i)
    if r is None or r.get("cx") is None:
        return None
    return float(r["cx"]), float(r["cy"])


def _floor(ctx, i, x, y):
    """Room i's floor at cell places (x, y) (arrays): its plane, or a fall cell's bed (constant)."""
    if i in ctx.planes:
        f, gx, gy = ctx.planes[i]
        r = ctx.rooms[i]
        return f + gx * (x - r["cx"]) * 16.0 + gy * (y - r["cy"]) * 16.0
    return np.full(np.shape(x), ctx.canyon_fall_bed[i])


def _edge_floor(ctx, j, x, y):
    """Room j's floor at cell places (x, y) brought into its own footprint (its rect): the rim is the land of the room across as it
    stands at its edge, never its plane carried on past the edge over the canyon (a tilted field's plane stood the lip 2.5 over the land
    beside it at 104649: a rock prism beside the slot, P1)."""
    rect = (ctx.rooms.get(j) or {}).get("rect")
    if rect is not None:
        x = np.clip(x, rect[0], rect[0] + rect[2])
        y = np.clip(y, rect[1], rect[1] + rect[3])
    return _floor(ctx, j, x, y)


def fall_bed(ctx, body, i):
    """A fall cell's bed: the floor below it (the lowest member beside it, not a fall, or a room of the body's `below`), at least its depth under the highest room beside it outside the body (the lip it is
    stepped into from); None with no plated room beside it."""
    at = _place(ctx, i)
    row = (body.get("rooms") or {}).get(i) or {}
    inside, floor = set(body["members"]), {str(j) for j in body.get("below") or ()}
    below, lips = [], []
    for j in ctx.planes:
        pj = _place(ctx, j)
        if pj is None or j == i or max(abs(pj[0] - at[0]), abs(pj[1] - at[1])) > 1.5:
            continue
        if j in inside:
            if not ((body.get("rooms") or {}).get(j) or {}).get("fall"):
                below.append(ctx.planes[j][0])
        elif j in floor:
            below.append(ctx.planes[j][0])
        else:
            lips.append(ctx.planes[j][0])
    least = [max(lips) - float(row.get("depth") or 0.0)] if lips else []
    return min(below + least) if below or least else None


def bed_halves(bodies):
    """{member id: the bed's half width in units} of the canyons' bodies (tools/land_trench.py bed_half)."""
    return {str(i): float(r["bed_half"]) for b in bodies or () for i, r in (b.get("rooms") or {}).items() if r.get("bed_half")}


def channel(members, halves, default, other):
    """The channel (half width wet, depth, bank rise) of water joining the canyon members `members`: `default`'s depth and bank, the half
    width of the narrowest member's bed (`halves`), `default` itself where none is known; `other` (the usual river's) where `members` is empty. A river in a canyon is as wide as its floor,
    not narrower than the same river outside one (FEAT.227)."""
    beds = [halves[str(i)] for i in members if str(i) in (halves or {})]
    return (min(beds), default[1], default[2]) if beds else default if members else other


def _segments(ctx, body, known):
    """The body's axis in this window: [(pa, pb, a, b)] in cells: its axis steps, and a stub from a member's centre to the middle of each
    side it leaves by (an exit out of the body) or shares with a member it has no axis step to; a lone member with neither, a point."""
    rows = body.get("rooms") or {}
    out, linked = [], {i: set() for i in known}
    for a, b in body.get("axis") or ():
        a, b = str(a), str(b)
        if a in known and b in known:
            out.append((known[a], known[b], a, b))
            linked[a].add(b)
            linked[b].add(a)
    for i, (x, y) in known.items():
        stubs = 0
        for letter, kind in sorted(((rows.get(i) or {}).get("walls") or {}).items()):
            dx, dy = STEP[letter]
            if kind == "exit" or (kind == "along" and not any(
                    abs(known[j][0] - x - dx) < 0.6 and abs(known[j][1] - y - dy) < 0.6 for j in linked[i])):
                out.append(((x, y), (x + 0.5 * dx, y + 0.5 * dy), i, i))
                stubs += 1
        if not stubs and not linked[i]:
            out.append(((x, y), (x, y), i, i))
    return out


def _nearest(px, py, segments):
    """(o in units, t along, segment index) of the nearest segment to each point."""
    best_o = np.full(px.shape, np.inf)
    best_t = np.zeros(px.shape)
    best_k = np.zeros(px.shape, np.int64)
    for k, ((ax, ay), (bx, by), _a, _b) in enumerate(segments):
        vx, vy = bx - ax, by - ay
        ll = vx * vx + vy * vy
        t = np.clip(((px - ax) * vx + (py - ay) * vy) / ll, 0.0, 1.0) if ll > 1e-12 else np.zeros(px.shape)
        o = np.hypot(px - (ax + t * vx), py - (ay + t * vy)) * 16.0
        better = o < best_o
        best_o[better], best_t[better], best_k[better] = o[better], t[better], k
    return best_o, best_t, best_k


def canyon_step(ctx):
    """The canyons' held profile on the window (see the module text): ctx.canyon_part (abrupt_face parts, FREE off every body),
    ctx.canyon_v (the values), ctx.canyon_deck (a bridge plate's points over a body: no dam); the members' stands narrowed to their bed on
    their walled sides (ctx.owner, ctx.core_all, ctx.core_room), no face band or top on a held point."""
    H, W, C = ctx.H, ctx.W, ctx.C
    part = np.array(getattr(ctx, "crest_part", np.zeros((H, W), np.int8)))     # (the crests' held points, bake/planes/crest_planes.py: the
    value = np.array(getattr(ctx, "crest_v", np.zeros((H, W))), np.float64)       # lower of a crest's and a canyon's wins, R7)
    deck = np.zeros((H, W), bool)
    ctx.canyon_fall_bed = {}
    ctx.canyon_report = {"bodies": 0, "members": 0, "falls": 0, "gorges": 0}
    bodies = getattr(ctx.pc, "canyons", None) or ()
    win = set(ctx.planes) | set(getattr(C, "traps", None) or ())
    columns = np.arange(ctx.i0, ctx.i1)
    rows_ = np.arange(ctx.j0, ctx.j1)
    ex_all = east_cells(ctx.box, columns)
    ny_all = north_cells(ctx.box, rows_)
    cellx, celly = ctx.cellx, ctx.celly
    gorges = getattr(C, "gorges", None) or {}
    for body in bodies:
        if body.get("gorge"):
            g = gorges.get(str(body["gorge"]["deck"]))
            if g is not None:
                ctx.canyon_report["gorges"] += 1
                _take(ctx, *_gorge_profile(ctx, g, ex_all, ny_all), {}, part, value, deck)
            continue
        if not win & set(body["members"]):
            continue
        rows = body.get("rooms") or {}
        known = {}
        for i in body["members"]:
            if i not in win or _place(ctx, i) is None:
                continue
            if i not in ctx.planes:
                bed = fall_bed(ctx, body, i)
                if bed is None:
                    continue
                ctx.canyon_fall_bed[i] = bed
            known[i] = _place(ctx, i)
        if not known:
            continue
        ctx.canyon_report["bodies"] += 1
        ctx.canyon_report["members"] += sum(1 for i in known if i in ctx.planes)
        ctx.canyon_report["falls"] += sum(1 for i in known if i not in ctx.planes)
        cells = rect_points.cells_of(ctx, known)       # each member's rectangle's cells (a member set off the grid: not its rounded cell)
        sel = np.zeros((H, W), bool)
        for cx, cy in cells:
            sel |= (cellx == cx) & (celly == cy)
        jj, ii = np.nonzero(sel)
        if not len(jj):
            continue
        px, py = ex_all[ii], ny_all[jj]
        segs = _segments(ctx, body, known)
        o, t, k = _nearest(px, py, segs)
        a = np.array([s_[2] for s_ in segs], object)[k]
        b = np.array([s_[3] for s_ in segs], object)[k]
        member = np.where(t < 0.5, a, b)
        sx = np.array([s_[0][0] for s_ in segs])[k] + t * (np.array([s_[1][0] for s_ in segs])[k] - np.array([s_[0][0] for s_ in segs])[k])
        sy = np.array([s_[0][1] for s_ in segs])[k] + t * (np.array([s_[1][1] for s_ in segs])[k] - np.array([s_[0][1] for s_ in segs])[k])
        bed = np.zeros(len(jj))
        depth = np.zeros(len(jj))
        half = np.zeros(len(jj))
        for i in known:
            row = rows.get(i) or {}
            for ends, share in ((a, 1.0 - t), (b, t)):
                m = ends == i
                if m.any():
                    bed[m] += share[m] * _floor(ctx, i, sx[m], sy[m])
                    depth[m] += share[m] * float(row.get("depth") or 0.0)
                    half[m] += share[m] * float(row.get("bed_half") or 0.0)
        letter = _letter(px - sx, py - sy)
        rim = bed + depth
        walled = np.zeros(len(jj), bool)
        ang = np.full(len(jj), abrupt_face.angle("canyon", None, "")[0])
        across = [j for j in ctx.planes if j not in known and j in ctx.rooms]     # the rooms a wall may look across to (rect_points.beside())
        for i, (x, y) in known.items():
            row = rows.get(i) or {}
            if row.get("bank") == "earth":
                ang[member == i] = abrupt_face.angle("bank", None, "")[0]
            for lt, kind in (row.get("walls") or {}).items():
                m = (member == i) & (letter == lt)
                if kind != "wall" or not m.any():
                    continue
                j = rect_points.beside(ctx, i, lt, (x, y), across)
                if j is not None:
                    rim[m] = _edge_floor(ctx, j, px[m], py[m])
                walled[m] = True
        walled &= rim > bed + WALL_LEAST
        v, p = abrupt_face.sweep(o, bed, rim, half, ang)
        # past the lip on a walled side the member's cell is the rim's land to its edge (held: no FREE point between the lip and the
        # room across for the membrane to sag into, the wall cut down from the land, never a ridge standing beside it)
        p = np.where(walled & (p == abrupt_face.FREE), abrupt_face.LIP, p)
        v = np.where(walled & (p == abrupt_face.LIP), rim, v)
        p = np.where(walled | (p == abrupt_face.BED), p, abrupt_face.FREE).astype(np.int8)
        _take(ctx, jj, ii, v, p, walled, known, part, value, deck)
    held = part > abrupt_face.FREE
    ctx.band_w[held] = 0.0
    ctx.top_w[held] = 0.0
    ctx.canyon_part, ctx.canyon_v, ctx.canyon_deck = part, value, deck


def _take(ctx, jj, ii, v, p, walled, known, part, value, deck):
    """A body's profile (points jj, ii; values v, parts p) into the window's: the stands, a member's (`known`) narrowed to its bed on its
    walled sides, another room's never taken, a bridge's plate no dam over the body (`deck`). A core made where its front stairs stand
    (ctx.stair_cores) is neither narrowed nor taken: a front stair never moves, its plate stays whole."""
    C = ctx.C
    own = ctx.owner[jj, ii]
    stairs = [C.plate_index[i] for i in sorted(getattr(ctx, "stair_cores", ()) or ()) if i in C.plate_index]
    p = np.where(np.isin(own, stairs), abrupt_face.FREE, p).astype(np.int8)
    mine = np.zeros(len(jj), bool)
    for i in known:
        if i in C.plate_index:
            mine |= own == C.plate_index[i]
    is_deck = ctx.is_bridge[jj, ii]
    p = np.where((own < 0) | mine | is_deck, p, abrupt_face.FREE).astype(np.int8)
    narrow = mine & walled & (p != abrupt_face.BED) & ~np.isin(own, stairs)
    ctx.owner[jj[narrow], ii[narrow]] = -1
    ctx.core_all[jj[narrow], ii[narrow]] = False
    for i in known:
        cr = ctx.core_room.get(i)
        if cr is not None:
            cr[jj[narrow], ii[narrow]] = False
    if narrow.any():
        _shrink_cores(ctx, known)
    take = p > abrupt_face.FREE
    take &= (part[jj, ii] == abrupt_face.FREE) | (v < value[jj, ii])      # (where a crest and a canyon both hold, the lower wins: R7)
    part[jj[take], ii[take]] = p[take]
    value[jj[take], ii[take]] = v[take]
    deck[jj[take & is_deck], ii[take & is_deck]] = True


def _shrink_cores(ctx, known):
    """B7 step 4 (ADR 0168): each member whose core box the narrowing cut into keeps the core it still holds (core_claims.narrowed():
    heights.json `core`, and its plate with it, bake/planes/planes_faces.py); one that would keep less than 2 x 2 stays whole and is listed
    (ctx.core_narrowed["whole"])."""
    rec = getattr(ctx, "core_narrowed", None)
    if rec is None:
        rec = ctx.core_narrowed = {"shrunk": {}, "whole": []}
    for i in known:
        box, k = (getattr(ctx, "core_box", None) or {}).get(i), ctx.C.plate_index.get(i)     # (a context with no cores: nothing to shrink)
        if box is None or k is None:
            continue
        new = core_claims.narrowed(box, ctx.owner, (ctx.j0, ctx.i0), k)
        if new is None:
            if i not in rec["whole"]:
                rec["whole"].append(i)
        elif new != tuple(box):
            rec["shrunk"].setdefault(i, {"from": [int(v) for v in box]})["to"] = list(new)
            ctx.core_box[i] = new


def _gorge_profile(ctx, g, ex_all, ny_all):
    """A gorge under a deck (a body with no members, bake/surface/canyon_gorge.py: its axis g["c0"] -> g["c1"] in cells across the span, its bed
    g["level"], half width g["half"]): (jj, ii, values, parts, walled). Across the axis the bed, the wall up to the land as it stands
    (ctx.B: the wall cut down from the land) at a canyon's angle, the lip; past the axis's ends nothing held (the gorge rises out)."""
    (ax, ay), (bx, by) = g["c0"], g["c1"]
    half = float(g["half"])
    ang = abrupt_face.angle("canyon", None, "")[0]
    reach = (half + float(g["depth"]) / np.tan(np.radians(ang)) + abrupt_face.RIM_HOLD + 1.0) / 16.0
    ci = np.nonzero((ex_all >= min(ax, bx) - reach) & (ex_all <= max(ax, bx) + reach))[0]
    cj = np.nonzero((ny_all >= min(ay, by) - reach) & (ny_all <= max(ay, by) + reach))[0]
    if not len(ci) or not len(cj):
        e = np.zeros(0, np.int64)
        return e, e, np.zeros(0), np.zeros(0, np.int8), np.zeros(0, bool)
    jj, ii = (a.ravel() for a in np.meshgrid(cj, ci, indexing="ij"))
    px, py = ex_all[ii], ny_all[jj]
    vx, vy = bx - ax, by - ay
    ll = max(vx * vx + vy * vy, 1e-12)
    t = ((px - ax) * vx + (py - ay) * vy) / ll
    o = np.abs((px - ax) * vy - (py - ay) * vx) / np.sqrt(ll) * 16.0
    bed = np.full(len(jj), float(g["level"]))
    rim = ctx.B[jj, ii].astype(np.float64)
    # Where the deck crosses (DECK_STRIP either side of its line: its width and a unit) the rim is no higher than the deck: the
    # walls top out and the lips lie at the deck's level, so its ends meet the land at its walk and its ways go on (FIX.495,
    # 118738 Weathered Narrow Bridge: the ravine's lips held at the mountain's land, 2 to 3.5 over the deck, across both ends).
    deck = (getattr(ctx, "rooms", None) or {}).get(str(g["deck"]))
    if deck is not None:
        tm = ((float(deck["cx"]) - ax) * vx + (float(deck["cy"]) - ay) * vy) / ll
        crossing = np.abs(t - tm) * np.sqrt(ll) * 16.0 <= DECK_STRIP
        rim = np.where(crossing, np.minimum(rim, float(g["level"]) + float(g["depth"])), rim)
    walled = (t > 0.0) & (t < 1.0) & (rim > bed + WALL_LEAST)
    v, p = abrupt_face.sweep(o, bed, rim, np.full(len(jj), half), np.full(len(jj), ang))
    inside = (t > 0.0) & (t < 1.0)
    p = np.where(inside & (walled | (p == abrupt_face.BED)), p, abrupt_face.FREE).astype(np.int8)
    return jj, ii, v, p, walled


def _tube(seg, i0, j0, H, W, reach=1):
    """A walk's tube (its segment's points and `reach` points round them) in the window."""
    m = np.zeros((H, W), bool)
    s = np.round(np.asarray(seg, np.float64)).astype(np.int64) - np.array([i0, j0])
    for di in range(-reach, reach + 1):
        for dj in range(-reach, reach + 1):
            c, r = s[:, 0] + di, s[:, 1] + dj
            ok = (c >= 0) & (c < W) & (r >= 0) & (r < H)
            m[r[ok], c[ok]] = True
    return m


def settle(ctx):
    """The canyons' held mask (held_points_step()): a walk between two members of one body keeps its tube as bed (at the walk's profile
    where wider than the bed), a walk out of a body is a notch (its tube's wall and lip points let go); never over a bridge's abutment.
    Counts the notches and what still holds on an exit's tube (abrupt_face.crossings(): 0) in ctx.canyon_report."""
    part, value = ctx.canyon_part, ctx.canyon_v
    rep = ctx.canyon_report
    rep.update(notches=0, crossing=0)
    if not (part > abrupt_face.FREE).any():
        return np.zeros(part.shape, bool)
    from bake.planes import crest_planes
    body_of = crest_planes.bodies(ctx.pc)          # (a walk along a crest keeps its strip, a walk off a crest or a pass top is a notch)
    for n, body in enumerate(getattr(ctx.pc, "canyons", None) or ()):
        for i in body["members"]:
            body_of[i] = n
    exits = np.zeros(part.shape, bool)
    for rec in ctx.C.corridor_records:
        if "seg" not in rec:
            continue
        ba, bb = body_of.get(rec["a"]), body_of.get(rec["b"])
        if ba is None and bb is None:
            continue
        tube = _tube(rec["seg"], ctx.i0, ctx.j0, ctx.H, ctx.W)
        wall = tube & ((part == abrupt_face.WALL) | (part == abrupt_face.LIP))
        if ba is not None and ba == bb:
            # along the body (a canyon's or a crest's): the bed as wide as the walk, at the walk's own grade (no wall across the path)
            bed_v = value[tube & (part == abrupt_face.BED)]
            if wall.any():
                part[wall] = abrupt_face.BED
                value[wall] = np.median(bed_v) if bed_v.size else value[wall]
        else:
            if wall.any():
                rep["notches"] += 1
                part[wall] = abrupt_face.FREE
            exits |= tube
    held = (part > abrupt_face.FREE) & ~ctx.abut
    rep["crossing"] = abrupt_face.crossings(held & (part != abrupt_face.BED), exits)
    rep["held"] = int(held.sum())
    for name, code in (("bed", abrupt_face.BED), ("wall", abrupt_face.WALL), ("lip", abrupt_face.LIP)):
        rep[name] = int((held & (part == code)).sum())
    return held


def result(ctx):
    """The region's held points as the join holds them (abrupt_face.Guard): (flat indices into the world's fine grid, their values on
    the tile's final land, the parts, `soft`: a crest's flank no canyon took, which yields to the pits' rule, Guard.pit_keep()), and the
    report row `canyons`."""
    held = getattr(ctx, "canyon_held", None)
    narrowed = getattr(ctx, "core_narrowed", None)
    if narrowed:
        # the region's own rooms (the ones this tile writes): the counts sum over the tiles (abrupt_face.canyon_summary()), the rooms in
        # the tile's row (planes_faces.json `tiles`)
        reg = ctx.reg_set
        narrowed = {"shrunk": {i: v for i, v in narrowed["shrunk"].items() if i in reg}, "whole": [i for i in narrowed["whole"] if i in reg]}
        ctx.canyon_report["cores_shrunk"], ctx.canyon_report["cores_kept_whole"] = len(narrowed["shrunk"]), len(narrowed["whole"])
        ctx.report["cores_narrowed"] = narrowed
    if held is None:
        return None, ctx.canyon_report
    m = held & ctx.region
    jj, ii = np.nonzero(m)
    crest_part = getattr(ctx, "crest_part", None)
    if crest_part is None:
        soft = np.zeros(len(jj), bool)
    else:
        part = ctx.canyon_part[jj, ii]
        soft = ((part == abrupt_face.WALL) | (part == abrupt_face.LIP)) & (crest_part[jj, ii] == part) & (ctx.crest_v[jj, ii] == ctx.canyon_v[jj, ii])
    return {"rows": (jj + ctx.j0).astype(np.int32), "columns": (ii + ctx.i0).astype(np.int32),
            "values": ctx.h_style[jj, ii].astype(np.float32), "parts": ctx.canyon_part[jj, ii].astype(np.int8), "soft": soft}, ctx.canyon_report
