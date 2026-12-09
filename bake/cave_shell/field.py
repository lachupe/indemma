"""One distance field a storey: negative in the cave's hollow, positive in the rock, in plan units (a room is 16).

  rooms    a rounded rectangle (or a circle) each, from the room's real rectangle: a chamber wide, a passage narrow
  finish   one dial a room: natural rock wanders and melts, rough-dug rock runs nearly straight, a finished room is square and clean.
           It blends by distance, so a natural cave tightens into a dug tunnel
  ways     along each walking line: a round tube in natural rock, a straight box in dug rock
  stairs   a way whose anchor stays (way_records.shell_spots() `stays`: a front stair) never moves: the hollow opens round where it stands (kept_seats())
  blocks   four rooms joined all round are one cave: their middle is hollow, no rock island
  wander   the plan is read through the land's natural face line (bake/face_line.py) and a finer noise. It fades to nothing on the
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

from bake import face_line
from bake.cave_shell import outline
from bake.cave_shell import rooms as R
from bake.cave_shell.rooms import CELL
from bake.cave_shell.ways import SEAT_CLEAR
from bake.noise import value_noise

STEP = 0.5


@dataclass(frozen=True)
class Finish:
    wander: float       # share of face_line's wander
    fine: float         # units of the finer noise
    corner: float       # share of the half width a corner is rounded by
    chamber: float      # share of a room's half a chamber's hollow takes
    passage: float      # the same for a passage
    jitter: float       # share of the natural offset and size change of a room
    melt: float         # how far a way flares into a room
    soft: float         # share of the outline's smoothing it takes
    rise: float = 1.0   # how much its roof rises away from the walls (mesh.roof_field()): a burrow's hangs nearly flat, sagging between lumps
    lump: float = 1.0   # how big its roof's lumps are


FINISHES = {"natural": Finish(0.55, 1.10, 0.80, 0.68, 0.44, 1.00, 2.0, 1.00),
            "rough": Finish(0.12, 0.25, 0.30, 0.62, 0.40, 0.25, 0.7, 0.35),
            "finished": Finish(0.03, 0.06, 0.12, 0.70, 0.40, 0.05, 0.3, 0.10),
            # FEAT.453 B: a burrow dug through earth (the user: "Hewn, dirt earth tunnel etc?"; "different forms of the tunnels"): rounded in plan
            # (not wholly: a room holding a way up or down fills its cell, and a round one lost a fifth of it, 6858),
            # lumpy, its roof low-domed and sagging, the earth slumped at its foot.
            "burrow": Finish(0.30, 0.75, 0.55, 0.70, 0.46, 0.60, 1.6, 1.00, rise=0.2, lump=1.7),
            # FEAT.453 step 7: a tree's hollow, inside a trunk or woven of web among boughs (the user: "they are WOOD TRUNK tunnels"): a round
            # tube, its plan rounder than a cave's and its wall smooth (grown, not broken), its roof a high round vault, no lumps.
            "tree": Finish(0.35, 0.40, 0.95, 0.66, 0.42, 0.50, 1.8, 1.00, rise=1.6, lump=0.35)}
ROUND_FORMS = ("natural", "burrow", "tree")     # forms whose ways are round tubes, not squared (way())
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


def stub_line(room, direction):
    """The walking line of a way out of `room`: from its middle to its side."""
    (cx, cy), (hx, hy) = room.centre, room.half
    dx, dy = direction
    reach = hx if dx else hy
    return cx, cy, cx + dx * reach, cy + dy * reach


def stub(px, py, room, direction, end=R.OUT_END):
    """The hollow of a way out of `room`: along its walking line, ended flat STUB_PAST beyond the room's side; toward an open room a round
    mouth MOUTH_REACH beyond it, through the rock's whole edge."""
    ax, ay, bx, by = stub_line(room, direction)
    dx, dy = direction
    radius = WAY_NARROW * room.size.way
    if end == R.OPEN_END:
        reach = max(MOUTH_REACH - radius, 0.0)
        return way(px, py, ax, ay, bx + dx * reach, by + dy * reach, radius, False)
    far = STUB_PAST + radius
    tube = way(px, py, ax, ay, bx + dx * far, by + dy * far, radius, room.form not in ROUND_FORMS)
    return np.maximum(tube, (px - bx) * dx + (py - by) * dy - STUB_PAST)


def mouth_line(room, direction):
    _ax, _ay, bx, by = stub_line(room, direction)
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


