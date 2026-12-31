"""Ways between two frames (FEAT.67 S4c C1): a Portal's way in, an instance's door onto the world, one instance's way into another.

The edge table keys such a way by both its faces ("a:dir|b:dir"), but its two faces stand in two places: room a in its frame (the world's
land, or a local frame in its own coordinates), room b in another. No frame holds both, so the bake laid neither (the land pass laid the
world's face under the edge's key, which the client drops as framed by neither: SidePieces.framed_here()), and the rooms' old builders drew
every face (a kit wall, the land border, a band, the free door's plain box). Here each such way becomes two ways of one face each, keyed by
that face alone ("room:dir|", side_frames.face_key(); SidePieces.key_of() finds it before the edge's key): each face is laid in ITS frame by
the code that frame already runs, the land pass for a room of the world's land, side_frames.lay_storey() for a room of a local frame or a
world storey off 0. A face with kit facts gets its kit wall with the doorway (or the mouth, or a secret's whole wall where that face hides it: D4, FIX.434), its outer face
plain (side_kits.record()); a face with none the course with its gap (a portal's entrance lays no frame: the user's D5 answer 6); a way-in
model's face keeps the model (side_bodies.model_of() reads the face, entrance type "model", FIX.381). The entrance row on each face lets
RoomDoors hang the leaf in it.

Two faces in one frame are apart too (S4c C2): a way between two STOREYS of a frame (a stair's landing beside the hall a storey down, Moria's
halls at two levels: each storey is laid on its own floor, side_frames.lay_storey(), and neither held the other's room, so both faces were left
to the rooms' kit walls), and a way through ONE face's kit wall whose faces do not meet on one line (a long way: the other room a cell or more
off, side_kits.lone_face() refused it): each face is its own side, the kit face its wall with the doorway, the other its course with the gap.

A side two or more ways come in through (rooms elsewhere entering one room's side, one way only: 2094's west from 2091 and 2093) has one face
laid: the way laid by its pair's key there (its wall and doorway serve all), else the first split way's face; the other ways' faces on it are
not laid again (FIX.417: one drawer a stretch).

A door hidden from one face only (FIX.434, D4: secrecy is per face) is a secret's whole wall on no face that sees it: split, each face is its own
(one_face()); laid by its pair's key, the side is the seen face's doorway and entrance row, and the row names the hidden face (shared()).

Not split: a way touching a room drawn smaller than its cell (FEAT.210: its own sides), a way up or down (no side), and any other way whose
faces stand in one frame (laid by the pair's key). A city's entrance from the land is split as any way between frames (the hunt of 2026-12-09:
the game drew it itself before).
"""
from __future__ import annotations

import math

from bake.coarse_plan import plan_world as pw
from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import grid, meet
from bake.ways import way_records
from bake.room_rules.side_records.split_way import WAY_KINDS, apart, far_jump, from_walked_roof, open_a_storey_apart
from bake.room_rules.side_records.city_way import ACROSS
from bake.side_pieces import side_city
from bake.side_pieces import side_wall_openings

ROW_SKY = 8
PAIRED = ("dir", "closure", "exit", "kit", "outdoors")


def face_key(room, side):
    """side_frames.face_key(): the key of one face's own pieces."""
    return "%s:%s|" % (room, side)


def rows_of(table):
    """{room: its frame's room row} of every frame's rooms (side_frames.ROW: [west, south, width, height, storey, floor, scale, walls])."""
    return {rid: row for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items()}


