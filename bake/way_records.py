"""The way records (FIX.795 step 1): the ONE reader and adjuster of data/world/ways.json.gz for the bake's Python stages and tools.

bake/steps/bake_ways.gd writes the file with the game's own rules (WayRules): every end of every way up or down, the place the rules gave it
({"schema": 1, "ends": {room: {"up" | "down": end}}}; an end's plain fields `at` [east, north(, up)] in units from the room's middle, `facing`,
`size`, `way`, `placed_by` and its flags, its `place` the rest of the place for the game). The stages after it adjust a spot here and
nowhere else, and write it back (write()):

  take_in()      the planes stage: the records taken into the world folder (a way down the rules stood on a plate is where
                 WayRules.fit_on_plate() put it, in the small kind, `small_kind`, where the plate held only its opening: FIX.518, FIX.606,
                 FIX.795 step 5; nothing here recomputes it);
  front_stair_boxes()  the planes stage: what the front stairs (front_stairs.json) stand on, which their rooms' plates are made to hold;
  shell_spots()  the cave shell: the ways of its rooms, which it cuts (the ones its rock's rule placed, `shell_rule`) and seats in its
                 hollow (seat() in bake/cave_shell/ways.py), then set_shell() writes their seated spots and `shell_cut` back.

Each end carries its shape as the game made it (WayRecords.encode()): `footprint_off` (the way's floor, boxed square), `opening_off` (the
hole it cuts: a way down's in the floor, a way up's in the ceiling) and `arrow_off`, offsets from its spot in the way's own units. No shape and
no margin is computed here.

An end's `at` is in its room's own frame, which the game draws stretched over the room's rectangle; its shape is drawn at the room's scale
about the spot (FIX.905). RoomFrame is the ONE reading of a spot or a shape in plan units, and its inverse: every reader of where a way
stands in plan (placed(), piece_box(), hole_box(), arrow_spot()) takes one, and a stage that moves a way in plan writes the spot back
through it (bake/cave_shell/ways.py seat()).

The file is made of named sections; bake/steps/bake_ways.gd is its ONE writer ("ends": the ways up and down; FIX.794's side ways come as a
section of their own through it). This module reads and adjusts the "ends" section and keeps any other. Nothing in Python decides where a way stands: the rules are
GDScript, once (tests/test_way_records_contract.py).

Its commands run from the project, as bake/release.sh runs them:

    python3 -m bake.way_records shell-rooms --edges=FILE [--map=FILE] --out=FILE
    python3 -m bake.way_records seat-ground --world=DIR --seated=FILE
"""
from __future__ import annotations

import collections
import gzip
import json
import math
import os

from bake import side_frame, side_takers
from bake.shared.gzip_io import gzip_writer

NAME = "ways.json.gz"
SCHEMA = 1

# --- the file ------------------------------------------------------------------------------------------------------------------------------

def path_in(world_dir):
    return os.path.join(world_dir, NAME)


def read(path):
    """The records file as a dict ({"schema", "ends"}); a ValueError where it is not one of SCHEMA."""
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        doc = json.load(handle)
    if not isinstance(doc, dict) or doc.get("schema") != SCHEMA or not isinstance(doc.get("ends"), dict):
        raise ValueError("%s: not a way records file of schema %d" % (path, SCHEMA))
    return doc


def write(path, doc):
    """The records written back as the stages left them. The plan boxes older files carried (`footprint`, `opening`: the spot plus the
    offsets with no stretch, FIX.905) are dropped: a reader lays the shape in plan through RoomFrame."""
    for room in doc["ends"].values():
        for end in room.values():
            end.pop("footprint", None)
            end.pop("opening", None)
    tmp = path + ".tmp"
    with gzip_writer(tmp, "wt") as handle:
        json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
    os.replace(tmp, path)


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