def into_built(place, k, other):
    """The side (x0, y0, x1, y1) a way from shell room `k` crosses into `other`, a built room beside it on its storey; else None."""
    if R.end_of(place, k, other) != R.ROOM_END:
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
    for k, _step, _kind, other in rows:
        if place.rooms[k].storey == storey:
            side = into_built(place, k, other)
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
            _ax, _ay, bx, by = stub_line(place.rooms[k], step)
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
    _ax, _ay, bx, by = stub_line(room, direction)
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
        box = ways.piece_box(direction, anchor, room)
        if box is not None:
            x0, y0, x1, y1 = box
            out.append(((x0 + x1) / 2.0, (y0 + y1) / 2.0, (x1 - x0) / 2.0 + SEAT_CLEAR, (y1 - y0) / 2.0 + SEAT_CLEAR))
    return out


COLLAR = 2.0


def collars(place, storey):
    """[(x0, y0, x1, y1)] in plan units: the openings of the ways up and down of `storey` the shell cuts (ways.shaft_boxes(), ways.up_boxes()),
    once seated (ways.seat(): its own mark), each grown by its wobble and COLLAR: where the hollow is always open. Before the ways are
    seated (the field seat() reads) there are none, so the seat never reads its own opening."""
    from bake.cave_shell import ways
    seated = {k for k, a in getattr(place, "way_spots", {}).items() if a.get("seated")}
    grow = ways.OPENING_WOBBLE + COLLAR
    return [(x0 - grow, y0 - grow, x1 + grow, y1 + grow)
            for direction, boxes in (("down", ways.shaft_boxes(place, storey)), ("up", ways.up_boxes(place, storey)))
            for k, (x0, y0, x1, y1) in boxes if (k, direction) in seated]


NECK_PAST = 0.5


