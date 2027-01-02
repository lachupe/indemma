"""The rules of the way records as shipped (ways.json.gz), on plain data: each answers the lines of its faults, [] on a correct world."""
from __future__ import annotations

import math

import numpy as np

from bake.room_rules import model_doors
from bake.shared import exit_rule
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.ways import wall_pieces, way_records
from bake.ways.deck_ends import LADDER_HALF, LADDER_LEAST, LADDER_OUT, outer_edge
from bake.ways.ground_faces import CLIMB_RISE_LEAST
from bake.ways.way_encode import ARRIVE_MOST, decode
from bake.ways.way_heights import BY_HAND, BY_LAND, BY_PLANE, BY_SHELL, BY_SPOT, LEAST, MOST_STOREYS, on_land, samples
from bake.ways.way_lean import CLIMBS, HANGING, SUPPORT_REACH

HALF = CELL_UNITS / 2.0
SNAP = 0.011
SPOT_SLACK = 0.02
COLUMN_SLACK = 0.1
LEAN_SLACK = 0.05
LAND_SLACK = 0.15
VERTICAL = ("up", "down")
FEET = (BY_HAND, BY_LAND, BY_PLANE, BY_SHELL, BY_SPOT)
SUPPORTS = ("model", "face", "tree", "deck", "hand", "hang")
FREE, NO_SUPPORT = "free", "none"
ORIGIN = way_records.RoomFrame((0.0, 0.0))
PROSE = ("by", "disagree")


def rows(ends):
    return [(room, direction, end) for room, held in ends.items() for direction, end in held.items() if isinstance(end, dict)]


def placed_word(end, name):
    """A word the record's own placing holds (`way_said`, `way_kind`, `way_material`), "" for none."""
    args = (end.get("place") or {}).get("args") or []
    for key, value in zip(args[::2], args[1::2], strict=False):
        if key == "s:" + name:
            return str(value)[2:] if str(value).startswith("s:") else str(value)
    return ""


def kinds_of(end):
    return {str(end.get("way", "")), placed_word(end, "way_said"), placed_word(end, "way_kind")}


def exits_of(rooms):
    return {room.id: [(e.dir, list(e.to), list(e.flags)) for e in room.exits] for room in rooms}


def rects_of(table, spots):
    """{room: [west, south, wide, deep, scale]} in cells: a frame's own row (its seventh is the scale), a moved room's row with its scale, else its cell of the map (`spots`)."""
    out = {room: list(row[:4]) + [float(row[6]) if len(row) > 6 else 1.0]
           for frame in (table.get("frames") or {}).values() for room, row in (frame.get("rooms") or {}).items()}
    for room, (x, y) in spots.items():
        if room not in out:
            row = (table.get("world") or {}).get(room) or [x - 0.5, y - 0.5, 1.0, 1.0]
            out[room] = list(row[:4]) + [float(row[5]) if len(row) > 5 else 1.0]
    return out


def frame_of(rect):
    west, south, wide, deep, scale = map(float, rect)
    cell = wide == 1.0 == deep
    return way_records.RoomFrame(((west + wide / 2.0) * CELL_UNITS, (south + deep / 2.0) * CELL_UNITS),
                                 (wide * scale, deep * scale) if cell else (wide, deep), scale)


def local_frame(rect):
    """The room's frame about its own centre, what a spot and a shape are read through where only their offsets from the room matter."""
    drawn = frame_of(rect)
    return way_records.RoomFrame((0.0, 0.0), drawn.dims, drawn.scale)


def record_faults(ends, exits):
    """A way up or down of the map with no record, or whose record names another far room than the exit's."""
    out = []
    for room, own in exits.items():
        for direction, _to, flags in own:
            if direction not in VERTICAL or not exit_rule.is_exit(flags):
                continue
            end = (ends.get(room) or {}).get(direction)
            if not isinstance(end, dict):
                out.append("%s %s: no record" % (room, direction))
            elif str(end.get("far", "")) != exit_rule.far(exits, room, direction):
                out.append("%s %s: leads to %s, the map to %s" % (room, direction, end.get("far"), exit_rule.far(exits, room, direction)))
    return out


