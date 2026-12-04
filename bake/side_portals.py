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

Not split: a way touching a room drawn smaller than its cell (FEAT.210: its own sides), a way touching a city room (the city's entrance,
side_city.own_keys()), a way up or down (no side), and any other way whose faces stand in one frame (laid by the pair's key).
"""
from __future__ import annotations

import math

from bake import coarse_bodies as cb
from bake import side_city

WAY_KINDS = ("opening", "drawn", "open")      # side_kits.WAY_KINDS: the ways through a side
PAIRED = ("dir", "closure", "exit", "kit", "outdoors")     # the edge's fields kept per face ("<field>_a", "<field>_b")
ACROSS = "across"             # one_face(): a way's `portal.face` where the portal's face (the room its model or front stands at) is the one across


def face_key(room, side):
    """side_frames.face_key(): the key of one face's own pieces."""
    return "%s:%s|" % (room, side)


def between(e, frame_of):
    """Whether edge `e` is a way between two frames (`frame_of`: side_city.frames_of(), the world's rooms "")."""
    return bool(e.get("b")) and e.get("kind") in WAY_KINDS and e.get("dir_a") in cb.SIDES \
        and frame_of.get(e["a"], "") != frame_of.get(e["b"], "")


def rows_of(table):
    """{room: its frame's room row} of every frame's rooms (side_frames.ROW: [west, south, width, height, storey, floor, scale, walls])."""
    return {rid: row for f in (table.get("frames") or {}).values() for rid, row in f["rooms"].items()}


def two_storeys(e, frame_of, rows):
    """Whether way `e` joins rooms of two storeys of one frame (each storey laid on its own floor: neither holds the other's face)."""
    a, b = e["a"], e["b"]
    return frame_of.get(a, "") != "" and a in rows and b in rows and int(rows[a][4]) != int(rows[b][4])


def world_storeys_apart(e, frame_of, off=frozenset()):
    """Whether way `e` joins a room of the world's land and a world room drawn a storey over or under it (`off`: split()'s, off storey 0 but
    up a tree): the land pass lays one face, side_frames.world_storeys() the other, as two_storeys() for a frame (the Murky Forest's 106063
    north to the raised 106065: the rock line and its gap)."""
    a, b = e["a"], e["b"]
    return frame_of.get(a, "") == "" and frame_of.get(b, "") == "" and (a in off) != (b in off)


def long_lone(e, world, rows, off=frozenset()):
    """Whether way `e`'s faces do not meet on one line (side_kits.shared()), whatever kit facts either face has: a long way (the rooms placed a
    cell or more apart, or with no stretch along the side), each face laid on its own room's side with its own wall course and doorway; rooms
    sharing a line keep one shared face (B6 step 2b). `world` the land pass's rooms, `rows` the frames'. A room of `off` (drawn a storey over or
    under the land, split()) is not the land's: no geometry, so its way keeps the pair's key."""
    from bake import side_frames, side_kits, side_compose

    def geo(rid):
        if rid in rows:
            return {"rect": side_frames.rect_of(rows[rid])}
        return None if rid in off else (world.get("rooms") or {}).get(rid)
    ga, gb = geo(e["a"]), geo(e["b"])
    return ga is not None and gb is not None and not side_kits.shared(ga, e["dir_a"], gb, e.get("dir_b") or side_compose.opposite(e["dir_a"]))


def far_jump(e, world, rows, off=frozenset()):
    """Whether way `e` is a ONE-WAY far jump of a Portal's way in (kind drawn; the table's `one_way`: an exit one face has and the other lacks, to a room that is not beside it) whose two
    faces do not meet on one line (B5 step 5, 113239 south: the jump from 113238's north side three cells away lands in a cottage whose south side has
    no exit). The pair's key would stand on one face's line only; the other face, with no exit, is a closed side of its own room's line. `world`,
    `rows`, `off` as long_lone()."""
    if not e.get("one_way") or e.get("exit_a") == e.get("exit_b") or e.get("kind") != "drawn" or e.get("through"):
        return False        # only a Portal's way in (drawn): an open or opening one-way way keeps the pair's key (its faces' own rules)
    from bake import side_frames, side_kits, side_compose

    def geo(rid):
        if rid in rows:
            return {"rect": side_frames.rect_of(rows[rid])}
        return None if rid in off else (world.get("rooms") or {}).get(rid)
    ga, gb = geo(e["a"]), geo(e["b"])
    return ga is not None and gb is not None and not side_kits.shared(ga, e["dir_a"], gb, e.get("dir_b") or side_compose.opposite(e["dir_a"]))


def apart(e, frame_of, rows, world, city=frozenset(), off=frozenset()):
    """Whether way `e`'s two faces are laid apart (split() makes it two ways of one face): between two frames (between()), two storeys of one
    frame (two_storeys()), or a long way between rooms off each other's line (long_lone()); between two frames or a long way, never one touching a room of
    `city` that is the city's entrance from the land (side_city.entrance_between()). `off`: long_lone()'s."""
    if not (e.get("b") and e.get("kind") in WAY_KINDS and e.get("dir_a") in cb.SIDES):
        return False
    touches_city = e["a"] in city or e["b"] in city
    if between(e, frame_of):
        return not (touches_city and side_city.entrance_between(e, frame_of))      # a city's entrance from the land; two local frames are the bake's
    return two_storeys(e, frame_of, rows) or world_storeys_apart(e, frame_of, off) or (long_lone(e, world, rows, off) or far_jump(e, world, rows, off)) and not touches_city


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
            min(float(row[2]), float(row[3]), float(row[5]) if len(row) > 5 else 1.0) >= cb.FULL:
        return False
    x, y = (float(row[0]) + 0.5 + float(row[2]) / 2.0), (float(row[1]) + 0.5 + float(row[3]) / 2.0)
    return (int(math.floor(x)), int(math.floor(y))) == (here["x"], here["y"])


def faces(e):
    """The (room, side) of each face of edge `e`."""
    from bake import side_compose
    return ((e["a"], e["dir_a"]), (e["b"], e.get("dir_b") or side_compose.opposite(e["dir_a"])))


def ways_on(edges):
    """{(room, side): [ways]} of the ways of `edges` on each face (two or more where rooms elsewhere come in through one side, one way only from
    the room across: 2094's west from 2091 and 2093)."""
    out = {}
    for e in edges:
        if e.get("b") and e.get("kind") in WAY_KINDS and e.get("dir_a") in cb.SIDES:
            for f in faces(e):
                out.setdefault(f, []).append(e)
    return out


def frames_face(e, f):
    """Whether way `e`, laid by its pair's key, stands its kit wall and doorway on its face `f` (room, side): a way through that face's kit wall.
    A way over open ground lays nothing there, and an opening's course may be left to the face of a way split off (a portal's on the land)."""
    k = "a" if (e["a"], e["dir_a"]) == f else "b"
    return bool(e.get("kit_" + k))


def one_face(e, k, doors=None, landing=False):
    """Way `e` as a way of its face `k` ("a" or "b") alone: that face's room, side and facts as face a, no room across (`across` names it),
    keyed by the face (face_key()); `edge` the table's key. Its `portal.face` names the face as the one face does: "a" where the portal's
    face is this one (its model or front stands here), ACROSS where it is the other (batch D4, FIX.597: the pair's letter kept, a frame room's
    inside face read as the land room's front of the model building, building_fronts.beyond(), and its way stood free with no course either
    side: An Animal Paddock 101802 west, Blackened Outpost 111710 east). Its secrecy is the face's own (FIX.434, D4): `discovery.secret` the edge bake's
    `secret_<k>` (a door hidden from the river is no secret from the warehouse inside, whose iron gates are in plain view), and its `door` the
    face's own look (`doors`, the table's per-face door looks: leaf, frame, found_leaf of THIS face); a face whose way is no secret gets its
    doorway and entrance row like any door, the whole wall only where the face itself hides it."""
    o = "b" if k == "a" else "a"
    out = {n: v for n, v in e.items() if n != "b" and not any(n == p + "_a" or n == p + "_b" for p in PAIRED)}
    for p in PAIRED:
        if (p + "_" + k) in e:
            out[p + "_a"] = e[p + "_" + k]
    if k == "b" and "dir_b" not in e:
        from bake import side_compose
        out["dir_a"] = side_compose.opposite(e["dir_a"])
    out.update(a=e[k], key=face_key(e[k], out["dir_a"]), edge=e["key"], across=e[o])
    disc = e.get("discovery") or {}
    if ("secret_" + k) in disc:
        out["discovery"] = dict(disc, secret=bool(disc["secret_" + k]))
    own = (doors or {}).get("%s:%s" % (e[k], out["dir_a"])) if e.get("door") else None
    if own:
        out["door"] = own
    if e.get("kit_" + o):
        out["kit_across"] = e["kit_" + o]       # the pair's verdict on a stone face (side_kits.across_of()): a building's wall across is that wall
    p = e.get("portal")
    if isinstance(p, dict) and p.get("face") in ("a", "b"):
        out["portal"] = dict(p, face="a" if p["face"] == k else ACROSS)
    if landing and not e.get("exit_" + k) and e.get("exit_" + o):
        for field in ("portal", "doorway", "door", "discovery", "passage", "way_kind", "one_way", "one_way_kind", "high_face", "narrows", "kit_across"):
            out.pop(field, None)
        classes = str(e.get("class_pair", "")).split("/")[0].split(">")
        out.update(kind="closed", kind_by="no exit", class_pair="%s>/none" % (classes[0 if k == "a" else -1]))      # the landing face of a one-way jump: no way out of it, a closed side
    return out


def one_hidden(e):
    """Whether way `e`, laid by its pair's key, has its door hidden from one face only (FIX.434: the edge bake's `discovery.secret_a` and
    `secret_b` differ, EdgeWays.face_secret())."""
    disc = e.get("discovery") or {}
    return bool(e.get("b")) and e.get("dir_a") in cb.SIDES and "secret_a" in disc and bool(disc["secret_a"]) != bool(disc.get("secret_b"))


def described(e, doors=None):
    """Way `e` with its door's `described` (ADR 0145, DoorLook.described_openly(): a secret its room's own words describe openly is drawn as the
    door it is) for the side both faces share: true only where every face that hides the door describes it (`doors`, the table's per-face
    records), so a door seen from inside never shows on the face that keeps it concealed (0039). `e` itself where it has no secret door."""
    door = e.get("door") or {}
    disc = e.get("discovery") or {}
    if not door.get("secret") or doors is None or not e.get("b"):
        return e
    hiding = [f for k, f in zip(("a", "b"), faces(e)) if disc.get("secret_" + k, disc.get("secret"))]
    shown = bool(hiding) and all((doors.get("%s:%s" % f) or {}).get("described") for f in hiding)
    return e if bool(door.get("described")) == shown else dict(e, door=dict(door, described=shown))


def shared(e, doors=None):
    """Way `e` as the side passes lay it by its pair's key (FIX.434, D4: secrecy is per face). A door hidden from one face only (one_hidden(): 11594's
    river face hides what 11601's warehouse shows as iron gates) is no secret's whole wall: the side is laid as the face that sees it holds the door
    (that face's own look from `doors`, the table's per-face door looks, EdgeWays.own_door()), its doorway and entrance row, and `secret_faces`
    names each face's secrecy for the client, which shows the cover toward the hidden face until it is found: {"room:dir": {room, secret, cover,
    found_leaf, found_material}}, `cover` the wall the cover takes (the door's cover word, rocks or curtain; else the face's kit, whose wall
    stands; else the face's course kind). `e` itself for any other way, and where `doors` holds no door of the seen face (FIX.632: the client
    hangs the seen face's record, so with none it hung nothing and logged "no baked leaf"; the way is a secret of both faces then)."""
    if not one_hidden(e):
        return described(e, doors)
    disc = e["discovery"]
    seen = "b" if disc["secret_a"] else "a"
    if doors is not None and not doors.get("%s:%s" % faces(e)[0 if seen == "a" else 1]):
        return e        # FIX.632: the seen face holds no door (17342 south "river" to no mapped room, 3284 north open): a secret like any, from both
    doors = doors or {}
    out = dict(e, discovery=dict(disc, secret=False))
    secret_faces = {}
    for k, (room, side) in zip(("a", "b"), faces(e)):
        door = doors.get("%s:%s" % (room, side)) or e.get("door") or {}
        hidden = bool(disc.get("secret_" + k))
        cover = str(door.get("cover") or (e.get("kit_" + k) or {}).get("kit") or (e.get("closure_" + k) or {}).get("kind") or "") if hidden else ""
        secret_faces["%s:%s" % (room, side)] = {"room": room, "secret": hidden, "cover": cover,
                                                "found_leaf": str(door.get("found_leaf") or "") if hidden else "",
                                                "found_material": str(door.get("found_material") or "") if hidden else ""}
        if k == seen and e.get("door"):
            out["door"] = dict(door, secret=False, cover="", flags=[f for f in door.get("flags") or () if f != "HIDDEN"])
    if out.get("way_kind") == "hidden":
        out["way_kind"] = "door"
    out["secret_faces"] = secret_faces
    return out


def split(world, table, edges=None, off=frozenset(), dropped=None, through=None):
    """The edges the side passes lay (the table's `edges`, or `edges`), each way whose faces are laid apart (apart(): two frames, two storeys of a
    frame, a long way through one kit face) as its two faces (one_face()); `world` the land pass's world (its rooms, side_city.city_rooms()).
    Both passes must split alike, or a face one keys alone the other plans by the pair (T7 "no record"). side_compose's world holds only the
    land's rooms (land_world()); side_pieces' holds every room, so it names in `off` those drawn a storey over or under the land (spaces.off_land()
    but rooms up a tree, as land_world() leaves them): 95761's ruined hall's way north to the river room 119686 under it, the ways of 115166.
    `dropped`, a dict, gets {face key: reason} of each face split() lays nothing for, for the file's header (every way the bake decides has a
    row): `open` a yard's face onto a house drawn inside its cell (inside(): the ground between is open), `shared` a face another way's
    pieces stand on (one drawer a side). `through`, a dict, gets {face key: the far face's key} of each face dropped `open`: its way is walked
    through the far face's side, the house's, whose corridor is the way's window (FIX.833: side_frames.ways_doc() writes it under both)."""
    edges = table["edges"] if edges is None else edges
    frame_of = side_city.frames_of(table)
    city, rows, on = side_city.city_rooms(world), rows_of(table), ways_on(edges)
    split_ = {e["key"] for e in edges if apart(e, frame_of, rows, world, city, off)}
    out, laid = [], set()
    for e in edges:
        if e["key"] not in split_:
            out.append(shared(e, table.get("doors")))
            continue
        for k, f in zip(("a", "b"), faces(e)):
            if f in laid or any(o["key"] not in split_ and frames_face(o, f) for o in on.get(f, ()) if o is not e):
                if dropped is not None and f not in laid:
                    dropped.setdefault(face_key(*f), "shared")
                continue        # one drawer a side: another way's face is laid there (the pair's, or a split way's first), this one comes in through it
            if f[0] not in off and inside(world, table, frame_of, f[0], e["b" if k == "a" else "a"]):
                if dropped is not None:
                    dropped.setdefault(face_key(*f), "open")
                if through is not None:
                    through.setdefault(face_key(*f), face_key(*faces(e)[1 if k == "a" else 0]))
                continue        # FEAT.210: the room across is drawn inside this face's cell; its own side has the doorway, the ground between is open
            laid.add(f)
            out.append(one_face(e, k, table.get("doors"), landing=far_jump(e, world, rows, off)))
    return out


def land_off(rows):
    """The rooms of heights.json's `rows` side_compose.land_world() leaves off the land (spaces.off_land() but rooms up a tree): split()'s `off`
    for side_pieces, whose world holds every room, so it splits the ways side_compose split and lays no face alone the plan keys by the pair."""
    from bake import side_canopy
    from bake.spaces import off_land
    return off_land(rows) - side_canopy.aloft_rooms()


def faces_of(edges):
    """{face key: table key} of the one-face ways split() made."""
    return {e["key"]: e["edge"] for e in edges if e.get("across")}


def laid_apart(world, e):
    """Whether way `e` of a plate room is laid by a frame's or a storey's pass (side_frames.lay_storey(), world_storeys()): a face room in a local
    frame (world["frame_of"]) or off storey 0 (world["off"]). Any other plate room's way (a portal's face on the land, 9020 west; a way between
    two plate rooms, 12083 south) is laid here, a plain doorway as for any way: no pass would lay it else."""
    frame_of, off = world.get("frame_of") or {}, world.get("off") or ()
    return any(r and (frame_of.get(r, "") != "" or r in off) for r in (e.get("a"), e.get("b")))