def inside(world, table, frame_of, room, across):
    """Whether way face `room`'s room across, `across`, is a room of the world drawn smaller than its cell (the edge table's `world` row,
    FrameGeometry.world_moved()) inside `room`'s own cell, `room` a full room of the world's land (FEAT.210, S3.4 Q7): a house drawn in its yard
    entered by a Portal's way from the yard (the Forsaken Inn 117057 in the Old East Road's cell 117054). The house's face is its wall with the
    doorway, on its own rectangle; the yard's face would stand on the cell's line beyond the house (a course and a gate across the yard, trees
    along the house's back wall), so it is not laid: the ground between is open. The same in both side passes (the table's rows, the land's cells;
    split() asks it of no room of `off`, which side_compose's world lacks)."""
    row = (table.get("world") or {}).get(across)
    here = (world.get("rooms") or {}).get(room)
    if row is None or here is None or "scale" in here or frame_of.get(room, "") != "" or \
            min(float(row[2]), float(row[3]), float(row[5]) if len(row) > 5 else 1.0) >= pw.FULL:
        return False
    x, y = (float(row[0]) + 0.5 + float(row[2]) / 2.0), (float(row[1]) + 0.5 + float(row[3]) / 2.0)
    return (int(math.floor(x)), int(math.floor(y))) == (here["x"], here["y"])


def faces(e):
    """The (room, side) of each face of edge `e`."""
    from bake.side_pieces import side_compose
    return ((e["a"], e["dir_a"]), (e["b"], e.get("dir_b") or side_compose.opposite(e["dir_a"])))


def ways_on(edges):
    """{(room, side): [ways]} of the ways of `edges` on each face (two or more where rooms elsewhere come in through one side, one way only from
    the room across: 2094's west from 2091 and 2093)."""
    out = {}
    for e in edges:
        if e.get("b") and e.get("kind") in WAY_KINDS and e.get("dir_a") in pw.SIDES:
            for f in faces(e):
                out.setdefault(f, []).append(e)
    return out


def frames_face(e, f):
    """Whether way `e`, laid by its pair's key, stands its kit wall and doorway on its face `f` (room, side): a way through that face's kit wall.
    A way over open ground lays nothing there, and an opening's course may be left to the face of a way split off (a portal's on the land)."""
    k = "a" if (e["a"], e["dir_a"]) == f else "b"
    return bool(e.get("kit_" + k))


def one_face(e, k, doors=None, landing=False):
    o = "b" if k == "a" else "a"
    out = {n: v for n, v in e.items() if n not in ("b", "doorway_a", "doorway_b") and not any(n == p + "_a" or n == p + "_b" for p in PAIRED)}
    for p in PAIRED:
        if (p + "_" + k) in e:
            out[p + "_a"] = e[p + "_" + k]
    if k == "b" and "dir_b" not in e:
        from bake.side_pieces import side_compose
        out["dir_a"] = side_compose.opposite(e["dir_a"])
    out.update(a=e[k], key=face_key(e[k], out["dir_a"]), edge=e["key"], across=e[o])
    if "doorway_" + k in e:
        out["doorway"] = e["doorway_" + k]
    if e.get("exit_" + o):
        out["exit_across"] = True
    disc = e.get("discovery") or {}
    if ("secret_" + k) in disc:
        out["discovery"] = dict(disc, secret=bool(disc["secret_" + k]), covered_a=covered_on(e, k), covered_b=False)
    own = (doors or {}).get("%s:%s" % (e[k], out["dir_a"])) if e.get("door") else None
    if own:
        out["door"] = own
    if e.get("kit_" + o):
        out["kit_across"] = e["kit_" + o]
    p = e.get("portal")
    if isinstance(p, dict) and p.get("face") in ("a", "b"):
        out["portal"] = dict(p, face="a" if p["face"] == k else ACROSS)
    if landing and not e.get("exit_" + k) and e.get("exit_" + o):
        for field in ("portal", "doorway", "door", "discovery", "passage", "way_kind", "one_way", "one_way_kind", "high_face", "narrows", "kit_across", "doorway_prop", "arch"):
            out.pop(field, None)
        classes = str(e.get("class_pair", "")).split("/")[0].split(">")
        out.update(kind="closed", kind_by="no exit", class_pair="%s>/none" % (classes[0 if k == "a" else -1]))
    return out


def one_hidden(e):
    """Whether way `e`, laid by its pair's key, has its door hidden from one face only (FIX.434: the edge bake's `discovery.secret_a` and
    `secret_b` differ, EdgeWays.face_secret())."""
    disc = e.get("discovery") or {}
    return bool(e.get("b")) and e.get("dir_a") in pw.SIDES and "secret_a" in disc and bool(disc["secret_a"]) != bool(disc.get("secret_b"))


