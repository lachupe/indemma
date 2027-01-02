"""The way records (FIX.795 step 1): the ONE reader of the way facts for the bake's Python stages and tools.

bake/ways/land_ways.py decides every end of every way up or down on the land and puts them into the piece store (way_end;
bake/shared/store.py) beside the ways through a side, which step 6e puts (bake/edge_land/side_way_pieces.py). The stages after it never rewrite a file: each writes its own per-room pieces into
the store, one kind one writer, and taken() lays them over the base in LAYERS' order:

  gates   bake/ways/gate_pieces.py   the planes stage: the rows a gem's ring gate draws (ring_gates());
  walls   bake/ways/wall_pieces.py   the side stage: each row's face walls, depths and seat (set_walls());
  shell   bake/ways/shell_pieces.py  the cave shell: its seated spots, plain windows and crossings (set_shell() and the two after it);
  seat    bake/ways/seat_pieces.py   release step 8s: the ground ends seated on the final land and every end's heights (put_heights()).

bake/ways/way_export.py writes the game's ways.json.gz (and its twin) from taken(), once, at the end; nothing else writes it.

An end's `at` is in its room's own frame, which the game draws stretched over the room's rectangle; its shape is drawn at the room's scale
about the spot (FIX.905). RoomFrame is the ONE reading of a spot or a shape in plan units, and its inverse.
"""
from __future__ import annotations

import collections
import gzip
import json
import math
import os

from bake.room_rules import model_doors
from bake.shared import grid, vec32 as v32, walk_opening
from bake.side_pieces.leaf_frame import FIELD_GATE_H, FRAME_POST_H, UNFRAMED_LEAVES
from bake.side_pieces.yard_kinds import YARD_KINDS

NAME = "ways.json.gz"
SCHEMA = 1


class WrongRecords(ValueError):
    pass


def path_in(world_dir):
    return os.path.join(world_dir, NAME)


def read(path):
    """The records file as a dict ({"schema", "ends"}); a ValueError where it is not one of SCHEMA."""
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    if not isinstance(doc, dict) or doc.get("schema") != SCHEMA or not isinstance(doc.get("ends"), dict):
        raise ValueError("%s: not a way records file of schema %d" % (path, SCHEMA))
    return doc


def game_ends(world_dir):
    """The records' ends as the game reads them (WayRecords: the file's binary twin, Godot's types), None where `world_dir` holds no records
    file (the way rules place the ways); a ValueError where it is not one of SCHEMA."""
    from bake.layout_py import world_surface
    path = path_in(world_dir)
    if not world_surface.pack_exists(path):
        return None
    doc = world_surface.pack_cached(path)
    if not isinstance(doc, dict) or int(doc.get("schema", 0)) != SCHEMA or not isinstance(doc.get("ends"), dict):
        raise ValueError("%s: not a way records file of schema %d" % (path, SCHEMA))
    return doc["ends"]


def plain(doc):
    """`doc` without the plan boxes older files carried (`footprint`, `opening`: the spot plus the offsets with no stretch, FIX.905): a
    reader lays the shape in plan through RoomFrame."""
    for room in doc["ends"].values():
        for end in room.values():
            end.pop("footprint", None)
            end.pop("opening", None)
    return doc


def sides(doc):
    """{edge key: row} of the "sides" section of `doc` (FIX.794: every way through a side, WaySides' rows() in bake/steps/bake_edges.gd, carried
    into ways.json.gz by bake/steps/bake_ways.gd); {} where it has none. The rows are read here, never decided: the windows the side stage keeps open (FIX.793 S3)."""
    section = doc.get("sides") if isinstance(doc, dict) else None
    return section.get("rows", {}) if isinstance(section, dict) else {}


def is_framed(row):
    """Whether side row `row` stands an object in its opening: a frame or a leaf."""
    return str((row.get("frame") or {}).get("kind") or "none") != "none" or str((row.get("leaf") or {}).get("kind") or "none") != "none"


def room_rows(doc):
    """{room: [row key]} of the side rows (sides()): every row under each room a face of it names, in the keys' order. Made once a table for
    the readers that ask a frame's rooms at a time (rows_of()): a scan of the whole table a frame was 600 scans of 41 000 rows."""
    out = collections.defaultdict(list)
    for key, row in sorted(sides(doc).items()):
        for room in sorted({str(face.get("room")) for face in (row.get("faces") or {}).values()}):
            out[room].append(key)
    return dict(out)


def rows_of(doc, rooms=None, index=None):
    """[(row key, row)] of the side rows (sides()) in the keys' order: all of them, or with `rooms` the ones with a face in a room of `rooms`
    (through `index`, room_rows(), where the caller holds it)."""
    rows = sides(doc)
    if rooms is None:
        return sorted(rows.items())
    index = room_rows(doc) if index is None else index
    return [(key, rows[key]) for key in sorted({key for room in rooms for key in index.get(str(room), ())})]


def side_rows(doc, rooms=None, index=None):
    """[(row key, [face], is_framed())] of the side rows (rows_of()), in the keys' order: each way through a side once, with the faces of the
    rooms it joins."""
    return [(key, [face for _name, face in sorted((row.get("faces") or {}).items())], is_framed(row)) for key, row in rows_of(doc, rooms, index)]


HEAD_SHAPES = ("square", "arch", "stepped")


def framed_windows(doc, rooms, index=None):
    """[(room, its side, window, far room)] of the faces in `rooms` of the side rows (sides()) that stand an object in their opening: a frame
    or a leaf (the side stage's window: {"at", "width", "height", "depth"} in the room's own frame). What the cave shell closes its rock
    round (bake/cave_shell/field.py necks()): the object fills the window, the rock the rest of the side. A door's square opening is marked
    `upright` in its window: the rock round it never leans in to a crown (field.throats()); any other whose opening has a named outline has it as
    its `head`, and the model of its frame as its `frame`. A moving slab stands `seated` before the one face it is hinged on, and in an opening with
    no head of its own under a square one."""
    members, out = {str(k) for k in rooms}, []
    for _key, row in rows_of(doc, members, index):
        if not is_framed(row):
            continue
        shape = (row.get("opening") or {}).get("shape")
        upright = row.get("kind") == "door" and shape == "square"
        frame, leaf = str((row.get("frame") or {}).get("file") or ""), row.get("leaf") or {}
        for name, face in (row.get("faces") or {}).items():
            window = face.get("window")
            if str(face.get("room")) in members and isinstance(window, dict) and window.get("width"):
                window = {**window, "upright": True} if upright else {**window, "head": shape} if shape in HEAD_SHAPES else window
                if frame and shape in HEAD_SHAPES:
                    window = {**window, "frame": frame}
                if leaf.get("kind") == "slab":
                    window = {**window, "seated": leaf.get("hinge") == name} if shape in HEAD_SHAPES else {**window, "head": "square"}
                out.append((str(face["room"]), str(face.get("dir", "")), window, str(face.get("far", ""))))
    return out


