"""A hold is the spans its taker stands on (FEAT.271 plot, FIX.793 T4; Fable's houses review, 2026-12-02).

A frame's icon (an instance's house, farm, outpost: side_miniature `mini_framed`) and a gem in its socket (surface.json `sockets`) stand
on the land as a model, with no sides of their own there. The side pass held their lines whole and laid nothing, and a 0.65 house in the
middle of its plot left most of each line open: the user, 2026-12-01 (MAPEDIT.1326, 112685): "the small houses do not cover the sides as
good as we need it. Add fences or somethng?"; 2026-12-02: "may be add a side where it is to little of the model blocking the path".

The rule, one for every taker of this kind:
  boxes_of()   the takers' boxes on the land, in the side pass's world units: each laid building front (mouth_seats.json `buildings`,
               bake/building_fronts.py: its front on its room's side line, `along` off the side's middle, `width` across, `depth` beyond
               the line, or inside its room for an `inside` row) and what each drawn gem stands (gem_boxes(): its model's rectangle, its
               ring's runs, its parts; never the socket's rectangle of a gem built from parts).
  spans_on()   the spans (u0, u1) of a side's line a taker stands on: the projection of each box whose wall stands within ACROSS of
               the line (side_checks.ACROSS: how far off its line a closing piece may stand), merged.
  covers()     side_checks.holds_cover(): no open stretch over GAP_MOST outside the spans. Such a line is held whole for its taker; any
               other is laid by the side pass as its course with nothing inside the spans (side_small.off_spans()), the spans counting as
               closed for the gap rule (`wall_extra`).
  yard()       the course of such a line: a built line of the side's own family (yard_kind(): its fence, hedge or wall; a wood's hedge, a
               rock's or a bank's drystone wall), end to end, no loose stretch of another kind in it. Bramble, boulders and a hillside's
               bushes beside a house read as land one walks through; the Coordinator's reading of the landed pictures, 2026-12-02: 1327
               "two short fence pieces with the line passable on both sides", 1322 "scattered bushes and a tree". The user: "it will take
               enough to make it visibly obvious that you cannot pass there".
The box a front's model is drawn in is the row's own (bake/building_fronts.py fit_models(): the model's fit, decided before the land is
laid), so the spans are where the house stands, never the larger box it was fitted in.
"""
from __future__ import annotations

import json
import math
import os

from bake import side_checks as chk
from bake.shared import grid

CELL = grid.CELL_UNITS      # bake/shared/grid.py: world units across a cell
HALF = CELL / 2.0           # side_pieces.PLAN_SHIFT: a lattice corner c stands at c * CELL - HALF
BACK_IN = 0.25              # building_fronts.BACK_IN: an inside front's back stands this far short of its side line
NORMAL = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
ICON = "icon"               # the held reason of a line a frame's icon covers whole (side_pieces.run())
YARD_KINDS = ("fence", "field_fence", "hedgerow", "drystone_wall", "broken_wall", "ruined_wall")   # built lines: one barrier end to end
YARD_OF = {"wood": "hedgerow", "rock": "drystone_wall", "bank": "drystone_wall", "front": "drystone_wall"}   # family -> its yard's line
KEEP_FAMILIES = ("water",)  # a shore, a reed bed, a stream's bed: the water closes the plot as it is


def front_box(rect, side, along, width, depth, inside=False):
    """(west, south, east, north) world units of a building front's model box: its front on side `side` of room rectangle `rect` (lattice
    cells, side_small.rect_cells()), `along` units off the side's middle, `width` across, `depth` beyond the line (inside the room, its back
    BACK_IN short of the line, for an `inside` row). Pure."""
    w, s, e, n = (v * CELL - HALF for v in rect)
    nx, ny = NORMAL[side]
    cx, cy = (w + e) / 2.0, (s + n) / 2.0
    line = (e if nx > 0 else w) if nx else (n if ny > 0 else s)
    out0, out1 = (-BACK_IN - depth, -BACK_IN) if inside else (0.0, depth)
    if nx:
        x0, x1 = sorted((line + nx * out0, line + nx * out1))
        return (x0, cy + along - width / 2.0, x1, cy + along + width / 2.0)
    y0, y1 = sorted((line + ny * out0, line + ny * out1))
    return (cx + along - width / 2.0, y0, cx + along + width / 2.0, y1)


