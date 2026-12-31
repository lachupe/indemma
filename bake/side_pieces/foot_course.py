"""The course under a higher room's wall (FIX.1778). A wall between two underground rooms whose floors differ stands on the lower floor: which key
owns a stretch is not changed here (side_stretches.plan(), FIX.793), but where the wall that closes a lower room's side starts above that room's
floor, the gap between the floor and its foot is laid with the lower room's own wall, on the same line, under the same key. lay() adds those
pieces and moves none. Under a way's own pieces nothing is laid: the ground there is the walk (T3). Where that way is hidden, the whole side is
left as it is, for a course beside it and none under it would show the door. standing() is side_pieces.verify()'s check (T12) on the laid pieces,
with none of gaps()'s choices in it."""
import copy
import math
import random
from collections import defaultdict
from itertools import pairwise

from bake.coarse_plan import plan_world as pw
from bake.shared import edge_way, grid, meet, side_key
from bake.side_pieces import closer_band, side_stretches
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_plan import side_stand

NARROW = 0.1
SAME_FOOT = 0.05
UNDER_WAY = "under another room's way, whose ground is the walk"
SUNK = "over a wall that starts under the floor and ends short"
_WALL_ROLES = side_stretches.WAY_ROLES | (side_stretches.KIT_ROLES - {"kit_post"}) | {sk.PLAIN}
_FILL_ROLES = _WALL_ROLES | {"kit_post"}


def underground(world):
    """The rooms under the rock: a frame's world states them by its rows' sky (side_frames.storey_world()), the land's by each room's."""
    named = world.get("underground")
    return {rid for rid, room in world["rooms"].items() if (room.get("sky") == "underground" if named is None else rid in named) and not room.get("undrawn")}


