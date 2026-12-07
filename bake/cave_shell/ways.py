"""A vertical way (a way up or down) of a cave shell room, as the shell cuts and seats it (blocks B10b, B10c; FIX.795).

Where each way stands is decided once, by the bake's rules (bake/steps/bake_ways.gd, WayRules), and read here from the way records
(bake/way_records.py, through rooms.spot_ways()): the shell cuts the opening of each way its rock's rule placed (a way down's shaft through
the ground and lid, a way up's through the ceiling, ADR 0185), lines it (FIX.779/780) and seats every way on its open floor (seat()); the
seated spots go back into the records (seated()). Nothing here places a way.
"""
from __future__ import annotations

import numpy as np


def piece_box(direction, anchor, room):
    """The plan rectangle (x0, y0, x1, y1) of a way's footprint in `room` (its record's `footprint_off` at its spot, the game's geometry),
    read in the room's frame (Room.way_frame, FIX.905)."""
    from bake import way_records
    return way_records.piece_box(direction, anchor, room.way_frame)


def hole_box(anchor, room):
    """The plan rectangle (x0, y0, x1, y1) a way of `room` opens: its record's `opening_off` at its spot (a way down's hole, a way up's in
    the ceiling, RoomWays.OPENING_MARGIN past the way: the game's shape and margin), read in the room's frame (Room.way_frame, FIX.905)."""
    from bake import way_records
    return way_records.hole_box(anchor, room.way_frame)


CUT_PARTS = ("floor", "rim", "cap", "bed")
PULLED_PARTS = ("floor", "bed", "ceiling", "dark")


def shaft_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the footprints of the ways down of the shell rooms on `storey` that show (a hidden way
    keeps the floor whole, as the game keeps it), at the spot the rules give them."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "down" or room.storey != storey or anchor.get("hidden") or anchor.get("seat_only"):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


CEILING_PARTS = ("ceiling", "dark", "cap")


def arrow_points(place, storey):
    """(N, 2) plan points (east, north) of the arrows of every way of `storey`'s rooms, as seated: what no wall leans over (mesh.lean_off_arrows())."""
    from bake import way_records
    points = [way_records.arrow_spot(a, place.rooms[k].way_frame) for (k, _d), a in place.way_spots.items()
              if k in place.rooms and place.rooms[k].storey == storey]
    return np.array(points, float).reshape(-1, 2)


def up_boxes(place, storey):
    """[(room id, (x0, y0, x1, y1))] in plan units: the openings of the ways up of the shell rooms on `storey` that show (a hidden way keeps the
    ceiling whole), as their records give them (hole_box())."""
    out = []
    for (k, direction), anchor in place.way_spots.items():
        room = place.rooms[k]
        if direction != "up" or room.storey != storey or anchor.get("hidden") or anchor.get("seat_only"):
            continue
        out.append((k, hole_box(anchor, room)))
    return out


SEAT_CLEAR, SEAT_MOST, SEAT_STEP, SEAT_RAYS = 1.4, 4.0, 0.5, 16
ARROW_HALF = 0.35

def nearest_clear(spot, clearance, inside):
    """`spot` where `clearance` holds there, else the nearest point inside the room (`inside`) where it does, on rings SEAT_STEP apart out to
    SEAT_MOST (the clearest on the first ring that has one); with none, the clearest point seen."""
    best = (clearance(spot[0], spot[1]), list(spot))
    if best[0] >= 0.0:
        return list(spot)
    radius = SEAT_STEP
    while radius <= SEAT_MOST + 1e-9:
        found = None
        for i in range(SEAT_RAYS):
            angle = 2.0 * np.pi * i / SEAT_RAYS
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
        radius += SEAT_STEP
    return best[1]


def mouth_clear():
    from bake.cave_shell import mesh
    return mesh.FOOT_LEAN + ARROW_HALF


def in_own(room, x, y):
    """Units a plan point lies inside `room`'s own rectangle (negative outside it)."""
    (cx, cy), (hx, hy) = room.centre, room.half
    return min(hx - abs(x - cx), hy - abs(y - cy))


