"""The crests and the pass tops in the planes stage (FEAT.227 Ridges B; storage-notes canyons/canyon-design-2026-11-12.md section Ridges;
Fable R4, R6, R7, R10; the user: "sharp mountain ridges ... these breaking points, or vantage points, are missing in our terrain").

A crest (tools/land_crest.py: one per hill body whose rooms say a crest) is drawn across its line, the members' centres joined in the
line's order. At o units off the line (bake/planes/abrupt_face.py sweep(), the canyons' cross-section with the rim under the strip):
  - the strip for o <= the walk tube and the room's half (BED: a knife ridge only the path, a plain ridge 4 units more, a broad one 6),
    at the members' floors along the line: a walk along a crest is its strip, walkable as the path is wide;
  - on a side the room's words say falls (its `sides` letter "face") the face from the strip down to the rim at the room's angle (WALL:
    sheer 84, knife or narrow 74, broad 52, a plain ridge a hill's 78; abrupt_face.angle("ridge")), then the lip (LIP), the rim the land
    of the room across at its edge where one stands there, else the lowest land on that side of the member's cell: a side whose rim is
    not RIM_UNDER under the strip is no face (a one-sided rim, R4);
  - nothing is raised: every value is at most the land there (ctx.B), so a crest only carves its own body's flanks.
A member's stand is narrowed to its strip on its face sides (a knife ridge is a path, not a room-wide floor; canyon_planes._take()).
Where the room across a face names a cliff toward the crest (its words' face on that side CLIFF_WORDS or steeper: "a steep escarpment
rears up to the north"), the drop happens at the side: the strip runs on to the face's top and the face's foot stands on the side's
natural face line (bake/land/face_line.py) folded into the crest's cell, SIDE_FOOT_IN to SIDE_FOOT_IN + 2 SIDE_SHARE WANDER units in, never
on the cell line itself (the user's rule, nothing natural on a cell line: the join's wander_off() cannot move a held face; --verify's
straight faces; every other crest face ends short of that line too, its strip narrowed, then its face steepened), so the side reads a cliff (bake/side_plan/closed_sides.py measures the land across the line); words over area over maps.
A pass top (land_crest saddles, R6/R10) seats one crest crossing at its `crossing` room: a stub from the room's middle toward each side
the top's words say the land rises (`up`), its top from the road's floor up to the land a cell on, its other sides faces where the land
is lower; the road's own stand is never narrowed (the crossing is the road's notch). A pass top is a notch in one ridge: where its words
put the land up on all four sides, the stubs keep to the axis whose land a cell on rises most over the road (one_ridge()), the other axis
the road's way down; four stubs ringed the stand (bake/land/pits.py's ringed stand, 8442 by 22 units). The Redhorn: top 15266 a shelf, crossing 15270
under the horn's SE arete (bake/land/horns.py lays the arete).

The held points join the canyons' (canyon_planes.canyon_step() starts from them, the lower of the two wins where both hold: R7, a gorge
cuts a crest), settle() keeps a walk along a crest as strip and cuts a notch where a walk leaves one, and the join holds them
(abrupt_face.Guard). The step runs just before canyon_step (the brief: the crest code before the canyon code).

    crest_step(ctx)        # after face_bands_step(): ctx.crest_part, ctx.crest_v, ctx.crest_report
    bodies(pc)             # {room id: ("c", n) | ("s", n)}: the crests' and the pass tops' rooms, for settle()
"""
from __future__ import annotations

import numpy as np

from bake.planes import abrupt_face
from bake.land import face_line
from bake.inputs import rect_points
from bake.shared import vocab
from bake.planes.canyon_planes import STEP, _edge_floor, _floor, _letter, _nearest, _place, _take
from bake.shared.grid import FINE, east_cells, north_cells

TUBE_HALF = 3.0             # units: a walk's tube either side of its line (canyon_planes._tube(): a point and one round it)
RIM_UNDER = 3.0            # units a side's rim stands under the strip before it is a face (R4: "lower than crest - 3")
STUB = 0.9                  # cells a pass top's crossing crest reaches from the room's middle toward the higher land
CLIFF_WORDS = 75.0          # degrees: the room across names a cliff on its side toward the crest (side_angle.letter(): C from 75)
OPPOSITE = vocab.opposite(4, as_letters=True)    # directions.json, no copy here
SIDE_FOOT_IN = 1.5          # units: the least a cliff's foot stands in from the side line (the points either side of it lie 1 unit off)
SIDE_SHARE = 0.6            # of face_line's meander the foot follows, folded into the cell (face_line.SHARES): 1.5 to 5.7 units in


