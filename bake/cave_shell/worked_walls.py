"""Which cut stone each wall of a worked room (worked.py) has: its doorways' reveals, its foot and shadow, and the bays or the joints of
brick (brickwork.py) of a room told to have them (Room.work). Where a profile does not fit it is left out and unfit() says so: no doorway, walk or
stair is made narrower for one."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.cave_shell import brickwork, dressing, laid_floors, rooms, worked, worked_leaves, worked_slabs, worked_vaults
from bake.cave_shell import field as fields
from bake.cave_shell.worked_doors import Doorway, guessed, head_of

BAYS, DECORATED, BRICK = "bays", "decorated", "brick"
BAYED = (BAYS, DECORATED)
FOOT_RUN = 1.0
PITCH, MARGIN = 8.0, 2.5
RUN_LEAST = 5.0
RIB_HALF, RIB_DEEP = 0.45, 0.22
ART_FIELD, ART_TOP = 3.6, 3.0
SCAN = 0.1
RETURN_MORE = 0.1
SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))
WAY_CLEAR = 1.30
STAIR_CLEAR = 1.50
GROOVE_AT, GROOVE_WIDE, GROOVE_DEEP = 0.27, 0.08, 0.05
PIER_FOOT = ((0.0, 1.30, 0.54), (0.22, 1.30, 0.54), (0.44, 1.02, 0.37))
PIER_HEAD = ((0.88, 1.02, 0.37), (0.55, 1.28, 0.48), (0.39, 1.28, 0.48), (0.25, 1.62, 0.62), (0.0, 1.62, 0.62))


def doorways(f):
    """[(room, step, line on the step's axis, band, from, to, crown over the floor, head, whether a moving slab shuts it from this room's face,
    whether its head is guessed())] of the openings the storey's worked rooms' frames and leaves stand in, each once a room it opens."""
    framed = fields.framed_by_side(f.place)
    out = []
    heights = dict(f.crowns)
    for k, step, other, _radius, (x, y) in f.open_ways():
        window = fields.window_of(framed, k, step, other)
        if window is None:
            continue
        a = 1 if step[0] else 0
        for (x0, y0, x1, _y1), windows, half in f.necks:
            line = (x0, y0)[1 - a]
            if (x0 == x1) != bool(a) or abs(line - (x, y)[1 - a]) > half + 1e-3:
                continue
            for box in windows:
                if box[a] < (x, y)[a] < box[a + 2]:
                    top = max([height for row, height in heights.items() if row[a] < (x, y)[a] < row[a + 2] and row[1 - a] <= (x, y)[1 - a] <= row[3 - a]], default=0.0)
                    out.append((k, step, line, half, box[a], box[a + 2], top, head_of(window), bool(window.get("seated")), guessed(window)))
    return list(dict.fromkeys(out))


def side_face(room, step, line, lo, hi, tall, profiles):
    """A dressing.Face of `room`'s wall across `step`, upright on `line`, from `lo` to `hi` along its axis."""
    a = 1 if step[0] else 0
    origin = (line, 0.0) if a else (0.0, line)
    return dressing.Face(origin, (0.0, 1.0) if a else (1.0, 0.0), (-step[0], -step[1]), lo, hi, room.floor, tall, tuple(profiles))


def faces(f, tall_of):
    """([dressing.Face], [(dressing.Soffit, Face)], [what does not fit]) of the storey's worked rooms, `tall_of`(room) their walls' height."""
    out, heads, amiss = [], [], []
    done = set()
    for k, step, line, band, lo, hi, top, head, _seated, _guessed in doorways(f):
        if (round(line, 3), bool(step[0]), round(lo, 3)) not in done and head != "square":
            done.add((round(line, 3), bool(step[0]), round(lo, 3)))
            r = f.place.rooms[k]
            door = Doorway((lo + hi) / 2.0, (hi - lo) / 2.0, top, head, top)
            heads.append((dressing.Soffit(door, band), side_face(r, step, line, lo, hi, top, ())))
    for r in f.whole:
        for step in SIDES:
            mine = sorted({row[2:] for row in doorways(f) if row[0] == r.id and row[1] == step}, key=lambda row: row[2])
            for row in mine:
                line, band, lo, hi, top, head, seated, told_no_outline = row
                door = Doorway((lo + hi) / 2.0, (hi - lo) / 2.0, top, head, tall_of(r), seated)
                wide = door.reveal[-1][0]
                if told_no_outline:
                    amiss.append((r.id, step, "head", "nothing tells its outline"))
                if door.thin:
                    amiss.append((r.id, step, "reveal", "%.2f of stone over the head" % (door.tall - door.top)))
                    continue
                near = [other for other in mine if other is not row and max(other[2] - hi, lo - other[3]) < 2.0 * wide]
                a = 1 if step[0] else 0
                ends = r.centre[a] - r.half[a] + worked.WALL, r.centre[a] + r.half[a] - worked.WALL
                if near or lo - ends[0] < wide or ends[1] - hi < wide:
                    amiss.append((r.id, step, "reveal", "no room beside the opening"))
                    continue
                if not door.round:
                    amiss.append((r.id, step, "reveal over the head", "%.2f of %.2f" % (door.tall - door.top, wide)))
                edge = line - (step[0] + step[1]) * band
                out.append(side_face(r, step, edge, *ends, tall_of(r), [dressing.Reveal(door, band)]))
    return out, heads, amiss


