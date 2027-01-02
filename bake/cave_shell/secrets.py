"""A cave's hidden exits, level ones and ways up and down. The cave's tiles hold them as solid rock, so nothing there can give one away. Each
end of a hidden way is baked apart, as the rock round it with the way cut: a small patch the game shows, in place of that rock, once the
character may know the way. A way up or down has its hollow, its hole and its lining in the patch, as one that shows has them in the tiles
(FIX.1938). Where the patches of two hidden ways of a room lie over each other, neither holds the other's opening:
each set of the room's ways has a joint patch too, drawn in place of its ways' own once all of them are known (wanted(), drawn()).
The patch is cut from the storey's own field with that one way added (fields.StoreyField's `cut`), so its walls meet the tiles' round it
and its cap rolls down where theirs does (FIX.655: from a field of its own, worked out from the rooms near it, the vine veil's patch at
110035 stood off the tiles' walls and ran its cap flat to its far end past their rolled edge)."""
from __future__ import annotations

from itertools import combinations

import numpy as np

from bake.cave_shell import blocks, laid_floors, mesh, packing, panel, rooms as R, surface, tone, ways, worked_walls
from bake.cave_shell.field import COLLAR, CUT_BLEND, PASSAGE_PAST, StoreyField, holds_its_ways, level_ways, stub_lines, walk_to, way_past

INWARD = 6.5      # units the patch reaches into the room from its side, at least
LEAN_CLEAR = 3.5  # units past where the tiles' hollow begins along the way that it reaches, at least: the rock closing the way leans out
                  # over the hollow, and the game cuts the tiles straight down under the patch, so a closing wall at its near edge left its
                  # top behind as a shard hanging over the room (FIX.655: 110035, whose hollow ends just short of the room's middle)
ACROSS = 6.5      # units either side of the way
LAP = 0.4         # how far the patch runs under the rock it replaces, but for its far end
END_PAST = 0.6   # past the end of a way that leaves the shell (field.way_past())
WINDOW = 6.0      # units round the patch over which its field is meshed (mesh.build() closes the outline at the window's border)
PASSAGE_ROUND = PASSAGE_PAST + 1.0   # units round a side passage's hollow, its melt into the rooms'
CLEAR_IN = 1.5    # units in from its edges at which a patch is all but its own field (field.CUT_BLEND)
BACK_IN = 1.0     # units before the side between two rooms a way's dark back stands where the rock past the side is held shut
TONE_ROUND = 1.5  # units round a rock door's arch within which the wall's points give the door its tone
SHORT_OF = 1.0    # units a patch ends short of another it must not lie over, LAP round both
BLEND = 2.0       # units in from the patch's edges over which its floor meets the cave's own, so no step shows where it is laid in


def reach(main, r, direction):
    """Units the patch of a hidden way out of room `r` reaches in from its side: INWARD, or LEAN_CLEAR past where the tiles' field `main`
    turns hollow along the way's line, whichever is more, but not past the room's far side."""
    if main is None:
        return INWARD
    hx, hy = r.half
    dx, dy = direction
    side = hx if dx else hy
    sx, sy = R.side_point(r, direction)
    t = np.arange(0.0, 2 * side, 0.25)
    hollow = main(sx - dx * t, sy - dy * t) < -0.5
    if not hollow.any():
        return INWARD
    return float(min(max(INWARD, t[int(np.argmax(hollow))] + LEAN_CLEAR), 2 * side))


def bounds(r, direction, past, inward=INWARD):
    """The patch's (x0, y0, x1, y1) in plan units, and which of its four edges is its far end."""
    (cx, cy), (hx, hy) = r.centre, r.half
    dx, dy = direction
    side = hx if dx else hy
    sx, sy = R.side_point(r, direction)
    ends = sorted((side - inward, side + past)) if dx + dy > 0 else sorted((-side - past, -side + inward))
    if dx:
        return (cx + ends[0], sy - ACROSS, cx + ends[1], sy + ACROSS), (0 if dx < 0 else 2)
    return (sx - ACROSS, cy + ends[0], sx + ACROSS, cy + ends[1]), (1 if dy < 0 else 3)


def clip_side(poly, axis, value, below):
    """The part of a convex polygon [(point, normal)] on one side of the plane `axis` = `value` (plan axis 0: x, 2: z)."""
    out = []
    for i in range(len(poly)):
        (a, na), (b, nb) = poly[i], poly[(i + 1) % len(poly)]
        ina = a[axis] <= value if below else a[axis] >= value
        inb = b[axis] <= value if below else b[axis] >= value
        if ina:
            out.append((a, na))
        if ina != inb:
            k = (value - a[axis]) / (b[axis] - a[axis])
            out.append((a + (b - a) * k, na + (nb - na) * k))
    return out