def covered_on(e, k):
    disc = e.get("discovery") or {}
    return bool(disc.get("covered_" + k, disc.get("secret_" + k, disc.get("secret"))))


def half_covered(e):
    return bool(e.get("b")) and e.get("dir_a") in pw.SIDES and covered_on(e, "a") != covered_on(e, "b")


def described(e):
    door = e.get("door") or {}
    if not door.get("secret") or not e.get("b"):
        return e
    shown = not covered_on(e, "a") and not covered_on(e, "b")
    return e if bool(door.get("described")) == shown else dict(e, door=dict(door, described=shown))


def shared(e, doors=None):
    """Way `e` as the side passes lay it by its pair's key (FIX.434, D4: secrecy is per face). A door hidden from one face only (one_hidden(): 11594's
    river face hides what 11601's warehouse shows as iron gates), or hidden from both and named openly by the words of one room alone
    (half_covered(), FIX.1508), is no secret's whole wall: the side is laid as the face that shows it holds the door (that face's own look from
    `doors`, the table's per-face door looks, EdgeWays.own_door()), its doorway and entrance row, and `secret_faces` names each face's secrecy:
    {"room:dir": {room, secret, cover, found_leaf, found_material}}, `cover` the wall a covered face takes (the door's cover word, rocks or
    curtain; else the face's kit, whose wall stands; else the face's course kind). The game draws the cover from the way row (fact face.cover).
    `e` itself for any other way, and where `doors` holds no door of the seen face (FIX.632: the client hangs the seen face's record, so with
    none it hung nothing and logged "no baked leaf"; the way is a secret of both faces then)."""
    one = one_hidden(e)
    if not one and not half_covered(e):
        return described(e)
    disc = e["discovery"]
    seen = "b" if (disc["secret_a"] if one else covered_on(e, "a")) else "a"
    if doors is not None and not doors.get("%s:%s" % faces(e)[0 if seen == "a" else 1]):
        return described(e)
    doors = doors or {}
    out = dict(e, discovery=dict(disc, secret=False))
    secret_faces = {}
    for k, (room, side) in zip(("a", "b"), faces(e)):
        door = doors.get("%s:%s" % (room, side)) or e.get("door") or {}
        hidden = bool(disc.get("secret_" + k))
        cover = str(door.get("cover") or (e.get("kit_" + k) or {}).get("kit") or (e.get("closure_" + k) or {}).get("kind") or "") if covered_on(e, k) else ""
        secret_faces["%s:%s" % (room, side)] = {"room": room, "secret": hidden, "cover": cover,
                                                "found_leaf": str(door.get("found_leaf") or "") if hidden else "",
                                                "found_material": str(door.get("found_material") or "") if hidden else ""}
        if k == seen and e.get("door"):
            out["door"] = dict(door, secret=False, cover="", flags=[f for f in door.get("flags") or () if f != "HIDDEN"])
    if out.get("way_kind") == "hidden":
        out["way_kind"] = "door"
    out["secret_faces"] = secret_faces
    return out


def house_front(e, k, rows, frame_of):
    o = "b" if k == "a" else "a"
    here, home, portal = rows.get(e.get(k)), rows.get(e.get(o)), e.get("portal") or {}
    if here is None or home is None or e.get("stretch") or portal.get("face") != k or "hill_flank" in portal:
        return False
    return here[ROW_SKY] == "open" and home[ROW_SKY] == "roofed" and frame_of.get(e[k]) != frame_of.get(e[o])


def house_stretch(e, k, rows, ways):
    (rid, side), (home, back) = faces(e) if k == "a" else reversed(faces(e))
    p, q = (list(c) for c in sorted(pw.corners_of({"rect": lattice_rect(rows[rid])}, side)))
    r, t = sorted(pw.corners_of({"rect": lattice_rect(rows[home])}, back))
    along, across = (0 if s in ("north", "south") else 1 for s in (side, back))
    length, wide = q[along] - p[along], t[across] - r[across]
    if length - wide <= meet.MEET_WITHIN:
        return p, q
    window = ((ways.get(e["key"]) or {}).get("faces") or {}).get(k, {}).get("window") or {}
    door = p[along] + (0.5 + (window.get("at") or (0.0, 0.0))[along] / grid.CELL_UNITS) * length
    low = min(max(door - wide / 2.0, p[along]), q[along] - wide)
    p[along], q[along] = low, low + wide
    return p, q


