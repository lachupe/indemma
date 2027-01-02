"""One distance field a storey: negative in the cave's hollow, positive in the rock, in plan units (a room is 16).

  rooms    a rounded rectangle (or a circle) each, from the room's real rectangle: a chamber wide, a passage narrow
  finish   one dial a room: natural rock wanders and melts, rough-dug rock runs nearly straight, a finished room is square and clean.
           It blends by distance, so a natural cave tightens into a dug tunnel
  ways     along each walking line: a round tube in natural rock, a straight box in dug rock
  stairs   a way whose anchor stays (way_records.shell_spots() `stays`: a front stair) never moves: the hollow opens round where it stands (kept_seats())
  blocks   four rooms joined all round are one cave: their middle is hollow, no rock island
  wander   the plan is read through the land's natural face line (bake/land/face_line.py) and a finer noise. It fades to nothing on the
           walking lines, so a way can never be bent into the rock
  reach    a vast place runs on past its rooms into free rock, round every room not of it: seen, never walked
  ribs     touching rooms with no exit keep a rock rib: the last word over the hollow
  built    the shell stays out of a room whose builder's kit stays, but for the way into it, where that room stands at the cave's height:
           where a cave room beside it passes wholly over or under it (passes()), the part of its footprint nearer that room than any
           cave room at its height is the cave's (built_beside()), and the rock there stays under its floor (mesh.roof_limit())
  worked   a room of worked stone keeps its whole rectangle less its walls, straight and square (worked.py), whatever its neighbours' rock does
  ends     where a way leaves the shell its wall never stands across it: into a built room beside it the wall is left out along their
           shared side (openings()), and a way out's flat end stands upright (way_ends()). The built room draws no side there (the way's
           edge is the shell's gap), so the shell closes its rock along the rest of that side itself: the wall's cut ends stand upright on
           the side, and a flat face of the rock (a jamb, mesh.jambs()) stands over the whole side up to the built room's ceiling, cut only
           by the way's hollow. A room under the open sky is no built room: the rock ends there on its own wandering edge, and a way into it
           is a round mouth through that edge (stub(), rooms.end_of())"""
from __future__ import annotations

import functools
import copy
from dataclasses import dataclass
from hashlib import blake2b
from itertools import pairwise
from types import SimpleNamespace

import numpy as np

from bake.land import face_line
from bake.cave_shell import chasms, isles, joins, openings as holes_through, outline, pits, shaft_edge
from bake.cave_shell import rooms as R
from bake.cave_shell.rooms import CELL
from bake.cave_shell import trunk_hollow, worked, worked_doors
from bake.cave_shell.space import PLAN_MOST, WALK_CLEAR
from bake.cave_shell.ways import SEAT_CLEAR
from bake.side_pieces.shell_rock import EDGE_OUT, MASSIF_GROW
from bake.shared.meet import MEET_WITHIN
from bake.shared.noise import value_noise

STEP = 0.5



COLUMN_SIZE = 1.5
HEX_NORMALS = np.array([[np.cos(a), np.sin(a)] for a in np.radians([0.0, 60.0, 120.0])])


def column_ribs(px, py, size=COLUMN_SIZE):
    """-0.5..0.5 at plan points: how far a point stands toward the middle of its hexagonal column (0.5) from the seams (-0.5), in the hex
    metric (the largest of three projections), so that a wall of equal offset runs in flat faces meeting at edges, column by column."""
    a1 = np.array([2.0 * size, 0.0])
    a2 = np.array([size, np.sqrt(3.0) * size])
    det = a1[0] * a2[1] - a1[1] * a2[0]
    u = (px * a2[1] - py * a2[0]) / det
    v = (py * a1[0] - px * a1[1]) / det
    best = np.full(np.shape(px), np.inf)
    for di in (0.0, 1.0):
        for dj in (0.0, 1.0):
            i, j = np.floor(u) + di, np.floor(v) + dj
            dx = px - (i * a1[0] + j * a2[0])
            dy = py - (i * a1[1] + j * a2[1])
            hexd = np.max(np.abs(dx[..., None] * HEX_NORMALS[:, 0] + dy[..., None] * HEX_NORMALS[:, 1]), axis=-1)
            best = np.minimum(best, hexd)
    return 0.5 - np.clip(best / size, 0.0, 1.0)

@dataclass(frozen=True)
class Finish:
    """A form of hollow (FINISHES): `wander` the share of face_line's wander, `fine` units of the finer noise, `corner` the share of the half
    width a corner is rounded by, `chamber` and `passage` the share of a room's half a chamber's or a passage's hollow takes, `jitter` the
    share of the natural offset and size change of a room, `melt` how far a way flares into a room, `soft` the share of the outline's
    smoothing it takes; `rise` how much its roof rises away from the walls and `lump` how big its lumps are (mesh.roof_field()), `column`
    how deep basalt's columns stand (column_ribs()), `notch` how deep water's lines are cut along its walls (mesh.water_lines()), `slab`
    how high its broken roof's slabs have fallen out (mesh.roof_field()), `block`
    how many units deep the flat faces of rock cut by tools are set back (blocks.cut())."""
    wander: float
    fine: float
    corner: float
    chamber: float
    passage: float
    jitter: float
    melt: float
    soft: float
    rise: float = 1.0
    lump: float = 1.0
    column: float = 0.0
    notch: float = 0.0
    slab: float = 0.0
    block: float = 0.0


FINISHES = {"natural": Finish(0.55, 1.10, 0.80, 0.68, 0.44, 1.00, 2.0, 1.00),
            "rough": Finish(0.12, 0.25, 0.30, 0.62, 0.40, 0.25, 0.7, 0.35, block=0.6),
            "finished": Finish(0.03, 0.06, 0.12, 0.70, 0.40, 0.05, 0.3, 0.10, block=0.35),
            worked.FORM: Finish(0.0, 0.0, 0.0, 1.0, 0.40, 0.0, 0.01, 0.0, rise=0.0, lump=0.0),
            "burrow": Finish(0.30, 0.75, 0.55, 0.70, 0.46, 0.60, 1.6, 1.00, rise=0.2, lump=1.7),
            "tree": Finish(0.35, 0.40, 0.95, 0.66, 0.42, 0.50, 1.8, 1.00, rise=1.6, lump=0.35),
            "columnar": Finish(0.10, 0.12, 0.25, 0.66, 0.42, 0.30, 1.0, 0.15, rise=1.3, lump=0.3, column=0.7),
            "water-worn": Finish(0.70, 0.15, 0.95, 0.68, 0.48, 0.70, 2.4, 1.00, rise=0.8, lump=0.2, notch=0.45),
            "collapsed": Finish(0.60, 1.60, 0.30, 0.70, 0.42, 1.30, 1.4, 1.00, rise=0.9, lump=1.5, slab=0.9)}
ROUND_FORMS = ("natural", "burrow", "tree", "columnar", "water-worn", "collapsed")
WAY_CHAMBERS = 4.0              # radius of a way between two natural chambers
MELT_WIDE = 3.5
HALL_WAY = 6.0
HALL_POST = 2.0
HALL_IN = 0.5
HALL_ROCK = 1.5
BLOCK_RADIUS = 5.5              # the hollow at the middle of four rooms joined all round
RIB_HALF = 0.8                  # half a rock rib's thickness
MOUTH_IN = 1.0
MOUTH_ROOF = 4.0
WAY_ROOM_IN = 0.5      # units a room with a way up or down keeps its hollow in from its sides
CLEAR_FROM, CLEAR_TO = 0.8, 3.6  # units off a walking line: no wander at the first, the whole at the second
CUT_BLEND = 2.0                 # units in from a hidden way's patch's edges over which its cut eases out to the tiles' field (StoreyField)
STUB_PAST = 1.2                 # units a way out reaches past the room's side, ended flat (behind the frame or kit wall it meets)
MOUTH_REACH = MASSIF_GROW + EDGE_OUT
OPEN_CORNER = 2.0
PREPARED_REACH = 2.4            # units round the middle of a side bearing wall art over which the rock is dressed flat (a prepared face)
PREPARED_SPAN = 0.7             # the share of the side it runs along
VAST_KEEP = 2.5                 # units of rock a vast hollow keeps round a room not of its place
VAST_MELT = 4.0
VAST_WANDER, VAST_FINE = 7.0, 2.2  # units of the far outline's large and small bays
END_MARGIN = 8.0                # units a long room's hollow keeps of its cell's half at each end, times (1 - share)


