"""A vertical way (a way up or down) of a cave shell room, as the shell cuts and seats it (blocks B10b, B10c; FIX.795).

Where each way stands is decided once, by the bake's rules (bake/steps/bake_ways.gd, WayRules), and read here from the way records
(bake/ways/way_records.py, through rooms.spot_ways()): the shell cuts the opening of each way its rock's rule placed (a way down's shaft through
the ground and lid, a way up's through the ceiling, ADR 0185), lines it (FIX.779/780) and seats every way on its open floor (seat()); the
seated spots go back into the records (seated()). Nothing here places a way.
"""
from __future__ import annotations

import math

import numpy as np

from bake.cave_shell.distinct import distinct
from bake.shared.cave_way_size import ARROW_HALF


def piece_box(direction, anchor, room):
    """The plan rectangle (x0, y0, x1, y1) of a way's footprint in `room` (its record's `footprint_off` at its spot, the game's geometry),
    read in the room's frame (Room.way_frame, FIX.905)."""
    from bake.ways import way_records
    return way_records.piece_box(direction, anchor, room.way_frame)


def hole_box(anchor, room):
    """The plan rectangle (x0, y0, x1, y1) a way of `room` opens: its record's `opening_off` at its spot (a way down's hole, a way up's in
    the ceiling, WayShape.OPENING_MARGIN past the way: the game's shape and margin), read in the room's frame (Room.way_frame, FIX.905)."""
    from bake.ways import way_records
    return way_records.hole_box(anchor, room.way_frame)


CUT_PARTS = ("floor", "rim", "cap", "bed")
PULLED_PARTS = ("floor", "bed", "ceiling", "dark")


def shaft_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the footprints of the ways down of the shell rooms on `storey` that show (a hidden way
    keeps the floor whole, as the game keeps it), at the spot the rules give them."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "down" or room.storey != storey or anchor.get("hidden"):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


CEILING_PARTS = ("ceiling", "dark", "cap")


def arrow_points(place, storey):
    """(N, 2) plan points (east, north) of the arrows of every way of `storey`'s rooms, as seated: what no wall leans over (mesh.lean_off_arrows())."""
    from bake.ways import way_records
    points = [way_records.arrow_spot(a, place.rooms[k].way_frame) for (k, _d), a in place.way_spots.items()
              if k in place.rooms and place.rooms[k].storey == storey]
    return np.array(points, float).reshape(-1, 2)


def up_boxes(place, storey, hidden=False):
    """[(room id, (x0, y0, x1, y1))] in plan units: the openings of the ways up of the shell rooms on `storey` that show (a hidden way keeps the
    ceiling whole), as their records give them (hole_box()). `hidden`: the hidden ones' too, for what tiles and patches must hold alike (brows.pierced())."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "up" or room.storey != storey or (anchor.get("hidden") and not hidden):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


def shows_sky(place, k):
    """Whether the way up of shell room `k` leads onto land under the open sky (Place.open_land): its opening shows the sky, so nothing is
    drawn over it."""
    return str((place.way_spots.get((k, "up")) or {}).get("far", "")) in place.open_land


SEAT_CLEAR, SEAT_MOST, SEAT_STEP, SEAT_RAYS = 1.4, 4.0, 0.5, 16
SEAT_FINE, SEAT_FREE_MOST = 0.2, 3.0

def nearest_clear(spot, clearance, inside, most=SEAT_MOST, step=SEAT_STEP, apart=None):
    """`spot` where `clearance` holds there, else the nearest point inside the room (`inside`) where it does, on rings `step` apart out to
    `most` (the clearest on the first ring that has one), SEAT_RAYS points to a ring, or as many as keep them `apart` from each other where that
    is more; with none, the clearest point seen."""
    best = (clearance(spot[0], spot[1]), list(spot))
    if best[0] >= 0.0:
        return list(spot)
    radius = step
    while radius <= most + 1e-9:
        found = None
        rays = SEAT_RAYS if apart is None else max(SEAT_RAYS, math.ceil(2.0 * np.pi * radius / apart))
        for i in range(rays):
            angle = 2.0 * np.pi * i / rays
            x, y = spot[0] + np.cos(angle) * radius, spot[1] + np.sin(angle) * radius
            if not inside(x, y):
                continue
            c = clearance(x, y)
            if c > best[0]:
                best = (c, [x, y])
            if c >= 0.0 and (found is None or c > found[0]):
                found = (c, [x, y])
        if found is not None:
            return found[1]
        radius += step
    return best[1]


def mouth_clear():
    from bake.cave_shell import mesh
    return mesh.FOOT_LEAN + ARROW_HALF


def in_own(room, x, y):
    """Units a plan point lies inside `room`'s own rectangle (negative outside it)."""
    (cx, cy), (hx, hy) = room.centre, room.half
    return min(hx - abs(x - cx), hy - abs(y - cy))