def framed_windows(doc, rooms, index=None):
    """[(room, its side, window, far room)] of the faces in `rooms` of the side rows (sides()) that stand an object in their opening: a frame
    or a leaf (the side stage's window: {"at", "width", "height", "depth"} in the room's own frame). What the cave shell closes its rock
    round (bake/cave_shell/field.py necks()): the object fills the window, the rock the rest of the side."""
    members, out = {str(k) for k in rooms}, []
    for _key, row in rows_of(doc, members, index):
        if not is_framed(row):
            continue
        for face in (row.get("faces") or {}).values():
            window = face.get("window")
            if str(face.get("room")) in members and isinstance(window, dict) and window.get("width"):
                out.append((str(face["room"]), str(face.get("dir", "")), window, str(face.get("far", ""))))
    return out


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
    """The cave shell's openings written into the side rows: {(row key, face): width} (plain_windows(): a face with nothing in its opening on
    a shell room), each face's window that wide; the shell is the one writer of a plain window's width on its rooms. The number written."""
    rows = sides(doc)
    written = 0
    for (key, name), width in sorted(widths.items()):
        face = ((rows.get(key) or {}).get("faces") or {}).get(name)
        if face is None:
            continue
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


# --- a way's shape: the game's, as offsets from its spot (WayRecords.encode()); a stage moves a way, never turns it ------------------------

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

    def in_plan(self, at):
        """The plan point (east, north) of `at` [east, north] in the room's frame."""
        return (self.centre[0] + float(at[0]) * self.dims[0], self.centre[1] + float(at[1]) * self.dims[1])

    def from_plan(self, point):
        """The inverse of in_plan(): plan point (east, north) as [east, north] in the room's frame."""
        return ((float(point[0]) - self.centre[0]) / self.dims[0], (float(point[1]) - self.centre[1]) / self.dims[1])

    def shape(self, length):
        """A length of a way's own shape (an offset, a half size) in plan units."""
        return float(length) * self.scale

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


def set_arrow(anchor, frame, point):
    """The way's arrow (its mouth) set on plan point `point` (east, north), its spot kept: the record's `arrow_off` from the spot, in the
    spot's units (RoomFrame.from_plan()), what the game reads as its mouth (WayRecords.decode(), RoomWays.mouth())."""
    local, at = frame.from_plan(point), anchor["at"]
    anchor["arrow_off"] = (round(local[0] - float(at[0]), 2), round(local[1] - float(at[1]), 2))


def arrow_of(anchor):
    """{"arrow_off": ...} of a way whose arrow the shell set (set_arrow()), for set_shell(); {} for one that keeps the rules' own."""
    return {"arrow_off": anchor["arrow_off"]} if anchor.get("arrow_off") is not None else {}


def arrow_spot(anchor, frame):
    """The plan point (east, north) of the way's arrow (its mouth, WayBuilder) at its spot; the spot itself where the end has none."""
    off = anchor.get("arrow_off") or (0.0, 0.0)
    x, y = frame.in_plan(anchor["at"])
    return (x + frame.shape(off[0]), y + frame.shape(off[1]))


# --- the planes stage ------------------------------------------------------------------------------------------------------------------

GEM_DRAWER = "model:gem:"
GEM_BY = "bake/socket_bed.py gates_of(): the gem's palisade ring hangs its own gate leaf on this way (GemStand)"