def turned(points, degrees, about=(0.0, 0.0), scale=1.0):
    """`points` [(x, y)] scaled by `scale` and turned `degrees` counter clockwise about the origin, then moved to `about`. Pure."""
    a = math.radians(float(degrees or 0.0))
    ca, sa = math.cos(a) * scale, math.sin(a) * scale
    return [(about[0] + x * ca - y * sa, about[1] + x * sa + y * ca) for x, y in points]


def rect_points(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def gem_corners(row, points):
    """`points` [(x, y)] of a gem's own frame (east, north units from its middle at turn 0, its front north) in the world, as the game
    stands the gem (GemStand.spot()): at socket row `row`'s `scale`, turned its `turn` degrees counter clockwise about its `centre`
    (cells). Pure."""
    return turned(points, row.get("turn"), (float(row["centre"][0]) * CELL, float(row["centre"][1]) * CELL), float(row.get("scale") or 1.0))


def part_corners(part, record):
    """The corners, in the gem's frame, of hand part `part` ({piece, at, turn, scale}) with its piece's `record` (imported_pieces.json:
    `width` east and `depth` north at turn 0): its footprint at its `scale`, turned its `turn` about its `at` (GemStand.part_spot()). Pure."""
    k = float(part.get("scale") or 1.0)
    w, d = float(record.get("width", 0.0)) * k / 2.0, float(record.get("depth", record.get("width", 0.0))) * k / 2.0
    return turned(rect_points(-w, -d, w, d), part.get("turn"), (float(part["at"][0]), float(part["at"][1])))


def ring_runs(half, inset, opened):
    """The runs [(x0, y0, x1, y1)] of a ring round a gem's footprint of half extents `half`, in the gem's frame: each side's line `inset`
    in from the edge, less its `opened` stretches ([side, from, to], units along the side from its middle: a hedge ring's `open`). Pure."""
    from bake.sockets import curtain_walls as cw
    hx, hy = half[0] - inset, half[1] - inset
    out = []
    for side in cw.SIDES:
        along, across = (hx, hy) if side in ("north", "south") else (hy, hx)
        across = across if side in ("north", "east") else -across
        gaps = [(float(lo), float(hi)) for s, lo, hi in opened or () if s == side]
        for lo, hi in cw._free(-along, along, gaps):
            out.append((lo, across, hi, across) if side in ("north", "south") else (across, lo, across, hi))
    return out


def gem_boxes(row, records):
    """[(corners, taker)] of what drawn socket row `row` (surface.json `sockets`) stands on the land, each the four world corners of a
    rectangle (gem_corners()); `records` the pieces' sizes (gem_layout.pieces()). Three things close a line beside a gem, and only they:
      its model     a row with a `piece`: the model's own rectangle (`size`, its gem block's measure);
      its ring      a row with an `enclosure` (a palisade, a hedge): the ring's runs on its footprint's edge (ring_runs());
      its parts     each part (`parts` and `plug`: the hand's pieces and the curtain's wall runs, bake/sockets/curtain_walls.py) that stands
                    CLOSE_H or taller as drawn: its own footprint (part_corners()).
    A gem built from parts with no ring is NOT its socket's rectangle: that is the room its parts were laid in, and a face no part stands
    on is open land (the user's row for the ruins west of Fornost: "the south side are open"; the bake held ten units of 116659's north
    side for that face and laid nothing, MAPEDIT.1322: "the exit to the north still looks completelly open"). Pure."""
    name, k = str(row.get("id", "gem")), float(row.get("scale") or 1.0)
    size = row.get("size") or (0.0, 0.0)
    half = (float(size[0]) / 2.0, float(size[1]) / 2.0)
    shapes = []
    if isinstance(row.get("piece"), str) and row["piece"]:
        shapes.append(rect_points(-half[0], -half[1], half[0], half[1]))
    ring = row.get("enclosure")
    if isinstance(ring, dict):
        shapes.extend(rect_points(*run) for run in ring_runs(half, float(ring.get("inset", 0.0)), ring.get("open")))
    for part in list(row.get("parts") or ()) + list(row.get("plug") or ()):
        record = records.get(part.get("piece")) if isinstance(part, dict) else None
        if not record or not part.get("at"):
            continue
        if float(record.get("height", 0.0)) * float(part.get("scale") or 1.0) * k >= chk.CLOSE_H:
            shapes.append(part_corners(part, record))
    return [(gem_corners(row, shape), name) for shape in shapes]


def boxes_of(world_dir, rooms):
    """[(box, taker)] of every laid building front and drawn gem of the bake folder `world_dir` (mouth_seats.json, surface.json), `rooms` the
    side pass's world rooms (a front's room rectangle). A front the game stands no model at (`unlaid`, `no_ground`, `with` another) is none;
    a gem gives what it stands (gem_boxes())."""
    from bake import side_small as sm
    out = []
    path = os.path.join(world_dir, "mouth_seats.json")
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            rows = json.load(handle).get("buildings") or {}
        for key, row in rows.items():
            room, _, side = key.rpartition(":")
            if room not in rooms or side not in NORMAL or row.get("unlaid") or row.get("no_ground") or row.get("with"):
                continue
            box = front_box(sm.rect_cells(rooms[room]), side, float(row.get("along", 0.0)), float(row.get("width", 0.0)),
                            float(row.get("depth", 0.0)), bool(row.get("inside")))
            out.append((box, "front " + key))
    path = os.path.join(world_dir, "surface.json")
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            sockets = ((json.load(handle).get("sockets") or {}).get("list")) or ()
        from bake.sockets import gem_layout
        for row in sockets:
            if row.get("drawn") and row.get("centre") and row.get("size"):
                out.extend(gem_boxes(row, gem_layout.pieces()))
    return out


def corners_of(box):
    """The corners [(x, y)] of a taker's box: (west, south, east, north), or its corners as they are (a turned rectangle). Pure."""
    if len(box) == 4 and not isinstance(box[0], (tuple, list)):
        w, s, e, n = box
        return [(w, s), (e, s), (e, n), (w, n)]
    return list(box)


def spans_on(g, boxes, across=chk.ACROSS):
    """The merged spans (u0, u1) of side Geo `g`'s line (0..g.L) its takers' `boxes` ([(box, taker)], a box as corners_of() reads it) stand
    on: each box whose nearest wall along the line stands within `across` of it (or that the line runs through), projected onto the line.
    Pure."""
    spans = []
    for box, _taker in boxes:
        uv = [g.uv(x, y) for x, y in corners_of(box)]
        us, vs = [p[0] for p in uv], [p[1] for p in uv]
        off = 0.0 if min(vs) <= 0.0 <= max(vs) else min(abs(min(vs)), abs(max(vs)))
        u0, u1 = max(min(us), 0.0), min(max(us), g.L)
        if off <= across and u1 > u0:
            spans.append((u0, u1))
    return merged(spans)


def merged(spans):
    """`spans` (u0, u1) sorted and joined where they meet. Pure."""
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1]:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def yard_kind(rec):
    """The built line that closes the rest of a plot's side (yard()): the side's own blocker where it is one (YARD_KINDS), else its
    family's (YARD_OF), a drystone wall for any other. Pure."""
    if rec.get("blocker") in YARD_KINDS:
        return rec["blocker"]
    return YARD_OF.get(rec.get("family"), "drystone_wall")


def yard(rec):
    """Composed side record `rec` as the course of a plot's line: its yard_kind() end to end, no secondary stretches (a reed bed, a scatter
    of rocks or bushes inside the line). A water side keeps its record (KEEP_FAMILIES). Pure."""
    if rec.get("family") in KEEP_FAMILIES:
        return rec
    return dict(rec, blocker=yard_kind(rec), secondary=[], yard=True)