def off_necks(f, room, anchor):
    """How far the opening of a way, a hidden one too (cut once it is found), at its spot (hole_box(), with its wobble) keeps off the rock of its storey's necks
    (StoreyField.neck_rock()), read round the opening's outline: negative where a framed side's wall would stand within HOLE_CLEAR of it
    (the edge its cut needs)."""
    if not getattr(f, "necks", None):
        return 1e9
    x0, y0, x1, y1 = hole_box(anchor, room)
    xs = np.array([x0, (x0 + x1) / 2.0, x1])
    px, py = np.meshgrid(xs, np.array([y0, (y0 + y1) / 2.0, y1]))
    return float(-np.max(f.neck_rock(px.ravel(), py.ravel()))) - OPENING_WOBBLE - HOLE_CLEAR


def seat(fields, place):
    """Every way of a shell room whose storey has a field in `fields` ({storey: StoreyField}), up and down, hidden too, seated
    once (`seated`: this function's own mark, set nowhere else): clear where its spot stands SEAT_CLEAR deep in the hollow and its mouth
    (way_records.arrow_spot(), where a foot leaves it and its arrow lies) mouth_clear() deep inside its own room; else moved to the nearest
    point where it is (nearest_clear()), then leant back to its support (lean_back()) only as far as every end's mouth stays as clear and
    off the necks as where it was seated, so a column never leans its way down into a framed side's rock. A seat the rock or the lean moved
    onto a place people stand (stands_free(), the rules' own) is moved to the nearest one clear of rock and people, no farther than
    SEAT_FREE_MOST from the point out of the rock, whose lean stays off people and keeps the wall face the seat leant on. With no such seat it stays.
    A climb whose face of rock is out of reach there (a narrow tunnel over a wide hall) stands free (way_records.NO_SUPPORT, ADR 0408):
    no record names a face it does not lean on. A way whose anchor `stays` (way_records.shell_spots()) never moves:
    its arrow alone is set on open floor (place_arrow()). A way up with a linked way down over it is one column, its spot the same plan
    point in both rooms, each reading it in its own frame (a room of another size or middle has other numbers for it): the down end's mouth is
    read in its own room's frame and storey's field, and the down end follows (follow()). Where the room
    above does not hold the way's middle at that plan point (a spot the rules did not set under it, bake/ways/way_lean.py)
    the down end keeps the way up's numbers in its own frame. Nothing is carved
    for a way: one with no clear seat stays where it came closest. Then every column two ways of one room share (posted()) whose ends
    came apart is seated as one (seat_column())."""
    clear = mouth_clear()
    columns = posted(place)
    placed = {key: dict(place.way_spots[key]) for column in columns for key in column}
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        f = fields.get(room.storey)
        carried = direction == "down" and anchor.get("linked") and any(
            kk == k and d == "down" and (other, "up") in place.way_spots and place.rooms[other].storey in fields for kk, d, other, _kind in place.vertical)
        if f is None or anchor.get("seated") or carried:
            continue
        anchor["seated"] = True
        frame = room.way_frame
        if anchor.get("stays"):
            place_arrow(f, room, anchor, clear)
            continue
        spot = frame.in_plan(anchor["at"])
        ends = [(f, room, direction, anchor, frame)]
        linked = [(place.rooms[other], place.way_spots[(other, "down")]) for _r, _d, other, _kind in place.vertical
                  if _r == k and _d == "up" and direction == "up" and (other, "down") in place.way_spots and place.way_spots[(other, "down")].get("linked")]
        linked = [(upper, under, upper.way_frame if in_room(under, upper.way_frame)(*spot) else frame) for upper, under in linked]
        ends += [(fields[upper.storey], upper, "down", under, own) for upper, under, own in linked if upper.storey in fields]
        _at, seat_at, leans, end = seat_ends(ends, spot, clear)
        set_seat(ends, seat_at, leans, end)
    for column in columns:
        seat_column(fields, place, column, placed, clear)


def posted(place):
    from bake.ways import way_records
    column = {key: {key} for key in place.way_spots}

    def join(a, b):
        if column[a] is not column[b]:
            column[a] |= column[b]
            for key in column[b]:
                column[key] = column[a]
    for k, direction, other, _kind in place.vertical:
        if direction == "up" and (k, "up") in column and (other, "down") in column and place.way_spots[(other, "down")].get("linked"):
            join((k, "up"), (other, "down"))
    shared = []
    for k, direction in list(place.way_spots):
        if direction == "up" and (k, "down") in column:
            up, down = place.way_spots[(k, "up")]["at"], place.way_spots[(k, "down")]["at"]
            if math.dist(up, down) < way_records.POST_APART:
                join((k, "up"), (k, "down"))
                shared.append((k, "up"))
    out = []
    for key in shared:
        if not any(key in c for c in out):
            out.append(column[key])
    return [sorted(c) for c in out]