def crop(parts, box, sharp):
    """`parts` inside the patch's box and LAP past it, but at its edges `sharp`."""
    edge = [box[0] - LAP, box[1] - LAP, box[2] + LAP, box[3] + LAP]
    for i in sharp:
        edge[i] = box[i]
    x0, y0, x1, y1 = edge
    planes = ((0, x0, False), (0, x1, True), (2, -y1, False), (2, -y0, True))     # a point is (x, height, -y)
    out = {}
    for name, (v, n, tri) in parts.items():
        tri = np.asarray(tri).reshape(-1, 3)
        if not len(tri):
            continue
        p = v[tri]
        x, z = p[:, :, 0], p[:, :, 2]
        whole = (x.min(1) >= x0) & (x.max(1) <= x1) & (z.min(1) >= -y1) & (z.max(1) <= -y0)
        touch = ~whole & (x.max(1) > x0) & (x.min(1) < x1) & (z.max(1) > -y1) & (z.min(1) < -y0)
        vs, ns, ts, at = [], [], [], 0
        if whole.any():
            used, local = np.unique(tri[whole], return_inverse=True)
            vs.append(v[used])
            ns.append(n[used])
            ts.append(local.reshape(-1, 3))
            at = len(used)
        for k in np.flatnonzero(touch):
            poly = [(v[i], n[i]) for i in tri[k]]
            for axis, value, below in planes:
                poly = clip_side(poly, axis, value, below)
                if len(poly) < 3:
                    break
            if len(poly) < 3:
                continue
            vs.append(np.array([q for q, _ in poly]))
            nn = np.array([m for _, m in poly])
            ns.append(nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9))
            ts.append(np.array([[at, at + i, at + i + 1] for i in range(1, len(poly) - 1)]))
            at += len(poly)
        if ts:
            out[name] = (np.vstack(vs), np.vstack(ns), np.vstack(ts))
    return out


def meet_floor(part, f, main, box, far):
    """The patch's floor `part` eased into `main`'s floor over BLEND from its edges, but for its far ends (the ways' own)."""
    v, n, tri = part
    x, y = v[:, 0], -v[:, 2]
    edges = [x - box[0], y - box[1], box[2] - x, box[3] - y]
    for i in far:
        edges[i] = np.full(x.shape, 1e9)
    share = np.clip(np.minimum.reduce(edges) / BLEND, 0.0, 1.0)
    share = share * share * (3.0 - 2.0 * share)
    own = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
    theirs = mesh.floor_field(main, x, y, main(x, y), mesh.SEED)
    v = v.copy()
    v[:, 1] = v[:, 1] + (theirs - own) * (1.0 - share)
    return v, mesh.normals(v, tri), tri


def level_box(place, row, main=None):
    """(the patch's box, which edge is its far end, whether the way meets another shell room's side) of a hidden level way, a row of
    Place.secrets."""
    room, direction, _word, other = row
    r, o = place.rooms[room], place.rooms.get(other)
    side = R.shared_side(r, o) if o is not None and o.shell and o.storey == r.storey else None
    meets = side is not None and R.step_to(r, side) == (int(direction[0]), int(direction[1]))
    past = R.CELL if R.end_of(place, room, other, direction) == R.OPEN_END else way_past(place, r, other, direction) + END_PAST
    box, far = bounds(r, direction, 0.0 if meets else past, reach(main, r, direction))
    return around(box, bays_of(place, (room, row[2]), main)), far, meets


def storey_of(place, storey, main):
    """`main`, or the storey's field where that is None and a room of worked stone there is told to have bays (worked_walls.chosen())."""
    return StoreyField(place, storey) if main is None and any(r.work in worked_walls.BAYED and r.storey == storey for r in place.rooms.values()) else main


