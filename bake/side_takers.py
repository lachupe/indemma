"""A hold is the spans its taker stands on (FEAT.271 plot, FIX.793 T4; Fable's houses review, 2026-12-02).

A frame's icon (an instance's house, farm, outpost: side_miniature `mini_framed`) and a gem in its socket (surface.json `sockets`) stand
on the land as a model, with no sides of their own there. The side pass held their lines whole and laid nothing, and a 0.65 house in the
middle of its plot left most of each line open: the user, 2026-12-01 (MAPEDIT.1326, 112685): "the small houses do not cover the sides as
good as we need it. Add fences or somethng?"; 2026-12-02: "may be add a side where it is to little of the model blocking the path".

The rule, one for every taker of this kind:
  boxes_of()   the takers' boxes on the land, in the side pass's world units: each laid building front (mouth_seats.json `buildings`,
               bake/building_fronts.py: its front on its room's side line, `along` off the side's middle, `width` across, `depth` beyond
               the line, or inside its room for an `inside` row) and each drawn gem (its socket's `centre`, `size`, `turn`).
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

from bake import grid, side_checks as chk

CELL = grid.CELL_UNITS      # bake/grid.py: world units across a cell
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


def gem_box(centre, size, turn):
    """(west, south, east, north) world units of a gem's socket: `size` (x, y units) about `centre` (cells), turned `turn` degrees: the box
    round its turned rectangle. Pure."""
    a = math.radians(float(turn or 0.0))
    hx, hy = float(size[0]) / 2.0, float(size[1]) / 2.0
    rx, ry = abs(math.cos(a)) * hx + abs(math.sin(a)) * hy, abs(math.sin(a)) * hx + abs(math.cos(a)) * hy
    cx, cy = float(centre[0]) * CELL, float(centre[1]) * CELL
    return (cx - rx, cy - ry, cx + rx, cy + ry)


def boxes_of(world_dir, rooms):
    """[(box, taker)] of every laid building front and drawn gem of the bake folder `world_dir` (mouth_seats.json, surface.json), `rooms` the
    side pass's world rooms (a front's room rectangle). A front the game stands no model at (`unlaid`, `no_ground`, `with` another) is none."""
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
        for row in sockets:
            if row.get("drawn") and row.get("centre") and row.get("size"):
                out.append((gem_box(row["centre"], row["size"], row.get("turn")), str(row.get("id", "gem"))))
    return out


def spans_on(g, boxes, across=chk.ACROSS):
    """The merged spans (u0, u1) of side Geo `g`'s line (0..g.L) its takers' `boxes` ([(box, taker)]) stand on: each box whose nearest wall
    along the line stands within `across` of it (or that the line runs through), projected onto the line. Pure."""
    spans = []
    for (w, s, e, n), _taker in boxes:
        uv = [g.uv(x, y) for x, y in ((w, s), (e, s), (e, n), (w, n))]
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