def cliff_across(ctx, j, letter):
    """The room `j` across a crest's face names a cliff on its side `letter` (toward the crest): its words' face angle there."""
    said = (getattr(ctx, "words", None) or {}).get(j)
    return bool(said) and max(said[0].get(letter, 0.0), said[0].get("*", 0.0)) >= CLIFF_WORDS



def cliff_foot(px, py, letter):
    """Units in from a crest cell's side `letter` its cliff's foot stands at points (px, py) (cells): the side's natural face line
    (face_line.toward() at SIDE_SHARE), its bays out of the cell folded in, SIDE_FOOT_IN at the least: never on the cell line."""
    return SIDE_FOOT_IN + SIDE_SHARE * face_line.WANDER - face_line.toward(np.asarray(px) * 16.0, np.asarray(py) * 16.0, letter, SIDE_SHARE)


def _land_at(ctx, sx, sy):
    """ctx.B at places (cells), clipped to the window."""
    jn = np.clip(np.rint((ctx.box["north"] + 0.5 - np.asarray(sy)) * FINE - 0.5 - ctx.j0).astype(np.int64), 0, ctx.H - 1)
    ie = np.clip(np.rint((np.asarray(sx) - ctx.box["west"] + 0.5) * FINE - 0.5 - ctx.i0).astype(np.int64), 0, ctx.W - 1)
    return ctx.B[jn, ie]


def one_ridge(ctx, up, x, y, floor):
    """A pass top's `up` sides on one ridge: all four up (no way down) keeps the axis (n-s or e-w) whose land a STUB on rises most over
    the road's floor `floor`; fewer are kept as they are."""
    if len(set(up) & set(STEP)) < 4:
        return list(up)
    rise = {lt: max(float(_land_at(ctx, x + STUB * STEP[lt][0], y + STUB * STEP[lt][1])) - floor, 0.0) for lt in STEP}
    axis = max((("n", "s"), ("e", "w")), key=lambda ax: (rise[ax[0]] + rise[ax[1]], ax == ("n", "s")))
    return [lt for lt in up if lt in axis]


def bodies(pc):
    """{room id: ("c", n) for a crest's line room, ("s", n) for a pass top's crossing}: settle() keeps a walk inside one as strip."""
    out = {}
    for n, crest in enumerate(getattr(pc, "crests", None) or ()):
        for i in crest.get("line") or ():
            out[str(i)] = ("c", n)
    for n, saddle in enumerate(getattr(pc, "saddles", None) or ()):
        out[str(saddle["crossing"])] = ("s", n)
    return out


def _cells_mask(ctx, cells):
    sel = np.zeros((ctx.H, ctx.W), bool)
    for cx, cy in cells:
        sel |= (ctx.cellx == cx) & (ctx.celly == cy)
    return sel