def split(world, table, edges=None, off=frozenset(), dropped=None, through=None):
    """The edges the side passes lay (the table's `edges`, or `edges`), each way whose faces are laid apart (apart(): two frames, two storeys of a
    frame, a long way through one kit face) as its two faces (one_face()); `world` the land pass's world (its rooms).
    Both passes must split alike, or a face one keys alone the other plans by the pair (T7 "no record"). side_compose's world holds only the
    land's rooms (land_world()); side_pieces' holds every room, so it names in `off` those drawn a storey over or under the land (spaces.off_land()
    but rooms up a tree, as land_world() leaves them): 95761's ruined hall's way north to the river room 119686 under it, the ways of 115166.
    `dropped`, a dict, gets {face key: reason} of each face split() lays nothing for, for the file's header (every way the bake decides has a
    row): `open` a yard's face onto a house drawn inside its cell (inside(): the ground between is open), `shared` a face another way's
    pieces stand on (one drawer a side). `through`, a dict, gets {face key: the far face's key} of each face dropped `open`: its way is walked
    through the far face's side, the house's, whose corridor is the way's window (FIX.833: side_frames.ways_doc() writes it under both)."""
    edges = table["edges"] if edges is None else edges
    frame_of = side_city.frames_of(table)
    rows, on = rows_of(table), ways_on(edges)
    ways = way_records.sides(table)
    split_ = {e["key"] for e in edges if apart(e, frame_of, rows, world, off)}
    out, laid = [], set()
    for e in edges:
        if e["key"] not in split_:
            out.append(shared(e, table.get("doors")))
            continue
        if ways.get(e["key"], {}).get("faces", {}).get("a", {}).get("hill_join") or open_a_storey_apart(e, rows):
            rooms = {rid: {"rect": lattice_rect(rows[rid])} for rid in (e["a"], e["b"])}
            e = dict(e, stretch=pw.stretch_of(rooms, e))
        for k, f in zip(("a", "b"), faces(e)):
            if f in laid or any(o["key"] not in split_ and frames_face(o, f) for o in on.get(f, ()) if o is not e):
                if dropped is not None and f not in laid:
                    dropped.setdefault(face_key(*f), "shared")
                continue
            if f[0] not in off and inside(world, table, frame_of, f[0], e["b" if k == "a" else "a"]):
                if dropped is not None:
                    dropped.setdefault(face_key(*f), "open")
                if through is not None:
                    through.setdefault(face_key(*f), face_key(*faces(e)[1 if k == "a" else 0]))
                continue
            laid.add(f)
            one = one_face(e, k, table.get("doors"), landing=far_jump(e, world, rows, off) or from_walked_roof(e, k))
            if house_front(e, k, rows, frame_of) and one.get("portal"):
                one.update(house_front=True, stretch=house_stretch(e, k, rows, ways))
            out.append(one)
    return side_wall_openings.mark(world, out)


def faces_of(edges):
    """{face key: table key} of the one-face ways split() made."""
    return {e["key"]: e["edge"] for e in edges if e.get("across")}


def laid_apart(world, e):
    """Whether way `e` of a plate room is laid by a frame's or a storey's pass (side_frames.lay_storey(), world_storeys()): a face room in a local
    frame (world["frame_of"]) or off storey 0 (world["off"]). Any other plate room's way (a portal's face on the land, 9020 west; a way between
    two plate rooms, 12083 south) is laid here, a plain doorway as for any way: no pass would lay it else."""
    frame_of, off = world.get("frame_of") or {}, world.get("off") or ()
    return any(r and (frame_of.get(r, "") != "" or r in off) for r in (e.get("a"), e.get("b")))
