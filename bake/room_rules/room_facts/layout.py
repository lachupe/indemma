"""The layout as the room rules read it: the `layout_room` pieces (bake/layout_rooms/transform_layout_rooms.py), one a room, read back.

A piece (schema 1): frame, space, family and walls (of the space: its family, the walls its entry states), parents (the space's frames out to the world), group, cell [x, y, storey],
centre [x, y] and size [w, h] (the rect in its frame, in cells), own_size (true where the layout holds a size of the room's own, RoomRects.sizes;
absent otherwise: RectIndex.door_local() cuts a side in stretches only then), scale, realised, floor (the floor's height over its storey), beside
[4][rooms], around [8][rooms] (the cells round it in its frame, rows south to north, west to east, the room's own left out), side_door
[4] and inner_footprint [4] (bool), door_only [4] and outer_portal [4] (a space id or ""), side_models [sides], incoming [rooms], steps
{direction: {target: {adjacent, rise}}}, paths [{from, to, pivot, dir, kind, river, enter_side, crossings [[x, y, side, offset]]}],
under [rooms] (taken under its rect a storey down), level [[room, floor]] (taken beside it on its storey); the land the layout decided:
deck_over (the river a deck or bridge stands over), under_bridge (the bridge over this river room), river_under (the river under this
bridge), deck_banks [2] (a deck's banks), flow [x, y] (the water's flow through the room, WaterFlow); by_cell (its floor follows the
world's cells), cell_rooms [9] (the room on each ground cell round it, rows south to north... as GroundEdges.cell_room(): south -1..1
outer, east -1..1 inner, the room itself in the middle, "" for none); settlement {space, members, front, claimed} (the patch or
enclosed space it stands in, Settlements.settlement_of(), as the layout holds it; {} in the world)."""
from __future__ import annotations

WORLD = ""
GRID_SIZE = 16.0
UNDER = "UNDER"
SPACE = "space"
CORNER_CLEAR = 0.5


class NoWayKind(ValueError):
    pass


