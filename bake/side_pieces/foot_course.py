"""The course under a higher room's wall (FIX.1778). A wall between two underground rooms whose floors differ stands on the lower floor: which key
owns a stretch is not changed here (side_stretches.plan(), FIX.793), but where the wall that closes a lower room's side starts above that room's
floor, the gap between the floor and its foot is laid with the lower room's own wall, on the same line, under the same key. lay() adds those
pieces and moves none; gaps() is what side_pieces.verify() reports (T12) where one is left. Under a way's own pieces nothing is laid: the ground
there is the walk (T3). Where that way is hidden, the whole side is left as it is, for a course beside it and none under it would show the door."""
import math
import random
from collections import defaultdict
from itertools import pairwise

from bake.coarse_plan import plan_world as pw
from bake.shared import edge_way, side_key
from bake.side_pieces import closer_band, side_stretches
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_plan import side_stand

NARROW = 0.1
SAME_FOOT = 0.05


def _underground(world):
    """The rooms under the rock: a frame's world states them by its rows' sky (side_frames.storey_world()), the land's by each room's."""
    named = world.get("underground")
    return {rid for rid, room in world["rooms"].items() if (room.get("sky") == "underground" if named is None else rid in named) and not room.get("deathtrap")}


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


def gaps(pieces, world, edges):
    """[(room, side, frame, facts, facts key, covering key, u0, u1, foot)]: the stretches [u0, u1] along a lower room's side with no way of its
    own, where every piece on the line starts over the room's floor, the lowest at `foot` under `covering key`, a wall of a higher underground
    room."""
    out = []
    rooms, under = world["rooms"], _underground(world)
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
            if abs(v) <= across and -p.ar < u < g.L + p.ar and abs(math.cos(p.yaw - g.face_yaw)) >= closer_band.ALONG:
                on.append((u - p.ar, u + p.ar, p.z, key, p.role in side_stretches.WAY_ROLES))
        if not on:
            continue
        shut = [sorted(g.uv(*_world(pt))[0] for pt in pw.stretch_of(rooms, e)) for e in ways if pw.stretch_of(rooms, e)]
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
    courses laid and the lower room's face each wears (verify()'s T11 holds each course to that face's kit)."""
    from bake.side_pieces import side_pieces as sp
    laid = defaultdict(list)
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
        added = []
        for i in range(count):
            for n in range(courses):
                rng = random.Random(sc.seed_of(facts_key, "foot", round(u0, 2), i, n))
                module = sk.HALF if along <= sk.GAP_STEP else sk.WALL
                file = sk.file_of(module, face, facts_key, "a", i)
                mirror = rng.random() < 0.5 and not sk.whole_file(file)
                width = sk.bounds(file)[0] * along / (sk.SEGMENT if module == sk.WALL else sk.GAP_STEP)
                shade = rng.randrange(sk.SHADES) if rock else 1 + rng.randrange(3)
                added.append(sk.piece(sp, g, sk.mesh_name(file, mirror), sk.KIT, u0 + along * (i + 0.5), 0.0, width, tall, g.face_yaw, look, shade,
                                      floor + n * (tall - sk.TIER_SINK), n > 0, sk.module_depth(file)))
        pieces[key] = [*pieces[key], *added]
        laid[key].append((face, added))
    return dict(laid)