def _lay(ctx, known, segs, rows, cells, part, value, mine, top_of):
    """One crest's profile on the window: `known` {room: place}, `segs` [(pa, pb, a, b)], `rows` {room: land_crest row}, `cells` the
    cells it may lay on, `mine` the rooms whose stands it narrows, `top_of(member, sx, sy, t, a, b)` the strip's height. Returns
    (held points, face sides, face sides at the side line) laid."""
    ex_all = east_cells(ctx.box, np.arange(ctx.i0, ctx.i1))
    ny_all = north_cells(ctx.box, np.arange(ctx.j0, ctx.j1))
    jj, ii = np.nonzero(_cells_mask(ctx, cells))
    if not len(jj) or not segs:
        return 0, 0, 0
    px, py = ex_all[ii], ny_all[jj]
    across = [j for j in ctx.planes if j not in known and j in ctx.rooms]     # the rooms a face may look across to (rect_points.beside())
    # The drawn layout: a member's cells may hold other rooms' rectangles (narrow rooms squeezed into one cell, a member set off the
    # grid); the crest lays nothing inside them, so its faces stand on its own rectangle and the free land, never dug beside another
    # room's floor inside that room's own walls (route A, 2026-11-29: knife faces 22-31 units deep beside the squeezed strips' floors).
    keep = np.ones(len(jj), bool)
    for j in across:
        rect = rect_points.ctx_rect(ctx, j)
        if rect is not None:
            keep &= ~rect_points.inside(ctx, j, None, px, py)
    jj, ii, px, py = jj[keep], ii[keep], px[keep], py[keep]
    if not len(jj):
        return 0, 0, 0
    o, t, k = _nearest(px, py, segs)
    a = np.array([s_[2] for s_ in segs], object)[k]
    b = np.array([s_[3] for s_ in segs], object)[k]
    ax, ay = np.array([s_[0][0] for s_ in segs])[k], np.array([s_[0][1] for s_ in segs])[k]
    sx = ax + t * (np.array([s_[1][0] for s_ in segs])[k] - ax)
    sy = ay + t * (np.array([s_[1][1] for s_ in segs])[k] - ay)
    member = np.where(t < 0.5, a, b)
    land = ctx.B[jj, ii].astype(np.float64)
    top = top_of(sx, sy, t, a, b)                # (the strip at the walk's grade: the members' floors)
    letter = _letter(px - sx, py - sy)
    half = np.full(len(jj), TUBE_HALF)
    ang = np.zeros(len(jj))
    rim = top.copy()
    walled = np.zeros(len(jj), bool)
    to_line = np.full(len(jj), np.inf)          # units from a point in to its face's side line (the cell line)
    to_side = np.full(len(jj), np.inf)          # ... to a cliff's foot line (cliff_foot(): the side's face line folded in)
    cliff = np.zeros(len(jj), bool)             # ... where the room across names a cliff
    gentle = np.zeros(len(jj), bool)              # ... on a side whose words say a gentle slope
    faces = at_line = 0
    for i, (x, y) in known.items():
        row = rows.get(i) or {}
        mi = member == i
        half[mi] += float(row.get("half") or 0.0)
        ang[mi] = abrupt_face.angle("ridge", row.get("angle") or abrupt_face.ANGLE_EARTH, "the crest's words")[0]
        for lt, kind in (row.get("sides") or {}).items():
            m = mi & (letter == lt)
            if kind == "gentle":
                gentle |= m
            if kind != "face" or not m.any():
                continue
            dx, dy = STEP[lt]
            j = rect_points.beside(ctx, i, lt, (x, y), across)
            if j is not None and (getattr(ctx, "klass", None) or {}).get(j) == "water":
                continue        # water bounds itself: no face down to a river's or a lake's floor (its bed, under the water's sheet)
            rim[m] = float(np.min(_edge_floor(ctx, j, px[m], py[m]))) if j is not None else float(land[m].min())
            walled[m] = True
            faces += 1
            own = m & rect_points.inside(ctx, i, (x, y), px, py)    # its own rectangle, not its rounded cell (a member set off the grid)
            line = rect_points.side_line(ctx, i, lt, (x, y))
            to_line[own] = ((line - px[own]) * dx + (line - py[own]) * dy) * 16.0
            to_side[own] = to_line[own] - cliff_foot(px[own], py[own], lt)
            if j is not None and cliff_across(ctx, j, OPPOSITE[lt]):
                cliff[own] = True
                at_line += bool(own.any())
    walled &= rim < top - RIM_UNDER
    # a side whose words say a gentle slope (land_crest `gentle`): the strip keeps to the walk's tube there, so the land falls off the
    # crest over the rest of the cell and never stands as a step on the side line
    half = np.where(gentle, np.minimum(half, TUBE_HALF), half)
    drop = np.abs(top - np.minimum(rim, top))
    width = np.maximum(drop / np.tan(np.radians(np.where(ang > 0.0, ang, 90.0))), 0.25)
    at_side = walled & np.isfinite(to_line)
    # a knife's foot SIDE_FOOT_IN short of the side line at the most, never on the cell line (the cell mask would cut a face running past
    # it there: a wide strip, half 4 at 20297, put the foot 7.8 units out, on the line): its strip narrows (never under the walk's tube),
    # then its face steepens to end there
    room = o + to_line - SIDE_FOOT_IN            # units from the crest's line out to where its foot may stand, along the point's bearing
    knife = at_side & ~cliff
    half = np.where(knife, np.maximum(np.minimum(half, room - width), np.minimum(half, TUBE_HALF)), half)
    ang = np.where(knife & (half + width > room), np.degrees(np.arctan2(drop, np.maximum(room - half, 0.25))), ang)
    # a cliff the room across names: the face's foot on the foot line (to_side 0), its top a face's width in, the strip on to it or
    # narrowed back to it (a wide strip, half 4 at 20297/20298 under the escarpment's words, ran past the foot line to a unit off the
    # cell line), never inside the walk's tube
    o = np.where(at_side & cliff & (o > np.minimum(half, TUBE_HALF)), half + width - to_side, o)
    v, p = abrupt_face.sweep(o, top, np.minimum(rim, top), half, ang)
    v = np.where(p == abrupt_face.BED, v, np.minimum(v, land))      # (never raised off the path: a crest carves its own flanks)
    p = np.where((p == abrupt_face.BED) | (walled & ((p == abrupt_face.WALL) | (p == abrupt_face.LIP))), p, abrupt_face.FREE)
    before = int((part > abrupt_face.FREE).sum())
    _take(ctx, jj, ii, v, p.astype(np.int8), walled, mine, part, value, np.zeros((ctx.H, ctx.W), bool))
    return int((part > abrupt_face.FREE).sum()) - before, faces, at_line