def _sides(rooms, under, edges):
    """{(room, side): (kit facts, edge key, [way edges])} of the sides of underground rooms: the lower room's own wall facts (the side's, else,
    where only a way's edge without any stands on it, the room's from another side) and its ways that are no secret (a hidden way is walled as
    its neighbours are)."""
    mine, ways, of_room = {}, defaultdict(list), {}
    for e in edges:
        for face, rid, side in (("a", e.get("a"), e.get("dir_a")), ("b", e.get("b"), e.get("dir_b"))):
            if rid not in under:
                continue
            facts = e.get("kit_" + face)
            if facts:
                of_room.setdefault(rid, (facts, e["key"]))
            if side not in pw.SIDES:
                continue
            if facts:
                mine.setdefault((rid, side), (facts, e["key"]))
            secret = (e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret")
            if edge_way.is_way(e, face) and not secret:
                ways[rid, side].append(e)
    return {(rid, side): (*mine.get((rid, side), of_room[rid]), ways[rid, side]) for rid in of_room for side in pw.SIDES}


def _shut(world, g, e, rid, side):
    """The span (u0, u1) of side frame `g` that way `e` of room `rid`'s `side` leaves unread: its stretch; where no far room shares the line (the
    stretch is the whole side then), its window at the stretch's middle, where side_compose stands every entrance."""
    from bake.side_pieces import side_pieces as sp
    rooms = world["rooms"]
    line = pw.stretch_of(rooms, e)
    low, high = _span(g, line)
    far = e.get("b" if e.get("a") == rid else "a")
    if far in rooms and not e.get("stretch"):
        opposite = pw.OPPOSITE[side]
        face = pw.stretch_of(rooms, {"key": "", "a": far, "dir_a": opposite})
        if face and meet.on_one_line(_place(face, opposite), _place(line, side)):
            start, end = _span(g, face)
            if min(end, g.L) - max(start, 0.0) > NARROW:
                return low, high
    elif e.get("stretch"):
        return low, high
    middle, half = (low + high) / 2.0, sp.window_width(world.get("way_sides") or {}, e, rid) / 2.0
    return max(low, middle - half), min(high, middle + half)


def gaps(pieces, world, edges):
    """[(room, side, frame, facts, facts key, covering key, u0, u1, foot)]: the stretches [u0, u1] along a lower room's side with no way of its
    own, where every piece on the line starts over the room's floor, the lowest at `foot` under `covering key`, a wall of a higher underground
    room. Scattered rock, and a corner post that itself starts over the floor, close nothing under it and are passed over, as standing() reads them."""
    out = []
    rooms, under = world["rooms"], underground(world)
    hidden = {e["key"] for e in edges if (e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret")}
    laid = [(key, p) for key in sorted(pieces) for p in pieces[key] or ()]
    for (rid, side), (facts, facts_key, ways) in sorted(_sides(rooms, under, edges).items()):
        pq = pw.stretch_of(rooms, {"key": "", "a": rid, "dir_a": side})
        if pq is None:
            continue
        g = _frame(facts_key, pq, side)
        floor = float(rooms[rid].get("floor", 0.0))
        x0, y0, x1, y1 = pw.drawn_rect(rooms[rid])
        across = min(closer_band.ACROSS, closer_band.ACROSS_SHARE * ((x1 - x0) if side in ("east", "west") else (y1 - y0)) * sc.CELL)
        on = []
        for key, p in laid:
            u, v = g.uv(p.x, p.y)
            floating_post = p.role == "kit_post" and p.z > floor + side_stand.FLOOR_AGREE
            if p.role in _FILL_ROLES and abs(v) <= across and -p.ar < u < g.L + p.ar and abs(math.cos(p.yaw - g.face_yaw)) >= closer_band.ALONG and not floating_post:
                on.append((u - p.ar, u + p.ar, p.z, key, p.role in side_stretches.WAY_ROLES))
        if not on:
            continue
        shut = [_shut(world, g, e, rid, side) for e in ways if pw.stretch_of(rooms, e)]
        cuts = sorted({min(g.L, max(0.0, t)) for span in [(0.0, g.L), *shut, *((a, b) for a, b, *_ in on)] for t in span})
        found, shows = [], False
        for a, b in pairwise(cuts):
            mid = (a + b) / 2.0
            over = [(z, way, key) for lo, hi, z, key, way in on if lo <= mid <= hi]
            if b - a < 1e-6 or not over or any(lo <= mid <= hi for lo, hi in shut):
                continue
            foot, way, key = min(over)
            higher = any(r != rid and r in under and float(rooms[r].get("floor", 0.0)) > floor + side_stand.FLOOR_AGREE
                         for r in side_key.rooms_of(key))
            if foot <= floor + side_stand.FLOOR_AGREE or not higher:
                continue
            if way:
                shows = shows or key in hidden
            elif found and a - found[-1][1] < 1e-6 and found[-1][3] == key and abs(found[-1][2] - foot) < SAME_FOOT:
                found[-1] = (found[-1][0], b, *found[-1][2:])
            else:
                found.append((a, b, foot, key))
        if not shows:
            out += [(rid, side, g, facts, facts_key, key, a, b, foot) for a, b, foot, key in found if b - a >= NARROW]
    return out


def standing(pieces, world, edges):
    """(open, known): [(room, side, u0, u1, key, why)] of the sides of underground rooms beside a higher underground room, over the stretches with
    no way of the lower room's own, where a wall on the line stands over a hole: the wall from the lower floor up reaches neither the higher floor
    nor a wall's height. `known` have their reason in `why`: UNDER_WAY, another room's way, which stands on the higher floor over ground that is
    the walk (T3), or SUNK, a wall that starts under the lower floor and so ends short (not this module's course: its foot is not over the floor).
    A side on a hidden way's line is not read; a post fills its corner but is no wall, and scattered rock is neither."""
    rooms, under = world["rooms"], underground(world)
    lines = [(e, pq) for e in edges if e.get("dir_a") and (pq := pw.stretch_of(rooms, e))]
    faces = defaultdict(list)
    for rid in sorted(under):
        for side in pw.SIDES:
            pq = pw.stretch_of(rooms, {"key": "", "a": rid, "dir_a": side})
            if pq:
                faces[side, round(_place(pq, side))].append((rid, pq))
    laid = [(key, p) for key in sorted(pieces) for p in pieces[key] or ()]
    found, known = [], []
    for rid, side, pq in ((rid, side, pq) for (side, _), row in sorted(faces.items()) for rid, pq in row):
        floor, place = float(rooms[rid].get("floor", 0.0)), _place(pq, side)
        over = [(o, s) for n in (-1, 0, 1) for o, s in faces.get((pw.OPPOSITE[side], round(place) + n), ())
                if meet.on_one_line(_place(s, side), place) and float(rooms[o].get("floor", 0.0)) > floor + side_stand.FLOOR_AGREE]
        if not over:
            continue
        g = _frame(rid, pq, side)

        over = [(lo, hi, float(rooms[o].get("floor", 0.0))) for o, s in over for lo, hi in [_span(g, s)] if min(hi, g.L) - max(lo, 0.0) > NARROW]
        here = [(e, s) for e, s in lines if meet.on_one_line(s[0][side in ("north", "south")], place) and meet.on_one_line(s[1][side in ("north", "south")], place)
                and min(_span(g, s)[1], g.L) - max(_span(g, s)[0], 0.0) > NARROW]
        if not over or any((e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret") for e, _ in here):
            continue
        shut = [_shut(world, g, e, rid, side) for e, _ in lines for f in "ab" if e.get(f) == rid and e.get("dir_" + f) == side and edge_way.is_way(e, f)]
        x0, y0, x1, y1 = pw.drawn_rect(rooms[rid])
        across = min(closer_band.ACROSS, closer_band.ACROSS_SHARE * ((x1 - x0) if side in ("east", "west") else (y1 - y0)) * sc.CELL)
        on = []
        for key, p in laid:
            u, v = g.uv(p.x, p.y)
            if p.role in _FILL_ROLES and abs(v) <= across and -p.ar < u < g.L + p.ar and abs(math.cos(p.yaw - g.face_yaw)) >= closer_band.ALONG:
                on.append((u - p.ar, u + p.ar, p.z, p.z + p.h, key, p.role))
        cuts = sorted({min(g.L, max(0.0, t)) for s in [(0.0, g.L), *shut, *((a, b) for a, b, *_ in (*over, *on))] for t in s})
        for a, b in pairwise(cuts):
            mid = (a + b) / 2.0
            top = max((z for lo, hi, z in over if lo <= mid <= hi), default=None)
            if b - a < NARROW or top is None or any(lo <= mid <= hi for lo, hi in shut):
                continue
            here_z = sorted((z0, z1, key, role) for lo, hi, z0, z1, key, role in on if lo <= mid <= hi)
            reach, from_z = floor, floor
            for z0, z1, *_ in here_z:
                if z0 <= reach + side_stand.FLOOR_AGREE and z1 > reach:
                    reach, from_z = z1, z0
            if reach >= min(top, floor + grid.WALL_HEIGHT) - side_stand.FLOOR_AGREE or not any(
                    z0 > reach + side_stand.FLOOR_AGREE and role in _WALL_ROLES for z0, _, _, role in here_z):
                continue
            doors = [key for z0, _, key, role in here_z if role in side_stretches.WAY_ROLES and z0 > floor + side_stand.FLOOR_AGREE]
            why = UNDER_WAY if doors else SUNK if from_z < floor - side_stand.FLOOR_AGREE else None
            into, row = (known if why else found), (rid, side, a, b, doors[0] if doors else here_z[0][2], why)
            if into and into[-1][:2] == row[:2] and into[-1][4:] == row[4:] and a - into[-1][3] < 1e-6:
                into[-1] = (rid, side, into[-1][2], *row[3:])
            else:
                into.append(row)
    return found, known


def report(results):
    """The report's lines of the sides standing() found open and known, over the verify()d `results`."""
    rows = sorted({(rid, side, round(u0, 2), round(u1, 2), why) for r in results for rid, side, u0, u1, _, why in r.get("known_open") or ()})
    return "sides open below a higher room, known and not failing: %d%s\n" % (len(rows), "".join("\n  %s %s %.2f-%.2f: %s" % row for row in rows))


def _span(g, s):
    return sorted(g.uv(*_world(pt))[0] for pt in s)


def _place(pq, side):
    return pq[0][side in ("north", "south")]


class _frame:
    """A side as sk.piece() reads it: xy() along and out of face a, uv() back."""

    def __init__(self, key, pq, side):
        (px, py), (qx, qy) = _world(pq[0]), _world(pq[1])
        self.key, self.px, self.py = key, px, py
        self.L = math.hypot(qx - px, qy - py)
        self.dx, self.dy = (qx - px) / self.L, (qy - py) / self.L
        self.nx, self.ny = pw.SIDES[side]
        self.face_yaw = math.atan2(self.nx, -self.ny)

    def xy(self, u, v):
        return self.px + self.dx * u + self.nx * v, self.py + self.dy * u + self.ny * v

    def uv(self, x, y):
        return (x - self.px) * self.dx + (y - self.py) * self.dy, (x - self.px) * self.nx + (y - self.py) * self.ny


def _world(pt):
    from bake.side_pieces import side_pieces as sp
    return sp.plan_to_world(pt)


def lay(pieces, world, edges):
    """Adds to `pieces` {key: [Piece]} the courses under every gap (gaps()), as tall as the gap: more than one module high, as many courses as
    keep each within STRETCH_MOST, the upper ones sunk TIER_SINK into the one below as a lifted tier is. Returns {key: [(face, [Piece])]}: the
    courses laid and the lower room's face each wears (verify()'s T11 holds each course to that face's kit). The returns() of the steps the
    courses leave against the walls beside them are laid and listed with them."""
    from bake.side_pieces import side_pieces as sp
    laid, under = defaultdict(list), []
    for rid, side, g, facts, facts_key, key, u0, u1, foot in gaps(pieces, world, edges):
        rec = sk.record(world, {"key": facts_key, "kind": "closed", "a": rid, "dir_a": side, "kit_a": facts})
        face, floor = rec["faces"]["a"], float(world["rooms"][rid].get("floor", 0.0))
        rock = face.get("family") == "natural" and not rec.get("hewn")
        look = sk.look_of(face["look"])
        total = foot + sk.TIER_SINK - floor
        courses = max(1, math.ceil(total / (sk.pack_height(face["family"]) * sk.STRETCH_MOST)))
        tall = (total + (courses - 1) * sk.TIER_SINK) / courses
        count = max(1, math.ceil((u1 - u0) / sk.SEGMENT - 1e-6))
        along = (u1 - u0) / count
        added, slots = [], []
        for i in range(count):
            slot_from = len(added)
            for n in range(courses):
                rng = random.Random(sc.seed_of(facts_key, "foot", round(u0, 2), i, n))
                module = sk.HALF if along <= sk.GAP_STEP else sk.WALL
                file = sk.file_of(module, face, facts_key, "a", i)
                mirror = rng.random() < 0.5 and not sk.whole_file(file)
                width, shift = sk.laid_width(file, along, mirror)
                shade = rng.randrange(sk.SHADES) if rock else 1 + rng.randrange(3)
                added.append(sk.piece(sp, g, sk.mesh_name(file, mirror), sk.KIT, u0 + along * (i + 0.5) + shift * sk.along_of(g, g.face_yaw), 0.0, width, tall, g.face_yaw, look, shade,
                                      floor + n * (tall - sk.TIER_SINK), n > 0, sk.module_depth(file)))
            slots.append(added[slot_from:])
        sk.step_apart(g, slots)
        pieces[key] = [*pieces[key], *added]
        laid[key].append((face, added))
        under.append((g, face, facts_key, key, added))
    for g, face, facts_key, key, added in under:
        closing = returns(pieces, g, added, sk.file_of(sk.HALF, face, facts_key, "a", 0))
        if closing:
            pieces[key] = [*pieces[key], *closing]
            laid[key].append((face, closing))
    return dict(laid)


def returns(pieces, g, course, file):
    """The returns (sk.returns(), sized by sk.closed_steps()) at the ends of the modules on the line of `course`, between a course piece and a
    module beside it that stands in another depth: the side's own returns are made before the course is laid (side_kits.modules())."""
    from bake.side_pieces import side_pieces as sp
    mine = {id(p) for p in course}
    on = []
    for key in sorted(pieces):
        for p in pieces[key] or ():
            u, v = g.uv(p.x, p.y)
            if p.role == sk.KIT and abs(v) <= sk.LIFT_IN + NARROW and -p.ar < u < g.L + p.ar and abs(math.cos(p.yaw - g.face_yaw)) >= closer_band.ALONG:
                q = copy.copy(p)
                q.u, q.v = u, v
                on.append((u - p.ar, u + p.ar, id(p) in mine, q))
    ends = []
    for u in sorted(t for lo, hi, own, _ in on if own for t in (lo, hi)):
        if not ends or u - ends[-1] > NARROW:
            ends.append(u)
    out = []
    for u in ends:
        left, right = ([q for lo, hi, _, q in on if lo < u + d < hi] for d in (-NARROW, NARROW))
        here = {id(q) for lo, hi, own, q in on if own}
        backs = [b for b in sk.returns(sp, g, [(u, u, left, file), (u, u, right, file)]) if id(b.joins[0]) in here or id(b.joins[2]) in here]
        for b in sk.closed_steps([*left, *right, *backs]):
            if all(b is not q for q in (*left, *right)) and not any((o.u, o.v, o.z, o.h) == (b.u, b.v, b.z, b.h) for o in out):
                out.append(b)
    return out
