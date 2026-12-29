from __future__ import annotations

import json
import math
import os

from bake.layout_py import godot_math as gm
from bake.layout_py import ground_choice
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index, room_positions, rule_settings, space_ids, space_kind, space_nesting, space_schema, storeys
from bake.layout_py import town_hill, tree_trunk
from bake.layout_py.godot_values import Vector2, Vector2i, Vector3, Vector3i
from bake.layout_py.map_layout import HORIZONTAL, OFFSETS, WORLD, mmapper_cell, of_room
from bake.layout_py.overlay_schema import LAYOUT_NAMED, LAYOUT_OVER
from bake.room_rules.room_facts.sky import OPEN
from bake.shared import code_ran, grid
from bake.shared.common import PROJECT

TOWNS = os.path.join(PROJECT, "data", "house_kit", "plot_houses.json")
IN_WORLD_RULES = ("cave", "house", "enclosed")


def footprint_stated(entry):
    said = space_schema.said_fit(entry)
    return "cell_at" in said or "size" in said or bool(said.get("own", False))


def perch(record):
    return bool(record.get("found", {}).get("open", False)) and str(record.get("entry", {}).get("layout", "")) != LAYOUT_OVER


def cell_from(value):
    return Vector3i(int(value[0]), int(value[1]), int(value[2]))


def frame_numbers(layout, record):
    stored = record.get("entry", {}).get("frame")
    if isinstance(stored, dict) and space_ids.valid_frame(stored):
        frame = {"base": cell_from(stored["base"])}
        if perch(record):
            frame["toward"] = cell_from(stored.get("toward", [1, 0, 0]))
        return frame
    seed = str(record.get("frame_seed", ""))
    return seed_frame(layout, record, seed if seed in layout.rooms else space_schema.front_into(record))


def seed_frame(layout, record, room):
    members = record.get("members", [])
    if room not in layout.rooms:
        if not members:
            return {"base": Vector3i(0, 0, 0)}
        room = str(members[0])
    base = mmapper_cell(layout, room)
    if not perch(record):
        return {"base": base}
    toward = Vector3i(1, 0, 0)
    for other in members:
        if str(other) == room:
            continue
        there = mmapper_cell(layout, str(other))
        dx, dy = there.x - base.x, there.y - base.y
        if abs(dy) > abs(dx):
            toward = Vector3i(0, 1 if dy > 0 else -1, 0)
        elif dx != 0:
            toward = Vector3i(1 if dx > 0 else -1, 0, 0)
        break
    return {"base": base, "toward": toward}


def most_common(counts):
    best = ""
    most = -1
    for key in sorted(counts):
        if int(counts[key]) > most:
            best = str(key)
            most = int(counts[key])
    return best


def tried_in_world(record):
    entry = record["entry"]
    return str(record.get("origin", "")) == "rule" and str(record.get("rule", "")) in IN_WORLD_RULES \
        and not space_schema.says_display(entry) and "scale" not in entry and not footprint_stated(entry)


def cave(record):
    return rect_index.delving(record) or str(record.get("rule", "")) == "cave"


def _beside(cell, side):
    step = OFFSETS[side]
    return Vector3i(cell.x + step.x, cell.y + step.y, cell.z + step.z)


def stands_in_world(layout, record, holder):
    if not tried_in_world(record) or record.get("parent", WORLD) != WORLD:
        return False
    members = record["members"]
    if not members or len(members) != len(record["claimed"]):
        return False
    front = record["front"]
    front_room = str(front.get("room", ""))
    if not front_room or front_room in holder or str(front.get("dir", "")) not in HORIZONTAL:
        return False
    storey = mmapper_cell(layout, front_room).z
    entrance = str(front.get("to", ""))
    if entrance not in record["members"] \
            or mmapper_cell(layout, entrance) != _beside(mmapper_cell(layout, front_room), HORIZONTAL.index(str(front["dir"]))):
        return False
    mine = {str(room): True for room in members}
    taken = {}
    for room in mine:
        cell = mmapper_cell(layout, room)
        if room in layout.places.hand:
            return False
        if cell.z != storey or cell in taken or len(layout.cells.get(cell, [])) != 1:
            return False
        taken[cell] = True
        for side in range(4):
            for target in of_room(layout, room, HORIZONTAL[side]):
                if str(target) in mine and mmapper_cell(layout, str(target)) != _beside(cell, side):
                    return False
    ground = {entrance: True}
    reach = [entrance]
    while reach:
        at = reach.pop()
        for direction in HORIZONTAL:
            for target in of_room(layout, at, direction):
                if str(target) in mine and str(target) not in ground:
                    ground[str(target)] = True
                    reach.append(str(target))
    low_x = low_y = 1 << 30
    high_x = high_y = -(1 << 30)
    for room in ground:
        cell = mmapper_cell(layout, room)
        low_x, low_y = min(low_x, cell.x), min(low_y, cell.y)
        high_x, high_y = max(high_x, cell.x), max(high_y, cell.y)
    if str(record.get("rule", "")) == "enclosed":
        cells = rule_settings.of(layout).model_cells
        if high_x - low_x >= cells or high_y - low_y >= cells:
            return False
    for x in range(low_x, high_x + 1):
        for y in range(low_y, high_y + 1):
            for other in layout.cells.get(Vector3i(x, y, storey), []):
                if str(other) not in mine:
                    return False
    return not cave(record)

LEGEND_HOUSE = 1.0
STANDING_CLEAR = 1.0
FULL_FIT = 1.0 - 0.0001
FOREST_GROUND = ("FOREST", "BRUSH")
STACKED = "stacked storeys"
OVER_STOREYS = "over storeys"


def _find(values, value):
    return values.index(value) if value in values else -1


def _rx(key):
    from bake.room_rules.room_facts import words
    return words.rx(key)


@code_ran.memo()
def towns():
    with open(TOWNS, encoding="utf-8") as handle:
        return set(json.load(handle).get("towns", {}))


def legend_garden(layout, record):
    record.pop("legend_garden", None)
    if not space_schema.legend_house(record) or str(record.get("door_look", "")) != "garden":
        return
    front = space_schema.front_room(record)
    parent = ml.frame_of(layout, front) if front else str(record.get("parent", WORLD))
    if parent in towns():
        record["legend_garden"] = True