def seat(fields, place):
    """Every way of a shell room whose storey has a field in `fields` ({storey: StoreyField}), up and down, hidden and seat_only too, seated
    once (`seated`: this function's own mark, set nowhere else): clear where its spot stands SEAT_CLEAR deep in the hollow and its mouth
    (way_records.arrow_spot(), where a foot leaves it and its arrow lies) mouth_clear() deep inside its own room; else moved to the nearest
    point where it is (nearest_clear()), then leant back to its support (lean_back()). A way whose anchor `stays` (way_records.shell_spots()) never moves:
    its arrow alone is set on open floor (place_arrow()). A way up with a linked way down over it is one column, its spot the same in both
    rooms' frames: the down end's mouth is read in its own room's frame and storey's field, and the down end follows. Nothing is carved
    for a way: one with no clear seat stays where it came closest."""
    from bake import way_records
    clear = mouth_clear()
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
        ends = [(f, room, anchor)]
        linked = [(place.rooms[other], place.way_spots[(other, "down")]) for _r, _d, other, _kind in place.vertical
                  if _r == k and _d == "up" and direction == "up" and (other, "down") in place.way_spots and place.way_spots[(other, "down")].get("linked")]
        ends += [(fields[upper.storey], upper, under) for upper, under in linked if upper.storey in fields]

        def depth(x, y, field=f):
            return float(-field(np.array([x]), np.array([y]))[0])

        def clearance(x, y):
            local = frame.from_plan((x, y))
            out = depth(x, y) - SEAT_CLEAR
            for field, r, end in ends:
                mx, my = way_records.arrow_spot(dict(end, at=local), r.way_frame)
                out = min(out, depth(mx, my, field) - clear, in_own(r, mx, my))
            return out
        inside = in_room(anchor, frame)
        at = nearest_clear(spot, clearance, inside)
        lean_back(depth, anchor, at, frame, inside)
        back = frame.from_plan(at)
        anchor["at"] = (round(back[0], 2), round(back[1], 2))
        for _upper, under in linked:
            under["at"] = anchor["at"]
            under["seated"] = True
            if anchor.get("support") and under.get("support"):
                under["support"] = dict(anchor["support"], column=True)


def place_arrow(f, room, anchor, clear):
    """The arrow of a way whose anchor `stays` (way_records.shell_spots(): a front stair, a way into a hand's space, a way down over a way
    up the shell does not seat; the spot never moves) set on the nearest point inside its own room (in_own()) `clear` deep in the field (nearest_clear()), as seat() asks of
    every way's mouth, its spot untouched (way_records.set_arrow()). The hollow opened round a kept way (field.kept_seats()) may run past
    the room's side: an arrow there is not on its room's floor."""
    from bake import way_records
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
    """Whether a plan point keeps the way's middle inside its room: within half a cell of the room's middle (in its frame, as `at` is
    read: RoomFrame), less half the way's narrower side (its own shape, frame.shape()), so that its back stays within the room's line."""
    from bake import grid
    size = anchor.get("size") or (0.0, 0.0)
    margin = frame.shape(min(float(size[0]), float(size[1])) / 2.0) if len(size) >= 2 else 0.0
    half = grid.CELL_UNITS / 2.0

    def inside(x, y):
        at = frame.from_plan((x, y))
        return abs(at[0]) * frame.dims[0] <= half * frame.dims[0] - margin and abs(at[1]) * frame.dims[1] <= half * frame.dims[1] - margin
    return inside


def lean_back(depth, anchor, at, frame, inside=None):
    """`at` (a seated way up's spot in plan units, changed in place; `depth` read in plan) moved along its support's normal so that its back
    (half its size's depth behind its middle, against the normal) has rock within LEAN_REACH behind it while its middle stays LEAN_CLEAR deep
    in the hollow; the support's `at` set to the rock found behind it, in the room's frame. `frame` the room's RoomFrame (bake/way_records.py,
    FIX.905): the support's normal and the way's size read through it. A way with no support (or none with a normal) is left as it is."""
    support = anchor.get("support") or {}
    normal = support.get("normal") or ()
    if len(normal) != 2 or (normal[0] == 0 and normal[1] == 0):
        return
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


OPENING_ROUND = 0.9
OPENING_WOBBLE = 0.22
LINING_RING = 32
EDGE_PASSES = 3
REACH_SAMPLES = 6
LINING_DOWN = 4.6
LINING_UP = 3.0
LINING_ROWS = 4


def opening_field(px, py, box):
    """Units from a way's opening at plan points, negative inside: a rounded box on `box` (x0, y0, x1, y1), its edge wandering by
    OPENING_WOBBLE."""
    from bake.cave_shell.field import rounded_rect
    from bake.noise import value_noise
    x0, y0, x1, y1 = box
    hx, hy = (x1 - x0) / 2.0, (y1 - y0) / 2.0
    d = rounded_rect(px, py, (x0 + x1) / 2.0, (y0 + y1) / 2.0, hx, hy, min(hx, hy) * OPENING_ROUND)
    return d + (value_noise(px / 0.9 + 3.1, py / 0.9 + 8.3) - 0.5) * 2.0 * OPENING_WOBBLE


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


