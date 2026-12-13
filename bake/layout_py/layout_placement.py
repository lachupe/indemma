from __future__ import annotations

from bake.layout_py import ground_choice, map_layout, rect_index, rule_settings, space_ids, space_schema
from bake.layout_py.godot_values import Transform3D, Vector2, Vector3, Vector3i
from bake.layout_py.map_layout import HORIZONTAL, OFFSETS, WORLD, mmapper_cell, of_room
from bake.layout_py.overlay_schema import LAYOUT_OVER
from bake.shared import vec32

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


def stand_spaces(layout, ground=None):
    chain = layout.frames.chain
    chain.clear()
    chain[WORLD] = map_layout.IDENTITY
    for sid in layout.frames.order:
        record = layout.frames.spaces[sid]
        stand(layout, record, ground)
        chain[sid] = Transform3D(*vec32.transform_mul(map_layout.chain_of(layout, record["parent"]), record["transform"]))


def stand(layout, record, ground=None):
    level = record.get("level", {})
    if not level:
        return
    front_room = str(map_layout.front_way(layout, record["id"]).get("room", ""))
    land = 0.0
    meets = []
    if record["parent"] == WORLD:
        baked = ground_choice.space_level(layout, record["id"])
        land = baked if baked == baked else 0.0
        meets = ground_choice.space_meets(layout, record["id"])
    elif not map_layout.miniature_space(layout, record["parent"]):
        land = ground_choice.room_floor(layout, front_room)
    relief = 0.0
    if bool(level["on_ground"]) and ground is not None and not map_layout.miniature_space(layout, record["parent"]):
        toward = record["front_fit"]["toward"]
        relief = float(ground(front_room, Vector2(-toward.x, -toward.y)))
    record["land"] = land
    record["meets"] = meets
    record["relief"] = relief
    up = vec32.mul((0.0, 1.0, 0.0), land + relief)
    lift = vec32.transform(vec32.IDENTITY, up)
    record["transform"] = Transform3D(*vec32.transform_mul(lift, level["transform"]))
    record["placement"] = Transform3D(*vec32.transform_mul(lift, level["placement"]))
    record["footprint_centre"] = Vector3(*vec32.add(level["centre"], up))