def no_exit(ends, exits):
    """The records of ways the map holds as no exit (NO_EXIT)."""
    held = {(room, direction) for room, own in exits.items() for direction, _to, flags in own if exit_rule.is_exit(flags)}
    return ["%s %s (%s)" % (room, direction, end.get("way")) for room, direction, end in rows(ends) if (room, direction) not in held]


def kind_faults(edges, ends):
    """The ends of an edge up or down, both its ways, whose record holds another kind than the edge's."""
    faults = []
    for edge in edges:
        kind = (edge.get("way") or {}).get("kind")
        if kind is None or edge.get("dir_a") not in VERTICAL:
            continue
        faces = [(edge[side], edge["dir_" + side]) for side in ("a", "b") if edge.get("exit_" + side)]
        for room, direction in faces:
            end = (ends.get(room) or {}).get(direction)
            if not isinstance(end, dict) or kind not in kinds_of(end):
                faults.append("%s %s: the edge a %s, the record a %s" % (room, direction, kind, end and end.get("way")))
    return faults


def waterside(way, surfaces):
    """Whether ground way `way` climbs from one water to another, so an end over the bed stands on the water: `surfaces` {room: (reach, level)}."""
    low, high = surfaces.get(str(way.get("lo"))), surfaces.get(str(way.get("hi")))
    return bool(low and high and low[0] != high[0] and abs(low[1] - high[1]) >= CLIMB_RISE_LEAST)


def ground_faults(ends, rects, land_at, surfaces=None):
    """A way over the ground whose ends are not its two rooms', whose rise is not its ends', whose end stands off its own room or off the land;
    a way between two waters (waterside()) ends on its room's water where the land lies under it."""
    out, points, named, waters = [], [], [], []
    for room, direction, end in rows(ends):
        way = way_records.ground_way(end) if end.get("ground") else None
        if not way:
            continue
        name = "%s %s" % (room, direction)
        a, b = way["a"], way["b"]
        if {str(way.get("lo")), str(way.get("hi"))} != {room, str(end.get("far"))}:
            out.append("%s: a way between %s and %s, not to %s" % (name, way.get("lo"), way.get("hi"), end.get("far")))
            continue
        if abs((b[1] - a[1]) - float(way["rise"])) > SNAP:
            out.append("%s: rises %.2f, its ends %.2f" % (name, way["rise"], b[1] - a[1]))
        here = a if str(way["lo"]) == room else b
        rect, at = rects.get(room), end["at"]
        if rect is None:
            out.append("%s: a room of no place" % name)
            continue
        x, y = frame_of(rect).centre
        spot = way_records.RoomFrame((x, y), rect[2:4]).from_plan((here[0], -here[2]))
        if not end.get("spiral") and max(abs(spot[0] - at[0]), abs(spot[1] - at[1])) > SPOT_SLACK:
            out.append("%s: stands at %s, its way ends at %s" % (name, at[:2], [round(spot[0], 2), round(spot[1], 2)]))
        over = LADDER_OUT if way.get("deck_ladder") else 0.0
        past = max(abs(here[0] - x) - float(rect[2]) * HALF, abs(-here[2] - y) - float(rect[3]) * HALF)
        if past > over + SNAP:
            out.append("%s: ends %.2f past its room's line" % (name, past))
        if way.get("land"):
            points.append(here)
            named.append(name)
            waters.append(surfaces[room][1] if waterside(way, surfaces or {}) else None)
    if points:
        for name, point, land, water in zip(named, points, land_at(np.asarray(points, np.float64)), waters, strict=True):
            under = water is not None and land < water
            if abs(point[1] - (water if under else land)) > SNAP:
                out.append("%s: ends at %.2f, the %s at %.2f" % (name, point[1], *(("water", water) if under else ("land", land))))
    return out


