"""GroundModel.room_rows (tools/found_gd/ground/ground_model.gd) with RoadFacts (tools/found_gd/ground/road_facts.gd) over the live layout state: each
room's ground row (rank, behind a secret way, tint, kind, road widths, secret sides, road offsets and cell and their snapshot, storey
and rect), the spaces' feet on the land and the trodden paths' rows, as a RoomRowsFile. `f` is layout_facts.Facts; the street's floor
is look.street_floor's, a crossing RectIndex.way_crossing's (side_records.geometry), the offsets road_offsets'."""
from __future__ import annotations

import math

from bake.layout_py import foot_read, ground_edges, layout_land, path_rules, rect_index, road_offsets
from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py.godot_values import Color, PackedColorArray, PackedStringArray, Vector2, Vector2i
from bake.room_rules.room_facts import look, presentation, water
from bake.room_rules.side_records import geometry
from bake.shared import exit_rule, grid, hand_front, vocab, way_shape

NOT_LISTED = -1000000
CORNER_CLEAR = 0.5
NO_WIDTHS = Color(0.0, 0.0, 0.0, 0.0)
UNPAINTED = ("TUNNEL", "CAVERN")


class UnknownRoadStyle(ValueError):
    pass


def room_rows(f):
    catalogue, layout = f.catalogue, f.layout
    roads = road_records(f)
    behind = behind_rooms(catalogue.rooms)
    rooms = {}
    rank = 0
    for rid in catalogue.rooms:
        record = {"k": rank}
        rank += 1
        if rid in behind:
            record["b"] = True
        if rid in layout.rooms:
            record.update(tile_record(f, rid))
            record.update(roads.get(rid, {}))
            storey = listed_storey(layout, rid)
            if storey != NOT_LISTED:
                record["z"] = storey
                record["r"] = ml.rect_of(layout, rid)
        rooms[rid] = record
    made = ml.room_rows_file()
    made.props.update({"rooms": rooms, "feet": feet(catalogue, layout, behind), "paths": path_rows(f),
                       "rank_count": rank, "paths_drawn": bool(layout.paths_drawn)})
    return made


def listed_storey(layout, rid):
    if ml.frame_of(layout, rid) != ml.WORLD or ml.undrawn(layout, rid) or ground_edges.storey_in_space(layout, rid) != 0:
        return NOT_LISTED
    return ml.storey_of(layout, rid)


def feet(catalogue, layout, behind):
    result = {}
    claims, watch = spaces_index(catalogue, layout)
    for space, cells in claims.items():
        rule = foot_rule(layout, space, cells)
        result[str(space)] = {"cells": list(cells), "rects": rule["rects"], "blend": rule["blend"], "paint": rule["paint"],
                              "colour": rule["colour"], "kind": rule["kind"], "watch": watch.get(space, PackedStringArray()),
                              "beside": foot_read.beside_rooms(layout, cells)}
        if foot_hidden(catalogue, layout, space, behind):
            result[str(space)]["hidden"] = True
    return result


def foot_hidden(catalogue, layout, space, behind):
    front = ml.front_way(layout, space)
    origin = str(front.get("room", ""))
    if not origin or origin not in catalogue.rooms:
        return all(str(rid) in behind for rid in ml.space(layout, space).get("members", []))
    if origin in behind:
        return True
    if ml.house_model(layout, space):
        return False
    direction = str(front.get("dir", ""))
    if not direction:
        return True
    to = str(front.get("to", ""))
    if to in exit_rule.of_room(catalogue.rooms, origin, direction):
        return presentation.secret_door(catalogue.rooms[origin]["exits"].get(direction, {}))
    return not to or to in behind


def behind_rooms(rooms):
    part, sizes, firsts = {}, [], []
    open_ways = {rid: [] for rid in rooms}
    secret_ways = []
    for rid in rooms:
        exits = rooms[rid].get("exits", {})
        for direction in exits:
            secret = presentation.secret_door(exits[direction])
            for target in exit_rule.of_room(rooms, rid, direction):
                if secret:
                    secret_ways.append((rid, target))
                else:
                    open_ways[rid].append(target)
                    open_ways[target].append(rid)
    ids = sorted(rooms)
    for rid in ids:
        if rid in part:
            continue
        index = len(sizes)
        part[rid] = index
        stack, size = [rid], 0
        while stack:
            at = stack.pop()
            size += 1
            for following in open_ways[at]:
                if following not in part:
                    part[following] = index
                    stack.append(following)
        sizes.append(size)
        firsts.append(rid)
    linked = {}
    for a_room, b_room in secret_ways:
        a, b = part[a_room], part[b_room]
        if a == b:
            continue
        linked.setdefault(a, []).append(b)
        linked.setdefault(b, []).append(a)
    hidden_parts, seen = set(), set()
    for start in linked:
        if start in seen:
            continue
        cluster, stack = [], [start]
        seen.add(start)
        while stack:
            at = stack.pop()
            cluster.append(at)
            for following in linked[at]:
                if following not in seen:
                    seen.add(following)
                    stack.append(following)
        open_part = cluster[0]
        for at in cluster:
            if sizes[at] > sizes[open_part] or (sizes[at] == sizes[open_part] and firsts[at] < firsts[open_part]):
                open_part = at
        hidden_parts.update(at for at in cluster if at != open_part)
    return {rid: True for rid in ids if part[rid] in hidden_parts}