def seat_column(fields, place, column, placed, clear):
    from bake.ways import way_records
    spots = [place.way_spots[key] for key in column]
    points = [place.rooms[k].way_frame.in_plan(a["at"]) for (k, _d), a in zip(column, spots, strict=True)]
    if all(math.dist(points[0], p) < way_records.POST_APART for p in points):
        return

    def refuse(why):
        for anchor in spots:
            anchor["column_apart"] = why
    order = sorted(column, key=lambda key: (place.rooms[key[0]].storey, key[1] != "up", key))
    if any(place.rooms[k].storey not in fields for k, _d in order):
        return refuse("a room of it has no field")
    head, frame = order[0], place.rooms[order[0][0]].way_frame
    spot = frame.in_plan(placed[head]["at"])
    ends = []
    for k, direction in order:
        room = place.rooms[k]
        own = room.way_frame if in_room(placed[(k, direction)], room.way_frame)(*spot) else frame
        ends.append((fields[room.storey], room, direction, dict(placed[(k, direction)]), own))
    fixed = any(place.way_spots[key].get("stays") or place.way_spots[key].get("pinned") for key in column)
    at, seat_at, leans, end = seat_ends(ends, spot, clear, fixed, every=True)
    if not accepted(ends, at, seat_at, clear):
        return refuse("an end of it never moves" if fixed else "no one spot every room of it accepts")
    for _field, room, direction, anchor, _own in ends:
        if not place.way_spots[(room.id, direction)].get("stays"):
            place.way_spots[(room.id, direction)].update(anchor, seated=True)
    set_seat([(field, room, direction, place.way_spots[(room.id, direction)], own) for field, room, direction, _a, own in ends], seat_at, leans, end)


def end_tests(ends, clear, every=False):
    from bake.ways import way_records
    head, frame = ends[0][0], ends[0][4]

    def depth(x, y, field=head):
        return float(-field(np.array([x]), np.array([y]))[0])

    def ends_clear(x, y):
        out = float("inf")
        for field, r, _d, end, own in ends:
            stood = dict(end, at=own.from_plan((x, y)))
            mx, my = way_records.arrow_spot(stood, r.way_frame)
            out = min(out, depth(mx, my, field) - clear, in_own(r, mx, my), off_necks(field, r, stood))
        return out

    deeps = [field for field, _r, _d, _e, _o in ends] if every else [head]

    def clearance(x, y):
        return min(min(depth(x, y, field) for field in deeps) - SEAT_CLEAR, ends_clear(x, y))
    within = [in_room(end, own) for _f, _r, _d, end, own in ends]

    def inside(x, y):
        return all(holds(x, y) for holds in within)
    stands = [(room, direction, end, own) for _f, room, direction, end, own in ends]

    def holds(x, y):
        return stands_free(stands, frame, (x, y))
    return depth, ends_clear, clearance, inside, holds


def accepted(ends, at, seat_at, clear):
    _depth, _ends_clear, clearance, inside, holds = end_tests(ends, clear, True)
    return clearance(*at) >= 0.0 and inside(*seat_at) and holds(*seat_at)


def seat_ends(ends, spot, clear, fixed=False, every=False):
    anchor, frame = ends[0][3], ends[0][4]
    if fixed:
        return list(spot), list(spot), True, dict(anchor)
    depth, ends_clear, clearance, inside, holds = end_tests(ends, clear, every)

    def leant(start, keep=None):
        put, end = list(start), dict(anchor)
        least = min(0.0, ends_clear(*put))
        leans = lean_back(depth, end, put, frame, lambda x, y: inside(x, y) and ends_clear(x, y) >= least and (keep is None or keep(x, y)))
        return put, leans, end
    at = nearest_clear(spot, clearance, inside)
    seat_at, leans, end = leant(at)
    if not holds(*seat_at) and (at != list(spot) or holds(*spot)):
        faced = leans and end["support"].get("kind") == "face"

        def moved(x, y, at=at, faced=faced):
            if clearance(x, y) < 0.0 or not holds(x, y):
                return None
            got = leant((x, y), holds)
            kept = holds(*got[0]) and math.dist(got[0], at) <= SEAT_FREE_MOST and (got[1] or not faced)
            return got if kept else None
        free = nearest_clear(at, lambda x, y: clearance(x, y) if moved(x, y) else -math.inf, inside, SEAT_FREE_MOST, SEAT_FINE, SEAT_FINE)
        seat_at, leans, end = moved(*free) or (seat_at, leans, end)
    return at, seat_at, leans, end


def set_seat(ends, seat_at, leans, end):
    from bake.ways import way_records
    _field, _room, _d, anchor, frame = ends[0]
    if "support" in end:
        anchor["support"] = end["support"]
    if not leans and (anchor.get("support") or {}).get("kind") == "face":
        anchor["support"] = dict(way_records.NO_SUPPORT)
    back = frame.from_plan(seat_at)
    anchor["at"] = (round(back[0], 2), round(back[1], 2))
    for _f, _upper, _d, under, own in ends[1:]:
        follow(anchor, frame, under, own)


def stands_free(stands, frame, at):
    """Whether a way seated on the plan point `at`, as seat() records it in `frame`'s numbers, keeps off every place people stand in each
    room of `stands` [(room, direction, anchor, frame its numbers are in)] (the rules' own room_slots.clear_of_people())."""
    from bake.shared import way_shape
    from bake.ways import room_slots
    put = [round(v, 2) for v in frame.from_plan(at)]
    for room, direction, anchor, own in stands:
        numbers = put if own is frame else [round(v, 2) for v in own.from_plan(frame.in_plan(put))]
        rect = way_shape.stairwell_rect(direction, dict(anchor, at=numbers), frame=room.way_frame)
        if not room_slots.clear_of_people(rect, room.way_frame):
            return False
    return True