def framed_faces(doc, rooms, index=None):
    """[(row key, row, face name, face row)] of the framed faces of `rooms`, in row and face order."""
    members, out = {str(k) for k in rooms}, []
    for key, row in rows_of(doc, members, index):
        if not is_framed(row):
            continue
        for name, face in sorted((row.get("faces") or {}).items()):
            window = face.get("window")
            if str(face.get("room")) in members and isinstance(window, dict) and window.get("width") and window.get("height"):
                out.append((key, row, name, face))
    return out


def set_shell_supports(doc, supports):
    """The support of each side row the cave shell holds up: {row key: {post, beam, face}}; every other row has none."""
    for key, row in sides(doc).items():
        row.pop("support", None)
        held = supports.get(key)
        if held is None:
            continue
        if not held.get("post") or not held.get("beam") or held.get("face") not in row.get("faces", {}):
            raise ValueError("%s: support %r names no post, beam or face of its row" % (key, held))
        row["support"] = {"post": held["post"], "beam": held["beam"], "face": held["face"]}


def set_shell_slabs(doc, slabs):
    """What the game hangs the leaves of worked rooms by (bake/cave_shell/worked_slabs.py facts()). A moving slab's is its leaf's `seat`, and the
    opening the shell cut for it in the row; an arched leaf hangs at the face of its wall, `near` in its face's window, and turns one way (`fixed`), one
    cut to its opening by the outlines in `cut`. Every other row has none of them."""
    for key, row in sides(doc).items():
        leaf = row.get("leaf") or {}
        for word in ("seat", "fixed", "cut"):
            leaf.pop(word, None)
        held = slabs.get(key)
        if held is None:
            continue
        if held["face"] != leaf.get("hinge") or held["face"] not in row.get("faces", {}) or (leaf.get("kind") == "slab") != ("rim" in held):
            raise ValueError("%s: a seat on face %s, which no such leaf hangs on" % (key, held["face"]))
        if "rim" not in held:
            leaf["fixed"] = True
            if "cut" in held:
                leaf["cut"] = held["cut"]
            row["faces"][held["face"]]["window"]["near"] = held["near"]
            continue
        leaf["seat"] = {word: value for word, value in held.items() if word not in ("width", "height")}
        size = {"width": held["width"], "height": held["height"]}
        for one in [face.get("window") for face in row["faces"].values()] + [row.get("opening"), leaf.get("opening")]:
            if isinstance(one, dict):
                one.update(size)
        leaf["size"] = [held["width"], held["height"]]


def plain_windows(doc, rooms, index=None):
    """[(row key, face, room, its side, window, far room)] of the faces in `rooms` of the side rows (sides()) that stand nothing in their
    opening (no frame, no leaf): where the cave shell's own hollow is the opening, its width the shell's (set_shell_windows())."""
    members, out = {str(k) for k in rooms}, []
    for key, row in rows_of(doc, members, index):
        if is_framed(row):
            continue
        for name, face in sorted((row.get("faces") or {}).items()):
            window = face.get("window")
            if str(face.get("room")) in members and isinstance(window, dict):
                out.append((key, name, str(face["room"]), str(face.get("dir", "")), window, str(face.get("far", ""))))
    return out


def set_shell_windows(doc, widths):
    rows = sides(doc)
    written = 0
    for (key, name), width in sorted(widths.items()):
        row = rows.get(key) or {}
        face = (row.get("faces") or {}).get(name)
        if face is None:
            continue
        walk_opening.require_width(row, float(width))
        face.setdefault("window", {})["width"] = round(float(width), 2)
        written += 1
    return written


def set_shell_crossings(doc, crossings):
    """Where the cave shell's ways cross their sides written into the side rows: {(room, dir): (east, north)} in the room's own frame
    (bake/cave_shell/rooms.py set_crossings(): one crossing a way), each face's window moved along its side onto it, so that what stands
    in the window stands in the shell's opening. The number of windows moved."""
    moved = 0
    for _key, faces, _framed in side_rows(doc):
        for face in faces:
            at = crossings.get((str(face.get("room")), str(face.get("dir", ""))))
            window = face.get("window")
            if at is None or not isinstance(window, dict) or not window.get("at"):
                continue
            along = 1 if face["dir"] in ("east", "west") else 0
            if abs(float(window["at"][along]) - float(at[along])) > 0.005:
                window["at"] = [round(float(at[i]), 3) if i == along else window["at"][i] for i in (0, 1)]
                moved += 1
    return moved


def window_of(row, room):
    """The window of side row `row` on the face of `room` ({"at": [east, north], "width", "height", "depth"} in that room's own frame), None
    where `room` has no face of it."""
    for face in (row.get("faces") or {}).values():
        if str(face.get("room")) == str(room):
            return face.get("window")
    return None


def read_sides(path):
    """The "sides" rows of a file that holds them: edges.json.gz (the edge step decides them, WaySides' rows()) or ways.json.gz (bake_ways.gd
    carries them for the game)."""
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    if not isinstance(doc, dict) or doc.get("schema") != SCHEMA or not isinstance(doc.get("sides"), dict):
        raise ValueError("%s: no sides section of schema %d" % (path, SCHEMA))
    return sides(doc)


def ends(doc):
    """[(room, direction, end)] of every end, in the rooms' order."""
    return [(k, d, e) for k, room in sorted(doc["ends"].items()) for d, e in sorted(room.items())]


def anchor_of(end):
    """{"at": (east, north), "size", "facing", "way", and its shape's offsets} of an end."""
    return {"at": (float(end["at"][0]), float(end["at"][1])), "size": (float(end["size"][0]), float(end["size"][1])),
            "facing": float(end["facing"]), "way": end.get("way", ""), "footprint_off": end.get("footprint_off"),
            "opening_off": end.get("opening_off"), "arrow_off": end.get("arrow_off")}