def roofs(f, tall, crowns):
    """The worked_vaults.Roofs of the storey, `tall` its rooms' heights and `crowns` those of their roofs."""
    vaults, reserves = {}, {}
    ways, framed = f.open_ways(), fields.framed_by_side(f.place)
    at = {r.id: i for i, r in enumerate(f.members)}
    drawn = f.open_ways(False)
    for r in f.worked:
        i, (cx, cy), (hx, hy) = at[r.id], r.centre, r.half
        mine = [row for row in ways if row[0] == r.id]
        ring = r.shape == "circle"
        thick = fields.RIB_HALF if ring else worked.WALL
        vaults[i] = worked_vaults.Vault(cx, cy, (min(hx, hy) if ring else hx) - thick, hy - thick, worked_vaults.spans(r, [row[1] for row in drawn if row[0] == r.id]),
                                        tall[i], crowns[i], ring)
        for _k, step, other, radius, (x, y) in mine:
            window = fields.window_of(framed, r.id, step, other)
            j = at.get(other.id, -1) if other is not None else -1
            half = radius if window is None else r.way_frame.shape(float(window["width"])) / 2.0
            height = plain_height(r, crowns[i], tall[j] if j >= 0 else None) if window is None \
                else r.way_frame.shape(float(window.get("height") or 0.0)) + worked_vaults.HEAD_OVER
            box = (*sorted((cx, x + step[0] * worked.WALL)), y - half, y + half) if step[0] else (x - half, x + half, *sorted((cy, y + step[1] * worked.WALL)))
            box = (box[0], box[2], box[1], box[3])
            if height > tall[i]:
                reserves.setdefault(i, []).append(worked_vaults.Reserve(box, 1 if step[0] else 0, min(height, crowns[i])))
    return worked_vaults.Roofs(tall, vaults, reserves)


def plain_height(room, crown, across):
    """How high a way with nothing in its opening stays open: as high as a flat roof of the room's kind, never over its crown nor the room across."""
    from bake.cave_shell import mesh
    own = min(mesh.HEIGHT[worked_vaults.kind(room)], crown)
    return own if across is None else min(own, max(across, 0.0))


def wall_line(room, step):
    """(line, from, to) of a worked room's wall across `step`: where it stands on the step's axis and how far it runs along it."""
    a = 1 if step[0] else 0
    line = room.centre[1 - a] + (step[0] + step[1]) * (room.half[1 - a] - worked.WALL)
    return line, room.centre[a] - room.half[a] + worked.WALL, room.centre[a] + room.half[a] - worked.WALL


def runs(f, room, step):
    """[(from, to)] along a wall where it stands whole on its own line: no opening, no doorway's deeper stone, no stair's cut."""
    line, lo, hi = wall_line(room, step)
    at = np.arange(lo + SCAN / 2.0, hi, SCAN)
    way = step[0] + step[1]
    before, behind = np.full(len(at), line - way * SCAN), np.full(len(at), line + way * SCAN)
    solid = (f(before, at) < 0.0) & (f(behind, at) > 0.0) if step[0] else (f(at, before) < 0.0) & (f(at, behind) > 0.0)
    edges = np.flatnonzero(np.diff(np.concatenate([[False], solid, [False]]).astype(int)))
    return [(max(at[a] - SCAN / 2.0, lo), min(at[b - 1] + SCAN / 2.0, hi)) for a, b in zip(edges[::2], edges[1::2], strict=True)]


def stations(length):
    """The axes of the bays along a wall `length` long: PITCH apart with even ends, closer where those would be under MARGIN."""
    if length < RUN_LEAST:
        return []
    count = max(int(np.round(length / PITCH)), 1)
    pitch = min(PITCH, (length - 2.0 * MARGIN) / max(count - 1, 1))
    return [length / 2.0 + (k - (count - 1) / 2.0) * pitch for k in range(count)]


