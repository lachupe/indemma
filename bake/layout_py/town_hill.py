"""Which rooms of a town stand on the hillside its space states (bake/inputs/hillside_spec.py), how high their floors lie there, and which
rooms they meet, read over the layout state."""
from __future__ import annotations

from bake.inputs import hillside_spec
from bake.layout_py import ground_choice, map_layout, rect_index
from bake.shared import grid, keys
from bake.shared import relief_height as rm
from bake.shared import vec32 as v32

SIZE = rm.SIZE
SIDES = range(4)


def stated_in(layout, frame):
    record = layout.frames.spaces.get(frame)
    return record.get("entry", {}).get("hillside") if isinstance(record, dict) else None


def key_in(layout, rid, named):
    for key in (keys.room_key(rid, layout.rooms[rid].get("server_id")), keys.unserved_key(rid)):
        if key in named:
            return key
    return ""


def standing(layout, rid):
    """The room's (hillside, key) where it stands on one, else None."""
    if not layout.frames.frame_of or rid not in layout.rooms:
        return None
    stated = stated_in(layout, map_layout.frame_of(layout, rid))
    if not stated:
        return None
    key = key_in(layout, rid, stated["rooms"]) or key_in(layout, rid, stated.get("ramps", {}))
    return (hillside_spec.Hillside(stated), key) if key else None


def stands(layout, rid):
    return standing(layout, rid) is not None


def heights_at(layout, rid, points):
    """The heights of the room's floor at `points` (cells of its frame) over its own storey's level; None for a room on no hillside."""
    held = standing(layout, rid)
    if held is None:
        return None
    hill, key = held
    under = (map_layout.storey_of(layout, rid) - hill.storey) * grid.LEVEL_HEIGHT
    return [float(height) - under for height in hill.floor(key, [point[0] for point in points], [point[1] for point in points])]


def middle_height(layout, rid):
    heights = heights_at(layout, rid, [v32.center(map_layout.rect_of(layout, rid))])
    return None if heights is None else heights[0]


def height_toward(layout, rid, point):
    """The height of the room's floor at its own point nearest to `point`: where the way to a home beside it leaves the floor."""
    rect = map_layout.rect_of(layout, rid)
    end = v32.end(rect)
    heights = heights_at(layout, rid, [(min(max(point[0], rect[0]), end[0]), min(max(point[1], rect[1]), end[1]))])
    return None if heights is None else heights[0]


def stair(layout, rid):
    """The room's stated stair as the client draws it (bake/inputs/hillside_spec.py `stairs`): metres from the room's middle, x east
    and z south, heights over its storey's level; None for a room without one."""
    held = standing(layout, rid)
    if held is None or held[1] not in held[0].stairs:
        return None
    hill, key = held
    said = hill.stairs[key]
    middle = v32.center(map_layout.rect_of(layout, rid))
    under = (map_layout.storey_of(layout, rid) - hill.storey) * grid.LEVEL_HEIGHT

    def east(x):
        return v32.r((x - middle[0]) * grid.CELL_UNITS)

    def height(x):
        return v32.r(float(hill.height(x, said["stair"][0])) - under)

    return {"flights": [[east(f["from"]), east(f["to"]), height(f["from"]), height(f["to"]), int(f["treads"])] for f in said["flights"]],
            "landings": [[east(r["from"]), east(r["to"]), height(r["from"])] for r in said["landings"]],
            **{name: sorted(v32.r((middle[1] - y) * grid.CELL_UNITS) for y in said[name]) for name in ("stair", "kerb", "road")},
            "material": said["material"]}


def floor_grid(layout, rid, floor):
    """The room's floor as the grid of heights a room of the land has (GRID_COUNT each way over its own square), over `floor`."""
    cell = map_layout.cell_of(layout, rid)
    rect = map_layout.rect_of(layout, rid)
    middle = v32.center(rect)
    reach = rm.GRID_REACH
    points = [(middle[0] + i * rm.RELIEF_STEP / SIZE * rect[2], middle[1] - j * rm.RELIEF_STEP / SIZE * rect[3])
              for j in range(-reach, reach + 1) for i in range(-reach, reach + 1)]
    return [v32.r(cell[0] * SIZE), v32.r(-cell[1] * SIZE), v32.r(floor)] + [v32.r(height - floor) for height in heights_at(layout, rid, points)]


def side_gap(layout, rid, other, side):
    """How far the floor of `other` lies over that of `rid` in the middle of the line they share across `side`, where one of them stands on
    the hillside; None where neither does."""
    if not stands(layout, rid) and not stands(layout, other):
        return None
    rect, theirs = map_layout.rect_of(layout, rid), map_layout.rect_of(layout, other)
    shared = rect_index.overlap_along(rect, theirs, side)
    middle = (shared[0] + shared[1]) * 0.5
    end = v32.end(rect)
    point = ((rect[0], middle), (middle, end[1]), (end[0], middle), (middle, rect[1]))[side]
    level = []
    for room in (rid, other):
        heights = heights_at(layout, room, [point])
        floor = ground_choice.room_floor(layout, room) if heights is None else heights[0]
        level.append(floor + map_layout.storey_of(layout, room) * grid.LEVEL_HEIGHT)
    return level[1] - level[0]


def across_storeys(layout, rid, side):
    """The rooms of any storey of the room's frame whose rectangles lie along its side."""
    frame, rect = map_layout.frame_of(layout, rid), map_layout.rect_of(layout, rid)
    index = map_layout.index_of(layout, frame)
    strip = rect_index.rect_cells(rect_index.side_strip(rect, side), 0)
    found = []
    for storey in sorted({cell[2] for cell in index}):
        for cell in strip:
            for other in index.get((cell[0], cell[1], storey), ()):
                if other != rid and other not in found and rect_index.stands_across(rect, map_layout.rect_of(layout, other), side):
                    found.append(other)
    return found


def beside(layout, rid, side, level):
    """The rooms beside the room across `side`, given those of its storey (`level`): where one of two rooms stands on the hillside they meet
    where their floors meet in the middle of the line they share, whatever their storeys; two rooms off it as on any storey."""
    if not stated_in(layout, map_layout.frame_of(layout, rid)):
        return level
    kept = []
    for other in [*level, *(other for other in across_storeys(layout, rid, side) if other not in level)]:
        gap = side_gap(layout, rid, other, side)
        if other in level if gap is None else abs(gap) <= hillside_spec.FLOORS_MEET:
            kept.append(other)
    return kept


def besides(layout, rid):
    """beside() of the four sides where the hillside has a say in them (the room stands on it or beside a room that does), else None."""
    if not stated_in(layout, map_layout.frame_of(layout, rid)):
        return None
    if not stands(layout, rid) and not any(stands(layout, other) for side in SIDES for other in across_storeys(layout, rid, side)):
        return None
    return [[str(other) for other in map_layout.beside(layout, rid, side)] for side in SIDES]