def crest_step(ctx):
    """The crests' and the pass tops' held profile on the window (see the module text): ctx.crest_part (abrupt_face parts), ctx.crest_v,
    ctx.crest_report {crests, rooms, faces, cliff_sides, saddles, held}."""
    part = np.zeros((ctx.H, ctx.W), np.int8)
    value = np.zeros((ctx.H, ctx.W))
    rep = {"crests": 0, "rooms": 0, "faces": 0, "cliff_sides": 0, "saddles": 0, "held": 0}
    win = set(ctx.planes)
    for crest in getattr(ctx.pc, "crests", None) or ():
        line = [str(i) for i in crest.get("line") or ()]
        known = {i: _place(ctx, i) for i in line if i in win and _place(ctx, i) is not None}
        if not known:
            continue
        order = [i for i in line if i in known]
        segs = [(known[x], known[y], x, y) for x, y in zip(order, order[1:])
                if max(abs(known[x][0] - known[y][0]), abs(known[x][1] - known[y][1])) <= 1.5] or [(known[order[0]], known[order[0]], order[0], order[0])]
        cells = rect_points.cells_of(ctx, known)

        def top_of(sx, sy, t, a, b):
            out = np.zeros(len(sx))
            for i in known:
                for ends, share in ((a, 1.0 - t), (b, t)):
                    m = ends == i
                    out[m] += share[m] * _floor(ctx, i, sx[m], sy[m])
            return out
        held, faces, at_line = _lay(ctx, known, segs, {str(k): v for k, v in (crest.get("rooms") or {}).items()}, cells, part, value, known, top_of)
        rep["crests"] += 1
        rep["rooms"] += len(known)
        rep["faces"] += faces
        rep["cliff_sides"] += at_line
        rep["held"] += held
    for saddle in getattr(ctx.pc, "saddles", None) or ():
        c = str(saddle["crossing"])
        at = _place(ctx, c) if c in win else None
        up = [lt for lt in saddle.get("up") or () if lt in STEP]
        if at is None or not up:
            continue
        x, y = at
        floor = float(ctx.planes[c][0])
        up = one_ridge(ctx, up, x, y, floor)
        segs = [((x, y), (x + STUB * STEP[lt][0], y + STUB * STEP[lt][1]), c, c) for lt in up]
        cells = rect_points.cells_of(ctx, {c: at})
        cells |= {(cx + STEP[lt][0], cy + STEP[lt][1]) for cx, cy in set(cells) for lt in up}

        def stub_top(sx, sy, t, a, b, floor=floor):
            return np.maximum(floor, _land_at(ctx, sx, sy))      # (the crest climbs from the road's floor with the land along it; capped by it)
        rows = {c: {"half": 0.0, "angle": None, "sides": {lt: "face" for lt in STEP if lt not in up}}}
        held, _faces, _at_line = _lay(ctx, {c: at}, segs, rows, cells, part, value, {}, stub_top)
        rep["saddles"] += 1
        rep["held"] += held
    ctx.crest_part, ctx.crest_v, ctx.crest_report = part, value, rep