def follow(anchor, frame, under, own):
    """The way down `under` of a room with frame `own` set over the seated way up `anchor` of a room with frame `frame` (both RoomFrame): the same
    plan point, and the same support behind it, in `own`'s numbers."""
    def carried(at):
        return [round(v, 2) for v in own.from_plan(frame.in_plan(at))]
    under["at"] = tuple(carried(anchor["at"]))
    under["seated"] = True
    if anchor.get("support") and under.get("support"):
        under["support"] = dict(anchor["support"], column=True)
        if anchor["support"].get("at"):
            under["support"]["at"] = carried(anchor["support"]["at"])
        if anchor["support"].get("normal") and own.dims != frame.dims:
            nx, ny = (n * d for n, d in zip(frame.normal(anchor["support"]["normal"]), own.dims, strict=True))
            size = math.hypot(nx, ny)
            under["support"]["normal"] = [round(nx / size, 3), round(ny / size, 3)] if size else [0.0, 0.0]


def floor_rises(place):
    """Every seated way up of the frame given `floor_rise`: how far the cave's ground (mesh.floor_field(), on the storey's field of the
    seated ways, as the storey is built) stands over its room's floor at the way's spot, in units, never under it. The way record
    carries it (way_records.set_shell()) and the game stands the way's well that high (WayRecords.decode()); nothing else measures it."""
    from bake.cave_shell import mesh
    from bake.cave_shell.field import StoreyField
    fields = {}
    for (k, direction), anchor in place.way_spots.items():
        if direction != "up":
            continue
        room = place.rooms[k]
        if room.storey not in fields:
            fields[room.storey] = StoreyField(place, room.storey)
        f = fields[room.storey]
        x, y = room.way_frame.in_plan(anchor["at"])
        X, Y = np.array([[float(x)]]), np.array([[float(y)]])
        ground = float(mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED)[0][0])
        anchor["floor_rise"] = round(max(ground - room.floor, 0.0), 2)


def place_arrow(f, room, anchor, clear):
    """The arrow of a way whose anchor `stays` (way_records.shell_spots(): a front stair, a way into a hand's space, a way down over a way
    up the shell does not seat; the spot never moves) set on the nearest point inside its own room (in_own()) `clear` deep in the field (nearest_clear()), as seat() asks of
    every way's mouth, its spot untouched (way_records.set_arrow()). The hollow opened round a kept way (field.kept_seats()) may run past
    the room's side: an arrow there is not on its room's floor."""
    from bake.ways import way_records
    frame = room.way_frame
    mx, my = way_records.arrow_spot(anchor, frame)

    def inside(x, y):
        return in_own(room, x, y) >= 0.0

    def clearance(x, y):
        return min(float(-f(np.array([x]), np.array([y]))[0]) - clear, in_own(room, x, y))
    target = nearest_clear((mx, my), clearance, inside)
    if (target[0], target[1]) == (mx, my):
        return
    way_records.set_arrow(anchor, frame, target)


LEAN_REACH, LEAN_CLEAR, LEAN_STEP = 0.5, 0.3, 0.1


def in_room(anchor, frame):
    """Whether a way whose middle stands on a plan point stays inside its room: its whole footprint (way_records.print_off())
    within half a cell of the room's middle (in its frame, as `at` is read: RoomFrame), or its middle on the room's middle line where the room
    is no wider than the way."""
    from bake.shared import grid
    from bake.ways import way_records
    x0, y0, x1, y1 = way_records.print_off(anchor, frame)
    half = [grid.CELL_UNITS / 2.0 * d for d in frame.dims]
    spans = [(min(-half[0] - x0, 0.0), max(half[0] - x1, 0.0)), (min(-half[1] - y0, 0.0), max(half[1] - y1, 0.0))]

    def inside(x, y):
        at = frame.from_plan((x, y))
        return all(lo <= v * d <= hi for (lo, hi), v, d in zip(spans, at, frame.dims, strict=True))
    return inside


def lean_back(depth, anchor, at, frame, inside=None):
    """`at` (a seated way up's spot in plan units, changed in place; `depth` read in plan) moved along its support's normal so that its back
    (half its size's depth behind its middle, against the normal) has rock within LEAN_REACH behind it while its middle stays LEAN_CLEAR deep
    in the hollow; the support's `at` set to the rock found behind it, in the room's frame. Whether it found any. `frame` the room's RoomFrame (bake/ways/way_records.py,
    FIX.905): the support's normal and the way's size read through it. A way with no support (or none with a normal) is left as it is."""
    support = anchor.get("support") or {}
    normal = support.get("normal") or ()
    if len(normal) != 2 or (normal[0] == 0 and normal[1] == 0):
        return False
    nx, ny = frame.normal(normal)
    half = frame.shape(anchor["size"][1]) / 2.0

    def rock_behind(x, y):
        bx, by = x - nx * half, y - ny * half
        for i in range(int(LEAN_REACH / LEAN_STEP) + 1):
            if depth(bx - nx * i * LEAN_STEP, by - ny * i * LEAN_STEP) <= 0.0:
                return (bx - nx * i * LEAN_STEP, by - ny * i * LEAN_STEP)
        return None

    def back_in_rock(x, y):
        return depth(x - nx * half, y - ny * half) < -LEAN_STEP

    moved = 0.0
    inside = inside or in_room(anchor, frame)
    while (back_in_rock(at[0], at[1]) or depth(at[0], at[1]) < LEAN_CLEAR) and moved < SEAT_MOST:
        if not inside(at[0] + nx * LEAN_STEP, at[1] + ny * LEAN_STEP):
            break
        at[0], at[1], moved = at[0] + nx * LEAN_STEP, at[1] + ny * LEAN_STEP, moved + LEAN_STEP
    seat, back_moved = (at[0], at[1]), 0.0
    while rock_behind(at[0], at[1]) is None and back_moved < SEAT_MOST:
        bx, by = at[0] - nx * LEAN_STEP, at[1] - ny * LEAN_STEP
        if back_in_rock(bx, by) or depth(bx, by) < LEAN_CLEAR or not inside(bx, by):
            break
        at[0], at[1], back_moved = bx, by, back_moved + LEAN_STEP
    found = rock_behind(at[0], at[1])
    if found is None:
        at[0], at[1] = seat
    support = dict(support)
    if found is not None:
        found = frame.from_plan(found)
        support["at"] = [round(found[0], 2), round(found[1], 2)]
    support["seated"] = found is not None
    anchor["support"] = support
    return found is not None