def pier(at, spring, decorated):
    rows = PIER_FOOT + tuple((spring - down, wide, out) for down, wide, out in PIER_HEAD)
    low, high = PIER_FOOT[-1][0], spring - PIER_HEAD[0][0]
    grooves = tuple((side * GROOVE_AT, GROOVE_WIDE, GROOVE_DEEP, low, high) for side in (-1.0, 1.0)) if decorated else ()
    return dressing.Pier(at, rows, grooves)


def clear_of_ways(f, x, y):
    """How far plan points stand past what the walks through the storey's rooms (WAY_CLEAR) and its stairs and shafts (STAIR_CLEAR) keep free."""
    return np.minimum(f.near_lines(x, y, f.lines) - WAY_CLEAR, past_openings(f.collars, x, y) - STAIR_CLEAR)


def past_openings(collars, x, y):
    """How far plan points stand past the openings of the ways up and down that `collars` (field.collars()) are the hollow round."""
    from bake.cave_shell.ways import OPENING_WOBBLE
    return np.minimum.reduce([fields.outline_rect(x, y, *box) + OPENING_WOBBLE + fields.COLLAR for box in collars], axis=0, initial=fields.FAR) \
        + np.zeros(np.shape(x))


PIER_WIDE, PIER_OUT = (max(row[k] for row in PIER_FOOT + PIER_HEAD) / share for k, share in ((1, 2.0), (2, 1.0)))


class Bays(NamedTuple):
    """The bays of a room: the two walls their piers stand on (steps), the plan axis along those, and their `stations` along it."""
    pair: tuple
    axis: int
    stations: tuple


def needed(room, pair, at):
    """(from, to) of each of its two walls that the bay at `at` needs whole: the walls' all where they hold one bay alone."""
    _line, lo, hi = wall_line(room, pair[0])
    return (lo, hi) if hi - lo < 2.0 * RUN_LEAST else (at - PIER_WIDE - dressing.END_CUT, at + PIER_WIDE + dressing.END_CUT)


def bay_points(room, pair, axis, at):
    """((x, y) over the feet of a bay's piers, (x, y) under its rib)."""
    along, deep = (v.ravel() for v in np.meshgrid(np.linspace(at - PIER_WIDE, at + PIER_WIDE, 9), np.linspace(0.0, PIER_OUT, 5)))
    feet = np.concatenate([np.array(plan_points(room, step, along, deep)) for step in pair], axis=1)
    off, over = (v.ravel() for v in np.meshgrid(np.linspace(at - RIB_HALF, at + RIB_HALF, 5),
                                                np.linspace(-room.half[1 - axis], room.half[1 - axis], 41) + room.centre[1 - axis]))
    return feet, (over, off) if axis else (off, over)


def chosen(f, room, spring):
    """(Bays or None, [what does not fit]) of a room told to have bays (Room.work): paired piers on two walls across from each other and a rib over the
    room from one to the other, at the stations() where both stand on whole wall (runs()) and clear of every way, and leave ART_FIELD of wall free
    where a picture hangs; along the two walls that keep the most of them. A station that does not fit is left out whole."""
    if spring - RIB_DEEP < f.place.top:
        return None, [(room.id, (0, 0), "bays", "the walls are %.2f high" % spring)]
    standing = {step: runs(f, room, step) for step in SIDES}
    found = []
    for pair, axis in ((((0, 1), (0, -1)), 0), (((1, 0), (-1, 0)), 1)):
        _line, lo, hi = wall_line(room, pair[0])
        kept, left = [], []
        for off in stations(hi - lo):
            at = lo + off
            need = needed(room, pair, at)
            whole = all(any(p <= need[0] + SCAN and q >= need[1] - SCAN for p, q in standing[step]) for step in pair)
            feet, rib = bay_points(room, pair, axis, at)
            clear = float(clear_of_ways(f, *feet).min()) >= 0.0 and float(past_openings(f.collars, *rib).min()) >= 0.0
            (kept if whole and clear else left).append(at)
        amiss = [(room.id, pair[0], "bay", "%.2f along the wall" % (at - lo)) for at in left]
        for step in pair:
            if kept and step in art_steps(room) and art_free(standing[step], kept) < ART_FIELD:
                kept, amiss = [], [*amiss, (room.id, step, "bays", "no %.2f left for the picture" % ART_FIELD)]
        found.append((Bays(pair, axis, tuple(kept)), amiss))
    best, amiss = max(found, key=lambda row: len(row[0].stations))
    return (best if best.stations else None), amiss