def stand_faults(ends, rects=None):
    """A way drawn in its room whose spot or floor leaves the room, or whose foot and reach put it on no storey."""
    out = []
    for room, direction, end in rows(ends):
        if end.get("ground") or end.get("arrow"):
            continue
        name, at = "%s %s" % (room, direction), end.get("at") or (0.0, 0.0)
        own = local_frame((rects or {})[room]) if (rects or {}).get(room) else ORIGIN
        box = way_records.piece_box(direction, way_records.anchor_of(end), own) or (0.0, 0.0, 0.0, 0.0)
        reach_of = [HALF * own.dims[0] + SNAP, HALF * own.dims[1] + SNAP]
        if max(abs(float(v)) for v in at[:2]) > HALF + SNAP:
            out.append("%s: stands at %s, past its room's line" % (name, [round(float(v), 2) for v in at[:2]]))
        elif any(abs(v) > reach_of[i % 2] for i, v in enumerate(box)):
            out.append("%s: its floor runs past its room's line" % name)
        by, reach = end.get("foot_by"), end.get("reach")
        if by not in FEET or (by == BY_PLANE and float(end.get("floor_rise", 0.0)) != 0.0):
            out.append("%s: a foot by %s, %s over its floor" % (name, by, end.get("floor_rise")))
        if reach is None or not (SNAP if end.get("reach_by") == BY_HAND else LEAST) <= float(reach) <= LEVEL_HEIGHT * MOST_STOREYS:
            out.append("%s: reaches %s" % (name, reach))
    return out


def lid_faults(ends, floors, rects, land_at, surfaced):
    """A way down through the land whose lid, or a way up whose foot, is off the lowest land under it by more than the spot slack and
    half a step of the land file's half floats; `floors` {room: floor} of the rooms the land carries;
    only a room in `surfaced` has its foot made from the land (way_heights.lowest_ground() reads any other room's own relief)."""
    held = [(room, direction, end) for room, direction, end in rows(ends) if room in floors and room in surfaced and (
        end.get("foot_by") == BY_LAND or (direction == "up" and end.get("foot_by") == BY_PLANE and on_land(direction, decode(end, direction))))]
    if not held:
        return []
    points = []
    for room, direction, end in held:
        spots = [frame_of(rects[room]).in_plan((p[0], -p[2])) for p in samples(direction, decode(end, direction))]
        points += [(x, 0.0, -y) for x, y in spots]
    land = np.asarray(land_at(np.asarray(points, np.float64))).reshape(len(held), -1).min(axis=1)
    slack = SPOT_SLACK + np.spacing(np.abs(land).astype(np.float16)).astype(np.float64) / 2.0
    feet = [floors[room] + float(end.get("floor_rise", 0.0)) for room, _, end in held]
    return ["%s %s: its %s's %s at %.2f, the land at %.2f" % (room, direction, end.get("way"), "lid" if direction == "down" else "foot", foot, low)
            for (room, direction, end), foot, low, most in zip(held, feet, land, slack, strict=True) if abs(foot - low) > most]


def _inside(box, spot):
    return box is not None and box[0] < spot[0] < box[2] and box[1] < spot[1] < box[3]


def arrive_faults(ends):
    """A way that does not say where its traveller arrives, or says a spot off its mouth, off the floor or in another way of the room."""
    out = []
    for room, direction, end in rows(ends):
        anchor = way_records.anchor_of(end)
        if not way_records.arrow_of(anchor):
            continue
        name = "%s %s" % (room, direction)
        if end.get("arrive_off") is None:
            out.append("%s: no arriving spot" % name)
            continue
        spot, mouth = [float(end["at"][i]) + float(end["arrive_off"][i]) for i in (0, 1)], way_records.arrow_spot(anchor, ORIGIN)
        if math.dist(spot, mouth) > ARRIVE_MOST + SPOT_SLACK:
            out.append("%s: arrives %.2f from its mouth" % (name, math.dist(spot, mouth)))
        if max(abs(spot[0]), abs(spot[1])) > HALF + SPOT_SLACK:
            out.append("%s: arrives off its room's floor" % name)
        for other, way in ends[room].items():
            if not isinstance(way, dict) or BY_SHELL in (way.get("seated_by"), end.get("seated_by")):
                continue
            shape = way_records.anchor_of(way)
            if _inside(way_records.piece_box(other, shape, ORIGIN), spot) or (other == "down" and _inside(way_records.hole_box(shape, ORIGIN), spot)):
                out.append("%s: arrives in its room's way %s" % (name, other))
    return out