def outline_row(x0, y0, x1, y1):
    """The numbers rounded_rect() reads of an axis rectangle (x0, y0, x1, y1): a sharp one."""
    return (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2, 0.01


def outline_rect(px, py, x0, y0, x1, y1):
    """The distance to an axis rectangle (x0, y0, x1, y1), negative inside: a sharp one."""
    return rounded_rect(px, py, *outline_row(x0, y0, x1, y1))


def smin(a, b, k):
    gap = b - a
    if (gap >= k).all():
        return b + (a - b)
    h = np.minimum(np.maximum(0.5 + 0.5 * gap / k, 0.0), 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def rounded_rect(px, py, cx, cy, hx, hy, corner):
    corner = min(corner, hx, hy)
    qx, qy = np.abs(px - cx) - (hx - corner), np.abs(py - cy) - (hy - corner)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - corner


def segment(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    t = np.clip(((px - ax) * vx + (py - ay) * vy) / max(vx * vx + vy * vy, 1e-9), 0.0, 1.0)
    return np.hypot(px - ax - t * vx, py - ay - t * vy)


BLOCK = 512
TABLE = 60000
FAR = 1e9


def in_blocks(read, px, py, *more):
    """`read`(x, y) at plan points of any shape, BLOCK of them at a time: `read` takes and gives rows of points, one or several, and each
    point's numbers are its own. Two-dimensional grids larger than BLOCK are read in compact squares of about sqrt(BLOCK) points and put back
    in the grid's order. `more` numbers a point, shaped as the points, go to `read` after x and y."""
    px, py = np.asarray(px, float), np.asarray(py, float)
    each = [np.ravel(row) for row in (px, py, *more)]
    order = None
    if px.ndim == 2 and px.size > BLOCK:
        side = max(1, int(np.sqrt(BLOCK)))
        r, c = np.indices(px.shape)
        cols = (px.shape[1] + side - 1) // side
        tile = (r // side).ravel() * cols + (c // side).ravel()
        order = np.argsort(tile, kind="stable")
        each = [row[order] for row in each]
        cuts = np.flatnonzero(np.diff(tile[order])) + 1
        bounds = [0, *cuts.tolist(), px.size]
        parts = [read(*[row[a:b] for row in each]) for a, b in pairwise(bounds)]
    else:
        parts = [read(*[row[lo:lo + BLOCK] for row in each]) for lo in range(0, max(px.size, 1), BLOCK)]
    out = parts[0] if len(parts) == 1 else np.concatenate(parts, axis=-1)
    if order is not None:
        back = np.empty_like(out)
        back[..., order] = out
        out = back
    return out.reshape(out.shape[:-1] + px.shape)


def block_of(x, y):
    """What a field keeps the numbers of a block of points by (StoreyField.read(), finishes())."""
    held = blake2b(x.tobytes(), digest_size=16)
    held.update(y.tobytes())
    return held.digest()


def columns(rows, width):
    """`rows` of `width` numbers as `width` columns, each to be read against a row of points."""
    held = np.asarray(rows, float).reshape(-1, width)
    return tuple(held[:, i, None] for i in range(width))


def segments(lines):
    """The table segment_rows() reads: the straight pieces `lines` [(x0, y0, x1, y1)]."""
    ax, ay, bx, by = columns(lines, 4)
    vx, vy = bx - ax, by - ay
    return ax, ay, vx, vy, np.maximum(vx * vx + vy * vy, 1e-9)


def segment_rows(table, x, y):
    """segment() of each piece of `table`, a row each."""
    ax, ay, vx, vy, size = table
    dx, dy = x - ax, y - ay
    t = np.minimum(np.maximum((dx * vx + dy * vy) / size, 0.0), 1.0)
    return np.hypot(dx - t * vx, dy - t * vy)


def inside_line(table, x, y):
    """The signed distance to the closed line of the pieces of `table` (segments()) at plan points: negative inside it."""
    ax, ay, vx, vy, _size = table
    crossed = ((ay > y) != (ay + vy > y)) & (x < ax + vx * (y - ay) / np.where(vy == 0.0, 1.0, vy))
    d = np.minimum.reduce(segment_rows(table, x, y), axis=0)
    return np.where(np.logical_xor.reduce(crossed, axis=0), -d, d)


def rects(rows):
    """The table rect_rows() reads: `rows` of rounded_rect()'s numbers."""
    held = []
    for cx, cy, hx, hy, corner in rows:
        corner = min(corner, hx, hy)
        held.append((cx, cy, hx - corner, hy - corner, corner))
    return columns(held, 5)


def rect_rows(table, x, y):
    """rounded_rect() of each rectangle of `table`, a row each."""
    cx, cy, hx, hy, corner = table
    qx, qy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - corner


def ring_rows(table, x, y):
    """The distance to each circle (x, y, radius) of `table`, a row each."""
    cx, cy, radius = table
    return np.hypot(x - cx, y - cy) - radius


CULL_MIN = 5000


def nearest(read, table, x, y):
    """The least of `read`'s rows over the shapes of `table`, TABLE numbers at a time; FAR where it has none. When rows times points is at
    least CULL_MIN, drops rows whose distance at the block's middle exceeds the least there plus twice the block's half diagonal and a margin,
    provided both the half diagonal and the least distance are finite."""
    n = len(table[0])
    if n > 1 and x.size > 1 and n * x.size >= CULL_MIN:
        x0, x1 = float(x.min()), float(x.max())
        y0, y1 = float(y.min()), float(y.max())
        half = 0.5 * float(np.hypot(x1 - x0, y1 - y0))
        if np.isfinite(half):
            d = read(table, np.array([0.5 * (x0 + x1)]), np.array([0.5 * (y0 + y1)]))[:, 0]
            least = float(d.min())
            if np.isfinite(least):
                margin = 1e-6 + 1e-12 * (abs(least) + half)
                keep = d <= least + 2.0 * half + margin
                if int(keep.sum()) < n:
                    table = tuple(column[keep] for column in table)
    out = np.full(x.shape, FAR)
    rows = max(1, TABLE // max(x.size, 1))
    for lo in range(0, len(table[0]), rows):
        out = np.minimum(out, np.minimum.reduce(read(tuple(column[lo:lo + rows] for column in table), x, y), axis=0))
    return out


def running(rows):
    """The sum of `rows` added one after the other: their order is part of the number. A row of one point is summed by its partial sums:
    numpy would add such a column in pairs."""
    if rows.shape[1] < 2:
        return np.add.accumulate(np.concatenate([np.zeros((1, rows.shape[1])), rows]), axis=0)[-1]
    return np.add.reduce(np.ascontiguousarray(rows), axis=0, initial=0.0)


def melted(d, rows, melts):
    """`d` with each of `rows` melted in, one after the other (smin()), each by its own of `melts`."""
    for row, melt in zip(rows, melts):
        d = smin(d, row, melt)
    return d


def melted_near(d, rows, melt):
    """melted() that leaves every point past `melt` of a row's shape exactly as it was: what is opened in one room never stirs another's rock."""
    for row in rows:
        d = np.where(row - d < melt, smin(d, row, melt), d)
    return d


def groups(owners):
    """(where each run of equal `owners` starts, whose it is): what lowest() folds rows by."""
    owners = np.asarray(owners, int)
    starts = np.flatnonzero(np.diff(owners, prepend=-1))
    return starts, owners[starts]


def lowest(out, rows, group):
    """`out`'s rows lowered to the least of the `rows` that are theirs (groups())."""
    starts, owners = group
    if len(starts):
        out[owners] = np.minimum(out[owners], np.minimum.reduceat(rows, starts, axis=0))
    return out


class Hollows:
    """Hollows of ways, a row each, from `rows` [(points, radius, square, end)]: a way's is the nearest of the straight pieces between its
    points, a tube, or in dug rock (`square`) a box with small corners where the piece runs along an axis; `end` ((x, y, dx, dy, past) or None)
    ends it flat `past` beyond (x, y) along (dx, dy)."""

    def __init__(self, rows):
        boxes, box_of, tubes, tube_of, radii = [], [], [], [], []
        for i, (points, radius, square, _end) in enumerate(rows):
            for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
                if square and (abs(ax - bx) < 1e-6 or abs(ay - by) < 1e-6):
                    boxes.append(((ax + bx) / 2, (ay + by) / 2, abs(ax - bx) / 2 + radius, abs(ay - by) / 2 + radius, radius * 0.3))
                    box_of.append(i)
                else:
                    tubes.append((ax, ay, bx, by))
                    tube_of.append(i)
                    radii.append(radius)
        self.count = len(rows)
        self.boxes, self.box_of = rects(boxes), groups(box_of)
        self.tubes, self.tube_of = segments(tubes), groups(tube_of)
        self.radii, = columns(radii, 1)
        self.ended = np.asarray([i for i, row in enumerate(rows) if row[3] is not None], int)
        self.ends = columns([row[3] for row in rows if row[3] is not None], 5)

    def __call__(self, x, y):
        out = np.full((self.count, x.size), FAR)
        if not self.count:
            return out
        lowest(out, rect_rows(self.boxes, x, y), self.box_of)
        lowest(out, segment_rows(self.tubes, x, y) - self.radii, self.tube_of)
        if len(self.ended):
            bx, by, dx, dy, past = self.ends
            out[self.ended] = np.maximum(out[self.ended], (x - bx) * dx + (y - by) * dy - past)
        return out


def blind_past(place, room, other, step):
    """How far beyond `room`'s side its way across `step` to `other` runs where it ends blind: STUB_PAST, or as
    much short of the side where a cave room lies right across it that the way does not lead to, or that has an exit of its own on that side
    to another room (Place.shut)."""
    if opens_across(place, room, other, step):
        return STUB_PAST
    at, wide = R.side_point(room, step), end_half(room)
    near = [r for r in place.on(room.storey) if r.id != room.id and lies_across(room, r, step)]
    return -STUB_PAST if any(meets_way(R.shared_side(room, r), at, wide) for r in near) else STUB_PAST


def way_past(place, room, other, step):
    """How far beyond `room`'s side its way across `step` to `other` runs (blind_past() where it ends blind)."""
    return blind_past(place, room, other, step) if R.end_of(place, room.id, other, step) == R.OUT_END else STUB_PAST


def opens_across(place, room, other, step):
    """Whether `room`'s way across `step` leads into the cave room `other` right across that side and is not shut (Place.shut)."""
    o = place.rooms.get(str(other))
    return o is not None and o.shell and o.storey == room.storey and lies_across(room, o, step) \
        and (room.id, (int(step[0]), int(step[1]))) not in place.shut


def lies_across(room, other, step):
    side = R.shared_side(room, other)
    return side is not None and R.step_to(room, side) == (int(step[0]), int(step[1]))


def meets_way(side, at, wide):
    return side[0] - wide < at[0] < side[2] + wide and side[1] - wide < at[1] < side[3] + wide


def stub_lines(room, direction, past=STUB_PAST):
    """The walking line of a way out of `room` as its straight pieces [(x0, y0, x1, y1)]: from its middle to where the way crosses its
    side (rooms.way_leg()), or WALK_CLEAR short of an end `past` that lies before the side."""
    points = R.way_leg(room, direction)
    if past < 0.0:
        (x, y), back = points[-1], past - WALK_CLEAR
        points = [*points[:-1], (x + direction[0] * back, y + direction[1] * back)]
    return [(*p, *q) for p, q in zip(points[:-1], points[1:], strict=True)]


def through(room, direction, past):
    """The points of a way out of `room` from its middle through its crossing to `past` units beyond its side, square to the side from
    the crossing on."""
    points = R.way_leg(room, direction)
    (ax, ay), (bx, by) = points[-2], points[-1]
    end = (bx + direction[0] * past, by + direction[1] * past)
    if abs((bx - ax) * direction[1] - (by - ay) * direction[0]) < 1e-6:
        return points[:-1] + [end]
    return points + [end]


def stub(room, direction, end=R.OUT_END, past=STUB_PAST):
    """The hollow of a way out of `room` (a row of Hollows): along its walking line, ended flat `past` beyond the room's side; toward an
    open room a round mouth MOUTH_REACH beyond it, through the rock's whole edge."""
    radius = room.way
    if end == R.OPEN_END:
        return through(room, direction, max(MOUTH_REACH - radius, 0.0)), radius, False, None
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    return through(room, direction, past + radius), radius, room.form not in ROUND_FORMS, (bx, by, dx, dy, past)


def mouth_line(room, direction):
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    return bx, by, bx + dx * MOUTH_REACH, by + dy * MOUTH_REACH


PASSAGE_PAST = 0.6     # units a side passage's hollow runs on past its foot and head, into the rooms' own


def passage_hollow(room, foot, head, span=(0.0, 1.0)):
    """The hollow (a row of Hollows) of a side passage (FIX.795 step 3) of `room` from `foot` to `head` ((x, y, h), plan units), the share
    `span` of it: a way's tube along it, in dug rock its box, PASSAGE_PAST longer at either end."""
    ax, ay, bx, by = passage_line(foot, head, span)
    dx, dy = bx - ax, by - ay
    n = max(float(np.hypot(dx, dy)), 1e-6)
    ux, uy = dx / n * PASSAGE_PAST, dy / n * PASSAGE_PAST
    return ([(ax - ux, ay - uy), (bx + ux, by + uy)], room.way,
            room.form not in ROUND_FORMS and (abs(dx) < 1e-6 or abs(dy) < 1e-6), None)


def path_hollow(ra, rb, path):
    """The hollow (a row of Hollows) of a hidden way along `path` [(x, y)] between rooms `ra` and `rb`: narrow, square in dug rock."""
    return path, level_radius(ra, rb), ra.form not in ROUND_FORMS and rb.form not in ROUND_FORMS, None


def passage_line(foot, head, span=(0.0, 1.0)):
    """(x0, y0, x1, y1): the stretch `span` (shares of the way from foot to head) of a side passage's line."""
    t0, t1 = span
    return (foot[0] + (head[0] - foot[0]) * t0, foot[1] + (head[1] - foot[1]) * t0,
            foot[0] + (head[0] - foot[0]) * t1, foot[1] + (head[1] - foot[1]) * t1)


def lip_side(r, foot, head):
    axis = int(abs(head[1] - foot[1]) > abs(head[0] - foot[0]))
    at, across = head[axis], r.centre[1 - axis]
    return axis, at, 1.0 if at > r.centre[axis] else -1.0, across - r.half[1 - axis], across + r.half[1 - axis]


def past_plane(plane, x, y):
    """Which plan points stand past `plane` (axis, at, sign), where a patch holds the rock as the tiles have it."""
    axis, at, sign = plane
    return (y if axis else x) * sign >= at * sign - HELD_EPS


def passage_ramp(px, py, foot, head, span=(0.0, 1.0)):
    """(height, units off the line) of a side passage's ramp at plan points: its foot's height to its head's along the line between them,
    held level past either end of its stretch `span`."""
    dx, dy = head[0] - foot[0], head[1] - foot[1]
    n2 = max(dx * dx + dy * dy, 1e-9)
    t = np.clip(((px - foot[0]) * dx + (py - foot[1]) * dy) / n2, span[0], span[1])
    return foot[2] + (head[2] - foot[2]) * t, np.hypot(px - (foot[0] + dx * t), py - (foot[1] + dy * t))


def into_built(place, k, other, step):
    """The side (x0, y0, x1, y1) the way out of shell room `k` across its side `step` crosses into `other`, a built room across that side on
    its storey; else None."""
    if R.end_of(place, k, other, step) != R.ROOM_END:
        return None
    return R.shared_side(place.rooms[k], place.rooms[str(other)])


def openings(place, storey):
    """The sides a way of `storey` crosses from the shell into a built room beside it (hidden ways too, as their patches cut them): the shell
    has no wall along them: the built room's own door and kit walls stand there, or, where its kit does not wall the side, the shell's
    jamb (closing_rows()) (MAPEDIT.1218: the shell's wall stood across the way into the Hewn Halls 109770, at the side, its foot leaning
    into the cave). One rule for the bake (mesh.walls()) and the census."""
    return [side for _k, _o, side in opening_rows(place, storey)]


def opening_rows(place, storey):
    """[(shell room id, built room id, side)] of openings(): the side (x0, y0, x1, y1) and the two rooms either side of it. The built room
    draws no side there (the way's edge is the shell's gap in the cave's frame), so the shell closes its rock along the rest of the side
    itself (mesh.jambs())."""
    rows = list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in place.secrets]
    out, seen = [], set()
    for k, step, _kind, other in rows:
        if place.rooms[k].storey == storey:
            side = into_built(place, k, other, step)
            if side is not None and (k, str(other)) not in seen:
                seen.add((k, str(other)))
                out.append((k, str(other), side))
    for k, other, side, _at in passage_openings(place):
        if place.rooms[k].storey == storey and (k, other) not in seen:
            seen.add((k, other))
            out.append((k, other, side))
    return out


def passage_openings(place):
    out = []
    for k, other, foot, head in getattr(place, "passages", []):
        a, b = place.rooms[k], place.rooms.get(str(other))
        if b is None or b.shell or b.storey != a.storey:
            continue
        side = R.shared_side(a, b)
        if side is None:
            continue
        x0, y0, x1, y1 = side
        near = min((foot, head), key=lambda p: np.hypot(p[0] - min(max(p[0], x0), x1), p[1] - min(max(p[1], y0), y1)))
        out.append((k, b.id, side, near[:2]))
    return out


def closing_rows(place, storey):
    """[(step, side, built room, ways)] of the sides of built rooms on `storey` where the shell's rock meets them with a flat face of its own
    facing the room (mesh.jambs(); `step` the unit step (dx, dy) out of the built room into the rock, `side` (x0, y0, x1, y1), `ways` the
    distances along the side where a way's walking line crosses it): every side a way crosses into a built room (opening_rows()), and the stretches behind a ruined kit's gaps the shell owns the rock past (rooms.closing_sides(): no way on
    them, so never one of the first). One face a side: over the whole side, from under the lower floor to the built room's ceiling, cut only
    by the way's own hollow (block B1, MAPEDIT.1294: the jambs stopped at the rock's cap and where the rock left the side, and the room saw the
    void over and beside them)."""
    out = []
    for k, other, side in opening_rows(place, storey):
        out.append((inward(place, k, side), side, place.rooms[other], crossings(place, k, other, side)))
    return out + [(step, side, place.rooms[k], ()) for k, _side, side, step in place.closings if place.rooms[k].storey == storey]


def crossings(place, k, other, side):
    """The distances along `side` (from its start) where the walking lines of shell room `k`'s ways into `other` (its stubs and hidden ways)
    cross it."""
    x0, y0, x1, y1 = side
    length = max(float(np.hypot(x1 - x0, y1 - y0)), 1e-9)
    ux, uy = (x1 - x0) / length, (y1 - y0) / length
    out = []
    for room, step, _kind, to in list(place.stubs) + [(r, s, "secret", o) for r, s, _d, o in place.secrets]:
        if room == k and str(to) == str(other):
            bx, by = R.side_point(place.rooms[k], step)
            out.append(float((bx - x0) * ux + (by - y0) * uy))
    for room, to, _side, (bx, by) in passage_openings(place):
        if room == k and to == str(other):
            out.append(float((bx - x0) * ux + (by - y0) * uy))
    return tuple(out)


def inward(place, k, side):
    """The unit step (dx, dy) across `side` from the built room into shell room `k`."""
    x0, y0, x1, y1 = side
    (cx, cy) = place.rooms[k].centre
    if x0 == x1:
        return (1.0 if cx > x0 else -1.0, 0.0)
    return (0.0, 1.0 if cy > y0 else -1.0)


def end_half(room):
    return room.way + 0.6


def way_end(room, direction, past=STUB_PAST):
    """The flat end (x0, y0, x1, y1) of a way out of `room`: across its walking line `past` beyond the room's side (blind_past())."""
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    ex, ey = bx + dx * past, by + dy * past
    wide = end_half(room)
    return (ex - abs(dy) * wide, ey - abs(dx) * wide, ex + abs(dy) * wide, ey + abs(dx) * wide)


def cut_small(r):
    """Whether a chamber's words make its hollow small: not where its plan already is, less than a cell across. One word, one shrink."""
    return r.chamber and r.small and min(r.width, r.height) >= 1.0


def holds_its_ways(r):
    """Whether a room's own hollow is wide enough for its ways up and down whatever they are: a chamber its words do not cut small."""
    return r.chamber and not cut_small(r)


def unfound(anchor):
    """Whether a way's anchor is a hidden way's the shell leaves in the rock: no hollow, floor or ceiling opens for it. Its patch, shown once it
    is found, is the field of the place with the way shown (rooms.Place.found(), secrets.py). Before the ways are seated (ways.seat()) a
    hidden one is read as any other, so it is seated where it will stand once found."""
    return bool(anchor.get("hidden") and anchor.get("seated"))


def kept_seats(place, storey):
    """[(x, y, half width, half depth)] in plan units: the footprint of each way of the storey's shell rooms whose spot is kept
    (way_records.shell_spots() `stays`: a front stair, a way into a hand's space), SEAT_CLEAR round it: the hollow opens there, where
    the way stands, since ways.seat() never moves it into the hollow (it seats its arrow alone). None for a hidden one (unfound())."""
    from bake.cave_shell import ways
    out = []
    for (k, direction), anchor in sorted(getattr(place, "way_spots", {}).items()):
        room = place.rooms.get(k)
        if room is None or room.storey != storey or not anchor.get("stays") or unfound(anchor):
            continue
        box = ways.piece_box(direction, anchor, room) or ways.hole_box(anchor, room)
        if box is not None:
            x0, y0, x1, y1 = box
            out.append(((x0 + x1) / 2.0, (y0 + y1) / 2.0, (x1 - x0) / 2.0 + SEAT_CLEAR, (y1 - y0) / 2.0 + SEAT_CLEAR))
    return out


def walk_to(room, anchor):
    """[(x, y)] in plan units: the walk from `room`'s middle over the arrow of its way `anchor` to the way's spot."""
    from bake.ways import way_records
    frame = room.way_frame
    points = [room.centre, way_records.arrow_spot(anchor, frame), tuple(map(float, frame.in_plan(anchor["at"])))]
    return [p for i, p in enumerate(points) if not i or np.hypot(p[0] - points[i - 1][0], p[1] - points[i - 1][1]) > 1e-6]


def approaches(place, storey):
    """[(room, walk_to())] of a passage's ways up and down, once the ways are seated (ways.seat()), none for a hidden one (unfound()). A passage
    keeps its own width, so its hollow runs out to a way that stands off it (a hollow of the room's ways' own radius along the walk) and
    opens round its footprint, and so does a small chamber's; another chamber's holds the way already (StoreyField.make_shape())."""
    out = []
    for (k, _direction), anchor in sorted(getattr(place, "way_spots", {}).items()):
        room = place.rooms.get(k)
        if room is None or room.storey != storey or holds_its_ways(room) or not room.shell or not anchor.get("seated") or unfound(anchor):
            continue
        out.append((room, walk_to(room, anchor)))
    return out


COLLAR = 2.0


def collars(place, storey, kept=False):
    """[(x0, y0, x1, y1)] in plan units: the openings of the ways up and down of `storey` the shell cuts (ways.shaft_boxes(), ways.up_boxes()),
    once seated (ways.seat(): its own mark), each grown by its wobble and COLLAR: where the hollow is always open. Before the ways are
    seated (the field seat() reads) there are none, so the seat never reads its own opening. `kept`: only the ways whose spot is kept
    (kept_seats()): a neck's rock yields to these alone (StoreyField.cut_into()), since the shell seats every other way off the necks
    (ways.seat()) and a kept one may stand in a framed side, where its opening is cut whole."""
    from bake.cave_shell import ways
    spots = getattr(place, "way_spots", {})
    seated = {k for k, a in spots.items() if a.get("seated") and (a.get("stays") or not kept)}
    grow = ways.OPENING_WOBBLE + COLLAR
    return [(x0 - grow, y0 - grow, x1 + grow, y1 + grow)
            for direction, boxes in (("down", ways.shaft_boxes(place, storey)), ("up", ways.up_boxes(place, storey)))
            for k, (x0, y0, x1, y1) in boxes if (k, direction) in seated]


NECK_PAST = 0.5
SWELL, SWELL_FROM, SWELL_TO = 2.6, 0.4, 2.4


def level_radius(ra, rb):
    """The radius of the narrow way between two rooms: the wider room's own (Room.way), but where either is tight the narrower's."""
    return min(ra.way, rb.way) if ra.tight or rb.tight else max(ra.way, rb.way)


def opens_wide(r):
    """Whether a natural room's ways to its like are wide: a chamber no words call small, a passage its words call wide."""
    return (r.broad or holds_its_ways(r)) and not (r.tight or r.passage)


def own_share(r, f):
    """The share of room `r`'s half its own hollow takes in finish `f`: a small chamber's and a wide passage's is the middle of the two."""
    if cut_small(r) or r.broad:
        return (f.chamber + f.passage) / 2.0
    return f.chamber if r.chamber else f.passage


def one_hall(ra, rb):
    return bool(ra.wide) and ra.wide == rb.wide


def hall_way(ra, rb):
    side = R.shared_side(ra, rb)
    along = max(side[2] - side[0], side[3] - side[1]) if side else 0.0
    return min(HALL_WAY, along / 2.0 - HALL_POST)


def hall_box(r, members):
    keeps = [HALL_IN] * 4
    for other in members:
        side = None if other is r or one_hall(r, other) else R.shared_side(r, other)
        if side:
            across = 0 if side[0] == side[2] else 1
            keeps[across if side[across] < r.centre[across] else across + 2] = HALL_ROCK
    (cx, cy), (hx, hy) = r.centre, r.half
    return cx - hx + keeps[0], cy - hy + keeps[1], cx + hx - keeps[2], cy + hy - keeps[3]


def link_radius(ra, rb):
    """(radius, melt, square) of the way between two shell rooms: a wide one between two natural rooms that open wide (opens_wide())."""
    bored = ra.bore > 0 and rb.bore > 0
    natural = ra.form in ROUND_FORMS and rb.form in ROUND_FORMS
    wide = natural and opens_wide(ra) and opens_wide(rb)
    radius = WAY_CHAMBERS * max(ra.size.way, rb.size.way) if wide else level_radius(ra, rb)
    melt = MELT_WIDE if wide else min(FINISHES[ra.form].melt, FINISHES[rb.form].melt) + (0.0 if natural else 0.3)
    if one_hall(ra, rb) and not bored:
        radius = max(radius, hall_way(ra, rb))
    if bored:
        return min(ra.bore, rb.bore) / 2, melt, False
    return radius, melt, ra.form not in ROUND_FORMS and rb.form not in ROUND_FORMS


def level_ways(place, storey, secrets=None):
    """[(shell room id, step, the room across or None, half the width of the shell's own hollow there, where it crosses the side)] of the
    level ways of `storey`'s shell rooms as the shell plans them: its links between shell rooms that share a side (both ends), its ways
    out and its hidden ways (Place.secrets), or `secrets` in their place. A way out over an open end (Place.open_ends) takes the room's whole side."""
    out = []
    for a, b, _kind, _path in place.links:
        ra, rb = place.rooms[a], place.rooms[b]
        side = R.shared_side(ra, rb)
        if ra.storey != storey or side is None or not (ra.shell and rb.shell):
            continue
        radius, at = link_radius(ra, rb)[0], R.crossing_of(ra, side)
        out.append((a, R.step_to(ra, side), rb, radius, at))
        out.append((b, R.step_to(rb, side), ra, radius, at))
    for k, step, _kind, other in list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in (place.secrets if secrets is None else secrets)]:
        r = place.rooms[k]
        if r.storey == storey:
            step = (int(step[0]), int(step[1]))
            half = max(r.half) * 2.0 if (k, step) in place.open_ends and worked.keeps_size(r) else r.way
            out.append((k, step, place.rooms.get(str(other)), half, R.side_point(r, step)))
    return out


def framed_by_side(place):
    """{(room id, step): [(window, far room id)]} of the place's framed windows (way_records.framed_windows())."""
    out = {}
    for k, side, window, far in getattr(place, "windows", []):
        if side in R.STEP:
            out.setdefault((k, R.STEP[side]), []).append((window, str(far)))
    return out


def window_of(framed, k, step, other):
    """The framed window of room `k`'s way across side `step` to room `other` (None: out of the frame): the one its face names `other`
    as its far room on, else one whose face names none (a face with no exit of its own)."""
    rows = framed.get((k, step), [])
    if other is None:
        return rows[0][0] if rows else None
    for wanted in (other.id, ""):
        for window, far in rows:
            if far == wanted:
                return window
    return None


def necks(place, storey):
    """[(side (x0, y0, x1, y1), [window (x0, y0, x1, y1)], half)] in plan units: the rock the shell closes along the side of a shell room on
    `storey` that a level way leaves through a framed window (way_records.framed_windows(): a door, a gate, an arch), `half` its band's
    half thickness (the window's depth, at least RIB_HALF), open where each way of the shell crosses that side's line (level_ways(): one
    crossing a way): a framed way's as wide as its window (MAPEDIT.1405: an arch 2.7 wide stood loose in a hollow 7.6 wide), a way with
    nothing in its opening as wide as the shell's own hollow there, so no way on the line is closed by another's frame and none is
    opened wider than its tunnel. Between two shell rooms the band stands across the side; at a way out of the shell it stands inside
    the room, so the way's end past the side (way_end()) stays as the step cut it. A way into a built room is not one: the room's own
    kit and the shell's jambs close that side (closing_rows())."""
    planned = level_ways(place, storey)
    framed = framed_by_side(place)
    plain, fitted, banded = {}, {}, []
    for k, step, other, radius, (x, y) in planned:
        r = place.rooms[k]
        key = (bool(step[0]), round(x if step[0] else y, 3), round(y if step[0] else x, 3))
        window = window_of(framed, k, step, other)
        if window is None:
            plain[key] = radius
            continue
        fitted[key] = min(r.way_frame.shape(float(window["width"])) / 2.0, fitted.get(key, 1e9))
        if other is None or R.end_of(place, k, other.id, step) != R.ROOM_END:
            banded.append((r, step, other, window))
    spans = {**plain, **fitted}
    out, seen = [], set()
    for r, step, o, window in banded:
        (cx, cy), (hx, hy) = r.centre, r.half
        upright = bool(step[0])
        out_step = step[0] if upright else step[1]
        line = cx + step[0] * hx if upright else cy + step[1] * hy
        across = o is not None and o.shell and o.storey == storey and R.shared_side(r, o) is not None and R.step_to(r, R.shared_side(r, o)) == step
        half = max(float(window.get("depth") or 0.0) / 2.0, RIB_HALF) if across or not worked.keeps_size(r) else RIB_HALF / 2.0
        lo, hi = (cy - hy, cy + hy) if upright else (cx - hx, cx + hx)
        opens = sorted((at - w, at + w) for (up, on, at), w in spans.items() if up == upright and abs(on - line) < 1e-3 and at + w > lo and at - w < hi)
        mid = line if across else line - out_step * half
        a0, a1 = sorted((mid - half - NECK_PAST, mid + half + NECK_PAST)) if across else sorted((line + out_step * NECK_PAST, line - out_step * (2.0 * half + NECK_PAST)))
        row = ((mid, lo, mid, hi), tuple((a0, a, a1, b) for a, b in opens), half) if upright else ((lo, mid, hi, mid), tuple((a, a0, b, a1) for a, b in opens), half)
        if row not in seen:
            seen.add(row)
            out.append((row[0], list(row[1]), half))
    return out


FRAME_PAST = -0.6


def framed_stretches(side, windows):
    """[(x0, y0, x1, y1)] the stretches of a neck's side its frames stand on, drawn in by -FRAME_PAST, since the evening reaches PREPARED_REACH past them: rock made even for them; the rest
    of the side is as rough as its rooms."""
    x0, y0, x1, y1 = side
    if x0 == x1:
        return [(x0, max(w[1] - FRAME_PAST, y0), x1, min(w[3] + FRAME_PAST, y1)) for w in windows]
    return [(max(w[0] - FRAME_PAST, x0), y0, min(w[2] + FRAME_PAST, x1), y1) for w in windows]


CROWN_LEAST = 2.6
CROWN_SLOPE = 10.0
LINTEL_IN = 0.5


def crowns(place, storey):
    """[((x0, y0, x1, y1), height)] in plan units: the rock over each framed window of a level way (way_records.framed_windows()) that the
    shell closes with a neck (necks()): the window's plan across the neck's band, LINTEL_IN short of the band's faces, so that the rock over
    the opening rises in line with the wall beside it, and how high over the ground its crown stands, the window's own height at its room's
    scale, CROWN_LEAST at the least."""
    framed = framed_by_side(place)
    out = []
    for k, step, other, _radius, (x, y) in level_ways(place, storey):
        r = place.rooms[k]
        window = window_of(framed, k, step, other)
        if window is None or not window.get("height") or (other is not None and R.end_of(place, k, other.id, step) == R.ROOM_END):
            continue
        wide = r.way_frame.shape(float(window["width"])) / 2.0
        band = max(float(window.get("depth") or 0.0) / 2.0, RIB_HALF)
        deep = max(band - LINTEL_IN, 0.1)
        hx, hy = (deep, wide) if step[0] else (wide, deep)
        out.append(((x - hx, y - hy, x + hx, y + hy), max(r.way_frame.shape(float(window["height"])), CROWN_LEAST)))
    return out


def dressed_heads(f):
    """{plan box of crowns(): (its head's outline (worked_doors.HEADS), the middle along the wall, half its width)} of the framed openings in the wall
    of a room of worked stone: their head has that outline through the whole wall."""
    framed, out = framed_by_side(f.place), {}
    origin = f.grid_origin()
    worked_rooms = {r.id for r in f.worked}
    for k, step, other, _radius, at in level_ways(f.place, f.storey):
        window = window_of(framed, k, step, other)
        if window is not None and (k in worked_rooms or (other is not None and other.id in worked_rooms)):
            for box, _height in f.crowns:
                if abs((box[0] + box[2]) / 2.0 - at[0]) + abs((box[1] + box[3]) / 2.0 - at[1]) < 1e-6:
                    a = 1 if step[0] else 0
                    jambs = worked.boxed(box, step, origin)
                    out[box] = (worked_doors.head_of(window), (jambs[a] + jambs[a + 2]) / 2.0, (jambs[a + 2] - jambs[a]) / 2.0)
    return out


JAMB_STEP = 0.1
JAMB_OFF = 0.02
WAY_AT = 0.2
LOFT_DEEP = 2.0


def hollows(f, side, step, ways):
    x0, y0, x1, y1 = side
    length = float(np.hypot(x1 - x0, y1 - y0))
    ux, uy = (x1 - x0) / max(length, 1e-9), (y1 - y0) / max(length, 1e-9)
    t = np.arange(0.0, length + 1e-9, JAMB_STEP)
    rock = f(x0 + ux * t + step[0] * JAMB_OFF * 2, y0 + uy * t + step[1] * JAMB_OFF * 2) > 0.0
    holes, start = [], None
    for i, solid in enumerate(list(rock) + [True]):
        if not solid and start is None:
            start = i
        elif solid and start is not None:
            holes.append((start, i))
            start = None
    return t, holes, [(i, j) for i, j in holes if any(t[i] - WAY_AT <= w <= t[j - 1] + WAY_AT for w in ways)]


def lofts(f, ways):
    place, out = f.place, []
    framed = framed_by_side(place)
    for r, step, _word, other in ways:
        step = (int(step[0]), int(step[1]))
        side = into_built(place, r.id, other, step)
        if side is None:
            continue
        x0, y0, x1, y1 = side
        built = place.rooms[str(other)]
        window = window_of(framed, r.id, step, built)
        tall = max(r.way_frame.shape(float((window or {}).get("height") or 0.0)), CROWN_LEAST + (0.0 if window else joins.LIP_CROWN))
        length = max(float(np.hypot(x1 - x0, y1 - y0)), 1e-9)
        ux, uy = (x1 - x0) / length, (y1 - y0) / length
        t, _holes, crossed = hollows(f, side, inward(place, r.id, side), crossings(place, r.id, str(other), side))
        deep_x, deep_y = -step[0] * LOFT_DEEP, -step[1] * LOFT_DEEP
        for i, j in crossed:
            lo, hi = float(t[i]) - JAMB_STEP, float(t[j - 1]) + JAMB_STEP
            ax, ay, bx, by = x0 + ux * lo, y0 + uy * lo, x0 + ux * hi, y0 + uy * hi
            row = ((min(ax, bx) + min(deep_x, 0.0), min(ay, by) + min(deep_y, 0.0), max(ax, bx) + max(deep_x, 0.0), max(ay, by) + max(deep_y, 0.0)),
                   built.floor + tall)
            if row not in out:
                out.append(row)
    return out


THROAT_HALF = 1.2
CUT_KEEP = 1.0


def throats(place, storey):
    """[(whether the way crosses its side east or west, (x0, y0, x1, y1))] in plan units: the opening of each level way of the shell where it
    crosses its side: as wide as the window its neck leaves open, a way with nothing in its opening as wide as the shell's own hollow. A way
    into a built room is not one: its edge is the lip in the jamb there (joins.lip()), nor is a door's square opening, round which the rock
    stands upright (an `upright` window, way_records.framed_windows())."""
    framed = framed_by_side(place)
    out = []
    for k, step, other, radius, (x, y) in level_ways(place, storey):
        r = place.rooms[k]
        if other is not None and R.end_of(place, k, other.id, step) == R.ROOM_END:
            continue
        window = window_of(framed, k, step, other)
        if window is not None and window.get("upright"):
            continue
        wide = radius if window is None else min(r.way_frame.shape(float(window["width"])) / 2.0, radius)
        hx, hy = (THROAT_HALF, wide) if step[0] else (wide, THROAT_HALF)
        row = (bool(step[0]), (x - hx, y - hy, x + hx, y + hy))
        if row not in out:
            out.append(row)
    return out


def collar_row(box):
    """The numbers rounded_rect() reads of the hollow opened round a way's opening (collars())."""
    x0, y0, x1, y1 = box
    hx, hy = (x1 - x0) / 2.0, (y1 - y0) / 2.0
    return (x0 + x1) / 2.0, (y0 + y1) / 2.0, hx, hy, min(hx, hy) * 0.9


def blocks(place, members):
    """The middles of four rooms joined all round: [(x, y)]."""
    ids = {r.id for r in members}
    near = {k: set() for k in ids}
    for a, b, _, _ in place.links:
        if a in ids and b in ids:
            near[a].add(b)
            near[b].add(a)
    found = set()
    for a in ids:
        for b in near[a]:
            for c in near[a]:
                if b >= c:
                    continue
                for d in (near[b] & near[c]) - {a}:
                    pts = np.array([place.rooms[k].centre for k in (a, b, c, d)])
                    mid = pts.mean(0)
                    if np.allclose(np.abs(pts - mid), CELL / 2, atol=0.6):
                        found.add((float(mid[0]), float(mid[1])))
    return sorted(found)


VAULT_IN, VAULT_CORNER = 2.0, 5.0


def vault_row(box):
    """The numbers rounded_rect() reads of a vaulted hall's floor (space.Dome): one hollow from wall to wall, no rock left between its rooms."""
    x0, y0, x1, y1 = box
    return ((x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - VAULT_IN, (y1 - y0) / 2 - VAULT_IN, VAULT_CORNER)


def prepared_side(r, side):
    """The middle of room `r`'s side `side` (plan units): where its wall art stands."""
    (cx, cy), (hx, hy) = r.centre, r.half
    if side in ("north", "south"):
        y = cy + hy if side == "north" else cy - hy
        return (cx - hx * PREPARED_SPAN, y, cx + hx * PREPARED_SPAN, y)
    x = cx + hx if side == "east" else cx - hx
    return (x, cy - hy * PREPARED_SPAN, x, cy + hy * PREPARED_SPAN)


BUILT_CEILING = 4.5     # units over a built room's floor its kit wall's top and a vault's rise (RoomCeiling RISE) reach


def passes(cave, built):
    """Whether shell room `cave` runs wholly over or under built room `built`: its floor over that room's kit walls, or a passage of its
    folk fitting under that room's floor."""
    from bake.cave_shell import mesh
    return cave.floor >= built.floor + BUILT_CEILING or cave.floor + mesh.HEIGHT["passage"] * cave.size.height <= built.floor


def built_beside(place, storey):
    """[(built room, the shell rooms beside it at its height, those passing it)] of the built rooms of `storey`. A shell room with a way or
    a closing side into one is at its height, whatever their floors."""
    entering = {(str(other), k) for k, other, _side in opening_rows(place, storey)}
    closing = {str(place.rooms[k].id) for k, _s, _side, _step in place.closings}
    caves = place.on(storey)
    out = []
    for built in place.built_on(storey):
        beside = [] if built.id in closing else [r for r in caves if touches(r, built)]
        passing = [r for r in beside if (built.id, r.id) not in entering and passes(r, built)]
        out.append((built, [r for r in beside if r not in passing], passing))
    return out


def rooms_rect(px, py, rooms):
    out = np.full(np.shape(px), FAR)
    for r in rooms:
        out = np.minimum(out, rounded_rect(px, py, *r.centre, *r.half, 0.01))
    return out


def shut_by(px, py, built, level, passing):
    """Negative where built room `built` keeps the cave out at plan points: its footprint, but what is nearer a room passing it than a room
    at its height."""
    if passing and not level:
        return np.full(np.shape(px), FAR)
    d = rounded_rect(px, py, *built.centre, *built.half, 0.01)
    return np.maximum(d, rooms_rect(px, py, level) - rooms_rect(px, py, passing)) if passing else d


def touches(a, b):
    """Whether two rooms' rectangles overlap or share a side or a corner."""
    return min(a.west + a.width, b.west + b.width) >= max(a.west, b.west) - R.TOUCH \
        and min(a.south + a.height, b.south + b.height) >= max(a.south, b.south) - R.TOUCH


LEDGE_EPS = MEET_WITHIN * CELL
LEDGE_LAP = 3.6


def over_halls(f):
    """(centre x, centre y, half width, half depth, corner) of each built room of a storey above standing beside a hall of the storey and over
    no built room of it: the hall keeps out from under it, or its ceiling drops there to that room's floor in one black sheet."""
    above = [o for o in f.place.rooms.values() if o.storey > f.storey and not o.shell and o not in f.place.voids]
    taken = [*f.built, *(SimpleNamespace(centre=((x0 + x1) / 2, (y0 + y1) / 2), half=((x1 - x0) / 2, (y1 - y0) / 2)) for x0, y0, x1, y1 in isles.boxes(f))]
    clear = lambda a, b: any(abs(a.centre[i] - b.centre[i]) >= a.half[i] + b.half[i] - MEET_WITHIN for i in (0, 1))
    return [(*o.centre, o.half[0] + 1.0, o.half[1] + 1.0, 0.01) for o in above if isles.boxes(f) and all(clear(o, b) for b in taken)]


def water_mouths(place, storey):
    """[(step, side, (x0, y0, x1, y1), height)] each stretch `side` of a bridge's side past which the water under it goes on
    (rooms.water_past()), `step` the way out of the bridge, with the hollow there: as wide as the stretch but for the rock at its ends, from
    MOUTH_IN under the bridge to the middle of the room past it; and the height over the storey's base its roof stands at, MOUTH_ROOF over the
    bridge's floor: just over the edge from which a ceiling of every finish closes an open side (room_ceiling.gd: standard_edge(), 3.93, up to
    FACE_OVER over it), so that nobody on the water looks in over that ceiling."""
    out = []
    for deck, step, side, room in R.water_past(place, storey):
        axis = 0 if step[0] else 1
        near, far = side[axis] - step[axis] * MOUTH_IN, place.rooms[room].centre[axis]
        a, b = side[1 - axis] + RIB_HALF, side[3 - axis] - RIB_HALF
        low, high = min(near, far), max(near, far)
        out.append((step, side, (low, a, high, b) if axis == 0 else (a, low, b, high), R.over_base(place.rooms[deck], storey) + MOUTH_ROOF))
    return out


def mouth_back(step, side):
    """The line `side` of a mouth (water_mouths()) moved in to where its hollow ends under the bridge."""
    in_x, in_y = -step[0] * MOUTH_IN, -step[1] * MOUTH_IN
    return side[0] + in_x, side[1] + in_y, side[2] + in_x, side[3] + in_y


def mouths_under(place, deck, storey):
    """[(x0, y0, x1, y1)] the strips of `deck`'s cell the mouths of the water under it (water_mouths()) start in, as far as the middle of the
    rock behind them (ribs_at_mouths())."""
    out = []
    for own, step, (x0, y0, x1, y1), _room in R.water_past(place, storey):
        if own == deck.id:
            in_x, in_y = -step[0] * (MOUTH_IN + RIB_HALF), -step[1] * (MOUTH_IN + RIB_HALF)
            out.append((min(x0, x0 + in_x), min(y0, y0 + in_y), max(x1, x1 + in_x), max(y1, y1 + in_y)))
    return out


def ribs_at_mouths(ribs, mouths):
    """`ribs` with those on the side of a mouth (water_mouths()) moved in under the bridge, and those that end on it cut as far back, clear of
    the mouth: a dry cave under the bridge stays shut from the water past it, and the bridge looks out over the rock between them. A rib so
    moved runs straight, without its rock's wander, which would carry it back to the side."""
    return [(a, b, functools.reduce(rib_past_mouth, mouths, line)) for a, b, line in ribs]


def rib_past_mouth(line, mouth):
    step, side, _box, _height = mouth
    axis = 0 if step[0] else 1
    ends = [list(line[:2]), list(line[2:])]
    on = [abs(end[axis] - side[axis]) < LEDGE_EPS and side[1 - axis] - LEDGE_EPS < end[1 - axis] < side[3 - axis] + LEDGE_EPS for end in ends]
    inner = [(end[axis] - side[axis]) * step[axis] < LEDGE_EPS for end in ends]
    corner = any(abs(ends[0][1 - axis] - at) < LEDGE_EPS and abs(ends[1][1 - axis] - at) < LEDGE_EPS for at in (side[1 - axis], side[3 - axis]))
    if not any(on) or not all(inner) or corner:
        return line
    for end, moved in zip(ends, on, strict=True):
        if moved:
            end[axis] -= step[axis] * (MOUTH_IN + RIB_HALF)
    return (*ends[0], *ends[1])


def void_ledges(field_obj):
    place, storey = field_obj.place, field_obj.storey
    rects = list(dict.fromkeys(place.open_over(storey)))
    if not rects:
        return []
    same = {(v.centre[0] - v.half[0], v.centre[1] - v.half[1], v.centre[0] + v.half[0], v.centre[1] + v.half[1])
            for v in place.voids if v.storey == storey}
    members = field_obj.members
    stub_dirs = {(k, (int(d[0]), int(d[1]))) for k, d, _kind, _o in place.stubs}
    active = []
    for vr in rects:
        if vr in same:
            active.append(vr)
            continue
        vx0, vy0, vx1, vy1 = vr
        for r in members:
            rx0, ry0 = r.centre[0] - r.half[0], r.centre[1] - r.half[1]
            rx1, ry1 = r.centre[0] + r.half[0], r.centre[1] + r.half[1]
            if (abs(rx1 - vx0) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS and (r.id, (1, 0)) in stub_dirs) \
                or (abs(rx0 - vx1) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS and (r.id, (-1, 0)) in stub_dirs) \
                or (abs(ry1 - vy0) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS and (r.id, (0, 1)) in stub_dirs) \
                or (abs(ry0 - vy1) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS and (r.id, (0, -1)) in stub_dirs):
                active.append(vr)
                break
    linked = {}
    for a, b, _w, _path in field_obj.links:
        ra, rb = place.rooms[a], place.rooms[b]
        dx = rb.centre[0] - ra.centre[0]
        dy = rb.centre[1] - ra.centre[1]
        if abs(dx) >= abs(dy):
            linked.setdefault(a, set()).add("e" if dx > 0 else "w")
            linked.setdefault(b, set()).add("w" if dx > 0 else "e")
        else:
            linked.setdefault(a, set()).add("n" if dy > 0 else "s")
            linked.setdefault(b, set()).add("s" if dy > 0 else "n")
    for r, d, _w, _o in field_obj.stubs:
        dx, dy = int(d[0]), int(d[1])
        if dx != 0:
            linked.setdefault(r.id, set()).add("e" if dx > 0 else "w")
        if dy != 0:
            linked.setdefault(r.id, set()).add("n" if dy > 0 else "s")
    by_side = []
    for r in members:
        cx, cy = r.centre
        rx0, ry0, rx1, ry1 = cx - r.half[0], cy - r.half[1], cx + r.half[0], cy + r.half[1]
        circle, sx, sy, sw, sh, _sc = field_obj.shape(r)
        hw = sw
        hh = sw if circle else sh
        open_dirs = set(linked.get(r.id, ()))
        for vx0, vy0, vx1, vy1 in active:
            if abs(rx1 - vx0) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS:
                open_dirs.add("e")
            if abs(rx0 - vx1) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS:
                open_dirs.add("w")
            if abs(ry1 - vy0) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS:
                open_dirs.add("n")
            if abs(ry0 - vy1) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS:
                open_dirs.add("s")
        lo_x = rx0 if "w" in open_dirs else max(rx0, sx - hw)
        hi_x = rx1 if "e" in open_dirs else min(rx1, sx + hw)
        lo_y = ry0 if "s" in open_dirs else max(ry0, sy - hh)
        hi_y = ry1 if "n" in open_dirs else min(ry1, sy + hh)
        for vx0, vy0, vx1, vy1 in active:
            if abs(rx1 - vx0) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS:
                y0, y1 = max(lo_y, vy0), min(hi_y, vy1)
                if y1 - y0 > LEDGE_EPS:
                    by_side.append(("e", cx, rx1 + LEDGE_LAP, y0, y1))
            if abs(rx0 - vx1) < LEDGE_EPS and min(ry1, vy1) - max(ry0, vy0) > LEDGE_EPS:
                y0, y1 = max(lo_y, vy0), min(hi_y, vy1)
                if y1 - y0 > LEDGE_EPS:
                    by_side.append(("w", rx0 - LEDGE_LAP, cx, y0, y1))
            if abs(ry1 - vy0) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS:
                x0, x1 = max(lo_x, vx0), min(hi_x, vx1)
                if x1 - x0 > LEDGE_EPS:
                    by_side.append(("n", x0, x1, cy, ry1 + LEDGE_LAP))
            if abs(ry0 - vy1) < LEDGE_EPS and min(rx1, vx1) - max(rx0, vx0) > LEDGE_EPS:
                x0, x1 = max(lo_x, vx0), min(hi_x, vx1)
                if x1 - x0 > LEDGE_EPS:
                    by_side.append(("s", x0, x1, ry0 - LEDGE_LAP, cy))
    merged_ns = []
    for side in ("n", "s"):
        items = sorted({(a, b, c, d) for s, a, b, c, d in by_side if s == side}, key=lambda t: (round(t[2], 2), round(t[3], 2), t[0], t[1]))
        for x0, x1, y0, y1 in items:
            if merged_ns and abs(merged_ns[-1][2] - y0) < LEDGE_EPS and abs(merged_ns[-1][3] - y1) < LEDGE_EPS and x0 <= merged_ns[-1][1] + LEDGE_EPS:
                merged_ns[-1] = (merged_ns[-1][0], max(merged_ns[-1][1], x1), y0, y1)
            else:
                merged_ns.append((x0, x1, y0, y1))
    merged_ew = []
    for side in ("e", "w"):
        items = sorted({(c, d, a, b) for s, a, b, c, d in by_side if s == side}, key=lambda t: (round(t[2], 2), round(t[3], 2), t[0], t[1]))
        for y0, y1, x0, x1 in items:
            if merged_ew and abs(merged_ew[-1][0] - x0) < LEDGE_EPS and abs(merged_ew[-1][2] - x1) < LEDGE_EPS and y0 <= merged_ew[-1][3] + LEDGE_EPS:
                merged_ew[-1] = (x0, merged_ew[-1][1], x1, max(merged_ew[-1][3], y1))
            else:
                merged_ew.append((x0, y0, x1, y1))
    return [(x0, y0, x1, y1) for x0, x1, y0, y1 in merged_ns] + merged_ew


HELD_EPS = 1e-6


class Shapes:
    """Every shape of a storey's field (`f`) in tables, a row each, made once a field: what the field's reads of a block of points go over."""

    def __init__(self, f):
        rooms, members = f.place.rooms, f.members
        made = [f.shape(r) for r in isles.shaped(f, members)]
        self.rounds = columns([row[1:4] for row in made if row[0]], 3)
        self.rects = rects([row[1:6] for row in made if not row[0]])
        self.middles = columns([(*r.centre, 0.0) for r in members], 3)
        self.inner = columns([(*r.centre, r.half[0] * 0.6, r.half[1] * 0.6) for r in members], 4)
        self.plans = columns([(*r.centre, *r.half) for r in members], 4)
        self.is_worked = np.array([[worked.is_worked(r)] for r in members], bool)
        self.columnar = any(FINISHES[r.form].column for r in members)
        self.lines, self.prepared, self.guarded = segments(f.lines + f.approach_lines), segments(f.prepared), segments(f.guarded())
        links = [(path, *link_radius(rooms[a], rooms[b])) for a, b, _way, path in f.links]
        self.links = Hollows([(path, radius, square, None) for path, radius, _melt, square in links])
        self.link_melts = [melt for _path, _radius, melt, _square in links]
        self.stubs, self.stub_melts = self.ways_out(f, [s for s in f.stubs if not holes_through.covers(isles.of(f), *R.side_point(s[0], s[1]), s[1])])
        self.passages = Hollows([passage_hollow(*row) for row in f.passages])
        self.passage_melts = [FINISHES[row[0].form].melt for row in f.passages]
        self.passage_planes = [(i, f.passage_planes[row[1], row[2]]) for i, row in enumerate(f.passages) if (row[1], row[2]) in f.passage_planes]
        self.approaches = Hollows([(points, r.way, False, None) for r, points in f.approaches if len(points) > 1])
        self.approach_melts = [FINISHES[r.form].melt for r, points in f.approaches if len(points) > 1]
        self.blocks = columns([(x, y, BLOCK_RADIUS) for x, y in f.blocks], 3)
        self.seats = rects([(*seat, SEAT_CLEAR) for seat in f.kept_seats])
        self.collars, self.kept_collars = rects(map(collar_row, f.collars)), rects(map(collar_row, f.kept_collars))
        self.vaults = rects([vault_row(dome.box) for dome in f.place.domes if dome.storey == f.storey])
        self.halls_within = [segments(sides) for sides in isles.outlines(f)]
        self.over = rects([outline_row(*box) for box in f.void_ledges])
        self.worked, self.whole = (columns([(*r.centre, *r.half) for r in held], 4) for held in (f.worked, f.whole))
        self.worked_open, self.worked_ways = ([rects([outline_row(*box) for box in f.worked_openings(worked.WALL + out, cut)]) for cut in (False, True)]
                                              for out in (worked.OPEN_PAST, worked.OPEN_IN))
        self.built_open = [rects([outline_row(*box) for box in f.built_openings(cut)]) for cut in (False, True)]
        apart = [row for row, (a, b, _way, _path) in zip(links, f.links, strict=True) if f.whole and R.shared_side(rooms[a], rooms[b]) is None]
        self.apart = Hollows([(path, radius, square, None) for path, radius, _melt, square in apart])
        self.mouths = rects([outline_row(*box) for _step, _side, box, _height in f.water_mouths])
        self.pits, self.ovals = columns(pits.rings(f), 3), pits.ovals(f)
        self.chasms, self.joins = [chasm.hollow for chasm in chasms.on(f)], rects([outline_row(*box) for box in chasms.joins(f)])
        self.open = rects([(*o.centre, *o.half, OPEN_CORNER) for o in f.open])
        self.neck_sides = segments([side for side, _windows, _half in f.necks])
        self.neck_halves, = columns([half for _side, _windows, half in f.necks], 1)
        self.windows = rects([outline_row(*window) for _side, windows, _half in f.necks for window in windows])
        self.window_of = groups([i for i, (_side, windows, _half) in enumerate(f.necks) for _window in windows])
        self.returns = [rects([outline_row(*box) for boxes in rows for box in boxes]) for rows in f.neck_returns]
        self.return_of = [groups([i for i, boxes in enumerate(rows) for _box in boxes]) for rows in f.neck_returns]
        self.paths_apart = [len(f.cuts) + i for i, (a, b, _path) in enumerate(f.cut_paths) if R.shared_side(a, b) is None]
        opened = {frozenset((r.id, str(o))) for r, _d, _w, o in f.cuts}
        self.ribs = segments([side for _a, _b, side in f.ribs if side not in f.mouth_ribs])
        self.ribs_cut = segments([side for a, b, side in f.ribs if frozenset((a, b)) not in opened and side not in f.mouth_ribs])
        self.mouth_ribs = segments([side for _a, _b, side in f.ribs if side in f.mouth_ribs])
        self.mouth_ribs_cut = segments([side for a, b, side in f.ribs if frozenset((a, b)) not in opened and side in f.mouth_ribs])
        self.hidden = self.ways_out(f, f.cuts, f.cut_paths)
        ends = [frozenset((r.id, str(o))) for r, _d, _w, o in f.cuts] + [frozenset((a.id, b.id)) for a, b, _path in f.cut_paths]
        self.held = [(side, [i for i, end in enumerate(ends) if end == pair], segments([line for a, b, line in f.ribs if frozenset((a, b)) == pair]))
                     for pair, side in f.cut_held.items()]
        self.reach(f)

    @staticmethod
    def ways_out(f, stubs, paths=()):
        """(the Hollows of the ways out `stubs` of the field, then of the hidden `paths`, how each melts in)."""
        rows = [stub(r, direction, f.end(r, o, direction), f.past(r, o, direction)) for r, direction, _way, o in stubs] + [path_hollow(*row) for row in paths]
        return Hollows(rows), [FINISHES[r.form].melt for r, _d, _w, _o in stubs] + [min(FINISHES[a.form].melt, FINISHES[b.form].melt) for a, b, _path in paths]

    def reach(self, f):
        """The hollows that run on past the rooms of a vast place, and for each such place its own of them and every room it keeps off."""
        reaching = [r for r in f.members if r.reach]
        rows = []
        for r in reaching:
            (cx, cy), (hx, hy) = r.centre, r.half
            x0, x1 = cx - hx - r.reach.get("w", 0.0), cx + hx + r.reach.get("e", 0.0)
            y0, y1 = cy - hy - r.reach.get("s", 0.0), cy + hy + r.reach.get("n", 0.0)
            half = ((x1 - x0) / 2, (y1 - y0) / 2)
            rows.append(((x0 + x1) / 2, (y0 + y1) / 2, *half, min(half) * 0.55))
        self.reaches = rects(rows)
        self.halls = [([i for i, r in enumerate(reaching) if r.hall == hall],
                       rects([(*o.centre, *o.half, 0.5) for o in f.place.rooms.values() if o.storey == f.storey and o.hall != hall]))
                      for hall in dict.fromkeys(r.hall for r in reaching)]

    def passage_rows(self, qx, qy, x, y):
        """The side passages' hollows at bent points `qx`, `qy`, none past the plane a patch holds its rock at, by the points `x`, `y`."""
        rows = self.passages(qx, qy)
        if self.passage_planes:
            rows = np.array(rows)
            for i, plane in self.passage_planes:
                rows[i] = np.where(past_plane(plane, x, y), FAR, rows[i])
        return rows


class StoreyField:
    """The field of one storey of a place, ready to be read at plan points."""

    def __init__(self, place, storey, seed=7.0, cut=None, window=None, tiles=None):
        """`cut` ([(room id, (dx, dy), other room)], the patch's box (x0, y0, x1, y1), which edge is its far end, or which of them are):
        a hidden way's patch (secrets.patches()), the storey's own field with that one way cut and all else read as the tiles read it (its walls meet theirs, its cap rolls down where theirs does; FIX.655: from a field of its own the
        vine veil's patch at 110035 stood off the tiles' walls and ran its cap flat past their rolled edge). `window` (x0, y0, x1, y1): grid()
        only round it. `tiles`: the field the tiles are built of, where `place` has a hidden way up or down shown (rooms.Place.found()): what a
        patch's edges ease out to."""
        place = R.seen_from(place, storey)
        R.set_untold_crossings(place)
        self.place, self.storey, self.seed, self.window, self.tiles = place, storey, seed, window, tiles
        self.members = place.on(storey)
        self._shapes, self._kept = {}, {}
        self.before = None
        self._read, self._finishes = {}, {}
        self.reaching = any(r.reach for r in self.members)
        self.worked = [r for r in self.members if worked.is_worked(r)]
        self.whole = [r for r in self.worked if worked.keeps_size(r)]
        self.beside_built = built_beside(place, storey)
        self.trunk = not self.beside_built and trunk_hollow.whole(self.members)
        self.built = [b for b, level, passing in self.beside_built if level or not passing]
        self.passed = [(b, level, passing) for b, level, passing in self.beside_built if passing]
        self.open = place.open_on(storey)
        ids = {r.id for r in self.members}
        self.links = [row for row in place.links if row[0] in ids]
        self.stubs = [(place.rooms[k], d, w, o) for k, d, w, o in place.stubs if k in ids]
        self.water_mouths = water_mouths(place, storey)
        ribs = [(a, b, s) for a, b, s in place.ribs if a in ids]
        self.ribs = ribs_at_mouths(ribs, self.water_mouths)
        self.mouth_ribs = {moved for (_a, _b, line), (_c, _d, moved) in zip(ribs, self.ribs, strict=True) if moved != line}
        self.blocks = blocks(place, self.members)
        self.lines = [tuple(p[i]) + tuple(p[i + 1]) for _, _, _, p in self.links for i in range(len(p) - 1)]
        self._guarded = None
        self.way_rooms = {row[0] for row in place.vertical}
        self.walked = {k for a, b, _w, _p in self.links for k in (a, b)} | {r.id for r, _d, _w, _o in self.stubs}
        self.kept_seats = kept_seats(place, storey)
        self.approaches = approaches(place, storey)
        self.approach_lines = [(*p, *q) for _r, points in self.approaches for p, q in pairwise(points)]
        self.collars = collars(place, storey)
        self.kept_collars = collars(place, storey, kept=True)
        self.lines += [line for r, d, _w, o in self.stubs for line in stub_lines(r, d, self.past(r, o, d))]
        self.lines += [mouth_line(r, d) for r, d, _w, o in self.stubs if self.end(r, o, d) == R.OPEN_END]
        self.passages = [(place.rooms[k], foot, head, (0.0, 1.0)) for k, _far, foot, head in getattr(place, "passages", []) if k in ids]
        self.stepped = {(foot, head) for _k, _far, foot, head in getattr(place, "stepped", ())}
        self.hidden_landings = [
            (place.rooms[k], foot, head, (0.0, 1.0))
            for k, far, foot, head in getattr(place, "hidden_landings", ())
            if k in ids and (k, far, foot, head) not in place.passages
        ]
        self.lines += [passage_line(foot, head, span) for _r, foot, head, span in self.passages]
        lipped = {(foot, head) for _k, _far, foot, head in getattr(place, "lips", ())}
        self.lips = [lip_side(r, foot, head) for r, foot, head, _span in self.passages if (foot, head) in lipped]
        self.cuts = [(place.rooms[k], d, "secret", o) for k, d, o in cut[0]] if cut is not None else []
        self.cut_box, self.cut_far = (cut[1], np.atleast_1d(np.array(cut[2], int))) if cut is not None else (None, None)
        self.cut_held = {frozenset(pair): side for *pair, side in (cut[3] if cut is not None and len(cut) > 3 else ())}
        pairs = [frozenset((k, far)) for k, far, _foot, _head in getattr(place, "passages", []) if k in ids]
        self.passage_planes = {(row[1], row[2]): self.cut_held[pair] for row, pair in zip(self.passages, pairs, strict=True) if pair in self.cut_held}
        for (foot, head), (axis, at, sign) in self.passage_planes.items():
            t = min(max((at - foot[axis]) / ((head[axis] - foot[axis]) or 1.0), 0.0), 1.0)
            kept = (0.0, t) if (head[axis] - foot[axis]) * sign > 0 else (t, 1.0)
            self.lines[self.lines.index(passage_line(foot, head))] = passage_line(foot, head, kept)
        self.necks, self.neck_returns, self.worked_corners = necks(place, storey), ([], []), []
        if self.worked:
            self.dress_necks()
        self.ways_seated = all(anchor.get("seated") for (k, _d), anchor in getattr(place, "way_spots", {}).items() if k in ids)
        self.crowns = self.shown_crowns(crowns(place, storey)) if self.worked else crowns(place, storey)
        self.dressed_heads = dressed_heads(self) if self.worked else {}
        self.prepared = [prepared_side(r, side) for r in self.members if r.owner == "natural" for side in r.art_sides]
        self.prepared += [stretch for side, windows, _half in self.necks for stretch in framed_stretches(side, windows)]
        self.secret_lines = [line for k, d, _, o in place.secrets if k in ids for line in stub_lines(place.rooms[k], d, self.past(place.rooms[k], o, d))]
        self.cut_paths = [(r, place.rooms[o], R.walking_path(r, place.rooms[o])) for r, d, _w, o in self.cuts if self.beside_shell(r, o, d)]
        self.cut_lines = [line for r, d, _w, o in self.cuts for line in stub_lines(r, d, self.past(r, o, d))]
        ways = self.stubs + self.cuts
        self.mouths = [(r, d, R.across(place, r.id, o, d)) for r, d, _w, o in ways if self.end(r, o, d) == R.OPEN_END]
        self.openings = [s for s in (into_built(place, r.id, o, d) for r, d, _w, o in ways) if s is not None]
        self.openings += [side for k, _other, side, _at in passage_openings(place) if k in ids]
        holed = [(r, d, o) for r, d, _w, o in ways if holes_through.covers(isles.of(self), *R.side_point(r, d), d)]
        self.unwalled = [side for side in self.openings if side not in [into_built(place, r.id, o, d) for r, d, o in holed]]
        self.holed_lines = {line for r, d, o in holed for line in [*stub_lines(r, d, self.past(r, o, d)), *([mouth_line(r, d)] if self.end(r, o, d) == R.OPEN_END else [])]}
        blind = [(r, d, self.past(r, o, d)) for r, d, _w, o in ways if self.end(r, o, d) == R.OUT_END and not self.beside_shell(r, o, d)]
        self.way_ends = [way_end(r, d, past) for r, d, past in blind]
        self.blind_ends = [(R.side_point(r, d), d, end_half(r), past) for r, d, past in blind]
        self.shaft = shaft_edge.ShaftEdge(place.open_over(storey))
        self.void_ledges = void_ledges(self)
        self.lofts = lofts(self, ways)
        self.mouth_lines = [line for step, side, _box, _height in self.water_mouths for line in (side, mouth_back(step, side))]

    def end(self, r, other, direction):
        return R.end_of(self.place, r.id, other, direction)

    def past(self, r, other, direction):
        return way_past(self.place, r, other, direction)

    def beside_shell(self, r, other, direction):
        return opens_across(self.place, r, other, direction)

    def kept(self, name, make):
        """What `make`() gives, made once a field: the field alone holds it, never its place or its rooms, whose pickle names a kept task."""
        if name not in self._kept:
            self._kept[name] = make()
        return self._kept[name]

    @property
    def shapes(self):
        return self.kept("shapes", lambda: Shapes(self))

    def way_radius(self, r):
        """The radius of a narrow way of room `r`, one a folk and size of room (rooms.Room.way)."""
        return self.kept(("way", r.folk, r.big, r.tight, r.passage), lambda: r.way)

    def near_lines(self, px, py, lines):
        """The distance from plan points to the nearest of `lines` [(x0, y0, x1, y1)]; 1e9 where there are none."""
        table = segments(lines)
        return in_blocks(lambda x, y: nearest(segment_rows, table, x, y), px, py)

    def clearance(self, px, py):
        """0 on a walking line or a room's middle, 1 where the wall may wander whole."""
        return in_blocks(self.fade, px, py)

    def fade(self, x, y):
        """clearance() of a block of points."""
        far = np.minimum(nearest(segment_rows, self.shapes.lines, x, y), nearest(ring_rows, self.shapes.middles, x, y))
        t = np.clip((far - CLEAR_FROM) / (CLEAR_TO - CLEAR_FROM), 0.0, 1.0)
        return t * t * (3 - 2 * t)

    def apart(self, x, y):
        """How far a block of points lies past the inner part of each of the storey's rooms, a row a room."""
        cx, cy, hx, hy = self.shapes.inner
        return np.hypot(np.maximum(np.abs(x - cx) - hx, 0), np.maximum(np.abs(y - cy) - hy, 0))

    def lent(self, x, y):
        """How much of its share in the storey's blends each room keeps at a block of points, a row a room: all of it, but a room of worked
        stone less the farther it lies past the nearest room, none from worked.LENDS on."""
        if not self.worked:
            return 1.0
        cx, cy, hx, hy = self.shapes.plans
        past = np.maximum(np.maximum(np.abs(x - cx) - hx, np.abs(y - cy) - hy), 0.0)
        return np.where(self.shapes.is_worked, worked.lent(past - past.min(axis=0)), 1.0)

    def weights(self, x, y):
        """How much each of the storey's rooms weighs in its finish at a block of points, a row a room."""
        return 1.0 / (self.apart(x, y) ** 4 + 1.0) * self.lent(x, y)

    def height_weights(self, x, y):
        """The same in its heights."""
        out = self.apart(x, y)
        return 1.0 / (out * out + 1.0) ** 2 * self.lent(x, y)

    def stone_weights(self, px, py):
        """The same in its stone's colours, at plan points."""
        return in_blocks(self.height_weights, px, py)

    def blended(self, px, py, name):
        """A Finish field `name` at plan points: the nearest rooms' finishes, blended over a few units."""
        return self.blends(px, py, (name,))[0]

    def blends(self, px, py, names):
        """blended() of each of `names`, a row each."""
        return in_blocks(lambda x, y: self.finishes(x, y, names), px, py)

    def finishes(self, x, y, names):
        """blends() of a block of points, each name's row made once a block."""
        at = block_of(x, y)
        missing = [name for name in names if (name, at) not in self._finishes]
        if missing:
            for name, row in zip(missing, self.made_finishes(x, y, missing), strict=True):
                self._finishes[name, at] = row
        return np.stack([self._finishes[name, at] for name in names])

    def made_finishes(self, x, y, names):
        """finishes() made."""
        weights = self.weights(x, y)
        total = running(weights)
        out = [running(weights * self.kept(("finish", name), lambda name=name: columns([getattr(FINISHES[r.form], name) for r in self.members], 1)[0])) / total
               for name in names]
        if self.prepared:
            share = np.exp(-(nearest(segment_rows, self.shapes.prepared, x, y) / PREPARED_REACH) ** 2)
            out = [value * (1.0 - share) + share * getattr(FINISHES["finished"], name) for value, name in zip(out, names, strict=True)]
        if self.worked:
            share = worked.eased(worked.past(self.shapes.worked, x, y))
            out = [value * (1.0 - share) + share * getattr(FINISHES[worked.FORM], name) for value, name in zip(out, names, strict=True)]
        return out

    def grid_origin(self):
        xs, ys = self.grid()
        return float(xs[0]), float(ys[0])

    def dress_necks(self):
        """The storey's necks with their openings off the grid's own lines (worked.boxed()), what of their bands stands out of the walls of the
        rooms that keep their size, and those rooms' corners (worked.standing_out())."""
        origin = self.grid_origin()
        self.necks = [(side, [worked.boxed(window, (side[0] == side[2], side[1] == side[3]), origin) for window in windows], half)
                      for side, windows, half in self.necks]
        standing = [worked.standing_out(self.necks, self.whole, origin, self.unfound(cut)) for cut in (False, True)]
        self.neck_returns, self.worked_corners = [boxes for boxes, _corners in standing], standing[1][1]
        for box in self.worked_openings(worked.WALL) + self.built_openings():
            self.worked_corners += [(x, y) for x in (box[0], box[2]) for y in (box[1], box[3])]

    def built_openings(self, cut=True):
        """What the open_ways() of the rooms that keep their size open in the rock up to a built room's own wall, BUILT_PAST into it: on the side's line itself the
        outline has no point of the hollow to turn at, and an opening as narrow as its door closed to a wedge."""
        if not self.whole:
            return []
        framed = framed_by_side(self.place)
        ways = [way for way in self.open_ways(cut) if way[2] is not None
                and frozenset((way[0], way[2].id)) not in self.cut_held and into_built(self.place, way[0], way[2].id, way[1]) is not None]
        return worked.openings_of(self.place.rooms, ways, lambda *side: window_of(framed, *side), worked.BUILT_PAST, self.grid_origin())

    def built_spans(self, side):
        """[(from, to)] along the side (x0, y0, x1, y1) of a built room what the built_openings() open in it, in order."""
        a = 1 if side[0] == side[2] else 0
        line, lo, hi = side[1 - a], min(side[a], side[a + 2]), max(side[a], side[a + 2])
        return sorted((max(box[a], lo) - lo, min(box[a + 2], hi) - lo) for box in self.built_openings()
                      if box[1 - a] < line < box[3 - a] and box[a + 2] > lo and box[a] < hi)

    def open_ways(self, cut=True):
        """level_ways() of the storey as the tiles draw them, with those the field has cut (`cut`) too."""
        own = {(r.id, tuple(d), str(o)) for r, d, _w, o in self.cuts} if cut else set()
        return level_ways(self.place, self.storey, [row for row in self.place.secrets if (row[0], tuple(row[1]), str(row[3])) in own])

    def unfound(self, cut=True):
        """Where the level ways that are not of open_ways() cross their rooms' sides."""
        own = {(r.id, tuple(d), str(o)) for r, d, _w, o in self.cuts} if cut else set()
        return [R.side_point(self.place.rooms[k], step) for k, step, _word, o in self.place.secrets
                if self.place.rooms[k].storey == self.storey and (k, tuple(step), str(o)) not in own]

    def shown_crowns(self, rows):
        """The crowns() `rows` without those of the ways into or out of a room of worked stone that are not of open_ways()."""
        walls = [(r.centre, r.half) for r in self.worked]
        shut = [(x, y) for x, y in self.unfound() if any(abs(x - cx) < hx + 1e-3 and abs(y - cy) < hy + 1e-3 for (cx, cy), (hx, hy) in walls)]
        return [row for row in rows for box in [row[0]]
                if not any(abs((box[0] + box[2]) / 2.0 - x) + abs((box[1] + box[3]) / 2.0 - y) < 1e-6 for x, y in shut)]

    def worked_openings(self, out, cut=True):
        """What the open_ways() of the rooms that keep their size open in the rock of their sides, `out` past them (worked.openings_of()), a way
        held shut past its side (secrets.field_with()) no further than that."""
        if not self.whole:
            return []
        framed, found = framed_by_side(self.place), []
        for way in self.open_ways(cut):
            held = self.cut_held.get(frozenset((way[0], way[2].id))) if way[2] is not None else None
            for box in worked.openings_of(self.place.rooms, [way], lambda *side: window_of(framed, *side), out, self.grid_origin()):
                kept = box if held is None else worked.short_of(box, *held)
                found += [] if kept is None else [kept]
        return found

    def worked_off(self, px, py):
        """How far plan points lie past the sides of the nearest room of worked stone (worked.past()); FAR where the storey has none."""
        if not self.worked:
            return np.full(np.shape(px), FAR)
        return in_blocks(lambda x, y: worked.past(self.shapes.worked, x, y), px, py)

    def in_worked(self, x, y, d, ways, cut):
        """The field `d` with the rooms that keep their size in it (worked.walled()): open where their level ways cross their sides, where the
        hollows of `ways` run, and where a pit, a chasm, an open shaft, a vault or a way that stays where it stands opens the rock."""
        shapes = self.shapes
        opened = np.minimum.reduce([nearest(rect_rows, table, x, y) for table in
                                    (shapes.seats, shapes.joins, shapes.over, shapes.mouths, shapes.vaults)])
        for rows in (*ways, shapes.apart(x, y)):
            opened = np.minimum(opened, np.minimum.reduce(rows, axis=0, initial=FAR))
        for hollow in [lambda x, y: nearest(ring_rows, shapes.pits, x, y), *shapes.ovals, *shapes.chasms,
                       *(lambda x, y, sides=sides: inside_line(sides, x, y) for sides in shapes.halls_within)]:
            opened = np.minimum(opened, hollow(x, y))
        if self.shaft:
            opened = np.minimum(opened, self.shaft.read(x, y))
        return worked.walled(worked.past(shapes.whole, x, y), d, opened, nearest(rect_rows, shapes.worked_open[cut], x, y),
                             nearest(rect_rows, shapes.worked_ways[cut], x, y))

    def tunnelled(self, px, py):
        return in_blocks(self.tunnels, px, py)

    def tunnels(self, x, y):
        weights = self.weights(x, y)
        bore, bowl = self.kept("bores", lambda: columns([(r.bore, r.bowl) for r in self.members], 2))
        inside = weights * (bore > 0)
        within = np.maximum(running(inside), 1e-12)
        return np.stack([running(inside) / running(weights), running(inside * bore) / within / 2, running(inside * bowl) / within])

    def bent(self, px, py):
        """(x, y) of the plan points read through the wander."""
        return in_blocks(lambda x, y: np.stack(self.wander(x, y, self.fade(x, y), *self.finishes(x, y, ("wander", "fine")))), px, py)

    def wander(self, x, y, fade, share, fine):
        """bent() of a block of points, from their clearance() and their finishes."""
        we, wn = face_line.warp(x, y)
        s = self.seed
        fx = (value_noise(x / 7.3 + s, y / 7.3 + 3.1) - 0.5) * 2
        fy = (value_noise(x / 7.3 + 11.9, y / 7.3 + s) - 0.5) * 2
        return x + fade * (fine * fx - share * we), y + fade * (fine * fy - share * wn)

    def shape(self, r):
        """Room `r`'s hollow, which depends on the room, whether a level way meets it, and the seed alone: (True, x, y, radius, 0, 0) a circle, or (False, x, y, half width,
        half depth, corner) a rounded rectangle."""
        made = self._shapes.get(r.id)
        if made is None:
            made = self._shapes[r.id] = self.make_shape(r)
        return made

    def make_shape(self, r):
        """shape() made. A tight passage is no wider than its ways (Room.way): they melt into it by a quarter of its finish's melt either
        side (smin()), which its own hollow leaves them where it has any."""
        cx, cy = r.centre
        hx, hy = r.half
        f = FINISHES[r.form]
        s = self.seed
        if r.trunk and r.bore:
            return trunk_hollow.shape(r)
        bore = (r.tight or r.passage > 0) and not (r.chamber or r.small)
        share = min((r.way - (f.melt / 4.0 if r.id in self.walked else 0.0)) / min(hx, hy) if bore else own_share(r, f) * r.size.plan, PLAN_MOST)
        jitter = 0.0 if bore else f.jitter
        grow = 1.0 + jitter * 0.16 * (float(value_noise(np.array(cx / 3.7 + 1.3), np.array(cy / 3.7 + 2.9))) - 0.5) * 2
        ox = jitter * (float(value_noise(np.array(cx / 5.1 + s), np.array(cy / 5.1))) - 0.5) * 1.6
        oy = jitter * (float(value_noise(np.array(cx / 5.1), np.array(cy / 5.1 + s))) - 0.5) * 1.6
        if worked.is_worked(r) and r.shape == "circle":
            return True, cx, cy, min(hx, hy) - RIB_HALF, 0.0, 0.0
        if worked.keeps_size(r):
            return False, cx, cy, hx - worked.WALL, hy - worked.WALL, 0.0
        if r.shape == "circle":
            return True, cx, cy, min(hx, hy) * 0.78, 0.0, 0.0
        if r.bore:
            return True, cx, cy, r.bore / 2, 0.0, 0.0
        across = min(hx, hy) * share * grow
        # a long room is as wide as a short one and runs its length, its ends kept off the neighbours
        wide = hx - END_MARGIN * (1 - share) if hx > hy * 1.2 else hx * share * grow
        tall = hy - END_MARGIN * (1 - share) if hy > hx * 1.2 else hy * share * grow
        wide, tall = max(wide, across), max(tall, across)
        if holds_its_ways(r) and r.id in self.way_rooms:
            wide, tall = max(wide, hx - WAY_ROOM_IN), max(tall, hy - WAY_ROOM_IN)
            across = min(wide, tall)
        elif r.wide:
            x0, y0, x1, y1 = hall_box(r, self.members)
            return False, (x0 + x1) / 2.0, (y0 + y1) / 2.0, (x1 - x0) / 2.0, (y1 - y0) / 2.0, min(x1 - x0, y1 - y0) / 2.0 * f.corner
        return False, cx + ox, cy + oy, wide, tall, across * f.corner

    def vast(self, x, y, fade):
        """The hollow past the rooms of a vast place at a block of points, in rock round every room not of it, `fade` their clearance(); None
        where the storey has none."""
        if not self.reaching:
            return None
        wx = fade * (VAST_WANDER * (value_noise(x / 31.0 + 3.7, y / 31.0) - 0.5) * 2 + VAST_FINE * (value_noise(x / 9.0, y / 9.0 + 1.9) - 0.5) * 2)
        wy = fade * (VAST_WANDER * (value_noise(x / 31.0, y / 31.0 + 8.3) - 0.5) * 2 + VAST_FINE * (value_noise(x / 9.0 + 6.1, y / 9.0) - 0.5) * 2)
        out = rect_rows(self.shapes.reaches, x + wx, y + wy)
        for own, others in self.shapes.halls:
            out[own] = np.maximum(out[own], VAST_KEEP - nearest(rect_rows, others, x, y))
        return np.minimum.reduce(out, axis=0)

    def __call__(self, px, py):
        return in_blocks(self.read, px, py)

    def read(self, x, y):
        """The field at a block of points, made once a block: a built storey asks for the same points again."""
        at = block_of(x, y)
        got = self._read.get(at)
        if got is None:
            got = self._read[at] = self.made_read(x, y)
        return got.copy()

    def made_read(self, x, y):
        """read() made. A patch's cut is eased out to the tiles' own field over CUT_BLEND in from its edges, but its far
        end, the way's own."""
        base = self.common(x, y)
        own = self.cut_into(x, y, base, False) if self.tiles is None else self.tiles.read(x, y)
        if self.cut_box is None:
            return own
        cut = self.cut_into(x, y, base, True)
        return own + self.cut_share(x, y, cut - own)

    def cut_share(self, x, y, of=1.0):
        """`of` times how far plan points are the patch's own (1) and not the tiles' (0): eased over CUT_BLEND in from its edges, but its far ends."""
        x0, y0, x1, y1 = self.cut_box
        edges = [x - x0, y - y0, x1 - x, y1 - y]
        for far in self.cut_far:
            edges[far] = np.full(np.shape(x), 1e9)
        share = np.clip(np.minimum.reduce(edges) / CUT_BLEND, 0.0, 1.0)
        return of * share * share * (3.0 - 2.0 * share)

    def distance(self, px, py, cut):
        """The field at plan points, its hidden ways cut (`cut`) or not, as the tiles have it."""
        if self.tiles is not None and not cut:
            return self.tiles.distance(px, py, False)
        return in_blocks(lambda x, y: self.cut_into(x, y, self.common(x, y), cut), px, py)

    def without_shaft(self):
        """The storey's field with its open shaft left rock."""
        other = copy.copy(self)
        other.shaft, other.tiles = shaft_edge.ShaftEdge([]), None
        other._read, other._finishes = {}, {}
        return other

    def common(self, x, y):
        """(bent points, the field up to its ways out) of a block of points: what the field is with its hidden ways cut or not; cut_into()
        goes on from it."""
        shapes = self.shapes
        fade = self.fade(x, y)
        finishes = self.finishes(x, y, ("wander", "fine", "column") if shapes.columnar else ("wander", "fine"))
        qx, qy = self.wander(x, y, fade, *finishes[:2])
        d = np.minimum(nearest(ring_rows, shapes.rounds, qx, qy), nearest(rect_rows, shapes.rects, qx, qy))
        if shapes.columnar:
            d = d + fade * finishes[2] * column_ribs(qx, qy)
        d = melted(d, shapes.links(qx, qy), shapes.link_melts)
        d = melted(d, ring_rows(shapes.blocks, qx, qy), [MELT_WIDE] * len(self.blocks))
        d = melted(d, shapes.approaches(qx, qy), shapes.approach_melts)
        d = melted(d, rect_rows(shapes.seats, x, y), [MELT_WIDE] * len(self.kept_seats))
        d = melted(d, rect_rows(shapes.collars, x, y), [MELT_WIDE] * len(self.collars))
        d = melted_near(d, [*ring_rows(shapes.pits, x, y), *(hollow(x, y) for hollow in shapes.ovals)], MELT_WIDE)
        d = melted_near(d, [*rect_rows(shapes.joins, qx, qy), *(hollow(qx, qy) for hollow in shapes.chasms)], MELT_WIDE)
        d = np.minimum(d, nearest(rect_rows, shapes.over, x, y))
        d = np.minimum(d, nearest(rect_rows, shapes.mouths, x, y))
        if self.shaft:
            d = np.minimum(d, self.shaft.read(x, y))
        d = np.minimum(d, nearest(rect_rows, shapes.vaults, qx, qy))
        for sides in shapes.halls_within:
            d = np.minimum(d, inside_line(sides, qx, qy))
        far = self.vast(x, y, fade)
        if far is not None:
            d = smin(d, far, VAST_MELT)
        d = melted(d, shapes.stubs(qx, qy), shapes.stub_melts)
        return qx, qy, melted(d, shapes.passage_rows(qx, qy, x, y), shapes.passage_melts)

    def neck_rock(self, px, py):
        """How deep each point stands in the rock of the storey's necks (necks()): positive inside a band and outside its openings. The
        field's last word on a framed side: a way up or down's collar never opens it (cut_into()) and none is seated in it (ways.seat())."""
        return in_blocks(lambda x, y: self.necked(x, y, True), px, py)

    def neck_swell(self, x, y):
        """How much thicker a neck's band stands than its frame asks, as uneven as its rooms' rock wanders (Finish.wander: a cut hall's runs
        straight): nothing round its openings, round the openings of the seated ways (collars()) and off the walking lines, all of it SWELL_TO
        units past them. ways.seat() keeps a way off the band as its frame asks it (off_necks()), which the swell never closes. The field
        seat() reads has none: a way is seated by the hollow its rooms open, and the swell then stands off it."""
        if not len(self.necks) or not self.ways_seated:
            return 0.0
        clear = np.minimum(nearest(rect_rows, self.shapes.windows, x, y), nearest(segment_rows, self.shapes.lines, x, y) - WALK_CLEAR)
        clear = np.minimum(clear, nearest(rect_rows, self.shapes.collars, x, y))
        share = np.clip((clear - SWELL_FROM) / (SWELL_TO - SWELL_FROM), 0.0, 1.0)
        rough = 0.65 * value_noise(x / 2.7 + self.seed, y / 2.7 + 1.9) + 0.35 * value_noise(x / 1.2 + 6.1, y / 1.2 - self.seed)
        if self.worked:
            share = share * (1.0 - worked.eased(worked.past(self.shapes.worked, x, y)))
        return share * share * (3.0 - 2.0 * share) * SWELL * self.finishes(x, y, ("wander",))[0] * np.clip(rough * 1.5 - 0.2, 0.0, 1.0)

    def necked(self, x, y, cut):
        """neck_rock() of a block of points."""
        band = self.shapes.neck_halves + self.neck_swell(x, y) - segment_rows(self.shapes.neck_sides, x, y)
        if self.whole and len(self.necks):
            beside = -lowest(np.full(band.shape, FAR), rect_rows(self.shapes.returns[cut], x, y), self.shapes.return_of[cut])
            band = np.where(worked.past(self.shapes.whole, x, y) <= 0.0, np.minimum(band, beside), band)
        lowest(band, rect_rows(self.shapes.windows, x, y), self.shapes.window_of)
        return np.maximum.reduce(band, axis=0, initial=-FAR)

    def cut_into(self, x, y, base, cut):
        """The field of a block of points, its hidden ways cut (`cut`) or not, from common()'s `base`; `base` is read, never changed."""
        qx, qy, d = base
        shapes = self.shapes
        open_ways = [shapes.stubs(x, y), shapes.passage_rows(x, y, x, y)]
        ribs, straight = shapes.ribs, shapes.mouth_ribs
        if cut:
            hidden, melts = shapes.hidden
            rows = np.array(hidden(x, y))
            for (axis, at, sign), own, _ribs in shapes.held:
                rows[own] = np.where(past_plane((axis, at, sign), x, y), FAR, rows[own])
            open_ways.append(rows)
            d = melted(d, open_ways[-1], melts)
            ribs, straight = shapes.ribs_cut, shapes.mouth_ribs_cut
        d = np.maximum(d, RIB_HALF - nearest(segment_rows, ribs, qx, qy))
        d = np.maximum(d, RIB_HALF * 0.6 - nearest(segment_rows, ribs, x, y))
        d = np.maximum(d, RIB_HALF - nearest(segment_rows, straight, x, y))
        for (axis, at, sign), _own, kept in shapes.held if cut else ():
            rib = np.maximum(RIB_HALF - nearest(segment_rows, kept, qx, qy), RIB_HALF * 0.6 - nearest(segment_rows, kept, x, y))
            d = np.where(past_plane((axis, at, sign), x, y), np.maximum(d, rib), d)
        d = np.maximum(d, RIB_HALF - nearest(rect_rows, shapes.open, qx, qy))
        for rows in open_ways:
            d = np.minimum(d, np.minimum.reduce(rows, axis=0, initial=FAR))
        d = np.minimum(d, nearest(segment_rows, shapes.guarded, x, y) - WALK_CLEAR)
        d = np.minimum(d, nearest(rect_rows, shapes.collars, x, y))
        if self.whole:
            d = self.in_worked(x, y, d, [open_ways[1], *(rows[shapes.paths_apart] for rows in open_ways[2:])], cut)
        d = np.maximum(d, self.necked(x, y, cut))
        d = np.minimum(d, nearest(rect_rows, shapes.kept_collars, x, y))
        d = np.maximum(d, -self.shut(x, y))
        return np.minimum(d, nearest(rect_rows, shapes.built_open[cut], x, y)) if self.whole else d

    def shut(self, x, y):
        """Negative where a built room keeps the cave out at plan points (shut_by())."""
        alone = self.kept("shut_alone", lambda: rects([(*b.centre, *b.half, 0.01) for b, _level, passing in self.beside_built if not passing]))
        out = nearest(rect_rows, alone, x, y)
        out = np.minimum(out, nearest(rect_rows, self.kept("shut_over", lambda: rects(over_halls(self))), x, y))
        for row in self.passed:
            out = np.minimum(out, shut_by(x, y, *row))
        return out

    def guarded(self):
        """The walking lines a rib or a built room would close: they are kept open whatever stands there, because an exit is always walkable."""
        if self._guarded is None:
            self._guarded = []
            ribs = segments([row[2] for row in self.ribs])
            for line in [line for line in self.lines if line not in self.holed_lines]:
                n = max(2, int(np.hypot(line[2] - line[0], line[3] - line[1]) / 0.5) + 1)
                x, y = np.linspace(line[0], line[2], n), np.linspace(line[1], line[3], n)
                near = (nearest(segment_rows, ribs, x, y) < RIB_HALF + WALK_CLEAR).any()
                for r in self.built:
                    (cx, cy), (hx, hy) = r.centre, r.half
                    near = near or ((np.abs(x - cx) < hx + WALK_CLEAR) & (np.abs(y - cy) < hy + WALK_CLEAR)).any()
                if near:
                    self._guarded.append(line)
        return self._guarded

    def soften(self, loop):
        """The outline evened out: all of the smoothing in natural rock, little in dug rock, so its corners stay corners; none by a side a way
        crosses into a built room, whose corners are the opening's own edges."""
        share = self.blended(loop[:, 0], loop[:, 1], "soft")
        if self.openings:
            share = share * np.clip(self.near_lines(loop[:, 0], loop[:, 1], self.openings) / CUT_KEEP - 1.0, 0.0, 1.0)
        share = share[:, None]
        return loop * (1 - share) + outline.smooth(loop) * share

    def grid(self, margin=CELL):
        xs_, ys_ = [], []
        for r in self.members:
            (cx, cy), (hx, hy) = r.centre, r.half
            xs_ += [cx - hx - r.reach.get("w", 0.0), cx + hx + r.reach.get("e", 0.0)]
            ys_ += [cy - hy - r.reach.get("s", 0.0), cy + hy + r.reach.get("n", 0.0)]
        for x0, y0, x1, y1 in chasms.cells(self):
            xs_ += [x0, x1]
            ys_ += [y0, y1]
        xs = np.arange(min(xs_) - margin, max(xs_) + margin + STEP, STEP)
        ys = np.arange(min(ys_) - margin, max(ys_) + margin + STEP, STEP)
        if self.window is not None:     # the same grid points, round the window only; it starts on a point of the coarser grids too (mesh.build())
            x0, y0, x1, y1 = self.window
            xs, ys = within(xs, x0, x1), within(ys, y0, y1)
        return xs, ys


GRID = 1.0
ALIGN = 2 * int(GRID / STEP)


def within(values, lo, hi):
    """`values` (an even grid) from lo to hi, its first one a multiple of ALIGN points from the grid's first."""
    first = max(0, int(np.floor((lo - values[0]) / STEP)) // ALIGN * ALIGN)
    last = min(len(values), int(np.ceil((hi - values[0]) / STEP)) + 2)
    return values[first:max(last, first + 2)]
