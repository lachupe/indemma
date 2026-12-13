"""The reads of a laid-out map that paths and water make (MapLayout's accessors, RectIndex, GroundHeight's floor reads,
SpaceNesting.holes), over the layout state a boundary dump holds. Rect2 and Vector2 are float32 tuples (bake.ways.vec32): a value
that enters a vector or a rect is rounded to float32, a GDScript float local stays a double.

A branch the state of the layout dumps never takes (a fine land source, a realised room's baked floor, rooms of two spaces drawn in
one frame) raises Unported, never answers by another rule."""
from __future__ import annotations

import math

from bake.layout_py.godot_values import Vector2, Vector3i
from bake.shared import vocab
from bake.ways import vec32 as v32

WORLD = ""
SIDES = ("west", "north", "east", "south")
OFFSETS = (Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0))
VERTICAL = ("up", "down")
TOWN_TERRAIN = ("CITY", "INDOORS", "ROAD")
SETTLED_TERRAIN = ("CITY",)
SETTLED_ICONS = ("town", "village")
SETTLE_REACH = 2
RECT_EPSILON = 0.001
BESIDE_GAP = 0.02
BESIDE_OVERLAP = 0.25
LEVEL_HEIGHT = 4.6
SOURCE_NONE, SOURCE_SAMPLER, SOURCE_FINE = 0, 1, 2
NO_ROOMS = ()
ONE = (1.0, 1.0)


class Unported(NotImplementedError):
    pass


def floori(value):
    return math.floor(value)


def ceili(value):
    return math.ceil(value)


def rect_end(rect):
    return v32.end(rect)


def rects_overlap(a, b):
    ax, ay = rect_end(a)
    bx, by = rect_end(b)
    return min(ax, bx) - max(a[0], b[0]) > RECT_EPSILON and min(ay, by) - max(a[1], b[1]) > RECT_EPSILON


def cell_rect(cell):
    return (v32.r(cell[0] - 0.5), v32.r(cell[1] - 0.5), 1.0, 1.0)


def cell_at(point, storey):
    return Vector3i(floori(point[0] + 0.5), floori(point[1] + 0.5), storey)


def rect_cells(rect, storey):
    ex, ey = rect_end(rect)
    cells = []
    for y in range(floori(rect[1] + 0.5 + RECT_EPSILON), ceili(ey + 0.5 - RECT_EPSILON)):
        for x in range(floori(rect[0] + 0.5 + RECT_EPSILON), ceili(ex + 0.5 - RECT_EPSILON)):
            cells.append(Vector3i(x, y, storey))
    if not cells:
        cells.append(cell_at(v32.center(rect), storey))
    return cells


def side_strip(rect, side):
    ex, ey = rect_end(rect)
    r = v32.r
    if side == 0:
        return (r(rect[0] - BESIDE_GAP), rect[1], r(BESIDE_GAP), rect[3])
    if side == 1:
        return (rect[0], ey, rect[2], r(BESIDE_GAP))
    if side == 2:
        return (ex, rect[1], r(BESIDE_GAP), rect[3])
    return (rect[0], r(rect[1] - BESIDE_GAP), rect[2], r(BESIDE_GAP))


def overlap_along(rect, other, side):
    ex, ey = rect_end(rect)
    ox, oy = rect_end(other)
    if side % 2 == 0:
        return max(rect[1], other[1]), min(ey, oy)
    return max(rect[0], other[0]), min(ex, ox)


def stands_across(rect, other, side):
    if not v32.intersects(other, side_strip(rect, side)):
        return False
    low, high = overlap_along(rect, other, side)
    shorter = min(rect[3], other[3]) if side % 2 == 0 else min(rect[2], other[2])
    return high - low >= min(BESIDE_OVERLAP, shorter * 0.5) - 0.0001


def expand_to(rect, point):
    begin_x, begin_y = rect[0], rect[1]
    end_x, end_y = rect_end(rect)
    if point[0] < begin_x:
        begin_x = point[0]
    if point[1] < begin_y:
        begin_y = point[1]
    if point[0] > end_x:
        end_x = point[0]
    if point[1] > end_y:
        end_y = point[1]
    return begin_x, begin_y, v32.r(end_x - begin_x), v32.r(end_y - begin_y)


def same_band_by(a, b):
    return abs(a - b) < LEVEL_HEIGHT * 0.5