def meets_landing(down, up, deck, below):
    """A flight outside a raised floor ends at its rim, in line with the return opening."""
    if not (down.get("hand") and up.get("hand") and down.get("arrow") and not up.get("arrow")):
        return False
    if down.get("way") != "stairs" or up.get("way") != "stairs" or down.get("facing") != up.get("facing"):
        return False
    facing = up.get("facing")
    tread = way_records.piece_box("up", up, below)
    opening = way_records.hole_box(down, deck)
    if facing not in (0, 90, 180, 270) or not tread or not opening:
        return False
    axis = 0 if facing in (90, 270) else 1
    sign = 1 if facing in (180, 270) else -1
    foot = below.in_plan(up["at"])
    back = deck.in_plan(down["at"])
    rim = deck.centre[axis] - sign * HALF * deck.dims[axis]
    head = tread[axis + (2 if sign > 0 else 0)]
    return (sign * (rim - foot[axis]) > 0 and sign * (back[axis] - rim) >= 0
            and abs(head - rim) <= COLUMN_SLACK and opening[axis] <= rim <= opening[axis + 2]
            and opening[1 - axis] <= foot[1 - axis] <= opening[3 - axis]
            and abs(foot[1 - axis] - back[1 - axis]) <= COLUMN_SLACK)


def column_faults(ends, rects):
    """A way down linked to the way up under it that stands off its own room's floor or off that way's column."""
    out = []
    for room, direction, end in rows(ends):
        if not end.get("column"):
            if end.get("placed_by") == "linked":
                out.append("%s %s: linked to no column" % (room, direction))
            continue
        if max(abs(float(end["at"][0])), abs(float(end["at"][1]))) > HALF + COLUMN_SLACK:
            out.append("%s %s: stands off its room's floor" % (room, direction))
        if direction != "down":
            continue
        under = str(end["column"])
        partner = (ends.get(under) or {}).get("up")
        if not isinstance(partner, dict) or room not in rects or under not in rects:
            out.append("%s down: in the column of %s, which has no way up" % (room, under))
            continue
        if end.get("spiral") or partner.get("spiral") or BY_SHELL in (end.get("seated_by"), partner.get("seated_by")):
            continue
        deck, below = frame_of(rects[room]), frame_of(rects[under])
        here, there = deck.in_plan(end["at"]), below.in_plan(partner["at"])
        if max(abs(here[0] - there[0]), abs(here[1] - there[1])) > COLUMN_SLACK:
            if end.get("far") == under and partner.get("far") == room and meets_landing(end, partner, deck, below):
                continue
            out.append("%s down stands off the way up of %s" % (room, under))
    return out