def sockets_in(world_dir):
    """The socket rows of `world_dir`'s surface.json (bake/socket_bed.py), [] where it has none."""
    path = os.path.join(world_dir, "surface.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return list(((json.load(handle).get("sockets") or {}).get("list")) or [])


def ring_gates(doc, sockets):
    """FIX.794 (the Coordinator, 2026-12-03): a way through a gem's palisade ring gate is the gem's to draw. The ring and its gates are
    decided in stage 2 by bake/socket_bed.py gates_of() (the ONE owner of "a ring gate stands on this way"), after the edge step decided the
    side rows; here, and only here, its answer is written into the carried rows: `drawer` "model:gem:<space>" and `by.drawer`, on the rows
    that say "way_object" and join a gate's room to a room of the gem's space. Nothing else of a row changes (tests/test_way_sides_carried.py).
    The number of rows changed."""
    changed = 0
    rows = sides(doc)
    for socket in sockets:
        enclosure = socket.get("enclosure") if isinstance(socket, dict) else None
        if not isinstance(enclosure, dict) or enclosure.get("kind") != "palisade" or not socket.get("space"):
            continue
        space = str(socket["space"])
        for gate in enclosure.get("gates") or ():
            outside = str(gate.get("room", ""))
            for row in rows.values():
                faces = list((row.get("faces") or {}).values())
                if row.get("drawer") != "way_object" or not any(str(f.get("room")) == outside for f in faces) \
                        or not any(f.get("frame") == space for f in faces):
                    continue
                row["drawer"] = GEM_DRAWER + space
                row.setdefault("by", {})["drawer"] = GEM_BY
                changed += 1
    return changed


# --- what stands on a face (FIX.907, fact face.wall) -------------------------------------------------------------------------------------

WALLS = ("kit", "land", "none")       # face.wall's plain answers; with "course:<kind>" and "model:<space>" (wall_ok())
DEPTHS = {"worked": 0.6, "natural": 1.2}        # a window's depth by the family of the wall it stands in (was WaySides.DEPTHS, the edge step's guess)
HINGES = ("a", "b")
# A cut the side stage makes is never an arch: the edge step chose the leaf's form for a square cut before the cut was made
# (WayOpening.fitted_leaf(), FIX.922 form: "the door form has to pass"); an arched cut would leave a square leaf in an arch.
CUT_SHAPES = ("square", "open")
MODEL_LEAF_BY = "bake/model_doors.py: the model's own leaf on the face the way meets (data/model_doors.json, FIX.934); HouseDoor hangs it"
YARD_COURSES = side_takers.YARD_KINDS
YARD_BOARDS = ("plank", "kit", "pair", "timber_gate", "slab", "field_gate")
STONE_YARDS = ("drystone_wall", "broken_wall", "ruined_wall")
YARD_GATE_W = 1.2
YARD_GATE_SHAPE = CUT_SHAPES[1]
YARD_GATE_BY = "a built board in a yard's low course: its field gate (way_records.yard_gate(), MAPEDIT.1385)"
FREE_FRAME = "posts"
FREE_FRAME_BY = "no course stands either side of the leaf's window on any face: a free-standing frame of posts and a lintel (way_records.free_frame(), ADR 0297)"
OWN_STANDING = side_frame.UNFRAMED_LEAVES + ("thicket", "branches", "burrow")
WALLS_BY = "bake/side_pieces.py:face_walls"     # the "sides" section's mark that set_walls() stamped its rows (stamp_walls())


def wall_ok(wall):
    """Whether `wall` is one of face.wall's answers: "kit" | "course:<kind>" | "model:<space>" | "land" | "none"."""
    wall = str(wall)
    return wall in WALLS or (wall.startswith(("course:", "model:")) and len(wall.split(":", 1)[1]) > 0)


def depth_of(wall, family=""):
    """A window's depth in the face's wall `wall`: none 0; a kit wall or course by its family (`family`, the face's wear: worked or natural),
    worked where it names none; the land's natural; a model's doorway worked (its frame is the model's)."""
    if wall == "none":
        return 0.0
    if wall == "land":
        return DEPTHS["natural"]
    return DEPTHS.get(family, DEPTHS["worked"])


def yard_of(faces):
    """The yard course a way stands in where every face stands in one (side_takers.YARD_KINDS), a wall of stone first; "" where a face stands in
    anything else."""
    kinds = sorted({str(face.get("wall", "")).split(":", 1)[1] if str(face.get("wall", "")).startswith("course:") else "" for face in faces.values()},
                   key=lambda kind: kind not in STONE_YARDS)
    return kinds[0] if kinds and all(kind in YARD_COURSES for kind in kinds) else ""


def keeps_leaves(leaf, course):
    return leaf.get("kind") == "timber_gate" and course in STONE_YARDS


def yard_gate(row, leaf):
    width = float((leaf.get("size") or [YARD_GATE_W])[0])
    tall = min(float((leaf.get("size") or [0.0, side_frame.FIELD_GATE_H])[1]), side_frame.FIELD_GATE_H)
    leaf.update(kind="field_gate", material="timber", size=[width, tall])
    leaf.pop("per_face", None)
    leaf.pop("plain", None)
    for cut in (leaf.get("opening"), row.get("opening")):
        if isinstance(cut, dict) and cut:
            cut.update(height=tall, shape=YARD_GATE_SHAPE)
    for face in (row.get("faces") or {}).values():
        face.setdefault("window", {})["height"] = tall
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
    row["frame"] = {"kind": FREE_FRAME, "file": "", "piece": "", "size": [float(v) for v in (leaf.get("size") or [YARD_GATE_W, side_frame.FRAME_POST_H])[:2]]}
    row.setdefault("by", {})["frame"] = FREE_FRAME_BY


def set_walls(doc, answers):
    """FIX.907 (Fable, 2026-12-04; fact face.wall, owner bake/side_pieces.py:face_walls()): the ONE writer of what stands on a way's faces in the
    carried rows. `answers` {row key: {"faces": {"a"|"b": {"wall", "depth"}}, "hinge": "a" | "b" | None}} as face_walls() gave them; for every
    row it names, each face's `wall` and `window.depth` and, for a row with a leaf, `leaf.hinge` are written over the edge step's guesses;
    a "model:" face's `model` {file, face} (FIX.934), and where the answer says the model's own leaf is the way's door (bake/model_doors.py,
    the table tools/model_doors.py measured) a leaf row WayObject drew gets that face's wall as its `drawer` (MODEL_LEAF_BY). Nothing else of a row changes (tests/test_way_sides_carried.py). No leaf thickness is written: the leaf keeps its own. A ValueError on an
    answer outside the row shape (wall_ok(), a depth under 0, a hinge not a face of the row). The number of rows changed."""
    rows = sides(doc)
    changed = 0
    for key, ans in sorted(answers.items()):
        row = rows.get(key)
        if row is None:
            continue
        faces = row.get("faces") or {}
        before = json.dumps(row, sort_keys=True)
        own = ""
        for f, got in (ans.get("faces") or {}).items():
            face = faces.get(f)
            if face is None:
                continue
            wall, depth = str(got["wall"]), float(got["depth"])
            if not wall_ok(wall) or depth < 0.0:
                raise ValueError("%s face %s: wall %r depth %r is not face.wall's shape" % (key, f, wall, depth))
            face["wall"] = wall
            face.setdefault("window", {})["depth"] = round(depth, 3)
            if got.get("flanks") is not None:
                face["flanks"] = [round(float(v), 2) for v in got["flanks"]]
            model = got.get("model")
            if model:
                if not wall.startswith("model:") or not model.get("file"):
                    raise ValueError("%s face %s: model %r on wall %r is not model.face_leaf's shape" % (key, f, model, wall))
                face["model"] = {"file": str(model["file"]), "face": str(model.get("face", ""))}    # FIX.934: which model's seat, the open point
                if model.get("leaf"):
                    own = own or wall
        hinge = ans.get("hinge")
        leaf = row.get("leaf")
        if own and isinstance(leaf, dict) and leaf.get("kind", "none") != "none" and row.get("drawer", "way_object") == "way_object":
            # FIX.934 (fact model.face_leaf): the model's own leaf on the face the way meets is the way's door (tools/model_doors.py measured
            # it; HouseDoor hangs it, the door state moves it): the model draws it, WayObject none
            row["drawer"] = own
            row.setdefault("by", {})["drawer"] = MODEL_LEAF_BY
        cut = ans.get("opening")
        if cut:
            # FIX.922 slice 2: a way with no doorway piece: its opening is the cut the side stage made (side_pieces.cut_of()), written here once;
            # the window and the leaf follow it (a way with a piece has the edge's, WaySides.row(), and no answer here)
            if not (float(cut["width"]) > 0.0 and float(cut["height"]) > 0.0 and cut.get("shape") in CUT_SHAPES):
                raise ValueError("%s: opening %r is not way.side_opening's shape" % (key, cut))
            row["opening"] = dict(cut)
            for face in faces.values():
                face.setdefault("window", {}).update(width=float(cut["width"]), height=float(cut["height"]))
            if isinstance(leaf, dict) and leaf.get("kind", "none") != "none":
                leaf["size"] = [float(cut["width"]), float(cut["height"])]
                leaf["opening"] = dict(cut)
        if isinstance(leaf, dict) and yard_of(faces) and leaf.get("kind", "none") in YARD_BOARDS and not keeps_leaves(leaf, yard_of(faces)):
            yard_gate(row, leaf)
        if isinstance(leaf, dict) and leaf.get("kind", "none") not in ("none", "") and row.get("drawer", "way_object") == "way_object":
            free_frame(row, leaf, bool(ans.get("framed")))
        if hinge is not None and isinstance(leaf, dict) and leaf.get("kind", "none") != "none":
            if hinge not in HINGES or hinge not in faces:
                raise ValueError("%s: hinge %r is no face of the row" % (key, hinge))
            leaf["hinge"] = hinge
        changed += json.dumps(row, sort_keys=True) != before
    return changed


def stamp_walls(world_dir, answers, say=print):
    """set_walls() on `world_dir`'s ways.json.gz, written back (the side stage's call, after ring_gates() in take_in(): one order, a rerun
    from the planes stage runs both). The number of rows changed; 0 where the folder has no records."""
    path = path_in(world_dir)
    if not os.path.exists(path):
        return 0
    doc = read(path)
    n = set_walls(doc, answers)
    if isinstance(doc.get("sides"), dict):
        doc["sides"]["walls_by"] = WALLS_BY      # the rows' face walls are the side stage's (a world baked before FIX.907 has none)
    write(path, doc)
    say("way records: %d ways' face walls, depths and seats from the side stage (face.wall)" % n)
    return n


def take_in(world_dir, given=None, say=print):
    """The planes stage's step (tools/world_bake.py, after the planes): the way bake's records (`given`, bake_ways.gd's file) taken into
    `world_dir` and written back, for the cave shell to cut and seat. A way down on a plate stands where the rules fitted it on the
    plate (WayRules.fit_on_plate(), the record's `plate_fit`): nothing here moves or checks it again. Without `given`, the records the folder
    holds, else data/world's (a trial with no --ways). The number of ends."""
    path = path_in(world_dir)
    last = path_in(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "world"))
    if given:
        doc = read(given)
    elif os.path.exists(path):
        doc = read(path)
    elif os.path.exists(last):
        doc = read(last)
        say("way records: no --ways: the last world's records (data/world)")
    else:
        say("way records: none given and none in %s or data/world: the world has no way records" % world_dir)
        return 0
    gated = ring_gates(doc, sockets_in(world_dir))
    write(path, doc)
    if gated:
        say("way records: %d ways through a gem's ring gate drawn by the gem (socket_bed.gates_of())" % gated)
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