OPENING_ROUND = 0.9
OPENING_WOBBLE = 0.22
WOBBLE_SHARE = 0.3
HOLE_CLEAR = 0.6
EDGE_PASSES = 3
REACH_SAMPLES = 6
LINING_DOWN = 4.6
LINING_UP = 3.0
LINING_ROWS = 4


def opening_field(px, py, box):
    """Units from a way's opening at plan points, negative inside: a rounded box on `box` (x0, y0, x1, y1), its edge wandering by
    OPENING_WOBBLE, by WOBBLE_SHARE of its half width where it is so small that this is less."""
    from bake.cave_shell.field import rounded_rect
    from bake.shared.noise import value_noise
    x0, y0, x1, y1 = box
    hx, hy = (x1 - x0) / 2.0, (y1 - y0) / 2.0
    d = rounded_rect(px, py, (x0 + x1) / 2.0, (y0 + y1) / 2.0, hx, hy, min(hx, hy) * OPENING_ROUND)
    return d + (value_noise(px / 0.9 + 3.1, py / 0.9 + 8.3) - 0.5) * 2.0 * min(OPENING_WOBBLE, min(hx, hy) * WOBBLE_SHARE)


def openings_field(px, py, rects):
    d = np.full(np.shape(px), 1e9)
    for box in rects:
        d = np.minimum(d, opening_field(px, py, box))
    return d


def reaches_in(corners_x, corners_y, rects):
    """Per triangle (its plan corners, (T, 3) each), whether any point of it lies in one of `rects`' openings: its corners, its edges and its
    inside sampled REACH_SAMPLES apart along each side, so a triangle that spans an opening's edge with no corner inside is found too."""
    out = np.zeros(len(corners_x), bool)
    lo_x, hi_x, lo_y, hi_y = corners_x.min(axis=1), corners_x.max(axis=1), corners_y.min(axis=1), corners_y.max(axis=1)
    near = np.zeros(len(corners_x), bool)
    for x0, y0, x1, y1 in rects:
        near |= (hi_x >= min(x0, x1) - OPENING_WOBBLE) & (lo_x <= max(x0, x1) + OPENING_WOBBLE) \
            & (hi_y >= min(y0, y1) - OPENING_WOBBLE) & (lo_y <= max(y0, y1) + OPENING_WOBBLE)
    if not near.any():
        return out
    k = REACH_SAMPLES
    weights = np.array([(i / k, j / k, 1.0 - (i + j) / k) for i in range(k + 1) for j in range(k + 1 - i)])
    sx = corners_x[near] @ weights.T
    sy = corners_y[near] @ weights.T
    out[near] = (openings_field(sx.reshape(-1), sy.reshape(-1), rects) < 0).reshape(sx.shape).any(axis=1)
    return out


def cut_shafts(parts, rects, cut=CUT_PARTS, stops=()):
    """`parts` with `cut` (CUT_PARTS: a way down's) opened over each of `rects`' openings (opening_field() < 0): every triangle with a corner
    inside, or any point of it (reaches_in()), goes, and every corner the opening's new edge runs through in PULLED_PARTS is drawn onto its
    outline (mesh.onto_line()), so the hole's edge seen from inside is the opening's own round line, never the grid's; the rim and the cap
    over the rock keep their cut triangles whole, never dragged across the hollow onto a line at the floor. A triangle over an opening's
    middle goes too, so the middle is always bare: no part keeps a triangle over any of the opening. A point moves as one: every part's
    copy of a drawn corner (the same point on the file's grid, pack.QUANTUM) moves with it, so a seam between two parts never opens. No corner
    on the shell's edge at one of `stops` is drawn (open_points())."""
    if not rects:
        return parts
    out, pulled, held = {}, set(), open_points(parts, stops)
    for name, (v, n, tri) in parts.items():
        if name in cut and len(tri):
            px, py = v[:, 0], -v[:, 2]
            inside = openings_field(px, py, rects) < 0
            corners_x, corners_y = px[tri], py[tri]
            drop = inside[tri].any(axis=1) | reaches_in(corners_x, corners_y, rects)
            for x0, y0, x1, y1 in rects:
                mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
                drop |= (corners_x.max(axis=1) >= mx) & (corners_x.min(axis=1) <= mx) & (corners_y.max(axis=1) >= my) & (corners_y.min(axis=1) <= my)
            edge = np.zeros(len(v), bool)
            edge[np.unique(tri[drop])] = True
            kept = tri[~drop]
            used = np.zeros(len(v), bool)
            used[np.unique(kept)] = True
            edge &= used & ~inside
            if name in PULLED_PARTS:
                pulled |= point_keys(v[edge])
            tri = kept
        if len(tri):
            out[name] = (v, n, tri)
    return drawn_onto(out, pulled - held, lambda x, y: openings_field(x, y, rects))