def place_spaces(layout, space_types, sky, grown=None):
    frames = layout.frames
    frames.props["order"] = placing_order(layout)
    layout.fit_answers.clear()
    hillside_homes = []
    for id in frames.order:
        record = frames.spaces[id]
        site_type = (space_types or {}).get(id, "")
        describe(layout, record, site_type)
        place(layout, record, sky, hillside_homes)
        tree_trunk.stand(layout, record)
        legend_placed(record)
        legend_garden(layout, record)
        take_kind(record, str(record.get("display", "")), site_type)
        start = str(ml.front_way(layout, id).get("room", ""))
        if start != "":
            frames.fronts_from.setdefault(start, []).append(id)
            if record["display"] != "hidden":
                frames.children.setdefault(record["parent"], []).append(id)
    for frame in frames.children:
        frames.children[frame].sort()
    stand_spaces(layout)
    from bake.layout_py import room_words_size, space_doors
    room_words_size.keep_clear(layout, grown or {})
    space_doors.place_side_doors(layout)
    from bake.layout_py import layout_seat
    layout_seat.realise(layout)
    for record in hillside_homes:
        place(layout, record, sky)
        legend_placed(record)
        legend_garden(layout, record)
    if hillside_homes:
        homes = {record["id"] for record in hillside_homes}
        stand_spaces(layout, changed=homes.copy())
        space_doors.list_portals(layout, only=homes)
    space_doors.write_way_fronts(layout)


def placing_order(layout):
    spaces = layout.frames.spaces
    depths = {}
    stated = {}
    rooms = {}
    for id in spaces:
        depths[id] = space_nesting.depth_of(layout, id)
        stated[id] = footprint_stated(spaces[id]["entry"])
        rooms[id] = len(spaces[id]["members"])

    def before(a, b):
        if depths[a] != depths[b]:
            return depths[a] < depths[b]
        if stated[a] != stated[b]:
            return stated[a]
        if rooms[a] != rooms[b]:
            return rooms[a] > rooms[b]
        return space_schema.precedes(layout, str(a), str(b))

    return gm.sorted_by(list(spaces.keys()), before)


def counted_rooms(layout, record):
    entry = record["entry"]
    if str(entry.get("layout", "")) != LAYOUT_NAMED:
        return list(record["members"])
    takers = {str(id): True for id in entry.get("taken_by", [])}
    held = {room: True for room in record["members"]}
    away = {}
    for room in record["claimed"]:
        if room not in held:
            away[room] = ml.WORLD
    if away:
        for id, other in layout.frames.spaces.items():
            if id == record["id"]:
                continue
            for room in other.get("members", []):
                if room in away:
                    away[room] = id
    counted = []
    for room in record["claimed"]:
        if room in held or away[room] in takers or not nested_in(layout, away[room], record["id"]):
            counted.append(room)
    return counted


def nested_in(layout, inner, outer):
    seen = {}
    up = inner
    spaces = layout.frames.spaces
    while up != ml.WORLD and up not in seen and up in spaces:
        seen[up] = True
        up = str(spaces[up].get("parent", ml.WORLD))
        if up == outer:
            return True
    return False


def stated_fit(layout, entry, front_room):
    stated = space_schema.said_fit(entry)
    if "cell_at" not in stated:
        return stated
    at = stated.pop("cell_at")
    if "at" in stated:
        return stated
    if front_room in layout.rooms:
        centre = ml.centre_of(layout, front_room)
        stated["at"] = [(float(at[0]) - float(centre[0])) * grid.CELL_UNITS, (float(at[1]) - float(centre[1])) * grid.CELL_UNITS]
    return stated


def hand_footprint(stated, found):
    result = dict(found)
    if "at" in stated:
        result["at"] = gm.v2(float(stated["at"][0]), float(stated["at"][1]))
    if "size" in stated:
        result["size"] = gm.v2(float(stated["size"][0]), float(stated["size"][1]))
    if "facing" in stated:
        result["facing"] = float(stated["facing"])
    result["by_hand"] = bool(stated)
    return result


def over_open_ground(layout, frame, cell, sky):
    return over_open_plot(layout, frame, rect_index.cell_rect(cell), cell[2], sky)


def over_open_plot(layout, frame, plot, storey, sky):
    below = ml.taken_by(layout, plot, frame, storey - 1)
    if any(sky.look_sky(room) == OPEN for room in below):
        return True
    hillside = town_hill.stated_in(layout, frame)
    if not hillside or not hillside.get("ramps"):
        return False
    for level in sorted({at[2] for at in ml.index_of(layout, frame)}):
        for room in ml.taken_by(layout, plot, frame, level):
            held = town_hill.standing(layout, room)
            if not held or sky.look_sky(room) != OPEN:
                continue
            hill, key = held
            if key not in hill.ramps:
                continue
            overlap = gm.rect_intersection(plot, ml.rect_of(layout, room))
            south, north = overlap.y, gm.rect_end(overlap).y
            samples = [south, north, *(y for y, _ in hill.ramps[key] if south < y < north)]
            heights = hill.floor(key, overlap.x, samples)
            base = (storey - hill.storey) * grid.LEVEL_HEIGHT
            if min(heights) < base + grid.LEVEL_HEIGHT and max(heights) >= base - grid.LEVEL_HEIGHT:
                return True
    return False


def far_cells(layout, room, normal):
    centre = ml.centre_of(layout, room)
    cell = ml.cell_of(layout, room)
    edge = (centre[0] * normal[0] + centre[1] * normal[1]) + float(ml.dims_of(layout, room)[0 if normal[1] == 0 else 1]) * 0.5
    first_beyond = gm.ceili(edge + 0.5 - 0.0001)
    return max(0, first_beyond - 1 - (cell[0] * normal[0] + cell[1] * normal[1]))


def face_taken(layout, front_room, side, at, size, round_middle, beyond=0):
    if side < 0 or size[0] <= 0.0 or size[1] <= 0.0:
        return False
    front_cell = ml.cell_of(layout, front_room)
    across = gm.add3i(front_cell, gm.mul3i(ml.OFFSETS[side], 1 + beyond))
    climbed = False
    for room in ml.rooms_at(layout, ml.frame_of(layout, front_room), across):
        id = str(room)
        if id != front_room and (id in ml.of_room(layout, front_room, "up") or front_room in ml.of_room(layout, id, "down")):
            climbed = True
    if not climbed:
        return False
    base = ml.centre_of(layout, front_room) if round_middle else gm.v2_of(front_cell)
    middle = gm.add2(base, gm.div2(at, grid.CELL_UNITS))
    half = gm.mul2(gm.div2(size, grid.CELL_UNITS), 0.5)
    cell = gm.rect2(gm.sub2(Vector2(float(across[0]), float(across[1])), Vector2(0.5, 0.5)), gm.ONE2)
    return gm.rect_intersects(gm.rect_grow(gm.rect2(gm.sub2(middle, half), gm.mul2(half, 2.0)), -0.01), cell)