def lean_faults(ends, rects=None):
    """A climbed way that names no support and does not stand free, a rope drawn as another way, a support out of reach behind its way."""
    out = []
    for room, direction, end in rows(ends):
        if end.get("arrow"):
            continue
        name, way, branch = "%s %s" % (room, direction), end.get("way"), end.get("branch")
        support = end.get("support") or {}
        kind = support.get("kind")
        own = local_frame((rects or {})[room]) if (rects or {}).get(room) else ORIGIN
        if way in CLIMBS or branch in ("no support", FREE):
            alone = branch == FREE or (kind == NO_SUPPORT and support.get("column"))
            if alone and (way not in CLIMBS or kind != NO_SUPPORT):
                out.append("%s: stands free as a %s with support %s" % (name, way, kind))
            elif not alone and kind not in SUPPORTS:
                out.append("%s: a %s with support %s" % (name, way, kind))
            spot = support.get("at")
            box = way_records.piece_box(direction, way_records.anchor_of(end), own)
            if kind in ("face", "model") and spot and box and not end.get("ground"):
                x0, y0, x1, y1 = box
                x, y = own.in_plan(spot)
                gap = math.hypot(max(x0 - x, 0.0, x - x1), max(y0 - y, 0.0, y - y1))
                if gap > SUPPORT_REACH + LEAN_SLACK:
                    out.append("%s: its %s stands %.2f behind it" % (name, kind, gap))
        if end.get("climbed") in HANGING or (branch == "no support" and placed_word(end, "way_material") in HANGING):
            out.append("%s: a rope drawn as a %s" % (name, way))
    return out


def over_deck(deck, support):
    """How far a deck ladder's head stands outside the drawn deck's outer face (the face its maker hung it on), under 0 on the deck."""
    (hx, hy, _), (ox, oy), (dx, dy) = support["line"][0], support["normal"], support["deck"]
    out, along = (ox, 0.0, -oy), (-oy, 0.0, -ox)
    east, south = hx - dx, dy - hy
    return east * out[0] + south * out[2] - outer_edge(deck, along, out, east * along[0] + south * along[2])


def ladder_faults(ends, land_at):
    """A bridge's ladder that hangs on the deck, climbs nothing, or runs into the drawn land; `land_at` over [(east, 0, south)]. One over
    water may be shorter than LADDER_LEAST only where it stands on the bed."""
    out, points, feet, short = [], [], [], {}
    for room, direction, end in rows(ends):
        support = end.get("support") or {}
        if support.get("kind") != "deck" or not support.get("line"):
            continue
        name = "%s %s" % (room, direction)
        (hx, hy, hz), (fx, fy, fz) = support["line"]
        ox, oy = support["normal"]
        if over_deck(str(room if direction == "down" else end.get("far", "")), support) < -SNAP:
            out.append("%s: its ladder stands on the deck" % name)
        if hz - fz < LADDER_LEAST - SNAP:
            short[name] = "%s: its ladder climbs %.2f" % (name, hz - fz)
            if not support.get("pier"):
                out.append(short.pop(name))
        for t in (0.0, 0.5, 1.0):
            for s in (-LADDER_HALF, LADDER_HALF):
                points.append((hx + (fx - hx) * t - oy * s, 0.0, -(hy + (fy - hy) * t + ox * s)))
                feet.append((name, fz))
    if points:
        for (name, foot), land in zip(feet, land_at(np.asarray(points, np.float64)), strict=True):
            if land >= foot - LAND_SLACK:
                short.pop(name, None)
            if land > foot + LAND_SLACK:
                out.append("%s: the land stands %.2f over its ladder's foot" % (name, land - foot))
    return out + list(short.values())


def gem_drawn(decided, carried):
    """Whether `carried` differs from `decided` only by its drawer, given to a ringed gem or to a model whose leaf is the way's door."""
    if decided.get("drawer") != "way_object" or not str(carried.get("drawer", "")).startswith("model:"):
        return False
    by = (carried.get("by") or {}).get("drawer")
    if not ((by == way_records.GEM_BY and str(carried["drawer"]).startswith(way_records.GEM_DRAWER)) or by == way_records.MODEL_LEAF_BY):
        return False
    return {k: v for k, v in plain(decided).items() if k != "drawer"} == {k: v for k, v in plain(carried).items() if k != "drawer"}


def yard_gated(decided, carried):
    """Whether `carried` differs from `decided` only by the side stage's field gate in a yard's low course (way_records.yard_gate())."""
    if not str((carried.get("by") or {}).get("leaf", "")).endswith(way_records.YARD_GATE_BY):
        return False
    was, now = yardless(decided), yardless(carried)
    return plain(was) == plain(now) or gem_drawn(was, now)