def open_points(parts, stops):
    """The points (point_keys()) on the edges of `parts`, welded on the file's grid, that one triangle alone uses and that stand on the
    side of one of the rectangles `stops` (what the shell stops at: built rooms and open voids' columns): no cut draws such a point off the side it ends on."""
    from bake.tiles import pack
    some = [(v, np.asarray(tri).reshape(-1, 3)) for v, _n, tri in parts.values() if len(tri)]
    if not some or not stops:
        return set()
    v = np.concatenate([v for v, _t in some])
    at = np.cumsum([0] + [len(v) for v, _t in some])
    _key, first, inverse, _count = distinct(np.rint(v * pack.QUANTUM).astype(np.int64))
    t = inverse[np.concatenate([t + base for (_v, t), base in zip(some, at[:-1], strict=True)])]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 2] != t[:, 0])]
    edges = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
    lone, _first, _back, count = distinct(edges)
    ends = v[first[np.unique(lone[count == 1])]]
    return point_keys(ends[np.logical_or.reduce([on_side(ends, o) for o in stops])])


def point_keys(points):
    """The points on the file's grid (pack.QUANTUM), as a set."""
    from bake.tiles import pack
    return set(map(tuple, np.rint(points * pack.QUANTUM).astype(np.int64).tolist()))


def drawn_onto(parts, pulled, read):
    """`parts` with every copy of the points `pulled` (point_keys()) drawn onto the line `read`(x, y) = 0."""
    from bake.cave_shell import mesh
    from bake.tiles import pack
    out = dict(parts)
    if not pulled:
        return out
    keys = sorted(pulled)
    at = np.array(keys, dtype=np.float64) / pack.QUANTUM
    qx, qy = at[:, 0], -at[:, 2]
    for _ in range(EDGE_PASSES):
        qx, qy = mesh.onto_line(read, 0.0, qx, qy, True)
        qx, qy = mesh.onto_line(read, 0.0, qx, qy, False)
    moved = {key: (x, y) for key, x, y in zip(keys, qx.tolist(), qy.tolist())}
    lo_x, hi_x, lo_y, hi_y = float(at[:, 0].min()), float(at[:, 0].max()), float(-at[:, 2].max()), float(-at[:, 2].min())
    for name, (v, n, tri) in list(out.items()):
        near = np.nonzero((v[:, 0] >= lo_x - 0.01) & (v[:, 0] <= hi_x + 0.01) & (-v[:, 2] >= lo_y - 0.01) & (-v[:, 2] <= hi_y + 0.01))[0]
        hits = [(i, moved[key]) for i, key in zip(near.tolist(), map(tuple, np.rint(v[near] * pack.QUANTUM).astype(np.int64).tolist()))
                if key in moved]
        if hits:
            v = v.copy()
            for i, (x, y) in hits:
                v[i, 0], v[i, 2] = x, -y
            out[name] = (v, n, tri)
    return out


def without_spikes(loop, spot, closed):
    """`loop` (indices of points in order) without the runs that go out and come back along the same points (`spot`: each point's place on the
    file's grid): cut_shafts() draws the edge's points onto the opening's outline, and where two of them land on one spot the two edges
    between them and the point past them lie on each other. The cut parts close that seam themselves, so a lining on it would be a fold."""
    kept = []
    for i in loop:
        if kept and spot[kept[-1]] == spot[i]:
            continue
        if len(kept) > 1 and spot[kept[-2]] == spot[i]:
            kept.pop()
            continue
        kept.append(i)
    while closed and len(kept) > 1:
        if spot[kept[0]] == spot[kept[-1]]:
            kept.pop()
        elif len(kept) > 2 and spot[kept[1]] == spot[kept[-1]]:
            kept = kept[1:]
        elif len(kept) > 2 and spot[kept[0]] == spot[kept[-2]]:
            kept.pop()
        else:
            break
    return kept