def clear_behind(layout, front_room, own, normal, origin, at, size):
    front_cell = ml.cell_of(layout, front_room)
    axis = 0 if normal.x else 1
    near = at[axis] * normal[axis] - size[axis] * 0.5
    far = near + size[axis]
    for room in layout.rooms:
        cell = ml.cell_of(layout, room)
        if room == front_room or room in own or cell[2] != front_cell[2] or abs(cell[0] - front_cell[0]) > 1 \
                or abs(cell[1] - front_cell[1]) > 1 or ml.frame_of(layout, room) != ml.frame_of(layout, front_room):
            continue
        rel = gm.mul2(gm.sub2(ml.centre_of(layout, room), origin), grid.CELL_UNITS)
        out = rel[axis] * normal[axis]
        if near + STANDING_CLEAR < out <= far and abs(rel[1 - axis] - at[1 - axis]) < size[1 - axis] * 0.5:
            far = out - STANDING_CLEAR
    if far == near + size[axis]:
        return at, size
    middle, depth = (near + far) * 0.5 * normal[axis], far - near
    return (gm.v2(middle, at.y), gm.v2(depth, size.y)) if axis == 0 else (gm.v2(at.x, middle), gm.v2(size.x, depth))


def put_fit(record, origin, at, size, facing):
    record["front_fit"] = {"at": gm.add2(origin, gm.div2(at, grid.CELL_UNITS)), "size": gm.div2(size, grid.CELL_UNITS), "facing": facing, "toward": gm.neg2(at)}


def stand_spaces(layout, ground=None, changed=None):
    chain = layout.frames.chain
    if changed is None:
        chain.clear()
        chain[ml.WORLD] = gm.IDENTITY
    for id in layout.frames.order:
        record = layout.frames.spaces[id]
        if changed is not None:
            if id not in changed and record["parent"] not in changed:
                continue
            changed.add(id)
        stand(layout, record, ground)
        chain[id] = gm.transform_mul(ml.chain_of(layout, record["parent"]), record["transform"])


def stand(layout, record, ground=None):
    from bake.layout_py import layout_land
    level = record.get("level", {})
    if not level:
        return
    front_room = str(ml.front_way(layout, record["id"]).get("room", ""))
    land = 0.0
    meets = []
    if record["parent"] == ml.WORLD:
        baked = layout_land.space_level(layout, record["id"])
        land = baked if not math.isnan(baked) else 0.0
        meets = layout_land.space_meets(layout, record["id"])
    elif not ml.miniature_space(layout, record["parent"]):
        land = ground_choice.room_floor(layout, front_room)
    relief = 0.0
    slope = town_hill.height_toward(layout, front_room, record["front_fit"]["at"]) if ground is not None else None
    if slope is not None:
        relief = slope - land
    elif bool(level["on_ground"]) and ground is not None and not ml.miniature_space(layout, record["parent"]):
        relief = float(ground(front_room, gm.neg2(record["front_fit"]["toward"])))
    record["land"] = land
    record["meets"] = meets
    record["relief"] = relief
    lift = gm.transform(gm.IDENTITY_BASIS, gm.mul3(gm.UP, land + relief))
    record["transform"] = gm.transform_mul(lift, level["transform"])
    record["placement"] = gm.transform_mul(lift, level["placement"])
    record["footprint_centre"] = gm.add3(level["centre"], gm.mul3(gm.UP, land + relief))


def lay_out(layout, record):
    members = list(record["members"])
    counted = counted_rooms(layout, record)
    record["open"] = perch(record)
    if bool(record["open"]):
        lay_out_perch(layout, record, members)
        return
    own = {room: True for room in counted}
    level_links = {}
    ways = []
    rooms = layout.rooms
    for room in counted:
        for direction, entry in rooms[room]["exits"].items():
            if "EXIT" not in entry["flags"]:
                continue
            for target in entry["outgoing"]:
                if target not in own or target == room:
                    continue
                if direction in ml.HORIZONTAL:
                    level_links.setdefault(room, []).append(target)
                    level_links.setdefault(target, []).append(room)
                elif direction == "up" or direction == "down":
                    ways.append([room, target, 1 if direction == "up" else -1])
    storey_of = {}
    storey_list = []
    for room in counted:
        if room in storey_of:
            continue
        index = len(storey_list)
        group = [room]
        storey_of[room] = index
        head = 0
        while head < len(group):
            for other in level_links.get(group[head], ()):
                if other not in storey_of:
                    storey_of[other] = index
                    group.append(other)
            head += 1
        storey_list.append(group)
    first = base_storey(layout, storey_list, record["frame"]["base"])
    if first > 0:
        moved = storey_list.pop(first)
        storey_list.insert(0, moved)
        for index, group in enumerate(storey_list):
            for room in group:
                storey_of[room] = index
    joins = {}
    for way in ways:
        low = storey_of[str(way[0])]
        high = storey_of[str(way[1])]
        if low == high:
            continue
        for index in (low, high):
            joins.setdefault(index, []).append(way)
    cells = {}
    taken = {}
    placed = {}
    fallbacks = []

    def put(index, offset):
        placed[index] = True
        for room in storey_list[index]:
            cell = gm.add3i(ml.mmapper_cell(layout, room), offset)
            cells[room] = cell
            if cell not in taken:
                taken[cell] = room

    def stack_from(start):
        queue = [start]
        head = 0
        while head < len(queue):
            here = queue[head]
            head += 1
            if here not in joins:
                continue
            for way in joins[here]:
                source, to, rise = way[0], way[1], way[2]
                after = storey_of[to] if storey_of[source] == here else storey_of[source]
                if after in placed:
                    continue
                if storey_of[source] == here:
                    offset = gm.sub3i(gm.add3i(cells[source], Vector3i(0, 0, rise)), ml.mmapper_cell(layout, to))
                else:
                    offset = gm.sub3i(gm.sub3i(cells[to], Vector3i(0, 0, rise)), ml.mmapper_cell(layout, source))
                reason = storeys.storey_misfit(layout, storey_list[after], offset, taken, cells, joins.get(after, []))
                if reason == "":
                    put(after, offset)
                else:
                    fallback = storeys.free_offset(layout, storey_list[after], taken,
                                                   storeys.storey_level(layout, storey_list[after], cells, joins.get(after, []), offset[2]),
                                                   storeys.storey_bounds(layout, storey_list[after], cells, joins.get(after, [])))
                    put(after, fallback)
                    fallbacks.append({"rooms": list(storey_list[after]), "reason": reason, "level": fallback[2]})
                queue.append(after)

    if first >= 0:
        put(0, gm.ZERO3I)
        stack_from(0)
    for index in range(len(storey_list)):
        if index in placed:
            continue
        put(index, storeys.free_offset(layout, storey_list[index], taken))
        fallbacks.append({"rooms": list(storey_list[index]), "reason": "no way inside the space joins it to the entrance's storey"})
        stack_from(index)
    places = layout.places
    exacts = {}
    for room in members:
        hand = ml.hand_position(layout, room)
        local = ml.hand_local(layout, room)
        if local:
            if local["frame"] == str(record["id"]):
                hand = local
            else:
                room_positions.note_stale(layout, room, local, room_positions.frame_reason(layout, str(local["frame"])), cells[room], record["id"])
        if not hand or bool(hand["keep"]):
            continue
        if hand["frame"] != str(record["id"]):
            room_positions.note_stale(layout, room, hand, room_positions.frame_reason(layout, str(hand["frame"])), cells[room], record["id"])
            continue
        places.held[room] = True
        if hand["was"] is not None and hand["was"] != cells[room]:
            places.base_moved.append(room_positions.stale_entry(layout, room, hand, "moved_by_map", cells[room], record["id"]))
        if gm.equal_approx3(hand["exact"], gm.v3_of(cells[room])):
            continue
        places.stacked[room] = cells[room]
        places.moved[room] = {"by": "hand", "rule": "", "evidence": "put here by hand", "from": cells[room], "anchor": ""}
        exacts[room] = hand["exact"]
        cells[room] = hand["at"]
    frame_cells = {}
    low = Vector3i(1 << 30, 1 << 30, 1 << 30)
    high = gm.neg3i(low)
    for room in members:
        cell = room_positions.take_hand_rect(layout, room, record["id"], cells[room], exacts.get(room))
        cells[room] = cell
        places.local[room] = cell
    room_positions.meet_neighbours(layout, members, places.held)
    for room in members:
        for part in ml.cells_under(layout, room):
            frame_cells.setdefault(part, []).append(room)
            low = gm.min3i(low, part)
            high = gm.max3i(high, part)
    if len(counted) != len(members):
        held = {room: True for room in members}
        for room in counted:
            if room not in held:
                low = gm.min3i(low, cells[room])
                high = gm.max3i(high, cells[room])
        fallbacks = [row for row in fallbacks if any(room in held for room in row["rooms"])]
    space_nesting.warn_shared_cells(layout, record["id"], frame_cells)
    layout.frames.cells[record["id"]] = frame_cells
    record["fallbacks"] = fallbacks
    record["box"] = {"low": low, "high": high}
    front_to = str(ml.front_way(layout, record["id"]).get("to", ""))
    record["front_level"] = cells[front_to][2] if front_to in cells and front_to in members else record["frame"]["base"][2]
    record["storeys"] = len(storey_list)