class RoomFrame:
    """A room's own frame as the game draws it, in plan units (FIX.905): the frame a way record's `at` is in.

    The game stands a way's well at its spot in the room's frame, which MapRoomView draws stretched over the room's rectangle
    (RectIndex.size_basis(): its width and depth in cells, `dims`; the Ground's turn back of a mild miniature cancels the relief), and turns
    the way's pieces back about that spot to their own shape at the room's scale (LocalSpaceRoot.unstretch_by(), RectIndex.shape_back():
    MapLayout.scale_of(), `scale`). So a spot is `centre + dims * at` in plan, and a shape's offset `scale * off`, whatever the way's facing.
    (A mild miniature's relief applies only to a room of the WORLD frame, which no shell bakes: FrameGeometry.of().)"""

    __slots__ = ("centre", "dims", "scale")

    def __init__(self, centre, dims=(1.0, 1.0), scale=1.0):
        self.centre = (float(centre[0]), float(centre[1]))
        self.dims = (float(dims[0]), float(dims[1]))
        self.scale = float(scale)

    @classmethod
    def of(cls, laid, rid):
        """The frame of room `rid` as the layout `laid` lays it: its centre in plan units, its width and depth in cells, its scale."""
        centre = laid.centre_of(rid)
        return cls((centre[0] * grid.CELL_UNITS, centre[1] * grid.CELL_UNITS), laid.dims_of(rid), laid.scale_of(rid))

    def in_plan(self, at):
        """The plan point (east, north) of `at` [east, north] in the room's frame."""
        return (self.centre[0] + float(at[0]) * self.dims[0], self.centre[1] + float(at[1]) * self.dims[1])

    def from_plan(self, point):
        """The inverse of in_plan(): plan point (east, north) as [east, north] in the room's frame."""
        return ((float(point[0]) - self.centre[0]) / self.dims[0], (float(point[1]) - self.centre[1]) / self.dims[1])

    def shape(self, length):
        """A length of a way's own shape (an offset, a half size) in plan units."""
        return float(length) * self.scale

    def to_shape(self, at):
        """`at` [east, north] in the room's frame as a point of the way's own shape space: plan units about the room's centre over the scale,
        the space a way's offsets, size and wall reach are in (stretch and scale undone by one factor each axis)."""
        return (float(at[0]) * self.dims[0] / self.scale, float(at[1]) * self.dims[1] / self.scale)

    def from_shape(self, point):
        """The inverse of to_shape(): a point of the way's shape space as [east, north] in the room's frame."""
        return (float(point[0]) * self.scale / self.dims[0], float(point[1]) * self.scale / self.dims[1])

    def along(self, axis, length):
        """A length of the room's frame along `axis` (0 east, 1 north) in the way's shape space."""
        return float(length) * self.dims[axis] / self.scale

    def normal(self, normal):
        """A direction normal to a face in the room's frame (a support's `normal`) as a unit direction in plan: a normal is carried by the
        inverse stretch. (0, 0) stays (0, 0)."""
        nx, ny = float(normal[0]) / self.dims[0], float(normal[1]) / self.dims[1]
        n = math.hypot(nx, ny)
        return (nx / n, ny / n) if n > 0.0 else (0.0, 0.0)


def placed(anchor, key, frame, grow=0.0):
    """The plan rectangle (x0, y0, x1, y1) of the way's `key` offsets ("footprint_off", "opening_off") at its spot, in `frame` (RoomFrame,
    its room's), grown by `grow` plan units; None where the end has none (a way over the ground, an arrow alone)."""
    off = anchor.get(key)
    if not off:
        return None
    x, y = frame.in_plan(anchor["at"])
    return (x + frame.shape(off[0]) - grow, y + frame.shape(off[1]) - grow, x + frame.shape(off[2]) + grow, y + frame.shape(off[3]) + grow)


def piece_box(direction, anchor, frame):
    """The way's footprint (RoomLayout.stairwell_rect()) at its spot, in plan units (`frame` its room's RoomFrame)."""
    return placed(anchor, "footprint_off", frame)


def hole_box(anchor, frame, grow=0.0):
    """A way's opening (a way down's RoomLayout.hole_rect(), a way up's in the ceiling) at its spot, in plan units, grown by `grow`."""
    return placed(anchor, "opening_off", frame, grow)


def stand_box(record, direction, dims, scale):
    """WayRecords.stand_box(): the way's stand (a way down's opening, a way up's footprint) in its room's block, from its spot on the
    room's `dims` and its shape at `scale`, in Godot's float32; None where the record has no shape."""
    off = record.get("opening_off" if direction == "down" else "footprint_off", [])
    if len(off) < 4:
        return None
    at = record["at"]
    spot = v32.v2(float(at[0]) * dims[0], float(at[1]) * dims[1])
    position = v32.add(spot, v32.mul(v32.v2(float(off[0]), float(off[1])), scale))
    size = v32.mul(v32.v2(float(off[2]) - float(off[0]), float(off[3]) - float(off[1])), scale)
    return position + size


def set_arrow(anchor, frame, point):
    """The way's arrow (its mouth) set on plan point `point` (east, north), its spot kept: the record's `arrow_off` from the spot, in the
    way's shape units (RoomFrame.to_shape()), what arrow_spot() and the game read as its mouth (WayRecords.decode(), RoomWays.mouth())."""
    local, at = frame.from_plan(point), anchor["at"]
    off = frame.to_shape((local[0] - float(at[0]), local[1] - float(at[1])))
    anchor["arrow_off"] = (round(off[0], 2), round(off[1], 2))


def arrow_of(anchor):
    """{"arrow_off": ...} of a way whose arrow the shell set (set_arrow()), for set_shell(); {} for one that keeps the rules' own."""
    return {"arrow_off": anchor["arrow_off"]} if anchor.get("arrow_off") is not None else {}


def print_off(anchor, frame):
    """The way's footprint (x0, y0, x1, y1) about its spot, in plan units (its own shape, `frame`.shape()); all 0 where the end has none."""
    return tuple(frame.shape(float(v)) for v in anchor.get("footprint_off") or (0.0, 0.0, 0.0, 0.0))


def arrow_spot(anchor, frame):
    """The plan point (east, north) of the way's arrow (its mouth, WayBuilder) at its spot; the spot itself where the end has none."""
    off = anchor.get("arrow_off") or (0.0, 0.0)
    x, y = frame.in_plan(anchor["at"])
    return (x + frame.shape(off[0]), y + frame.shape(off[1]))


GEM_DRAWER = "model:gem:"
GEM_BY = "bake/sockets/socket_bed.py gates_of(), leaves_of() and part_leaves(): the gem's palisade ring, model or part hangs its own leaf on this way (GemStand)"


def sockets_of(surface):
    """The socket rows of surface.json's document `surface` (bake/sockets/socket_bed.py; the world bake writes its `sockets` always)."""
    return list(surface["sockets"]["list"])


def gem_doors(socket):
    """(room, direction) of every exit whose door the gem of `socket` hangs itself: a palisade ring's gates (direction "": every way of the
    room into the space) and, on a laid and drawn gem, its model's own leaves."""
    enclosure = socket.get("enclosure") if isinstance(socket, dict) else None
    if not isinstance(socket, dict) or not socket.get("space"):
        return
    if isinstance(enclosure, dict) and enclosure.get("kind") == "palisade":
        for gate in enclosure.get("gates") or ():
            yield str(gate.get("room", "")), ""
    if socket.get("laid") and socket.get("drawn"):
        for leaf in socket.get("leaves") or ():
            yield str(leaf.get("room", "")), str(leaf.get("direction", ""))


def gated_rows(doc, sockets):
    """{row key: the gem's space} of the carried rows a gem draws itself (FIX.794, gem_doors()): the rows that say "way_object" and join such
    an exit to a room of the gem's space, each to the first gem that claims it."""
    rows = sides(doc)
    out = {}
    for socket in sockets:
        for outside, direction in gem_doors(socket):
            space = str(socket["space"])
            for key, row in rows.items():
                faces = list((row.get("faces") or {}).values())
                if key in out or row.get("drawer") != "way_object" \
                        or not any(str(f.get("room")) == outside and (not direction or str(f.get("dir")) == direction) for f in faces) \
                        or not any(f.get("frame") == space for f in faces):
                    continue
                out[key] = space
    return out