def spaces_index(catalogue, layout):
    space_claims, on_land = {}, {}
    for cell, held in ground_edges.footprints(layout, ml.WORLD).items():
        if cell[2] != 0:
            continue
        space = str(held)
        if space not in on_land:
            on_land[space] = ground_edges.stands_on_land(layout, space)
        if on_land[space]:
            continue
        space_claims.setdefault(space, []).append(cell)
    for space in list(space_claims):
        if foot_read.under_land(layout, space, space_claims[space]):
            del space_claims[space]
            continue
        kept = layout_land.ground_cells(layout, space, space_claims[space])
        if kept:
            space_claims[space] = kept
        else:
            del space_claims[space]
    return space_claims, watchers(catalogue, layout, space_claims)


def watchers(catalogue, layout, space_claims):
    by_room = {}
    for space in space_claims:
        front = ml.front_way(layout, space)
        origin = str(front.get("room", ""))
        watched = [origin, str(front.get("to", ""))]
        if not origin or origin not in catalogue.rooms:
            watched.extend(ml.space(layout, space).get("members", []))
        for rid in watched:
            if str(rid):
                by_room.setdefault(str(rid), []).append(space)
    found = {}
    for rid, spaces in by_room.items():
        for space in spaces:
            found.setdefault(space, PackedStringArray()).append(rid)
    return found


def foot_rule(layout, space, cells):
    record = ml.space(layout, space)
    rects, blend = [], False
    if "cells" in record or str(record.get("display", "")) == "miniature":
        rects = [rect_index.cell_rect(cell) for cell in cells]
    else:
        rects = [foot_read.footprint_rect(layout, space)]
        blend = foot_read.blends_with_land(layout, space)
    terrain = str(record.get("terrain", ""))
    owned = ground_edges.land_owns_foot(layout, space, cells)
    if owned:
        rects = []
    return {"rects": rects, "blend": blend, "paint": not owned and terrain not in UNPAINTED,
            "colour": ground_edges.colour_of(vocab.ground_colour(terrain)),
            "kind": int(water.TYPES.get(terrain, 0)), "terrain": terrain}


def path_rows(f):
    catalogue, layout = f.catalogue, f.layout
    found, seen = [], set()
    trail = float(way_shape.rows("trail")["width"])
    for record in layout.paths.values():
        if id(record) in seen:
            continue
        seen.add(id(record))
        path = record.props
        if path["river"] or not path["cells"] or len(path["crossings"]) != len(path["cells"]) + 1:
            continue
        start, end = path["from"], path["to"]
        if start not in catalogue.rooms or end not in catalogue.rooms or listed_storey(layout, start) != 0 or listed_storey(layout, end) != 0:
            continue
        doors = []
        if presentation.secret_door(catalogue.rooms[start]["exits"].get(path["dir"], {})):
            doors.append([start, path["dir"]])
        near = far = trail
        if path_rules.road_in_line(layout, start, path["dir"], end, [crossing.props["side"] for crossing in path["crossings"]]):
            near = presentation.road(f.w, start, path["dir"]).get("width", trail)
            far = presentation.road(f.w, end, path_rules.SIDES[path["enter_side"]]).get("width", trail)
        step = (far - near) / (len(path["crossings"]) - 1)
        cells, roads, offsets = [], PackedColorArray(), []
        for index in range(len(path["cells"])):
            coming, leaving = path["crossings"][index].props, path["crossings"][index + 1].props
            widths = [0.0, 0.0, 0.0, 0.0]
            sides = bytearray(road_offsets.zero())
            into = (coming["side"] + 2) % 4
            before, after = near + step * index, near + step * (index + 1)
            widths[into] = gm.r(before)
            sides[into] = path_offset_byte(into, coming["offset"], before)
            widths[leaving["side"]] = gm.r(after)
            sides[leaving["side"]] = path_offset_byte(leaving["side"], leaving["offset"], after)
            cells.append(path["cells"][index])
            roads.append(Color(*widths))
            offsets.append(bytes(sides))
        found.append({"from": start, "to": end, "doors": doors, "cells": cells, "roads": roads, "offsets": offsets})
    return found