def base_storey(layout, storey_list, base):
    best = -1
    best_rank = []
    for index, group in enumerate(storey_list):
        nearest = math.inf
        low = gm.MAX3I
        for room in group:
            cell = ml.mmapper_cell(layout, room)
            if cell[2] == base[2]:
                nearest = min(nearest, gm.length2(gm.v2(cell[0] - base[0], cell[1] - base[1])))
            if cell < low:
                low = cell
        if nearest == math.inf:
            continue
        rank = [nearest, -len(group), low]
        if best < 0 or rank_before(rank, best_rank):
            best = index
            best_rank = rank
    return best


def rank_before(a, b):
    for index in range(len(a)):
        if a[index] != b[index]:
            return a[index] < b[index]
    return False


def lay_out_perch(layout, record, members):
    frame = record["frame"]
    base = frame["base"]
    toward = frame.get("toward", Vector3i(1, 0, 0))
    foot = ""
    for room in members:
        if ml.mmapper_cell(layout, room) == base:
            foot = room
            break
    others = [room for room in members if room != foot]
    cells = {}
    if foot != "":
        cells[foot] = base
    for index, room in enumerate(others):
        cells[room] = gm.add3i(base, gm.mul3i(toward, index + 1))
    frame_cells = {}
    low = Vector3i(1 << 30, 1 << 30, 1 << 30)
    high = gm.neg3i(low)
    for room in members:
        cell = cells[room]
        layout.places.local[room] = cell
        frame_cells[cell] = [room]
        low = gm.min3i(low, cell)
        high = gm.max3i(high, cell)
    layout.frames.cells[record["id"]] = frame_cells
    record["fallbacks"] = []
    record["box"] = {"low": low, "high": high}
    record["front_level"] = base[2]
    record["storeys"] = 1


def describe(layout, record, site_type=""):
    entry = record["entry"]
    names = {}
    terrains = {}
    levels = {}
    underground = 0
    dark = False
    for room in record["members"]:
        name = str(layout.rooms[room].get("name", ""))
        names[name] = names.get(name, 0) + 1
        fields = layout.rooms[room]["fields"]
        terrain = str(fields["terrain"][0]) if "terrain" in fields else "FIELD"
        terrains[terrain] = terrains.get(terrain, 0) + 1
        if terrain in ("TUNNEL", "CAVERN"):
            underground += 1
        level = layout.places.local[room][2]
        levels[level] = levels.get(level, 0) + 1
        if "align" in fields and str(fields["align"][0]) == "EVIL":
            dark = True
    record["name"] = str(entry.get("name", most_common(names)))
    record["terrain"] = most_common(terrains)
    lowered = str(record["name"]).lower()
    record["dark"] = dark or "dark" in lowered or "black" in lowered
    widest = 0
    for level in levels:
        widest = max(widest, levels[level])
    members = len(record["members"])
    icon = "house"
    if len(levels) >= 3 and widest <= 2:
        icon = "tower"
    elif underground * 2 > members:
        icon = "cave"
    elif members >= 12:
        icon = "gate"
    record["icon_guess"] = icon
    found = record.get("found", {})
    record["forest_way"] = False
    forest_entrance(layout, record, underground * 2 > members, site_type)
    if "model" in entry:
        record["model"] = str(entry["model"])
    else:
        record.pop("model", None)
    if "model_height" in entry:
        record["model_height"] = float(entry["model_height"])
    else:
        record.pop("model_height", None)
    if "model_scale" in entry:
        record["model_scale"] = float(entry["model_scale"])
    else:
        record.pop("model_scale", None)
    if "model_shift" in entry:
        record["model_shift"] = gm.v2(float(entry["model_shift"][0]), float(entry["model_shift"][1]))
    else:
        record.pop("model_shift", None)
    for key in ("footing", "model_rim", "model_ruins", "town_gate"):
        if key in entry:
            record[key] = entry[key]
        else:
            record.pop(key, None)
    if "stairwell_model" in entry:
        record["stairwell_model"] = str(entry["stairwell_model"])
    else:
        record.pop("stairwell_model", None)
    if space_schema.said_stands(entry):
        record["stands"] = "room"
    else:
        record.pop("stands", None)
    if space_schema.said_nothing_outside(entry) or space_schema.door_only(record):
        record["outside"] = "none"
    else:
        record.pop("outside", None)
    if space_schema.door_only(record):
        joined = " . ".join(str(layout.rooms.get(str(room), {}).get("name", "")) for room in record["members"]).lower()
        record["door_look"] = "garden" if forest_says(_rx("layout_placement.GARDEN_WORDS"), joined) else "house"
    else:
        record.pop("door_look", None)
    hand_ways = space_schema.said_ways(entry)
    if hand_ways:
        record["hand_ways"] = hand_ways
    else:
        record.pop("hand_ways", None)
    if "dark" in found:
        record["dark"] = bool(found["dark"])
    if record["icon"] == "dark_tower":
        record["dark"] = True
    elif record["icon"] == "tower" and record["icon_by"] == "hand":
        record["dark"] = False