def _copy(value):
    if isinstance(value, dict):
        return {k: _copy(v) for k, v in value.items()}
    if isinstance(value, list):
        return [_copy(v) for v in value]
    return value


def yardless(row):
    out = _copy(row)
    for field in ("kind", "material", "size", "opening", "per_face", "plain"):
        (out.get("leaf") or {}).pop(field, None)
    (out.get("opening") or {}).pop("height", None)
    for face in (out.get("faces") or {}).values():
        (face.get("window") or {}).pop("height", None)
    return out


def ring_restored(decided, carried):
    """`carried` with the fields a town ring's own gate may write (wall_pieces.COURSE_GATE_BY) set back to `decided`, each only where its new value is
    the gate's: a window's or the leaf's size that equals the row's opening, watch towers gone where the ring hung its own leaf, a face's frame that is
    the frame `decided` names on the other face. Any other value stays and counts as drift."""
    if (carried.get("by") or {}).get("ring_gate") != wall_pieces.COURSE_GATE_BY:
        return carried
    out = _copy(carried)
    cut = out.get("opening") or {}
    size = [cut.get("width"), cut.get("height")]
    was, now = decided.get("leaf") or {}, out.get("leaf") or {}
    if None not in size and "size" in was and now.get("size") == size:
        now["size"] = was["size"]
    if now.get("hung") and (decided.get("frame") or {}).get("kind") == "gate_towers" and (out.get("frame") or {}).get("kind") == "none":
        out["frame"] = decided["frame"]
    before = decided.get("faces") or {}
    for f, face in (out.get("faces") or {}).items():
        old, window = before.get(f) or {}, face.get("window") or {}
        if None not in size and [window.get("width"), window.get("height")] == size and {"width", "height"} <= (old.get("window") or {}).keys():
            window.update(width=old["window"]["width"], height=old["window"]["height"])
        if face.get("frame") != old.get("frame") and face.get("frame") in [row.get("frame") for g, row in before.items() if g != f]:
            face["frame"] = old.get("frame")
    return out


def house_cut(carried):
    """Whether a face meets a standing house's own doorway: way_records.set_walls() gives the way that doorway's opening."""
    return any(model_doors.standing_opening(face["model"]) for face in (carried.get("faces") or {}).values() if face.get("model"))


def cut_of(decided):
    return not ((decided.get("opening") or {}).get("width") and decided.get("by", {}).get("window", "").startswith("the doorway piece"))


def plain(row):
    return {k: v for k, v in row.items() if k not in PROSE}


def free_framed(carried):
    return (carried.get("by") or {}).get("frame") == way_records.FREE_FRAME_BY


def unstaged(row, cut=None, shells=(), free=None):
    """`row` less the fields the side stage writes (way_records.set_walls()); `shells` the frames of the cave shell, whose windows it seats."""
    out = _copy(row)
    if cut is None:
        cut = cut_of(out)
    out.pop("opening", None)
    out.pop("support", None)
    if isinstance(out.get("frame"), dict):
        out["frame"].pop("laid", None)
        if free_framed(out) if free is None else free:
            out["frame"] = {"kind": "none", "file": "", "piece": ""}
    out.get("by", {}).pop("frame", None)
    for face in (out.get("faces") or {}).values():
        if face.get("seat") == way_records.SEAT_BEHIND:
            face.pop("leafless", None)
        for field in ("wall", "cover", "flanks", "course_top", "model", "seat", "follows"):
            face.pop(field, None)
        for field in ("depth", "near") + (("width", "height") if cut else ()):
            (face.get("window") or {}).pop(field, None)
        if face.get("frame") in shells and (face.get("window") or {}).get("at"):
            along = 1 if face.get("dir") in ("east", "west") else 0
            face["window"]["at"] = [None if i == along else face["window"]["at"][i] for i in (0, 1)]
    if isinstance(out.get("leaf"), dict):
        for field in ("hinge", "opening", "hung") + (("size",) if cut else ()):
            out["leaf"].pop(field, None)
    return out