def rim_loops(whole, parts, names, rects):
    """{index into `rects`: [((N, 3) points, closed)]} of each loop of the edge the cut opened (cut_shafts(): `whole` the parts before it, `parts` after)
    in the parts `names`: the edges used by one triangle after the cut and by two before it, the parts welded on the file's grid by their
    points before the cut (cut_shafts() keeps each part's points in their order), chained in their triangles' order, each loop given to the
    opening its middle lies in. The points are the cut parts' own, so a lining built on them shares them. Where an opening runs into an
    edge that was open before the cut (a declared opening: mesh.declared(), a built room's side, a void's column), its edge is no loop
    but a chain from that edge back to it (`closed` false), first to last in the cut's order. The walls are among `names`: an opening beside
    one takes the triangles between them, and its edge runs on along the wall's own."""
    from bake.tiles import pack
    vs, before, after, at = [], [], [], 0
    for name in names:
        if name in whole and len(whole[name][-1]):
            v = whole[name][0]
            before.append(np.asarray(whole[name][-1]).reshape(-1, 3) + at)
            if name in parts:
                after.append(np.asarray(parts[name][-1]).reshape(-1, 3) + at)
                vs.append(parts[name][0])
            else:
                vs.append(v)
            at += len(v)
    if not before or not after:
        return {}
    old = np.vstack([whole[name][0] for name in names if name in whole and len(whole[name][-1])])
    _key, first, inverse, _count = distinct(np.rint(old * pack.QUANTUM).astype(np.int64))
    pos = np.vstack(vs)[first]
    spot = distinct(np.rint(pos * pack.QUANTUM).astype(np.int64))[2]

    def lone(tri):
        tri = inverse[tri]
        tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
        directed = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
        _edges, _first, back, count = distinct(np.sort(directed, axis=1))
        return directed[count[back] == 1]
    was = {tuple(sorted(e)) for e in lone(np.vstack(before)).tolist()}
    opened = [e for e in lone(np.vstack(after)).tolist() if tuple(sorted(e)) not in was]
    nxt = {a: b for a, b in opened}
    heads = [a for a in nxt if a not in {b for _a, b in opened}]
    out = {}
    while nxt:
        start = heads.pop() if heads else next(iter(nxt))
        if start not in nxt:
            continue
        loop, at_ = [start], nxt.pop(start)
        while at_ != start and at_ in nxt:
            loop.append(at_)
            at_ = nxt.pop(at_)
        closed = at_ == start
        if not closed:
            loop.append(at_)
        loop = without_spikes(loop, spot, closed)
        if len(loop) < (3 if closed else 2):
            continue
        points = pos[np.array(loop)]
        mx, my = float(points[:, 0].mean()), float(-points[:, 2].mean())
        which = int(np.argmin([float(opening_field(np.array([mx]), np.array([my]), box)[0]) for box in rects]))
        out.setdefault(which, []).append((points, closed))
    return out


def lining(loop, box, direction, closed=True):
    """{"walls": (v, tri), "lid": (v, tri)} of one opening's lining on `loop` (rim_loops(): the cut edge's own points, in order): LINING_ROWS
    rows from those points down to LINING_DOWN under the lowest of them (a way down) or up to LINING_UP over the highest (a way up), every
    triangle facing the opening's middle, closed at its far end by a dark lid facing back toward the room. Its first row is the cut edge
    itself, so floor (or ceiling) and lining share every point of their seam. A chain that is no loop (`closed` false: the opening runs
    into a declared opening) is lined from end to end, its lid a fan from its first point, so the lining stays open only on the declared
    opening's edge, between the chain's two ends."""
    x0, y0, x1, y1 = box
    mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    n = len(loop)
    near = loop[:, 1]
    far = float(near.min()) - LINING_DOWN if direction == "down" else float(near.max()) + LINING_UP
    rows = [np.stack([loop[:, 0], near + (far - near) * r / LINING_ROWS, loop[:, 2]], axis=1) for r in range(LINING_ROWS + 1)]
    v = np.concatenate(rows)
    tri = mesh_quads(n)
    if not closed:
        tri = tri.reshape(LINING_ROWS, n, 2, 3)[:, :-1].reshape(-1, 3)
    tri = facing(v, tri, np.array([mx, 0.0, -my]), inward=True)
    if closed:
        lid_v = np.concatenate([rows[-1], np.array([[mx, far, -my]])])
        k = np.arange(n)
        lid = np.stack([np.full(n, n), k, (k + 1) % n], axis=1)
    else:
        lid_v = rows[-1]
        k = np.arange(1, n - 1)
        lid = np.stack([np.zeros(n - 2, int), k, k + 1], axis=1)
    up = 1.0 if direction == "down" else -1.0
    face = -np.cross(lid_v[lid[:, 1]] - lid_v[lid[:, 0]], lid_v[lid[:, 2]] - lid_v[lid[:, 0]])
    lid = np.where((face[:, 1] * up < 0)[:, None], lid[:, ::-1], lid)
    return {"walls": (v, tri), "lid": (lid_v, lid)}


def mesh_quads(n):
    from bake.cave_shell import mesh
    return mesh.quads(0, LINING_ROWS, n)


def facing(v, tri, centre, inward):
    """`tri` with each triangle turned so that its front (mesh.normals(): Godot's clockwise) looks toward the plan axis through `centre` (inward) or away from it."""
    face = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    mid = v[tri].mean(axis=1)
    toward = (centre[0] - mid[:, 0]) * face[:, 0] + (centre[2] - mid[:, 2]) * face[:, 2]
    turn = toward < 0 if inward else toward > 0
    return np.where(turn[:, None], tri[:, ::-1], tri)


RIMMED = {"down": ("floor", "walls"), "up": ("ceiling", "dark", "walls", "walls_high")}