def bays_of(place, way, main):
    """The strips (worked_walls.taken_by()) of the bays `way` (room, direction) goes through: its patch has the room without them."""
    room = place.rooms[way[0]]
    if main is None or room.work not in worked_walls.BAYED:
        return []
    if way in place.hidden_passages:
        return worked_walls.taken_by(main, room, collars=[worked_walls.passage_box(room, place.hidden_passages[way])])
    if way in place.way_spots:
        x0, y0, x1, y1 = ways.hole_box(place.way_spots[way], room)
        by = ways.OPENING_WOBBLE + COLLAR
        return worked_walls.taken_by(main, room, collars=[(x0 - by, y0 - by, x1 + by, y1 + by)])
    row = next(row for row in place.secrets if row[0] == way[0] and row[2] == way[1])
    step = tuple(row[1])
    return [strip for own in level_ways(place, room.storey, [row])
            if own[0] == room.id and own[1] == step and (own[2] is None or own[2].id == str(row[3]))
            for strip in worked_walls.taken_by(main, room, worked_walls.level_opening(main, own), stub_lines(room, row[1], way_past(place, room, row[3], row[1])))]


def around(box, strips):
    """The box round `box` and the boxes `strips`."""
    held = [box, *strips]
    return (min(b[0] for b in held), min(b[1] for b in held), max(b[2] for b in held), max(b[3] for b in held))


def overlap(a, b, laps=2):
    """Whether two patches' boxes lie over each other, LAP round both, or (`laps` 1) either one's LAP over the other's box: two rooms' patches
    may end LAP apart at the side between them, where each keeps the rock as the tiles have it."""
    apart = laps * LAP - 1e-6
    return a[0] - apart < b[2] and b[0] - apart < a[2] and a[1] - apart < b[3] and b[1] - apart < a[3]


def way_box(place, way):
    """The box of the patch of a hidden way up or down `way` (room, direction): its footprint and its opening, as far round them as the
    hollow is open there (field.collars()), in a passage or a small chamber the walk to it too (field.walk_to()), and CUT_BLEND more, where the
    patch eases out. A side passage's (Place.hidden_passages): its foot and head, PASSAGE_ROUND round its hollow."""
    room = place.rooms[way[0]]
    if way in place.hidden_passages:
        return to_side(place, way, grown_box([((x, y, x, y), room.way + PASSAGE_ROUND) for x, y, _h in place.hidden_passages[way][2:]]))
    anchor = place.way_spots[way]
    held = [(box, ways.OPENING_WOBBLE + COLLAR) for box in (ways.hole_box(anchor, room), ways.piece_box(way[1], anchor, room)) if box is not None]
    if not holds_its_ways(room):
        held += [((x, y, x, y), room.way) for x, y in walk_to(room, anchor)]
    return grown_box(held)


def least_box(place, way):
    """The box the patch of a hidden way up or down must hold for the way to stand clear in it: its footprint and its opening, or a side
    passage's hollow, and CLEAR_IN more, where the patch has eased out to the tiles' rock."""
    room = place.rooms[way[0]]
    if way in place.hidden_passages:
        boxes = [(x - room.way, y - room.way, x + room.way, y + room.way) for x, y, _h in place.hidden_passages[way][2:]]
    else:
        anchor = place.way_spots[way]
        boxes = [box for box in (ways.hole_box(anchor, room), ways.piece_box(way[1], anchor, room)) if box is not None]
    return to_side(place, way, (min(b[0] for b in boxes) - CLEAR_IN, min(b[1] for b in boxes) - CLEAR_IN,
                                max(b[2] for b in boxes) + CLEAR_IN, max(b[3] for b in boxes) + CLEAR_IN))


def edge_to(room, side):
    """(which edge of a box, the side's coordinate, +1 or -1 outward) of `side` of `room`."""
    dx, dy = R.step_to(room, side)
    return (0 if dx < 0 else 2) if dx else (1 if dy < 0 else 3), side[0] if dx else side[1], dx + dy


def to_side(place, way, box):
    """`box` ended at the side between the two rooms of a hidden side passage of one storey: each end opens its own room's part."""
    back = place.other_end(way)
    if back is None:
        return box
    room = place.rooms[way[0]]
    edge, at, _sign = edge_to(room, R.shared_side(room, place.rooms[back[0]]))
    return tuple(at if i == edge else v for i, v in enumerate(box))


def grown_box(held):
    """The box round `held` [(box, how far round it)] and CUT_BLEND more."""
    grown = [(x0 - by, y0 - by, x1 + by, y1 + by) for (x0, y0, x1, y1), by in held]
    return (min(b[0] for b in grown) - CUT_BLEND, min(b[1] for b in grown) - CUT_BLEND,
            max(b[2] for b in grown) + CUT_BLEND, max(b[3] for b in grown) + CUT_BLEND)