def lay_gates(doc, spaces):
    """gated_rows()'s answer written into the carried rows: `drawer` "model:gem:<space>" and `by.drawer`; nothing else of a row changes
    (tests/test_way_sides_carried.py). The number of rows changed."""
    rows = sides(doc)
    changed = 0
    for key, space in sorted(spaces.items()):
        row = rows.get(key)
        if row is None:
            continue
        row["drawer"] = GEM_DRAWER + space
        row.setdefault("by", {})["drawer"] = GEM_BY
        changed += 1
    return changed


def ring_gates(doc, sockets):
    """lay_gates() of gated_rows(): the rows a gem's ring gate draws, written. The number of rows changed."""
    return lay_gates(doc, gated_rows(doc, sockets))


WALLS = ("kit", "land", "none")
DEPTHS = {"worked": 0.6, "natural": 1.2}
HINGES = ("a", "b")
CUT_SHAPES = ("square", "open")
HUNG_CUT_SHAPE = "arch"
COVERS = {"shell": (), "leaf": ("word",), "kit": ("family", "kit", "reach"), "course": ("kind", "mesh", "piece", "colour", "stones"),
          "ring": ("path", "scale", "width", "height", "foot", "span", "turned", "shade")}
MODEL_LEAF_BY = "bake/room_rules/model_doors.py: the model's own leaf on the face the way meets (data/model_doors.json, FIX.934); HouseDoor hangs it"
YARD_COURSES = YARD_KINDS
YARD_BOARDS = ("plank", "kit", "pair", "timber_gate", "slab", "field_gate")
MADE_LEAVES = YARD_BOARDS + ("iron_gate", "portcullis", "palisade_gate", "furniture")
YARD_GATE_W = 1.2
HOUSE_FRAME = "house"
YARD_GATE_SHAPE = CUT_SHAPES[1]
YARD_GATE_BY = "a built board in a yard's low course: its field gate (way_records.yard_gate(), MAPEDIT.1385)"
SEAT_LINE, SEAT_OPEN, SEAT_FRONT, SEAT_BEHIND = "line", "open", "front", "behind"
FREE_FRAME = "posts"
FREE_FRAME_BY = "no course stands either side of the leaf's window on any face: a free-standing frame of posts and a lintel (way_records.free_frame(), ADR 0297)"
OWN_STANDING = UNFRAMED_LEAVES + ("thicket", "branches", "burrow")
WALLS_BY = "bake/side_pieces/side_pieces.py:face_walls"


def wall_ok(wall):
    """Whether `wall` is one of face.wall's answers: "kit" | "course:<kind>" | "model:<space>" | "land" | "none"."""
    wall = str(wall)
    return wall in WALLS or (wall.startswith(("course:", "model:")) and len(wall.split(":", 1)[1]) > 0)


def bay_ok(bay):
    return bay is None or (isinstance(bay, dict) and bay.get("of") == "kit" and cover_ok(bay, "kit") and bay.get("width", 0.0) > 0.0 and bay.get("height", 0.0) > 0.0)


def cover_ok(cover, wall):
    if cover is None:
        return True
    if not (isinstance(cover, dict) and cover.get("of") in COVERS and all(field in cover for field in COVERS[cover["of"]])):
        return False
    reach = cover.get("reach", [0.0, 0.0])
    if not (isinstance(reach, list) and len(reach) == 2 and all(isinstance(x, (int, float)) and x >= 0.0 for x in reach)):
        return False
    if cover["of"] == "ring" and not (all(cover[field] > 0.0 for field in ("scale", "width", "height")) and cover.get("stretch", 1.0) > 0.0 and isinstance(cover.get("rise", 0.0), (int, float)) and cover["span"][0] < cover["span"][1]
                                      and bay_ok(cover.get("bay"))):
        return False
    if "behind" in cover:
        run = cover["behind"]
        if not (cover["of"] == "course" and isinstance(run, dict) and run.get("of") == "ring" and cover_ok(run, wall)):
            return False
    return {"kit": wall == "kit", "course": wall == "course:%s" % cover.get("kind")}.get(cover["of"], True)


def depth_of(wall, family=""):
    """A window's depth in the face's wall `wall`: none 0; a course by its family (`family`, the face's wear: worked or natural), worked where it
    names none; the land's natural; a model's doorway worked (its frame is the model's). A kit wall's is measured where it is laid
    (side_pieces.kit_across())."""
    if wall == "none":
        return 0.0
    if wall == "land":
        return DEPTHS["natural"]
    return DEPTHS.get(family, DEPTHS["worked"])


def face_yard(face):
    wall = str(face.get("wall", ""))
    kind = wall.split(":", 1)[1] if wall.startswith("course:") else ""
    return kind if kind in YARD_COURSES else ""


def gate_height(faces, f, size):
    tops = [float(face["course_top"]) for face in ([faces[f]] if faces[f].get("course_top") else faces.values()) if face.get("course_top")]
    return min(tops) if tops else min(float(size[1]), FIELD_GATE_H)


def yard_of(faces):
    kinds = sorted({face_yard(face) for face in faces.values()})
    return kinds[0] if kinds and all(kind in YARD_COURSES for kind in kinds) else ""


def yard_gate(row, leaf, hinge=None):
    size = leaf.get("size") or [YARD_GATE_W, FIELD_GATE_H]
    faces = row.get("faces") or {}
    width, talls = float(size[0]), {f: gate_height(faces, f, size) for f in faces}
    tall = talls.get(hinge, min(talls.values()))
    leaf.update(kind="field_gate", material="timber", size=[width, tall])
    leaf.pop("per_face", None)
    if len(set(talls.values())) > 1:
        leaf["per_face"] = {f: {"kind": "field_gate", "material": "timber", "size": [width, high]} for f, high in talls.items()}
    leaf.pop("plain", None)
    for cut in (leaf.get("opening"), row.get("opening")):
        if isinstance(cut, dict) and cut:
            cut.update(height=tall, shape=YARD_GATE_SHAPE)
    for f, face in faces.items():
        face.setdefault("window", {})["height"] = talls[f]
    said = str(row.get("by", {}).get("leaf", ""))
    if YARD_GATE_BY not in said:
        row.setdefault("by", {})["leaf"] = said + "; " + YARD_GATE_BY


def drawn_by_house(row, faces, f):
    return str(row.get("drawer", "")).startswith("model:") and any(str(face.get("wall", "")) == "kit" for other, face in faces.items() if other != f)


def house_door(frame, leaf):
    return isinstance(frame, dict) and frame.get("piece") == HOUSE_FRAME and leaf.get("kind") in YARD_BOARDS and leaf.get("kind") != "field_gate"