def legend_placed(record):
    if not space_schema.door_only(record):
        return
    record["display"] = space_schema.LEGEND_HOME
    record["display_by"] = "hand"
    if space_schema.legend_house(record):
        record.pop("outside", None)
        return
    fit = dict(record.get("front_fit", {}))
    fit["size"] = gm.ZERO2
    record["front_fit"] = fit
    record["footprint_by"] = "none"
    record["inside"] = True


def take_kind(record, display, site_type=""):
    entry = record["entry"]
    found = record.get("found", {})
    path = "model" not in entry and ((str(record.get("family", "")) == "path" and str(record.get("origin", "")) == "hand")
                                     or str(entry.get("kind", "")) == "path")
    said = str(entry.get("kind", found.get("kind", "")))
    kind_of = space_kind.of(record.get("hand", entry), found, str(record["name"]), str(record.get("icon_guess", "house")),
                            {"legend": space_schema.door_only(record), "path": path, "forest": bool(record.get("forest_way", False)),
                             "display": display, "said": said, "site_type": site_type})
    record["icon"] = str(kind_of["icon"])
    record["icon_by"] = str(kind_of["by"])
    record["icon_rung"] = str(kind_of["rung"])
    record["kind"] = str(kind_of["kind"])
    if str(kind_of["rung"]) == "forest":
        record["icon_rooms"] = str(kind_of["under"])
    else:
        record.pop("icon_rooms", None)
        if not (str(kind_of["rung"]) == "hand" and str(kind_of["icon"]) == "thicket"):
            record.pop("variant", None)
            record.pop("ruin", None)
    return kind_of


def forest_entrance(layout, record, underground, site_type):
    from bake.room_rules.room_facts import words
    kind_of = take_kind(record, "", site_type)
    record.pop("variant", None)
    record.pop("ruin", None)
    hand_thicket = str(kind_of["rung"]) == "hand" and str(kind_of["icon"]) == "thicket"
    members = record["members"]
    if not hand_thicket:
        front = ml.front_way(layout, record["id"])
        if str(kind_of["rung"]) in ("legend", "path") or not space_kind.wood_takes(kind_of) or str(front.get("dir", "")) in ml.VERTICAL:
            return
        front_room = str(front.get("room", ""))
        if front_room == "" or front_room not in layout.rooms:
            return
        if ml.terrain_of(layout, front_room) not in (("FOREST",) if underground else FOREST_GROUND):
            return
        entrance = str(front.get("to", ""))
        built = words.normalize(words.SEAM.join([str(record.get("name", "")),
                                                 space_words(layout, [entrance] if entrance in layout.rooms else [])]))
        if forest_says(_rx("layout_placement.BUILT_WORDS"), built):
            return
    names = [str(layout.rooms.get(str(room), {}).get("name", "")) for room in members]
    found_words = space_words(layout, members)
    variant = forest_variant(str(record.get("terrain", "")), underground, found_words, " . ".join(names).lower())
    if variant == "":
        if not hand_thicket:
            return
        variant = "thicket"
    if not hand_thicket:
        record["forest_way"] = True
        take_kind(record, "", site_type)
    record["variant"] = variant
    record["ruin"] = variant in ("thicket", "fallen_trunk") and forest_says(_rx("layout_placement.RUIN_WORDS"), found_words)


def forest_variant(terrain, underground, found_words, names=""):
    if not underground and forest_says(_rx("layout_placement.SHELTER_WORDS"), names):
        return "lean_to"
    if not underground and terrain not in FOREST_GROUND:
        return ""
    if underground:
        order = [["web", _rx("layout_placement.WEB_WORDS")], ["bower", _rx("layout_placement.BOWER_WORDS")],
                 ["roots", _rx("layout_placement.ROOT_WORDS")]]
    else:
        order = [["bower", _rx("layout_placement.BOWER_WORDS")], ["willows", _rx("layout_placement.WILLOW_WORDS")],
                 ["fallen_trunk", _rx("layout_placement.TRUNK_WORDS")], ["web", _rx("layout_placement.WEB_WORDS")]]
    for each in order:
        if forest_says(each[1], names):
            return str(each[0])
    for each in order:
        if underground and str(each[0]) == "roots" and forest_says(_rx("layout_placement.STONE_WORDS"), found_words):
            return ""
        if forest_says(each[1], found_words):
            return str(each[0])
    return "" if underground else "thicket"


def space_words(layout, members):
    parts = []
    for room in members:
        data = layout.rooms.get(str(room), {})
        parts.append(str(data.get("name", "")))
        fields = data.get("fields", {})
        if "description" in fields and fields["description"]:
            parts.append(str(fields["description"][0]))
    return " . ".join(parts).lower()


def forest_says(pattern, found_words):
    return pattern.search(found_words) is not None


def set_door(layout, record, door):
    record["door"] = door
    front = ml.front_way(layout, record["id"])
    if front:
        front["door"] = door


def auto_display(scale, floor, vertical, storeys, inside_instance, hand_size):
    if scale >= FULL_FIT:
        return "miniature"
    if scale < floor:
        return "portal"
    if (vertical or storeys > 1) and not inside_instance and not hand_size:
        return OVER_STOREYS
    return "miniature"


def under_instance(ancestor_displays):
    return any(space_schema.DISPLAYS.get(display, display) == "instance" for display in ancestor_displays)


def in_instance(layout, record):
    spaces = layout.frames.spaces
    displays = []
    seen = set()
    parent = record["parent"]
    while parent != ml.WORLD and parent in spaces and parent not in seen:
        seen.add(parent)
        displays.append(str(spaces[parent].get("display", "")))
        parent = spaces[parent].get("parent", ml.WORLD)
    return under_instance(displays)


def laid_storeys(record):
    box = record["box"]
    return int(box["high"][2]) - int(box["low"][2]) + 1


def stacked(layout, record):
    box = record["box"]
    span = gm.add3i(gm.sub3i(box["high"], box["low"]), gm.ONE3I)
    cells = rule_settings.of(layout).tower_cells
    return span[0] <= cells and span[1] <= cells and span[2] >= rule_settings.of(layout).stacked_storeys