def hidden_ways(place, storey):
    """[(room, direction)] of the storey's hidden ways up and down, side passages too. A room it borrows from another storey (place.banks,
    rooms.seen_from()) has its ways on its own storey: a patch of it here would take the place of the one there."""
    ways_ = {way for way, anchor in place.way_spots.items() if anchor.get("hidden")} | set(place.hidden_passages)
    return sorted(way for way in ways_ if place.rooms[way[0]].storey == storey and way[0] not in place.banks)


def boxes_of(place, storey, main=None):
    """{(room, direction): the box of its patch} of the storey's hidden ways, level or not. A way up's or down's ends
    short of another room's patch that lies over it: at the side of its room, or where that patch begins, whichever comes first and leaves the
    way clear (least_box()). Where neither does, the two lie over each other and have a joint patch (wanted())."""
    main = storey_of(place, storey, main)
    level = {(row[0], row[2]): level_box(place, row, main)[0] for row in place.secrets if place.rooms[row[0]].storey == storey}
    own = {way: around(way_box(place, way), bays_of(place, way, main)) for way in hidden_ways(place, storey)}
    out = dict(level)
    for way, box in own.items():
        kept, r, least = list(box), place.rooms[way[0]], least_box(place, way)
        for other, theirs in {**level, **own}.items():
            side = R.shared_side(r, place.rooms[other[0]]) if other[0] != way[0] and overlap(box, theirs) else None
            if side is None:
                continue
            edge, on, sign = edge_to(r, side)
            for at in (on - sign * LAP, theirs[(edge + 2) % 4] - sign * SHORT_OF):
                if (at - least[edge]) * sign >= 0.0:
                    kept[edge] = (min if sign > 0 else max)(kept[edge], at)
                    break
        out[way] = tuple(kept)
    return out


def wanted(place, storey, main=None):
    """[((room, direction), ...)] of every patch of a storey: one a hidden way, and one for each set of a room's hidden ways two of whose
    patches lie over each other, the rooms taken together whose patches do, where a way up or down or one that goes through a bay (bays_of()) is
    one of the two. Its ways are seated (ways.seat())."""
    main = storey_of(place, storey, main)
    boxes = boxes_of(place, storey, main)
    out = [(way,) for way in boxes]
    upright = set(hidden_ways(place, storey)) | {way for way in boxes if bays_of(place, way, main)}
    touching = [(a, b) for a, b in combinations(boxes, 2) if (a in upright or b in upright or a[0] == b[0]) and overlap(boxes[a], boxes[b], 2 if a[0] == b[0] else 1)]
    together = {way[0]: (way[0],) for way in boxes}
    for (a, _), (b, _) in touching:
        if together[a] is not together[b]:
            joined = together[a] + together[b]
            together.update(dict.fromkeys(joined, joined))
    for rooms in dict.fromkeys(together.values()):
        mine = [way for way in boxes if way[0] in rooms]
        if any(a in mine for a, _b in touching):
            out += [some for n in range(2, len(mine) + 1) for some in combinations(mine, n)
                    if upright.intersection(some) or any(a in some and b in some for a, b in touching)]
    return out


def drawn(rows, known):
    """The keys of `rows` (a frame's patches) the game draws where `known`(key) says the character may know a way (CaveSecretDraw.drawn()): a
    joint patch in place of its ways' own, the one of the most ways first."""
    out, held = [], set()
    for key in sorted(rows, key=lambda key: -len(rows[key].get("ways", [key]))):
        own = rows[key].get("ways", [key])
        if held.isdisjoint(own) and all(map(known, own)):
            out.append(key)
            held.update(own)
    return out


def unmet(place, row, some):
    """Whether the way back of a hidden level way `row` is hidden too and none of `some`."""
    back = next(((room, word) for room, _direction, word, other in place.secrets if room == row[3] and other == row[0]), None)
    return back is not None and back not in some