def cut_shafts(parts, rects, cut=CUT_PARTS):
    """`parts` with `cut` (CUT_PARTS: a way down's) opened over each of `rects`' openings (opening_field() < 0): every triangle with a corner
    inside, or any point of it (reaches_in()), goes, and every corner the opening's new edge runs through is drawn onto its outline
    (mesh.onto_line()) in PULLED_PARTS, so the hole's edge seen from inside is the opening's own round line, never the grid's; the
    rim and the cap over the rock keep their cut triangles whole, never dragged across the hollow onto a line at the floor. A triangle over an opening's middle goes too, so the
    middle is always bare: no part keeps a triangle over any of the opening."""
    from bake.cave_shell import mesh
    if not rects:
        return parts
    out = {}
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
            if edge.any() and name in PULLED_PARTS:
                v = v.copy()
                qx, qy = px[edge], py[edge]
                for _ in range(EDGE_PASSES):
                    qx, qy = mesh.onto_line(lambda x, y: openings_field(x, y, rects), 0.0, qx, qy, True)
                    qx, qy = mesh.onto_line(lambda x, y: openings_field(x, y, rects), 0.0, qx, qy, False)
                v[edge, 0], v[edge, 2] = qx, -qy
            tri = kept
        if len(tri):
            out[name] = (v, n, tri)
    return out


def lining(f, box, direction):
    """{"walls": (v, tri), "lid": (v, tri)} of one opening's lining: a ring on its opening's outline (cut_shafts()' edge), from just under the floor down
    LINING_DOWN (a way down) or from just over the ceiling up LINING_UP (a way up), facing in, closed at its far end by a dark lid that
    faces back toward the room."""
    from bake.cave_shell import mesh
    x0, y0, x1, y1 = box
    mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
    angle = np.linspace(0.0, 2.0 * np.pi, LINING_RING, endpoint=False)
    dx, dy = np.cos(angle), np.sin(angle)
    lo, hi = np.zeros(LINING_RING), np.full(LINING_RING, max(x1 - x0, y1 - y0) + 2.0)
    for _ in range(24):
        mid = (lo + hi) / 2.0
        inside = opening_field(mx + dx * mid, my + dy * mid, box) < 0.0
        lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
    px, py = mx + dx * lo, my + dy * lo
    fl, ce = mesh.heights(f, px, py)
    if direction == "down":
        near, far = fl - 0.05, fl - LINING_DOWN
    else:
        near, far = ce + 0.05, ce + LINING_UP
    rows = [np.stack([px, near + (far - near) * r / LINING_ROWS, -py], axis=1) for r in range(LINING_ROWS + 1)]
    v = np.concatenate(rows)
    tri = mesh.quads(0, LINING_ROWS, LINING_RING)
    # The ring runs counter-clockwise in plan (east, north), its inside on its left, as a cave wall's loop runs (mesh.build()): a way up's
    # rows run upward, a way down's downward, so the down lining's triangles turn the other way to face in too.
    if direction == "down":
        tri = tri[:, ::-1]
    centre = np.array([[mx, float(np.mean(far)), -my]])
    lid_v = np.concatenate([np.stack([px, far, -py], axis=1), centre])
    k = np.arange(LINING_RING)
    lid = np.stack([np.full(LINING_RING, LINING_RING), (k + 1) % LINING_RING, k], axis=1)
    if direction == "up":
        lid = lid[:, ::-1]
    return {"walls": (v, tri), "lid": (lid_v, lid)}


def lined(f, parts, rects, direction):
    """`parts` with the linings (lining()) of the openings `rects` added to its walls (a way up's to walls_high, as the wall above the rock's top), their far ends a part of their own ("lid", drawn as
    the dark sheet: packing.BATCHES)."""
    from bake.cave_shell import mesh, packing
    out = dict(parts)
    for box in rects:
        for name, (v, tri) in lining(f, box, direction).items():
            if name == "walls":
                name = packing.LINING_PARTS[direction]      # which batch the camera sees it in: packing's (BATCHES)
            if name in out:
                ov, _on, ot = out[name]
                v, tri = np.concatenate([ov, v]), np.concatenate([ot, tri + len(ov)])
            out[name] = (v, mesh.normals(v, tri), tri)
    return out


def seated(place):
    """{(room, direction): anchor} of the frame's ways as seated: what the parent writes back into the way records (way_records.set_shell())."""
    from bake import way_records
    return {key: dict({"at": a["at"], "hidden": bool(a.get("hidden")), "seat_only": bool(a.get("seat_only")), "support": a.get("support"),
                       "stays": bool(a.get("stays"))}, **(way_records.arrow_of(a) if a.get("stays") else {}))
            for key, a in place.way_spots.items()}