def place_in_own_cells(layout, record, front):
    entry = record["entry"]
    if (space_schema.said_display(entry) if space_schema.says_display(entry) else "miniature") != "miniature":
        return False
    if not space_schema.says_display(entry) and stacked(layout, record):
        return False
    front_room = str(front["room"])
    entrance = str(front["to"])
    parent = record["parent"]
    side = _find(ml.HORIZONTAL, str(front["dir"]))
    door = int(front["door"])
    local = layout.places.local
    if side < 0 or side > 3 or door != (side + 2) % 4 or entrance not in local:
        return False
    front_cell = ml.cell_of(layout, front_room)
    level = int(record["front_level"])
    shift = gm.sub3i(gm.add3i(front_cell, ml.OFFSETS[side]), local[entrance])
    shift = Vector3i(shift[0], shift[1], 0)
    cells = []
    for id in record["members"]:
        room_cell = local[id]
        if room_cell[2] != level:
            continue
        for part in room_positions.covered_cells(layout, id):
            cell = Vector3i(part[0] + shift[0], part[1] + shift[1], front_cell[2])
            if cell in cells:
                continue
            if not ml.cell_free(layout, parent, cell) or not ml.in_miniature(layout, parent, cell):
                return False
            cells.append(cell)
    if not cells:
        return False
    low = Vector2i(cells[0][0], cells[0][1])
    high = low
    for cell in cells:
        low = gm.min2i(low, Vector2i(cell[0], cell[1]))
        high = gm.max2i(high, Vector2i(cell[0], cell[1]))
    at = gm.mul2(gm.sub2(gm.mul2(gm.v2(low[0] + high[0], low[1] + high[1]), 0.5), gm.v2_of(front_cell)), grid.CELL_UNITS)
    size = gm.mul2(gm.v2(high[0] - low[0] + 1, high[1] - low[1] + 1), grid.CELL_UNITS)
    facing = ml.BEARINGS[door]
    record["fit"] = 1.0
    record["scale"] = 1.0
    record["inside"] = False
    put_fit(record, gm.v2_of(front_cell), at, size, facing)
    record["footprint_by"] = "own cells"
    record["cells"] = cells
    record["display"] = "miniature"
    record["display_by"] = "hand" if space_schema.says_display(entry) else "own cells"
    for cell in cells:
        space_nesting.claim(layout, parent, record["id"], gm.v2_of(cell), Vector2(0.5, 0.5), front_cell[2])
    land = 0.0
    if parent == ml.WORLD:
        for cell in cells:
            land += ground_choice.at_cell(layout, cell)
        land /= len(cells)
    front_units = rect_index.units(front_cell)
    centre = gm.add3(front_units, gm.v3(at[0], 0.0, -at[1]))
    moved = gm.add3(rect_index.units(shift), gm.v3(0.0, front_units[1] - level * grid.LEVEL_HEIGHT, 0.0))
    record["level"] = {"floor": "cells" if parent == ml.WORLD else "none", "land": land, "on_ground": False,
                       "transform": gm.transform(gm.IDENTITY_BASIS, moved),
                       "placement": gm.transform(gm.basis_axis_angle(gm.UP, -gm.deg_to_rad(facing)), centre), "centre": centre}
    return True


def stated_house_plot(layout, room, normal, at, size):
    axis = 0 if normal.x else 1
    dims = ml.dims_of(layout, room)
    depth = (dims[axis] + LEGEND_HOUSE) * grid.CELL_UNITS * 0.5
    if abs(normal[axis] * at[axis] - depth) > 0.001:
        return None
    if abs(at[1 - axis]) > dims[1 - axis] * 5.25:
        return None
    centre = gm.add2(ml.centre_of(layout, room), gm.div2(at, grid.CELL_UNITS))
    span = gm.div2(size, grid.CELL_UNITS)
    plot = gm.rect_grow(gm.rect2(gm.sub2(centre, gm.mul2(span, 0.5)), span), -0.001)
    frame = ml.frame_of(layout, room)
    level = ml.cell_of(layout, room)[2]
    if ml.taken_by(layout, plot, frame, level):
        return None
    if any(row["level"] == level and gm.rect_intersects(plot, row["rect"]) for row in layout.claimed.rects.get(frame, [])):
        return None
    return plot


