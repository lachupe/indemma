from __future__ import annotations

import math
import os

import numpy as np

from bake.layout import baked_layout
from bake.layout.layout_rows import f32
from bake.layout_py import map_layout, rect_index
from bake.room_rules.room_facts import reads
from bake.shared import grid, plate_rim, relief_height
from bake.shared import vec32 as v32

WORLD = ""
CELL = grid.CELL_UNITS
NAN = float("nan")
OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))
EDGE_INSET = 3.0
RIM_INSET = 0.3
FIELDS = ("land", "_world_cells", "claimed", "frames", "doors", "paths", "paths_drawn")
RECT_EPSILON = 0.001
VERTICAL = ("up", "down")
LAND_AT = "land_at"


def surfaced_record(record):
    return bool(record.get("S", False))


class SurfaceWorld:
    def __init__(self, surface):
        self.box = {name: int(value) for name, value in surface.info["box"].items()}
        self.fine = surface.fine.halves()


class Land:
    def __init__(self, folder):
        from bake.shared import land_surface_pieces
        self._surface = folder if isinstance(folder, land_surface_pieces.StoreSurface) else None
        self.folder = "" if self._surface is not None else folder
        self._held = {}

    @classmethod
    def of_surface(cls, surface, source=""):
        made = cls(source)
        made._held["world"] = SurfaceWorld(surface)
        cuts = surface.cuts
        made._held["cuts"] = None if cuts is None else np.frombuffer(cuts.data, np.uint8).reshape(cuts.height, cuts.width)
        if not source:
            made._held["plates"] = dict(surface.plates)
            made._held["fixed"] = dict(surface.room_fixed)
            made._held["water"] = {str(k): int(v) for k, v in surface.water_rooms.items()}
            levels = [f32(float(v)) for v in surface.water_levels]
            if levels:
                levels[0] = NAN
            made._held["levels"] = levels
        return made

    def _once(self, name, make):
        if name not in self._held:
            self._held[name] = make()
        return self._held[name]

    def _json(self, name):
        if self._surface is not None:
            return self._surface.read_json(name)
        from bake.shared import godot_variant, paths
        return godot_variant.whole_numbers(paths.read_json(os.path.join(self.folder, name)))

    @property
    def world(self):
        from bake.shared.world_io import WorldFolder, as_folder
        if self._surface is not None:
            return self._once("world", lambda: WorldFolder("", surface=self._surface))
        return self._once("world", lambda: as_folder(self.folder))

    @property
    def box(self):
        return self.world.box

    @property
    def fine(self):
        return self.world.fine

    @property
    def cuts(self):
        from bake.shared import land_samples
        return self._once("cuts", lambda: land_samples.load_cuts(self.world))

    @property
    def plates(self):
        return self._once("plates", lambda: self._json("surface.json").get("plates") or {})

    @property
    def fixed(self):
        return self._once("fixed", lambda: self._json("heights.json").get("fixed") or {})

    @property
    def water_rooms(self):
        return self._once("water", lambda: {str(k): int(v) for k, v in (self._json("water.json").get("rooms") or {}).items()})

    @property
    def water_levels(self):
        def levels():
            reaches = self._json("water.json").get("reaches") or []
            held = [NAN] * (len(reaches) + 1)
            for reach in reaches:
                index = int(reach.get("id", 0))
                if 0 <= index < len(held):
                    held[index] = f32(float(reach.get("level", 0.0)))
            return held
        return self._once("levels", levels)

    def at(self, x, z):
        from bake.shared import land_samples
        return land_samples.sample_drawn(self.fine, self.cuts, self.box, x / CELL, -z / CELL)

    def at_many(self, xs, zs):
        from bake.shared import land_samples
        return land_samples.sample_drawn_many(self.fine, self.cuts, self.box, np.asarray(xs, np.float64) / CELL,
                                              -np.asarray(zs, np.float64) / CELL).tolist()


class SampledLand:
    def __init__(self, folder="", cells=None):
        self.folder = folder
        self.cells = cells or {}
        self.plates = {}
        self.fixed = {}
        self.water_rooms = {}
        self.water_levels = []

    def _cell(self, x, y):
        west, _east, _south, north = self.cells["box"]
        rows = self.cells["rows"]
        row, column = north - y, x - west
        if row < 0 or column < 0 or row >= len(rows) or column >= len(rows[row]):
            return 0.0
        return float(rows[row][column])

    def at(self, x, z):
        from bake.shared import land_samples
        if not self.cells.get("rows"):
            return 0.0
        return land_samples.sampled_at(self._cell, x, z)

    def at_many(self, xs, zs):
        return [self.at(x, z) for x, z in zip(xs, zs, strict=False)]