def native(value):
    """A value of Godot's JSON.from_native() (WayRecords.encode()'s `place`) as plain Python: Vector3 a tuple, PackedVector3Array a list of
    tuples, a Dictionary a dict, "s:"/"f:"/"i:" strings their values."""
    if isinstance(value, dict) and "type" in value and "args" in value:
        kind, args = value["type"], value["args"]
        if kind in ("Vector2", "Vector3"):
            return tuple(float(native(a)) for a in args)
        if kind in ("PackedVector3Array", "PackedVector2Array"):
            step = 3 if kind == "PackedVector3Array" else 2
            flat = [float(native(a)) for a in args]
            return [tuple(flat[i:i + step]) for i in range(0, len(flat), step)]
        if kind == "Dictionary":
            return {native(args[i]): native(args[i + 1]) for i in range(0, len(args) - 1, 2)}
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


def seat_ground(world_dir, seated_path, say=print):
    """The ends over the ground of `seated_path` (bake/steps/bake_ways.gd --seat=ground on `world_dir`) put in place of those of the
    folder's records; every other end and the sides rows stay as the stages left them. A way over the ground on one land and not the
    other is a ValueError naming it. The number of ends replaced."""
    path = path_in(world_dir)
    doc, seated_doc = read(path), read(seated_path)
    seated = seated_doc["ends"]
    old = {(k, d) for k, d, e in ends(doc) if e.get("ground")}
    new = {(k, d) for k, room in seated.items() for d, e in room.items() if e.get("ground")}
    if old != new:
        raise ValueError("way records: over the ground on one land only: %s" % sorted(old ^ new)[:20])
    for k, d in sorted(new):
        doc["ends"][k][d] = seated[k][d]
    put_heights(doc, seated_doc.get("heights") or {})
    write(path, doc)
    from bake import godot_variant
    godot_variant.write_twin(path)
    kinds = collections.Counter(seated[k][d].get("way", "") for k, d in new)
    say("way records: %d ends over the ground seated on the final land (%s)" % (len(new), ", ".join("%s %d" % kv for kv in sorted(kinds.items()))))
    return len(new)