def lined(parts, cut, whole, rects, direction, skies=(), voids=()):
    """`parts` (`cut` from `whole` over the openings `rects`, cut_shafts(), and other ways' linings with it) with each opening's lining
    (lining()) on the edge its cut opened (rim_loops() in RIMMED[direction]): a way down's added to the walls, a way up's to walls_high, as
    the wall above the rock's top; their far ends a part of their own ("lid", drawn as the dark sheet: packing.BATCHES), or "sky" for the
    openings `skies` (indices into `rects`) under the open sky: no file holds it (packing.UNDRAWN), only the closed hollow's check reads it. A
    lining goes all round where the cut ran into a built room's side too, so it stands on that side; only a way down's that runs into one of
    the rectangles `voids` (Place.open_over()) stays open on the void's edge."""
    from bake.cave_shell import mesh, packing
    out = dict(parts)
    for i, loops in sorted(rim_loops(whole, cut, RIMMED[direction], rects).items()):
        for loop, closed in loops:
            shut = closed or direction == "up" or not any(on_side(loop[[0, -1]], o).any() for o in voids)
            for name, (v, tri) in lining(loop, rects[i], direction, shut).items():
                if name == "walls":
                    name = packing.LINING_PARTS[direction]
                elif i in skies:
                    name = "sky"
                if name in out:
                    ov, _on, ot = out[name]
                    v, tri = np.concatenate([ov, v]), np.concatenate([ot, tri + len(ov)])
                out[name] = (v, mesh.normals(v, tri), tri)
    return out


def on_side(points, rect):
    """Which of `points` ((N, 3)) stand within mesh.DECLARED_NEAR of the rectangle `rect` (x0, y0, x1, y1), or in it."""
    from bake.cave_shell import mesh
    x0, y0, x1, y1 = rect
    x, y = points[:, 0], -points[:, 2]
    off = np.maximum(np.maximum(x0 - x, x - x1), np.maximum(y0 - y, y - y1))
    return off <= mesh.DECLARED_NEAR


def plan_box(room):
    (cx, cy), (hx, hy) = room.centre, room.half
    return cx - hx, cy - hy, cx + hx, cy + hy


def without_flaps(parts):
    """`parts` without the triangles that lie back to back on the same three points of the file's grid: cut_shafts() draws two corners of the
    opening's edge onto one spot at its corner, and the two triangles between them close on each other and bound nothing."""
    from bake.tiles import pack
    out = {}
    for name, (v, n, tri) in parts.items():
        tri = np.asarray(tri).reshape(-1, 3)
        used, at = np.unique(tri, return_inverse=True)
        spot = distinct(np.rint(v[used] * pack.QUANTUM).astype(np.int64))[2][at].reshape(-1, 3)
        whole = np.flatnonzero((spot[:, 0] != spot[:, 1]) & (spot[:, 1] != spot[:, 2]) & (spot[:, 2] != spot[:, 0]))
        _corners, _at, first, count = distinct(np.sort(spot[whole], axis=1))
        drop = []
        for k in np.flatnonzero(count > 1):
            sides = {True: [], False: []}
            for t in whole[first == k]:
                a, b, c = spot[t]
                sides[bool((a < b) ^ (b < c) ^ (c < a))].append(t)
            for pair in zip(*sides.values(), strict=False):
                drop.extend(pair)
        out[name] = (v, n, np.delete(tri, drop, axis=0)) if drop else parts[name]
    return out


def opened(whole, place, storey):
    """`whole`, mesh parts of `storey` or of a piece of it, with a way down's shaft cut through ground and lid and a way up's opening through
    the ceiling (cut_shafts(), B10b, B10c, ADR 0185: the one place the vertical ways' footprint is cut, at the spot the way records give),
    a vault's smoke hole with them, each opening lined (lined()), open at its top under the open sky (shows_sky()). Everything the game draws as the shell goes through here, a hidden way's patch as the tiles."""
    downs = [box for _k, box in shaft_boxes(place, storey)]
    shown = up_boxes(place, storey)
    skies = {i for i, (k, _box) in enumerate(shown) if shows_sky(place, k)}
    ups = [box for _k, box in shown] + [d.hole_box() for d in place.domes if d.storey == storey and d.hole]
    voids = place.open_over(storey)
    stops = [plan_box(o) for o in place.rooms.values() if o.storey == storey and not o.shell] + voids
    parts = cut_shafts(cut_shafts(whole, downs, stops=stops), ups, CEILING_PARTS, stops)
    return without_flaps(lined(lined(parts, parts, whole, downs, "down", voids=voids), parts, whole, ups, "up", skies))


def seated(place):
    """{(room, direction): anchor} of the frame's ways as seated: what the parent writes back into the way records (way_records.set_shell())."""
    from bake.cave_shell import panel
    from bake.ways import way_records
    return {key: dict({"at": a["at"], "hidden": bool(a.get("hidden")), "support": a.get("support"),
                       "stays": bool(a.get("stays")), "floor_rise": a.get("floor_rise", 0.0)},
                      **({"column_apart": a["column_apart"]} if a.get("column_apart") else {}), **panel.record_of(a),
                      **(way_records.arrow_of(a) if a.get("stays") else {}))
            for key, a in place.way_spots.items()}