def art_steps(room):
    return {rooms.STEP[side] for side in room.art_sides if side in rooms.STEP}


def art_free(spans, piers=()):
    """The longest stretch of a wall the piers at `piers` leave of its `spans`."""
    off = PIER_WIDE + dressing.EDGE
    return max((q - p for lo, hi in spans for p, q in gaps(lo, hi, [(at - off, at + off) for at in piers])), default=0.0)


def chosen_bays(f):
    """{room: (Bays or None, [what does not fit])} of the storey's rooms told to have them, as the tiles have them: a patch has its storey's."""
    from bake.cave_shell import mesh
    own = f.before or f
    return own.kept("worked_bays", lambda: {r.id: chosen(own, r, mesh.room_height(own.place, r)) for r in own.whole if r.work in BAYED})


def in_the_way(room, bays, at, opening=None, lines=(), collars=()):
    """Whether a way through the tiles' rock that a patch cuts takes the bay at `at`: its `opening` (step, from, to) a wall the bay stands on, its
    walk (`lines`) or the opening of a way up or down (`collars`) the room round it."""
    need = needed(room, bays.pair, at)
    if opening is not None and opening[0] in bays.pair and opening[1] < need[1] and opening[2] > need[0]:
        return True
    feet, rib = bay_points(room, bays.pair, bays.axis, at)
    near = [fields.segment(feet[0], feet[1], *line) - WAY_CLEAR for line in lines] + [past_openings(collars, *feet) - STAIR_CLEAR, past_openings(collars, *rib)]
    return min(float(row.min()) for row in near) < 0.0


def level_opening(f, row):
    """(step, from, to) along its room's side: what the level way `row` of open_ways() takes of it, with the deeper stone round a framed one."""
    k, step, other, radius, at = row
    room, a = f.place.rooms[k], 1 if step[0] else 0
    window = fields.window_of(fields.framed_by_side(f.place), k, step, other)
    half = radius if window is None else room.way_frame.shape(float(window["width"])) / 2.0 + worked.RETURN + RETURN_MORE
    return step, at[a] - half, at[a] + half


def passage_box(room, row):
    """The box a side passage (Place.passages) takes of its room, as one of field.collars() is of a way up or down."""
    from bake.cave_shell.ways import OPENING_WOBBLE
    xs, ys = zip(*(end[:2] for end in row[2:4]), strict=True)
    by = room.way + OPENING_WOBBLE + fields.COLLAR
    return min(xs) - by, min(ys) - by, max(xs) + by, max(ys) + by


def standing_bays(f, room):
    """(Bays or None) of a room in the field: the tiles' own, without those the ways a patch has cut go through."""
    bays = chosen_bays(f)[room.id][0] if room.id in chosen_bays(f) else None
    if bays is None or f.before is None:
        return bays
    before = {row[:2] + (getattr(row[2], "id", None),) for row in f.open_ways(False)}
    cut = [row for row in f.open_ways() if row[0] == room.id and row[:2] + (getattr(row[2], "id", None),) not in before]
    lines = [line for r, d, _w, o in f.cuts if r.id == room.id for line in fields.stub_lines(r, d, f.past(r, o, d))]
    collars = [box for box in f.collars if box not in f.before.collars]
    collars += [passage_box(room, row) for row in f.place.passages if row[0] == room.id and row not in f.before.place.passages]
    return bays._replace(stations=tuple(at for at in bays.stations if not in_the_way(room, bays, at, None, lines, collars)
                                        and not any(in_the_way(room, bays, at, level_opening(f, row)) for row in cut)))


def taken_by(before, room, opening=None, lines=(), collars=()):
    """[(x0, y0, x1, y1)] the strips of `room` from wall to wall, in the tiles' field `before`, that hold the bays in_the_way() of a way: its patch
    holds them whole, the foot of the walls beside them too."""
    found = chosen_bays(before).get(room.id)
    if found is None or found[0] is None:
        return []
    bays, (cx, cy), (hx, hy) = found[0], room.centre, room.half
    by = PIER_WIDE + dressing.EDGE + dressing.END_CUT + FOOT_RUN
    out = []
    for at in bays.stations:
        if in_the_way(room, bays, at, opening, lines, collars):
            out.append((cx - hx, max(at - by, cy - hy), cx + hx, min(at + by, cy + hy)) if bays.axis else (max(at - by, cx - hx), cy - hy, min(at + by, cx + hx), cy + hy))
    return out