def yard_face_gates(row, faces, leaf):
    if leaf.get("kind", "none") not in YARD_BOARDS:
        return
    size = leaf.get("size") or [YARD_GATE_W, FIELD_GATE_H]
    width = float(size[0])
    changed = False
    for f, face in faces.items():
        course = face_yard(face)
        if not course or drawn_by_house(row, faces, f):
            continue
        tall = gate_height(faces, f, size)
        face.setdefault("window", {})["height"] = tall
        leaf.setdefault("per_face", {})[f] = {"kind": "field_gate", "material": "timber", "size": [width, tall]}
        changed = True
    if changed:
        for other in faces:
            leaf["per_face"].setdefault(other, {})
        said = str(row.get("by", {}).get("leaf", ""))
        if YARD_GATE_BY not in said:
            row.setdefault("by", {})["leaf"] = said + "; " + YARD_GATE_BY


def hangs(row):
    measured = [face["flanks"] for face in (row.get("faces") or {}).values() if face.get("flanks") is not None]
    return not measured or any(min(pair) > 0.0 for pair in measured)


def free_frame(row, leaf, own_frame):
    if own_frame and isinstance(row.get("frame"), dict):
        row["frame"]["laid"] = True
    if own_frame or hangs(row) or leaf.get("kind") in OWN_STANDING or str((row.get("frame") or {}).get("kind", "none")) == "gate_towers":
        return
    row["frame"] = {"kind": FREE_FRAME, "file": "", "piece": "", "size": [float(v) for v in (leaf.get("size") or [YARD_GATE_W, FRAME_POST_H])[:2]]}
    row.setdefault("by", {})["frame"] = FREE_FRAME_BY


def hung_ok(hung, faces):
    def triple(value):
        return isinstance(value, list) and len(value) == 3 and all(isinstance(v, (int, float)) and math.isfinite(v) for v in value)
    return str(hung.get("path", "")).startswith("res://") and triple(hung.get("size")) and min(hung["size"]) > 0.0 and triple(hung.get("offset")) \
        and isinstance(hung.get("shade"), int) and bool(hung.get("leaves")) \
        and all(triple(leaf.get(part)) for leaf in hung["leaves"] for part in ("hinge", "axis", "stretch")) \
        and set(hung.get("stands") or {}) == {f for f, face in faces.items() if not face.get("leafless")} \
        and all(math.isfinite(stand["out"]) and math.isfinite(stand["foot"]) and isinstance(stand["turned"], bool) for stand in hung["stands"].values())


def line_gate(row, f):
    faces, leaf = row["faces"], row["leaf"]
    look = dict(leaf, **(leaf.get("per_face") or {}).get(f, {}))
    if look.get("kind") == "field_gate":
        return
    size = look.get("size") or [YARD_GATE_W, FIELD_GATE_H]
    width, tall = float(size[0]), gate_height(faces, f, size)
    per_face = leaf.setdefault("per_face", {})
    per_face[f] = {"kind": "field_gate", "material": "timber", "size": [width, tall],
                   "opening": dict(look.get("opening") or {}, width=width, height=tall, shape=YARD_GATE_SHAPE)}
    for other in faces:
        per_face.setdefault(other, {})
    faces[f].setdefault("window", {})["height"] = tall
    said = str(row.get("by", {}).get("leaf", ""))
    if not said.endswith(YARD_GATE_BY):
        row.setdefault("by", {})["leaf"] = said + "; " + YARD_GATE_BY


def hang_nothing_behind(rows, answers, seen):
    for key, ans in sorted(answers.items()):
        for f, (other, g) in sorted((ans.get("back") or {}).items()):
            row, behind = rows.get(key), rows.get(other)
            if row is None or behind is None or other not in seen or (row["faces"].get(f) or {}).get("seat") != SEAT_LINE:
                continue
            face, leaf = behind["faces"][g], behind.get("leaf") or {}
            if face.get("seat") in (SEAT_LINE, SEAT_OPEN, SEAT_FRONT) or face.get("secret") or face.get("leafless") or leaf.get("hung") or leaf.get("kind", "none") in ("none", ""):
                continue
            face.update(seat=SEAT_BEHIND, leafless=True)
            row["faces"][f]["follows"] = {k: face[k] for k in ("room", "dir", "stands") if k in face}


def seat_faces(row, ans):
    faces, leaf, drawer = row.get("faces") or {}, row.get("leaf"), str(row.get("drawer", "way_object"))
    for face in faces.values():
        face.pop("follows", None)
        if face.pop("seat", None) == SEAT_BEHIND:
            face.pop("leafless", None)
    if not drawer.startswith("model:") or drawer.startswith("model:gem:") or ans.get("hung") or not isinstance(leaf, dict) \
            or leaf.get("kind", "none") in ("none", "") or "closed" not in (row.get("states") or ()) \
            or len({face.get("frame") for face in faces.values()}) < 2 or any(face.get("secret") for face in faces.values()):
        return
    line = bool(ans.get("asks_gate")) and any(face_yard(face) for face in faces.values())
    own = ans.get("own_door") or {}
    for f, face in faces.items():
        if f in own and face.get("frame") != drawer[len("model:"):] and not face.get("leafless") and not face.get("falls") and not face.get("unseen"):
            if line or own[f] is None:
                face["seat"] = SEAT_LINE
                if line or face_yard(face):
                    line_gate(row, f)
            else:
                face["seat"] = SEAT_OPEN if own[f] else SEAT_FRONT


def take_gate(row, gate):
    """Writes the built room's own gate (rock_sides.gate_of()) on way row `row`: its frame, opening, windows and leaf."""
    cut = gate["opening"]
    row["frame"] = {"kind": "kit_gate", "file": gate["file"], "piece": gate["piece"]}
    row["opening"] = dict(cut)
    for face in (row.get("faces") or {}).values():
        face.setdefault("window", {}).update(width=float(cut["width"]), height=float(cut["height"]))
    leaf = row.get("leaf")
    if not isinstance(leaf, dict) or leaf.get("kind", "none") == "none":
        return
    leaf.pop("square", None)
    leaf.update(size=[float(cut["width"]), float(cut["height"])], opening=dict(cut), **({"material": gate["material"]} if gate.get("material") else {}))
    if gate.get("model") and leaf["kind"] == "kit":
        leaf.pop("plain", None)
        leaf["per_face"] = {f: {"model": dict(gate["model"])} for f in leaf.get("per_face") or row["faces"]}