class Layout:
    WORLD = WORLD

    def __init__(self, rooms, paths_drawn=True, has_elevation=False, spaces=None):
        from bake.room_rules.room_facts.reads import Tracked
        self.rooms = Tracked(rooms)
        self.paths_drawn = paths_drawn
        self.has_elevation = has_elevation
        self.spaces = spaces or {}
        self.framed_sides = {}
        self._spaces = None
        self._frames = None

    def of(self, rid):
        return self.rooms.get(rid) or {}

    def frame_of(self, rid):
        return self.of(rid).get("frame", WORLD)

    def space_of(self, rid):
        return self.of(rid).get("space", WORLD)

    def family_of(self, space):
        for rid in self.space_rooms(space):
            return dict.__getitem__(self.rooms, rid).get("family", "")
        return ""

    def space_walls(self, rid):
        return str(self.of(rid).get("walls", ""))

    def space_rooms(self, space):
        from bake.room_rules.room_facts.reads import room_token, touch
        if self._spaces is None:
            self._spaces = {}
            for rid in sorted(self.rooms):
                self._spaces.setdefault(dict.__getitem__(self.rooms, rid).get("space", WORLD), []).append(rid)
        if space != WORLD:
            touch(room_token(SPACE, space))
        return self._spaces.get(space, [])

    def frame_rooms(self, frame):
        from bake.room_rules.room_facts.reads import room_token, touch
        if self._frames is None:
            self._frames = {}
            for rid in sorted(self.rooms):
                self._frames.setdefault(dict.__getitem__(self.rooms, rid).get("frame", WORLD), []).append(rid)
        if frame != WORLD:
            touch(room_token(SPACE, frame))
        return self._frames.get(frame, [])

    def frames(self):
        self.frame_rooms(WORLD)
        return [frame for frame in self._frames if frame != WORLD]

    def space(self, space):
        from bake.room_rules.room_facts.reads import room_token, touch
        touch(room_token(SPACE, space))
        return self.spaces.get(space) or {}

    def authored_storey(self, rid):
        view = self.of(rid)
        return int(view.get("authored_storey", self.cell_of(rid)[2]))

    def grounds_differ(self, rid):
        return bool(self.of(rid).get("grounds_differ", False))

    def cell_of(self, rid):
        return tuple(self.of(rid).get("cell", (0, 0, 0)))

    def storey_of(self, rid):
        return self.cell_of(rid)[2]

    def own_size(self, rid):
        return bool(self.of(rid).get("own_size", False))

    def scale_of(self, rid):
        return float(self.of(rid).get("scale", 1.0))

    def beside(self, rid, side):
        found = self.of(rid).get("beside")
        return list(found[side]) if found else []

    def beside_stamp(self):
        return None

    def around(self, rid):
        return self.of(rid).get("around") or [[] for _ in range(8)]

    def realised(self, rid):
        return bool(self.of(rid).get("realised", False))

    def never_raised(self, rid):
        return self.frame_of(rid) == WORLD and self.storey_of(rid) == 0 and not self.realised(rid)

    def floor(self, rid):
        return float(self.of(rid).get("floor", 0.0))

    def framed(self, rid, side):
        return bool(self.framed_sides.get(rid, 0) >> side & 1)

    def side_door(self, rid, side):
        found = self.of(rid).get("side_door")
        return bool(found[side]) if found else False

    def door_only(self, rid, side):
        found = self.of(rid).get("door_only")
        return found[side] if found else ""

    def outer_portal(self, rid, side):
        found = self.of(rid).get("outer_portal")
        return found[side] if found else ""

    def inner_footprint(self, rid, side):
        found = self.of(rid).get("inner_footprint")
        return bool(found[side]) if found else False

    def raised_face(self, rid, side):
        found = self.of(rid).get("raised_face")
        return bool(found[side]) if found else False

    def portals(self, rid):
        return self.of(rid).get("portals") or []

    def portal_dirs(self, rid):
        return [str(found.get("dir", "")) for found in self.portals(rid)]

    def eased(self, rid, other):
        return other in (self.of(rid).get("eased") or ())

    def fall_cell(self, rid):
        return bool(self.of(rid).get("fall_cell", False))

    def stands(self, rid):
        return bool(self.of(rid).get("stands", False))

    def way(self, rid, direction):
        said = (self.of(rid).get("ways") or {}).get(direction)
        if not said or not said.get("kind"):
            raise NoWayKind("room %s: its way %s has no kind in the layout's record (bake/layout_rooms/layout_emit.py `ways`)" % (rid, direction))
        return dict(said)

    def house(self, rid):
        return list(self.of(rid).get("house", ()))

    def house_key(self, rid):
        return str(self.of(rid).get("house_key", ""))

    def keeps_inside(self, rid):
        return bool(self.of(rid).get("keeps_inside", False))

    def house_facing(self, rid):
        return self.of(rid).get("house_front") or {}

    def space_door_only(self, rid):
        return bool(self.of(rid).get("space_door_only", False))

    def legend_house(self, rid):
        return bool((self.of(rid).get("own_space") or {}).get("legend_house", False))

    def house_model(self, rid):
        return bool((self.of(rid).get("own_space") or {}).get("house_model", False))

    def edge_rooms(self, rid, side):
        return self.of(rid)["edge_rooms"][side]

    def front_way(self, rid):
        return self.of(rid).get("front_way") or {}

    def model_portal_dirs(self, rid):
        return [str(found.get("dir", "")) for found in self.portals(rid)
                if str(found.get("look", "")) == "model" and str(found.get("icon", "")) != "path"]

    def side_models(self, rid):
        return [int(s) for s in self.of(rid).get("side_models", ())]

    def incoming(self, rid):
        return list(self.of(rid).get("incoming", ()))

    def step(self, rid, direction, target):
        return ((self.of(rid).get("steps") or {}).get(direction) or {}).get(target) or {}

    def paths_touching(self, rid):
        return self.of(rid).get("paths") or [] if self.paths_drawn else []

    def under(self, rid):
        return list(self.of(rid).get("under", ()))

    def level(self, rid):
        return [tuple(pair) for pair in self.of(rid).get("level", ())]

    def land(self, rid):
        view = self.of(rid)
        return {"deck_over": view.get("deck_over", ""), "under_bridge": view.get("under_bridge", ""), "river_under": view.get("river_under", ""),
                "deck_banks": list(view.get("deck_banks", ())), "flow": list(view.get("flow", (0.0, 0.0)))}

    def by_cell(self, rid):
        return bool(self.of(rid).get("by_cell", False))

    def cell_rooms(self, rid):
        return list(self.of(rid).get("cell_rooms", ()))

    def under_bridge(self, rid):
        return str(self.of(rid).get("under_bridge", ""))

    def settlement(self, rid):
        return self.of(rid).get("settlement") or {}

    def spaces_round(self, rid):
        return [self.space_of(rid)] + list(self.of(rid).get("parents", ()))

    def frame_parents(self, rid):
        chain = self.spaces_round(rid)
        return chain[chain.index(self.frame_of(rid)) + 1:]

    def offset_on(self, rid, side, crossing, width):
        cx, cy = self.of(rid).get("centre", (0.0, 0.0))
        w, h = self.of(rid).get("size", (1.0, 1.0))
        across_ns = side % 2 == 1
        along = (float(crossing[0]) + crossing[3] - cx) if across_ns else -(float(crossing[1]) + crossing[3] - cy)
        half = (w if across_ns else h) * GRID_SIZE * 0.5
        reach = max(half - width * 0.5 - CORNER_CLEAR, 0.0)
        return min(max(along * GRID_SIZE, -reach), reach)