def necks(place, storey):
    """[(side (x0, y0, x1, y1), [window (x0, y0, x1, y1)], half)] in plan units: the rock the shell closes along the side of a shell room on
    `storey` that a level way leaves through a framed window (way_records.framed_windows(): a door, a gate, an arch), `half` its band's
    half thickness (the window's depth, at least RIB_HALF), open over every window on that side's line (MAPEDIT.1405: an arch 2.7 wide
    stood loose in a hollow 7.6 wide): its own, the face across it (a row's two faces may stand apart), and every other way's on the line,
    a plain one's (way_records.plain_windows(): the shell's own tube) over its whole stretch, so no way on the side is closed by another's
    frame. Between two shell rooms the band stands across the side; at a way out of the shell it stands inside the room, so the way's
    end past the side (way_end()) stays as the step cut it. A way into a built room is not one: the room's own kit and the shell's jambs
    close that side (closing_rows())."""
    framed = [(k, side, window, far, True) for k, side, window, far in getattr(place, "windows", [])]
    plain = [(k, side, window, far, False) for _key, _face, k, side, window, far in getattr(place, "plain", [])]
    spans = []
    for k, side, window, far, is_framed in framed + plain:
        r = place.rooms.get(k)
        if r is None or r.storey != storey or side not in R.STEP:
            continue
        (cx, cy), (hx, hy) = r.centre, r.half
        dx, dy = R.STEP[side]
        wx, wy = r.way_frame.in_plan(window.get("at") or (0.0, 0.0))
        if is_framed:
            w = r.way_frame.shape(float(window["width"])) / 2.0
        else:
            w = (hy / r.way_frame.dims[1]) if dx else (hx / r.way_frame.dims[0])
        line = cx + dx * hx if dx else cy + dy * hy
        spans.append((k, side, far, is_framed, bool(dx), line, (wy - w, wy + w) if dx else (wx - w, wx + w), window))
    out = []
    for k, side, far, is_framed, upright, line, _span, window in spans:
        r = place.rooms[k]
        if not is_framed or into_built(place, k, far) is not None:
            continue
        (cx, cy), (hx, hy) = r.centre, r.half
        half = max(float(window.get("depth") or 0.0) / 2.0, RIB_HALF)
        lo, hi = (cy - hy, cy + hy) if upright else (cx - hx, cx + hx)
        opens = [(a, b) for _k, _s, _f, _fr, up, at, (a, b), _w in spans if up == upright and abs(at - line) < 1e-6 and b > lo and a < hi]
        o = place.rooms.get(str(far))
        across = o is not None and o.shell and o.storey == storey and R.shared_side(r, o) is not None
        dx, dy = R.STEP[side]
        mid = line if across else line - (dx if upright else dy) * half
        a0, a1 = sorted((mid - half - NECK_PAST, mid + half + NECK_PAST)) if across else sorted((line + (dx if upright else dy) * NECK_PAST, line - (dx if upright else dy) * (2.0 * half + NECK_PAST)))
        if upright:
            out.append(((mid, lo, mid, hi), [(a0, a, a1, b) for a, b in opens], half))
        else:
            out.append(((lo, mid, hi, mid), [(a, a0, b, a1) for a, b in opens], half))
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
        self.mouths = [(r, d, place.rooms[str(o)]) for r, d, _w, o in self.stubs if R.end_of(place, r.id, o) == R.OPEN_END]
        self.ribs = [(a, b, s) for a, b, s in place.ribs if a in ids]
        self.blocks = blocks(place, self.members)
        self.lines = [tuple(p[i]) + tuple(p[i + 1]) for _, _, _, p in self.links for i in range(len(p) - 1)]
        self._guarded = None
        self.way_rooms = {row[0] for row in place.vertical}
        self.kept_seats = kept_seats(place, storey)
        self.collars = collars(place, storey)
        self.lines += [stub_line(r, d) for r, d, _, _ in self.stubs]
        self.lines += [mouth_line(r, d) for r, d, _o in self.mouths]
        self.passages = [(place.rooms[k], foot, head, (0.0, 1.0)) for k, _far, foot, head in getattr(place, "passages", []) if k in ids]
        self.lines += [passage_line(foot, head, span) for _r, foot, head, span in self.passages]
        self.necks = necks(place, storey)
        self.prepared = [prepared_side(r, side) for r in self.members if r.owner == "natural" for side in r.art_sides]
        self.prepared += [side for side, _windows, _half in self.necks]
        self.secret_lines = [stub_line(place.rooms[k], d) for k, d, _, _ in place.secrets if k in ids]
        self.cuts = [(place.rooms[k], d, "secret", o) for k, d, o in cut[0]] if cut is not None else []
        self.cut_box, self.cut_far = (cut[1], cut[2]) if cut is not None else (None, None)
        self.cut_paths = [(r, place.rooms[o], R.walking_path(r, place.rooms[o])) for r, _d, _w, o in self.cuts if self.beside_shell(r, o)]
        self.cut_lines = [stub_line(r, d) for r, d, _, _ in self.cuts]
        ways = self.stubs + self.cuts
        self.openings = [s for s in (into_built(place, r.id, o) for r, _d, _w, o in ways) if s is not None]
        self.way_ends = [way_end(r, d) for r, d, _w, o in ways if R.end_of(place, r.id, o) == R.OUT_END and not self.beside_shell(r, o)]

    def end(self, r, other):
        return R.end_of(self.place, r.id, other)

    def beside_shell(self, r, other):
        o = self.place.rooms.get(other)
        return o is not None and o.shell and o.storey == r.storey and R.shared_side(r, o) is not None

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
        for a, b, _, path in self.links:
            ra, rb = self.place.rooms[a], self.place.rooms[b]
            natural = ra.form in ROUND_FORMS and rb.form in ROUND_FORMS
            wide = natural and ra.chamber and rb.chamber
            radius = (WAY_CHAMBERS if wide else WAY_NARROW) * max(ra.size.way, rb.size.way)
            melt = MELT_WIDE if wide else min(FINISHES[ra.form].melt, FINISHES[rb.form].melt) + (0.0 if natural else 0.3)
            square = ra.form not in ROUND_FORMS and rb.form not in ROUND_FORMS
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
        for x0, y0, x1, y1 in self.place.open_over(self.storey):     # a shaft under a void: hollow, its rock only past it (mesh.open_voids())
            d = np.minimum(d, outline_rect(px, py, x0, y0, x1, y1))
        far = self.vast(px, py, fade)
        if far is not None:
            d = smin(d, far, VAST_MELT)
        for r, direction, _, o in self.stubs:
            d = smin(d, stub(qx, qy, r, direction, self.end(r, o)), FINISHES[r.form].melt)
        for r, foot, head, span in self.passages:
            d = smin(d, passage_hollow(qx, qy, r, foot, head, span), FINISHES[r.form].melt)
        return qx, qy, d

    def cut_into(self, px, py, base, cuts):
        """The field with hidden ways `cuts` cut, from common()'s `base`; `base` is read, never changed."""
        qx, qy, d = base
        for r, direction, _, o in cuts:
            d = smin(d, stub(px, py, r, direction, self.end(r, o)), FINISHES[r.form].melt)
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
            d = np.minimum(d, stub(px, py, r, direction, self.end(r, o)))
        for r, foot, head, span in self.passages:
            d = np.minimum(d, passage_hollow(px, py, r, foot, head, span))
        for ra, rb, path in paths:
            d = np.minimum(d, self.path_hollow(px, py, ra, rb, path))
        for x0, y0, x1, y1 in self.guarded():
            d = np.minimum(d, segment(px, py, x0, y0, x1, y1) - WALK_CLEAR)
        for side, windows, half in self.necks:
            d = np.maximum(d, np.minimum(half - segment(px, py, *side), np.min([outline_rect(px, py, *w) for w in windows], axis=0)))
        for box in self.collars:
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