def place(layout, record, sky, hillside_homes=None):
    from bake.layout_py import rule_settings, space_doors
    settings = rule_settings.of(layout)
    entry = record["entry"]
    front = ml.front_way(layout, record["id"])
    front_room = str(front["room"])
    record["fit"] = 0.0
    record["scale"] = 1.0
    record["inside"] = False
    record.pop("level", None)
    record.pop("cells", None)
    record.pop("legend_house", None)
    if front_room == "":
        set_door(layout, record, -1)
        put_fit(record, gm.ZERO2, gm.ZERO2, gm.ZERO2, 0.0)
        record["footprint_by"] = "none"
        record["footprint_centre"] = gm.INF3
        record["display"] = space_schema.said_display(entry) if space_schema.says_display(entry) else "hidden"
        record["display_by"] = "hand" if space_schema.says_display(entry) else "no way in"
        record["transform"] = gm.IDENTITY
        record["placement"] = gm.IDENTITY
        return
    if str(front["dir"]) in ml.VERTICAL:
        storeys.place_vertical(layout, record)
        return
    fit = stated_fit(layout, entry, front_room)
    side = _find(ml.HORIZONTAL, str(front["dir"]))
    parent = record["parent"]
    entrance = str(front["to"])
    door = (side + 2) % 4
    for direction in ml.HORIZONTAL:
        if front_room in ml.of_room(layout, entrance, direction):
            door = ml.HORIZONTAL.index(direction)
            break
    set_door(layout, record, door)
    box = record["box"]
    span = gm.add3i(gm.sub3i(box["high"], box["low"]), gm.ONE3I)
    front_cell = ml.cell_of(layout, front_room)
    normal = ml.OFFSETS[side]
    tangent = Vector3i(abs(normal[1]), abs(normal[0]), 0)
    facing_default = ml.BEARINGS[(side + 2) % 4]
    if bool(fit.get("own", False)) and place_in_own_cells(layout, record, front):
        return
    turned = gm.posmod(gm.roundi((facing_default - ml.BEARINGS[door]) / 90.0), 2) == 1
    wide = float(span[1] if turned else span[0])
    deep = float(span[0] if turned else span[1])
    along = wide if normal[0] == 0 else deep
    depth = deep if normal[0] == 0 else wide
    deepest = min(settings.fit_reach, gm.ceili(depth - 0.0001))
    widest = min(settings.fit_reach, gm.ceili(along - 0.0001))
    legend = space_schema.door_only(record)
    beyond = far_cells(layout, front_room, normal) if legend else 0
    edge_cell = gm.add3i(front_cell, gm.mul3i(normal, beyond))
    reach = {0: storeys.column_reach(layout, parent, edge_cell, normal, tangent, 0, deepest)}
    best_scale = 0.0
    best = []
    best_area = 0
    best_free = 0
    shallow_left = settings.fit_reach
    for left in range(0 if legend else widest + 1):
        if -left not in reach:
            reach[-left] = storeys.column_reach(layout, parent, front_cell, normal, tangent, -left, deepest)
        shallow_left = min(shallow_left, reach[-left])
        if shallow_left <= 0:
            break
        shallow_right = settings.fit_reach
        for right in range(widest + 1):
            if right not in reach:
                reach[right] = storeys.column_reach(layout, parent, front_cell, normal, tangent, right, deepest)
            shallow_right = min(shallow_right, reach[right])
            if shallow_right <= 0:
                break
            free_depth = min(shallow_left, shallow_right)
            width = left + right + 1
            scale = min(min(width / along, free_depth / depth), 1.0)
            needed = gm.clampi(gm.ceili(scale * depth - 0.0001), 1, free_depth)
            area = width * needed
            better = not best or scale > best_scale + 0.0001 \
                or (abs(scale - best_scale) <= 0.0001 and (area < best_area
                                                           or (area == best_area and abs(right - left) < abs(best[1] - best[0]))))
            if better:
                best_scale = scale
                best = [left, right, needed]
                best_area = area
                best_free = free_depth
    record["fit"] = best_scale
    if not legend:
        layout.fit_answers[str(record["id"])] = {"fit": [] if not best else [best[0], best[1], best[2], best_free], "scale": best_scale}
    normal2 = Vector2(float(normal[0]), float(normal[1]))
    tangent2 = Vector2(float(tangent[0]), float(tangent[1]))
    if best and best_scale >= settings.miniature_floor:
        middle = gm.add2(gm.div2(gm.mul2(normal2, 1.0 + best[2]), 2.0), gm.div2(gm.mul2(tangent2, best[1] - best[0]), 2.0))
        at = gm.mul2(middle, grid.CELL_UNITS)
        width_units = (best[0] + best[1] + 1) * grid.CELL_UNITS
        depth_units = best[2] * grid.CELL_UNITS
        size = gm.v2(width_units, depth_units) if normal[0] == 0 else gm.v2(depth_units, width_units)
        by = "fit"
    elif reach[0] >= 1:
        at = gm.mul2(normal2, grid.CELL_UNITS)
        size = gm.mul2(gm.ONE2, grid.CELL_UNITS)
        by = "across"
    else:
        at = gm.mul2(normal2, grid.CELL_UNITS * 0.5 - settings.inside_spot * 0.5)
        size = gm.mul2(gm.ONE2, settings.inside_spot)
        by = "inside"
    stated = hand_footprint(fit, {"at": at, "size": size, "facing": facing_default})
    at = stated["at"]
    size = stated["size"]
    facing = stated["facing"]
    if bool(stated["by_hand"]):
        by = "hand"
    if not space_schema.door_only(record) and face_taken(layout, front_room, side, at, size, "at" in fit):
        at = gm.mul2(normal2, grid.CELL_UNITS * 0.5 - settings.inside_spot * 0.5)
        size = gm.mul2(gm.ONE2, settings.inside_spot)
        by = "inside"
    record.pop("legend_house", None)
    if space_schema.door_only(record):
        house = gm.mul2(normal2, grid.CELL_UNITS * (0.5 + LEGEND_HOUSE * 0.5 + beyond))
        house_size = gm.mul2(gm.ONE2, grid.CELL_UNITS * LEGEND_HOUSE)
        in_miniature = parent != ml.WORLD and str(layout.frames.spaces.get(parent, {}).get("display", "")) == "miniature"
        candidate = reach[0] >= 1 and not in_miniature and not bool(stated["by_hand"]) \
            and not face_taken(layout, front_room, side, house, house_size, False, beyond)
        plot = None
        if not in_miniature and "at" in fit and "size" in fit and size == house_size:
            plot = stated_house_plot(layout, front_room, normal2, at, size)
            candidate = plot is not None
        if candidate and hillside_homes is not None and (town_hill.stated_in(layout, parent) or {}).get("ramps"):
            hillside_homes.append(record)
            candidate = False
        if candidate:
            candidate = not (over_open_plot(layout, parent, plot, front_cell[2], sky) if plot is not None
                             else over_open_ground(layout, parent, gm.add3i(edge_cell, normal), sky))
        if candidate:
            if plot is None:
                at = house
                size = house_size
            by = "house"
            record["legend_house"] = True
        else:
            at = gm.mul2(normal2, grid.CELL_UNITS * 0.5 - 0.5)
            size = gm.ONE2
            by = "door"
    record["footprint_by"] = by
    record["inside"] = abs(at[0]) < grid.CELL_UNITS * 0.5 and abs(at[1]) < grid.CELL_UNITS * 0.5
    stated_at = "at" in fit
    origin = gm.v2_of(front_cell)
    if stated_at or bool(record["inside"]):
        origin = ml.centre_of(layout, front_room)
    if not stated_at and str(record["icon"]) in space_schema.HOUSE_ICONS and not space_schema.door_only(record):
        own = set(record["claimed"]) | set(record["members"])
        at, size = clear_behind(layout, front_room, own, normal2, origin, at, size)
    rotation = facing - ml.BEARINGS[door]
    quarter = gm.posmod(gm.roundi(rotation / 90.0), 2) == 1
    east_span = float(span[1] if quarter else span[0])
    north_span = float(span[0] if quarter else span[1])
    scale = min(min(size[0] / grid.CELL_UNITS / east_span, size[1] / grid.CELL_UNITS / north_span), 1.0)
    if "scale" in entry:
        scale = gm.clampf(float(entry["scale"]), 0.01, 1.0)
    if legend:
        scale = 1.0
    record["scale"] = scale
    if space_schema.says_display(entry):
        record["display"] = space_schema.said_display(entry)
        record["display_by"] = "hand"
    else:
        floor = settings.inside_floor if by == "inside" else settings.miniature_floor
        shown = auto_display(scale, floor, False, laid_storeys(record), in_instance(layout, record), by == "hand" or "scale" in entry)
        record["display"] = "portal" if shown == "portal" or by not in ("fit", "hand") else "miniature"
        record["display_by"] = "fit"
        if by == "inside" and shown != "portal" and len(record["members"]) <= settings.inside_rooms and not rect_index.delving(record):
            record["display"] = "miniature"
            record["display_by"] = "a small building"
        if record["display"] == "miniature" and stacked(layout, record):
            record["display"] = "portal"
            record["display_by"] = STACKED
        if record["display"] == "miniature" and rect_index.delving(record):
            record["display"] = "portal"
            record["display_by"] = "a delving"
        if record["display"] == "miniature" and str(record.get("found", {}).get("rule", "")) == "enclosed":
            record["display"] = "portal"
            record["display_by"] = "behind a door"
        if by == "fit" and str(record["display_by"]) in ("a delving", "behind a door") and len(best) == 3 \
                and best_scale >= 1.0 - 0.0001 and best[0] + best[1] + 1 <= settings.model_cells and best[2] <= settings.model_cells:
            record["display"] = "miniature"
            record["display_by"] = "in place"
        if record["display"] == "miniature" and by == "fit" and best_scale >= 1.0 - 0.0001 and parent == ml.WORLD \
                and tried_in_world(record):
            record["display"] = "portal"
            record["display_by"] = "a cave" if cave(record) else "not on its own cells"
        if shown == OVER_STOREYS and record["display"] == "miniature" and str(record["display_by"]) in ("fit", "a small building"):
            record["display"] = "portal"
            record["display_by"] = OVER_STOREYS
    cut = str(record["display_by"]) in ("a delving", "behind a door", "a cave", "not on its own cells")
    centred = record["display"] == "portal" and record["icon"] in ml.SETTLED_ICONS
    if by == "fit" and (cut or centred) and len(best) == 3:
        left, right, deep_cells = best
        if cut:
            deep_cells = min(deep_cells, settings.model_cells)
            right = min(right, settings.model_cells - 1)
            left = min(left, settings.model_cells - 1 - right)
        if centred:
            left = right = min(left, right)
        middle = gm.add2(gm.div2(gm.mul2(normal2, 1.0 + deep_cells), 2.0), gm.div2(gm.mul2(tangent2, right - left), 2.0))
        at = gm.mul2(middle, grid.CELL_UNITS)
        across_units = (left + right + 1) * grid.CELL_UNITS
        deep_units = deep_cells * grid.CELL_UNITS
        size = gm.v2(across_units, deep_units) if normal[0] == 0 else gm.v2(deep_units, across_units)
        record["footprint_by"] = "fit, cut to a model's" if cut else by
    stated_turn = "facing" in fit
    if record["display"] == "miniature" and gm.posmod(gm.roundi(rotation / 90.0), 4) != 0 and not stated_turn and "scale" not in entry:
        flat = min(min(size[0] / grid.CELL_UNITS / span[0], size[1] / grid.CELL_UNITS / span[1]), 1.0)
        if flat >= max(settings.miniature_floor, scale * 0.5):
            facing = ml.BEARINGS[door]
            rotation = 0.0
            quarter = False
            east_span = float(span[0])
            north_span = float(span[1])
            scale = flat
            record["scale"] = scale
    put_fit(record, origin, at, size, facing)
    if not bool(record["inside"]) and space_doors.front_look(record) != "none":
        centre_cells = gm.add2(origin, gm.div2(at, grid.CELL_UNITS))
        half = gm.mul2(gm.div2(size, grid.CELL_UNITS), 0.5)
        covered_claims = space_nesting.claim(layout, parent, record["id"], centre_cells, half, front_cell[2])
        for other, cells in covered_claims.items():
            layout.warnings.append("Space %s: its footprint%s covers %s's in %s" % (
                record["id"], " (stated by hand)" if by == "hand" else "", other, ", ".join(gm.text(cell) for cell in cells)))
    front_units = rect_index.units(front_cell)
    floor_by = "none"
    if record["parent"] == ml.WORLD:
        floor_by = "room"
        if not bool(record["inside"]):
            claimed = layout.claimed.cells.get(parent, {})
            count = sum(1 for cell in claimed if claimed[cell] == record["id"])
            if count > 0 and str(record.get("stands", "")) != "room":
                floor_by = "cells"
    centre = gm.add3(gm.v3(origin[0] * grid.CELL_UNITS, front_units[1], -origin[1] * grid.CELL_UNITS), gm.v3(at[0], 0.0, -at[1]))
    turn = gm.basis_axis_angle(gm.UP, -gm.deg_to_rad(rotation))
    stretch = gm.ONE2
    if str(record.get("display", "")) == "miniature" and "scale" not in entry:
        east = min(size[0] / grid.CELL_UNITS / east_span, 1.0)
        north = min(size[1] / grid.CELL_UNITS / north_span, 1.0)
        stretch = gm.v2(gm.clampf((north if quarter else east) / scale, 1.0, settings.max_stretch),
                        gm.clampf((east if quarter else north) / scale, 1.0, settings.max_stretch))
    basis = gm.basis_mul(turn, gm.basis_scale(gm.v3(scale * stretch[0], scale, scale * stretch[1])))
    low = box["low"]
    high = box["high"]
    box_centre = gm.v3((low[0] + high[0]) * 0.5 * grid.CELL_UNITS, int(record["front_level"]) * grid.LEVEL_HEIGHT, -(low[1] + high[1]) * 0.5 * grid.CELL_UNITS)
    n = Vector3(float(normal[0]), 0.0, float(-normal[1]))
    t = Vector3(float(tangent[0]), 0.0, float(-tangent[1]))
    half_x = span[0] * grid.CELL_UNITS * 0.5
    half_z = span[1] * grid.CELL_UNITS * 0.5
    near_depth = math.inf
    far_depth = -math.inf
    near_along = math.inf
    far_along = -math.inf
    for corner in (gm.v3(-half_x, 0.0, -half_z), gm.v3(half_x, 0.0, -half_z), gm.v3(half_x, 0.0, half_z), gm.v3(-half_x, 0.0, half_z)):
        turned_corner = gm.basis_xform(basis, corner)
        near_depth = min(near_depth, gm.dot3(turned_corner, n))
        far_depth = max(far_depth, gm.dot3(turned_corner, n))
        near_along = min(near_along, gm.dot3(turned_corner, t))
        far_along = max(far_along, gm.dot3(turned_corner, t))
    door_offset = ml.OFFSETS[door]
    door_units = gm.add3(rect_index.units(layout.places.local[entrance]),
                         gm.mul3(gm.mul3(Vector3(float(door_offset[0]), 0.0, float(-door_offset[1])), grid.CELL_UNITS), 0.5))
    door_turned = gm.basis_xform(basis, gm.sub3(door_units, box_centre))
    foot_depth = size[0] if normal[0] != 0 else size[1]
    foot_along = size[1] if normal[0] != 0 else size[0]
    into = gm.dot3(centre, n) - foot_depth * 0.5 - near_depth
    front_centre = ml.centre_of(layout, front_room)
    doorway = gm.v3(front_centre[0] * grid.CELL_UNITS, front_units[1], -front_centre[1] * grid.CELL_UNITS)
    sideways = gm.dot3(doorway, t) - gm.dot3(door_turned, t)
    least = gm.dot3(centre, t) - foot_along * 0.5 - near_along
    most = gm.dot3(centre, t) + foot_along * 0.5 - far_along
    sideways = gm.clampf(sideways, least, most) if least <= most else gm.dot3(centre, t) - (near_along + far_along) * 0.5
    standing = gm.add3(gm.add3(gm.mul3(n, into), gm.mul3(t, sideways)), gm.v3(0.0, front_units[1], 0.0))
    record["level"] = {"floor": floor_by, "on_ground": bool(record["inside"]),
                       "transform": gm.transform(basis, gm.sub3(standing, gm.basis_xform(basis, box_centre))),
                       "placement": gm.transform(gm.basis_axis_angle(gm.UP, -gm.deg_to_rad(facing)), centre), "centre": centre}