def _point_of(argument):
    x, _, z = argument.partition(",")
    return float(x), float(z)


def _cell_text(cell):
    return "%d,%d,%d" % tuple(int(n) for n in cell)


def _cell_of(text):
    return tuple(int(n) for n in text.split(","))


class _Cells:
    def __init__(self, name, frame, cells):
        self.name, self.frame, self.cells = name, frame, cells

    def get(self, cell, default=None):
        reads.touch(reads.Checked.token(self.name, "%s|%s" % (self.frame, _cell_text(cell))))
        return self.cells.get(tuple(cell), default)

    def __bool__(self):
        reads.touch(reads.Checked.token(self.name + ANY, self.frame))
        return bool(self.cells)


ANY = "_any"


class _LazyKeyed(reads.Keyed):
    def __init__(self, prefix, raw):
        super().__init__(prefix, raw)
        self._plain = {}

    def _decode(self, key):
        if key not in self._plain:
            self._plain[key] = baked_layout.plain(dict.__getitem__(self, key))
        return self._plain[key]

    def __getitem__(self, key):
        reads.touch(self.prefix + str(key))
        return self._decode(key)

    def get(self, key, default=None):
        reads.touch(self.prefix + str(key))
        if not dict.__contains__(self, key):
            return default
        return self._decode(key)

    def values(self):
        return [self._decode(key) for key in dict.keys(self)]

    def items(self):
        return [(key, self._decode(key)) for key in dict.keys(self)]

    def copy(self):
        return reads.Keyed(self.prefix, {key: self._decode(key) for key in dict.keys(self)})


class NoLandEdge(LookupError):
    """A surfaced room was asked for the land heights round it, which its record leaves out (ground_records.Grounds.way_record())."""