HEIGHT_FIELDS = ("floor_rise", "reach", "foot_by", "reach_by")


def put_heights(doc, heights):
    """Every drawn end's height between its two floors as bake/ways/way_heights.gd gave it on the final land: its fields replaced."""
    for k, room in heights.items():
        for d, row in room.items():
            end = doc["ends"].get(k, {}).get(d)
            if end is None:
                raise ValueError("way records: a height for %s %s, which has no end" % (k, d))
            for field in HEIGHT_FIELDS:
                end.pop(field, None)
            end.update(row)


FRONT_STAIRS = "front_stairs.json"


def front_stair_boxes(world_dir):
    """{room: [(x0, y0, x1, y1)]}: what each front stair of `world_dir`'s front_stairs.json (FrontStairs) stands on, in plan units from its
    room's middle, read in the room's frame (RoomFrame, the edge table's world rows; a room it does not list one cell at scale 1): a way
    down's opening, a way up's footprint. A front stair never moves: its room's plate is made where it stands (planes_region.core_holding_stairs())."""
    path = os.path.join(world_dir, FRONT_STAIRS)
    with open(path, encoding="utf-8") as handle:
        rooms = json.load(handle).get("rooms") or {}
    with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        rows = json.load(handle).get("world") or {}
    out = {}
    for k, own in sorted(rooms.items()):
        row = rows.get(k)
        frame = RoomFrame((0.0, 0.0), (row[2], row[3]) if row else (1.0, 1.0), float(row[5]) if row and len(row) > 5 else 1.0)
        for d, end in sorted(own.items()):
            if end.get("ground") or end.get("arrow"):
                continue
            a = anchor_of(end)
            box = hole_box(a, frame) if d == "down" else piece_box(d, a, frame)
            if box is not None:
                out.setdefault(k, []).append(tuple(round(float(v), 4) for v in box))
    return out