def field_with(place, some, main=None):
    """(field, box, its far edges, those of them the patch ends at sharply) of the patch of the hidden ways `some` ((room, direction)) of one
    storey: the tiles' field with those ways cut, and a way up or down in it as one that shows. A level way into a room whose own way back
    is hidden and not of `some` is cut as far as the side between them: past it, in a patch that reaches there, stands the tiles' rock."""
    storey = place.rooms[some[0][0]].storey
    main = storey_of(place, storey, main)
    boxes = boxes_of(place, storey, main)
    each = {room: [pick(boxes[way][i] for way in some if way[0] == room) for i, pick in enumerate((min, min, max, max))] for room, _word in some}
    upright = {way for way in some if way in place.way_spots or way in place.hidden_passages}
    cut, far, sharp, held = [], [], [], []
    for row in place.secrets:
        room, direction, word, other = row
        if (room, word) not in some:
            continue
        own, edge, meets = level_box(place, row, main)
        cut += [row for row in [(room, direction, other)] + ([(other, (-direction[0], -direction[1]), room)] if meets else []) if row not in cut]
        if other in each and meets and unmet(place, row, some):
            held.append((room, other, (edge % 2, own[edge], 1 if edge > 1 else -1)))
        each[room][edge] = own[edge]
        far.append((room, edge))
        if not meets and R.end_of(place, room, other, direction) != R.OPEN_END:
            sharp.append((room, edge))
    for room, word in some:
        back = place.other_end((room, word))
        if back is None or back in some:
            continue
        edge, at, sign = edge_to(place.rooms[room], R.shared_side(place.rooms[room], place.rooms[back[0]]))
        each[room][edge] = at
        far.append((room, edge))
        if back[0] in each:
            held.append((room, back[0], (edge % 2, at, sign)))
    box = tuple(pick(b[i] for b in each.values()) for i, pick in enumerate((min, min, max, max)))
    far, sharp = ([edge for room, edge in ends if each[room][edge] == box[edge]] for ends in (far, sharp))
    tiles = main if main is not None else StoreyField(place, storey)
    f = StoreyField(place.found(upright) if upright else place, storey, cut=(cut, box, far, held), tiles=tiles,
                    window=(box[0] - WINDOW, box[1] - WINDOW, box[2] + WINDOW, box[3] + WINDOW))
    f.level_only = not upright
    if f.worked:
        f.before = tiles
    return f, box, far, sharp


def field_of(place, room, direction, other, main=None):
    """(field, box, its far edge, whether the way meets another shell room's side) of the patch of one hidden level way."""
    row = next(row for row in place.secrets if row[0] == room and tuple(row[1]) == tuple(direction) and row[3] == other)
    f, box, (far,), _sharp = field_with(place, ((room, row[2]),), main)
    return f, box, far, level_box(place, row, main)[2]


def door_tone(f, parts, room, word, other, clear):
    """[r, g, b]: the mean tone of the wall points of `parts` round the arch `clear` of `room`'s rock door `word`, each as the game draws it (none
    above 1), or None where the door has no arch or no wall stands round it."""
    walls = [parts[name][0] for name in ("walls", "walls_high") if name in parts]
    if clear[0] <= 0.0 or not walls:
        return None
    o, step = f.place.rooms.get(other), R.STEP[word]
    side = R.shared_side(room, o) if o is not None and o.storey == room.storey else None
    mx, my = R.crossing_of(room, side) if side else R.side_point(room, step)
    v = np.concatenate(walls)
    x, high, y = v[:, 0] - mx, v[:, 1] - room.floor, -v[:, 2] - my
    past = np.maximum(np.abs(x * step[1] - y * step[0]) - clear[0], 0.0)
    over = np.maximum(high - clear[1], 0.0) + np.maximum(-high, 0.0)
    near = past ** 2 + (x * step[0] + y * step[1]) ** 2 + over ** 2 <= TONE_ROUND ** 2
    if not near.any():
        return None
    return [round(float(c), 3) for c in np.clip(surface.at(f, v[near]), 0.0, 1.0).mean(axis=0)]


def level_row(place, f, room, word, row, parts, main=None):
    """A single hidden level way's own part of its patch's header row `row`: the way's other end, the dark back it shows while that end is not
    known, and its door's clear width and tone, the latter from the patch's own walls `parts`. The dark back stands BACK_IN before the side where a joint patch has the tiles' rock there (field_with()), but at
    the side where a door's rubble stands before that rock."""
    r = place.rooms[room]
    _room, direction, _word, other = way = next(way for way in place.secrets if way[0] == room and way[2] == word)
    o, meets = place.rooms.get(other), level_box(place, way)[2]
    door = place.doors.get("%s:%s" % (room, word))
    clear = mesh.door_clear(f, r, o) if meets else None
    if door is not None:
        door.setdefault("clear", clear if meets else mesh.side_clear(f, r, direction))
        mean = door_tone(f, parts, r, word, other, door["clear"])
        if mean:
            door["tone"] = mean
    if not meets:
        return
    row["back"] = next((d for k, _, d, b in place.secrets if k == other and b == room), "")
    x0, y0, x1, y1 = R.shared_side(r, o)
    mx, my = R.crossing_of(r, (x0, y0, x1, y1))
    wide = clear[0] + 0.6
    if door is None and any((room, word) in some and any(one[0] == other for one in some) and unmet(place, way, some) for some in wanted(place, r.storey, main)):
        mx, my = mx - direction[0] * BACK_IN, my - direction[1] * BACK_IN
    a = (mx, my - wide) if x0 == x1 else (mx - wide, my)
    b = (mx, my + wide) if x0 == x1 else (mx + wide, my)
    row["end"] = [round(a[0], 3), round(-a[1], 3), round(b[0], 3), round(-b[1], 3), round(r.floor - 0.3, 3), round(r.floor + clear[1] + 0.6, 3)]