def set_walls(doc, answers):
    """FIX.907 (Fable, 2026-12-04; fact face.wall, owner bake/side_pieces/side_pieces.py:face_walls()): the ONE writer of what stands on a way's faces in the
    carried rows. `answers` {row key: {"faces": {"a"|"b": {"wall", "depth", "cover"}}, "hinge": "a" | "b" | None, "shell": bool}} as face_walls() gave them; for every
    row it names, each face's `wall`, `cover` (the unfound secret's look, of the face's own wall: fact face.cover), `window.depth`, in a kit wall `window.near` (how far into the room a leaf shut in it stands) and, for a row with a leaf, `leaf.hinge` are written over the edge step's guesses;
    on an outer face of a model's door `seat` (fact face.seat, seat_faces(); "line" too where no model stands at the way), and `seat` "behind" with `leafless` on the face of another way standing against a gate in the line, and on that gate's own face `follows` {room, dir} of the face behind it, so the gate opens with either way (hang_nothing_behind()); a "model:" face's `model` {file, face} (FIX.934), and where the answer says the model's own leaf is the way's door (bake/room_rules/model_doors.py,
    the table tools/model_doors.py measured) a leaf row WayObject drew gets that face's wall as its `drawer` (MODEL_LEAF_BY). Where the answer says the cave shell takes the edge (fact side.shell_take) the leaf's `square` candidate of the edge step (way_sides.square_leaf()) is
    the row's opening, leaf model and size; no row keeps the candidate. Where the built room's own gate stands in the rock (`gate`, rock_sides.gate_of()) the row has it (take_gate()). Nothing else of a row changes (tests/test_way_sides_carried.py). No leaf thickness is written: the leaf keeps its own. A ValueError on an
    answer outside the row shape (wall_ok(), a depth under 0, a hinge not a face of the row). The number of rows changed."""
    rows = sides(doc)
    squares = {key: row["leaf"].pop("square") for key, row in rows.items() if isinstance(row.get("leaf"), dict) and "square" in row["leaf"]}
    changed = len(set(squares) - set(answers))
    seen = {}
    for key, ans in sorted(answers.items()):
        row = rows.get(key)
        if row is None:
            continue
        faces = row.get("faces") or {}
        before = json.dumps(row, sort_keys=True)
        if ans.get("gate"):
            take_gate(row, ans["gate"])
        square = squares.get(key)
        taken = square is not None and bool(ans.get("shell")) and not ans.get("hung")
        own = ""
        conceals = any(face.get("secret") and face.get("covered") for face in faces.values())
        for f, got in (ans.get("faces") or {}).items():
            face = faces.get(f)
            if face is None:
                continue
            wall, depth = str(got["wall"]), float(got["depth"])
            if not wall_ok(wall) or depth < 0.0:
                raise ValueError("%s face %s: wall %r depth %r is not face.wall's shape" % (key, f, wall, depth))
            cover = got.get("cover")
            shut = not face.get("unseen") and (face.get("covered", cover) or (isinstance(cover, dict) and cover.get("of") == "ring" and conceals))
            if not cover_ok(cover, wall) or bool(cover) != bool(shut):
                raise ValueError("%s face %s: cover %r is not face.cover's shape" % (key, f, cover))
            face["wall"] = wall
            face["cover"] = dict(cover) if cover else None
            if got.get("frame") is not None:
                face["frame"] = str(got["frame"])
            window = face.setdefault("window", {})
            window["depth"] = round(depth, 3)
            window.pop("near", None)
            if got.get("near") is not None:
                window["near"] = round(float(got["near"]), 3)
            if got.get("flanks") is not None:
                face["flanks"] = [round(float(v), 2) for v in got["flanks"]]
            face.pop("course_top", None)
            if got.get("course_top"):
                face["course_top"] = round(float(got["course_top"]), 2)
            model = got.get("model")
            if model:
                if not wall.startswith("model:") or not model.get("file"):
                    raise ValueError("%s face %s: model %r on wall %r is not model.face_leaf's shape" % (key, f, model, wall))
                face["model"] = {"file": str(model["file"]), "face": str(model.get("face", ""))}
                if model.get("leaf"):
                    own = own or wall
        hinge = ans.get("hinge")
        leaf = row.get("leaf")
        if own and isinstance(leaf, dict) and leaf.get("kind", "none") != "none" and row.get("drawer", "way_object") == "way_object":
            row["drawer"] = own
            row.setdefault("by", {})["drawer"] = MODEL_LEAF_BY
        house = isinstance(leaf, dict) and bool(yard_of(faces)) and house_door(ans.get("frame") or row.get("frame"), leaf)
        cut = next((c for face in faces.values() if face.get("model") and (c := model_doors.standing_opening(face["model"]))), None) \
            or (None if house else ans.get("opening"))
        if taken:
            cut = square["opening"]
            leaf.pop("plain", None)
            leaf["per_face"] = {f: {"model": dict(square["model"])} for f in leaf["per_face"]}
            row.setdefault("by", {})["leaf_model"] = square["by"]
        if cut:
            if cut.get("shape") == HUNG_CUT_SHAPE and not ans.get("hung"):
                cut = dict(cut, shape=CUT_SHAPES[1])
            shapes = CUT_SHAPES + (HUNG_CUT_SHAPE,) if ans.get("hung") else CUT_SHAPES
            if not (float(cut["width"]) > 0.0 and float(cut["height"]) > 0.0 and cut.get("shape") in shapes):
                raise ValueError("%s: opening %r is not way.side_opening's shape" % (key, cut))
            row["opening"] = dict(cut)
            for face in (faces[f] for f in faces if not ans.get("hung") or f in ans["hung"]["stands"]):
                face.setdefault("window", {}).update(width=float(cut["width"]), height=float(cut["height"]))
            if isinstance(leaf, dict) and leaf.get("kind", "none") != "none":
                leaf["size"] = [float(cut["width"]), float(cut["height"])]
                leaf["opening"] = dict(cut)
        if isinstance(leaf, dict) and not house and yard_of(faces) and leaf.get("kind", "none") in YARD_BOARDS:
            yard_gate(row, leaf, ans.get("hinge"))
        elif isinstance(leaf, dict) and not house:
            yard_face_gates(row, faces, leaf)
        if isinstance(leaf, dict) and leaf.get("kind", "none") not in ("none", "") and row.get("drawer", "way_object") == "way_object":
            free_frame(row, leaf, bool(ans.get("framed")))
        frame = ans.get("frame")
        if isinstance(frame, dict):
            row["frame"] = {"kind": str(frame.get("kind", "none")), "file": str(frame.get("file", "")), "piece": str(frame.get("piece", ""))}
        if hinge is not None and isinstance(leaf, dict) and leaf.get("kind", "none") != "none":
            if hinge not in HINGES or hinge not in faces:
                raise ValueError("%s: hinge %r is no face of the row" % (key, hinge))
            leaf["hinge"] = hinge
        if isinstance(leaf, dict):
            leaf.pop("hung", None)
            if ans.get("hung"):
                if not hung_ok(ans["hung"], faces):
                    raise ValueError("%s: hung %r is not leaf.hung's shape" % (key, ans["hung"]))
                leaf["hung"] = ans["hung"]
        seat_faces(row, ans)
        seen[key] = (before, square is not None)
    hang_nothing_behind(rows, answers, seen)
    return changed + sum(fresh or json.dumps(rows[key], sort_keys=True) != before for key, (before, fresh) in seen.items())


