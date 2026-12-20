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
  built    the shell stays out of a room whose builder's kit stays, but for the way into it
  ends     where a way leaves the shell its wall never stands across it: into a built room beside it the wall is left out along their
           shared side (openings()), and a way out's flat end stands upright (way_ends()). The built room draws no side there (the way's
           edge is the shell's gap), so the shell closes its rock along the rest of that side itself: the wall's cut ends stand upright on
           the side, and a flat face of the rock (a jamb, mesh.jambs()) stands over the whole side up to the built room's ceiling, cut only
           by the way's hollow. A room under the open sky is no built room: the rock ends there on its own wandering edge, and a way into it
           is a round mouth through that edge (stub(), rooms.end_of())"""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from bake.land import face_line
from bake.cave_shell import outline
from bake.cave_shell import rooms as R
from bake.cave_shell.rooms import CELL
from bake.cave_shell.ways import SEAT_CLEAR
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
    how high its broken roof's slabs have fallen out (mesh.roof_field())."""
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


FINISHES = {"natural": Finish(0.55, 1.10, 0.80, 0.68, 0.44, 1.00, 2.0, 1.00),
            "rough": Finish(0.12, 0.25, 0.30, 0.62, 0.40, 0.25, 0.7, 0.35),
            "finished": Finish(0.03, 0.06, 0.12, 0.70, 0.40, 0.05, 0.3, 0.10),
            "burrow": Finish(0.30, 0.75, 0.55, 0.70, 0.46, 0.60, 1.6, 1.00, rise=0.2, lump=1.7),
            "tree": Finish(0.35, 0.40, 0.95, 0.66, 0.42, 0.50, 1.8, 1.00, rise=1.6, lump=0.35),
            "columnar": Finish(0.10, 0.12, 0.25, 0.66, 0.42, 0.30, 1.0, 0.15, rise=1.3, lump=0.3, column=0.7),
            "water-worn": Finish(0.70, 0.15, 0.95, 0.68, 0.48, 0.70, 2.4, 1.00, rise=0.8, lump=0.2, notch=0.45),
            "collapsed": Finish(0.60, 1.60, 0.30, 0.70, 0.42, 1.30, 1.4, 1.00, rise=0.9, lump=1.5, slab=0.9)}
ROUND_FORMS = ("natural", "burrow", "tree", "columnar", "water-worn", "collapsed")
PLAN_MOST = 0.95                # the most of its cell's half a hollow takes, whatever its folk: a rib stays beside it
WAY_CHAMBERS = 4.0              # radius of a way between two natural chambers
WAY_NARROW = 2.6                # radius of any other way
MELT_WIDE = 3.5
BLOCK_RADIUS = 5.5              # the hollow at the middle of four rooms joined all round
RIB_HALF = 0.8                  # half a rock rib's thickness
WAY_ROOM_IN = 0.5      # units a room with a way up or down keeps its hollow in from its sides
WALK_CLEAR = 1.3       # units of hollow always kept either side of a walking line
CLEAR_FROM, CLEAR_TO = 0.8, 3.6  # units off a walking line: no wander at the first, the whole at the second
CUT_BLEND = 2.0                 # units in from a hidden way's patch's edges over which its cut eases out to the tiles' field (StoreyField)
STUB_PAST = 1.2                 # units a way out reaches past the room's side, ended flat (behind the frame or kit wall it meets)
MASSIF_GROW = 1.0
EDGE_OUT = 1.5
MOUTH_REACH = MASSIF_GROW + EDGE_OUT
OPEN_CORNER = 2.0
PREPARED_REACH = 2.4            # units round the middle of a side bearing wall art over which the rock is dressed flat (a prepared face)
PREPARED_SPAN = 0.7             # the share of the side it runs along
VAST_KEEP = 2.5                 # units of rock a vast hollow keeps round a room not of its place
VAST_MELT = 4.0
VAST_WANDER, VAST_FINE = 7.0, 2.2  # units of the far outline's large and small bays
END_MARGIN = 8.0                # units a long room's hollow keeps of its cell's half at each end, times (1 - share)