def passage_row(place, f, way, row, main=None):
    """A single patch of one end of a hidden side passage of one storey: the other end, and the dark back it shows at the side between the
    rooms while that end is not known, BACK_IN before it where a joint patch holds the rock past the side."""
    back = place.other_end(way)
    r = place.rooms[way[0]]
    side = R.shared_side(r, place.rooms[back[0]])
    edge, at, sign = edge_to(r, side)
    foot, head = place.hidden_passages[way][2:]
    axis = edge % 2
    t = (at - foot[axis]) / ((head[axis] - foot[axis]) or 1.0)
    cross = [foot[i] + (head[i] - foot[i]) * min(max(t, 0.0), 1.0) for i in (0, 1)]
    cross[axis] = at
    half, top, _deep = mesh.opening_clear(f, *cross, (abs(axis), abs(1 - axis)))
    floor = float(mesh.heights(f, np.array([cross[0]]), np.array([cross[1]]))[0][0])
    if any(way in some and back not in some and any(one[0] == back[0] for one in some) for some in wanted(place, r.storey, main)):
        cross[axis] -= sign * BACK_IN
    wide = half + 0.6
    a, b = list(cross), list(cross)
    a[1 - axis] -= wide
    b[1 - axis] += wide
    row["back"] = back[1]
    row["end"] = [round(a[0], 3), round(-a[1], 3), round(b[0], 3), round(-b[1], 3), round(floor - 0.3, 3), round(floor + top + 0.6, 3)]


def far_of(place, way):
    return place.hidden_passages[way][1] if way in place.hidden_passages else place.way_spots[way].get("far", "")


def opened(f, whole, storey):
    """`whole`, the mesh parts of a patch's field `f`, with its ways opened as the tiles' are (ways.opened(), blocks.cut()) and then the sliding
    panels' (panel.opened()): after the walls' faces, which would break up a shaft's straight stone as well."""
    return panel.opened(blocks.cut(f, ways.opened(whole, panel.withheld(f.place), storey)), f.place, storey)


def patches(place, storey, grown=(), main=None, which=None):
    """[(key, its header row, its raw block)] of a storey's hidden ways: "room:direction" for one way, the ways' keys joined by "+" for a joint
    patch, which its row's `ways` lists. `main`: the storey's own field, whose floor the patch's meets. `which`: only these of wanted() (the cave
    shell's pool bakes each apart, step.py)."""
    out = []
    others = {(room, word): other for room, _direction, word, other in place.secrets}
    for some in wanted(place, storey, main) if which is None else which:
        f, box, far, sharp = field_with(place, some, main if main is not None else StoreyField(place, storey))
        f.aprons = grown
        whole = mesh.open_voids(mesh.build(f), f)
        if main is not None and "floor" in whole:
            whole["floor"] = meet_floor(whole["floor"], f, main, box, far)
        parts = crop(opened(f, whole, storey), box, sharp)
        if not parts:
            continue
        keys = ["%s:%s" % way for way in some]
        row = {"storey": storey, "rect": [round(box[0], 3), round(-box[3], 3), round(box[2], 3), round(-box[1], 3)]}
        if len(some) > 1:
            row["ways"] = keys
        else:
            row = {"other": str(others[some[0]] if some[0] in others else far_of(place, some[0])), **row}
            if place.hidden_passages.get(some[0]) in place.lips:
                row["lip"] = "%s:up" % row["other"]
            if some[0] in others:
                level_row(place, f, *some[0], row, parts, main)
            elif place.other_end(some[0]):
                passage_row(place, f, some[0], row, main)
        raw = packing.pack_tile(packing.one_block(laid_floors.lay(f, parts)), lambda v, f=f: surface.at(f, v), lambda v, floor, f=f: tone.layers_at(f, v[:, 0], -v[:, 2], floor))
        out.append(("+".join(keys), row, raw))
    return out