def path_offset_byte(side, offset, width):
    units = offset * grid.CELL_UNITS
    if side % 2 == 0:
        units = -units
    reach = gm.maxf(grid.CELL_UNITS * 0.5 - width * 0.5 - CORNER_CLEAR, 0.0)
    units = gm.clampf(units, -reach, reach)
    return gm.clampi(gm.roundi(units * road_offsets.OFFSET_STEP) + road_offsets.OFFSET_ZERO, 0, 255)


def road_records(f):
    found = {}
    for rid in road_rooms(f):
        cell = centred_cell(f.layout, rid)
        if cell is None:
            found[rid] = {"ro": road_offsets.zero()}
            continue
        shot = snapshot(f, rid)
        if not shot:
            continue
        record = {"ro": road_offsets.offsets(shot), "rc": cell}
        if shot["near"]:
            record["rs"] = shot
        found[rid] = record
    return found


def tile_record(f, rid):
    tint, kind, widths, secret_road = room_ground(f, rid)
    if any(math.isnan(width) for width in widths):
        raise UnknownRoadStyle("GroundModel: room %s has a road style the land does not know" % rid)
    record = {"tt": tint, "tk": int(kind)}
    if widths != NO_WIDTHS:
        record["tw"] = widths
    if secret_road:
        record["ts"] = secret_sides(f.catalogue, rid)
    return record


def road_rooms(f):
    catalogue, layout = f.catalogue, f.layout
    found = PackedStringArray()
    for rid in catalogue.rooms:
        exits = catalogue.rooms[rid]["exits"]
        any_road, road = False, -1
        for side in road_offsets.SIDES:
            entry = exits.get(side)
            if not entry:
                continue
            if "ROAD" in entry.get("flags", []):
                any_road = True
                break
            if road < 0:
                road = 1 if f.reads.catalogue.field(rid, "terrain", "FIELD") == "ROAD" else 0
            if road == 1:
                any_road = True
                break
        if any_road and ml.frame_of(layout, rid) == ml.WORLD and not ml.undrawn(layout, rid) \
                and ground_edges.storey_in_space(layout, rid) == 0 and ml.storey_of(layout, rid) == 0:
            found.append(rid)
    return found


def room_ground(f, key):
    data = f.overlay.data
    terrain = f.w.floors.terrain_of(key)
    colour = vocab.ground_colour(terrain)
    style, styled = None, False
    rooms = data.get("rooms")
    own = rooms[key] if isinstance(rooms, dict) and key in rooms else {}
    area = f.reads.catalogue.field(key, "area", "")
    areas = data.get("areas")
    if "region" in own:
        region = str(own["region"])
    else:
        region = str(areas.get(area, {}).get("region", "")) if isinstance(areas, dict) else ""
    for patch in (data.get("terrain", {}).get(terrain), data.get("regions", {}).get(region), own):
        if not isinstance(patch, dict):
            continue
        if "ground_color" in patch:
            colour = patch["ground_color"]
        if "road_style" in patch:
            style, styled = patch["road_style"], True
    street = look.street_floor(terrain, areas.get(area) if isinstance(areas, dict) else None, own, f.w.people.read_culture(key))
    if street and not look.roofed(terrain, own):
        laid = look.street_patch(street, {})
        if "ground_color" in laid and "ground_color" not in own:
            colour = laid["ground_color"]
        if "road_style" in laid and "road_style" not in own:
            style, styled = laid["road_style"], True
    tint = ground_edges.colour_of(str(colour))
    widths = [0.0, 0.0, 0.0, 0.0]
    secret_road = False
    exits = f.catalogue.rooms[key]["exits"]
    for side in range(4):
        entry = exits.get(ml.HORIZONTAL[side], {})
        if not entry or (terrain != "ROAD" and "ROAD" not in entry.get("flags", [])):
            continue
        width = road_width(f, terrain, entry, style, styled)
        if math.isnan(width) or width >= 0.0:
            widths[side] = gm.r(width)
            secret_road = secret_road or presentation.secret_door(entry)
    return tint, int(water.TYPES.get(terrain, 0)), Color(*widths), secret_road