# --- the cave shell ---------------------------------------------------------------------------------------------------------------------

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
            if end.get("ground") or end.get("arrow") or end.get("spiral"):
                continue
            a = anchor_of(end)
            a["hidden"] = (k, d) in hidden
            a["linked"] = follows_up(end)
            a["stays"] = bool(end.get("keep_spot")) or (d == "down" and a["linked"] and end.get("far", "") not in members)
            a["far"] = end.get("far", "")
            if (end.get("support") or {}).get("normal"):
                a["support"] = dict(end["support"])
            out[(k, d)] = a
    return out


PASSAGE = "side passage"


def shell_passages(doc, rooms, hidden):
    """[(room, far room, foot, head)] of the side passages (FIX.795 step 3: the branch bake/steps/bake_ways.gd gave a way between two shell
    rooms side by side on two storeys) of `rooms`, each as its own room's record gives it: `foot` and `head` (east, north, up) in units from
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


SEATED_BY = "seated_by"
FLOOR_RISE = "floor_rise"


ARRIVE_OFF = "arrive_off"


def set_shell(doc, seated):
    """The cave shell's seated spots written into the records: {(room, direction): anchor} as shell_spots() gave them and the shell seated
    them; an end whose opening the shell cut is `shell_cut` (the game cuts none of its own there); every end the shell seats, and a linked way down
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
            if a.get("support") and end.get("support"):
                end["support"] = a["support"]
        if a.get("arrow_off") is not None:
            arrow = [round(float(a["arrow_off"][0]), 2), round(float(a["arrow_off"][1]), 2)]
            if end.get(ARRIVE_OFF) is not None and end.get("arrow_off") is not None:
                end[ARRIVE_OFF] = [round(float(end[ARRIVE_OFF][i]) + arrow[i] - float(end["arrow_off"][i]), 2) for i in (0, 1)]
            end["arrow_off"] = arrow
        if d == "up":
            end[FLOOR_RISE] = round(float(a.get(FLOOR_RISE) or 0.0), 2)
        if not a.get("hidden"):
            end["shell_cut"] = True
        else:
            end.pop("shell_cut", None)
        end[SEATED_BY] = "shell"
    for _k, d, end in ends(doc):
        if d == "down" and follows_up(end) and end.get("far") in moved:
            end["at"] = list(moved[end["far"]]) + list(end["at"][2:])
            column = (doc["ends"].get(end["far"]) or {}).get("up") or {}
            if column.get("support") and end.get("support"):
                end["support"] = dict(column["support"], column=True)
            end[SEATED_BY] = "shell"