def walled(doc, answers):
    """set_walls() of the side stage's `answers` on `doc`, its rows marked as walled by the side stage. The number of rows changed."""
    n = set_walls(doc, answers)
    if isinstance(doc.get("sides"), dict):
        doc["sides"]["walls_by"] = WALLS_BY
    return n


class NoWayBake(LookupError):
    """The store holds no run of the way bake (bake/ways/land_ways.py): every later layer reads its records, so none may go on without them."""


def base(tx):
    from bake.ways import way_pieces
    doc = way_pieces.doc(tx, SCHEMA)
    if doc is None:
        raise NoWayBake("way records: the way bake (step %s) has not run in this store" % way_pieces.BY)
    return doc


def layers():
    from bake.ways import gate_pieces, seat_pieces, shell_pieces, wall_pieces
    return (("gates", gate_pieces.lay), ("walls", wall_pieces.lay), ("shell", shell_pieces.lay), ("seat", seat_pieces.lay))


def taken(store, through=None):
    tx = store.reader()
    doc = base(tx)
    for name, lay in layers():
        lay(doc, tx)
        if name == through:
            break
    return doc


def shell_input(store_path):
    """The records through the walls of the store at `store_path` (the cave shell's input); None where no store is named (a bake with no
    ways: the quick tiers)."""
    if store_path is None:
        return None
    from bake.shared.store import Store
    store = Store(store_path, create=False)
    try:
        return taken(store, "walls")
    finally:
        store.close()


def put_kind(tx, kind, pieces, by):
    for key, value in sorted(pieces.items()):
        tx.put(kind, key, value, by)
    for key in tx.keys(kind):
        if key not in pieces:
            tx.remove(kind, key, by)
    return dict(tx.puts)


def report(doc, say=print):
    fits = [e.get("plate_fit") for _k, _d, e in ends(doc) if e.get("fit_plate")]
    small = sum(1 for _k, _d, e in ends(doc) if e.get("small_kind"))
    say("way records: %d ends; %d ways down on a plate (the rules' spot kept %d, moved onto the plate %d, no spot holds the opening %d; "
        "the small kind taken where the plate held only its opening %d)" % (
            len(ends(doc)), len(fits), fits.count("kept"), fits.count("moved"), fits.count("nowhere"), small))
    for k, d, e in ends(doc):
        if e.get("plate_fit") == "nowhere":
            say("way records: no spot of its plate holds %s's way %s (%s, %s): tests/way_plate_ratchet.json, FIX.731" % (
                k, d, e.get("room_name", ""), e.get("way", "")))
    return len(ends(doc))


class Packed(list):
    pass


class Strings(list):
    pass


def native(value):
    """A value of Godot's JSON.from_native() (WayRecords.encode()'s `place`) as plain Python: Vector3 a tuple, PackedVector3Array a list of
    tuples, an Array[String] a Strings list, a Dictionary a dict, "s:"/"f:"/"i:" strings their values."""
    if isinstance(value, dict) and "type" in value and "args" in value:
        kind, args = value["type"], value["args"]
        if kind in ("Vector2", "Vector3"):
            return tuple(float(native(a)) for a in args)
        if kind in ("PackedVector3Array", "PackedVector2Array"):
            step = 3 if kind == "PackedVector3Array" else 2
            flat = [float(native(a)) for a in args]
            return Packed(tuple(flat[i:i + step]) for i in range(0, len(flat), step))
        if kind == "Dictionary":
            return {native(args[i]): native(args[i + 1]) for i in range(0, len(args) - 1, 2)}
        if kind == "Array" and value.get("elem_type") == "String":
            return Strings(native(a) for a in args)
        return [native(a) for a in args]
    if isinstance(value, list):
        return [native(a) for a in value]
    if isinstance(value, str) and value[:2] in ("s:", "f:", "i:"):
        return value[2:] if value[0] == "s" else (float(value[2:]) if value[0] == "f" else int(value[2:]))
    return value


def ground_way(end):
    """The way over the ground an end records (GroundWays.plan()'s dict: piece, chosen_by, profile, stages, course, lo, hi), or None."""
    if not end.get("ground"):
        return None
    place = native(end.get("place") or {})
    return place.get("ground_way") if isinstance(place, dict) else None


HEIGHT_FIELDS = ("floor_rise", "reach", "foot_by", "reach_by")


def lay_seats(doc, seated):
    for k, room in sorted(seated.items()):
        for d, end in sorted(room.items()):
            doc["ends"][k][d] = end


def ground_ends(ends_of):
    return {(k, d) for k, room in ends_of.items() for d, e in room.items() if e.get("ground")}


def put_heights(doc, heights):
    """Every drawn end's height between its two floors as tools/found_gd/ways/way_heights.gd gave it on the final land: its fields replaced."""
    for k, room in heights.items():
        for d, row in room.items():
            end = doc["ends"].get(k, {}).get(d)
            if end is None:
                raise ValueError("way records: a height for %s %s, which has no end" % (k, d))
            for field in HEIGHT_FIELDS:
                end.pop(field, None)
            end.update(row)


FRONT_STAIRS = "front_stairs.json"


def at_a_face(record):
    """Whether a front stair leans on a support with a point of its own (a face, a frame front: `support` `at`): it keeps its spot, its
    block does not move it (ADR 0287), its room's plate reaches it (planes_region.core_reaching())."""
    support = record.get("support")
    return isinstance(support, dict) and "at" in support


def front_stair_boxes(world_dir, rooms, at_face=False):
    """{room: [(x0, y0, x1, y1)]}: what each front stair of `rooms` ({MMapper id: ends}, the layout step's FrontStairs: its
    `layout_stair` pieces, bake.layout_rooms.stair_pieces) stands on, in plan units from its room's middle, read in the room's frame
    (RoomFrame, the edge table's world rows of `world_dir`; a room it does not list one cell at scale 1): a way down's opening, a way
    up's footprint. A front stair never moves: its room's plate is made where it stands (planes_region.core_holding_stairs()). `at_face`: only
    the stairs at a face (at_a_face())."""
    with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        rows = json.load(handle).get("world") or {}
    out = {}
    for k, own in sorted(rooms.items()):
        row = rows.get(k)
        frame = RoomFrame((0.0, 0.0), (row[2], row[3]) if row else (1.0, 1.0), float(row[5]) if row and len(row) > 5 else 1.0)
        for d, end in sorted(own.items()):
            if end.get("ground") or end.get("arrow") or (at_face and not at_a_face(end)):
                continue
            a = anchor_of(end)
            box = hole_box(a, frame) if d == "down" else piece_box(d, a, frame)
            if box is not None:
                out.setdefault(k, []).append(tuple(round(float(v), 4) for v in box))
    return out


POST_APART = 0.05


def follows_up(end):
    """Whether a way down's end stands under the way up it is seen from and moves with it (RoomWays.linked(), the shell's `shell_linked`):
    one column. An end whose spot is kept (`keep_spot`) follows nothing."""
    return not end.get("keep_spot") and (bool(end.get("shell_linked")) or end.get("placed_by") == "linked")