class LayoutReads:
    def __init__(self, layout):
        self.layout = layout
        self.rooms = layout.rooms
        self.frames = layout.frames
        self.rects = layout.rects
        self.places = layout.places
        self.lifted = layout.lifted
        self.land = layout.land
        self.claimed = layout.claimed
        self.doors = layout.doors
        self.world_cells = layout._world_cells
        self.water_terrain = frozenset(vocab.terrain("water"))
        self._rect, self._beside, self._holes = {}, {}, None
        if layout.ground.land.source == SOURCE_FINE:
            raise Unported("a fine land source")
        if layout.land.sampler.kind != "callable" or layout.land.sampler.text != "null::null":
            raise Unported("a layout with a land sampler")

    def frame_of(self, rid):
        frames = self.frames
        if not frames.frame_of:
            return WORLD
        realised = self.rects.realised
        if realised and rid in realised:
            return realised[rid]
        return frames.frame_of.get(rid, WORLD)

    def space_of(self, rid):
        frame_of = self.frames.frame_of
        return frame_of.get(rid, WORLD) if frame_of else WORLD

    def realised(self, rid):
        return bool(self.rects.realised) and rid in self.rects.realised

    def cell_of(self, rid):
        local = self.places.local
        if local and rid in local:
            return local[rid]
        p = self.rooms[rid]["map_position_enu"]
        return Vector3i(int(p[0]), int(p[1]), int(p[2]))

    def storey_of(self, rid):
        return self.cell_of(rid)[2]

    def rooms_at(self, frame, cell):
        if frame == WORLD:
            return self.world_cells.get(cell, NO_ROOMS)
        cells = self.frames.cells
        if frame not in cells:
            return NO_ROOMS
        return cells[frame].get(cell, NO_ROOMS)

    def index_of(self, frame):
        if frame == WORLD:
            return self.world_cells
        return self.frames.cells.get(frame, {})

    def centre_of(self, rid):
        centres = self.rects.centres
        if rid in centres:
            return tuple(centres[rid])
        cell = self.cell_of(rid)
        return float(cell[0]), float(cell[1])

    def dims_of(self, rid):
        return tuple(self.rects.sizes.get(rid, ONE))

    def rect_of(self, rid):
        kept = self._rect.get(rid)
        if kept is None:
            size = self.dims_of(rid)
            x, y = v32.sub(self.centre_of(rid), v32.mul(size, 0.5))
            kept = self._rect[rid] = (x, y, size[0], size[1])
        return kept

    def authored_rect(self, rid):
        authored = self.rects.authored
        if rid not in authored:
            return self.rect_of(rid)
        entry = authored[rid]
        cell = entry["cell"]
        centre = tuple(entry["centre"]) if isinstance(entry["centre"], Vector2) else (float(cell[0]), float(cell[1]))
        size = tuple(entry["size"]) if isinstance(entry["size"], Vector2) else ONE
        x, y = v32.sub(centre, v32.mul(size, 0.5))
        return x, y, size[0], size[1]

    def authored_cell(self, rid):
        authored = self.rects.authored
        if rid in authored:
            return authored[rid]["cell"]
        return self.cell_of(rid)

    def rect_in(self, rid, frame):
        realised = self.rects.realised
        if realised and rid in realised and frame != realised[rid]:
            return self.authored_rect(rid)
        return self.rect_of(rid)

    def scale_of(self, rid):
        scales = self.rects.scales
        if rid in scales:
            return scales[rid]
        if self.inside_instance(rid):
            return 1.0
        size = self.dims_of(rid)
        return min(1.0, math.sqrt(size[0] * size[1]))

    def inside_instance(self, rid):
        space = self.space_of(rid)
        return space != WORLD and rid not in self.rects.realised and not self.miniature_space(space)

    def front_way(self, space):
        return self.doors.front_ways.get(space, {})

    def miniature_space(self, space):
        if space == WORLD or space not in self.frames.spaces:
            return False
        record = self.frames.spaces[space]
        front = self.front_way(space)
        return str(record.get("display", "")) == "miniature" and bool(str(front.get("room", ""))) and str(front.get("dir", "")) not in VERTICAL

    def in_open_space(self, rid):
        space = self.space_of(rid)
        return space != WORLD and space in self.frames.spaces and bool(self.frames.spaces[space].get("open", False))

    def drawn_frame(self, space):
        frame = space
        groups = self.frames.groups
        if frame in groups:
            frame = groups[frame]["parent"]
        steps = 0
        while frame != WORLD and self.miniature_space(frame) and steps < 64:
            frame = self.frames.spaces[frame]["parent"]
            steps += 1
        return frame

    def space(self, space):
        if space in self.frames.spaces:
            return self.frames.spaces[space]
        return self.frames.groups.get(space, {})

    def terrain_of(self, rid):
        fields = self.rooms[rid].get("fields", {})
        return str(fields["terrain"][0]) if "terrain" in fields else "FIELD"

    def water(self, rid):
        return self.terrain_of(rid) in self.water_terrain

    def deathtrap(self, rid):
        return "DEATHTRAP" in self.rooms[rid]["fields"].get("loadflag", ())

    def covered(self, frame, cell):
        return cell in self.claimed.cells.get(frame, {})

    def is_deck(self, rid):
        return rid in self.land.decks and not self.river_under(rid)

    def river_under(self, bridge):
        for rid, under in self.land.under.items():
            if str(under[0]) == bridge:
                return rid
        return ""

    def side_doors_of(self, rid):
        at = self.doors.side_doors.get(rid, {})
        return {side: door for side, door in at.items() if not bool(door.get("marker", False))}

    def fronts_from(self, rid):
        return self.frames.fronts_from.get(rid, ())

    def same_band(self, a, b):
        lifts = self.lifted.lifts
        if not lifts:
            return True
        la, lb = lifts.get(a, 0.0), lifts.get(b, 0.0)
        if la == lb:
            return True
        return abs(la - lb) < LEVEL_HEIGHT * 0.5 * min(self.scale_of(a), self.scale_of(b))

    def raise_of(self, rid):
        lifts = self.lifted.lifts
        if lifts and rid in lifts:
            return lifts[rid]
        elevation = self.land.elevation
        if not elevation:
            return 0.0
        return elevation.get(rid, 0.0)

    def seated_floor(self, rid):
        if not self.realised(rid):
            return math.nan
        drawn = self.space(self.space_of(rid)).get("drawn")
        return float(drawn["ground"]) + self.raise_of(rid) if isinstance(drawn, dict) else math.nan

    def room_floor(self, rid):
        stood = self.seated_floor(rid)
        return 0.0 + self.raise_of(rid) if math.isnan(stood) else stood

    def beside(self, rid, side):
        key = rid, side
        kept = self._beside.get(key)
        if kept is None:
            kept = self._beside[key] = self._beside_body(rid, side)
        return kept

    def _beside_body(self, rid, side):
        frames, places, rects = self.frames, self.places, self.rects
        if not frames.frame_of and not places.local and not rects.sizes and not rects.centres:
            p = self.rooms[rid]["map_position_enu"]
            return self.layout.cells.get(Vector3i(int(p[0]), int(p[1]), int(p[2])) + OFFSETS[side], [])
        index = self.index_of(self.frame_of(rid))
        rect = self.rect_of(rid)
        found = []
        banded = bool(self.lifted.lifts)
        for cell in rect_cells(side_strip(rect, side), self.storey_of(rid)):
            if cell not in index:
                continue
            for room in index[cell]:
                other = self.rect_of(room)
                if room != rid and room not in found and stands_across(rect, other, side) and (not banded or self.same_band(rid, room)) \
                        and (not banded or not rects_overlap(rect, other)):
                    found.append(room)
        return found

    def is_free(self, rect, frame, storey):
        index = self.index_of(frame)
        if not index:
            return True
        for cell in rect_cells(rect, storey):
            if cell not in index:
                continue
            for room in index[cell]:
                if rects_overlap(self.rect_in(room, frame), rect):
                    return False
        return True

    def taken_by(self, rect, frame, storey, except_=()):
        found = []
        index = self.index_of(frame)
        if not index:
            return found
        for cell in rect_cells(rect, storey):
            if cell not in index:
                continue
            for room in index[cell]:
                if room not in found and room not in except_ and rects_overlap(self.rect_in(room, frame), rect):
                    found.append(room)
        return found

    def cell_free(self, frame, cell):
        if not self.is_free(cell_rect(cell), frame, cell[2]):
            return False
        if cell in self.doors.side_cells.get(frame, {}):
            return False
        return frame not in self.claimed.cells or cell not in self.claimed.cells[frame]

    def stair_across(self, origin, target, side):
        if side < 0 or side > 3:
            return False
        frame = self.frame_of(origin)
        if frame == WORLD or self.frame_of(target) != frame or self.realised(origin) or self.realised(target):
            return False
        if abs(self.storey_of(target) - self.storey_of(origin)) != 1:
            return False
        return stands_across(self.rect_of(origin), self.rect_of(target), side)

    def front_step(self, space, origin, target):
        front = self.front_way(space)
        return bool(front) and origin == str(front["room"]) and target == str(front["to"])

    def main_door(self, origin, target):
        for space in (self.space_of(target), self.space_of(origin)):
            if self.front_step(space, origin, target) or self.front_step(space, target, origin):
                return True
        return False

    def adjacent(self, origin, target, side):
        if self.frame_of(origin) != self.frame_of(target):
            return False
        if target in self.beside(origin, side):
            return True
        if self.stair_across(origin, target, side):
            return True
        if self.space_of(origin) == self.space_of(target):
            return False
        if self.main_door(origin, target):
            return True
        if (self.in_open_space(origin) or self.in_open_space(target)) \
                and tuple(a - b for a, b in zip(self.authored_cell(target), self.authored_cell(origin))) == tuple(OFFSETS[side]):
            return True
        raise Unported("RectIndex.drawn_across: rooms of two spaces in one frame")

    def mmapper_cell(self, rid):
        p = self.rooms[rid]["map_position_enu"]
        return Vector3i(int(p[0]), int(p[1]), int(p[2]))

    def settled(self, cell, frame):
        city = 0
        claims = self.claimed.cells.get(frame, {})
        for dx in range(-SETTLE_REACH, SETTLE_REACH + 1):
            for dy in range(-SETTLE_REACH, SETTLE_REACH + 1):
                near = Vector3i(cell[0] + dx, cell[1] + dy, cell[2])
                for room in self.rooms_at(frame, near):
                    if self.terrain_of(room) in SETTLED_TERRAIN:
                        city += 1
                        if dx == 0 and dy == 0 or city >= 2:
                            return True
                claimed = claims.get(near)
                if claimed is not None and str(self.space(str(claimed)).get("icon", "")) in SETTLED_ICONS:
                    return True
        return False

    def house_model(self, space):
        record = self.frames.spaces.get(space)
        return isinstance(record, dict) and bool(record.get("entry", {}).get("house_model", False))

    def left_for_another_frame(self, frame, rid):
        space = self.space_of(rid)
        if space == frame:
            return False
        return self.drawn_frame(space) != frame and self.frame_of(rid) != frame

    def holes(self, frame):
        if frame in self.claimed.holes:
            return list(self.claimed.holes[frame])
        spaces = self.frames.spaces
        candidates = {}
        if frame != WORLD and str(spaces.get(frame, {}).get("icon", "")) == "ship":
            return []
        if frame == WORLD:
            for space, record in spaces.items():
                if record["parent"] == WORLD and not self.house_model(space):
                    for rid in record["claimed"]:
                        if self.left_for_another_frame(frame, rid):
                            candidates[self.mmapper_cell(rid)] = True
        elif frame in spaces and not self.house_model(frame):
            for rid in spaces[frame]["claimed"]:
                if self.left_for_another_frame(frame, rid):
                    candidates[self.mmapper_cell(rid)] = True
        packed, packed_storeys = [], []
        for group, record in self.frames.groups.items():
            if self.drawn_frame(group) != frame:
                continue
            members = record["members"]
            if not members:
                continue
            bounds = self.rect_of(str(members[0]))
            for rid in members:
                bounds = v32.merge(bounds, self.rect_of(str(rid)))
            packed.append(bounds)
            packed_storeys.append(self.storey_of(str(members[0])))
        found = []
        ground = 0 if frame == WORLD else int(self.space(frame).get("front_level", 0))
        for cell in candidates:
            if self.rooms_at(frame, cell) or self.covered(frame, cell):
                continue
            in_group = False
            for index in range(len(packed)):
                in_group = in_group or (packed_storeys[index] == cell[2] and v32.has_point(packed[index], (float(cell[0]), float(cell[1]))))
            if in_group:
                continue
            flanks = 0
            for side in range(4):
                beyond = Vector3i(cell[0] + OFFSETS[side][0], cell[1] + OFFSETS[side][1], cell[2] + OFFSETS[side][2])
                if self.covered(frame, beyond):
                    flanks += 1
                    continue
                for rid in self.rooms_at(frame, beyond):
                    if str(self.rooms[rid]["fields"].get("terrain", [""])[0]) in TOWN_TERRAIN:
                        flanks += 1
                        break
            if flanks >= 2 and not cell[2] < ground and self.settled(cell, frame):
                found.append(cell)
        found.sort()
        return found