def shell_members(edges_path, map_path=None):
    """The rooms the cave shell draws (bake/cave_shell/rooms.py frame_rooms() of every frame it bakes, step.wave_frames()), sorted: what
    bake/steps/bake_ways.gd places by their rock's rule (WayRules.shell_placed()), from this bake's edge table."""
    from bake.cave_shell import rooms as room_data, step
    table, names = room_data.sources(edges_path, map_path or room_data.default_map())
    with open(step.PILOT) as handle:
        pilot = json.load(handle)
    from bake import masonry
    forms, chambers = masonry.forms(map_path), masonry.chambers(map_path)    # once: each call asked paths.map_path() (a git process)
    out = set()
    for frame in step.wave_frames(table=table):
        rows = (table.get("frames", {}).get(frame) or {}).get("rooms")
        if rows:
            out.update(k for k, r in room_data.frame_rooms(table, rows, names, pilot, forms, chambers).items() if r.shell)
    return sorted(out, key=lambda k: (len(k), k))


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser(description="The way records' commands (FIX.795).")
    sub = ap.add_subparsers(dest="command", required=True)
    shell = sub.add_parser("shell-rooms", help="write the rooms the cave shell draws (the way bake's --shell-rooms)")
    shell.add_argument("--edges", required=True)
    shell.add_argument("--map", default=None)
    shell.add_argument("--out", required=True)
    seat = sub.add_parser("seat-ground", help="put the ground ways seated on the final land into the world folder's records")
    seat.add_argument("--world", required=True)
    seat.add_argument("--seated", required=True)
    args = ap.parse_args()
    if args.command == "seat-ground":
        seat_ground(args.world, args.seated)
        raise SystemExit(0)
    members = shell_members(args.edges, args.map)
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(members, handle)
    print("way records: %d shell rooms -> %s" % (len(members), args.out))