def door_parts(sides):
    """{what is missing: [edge key and leaf]} of the ways through a side (way_records.sides()): a leaf with no wall on one of its faces, with
    no frame, a door with no leaf."""
    out = {"door leaves with no wall on a face": [], "door leaves with no frame": [], "doors with no leaf": []}
    for key, row in sorted(sides.items()):
        leaf = (row.get("leaf") or {}).get("kind") or "none"
        if leaf == "none":
            out["doors with no leaf"] += [key] if row.get("kind") == "door" else []
            continue
        if any((face.get("wall") or "none") == "none" for face in (row.get("faces") or {}).values() if not face.get("unseen")):
            out["door leaves with no wall on a face"].append("%s %s" % (key, leaf))
        if ((row.get("frame") or {}).get("kind") or "none") == "none":
            out["door leaves with no frame"].append("%s %s" % (key, leaf))
    return out


def square_taken(decided, carried):
    """(decided, carried, taken): `decided` less its leaf's `square` candidate and, where `carried` took it (way_records.set_walls(), fact
    side.shell_take: the candidate's opening and its model on every face but one a yard gates), `carried` with the leaf the edge step decided."""
    square = (decided.get("leaf") or {}).get("square")
    if not square:
        return decided, carried, False
    was, now = _copy(decided), _copy(carried)
    del was["leaf"]["square"]
    leaf = now.get("leaf") or {}
    seats = [seat for seat in (leaf.get("per_face") or {}).values() if seat.get("kind") != "field_gate"]
    taken = now.get("opening") == square["opening"] and bool(seats) and all(seat == {"model": square["model"]} for seat in seats)
    if taken:
        for field in ("per_face", "plain"):
            leaf.pop(field, None)
            if field in was["leaf"]:
                leaf[field] = was["leaf"][field]
    return was, now, taken


def shell_hung(carried, shells):
    """`carried` less what the cave shell hangs a worked room's leaf by (way_records.set_shell_slabs(), FEAT.932), only where it is that writer's: on
    a hinge face in a shell's frame, a slab's `seat` of that face with its outline and the opening's one size, any other leaf's `fixed` (and its
    `cut`) with that face's `near`. Anything else stays and counts as drift."""
    leaf, faces = carried.get("leaf") or {}, carried.get("faces") or {}
    hinge = faces.get(leaf.get("hinge")) or {}
    if not {"seat", "fixed", "cut"} & leaf.keys() or hinge.get("frame") not in shells:
        return carried
    seat, opening = leaf.get("seat"), carried.get("opening") or {}
    if leaf.get("kind") == "slab":
        size = [opening.get("width"), opening.get("height")]
        own = (isinstance(seat, dict) and seat.get("face") == leaf["hinge"] and bool(seat.get("rim")) and None not in size and leaf.get("size") == size
               and not {"fixed", "cut"} & leaf.keys())
    else:
        own = seat is None and leaf.get("fixed") is True and "near" in (hinge.get("window") or {})
    if not own:
        return carried
    out = _copy(carried)
    for field in ("seat", "fixed", "cut"):
        out["leaf"].pop(field, None)
    return out


def drifted(decided, carried, shells=()):
    """The side ways whose row the edge step decided and the ways file carries otherwise, or that only one of the two files holds."""
    a, b = way_records.sides({"sides": decided}), way_records.sides({"sides": carried})
    out = sorted(set(a) ^ set(b)) if decided.get("schema") == carried.get("schema") else ["schema"]
    for key in a.keys() & b.keys():
        if a[key] == b[key]:
            continue
        edge, side, taken = square_taken(a[key], shell_hung(b[key], shells))
        cut, free = cut_of(edge) or house_cut(side) or taken, free_framed(side)
        was, now = unstaged(edge, cut, shells, free), unstaged(ring_restored(edge, side), cut, shells, free)
        if plain(was) != plain(now) and not gem_drawn(was, now) and not yard_gated(was, now):
            out.append(key)
    return sorted(out)