def outline_rect(px, py, x0, y0, x1, y1):
    """The distance to an axis rectangle (x0, y0, x1, y1), negative inside: a sharp one."""
    return rounded_rect(px, py, (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2, 0.01)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def rounded_rect(px, py, cx, cy, hx, hy, corner):
    corner = min(corner, hx, hy)
    qx, qy = np.abs(px - cx) - (hx - corner), np.abs(py - cy) - (hy - corner)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - corner


def segment(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    t = np.clip(((px - ax) * vx + (py - ay) * vy) / max(vx * vx + vy * vy, 1e-9), 0.0, 1.0)
    return np.hypot(px - ax - t * vx, py - ay - t * vy)


def way(px, py, ax, ay, bx, by, radius, square):
    """A way's hollow along one straight piece: a tube, or in dug rock a box with small corners."""
    if square and (abs(ax - bx) < 1e-6 or abs(ay - by) < 1e-6):
        return rounded_rect(px, py, (ax + bx) / 2, (ay + by) / 2, abs(ax - bx) / 2 + radius, abs(ay - by) / 2 + radius, radius * 0.3)
    return segment(px, py, ax, ay, bx, by) - radius


def stub_lines(room, direction):
    """The walking line of a way out of `room` as its straight pieces [(x0, y0, x1, y1)]: from its middle to where the way crosses its
    side (rooms.way_leg())."""
    points = R.way_leg(room, direction)
    return [(*p, *q) for p, q in zip(points[:-1], points[1:])]


def run(px, py, points, radius, square):
    """A way's hollow along the straight pieces between `points`."""
    out = np.full(np.shape(px), 1e9)
    for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
        out = np.minimum(out, way(px, py, ax, ay, bx, by, radius, square))
    return out


def through(room, direction, past):
    """The points of a way out of `room` from its middle through its crossing to `past` units beyond its side, square to the side from
    the crossing on."""
    points = R.way_leg(room, direction)
    (ax, ay), (bx, by) = points[-2], points[-1]
    end = (bx + direction[0] * past, by + direction[1] * past)
    if abs((bx - ax) * direction[1] - (by - ay) * direction[0]) < 1e-6:
        return points[:-1] + [end]
    return points + [end]


def stub(px, py, room, direction, end=R.OUT_END):
    """The hollow of a way out of `room`: along its walking line, ended flat STUB_PAST beyond the room's side; toward an open room a round
    mouth MOUTH_REACH beyond it, through the rock's whole edge."""
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    radius = WAY_NARROW * room.size.way
    if end == R.OPEN_END:
        return run(px, py, through(room, direction, max(MOUTH_REACH - radius, 0.0)), radius, False)
    tube = run(px, py, through(room, direction, STUB_PAST + radius), radius, room.form not in ROUND_FORMS)
    return np.maximum(tube, (px - bx) * dx + (py - by) * dy - STUB_PAST)


def mouth_line(room, direction):
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    return bx, by, bx + dx * MOUTH_REACH, by + dy * MOUTH_REACH


PASSAGE_PAST = 0.6     # units a side passage's hollow runs on past its foot and head, into the rooms' own


def passage_hollow(px, py, room, foot, head, span=(0.0, 1.0)):
    """The hollow of a side passage (FIX.795 step 3) of `room` from `foot` to `head` ((x, y, h), plan units), the share `span` of it: a
    way's tube along it, in dug rock its box (way()), PASSAGE_PAST longer at either end."""
    ax, ay, bx, by = passage_line(foot, head, span)
    dx, dy = bx - ax, by - ay
    n = max(float(np.hypot(dx, dy)), 1e-6)
    ux, uy = dx / n * PASSAGE_PAST, dy / n * PASSAGE_PAST
    return way(px, py, ax - ux, ay - uy, bx + ux, by + uy, WAY_NARROW * room.size.way,
               room.form not in ROUND_FORMS and (abs(dx) < 1e-6 or abs(dy) < 1e-6))


def passage_line(foot, head, span=(0.0, 1.0)):
    """(x0, y0, x1, y1): the stretch `span` (shares of the way from foot to head) of a side passage's line."""
    t0, t1 = span
    return (foot[0] + (head[0] - foot[0]) * t0, foot[1] + (head[1] - foot[1]) * t0,
            foot[0] + (head[0] - foot[0]) * t1, foot[1] + (head[1] - foot[1]) * t1)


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
    return tuple(out)


def inward(place, k, side):
    """The unit step (dx, dy) across `side` from the built room into shell room `k`."""
    x0, y0, x1, y1 = side
    (cx, cy) = place.rooms[k].centre
    if x0 == x1:
        return (1.0 if cx > x0 else -1.0, 0.0)
    return (0.0, 1.0 if cy > y0 else -1.0)


def way_end(room, direction):
    """The flat end (x0, y0, x1, y1) of a way out of `room`: across its walking line STUB_PAST past the room's side."""
    bx, by = R.side_point(room, direction)
    dx, dy = direction
    ex, ey = bx + dx * STUB_PAST, by + dy * STUB_PAST
    wide = WAY_NARROW * room.size.way + 0.6
    return (ex - abs(dy) * wide, ey - abs(dx) * wide, ex + abs(dy) * wide, ey + abs(dx) * wide)


def kept_seats(place, storey):
    """[(x, y, half width, half depth)] in plan units: the footprint of each way of the storey's shell rooms whose spot is kept
    (way_records.shell_spots() `stays`: a front stair, a way into a hand's space), SEAT_CLEAR round it: the hollow opens there, where
    the way stands, since ways.seat() never moves it into the hollow (it seats its arrow alone)."""
    from bake.cave_shell import ways
    out = []
    for (k, direction), anchor in sorted(getattr(place, "way_spots", {}).items()):
        room = place.rooms.get(k)
        if not anchor.get("stays") or room is None or room.storey != storey:
            continue
        box = ways.piece_box(direction, anchor, room) or ways.hole_box(anchor, room)
        if box is not None:
            x0, y0, x1, y1 = box
            out.append(((x0 + x1) / 2.0, (y0 + y1) / 2.0, (x1 - x0) / 2.0 + SEAT_CLEAR, (y1 - y0) / 2.0 + SEAT_CLEAR))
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


def link_radius(ra, rb):
    """(radius, melt, square) of the way between two shell rooms."""
    natural = ra.form in ROUND_FORMS and rb.form in ROUND_FORMS
    wide = natural and ra.chamber and rb.chamber
    radius = (WAY_CHAMBERS if wide else WAY_NARROW) * max(ra.size.way, rb.size.way)
    melt = MELT_WIDE if wide else min(FINISHES[ra.form].melt, FINISHES[rb.form].melt) + (0.0 if natural else 0.3)
    return radius, melt, ra.form not in ROUND_FORMS and rb.form not in ROUND_FORMS


def level_ways(place, storey):
    """[(shell room id, step, the room across or None, half the width of the shell's own hollow there, where it crosses the side)] of the
    level ways of `storey`'s shell rooms as the shell plans them: its links between shell rooms that share a side (both ends), its ways
    out and its hidden ways."""
    out = []
    for a, b, _kind, _path in place.links:
        ra, rb = place.rooms[a], place.rooms[b]
        side = R.shared_side(ra, rb)
        if ra.storey != storey or side is None or not (ra.shell and rb.shell):
            continue
        radius, at = link_radius(ra, rb)[0], R.crossing_of(ra, side)
        out.append((a, R.step_to(ra, side), rb, radius, at))
        out.append((b, R.step_to(rb, side), ra, radius, at))
    for k, step, _kind, other in list(place.stubs) + [(k, s, "secret", o) for k, s, _d, o in place.secrets]:
        r = place.rooms[k]
        if r.storey == storey:
            step = (int(step[0]), int(step[1]))
            out.append((k, step, place.rooms.get(str(other)), WAY_NARROW * r.size.way, R.side_point(r, step)))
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
        half = max(float(window.get("depth") or 0.0) / 2.0, RIB_HALF)
        across = o is not None and o.shell and o.storey == storey and R.shared_side(r, o) is not None and R.step_to(r, R.shared_side(r, o)) == step
        lo, hi = (cy - hy, cy + hy) if upright else (cx - hx, cx + hx)
        opens = sorted((at - w, at + w) for (up, on, at), w in spans.items() if up == upright and abs(on - line) < 1e-3 and at + w > lo and at - w < hi)
        mid = line if across else line - out_step * half
        a0, a1 = sorted((mid - half - NECK_PAST, mid + half + NECK_PAST)) if across else sorted((line + out_step * NECK_PAST, line - out_step * (2.0 * half + NECK_PAST)))
        row = ((mid, lo, mid, hi), tuple((a0, a, a1, b) for a, b in opens), half) if upright else ((lo, mid, hi, mid), tuple((a, a0, b, a1) for a, b in opens), half)
        if row not in seen:
            seen.add(row)
            out.append((row[0], list(row[1]), half))
    return out


def collar_field(px, py, box):
    x0, y0, x1, y1 = box
    hx, hy = (x1 - x0) / 2.0, (y1 - y0) / 2.0
    return rounded_rect(px, py, (x0 + x1) / 2.0, (y0 + y1) / 2.0, hx, hy, min(hx, hy) * 0.9)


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


def prepared_side(r, side):
    """The middle of room `r`'s side `side` (plan units): where its wall art stands."""
    (cx, cy), (hx, hy) = r.centre, r.half
    if side in ("north", "south"):
        y = cy + hy if side == "north" else cy - hy
        return (cx - hx * PREPARED_SPAN, y, cx + hx * PREPARED_SPAN, y)
    x = cx + hx if side == "east" else cx - hx
    return (x, cy - hy * PREPARED_SPAN, x, cy + hy * PREPARED_SPAN)


LEDGE_EPS = 0.01
LEDGE_LAP = 1.0


def void_seams(rects, lap=LEDGE_LAP):
    out = []
    for i, (ax0, ay0, ax1, ay1) in enumerate(rects):
        for bx0, by0, bx1, by1 in rects[i + 1:]:
            if abs(ax1 - bx0) < LEDGE_EPS or abs(ax0 - bx1) < LEDGE_EPS:
                x = ax1 if abs(ax1 - bx0) < LEDGE_EPS else ax0
                lo, hi = max(ay0, by0), min(ay1, by1)
                if hi - lo > LEDGE_EPS:
                    out.append((x - lap, lo, x + lap, hi))
            if abs(ay1 - by0) < LEDGE_EPS or abs(ay0 - by1) < LEDGE_EPS:
                y = ay1 if abs(ay1 - by0) < LEDGE_EPS else ay0
                lo, hi = max(ax0, bx0), min(ax1, bx1)
                if hi - lo > LEDGE_EPS:
                    out.append((lo, y - lap, hi, y + lap))
    return out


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
    return [(x0, y0, x1, y1) for x0, x1, y0, y1 in merged_ns] + merged_ew + void_seams(rects)


class StoreyField:
    """The field of one storey of a place, ready to be read at plan points."""

    def __init__(self, place, storey, seed=7.0, cut=None, window=None):
        """`cut` ([(room id, (dx, dy), other room)], the patch's box (x0, y0, x1, y1), which edge is its far end): a hidden way's patch (secrets.patches()), the storey's own field with that one way cut and
        all else read as the tiles read it (its walls meet theirs, its cap rolls down where theirs does; FIX.655: from a field of its own the
        vine veil's patch at 110035 stood off the tiles' walls and ran its cap flat past their rolled edge). `window` (x0, y0, x1, y1): grid()
        only round it."""
        self.place, self.storey, self.seed, self.window = place, storey, seed, window
        self.members = place.on(storey)
        self._shapes = {}
        self.reaching = any(r.reach for r in self.members)
        self.built = place.built_on(storey)
        self.open = place.open_on(storey)
        ids = {r.id for r in self.members}
        self.links = [row for row in place.links if row[0] in ids]
        self.stubs = [(place.rooms[k], d, w, o) for k, d, w, o in place.stubs if k in ids]
        self.ribs = [(a, b, s) for a, b, s in place.ribs if a in ids]
        self.blocks = blocks(place, self.members)
        self.lines = [tuple(p[i]) + tuple(p[i + 1]) for _, _, _, p in self.links for i in range(len(p) - 1)]
        self._guarded = None
        self.way_rooms = {row[0] for row in place.vertical}
        self.kept_seats = kept_seats(place, storey)
        self.collars = collars(place, storey)
        self.kept_collars = collars(place, storey, kept=True)
        self.lines += [line for r, d, _, _ in self.stubs for line in stub_lines(r, d)]
        self.lines += [mouth_line(r, d) for r, d, _w, o in self.stubs if self.end(r, o, d) == R.OPEN_END]
        self.passages = [(place.rooms[k], foot, head, (0.0, 1.0)) for k, _far, foot, head in getattr(place, "passages", []) if k in ids]
        self.lines += [passage_line(foot, head, span) for _r, foot, head, span in self.passages]
        self.necks = necks(place, storey)
        self.prepared = [prepared_side(r, side) for r in self.members if r.owner == "natural" for side in r.art_sides]
        self.prepared += [side for side, _windows, _half in self.necks]
        self.secret_lines = [line for k, d, _, _ in place.secrets if k in ids for line in stub_lines(place.rooms[k], d)]
        self.cuts = [(place.rooms[k], d, "secret", o) for k, d, o in cut[0]] if cut is not None else []
        self.cut_box, self.cut_far = (cut[1], cut[2]) if cut is not None else (None, None)
        self.cut_paths = [(r, place.rooms[o], R.walking_path(r, place.rooms[o])) for r, d, _w, o in self.cuts if self.beside_shell(r, o, d)]
        self.cut_lines = [line for r, d, _, _ in self.cuts for line in stub_lines(r, d)]
        ways = self.stubs + self.cuts
        self.mouths = [(r, d, R.across(place, r.id, o, d)) for r, d, _w, o in ways if self.end(r, o, d) == R.OPEN_END]
        self.openings = [s for s in (into_built(place, r.id, o, d) for r, d, _w, o in ways) if s is not None]
        self.way_ends = [way_end(r, d) for r, d, _w, o in ways if R.end_of(place, r.id, o, d) == R.OUT_END and not self.beside_shell(r, o, d)]
        self.void_ledges = void_ledges(self)

    def end(self, r, other, direction):
        return R.end_of(self.place, r.id, other, direction)

    def beside_shell(self, r, other, direction):
        o = self.place.rooms.get(other)
        side = R.shared_side(r, o) if o is not None and o.shell and o.storey == r.storey else None
        return side is not None and R.step_to(r, side) == (int(direction[0]), int(direction[1]))

    def near_lines(self, px, py, lines):
        """The distance from plan points to the nearest of `lines` [(x0, y0, x1, y1)]; 1e9 where there are none."""
        far = np.full(np.shape(px), 1e9)
        for x0, y0, x1, y1 in lines:
            far = np.minimum(far, segment(px, py, x0, y0, x1, y1))
        return far

    def clearance(self, px, py):
        """0 on a walking line or a room's middle, 1 where the wall may wander whole."""
        far = np.full(px.shape, 1e9)
        for ax, ay, bx, by in self.lines:
            far = np.minimum(far, segment(px, py, ax, ay, bx, by))
        for r in self.members:
            far = np.minimum(far, np.hypot(px - r.centre[0], py - r.centre[1]))
        t = np.clip((far - CLEAR_FROM) / (CLEAR_TO - CLEAR_FROM), 0.0, 1.0)
        return t * t * (3 - 2 * t)

    def blended(self, px, py, name):
        """A Finish field `name` at plan points: the nearest rooms' finishes, blended over a few units."""
        total, value = np.zeros(px.shape), np.zeros(px.shape)
        for r in self.members:
            (cx, cy), (hx, hy) = r.centre, r.half
            out = np.hypot(np.maximum(np.abs(px - cx) - hx * 0.6, 0), np.maximum(np.abs(py - cy) - hy * 0.6, 0))
            w = 1.0 / (out ** 4 + 1.0)
            total += w
            value += w * getattr(FINISHES[r.form], name)
        value = value / total
        if self.prepared:   # a face prepared for wall art: dressed as a finished room's
            near = np.full(px.shape, 1e9)
            for x0, y0, x1, y1 in self.prepared:
                near = np.minimum(near, segment(px, py, x0, y0, x1, y1))
            share = np.exp(-(near / PREPARED_REACH) ** 2)
            value = value * (1.0 - share) + share * getattr(FINISHES["finished"], name)
        return value

    def bent(self, px, py, fade=None):
        """The plan points read through the wander; `fade`: their clearance(), where the caller has it already."""
        we, wn = face_line.warp(px, py)
        share, fine = self.blended(px, py, "wander"), self.blended(px, py, "fine")
        fade = self.clearance(px, py) if fade is None else fade
        s = self.seed
        fx = (value_noise(px / 7.3 + s, py / 7.3 + 3.1) - 0.5) * 2
        fy = (value_noise(px / 7.3 + 11.9, py / 7.3 + s) - 0.5) * 2
        return px + fade * (fine * fx - share * we), py + fade * (fine * fy - share * wn)

    def room_shape(self, qx, qy, r):
        """Room `r`'s hollow at bent points: its outline's numbers depend on the room and the seed alone, made once a field (shape())."""
        circle, a, b, c, d, e = self.shape(r)
        if circle:
            return np.hypot(qx - a, qy - b) - c
        return rounded_rect(qx, qy, a, b, c, d, e)

    def shape(self, r):
        """(circle?, the numbers room_shape() reads): (True, cx, cy, radius, 0, 0) or (False, x, y, half width, half depth, corner)."""
        made = self._shapes.get(r.id)
        if made is None:
            made = self._shapes[r.id] = self.make_shape(r)
        return made

    def make_shape(self, r):
        cx, cy = r.centre
        hx, hy = r.half
        f = FINISHES[r.form]
        s = self.seed
        share = min((f.chamber if r.chamber else f.passage) * r.size.plan, PLAN_MOST)
        grow = 1.0 + f.jitter * 0.16 * (float(value_noise(np.array(cx / 3.7 + 1.3), np.array(cy / 3.7 + 2.9))) - 0.5) * 2
        ox = f.jitter * (float(value_noise(np.array(cx / 5.1 + s), np.array(cy / 5.1))) - 0.5) * 1.6
        oy = f.jitter * (float(value_noise(np.array(cx / 5.1), np.array(cy / 5.1 + s))) - 0.5) * 1.6
        if r.shape == "circle":
            return True, cx, cy, min(hx, hy) * 0.78, 0.0, 0.0
        across = min(hx, hy) * share * grow
        # a long room is as wide as a short one and runs its length, its ends kept off the neighbours
        wide = hx - END_MARGIN * (1 - share) if hx > hy * 1.2 else hx * share * grow
        tall = hy - END_MARGIN * (1 - share) if hy > hx * 1.2 else hy * share * grow
        wide, tall = max(wide, across), max(tall, across)
        if r.id in self.way_rooms:      # a way up or down stands off the room's middle: the hollow holds the whole room, so that it stands in the open
            wide, tall = max(wide, hx - WAY_ROOM_IN), max(tall, hy - WAY_ROOM_IN)
            across = min(wide, tall)      # its corners stay as round as its finish makes them at this size
        return False, cx + ox, cy + oy, wide, tall, across * f.corner

    def vast(self, px, py, fade=None):
        """The hollow past the rooms of a vast place, in rock round every room not of it; None where the storey has none. `fade`: the
        points' clearance(), where the caller has it already."""
        if not self.reaching:
            return None
        out = None
        fade = self.clearance(px, py) if fade is None else fade
        wx = fade * (VAST_WANDER * (value_noise(px / 31.0 + 3.7, py / 31.0) - 0.5) * 2 + VAST_FINE * (value_noise(px / 9.0, py / 9.0 + 1.9) - 0.5) * 2)
        wy = fade * (VAST_WANDER * (value_noise(px / 31.0, py / 31.0 + 8.3) - 0.5) * 2 + VAST_FINE * (value_noise(px / 9.0 + 6.1, py / 9.0) - 0.5) * 2)
        for r in self.members:
            if not r.reach:
                continue
            (cx, cy), (hx, hy) = r.centre, r.half
            x0, x1 = cx - hx - r.reach.get("w", 0.0), cx + hx + r.reach.get("e", 0.0)
            y0, y1 = cy - hy - r.reach.get("s", 0.0), cy + hy + r.reach.get("n", 0.0)
            half = ((x1 - x0) / 2, (y1 - y0) / 2)
            one = rounded_rect(px + wx, py + wy, (x0 + x1) / 2, (y0 + y1) / 2, half[0], half[1], min(half) * 0.55)
            for o in self.place.rooms.values():
                if o.storey == self.storey and o.hall != r.hall:
                    (ox, oy), (ax, ay) = o.centre, o.half
                    one = np.maximum(one, VAST_KEEP - rounded_rect(px, py, ox, oy, ax, ay, 0.5))
            out = one if out is None else np.minimum(out, one)
        return out

    def __call__(self, px, py):
        px, py = np.asarray(px, float), np.asarray(py, float)
        if not self.cuts:
            return self.distance(px, py, ())
        # a patch: the cut eased out to the tiles' own field over CUT_BLEND in from its edges (but its far end, the way's own), where the
        # game lays it in: the way's melt into the room bends the room's wall near its mouth, and at the patch's edge that stood off the tiles'
        base = self.common(px, py)      # the part both fields share, made once
        own, cut = self.cut_into(px, py, base, ()), self.cut_into(px, py, base, self.cuts)
        x0, y0, x1, y1 = self.cut_box
        edges = [px - x0, py - y0, x1 - px, y1 - py]
        edges[self.cut_far] = np.full(px.shape, 1e9)
        share = np.clip(np.minimum.reduce(edges) / CUT_BLEND, 0.0, 1.0)
        return own + (cut - own) * share * share * (3.0 - 2.0 * share)

    def distance(self, px, py, cuts):
        """The field at plan points with hidden ways `cuts` cut (none for the tiles)."""
        return self.cut_into(px, py, self.common(px, py), cuts)

    def common(self, px, py):
        """(bent points, the field up to its ways out): what the field is with any cuts or none; cut_into() goes on from it."""
        fade = self.clearance(px, py)       # once: bent() and vast() read it at the same points
        qx, qy = self.bent(px, py, fade)
        d = np.full(px.shape, 1e9)
        for r in self.members:
            d = np.minimum(d, self.room_shape(qx, qy, r))
        if any(FINISHES[r.form].column for r in self.members):
            d = d + fade * self.blended(px, py, "column") * column_ribs(qx, qy)
        for a, b, _, path in self.links:
            radius, melt, square = link_radius(self.place.rooms[a], self.place.rooms[b])
            line = np.full(px.shape, 1e9)
            for i in range(len(path) - 1):
                line = np.minimum(line, way(qx, qy, *path[i], *path[i + 1], radius, square))
            d = smin(d, line, melt)
        for x, y in self.blocks:
            d = smin(d, np.hypot(qx - x, qy - y) - BLOCK_RADIUS, MELT_WIDE)
        for cx, cy, hx, hy in self.kept_seats:
            d = smin(d, rounded_rect(px, py, cx, cy, hx, hy, SEAT_CLEAR), MELT_WIDE)
        for box in self.collars:
            d = smin(d, collar_field(px, py, box), MELT_WIDE)
        for x0, y0, x1, y1 in self.place.open_over(self.storey):
            d = np.minimum(d, outline_rect(px, py, x0, y0, x1, y1))
        for x0, y0, x1, y1 in self.void_ledges:
            d = np.minimum(d, outline_rect(px, py, x0, y0, x1, y1))
        far = self.vast(px, py, fade)
        if far is not None:
            d = smin(d, far, VAST_MELT)
        for r, direction, _, o in self.stubs:
            d = smin(d, stub(qx, qy, r, direction, self.end(r, o, direction)), FINISHES[r.form].melt)
        for r, foot, head, span in self.passages:
            d = smin(d, passage_hollow(qx, qy, r, foot, head, span), FINISHES[r.form].melt)
        return qx, qy, d

    def neck_rock(self, px, py):
        """How deep each point stands in the rock of the storey's necks (necks()): positive inside a band and outside its openings. The
        field's last word on a framed side: a way up or down's collar never opens it (cut_into()) and none is seated in it (ways.seat())."""
        d = np.full(np.shape(px), -1e9)
        for side, windows, half in self.necks:
            band = half - segment(px, py, *side)
            d = np.maximum(d, np.minimum(band, np.min([outline_rect(px, py, *w) for w in windows], axis=0)) if windows else band)
        return d

    def cut_into(self, px, py, base, cuts):
        """The field with hidden ways `cuts` cut, from common()'s `base`; `base` is read, never changed."""
        qx, qy, d = base
        for r, direction, _, o in cuts:
            d = smin(d, stub(px, py, r, direction, self.end(r, o, direction)), FINISHES[r.form].melt)
        paths = self.cut_paths if cuts else []
        for ra, rb, path in paths:
            d = smin(d, self.path_hollow(px, py, ra, rb, path), min(FINISHES[ra.form].melt, FINISHES[rb.form].melt))
        opened = {frozenset((r.id, str(o))) for r, _d, _w, o in cuts}
        for a, b, (x0, y0, x1, y1) in self.ribs:
            if frozenset((a, b)) in opened:
                continue
            d = np.maximum(d, RIB_HALF - segment(qx, qy, x0, y0, x1, y1))
            d = np.maximum(d, RIB_HALF * 0.6 - segment(px, py, x0, y0, x1, y1))
        for o in self.open:
            d = np.maximum(d, RIB_HALF - rounded_rect(qx, qy, o.centre[0], o.centre[1], o.half[0], o.half[1], OPEN_CORNER))
        for r, direction, _, o in self.stubs + list(cuts):
            d = np.minimum(d, stub(px, py, r, direction, self.end(r, o, direction)))
        for r, foot, head, span in self.passages:
            d = np.minimum(d, passage_hollow(px, py, r, foot, head, span))
        for ra, rb, path in paths:
            d = np.minimum(d, self.path_hollow(px, py, ra, rb, path))
        for x0, y0, x1, y1 in self.guarded():
            d = np.minimum(d, segment(px, py, x0, y0, x1, y1) - WALK_CLEAR)
        for box in self.collars:
            d = np.minimum(d, collar_field(px, py, box))
        d = np.maximum(d, self.neck_rock(px, py))
        for box in self.kept_collars:
            d = np.minimum(d, collar_field(px, py, box))
        for r in self.built:
            cx, cy = r.centre
            hx, hy = r.half
            d = np.maximum(d, -rounded_rect(px, py, cx, cy, hx, hy, 0.01))
        return d

    @staticmethod
    def path_hollow(px, py, ra, rb, path):
        """The hollow of a way along `path` [(x, y)] between rooms `ra` and `rb`: narrow, square in dug rock."""
        square = ra.form not in ROUND_FORMS and rb.form not in ROUND_FORMS
        line = np.full(px.shape, 1e9)
        for i in range(len(path) - 1):
            line = np.minimum(line, way(px, py, *path[i], *path[i + 1], WAY_NARROW * max(ra.size.way, rb.size.way), square))
        return line

    def guarded(self):
        """The walking lines a rib or a built room would close: they are kept open whatever stands there, because an exit is always walkable."""
        if self._guarded is None:
            self._guarded = []
            ribs = [row[2] for row in self.ribs]
            for line in self.lines:
                n = max(2, int(np.hypot(line[2] - line[0], line[3] - line[1]) / 0.5) + 1)
                x, y = np.linspace(line[0], line[2], n), np.linspace(line[1], line[3], n)
                near = any((segment(x, y, *rib) < RIB_HALF + WALK_CLEAR).any() for rib in ribs)
                for r in self.built:
                    (cx, cy), (hx, hy) = r.centre, r.half
                    near = near or ((np.abs(x - cx) < hx + WALK_CLEAR) & (np.abs(y - cy) < hy + WALK_CLEAR)).any()
                if near:
                    self._guarded.append(line)
        return self._guarded

    def soften(self, loop):
        """The outline evened out: all of the smoothing in natural rock, little in dug rock, so its corners stay corners."""
        share = self.blended(loop[:, 0], loop[:, 1], "soft")[:, None]
        return loop * (1 - share) + outline.smooth(loop) * share

    def grid(self, margin=CELL):
        xs_, ys_ = [], []
        for r in self.members:
            (cx, cy), (hx, hy) = r.centre, r.half
            xs_ += [cx - hx - r.reach.get("w", 0.0), cx + hx + r.reach.get("e", 0.0)]
            ys_ += [cy - hy - r.reach.get("s", 0.0), cy + hy + r.reach.get("n", 0.0)]
        xs = np.arange(min(xs_) - margin, max(xs_) + margin + STEP, STEP)
        ys = np.arange(min(ys_) - margin, max(ys_) + margin + STEP, STEP)
        if self.window is not None:     # the same grid points, round the window only; it starts on a point of the coarser grids too (mesh.build())
            x0, y0, x1, y1 = self.window
            xs, ys = within(xs, x0, x1), within(ys, y0, y1)
        return xs, ys


ALIGN = 4    # grid points a window's grid starts on a multiple of: mesh.GRID over STEP, times the bed's stride


def within(values, lo, hi):
    """`values` (an even grid) from lo to hi, its first one a multiple of ALIGN points from the grid's first."""
    first = max(0, int(np.floor((lo - values[0]) / STEP)) // ALIGN * ALIGN)
    last = min(len(values), int(np.ceil((hi - values[0]) / STEP)) + 2)
    return values[first:max(last, first + 2)]