def road_width(f, terrain, entry, style, styled):
    if not presentation.visible_exit(entry):
        return -1.0
    road_to_road = False
    if terrain == "ROAD":
        for target in entry["outgoing"]:
            if str(target) in f.catalogue.rooms and f.reads.catalogue.field(str(target), "terrain") == "ROAD":
                road_to_road = True
    if not road_to_road and "ROAD" not in entry["flags"]:
        return -1.0
    name = "dirt" if terrain == "ROAD" else "trail"
    if terrain in ("CITY", "INDOORS"):
        name = "paved"
    elif terrain in ("HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"):
        name = "gravel"
    if styled:
        name = str(style)
    if name not in presentation.ROAD_WIDTH:
        return math.nan
    return float(presentation.ROAD_WIDTH[name])


def secret_sides(catalogue, rid):
    exits = catalogue.rooms[rid]["exits"]
    bits = 0
    for side in range(4):
        if presentation.secret_door(exits.get(ml.HORIZONTAL[side], {})):
            bits |= 1 << side
    return bits


def centred_cell(layout, rid):
    rect = ml.rect_of(layout, rid)
    if not gm.equal_approx2(gm.rect_size(rect), gm.ONE2) \
            or not gm.is_equal_approx(gm.clampf(ml.scale_of(layout, rid) / rect_index.relief_scale(layout, rid), 0.01, 1.0), 1.0):
        return None
    centre = gm.rect_center(rect)
    cell = Vector2i(gm.roundi(centre[0]), gm.roundi(centre[1]))
    return cell if gm.equal_approx2(centre, Vector2(float(cell[0]), float(cell[1]))) else None


def snapshot(f, rid):
    catalogue, layout = f.catalogue, f.layout
    exits = catalogue.rooms[rid]["exits"]
    lists = [ml.beside(layout, rid, side) for side in range(4)]
    near = PackedStringArray()
    if has_secret(catalogue, rid):
        near.append(rid)
    for side in range(4):
        for other in lists[side]:
            room = str(other)
            if room not in near and room in catalogue.rooms and has_secret(catalogue, room):
                near.append(room)
    sides = []
    for side in range(4):
        if len(ml.edge_cells(layout, rid, side)) > 1:
            return {}
        entry = exits.get(road_offsets.SIDES[side], {})
        targets = PackedStringArray(str(target) for target in entry.get("outgoing", []))
        following, back = PackedStringArray(), bytearray()
        back_way = road_offsets.SIDES[(side + 2) & 3]
        for other in lists[side]:
            room = str(other)
            following.append(room)
            bits = 0
            if room in catalogue.rooms:
                way = catalogue.rooms[room]["exits"].get(back_way, {})
                if rid in way.get("outgoing", []):
                    bits |= road_offsets.BACK_LEADS
                if presentation.secret_door(way):
                    bits |= road_offsets.BACK_SECRET
            back.append(bits)
        here = {"next": following, "targets": targets, "secret": presentation.secret_door(entry), "back": bytes(back)}
        every = bool(near)
        only = -1 if every else road_offsets.partner(here, rid, side, False, {})
        here["crossing"] = [crossing(f, rid, following[k], lists) if every or k == only else None for k in range(len(following))]
        if presentation.road(f.w, rid, road_offsets.SIDES[side]).get("width"):
            to_hand_front(f.layout, rid, side, here, "DOOR" in entry.get("flags", []))
        sides.append(here)
    return {"id": rid, "rect": ml.rect_of(layout, rid), "dims": ml.dims_of(layout, rid), "sides": sides, "near": near}


def to_hand_front(layout, rid, side, here, door):
    if ml.frame_of(layout, rid) != ml.WORLD or road_offsets.partner(here, rid, side, False, {}) >= 0:
        return
    way = road_offsets.SIDES[side]
    for portal in layout.doors.portals_from.get(rid, ()):
        target = next((t for t in here["targets"] if t not in here["next"]), None)
        if portal.get("dir") != way or target is None or ml.frame_of(layout, target) == ml.WORLD or not hand_front.moves_way(portal, door):
            continue
        rect = ml.rect_of(layout, rid)
        centre = gm.rect_center(rect)
        step = hand_front.along(portal["hand_front"]["along"]) / grid.CELL_UNITS
        at = (centre[0] + step, centre[1]) if side % 2 else (centre[0], centre[1] + step)
        here["next"].append(target)
        here["back"] += bytes((0,))
        here["crossing"].append(Vector2(*at))
        return


def crossing(f, a, b, lists):
    found = geometry.way_crossing(f.w, a, b, lists)
    return None if found is None else Vector2(float(found[0]), float(found[1]))


def has_secret(catalogue, rid):
    exits = catalogue.rooms[rid]["exits"]
    return any(presentation.secret_door(exits[direction]) for direction in exits)