def bays(room, spring, kept):
    """([(step, dressing.Pier)], [dressing.Rib]) of the Bays `kept` of a room."""
    if kept is None:
        return [], []
    (cx, cy), (hx, hy) = room.centre, room.half
    box = (cx - hx + worked.WALL, cy - hy + worked.WALL, cx + hx - worked.WALL, cy + hy - worked.WALL)
    return ([(step, pier(at, spring, room.work == DECORATED)) for at in kept.stations for step in kept.pair],
            [dressing.Rib(kept.axis, at, RIB_HALF, RIB_DEEP, box) for at in kept.stations])


def gaps(lo, hi, taken):
    """[(from, to)] what the stretches `taken` leave of one from `lo` to `hi`."""
    edges = [lo, *(min(max(v, lo), hi) for span in sorted(taken) for v in span), hi]
    return [(p, q) for p, q in zip(edges[::2], edges[1::2], strict=True) if q > p]


def plan_points(room, step, along, deep):
    """Plan points `deep` units in from a worked room's wall across `step`, `along` it."""
    line, _lo, _hi = wall_line(room, step)
    through = line - (step[0] + step[1]) * deep
    return (through, along) if step[0] else (along, through)


def courses(spans, piers, spring, shaded):
    """The foot and, where `shaded`, the shadow under the roof along the stretches `spans` of a wall, stopping END_CUT short of their ends and at the
    `piers`."""
    out = []
    for lo, hi in spans:
        ends = [lo + dressing.END_CUT, *(v for p in sorted(piers, key=lambda p: p.at) if lo < p.at < hi for v in (p.at - reach_of(p), p.at + reach_of(p))),
                hi - dressing.END_CUT]
        for a, b in zip(ends[::2], ends[1::2], strict=True):
            if b - a >= FOOT_RUN:
                out += [dressing.Course(a, b, dressing.FOOT), *([dressing.Course(a, b, dressing.SHADOW, spring, True)] if shaded else [])]
    return out


def reach_of(one):
    return max(wide for _height, wide, _out in one.rows) / 2.0 + dressing.EDGE


def wall_faces(f, tall_of):
    """([dressing.Face], [dressing.Rib], [what does not fit]) of the walls themselves of the storey's rooms that keep their size."""
    out, ribs, amiss = [], [], []
    for r in f.whole:
        spring = tall_of(r)
        standing = {step: runs(f, r, step) for step in SIDES}
        piers, own = bays(r, spring, standing_bays(f, r))
        ribs += own
        amiss += chosen_bays(f)[r.id][1] if r.id in chosen_bays(f) else []
        for step in SIDES:
            mine = [one for on, one in piers if on == step]
            line, lo, hi = wall_line(r, step)
            art = step in art_steps(r)
            if art and (spring < ART_TOP or art_free(standing[step]) < ART_FIELD):
                amiss.append((r.id, step, "picture", "%.2f of wall, %.2f high" % (art_free(standing[step]), spring)))
            profiles = [*courses(standing[step], mine, spring, not art or spring - dressing.SHADOW[-1][0] >= ART_TOP), *mine]
            if r.work == BRICK:
                profiles += brickwork.laid(standing[step], r.floor, spring)
            if profiles:
                out.append(side_face(r, step, line, lo, hi, spring, profiles))
    return out, ribs, amiss


def planned(f):
    """(faces, ribs, heads, vaults, [what does not fit]) of the storey's worked rooms: all dressing.dressed() cuts into them."""
    from bake.cave_shell import mesh

    def make():
        def tall_of(r):
            return mesh.room_height(f.place, r)
        found, heads, amiss = faces(f, tall_of)
        walls, ribs, left = wall_faces(f, tall_of)
        own = mesh.worked_roofs(f)
        vaults = [dressing.Curved(own, i, r.floor) for i, r in enumerate(f.members) if i in own.vaults]
        return found + walls, ribs, heads, vaults, amiss + left

    return f.kept("worked_plan", make)


def cut(f, parts):
    """`parts` {name: (points, normals, triangles)} of the storey with its worked rooms' profiles in them."""
    return dressing.dressed(parts, *planned(f)[:4], lambda x, y: f.worked_off(x, y) <= worked.WALL + worked.AT_LINE)


def unfit(f):
    """[(room, step of the side, profile, why)] of what the storey's worked rooms leave out for want of room."""
    return planned(f)[4] + worked_slabs.fits(f)[1] + worked_leaves.found(f.place, f.storey)[1] + [(r.id, (0, 0), "floor", "%s has no surface here" % laid_floors.held(r)) for r in f.worked if laid_floors.held(r)]