class LandLayout:
    def __init__(self, rooms, grounds, fields, land, positions):
        self.rooms, self.grounds, self.fields, self.land, self.positions = rooms, grounds, fields, land, positions
        self._heights = {}

    @classmethod
    def of_store(cls, tx, stage, land, positions):
        staged = baked_layout.Staged(tx, stage)
        top = staged.get(baked_layout.FIELD, baked_layout.STATE)
        if top is None:
            raise baked_layout.NotALayout("the store holds no %s layout" % stage)
        rooms = _LazyKeyed(token_prefix(baked_layout.ROOM, stage), staged.all(baked_layout.ROOM))
        grounds = _LazyKeyed(token_prefix(baked_layout.GROUND, stage), staged.all(baked_layout.GROUND))
        fields = {name: baked_layout.plain(value) for name, value in baked_layout.read(staged, FIELDS)["layout"].items()}
        return cls(rooms, grounds, fields, land, reads.Tracked(positions))

    @classmethod
    def of_state(cls, layout, land, positions, grounds=None):
        held = {}
        rooms = {rid: {} for rid in layout.rooms}
        for path, kind in baked_layout.PATHS.items():
            section, *names = path.split("/")
            if kind != baked_layout.ROOM or section != "layout":
                continue
            table = layout
            for name in names:
                table = _state_part(table, name)
            for rid, entry in (table or {}).items():
                rooms.setdefault(rid, {})[path] = state_plain(entry, held)
        fields = {name: state_plain(_state_part(layout, name), held) for name in FIELDS}
        grounds = reads.Keyed(STATE_GROUND, {}) if grounds is None else grounds
        return cls(reads.Keyed(STATE_ROOM, rooms), grounds, fields, land, reads.Tracked(positions))

    def _checked(self, name, argument, fn):
        reads.touch(reads.Checked.token(name, argument))
        return reads.unread(fn)

    def sources(self):
        def in_cells(lookup):
            def ask(argument):
                frame, _, cell = argument.rpartition("|")
                return lookup(frame).get(_cell_of(cell))
            return ask

        def at(argument):
            return self._heights_at([_point_of(argument)])[0]

        def on_storey(argument):
            frame, _, storey = argument.rpartition("|")
            return self._on_storey(frame, int(storey))
        return {
            LAND_AT: at,
            "land_plate": lambda rid: self.land.plates.get(rid),
            "land_fixed": lambda rid: rid in self.land.fixed,
            "land_aloft": self._aloft,
            "land_water": lambda rid: self.land.water_rooms.get(rid, 0),
            "land_levels": lambda _none: self.land.water_levels,
            "cell_rooms": in_cells(self._index), "cell_rooms" + ANY: lambda frame: bool(self._index(frame)),
            "claimed": in_cells(self._claimed), "claimed" + ANY: lambda frame: bool(self._claimed(frame)),
            "frame_record": self._space,
            "frame_space": lambda frame: self._part("frames", "spaces").get(frame),
            "frame_chain": lambda frame: self._part("frames", "chain").get(frame),
            "portals": lambda rid: self._part("doors", "portals_from").get(rid) or [],
            "front_way": lambda space: self._part("doors", "front_ways").get(space) or {},
            "path": lambda key: (self.fields.get("paths") or {}).get(key),
            "paths_drawn": lambda _none: bool(self.fields.get("paths_drawn", False)),
            "paths_touching": lambda rid: self._touching().get(rid, []),
            "land_field": lambda name: (self.fields.get("land") or {}).get(name),
            "members": self._members_of,
            "on_storey": on_storey,
        }

    def _room(self, rid, path, fallback=None):
        return (self.rooms.get(rid) or {}).get("layout/" + path, fallback)

    def record(self, rid):
        return self.grounds.get(rid) or {}

    def realised(self, rid):
        return self._room(rid, "rects/realised") is not None

    def space_of(self, rid):
        return str(self._room(rid, "frames/frame_of", WORLD))

    def frame_of(self, rid):
        realised = self._room(rid, "rects/realised")
        return str(realised) if realised is not None else self.space_of(rid)

    def cell_of(self, rid):
        local = self._room(rid, "places/local")
        cell = local if local is not None else self.positions[rid]
        return int(cell[0]), int(cell[1]), int(cell[2])

    def storey_of(self, rid):
        return self.cell_of(rid)[2]

    def centre_of(self, rid):
        centre = self._room(rid, "rects/centres")
        if centre is not None:
            return float(centre[0]), float(centre[1])
        x, y, _ = self.cell_of(rid)
        return float(x), float(y)

    def dims_of(self, rid):
        size = self._room(rid, "rects/sizes")
        return (float(size[0]), float(size[1])) if size is not None else (1.0, 1.0)

    def rect_of(self, rid):
        (cx, cy), (w, h) = self.centre_of(rid), self.dims_of(rid)
        return cx - w * 0.5, cy - h * 0.5, w, h

    def scale(self, rid):
        scale = self._room(rid, "rects/scales")
        return None if scale is None else float(scale)

    def scale_of(self, rid):
        return map_layout.scale_in(self, rid)

    def elevation(self, rid):
        return float(self._room(rid, "land/elevation", 0.0))

    def lift(self, rid):
        return float(self._room(rid, "lifted/lifts", 0.0))

    def under(self, rid):
        return self._room(rid, "land/under")

    def land_field(self, name, fallback=None):
        held = self._checked("land_field", name, lambda: (self.fields.get("land") or {}).get(name))
        return fallback if held is None else held

    def _part(self, field, name):
        return (self.fields.get(field) or {}).get(name) or {}

    def under_bridge(self, rid):
        under = self.under(rid)
        return str(under[0]) if under else ""

    def _index(self, frame):
        if frame == WORLD:
            return self.fields.get("_world_cells") or {}
        return self._part("frames", "cells").get(frame) or {}

    def index_of(self, frame):
        return _Cells("cell_rooms", frame, self._index(frame))

    def _claimed(self, frame):
        return self._part("claimed", "cells").get(frame) or {}

    def claimed_cells(self, frame):
        return _Cells("claimed", frame, self._claimed(frame))

    def _space(self, frame):
        spaces = self._part("frames", "spaces")
        return spaces[frame] if frame in spaces else self._part("frames", "groups").get(frame) or {}

    def space(self, frame):
        return self._checked("frame_record", frame, lambda: self._space(frame))

    def parent_of(self, frame):
        return str(self.space(frame).get("parent", WORLD))

    def portals_from(self, rid):
        return self._checked("portals", rid, lambda: self._part("doors", "portals_from").get(rid) or [])

    def front_way(self, space):
        return self._checked("front_way", space, lambda: self._part("doors", "front_ways").get(space) or {})

    @property
    def paths_drawn(self):
        return self._checked("paths_drawn", "", lambda: bool(self.fields.get("paths_drawn", False)))

    def path_of(self, rid, direction):
        key = rid + "|" + direction
        return self._checked("path", key, lambda: (self.fields.get("paths") or {}).get(key))

    def _touching(self):
        held = self.__dict__.get("_by_room")
        if held is None:
            held = self.__dict__["_by_room"] = {}
            for record in (self.fields.get("paths") or {}).values():
                for rid in (record.get("from", ""), record.get("to", ""), record.get("pivot", "")):
                    if rid and not any(record is kept for kept in held.setdefault(rid, [])):
                        held[rid].append(record)
        return held

    def paths_touching(self, rid):
        return self._checked("paths_touching", rid, lambda: self._touching().get(rid, []))

    def miniature_space(self, space):
        return map_layout.miniature_in(self, space)

    def inside_instance(self, rid):
        return map_layout.inside_in(self, rid)

    def rect_in(self, rid, frame):
        authored = self._room(rid, "rects/authored")
        if authored is None or not self.realised(rid) or frame == self.frame_of(rid):
            return self.rect_of(rid)
        cell = authored["cell"]
        cx, cy = authored["centre"] if isinstance(authored.get("centre"), (list, tuple)) else (cell[0], cell[1])
        w, h = authored["size"] if isinstance(authored.get("size"), (list, tuple)) else (1.0, 1.0)
        return cx - w * 0.5, cy - h * 0.5, w, h

    def taken_by(self, rect, frame, storey, others=()):
        found = []
        index = self.index_of(frame)
        for cell in rect_cells(rect, storey):
            for rid in index.get(cell) or ():
                if rid not in found and rid not in others and rects_overlap(self.rect_in(rid, frame), rect):
                    found.append(rid)
        return found

    def land_holds(self, rid):
        return bool(self.record(rid).get("h", False))

    def off_land(self, rid):
        return bool(self.record(rid).get("x", False))

    def built(self, rid):
        return bool(self.record(rid).get("w", False))

    def on_grid(self, rid):
        return bool(self.record(rid).get("q", False))

    def room_floor(self, rid):
        return float(self.record(rid).get("f", 0.0))

    def ground_under(self, rid):
        return float(self.record(rid).get("g", self.room_floor(rid)))

    def entrance_lift(self, rid):
        return float(self.record(rid).get("e", 0.0))

    def relief_scale(self, rid):
        return float(self.record(rid).get("s", 1.0))

    def baked_floor(self, rid):
        return float(self.record(rid).get("bf", NAN))

    def face_depth(self, rid, side):
        depths = self.record(rid).get("fd")
        return float(depths[side]) if depths else 0.0

    def stand_height(self, rid):
        return self.room_floor(rid) + self.storey_of(rid) * grid.LEVEL_HEIGHT

    def on_slope(self, rid):
        return self.frame_of(rid) != WORLD and len(self.record(rid).get("ed") or ()) == relief_height.GRID_SIZE

    def side_on_slope(self, rid, far):
        """The side of the room over which it meets `far` on their town's hillside (town_hill.besides(), the ground record's `hb`), else -1."""
        side = next((side for side, there in enumerate(self.record(rid).get("hb") or ()) if far in there), -1)
        return side if side >= 0 and (self.on_slope(rid) or self.on_slope(far)) else -1

    def floor_at(self, rid, x, y):
        """The height of a town room's floor at a point of its frame (cells), sloping where it stands on a hillside."""
        if not self.on_slope(rid):
            return self.stand_height(rid)
        west, south, wide, deep = self.rect_of(rid)
        local = ((x - west) / wide - 0.5) * CELL, (0.5 - (y - south) / deep) * CELL
        return self.stand_height(rid) + relief_height.grid_height(self.edge(rid), local)

    def floor_gap(self, a, b):
        return self.room_floor(a) - self.room_floor(b)

    def is_fixed(self, rid):
        return self._checked("land_fixed", rid, lambda: rid in self.land.fixed)

    def _aloft(self, rid):
        fixed = self.land.fixed.get(rid)
        return isinstance(fixed, dict) and fixed.get("kind") == "aloft"

    def is_aloft(self, rid):
        return self._checked("land_aloft", rid, lambda: self._aloft(rid))

    def reach_of(self, rid):
        return self._checked("land_water", rid, lambda: self.land.water_rooms.get(rid, 0))

    def reach_level(self, rid):
        reach, levels = self.reach_of(rid), self._checked("land_levels", "", lambda: self.land.water_levels)
        return levels[reach] if 0 < reach < len(levels) else NAN

    def has_land(self):
        return self.land is not None

    def relief(self, rid):
        return [float(v) for v in self.record(rid).get("rl") or ()]

    def edge(self, rid):
        if self.surfaced(rid):
            raise NoLandEdge("room %s is drawn on the land itself: its ground record holds no land heights round it" % rid)
        return [float(v) for v in self.record(rid).get("ed") or ()]

    def surfaced(self, rid):
        return surfaced_record(self.record(rid))

    def surfaced_floor(self, rid, local):
        placed = self.room_transform(rid)
        x, _, z = transform_point(placed, v32.v3(local[0], 0.0, local[2]))
        return self.at(x, z) - placed[10]

    def drawn_floor(self, rid, local):
        if self.surfaced(rid):
            return self.surfaced_floor(rid, local)
        shape = self.relief(rid)
        if not shape:
            return 0.0
        scale = min(self.relief_scale(rid), 1.0)
        return relief_height.drawn_height(shape, self.edge(rid), (local[0] * scale, local[2] * scale))

    def frame_space(self, frame):
        return self._checked("frame_space", frame, lambda: self._part("frames", "spaces").get(frame))

    def chain_of(self, frame):
        chain = self._checked("frame_chain", frame, lambda: self._part("frames", "chain").get(frame))
        return transform_of(chain) if chain else IDENTITY

    def in_open_space(self, rid):
        space = self.space_of(rid)
        return space != WORLD and bool((self.frame_space(space) or {}).get("open", False))

    def open_lift(self, rid):
        return self.lift(rid) if self.in_open_space(rid) else 0.0

    def frame_placing(self, frame):
        space = self.frame_space(frame)
        return None if space is None else (transform_of(space["transform"]), str(space.get("parent", WORLD)))

    def frame_in(self, frame, outer):
        return rect_index.frame_placed(self, frame, outer)

    def seated_in(self, inner, outer):
        up, steps = inner, 0
        while steps < 64:
            space = self.frame_space(up)
            if space is None:
                return False
            up = str(space.get("parent", WORLD))
            if up == outer:
                return True
            steps += 1
        return False

    def centre(self, rid):
        return self._room(rid, "rects/centres")

    def room_transform(self, rid, active=WORLD):
        return rect_index.placed(self, rid, active)

    def plate(self, rid):
        return self._checked("land_plate", rid, lambda: self.land.plates.get(rid))

    def at(self, x, z, frame=WORLD, storey=0):
        if frame != WORLD:
            return self._floor_at(x, z, frame, storey)
        x, z = float(x), float(z)
        reads.touch(reads.Checked.token(LAND_AT, "%r,%r" % (x, z)))
        kept = self._heights.get((x, z))
        return self._heights_at([(x, z)])[0] if kept is None else kept

    def at_many(self, xs, zs):
        xs, zs = [float(x) for x in xs], [float(z) for z in zs]
        reads.touch_all(reads.Checked.token(LAND_AT, "%r,%r" % (x, z)) for x, z in zip(xs, zs, strict=False))
        return self._heights_at(list(zip(xs, zs, strict=False)))

    def _heights_at(self, points):
        held = self._heights
        asked = [point for point in dict.fromkeys(points) if point not in held]
        if len(asked) == 1:
            held[asked[0]] = reads.unread(lambda: self.land.at(*asked[0]))
        elif asked:
            held.update(zip(asked, reads.unread(lambda: self.land.at_many(*zip(*asked, strict=False))), strict=False))
        return [held[point] for point in points]

    def sample(self, tokens):
        """The land's heights at every point the read `tokens` name (land_at:x,z), asked at once and held for the reads to come."""
        prefix = reads.Checked.token(LAND_AT, "")
        self._heights_at([_point_of(token[len(prefix):]) for token in tokens if token.startswith(prefix)])

    def _floor_at(self, x, z, frame, storey):
        px, py = x / CELL, -z / CELL
        for rid in self._members(frame):
            if self.frame_of(rid) != frame or self.storey_of(rid) != storey:
                continue
            left, top, w, h = self.rect_of(rid)
            if left <= px < left + w and top <= py < top + h:
                return self.room_floor(rid)
        return NAN

    def _members_of(self, frame):
        held = self.__dict__.setdefault("_by_frame", {})
        if not held:
            for rid in sorted(self.rooms, key=_by_number):
                held.setdefault(self.space_of(rid), []).append(rid)
        return held.get(frame, [])

    def _members(self, frame):
        return self._checked("members", frame, lambda: self._members_of(frame))

    def _on_storey(self, frame, storey):
        held = self.__dict__.setdefault("_by_storey", {})
        if not held:
            for rid in self.rooms:
                held.setdefault((self.frame_of(rid), self.storey_of(rid)), []).append(rid)
        return held.get((frame, storey), [])

    def on_storey(self, frame, storey):
        return self._checked("on_storey", "%s|%d" % (frame, storey), lambda: self._on_storey(frame, storey))

    def edge_point(self, rid, side):
        left, top, w, h = self.rect_of(rid)
        hx, hy = OFFSETS[side] if 0 <= side < 4 else (1.0, 0.0)
        reach = math.inf
        if abs(hx) > 0.0001:
            reach = min(reach, w * 0.5 / abs(hx))
        if abs(hy) > 0.0001:
            reach = min(reach, h * 0.5 / abs(hy))
        reach *= CELL
        on_land = self.land_holds(rid)
        fx, fy = (left + w * 0.5) * CELL, (top + h * 0.5) * CELL
        rim = self.plate_rim(rid) if on_land else None
        if rim:
            (fx, fy), radii = rim
            reach = min(reach - RIM_INSET, plate_rim.radius_toward(radii, math.atan2(hy, hx)) - RIM_INSET)
        else:
            reach -= EDGE_INSET
        x, z = fx + hx * max(reach, 0.0), -(fy + hy * max(reach, 0.0))
        return x, self.at(x, z) if on_land else self.stand_height(rid), z

    def plate_rim(self, rid):
        plate = self.plate(rid)
        if isinstance(plate, dict) and "c" in plate and len(plate.get("rim") or []) == plate_rim.BEARINGS:
            return (float(plate["c"][0]) * CELL, float(plate["c"][1]) * CELL), plate["rim"]
        return None