def shell_spots(doc, rooms, hidden):
    """{(room, direction): anchor} of every way up or down of `rooms` (its frame's shell rooms) the shell draws round; every one that
    shows is cut by the shell (MAPEDIT.1400: the game's floor holes were a second cutter): the ways whose spot may move (seated: spot,
    support and arrow moved onto the open floor, ways.seat()), and the ways whose spot is kept (`keep_spot`: a front stair, FrontStairs,
    whose plate is made where it stands, and a way into a hand's space, bake/steps/bake_ways.gd: the spot and its support never move, the
    opening is cut where it stands, the hollow opens round its footprint, field.kept_seats(), and its arrow alone is seated,
    ways.place_arrow()). Two flags, two meanings: the record's `keep_spot` says the spot is the rules'; the anchor's
    `stays` says the shell neither moves its spot nor writes it back (a kept spot, or a way down over a way up it does not seat).
    Whether seat() has passed an end is seat()'s own mark (`seated`), never set here. Each keeps rock off its footprint and its arrow; a way over the ground, an arrow
    alone and a spiral's steps are not ways here. `hidden` the (room, direction) of hidden ways: their opening is not cut. A way down
    `linked` follows the way up it is seen from (follows_up()): where that way up is no shell room's, the shell does not seat it, so the
    way down stays over it (`stays`, its arrow alone seated) and is cut where it stands, as a kept spot is: every way of a shell room
    that shows is cut by the shell, none by the game's floor holes (MAPEDIT.1400)."""
    out = {}
    members = set(rooms)
    for k in rooms:
        for d, end in (doc["ends"].get(k) or {}).items():
            if end.get("ground") or end.get("spiral"):
                continue
            if end.get("arrow") and (d != "down" or not end.get("opening_off")):
                continue
            a = anchor_of(end)
            a["hidden"] = (k, d) in hidden
            a["linked"] = follows_up(end)
            a["stays"] = bool(end.get("keep_spot")) or (d == "down" and a["linked"] and end.get("far", "") not in members)
            a["far"] = end.get("far", "")
            if (end.get("support") or {}).get("normal"):
                a["support"] = dict(end["support"])
            out[(k, d)] = a
    for (k, d), a in out.items():
        if d == "up" and post_goes_on(doc, members, k):
            a["pinned"] = True
    return out


def post_goes_on(doc, members, k):
    over = str(((doc["ends"].get(k) or {}).get("up") or {}).get("far", ""))
    ends = (doc["ends"].get(over) if over and over not in members else None) or {}
    up, down = ends.get("up"), ends.get("down")
    return bool(up and down and follows_up(down) and str(down.get("far", "")) == k
                and math.dist(up["at"][:2], down["at"][:2]) < POST_APART)


PASSAGE = "side passage"


def shell_passages(doc, rooms, hidden):
    """[(room, far room, foot, head)] of the side passages (FIX.795 step 3: the branch bake/steps/bake_ways.gd gave a way between two shell
    rooms side by side on two storeys, or on one with a step between their floors) of `rooms`, each as its own room's record gives it (on two
    storeys either room's, on one storey the record of the room that draws the piece alone): `foot` and `head` (east, north, up) in units from
    that room's middle and floor, the foot the lower room's end, the head the upper's. The shell opens the rock of the room's storey along it
    (bake/cave_shell/field.py: its hollow; mesh.py: its ramped ground and roof). A hidden way's (`hidden`) is left rock."""
    out = []
    for k in rooms:
        for d, end in sorted((doc["ends"].get(k) or {}).items()):
            if end.get("branch") != PASSAGE or (k, d) in hidden:
                continue
            p = [float(v) for v in end.get("passage") or ()]
            if len(p) == 6:
                out.append((k, str(end.get("far", "")), tuple(p[:3]), tuple(p[3:])))
    return out


WALKED_PIECES = ("steps", "path")


def flight_run(end):
    way = ground_way(end) if end.get("branch") != PASSAGE else None
    if way is None or str(way.get("piece")) not in WALKED_PIECES:
        return None
    foot, head = sorted((way["a"], way["b"]), key=lambda p: p[1])
    if head[1] - foot[1] < 1e-6:
        return None
    return (foot[0], -foot[2]), (head[0], -head[2]), head[1] - foot[1]


SEATED_BY = "seated_by"
NO_SUPPORT = {"kind": "none"}
FREE = "free"


def lay_support(end, support):
    """`support`, as the cave shell left it, on the record `end` that has one; with nothing to lean on (NO_SUPPORT) the climb stands free (ADR 0408),
    a way down over one by its column."""
    if not support or not end.get("support"):
        return
    end["support"] = support
    if support.get("kind") == NO_SUPPORT["kind"] and not support.get("column"):
        end["branch"] = FREE
FLOOR_RISE = "floor_rise"


def set_shell(doc, seated):
    """The cave shell's seated spots written into the records: {(room, direction): anchor} as shell_spots() gave them and the shell seated
    them; each is `shell_cut` (the game cuts none of its own there), a hidden one too: its patch,
    shown once it is found, has its opening and lining (cave_shell/secrets.py); every end the shell seats, and a linked way down
    that follows its way up (follows_up()), carries SEATED_BY "shell": its arrow is the shell's, and its spot and support too unless the
    anchor `stays` (shell_spots(): its spot is the record's, never written here). A way up carries FLOOR_RISE, the cave's ground over its
    room's floor at its spot (ways.floor_rises()): the game stands it there and measures nothing."""
    moved = {}
    for (k, d), a in seated.items():
        end = doc["ends"].get(k, {}).get(d)
        if end is None:
            continue
        if not a.get("stays"):
            at = [round(float(a["at"][0]), 2), round(float(a["at"][1]), 2)]
            if d == "up" and at != [float(v) for v in end["at"][:2]]:
                moved[k] = at
            end["at"] = at + list(end["at"][2:])
            lay_support(end, a.get("support"))
        if a.get("arrow_off") is not None:
            arrow = [round(float(a["arrow_off"][0]), 2), round(float(a["arrow_off"][1]), 2)]
            end["arrow_off"] = arrow
        if d == "up":
            end[FLOOR_RISE] = round(float(a.get(FLOOR_RISE) or 0.0), 2)
        end["shell_cut"] = True
        end[SEATED_BY] = "shell"
        if a.get("column_apart"):
            end["column_apart"] = a["column_apart"]
        if a.get("panel"):
            end["panel"] = dict(a["panel"])
    for _k, d, end in ends(doc):
        if d == "down" and follows_up(end) and end.get("far") in moved:
            end["at"] = list(moved[end["far"]]) + list(end["at"][2:])
            column = (doc["ends"].get(end["far"]) or {}).get("up") or {}
            if column.get("support"):
                lay_support(end, dict(column["support"], column=True))
            end[SEATED_BY] = "shell"