IDENTITY = v32.IDENTITY + (0.0, 0.0, 0.0)
UP = (0.0, 1.0, 0.0)


def token_prefix(kind, stage):
    return baked_layout.kind_of(kind, stage) + ":"


STATE_ROOM = "layout_state.%s:" % baked_layout.ROOM
STATE_GROUND = "layout_state.%s:" % baked_layout.GROUND


def _state_part(value, name):
    from bake.layout_py.godot_values import GodotObject
    if isinstance(value, GodotObject):
        return value.props.get(name)
    return value.get(name) if isinstance(value, dict) else None


def state_plain(value, held=None):
    from bake.layout_py import godot_values as gv
    held = {} if held is None else held
    if isinstance(value, (gv.GodotObject, dict, list)):
        if id(value) in held:
            return held[id(value)]
    if isinstance(value, gv.GodotObject):
        made = held[id(value)] = {}
        made.update((name, state_plain(part, held)) for name, part in value.props.items())
        return made
    if isinstance(value, dict):
        made = held[id(value)] = {}
        made.update((tuple(key) if isinstance(key, tuple) else key, state_plain(part, held)) for key, part in value.items())
        return made
    if isinstance(value, (gv.PackedVector2Array, gv.PackedVector3Array, gv.PackedColorArray)):
        return [float(n) for item in value for n in item]
    if isinstance(value, list):
        made = held[id(value)] = []
        made.extend(state_plain(part, held) for part in value)
        return made
    if isinstance(value, tuple) and not isinstance(value, gv.Opaque):
        return list(value)
    return value


def transform_of(v):
    return tuple(v32.r(n) for n in v[0:12])


def transform_point(t, p):
    return v32.transform_xform(t, p)


def rects_overlap(a, b):
    return min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0]) > RECT_EPSILON and min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1]) > RECT_EPSILON


def rect_cells(rect, storey):
    cells = [(x, y, storey) for y in range(math.floor(rect[1] + 0.5 + RECT_EPSILON), math.ceil(rect[1] + rect[3] + 0.5 - RECT_EPSILON))
             for x in range(math.floor(rect[0] + 0.5 + RECT_EPSILON), math.ceil(rect[0] + rect[2] + 0.5 - RECT_EPSILON))]
    return cells or [(math.floor(rect[0] + rect[2] * 0.5 + 0.5), math.floor(rect[1] + rect[3] * 0.5 + 0.5), storey)]


def _by_number(rid):
    return (0, int(rid)) if rid.isdigit() else (1, rid)
