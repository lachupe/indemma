import collections
import copy
import struct
import sys
import time

import numpy as np
from PIL import Image

from bake.inputs.hand_readers import read_hand_rivers, read_hand_summits
from bake.inputs.rect_points import rect_of
from bake.land import arda_rivers, course_joins, horns, land_lay, land_pieces, settle_rows, valleys
from bake.land.area_solve import area_land, changed_by_area, collar_texels, drop_land, raise_land
from bake.land.hand import carve_rivers, course_texels, level_hand_rivers, stamp_hand_summits
from bake.land.land_blend import carve_coast, clear_footprint_classes, stand_back
from bake.land.relief_land import raise_summits, relief_land_kept
from bake.land.room_heights import RIVER_TOLERANCE, rising_flows
from bake.land.room_land import room_land
from bake.shared import land_codecs, summit_land, vocab
from bake.shared.common import WATERY, flow_order, log
from bake.shared.grid import cell_texels, cell_texels_of, rect_texels
from bake.side_plan.open_sides import hand_open_sides, listed_sides


CHANGED_TEXEL = 1e-6


def under_summits(surface, rows, width, box, texels, rooms, left_out, rooms_height, water, stated=()):
    """surface let down round the rooms named as peaks (bake/shared/summit_land.py); the rooms' texels and the water (rows x
    columns, above 0) stay, and the texels of the hand's summits and horns (`stated`). Returns the surface and the count of texels let down."""
    h = np.asarray(surface, np.float64).reshape(rows, width)
    guard = np.full((rows, width), np.nan)
    wet = np.asarray(water) > 0
    guard[wet] = h[wet]
    guard.ravel()[list(stated)] = h.ravel()[list(stated)]
    held = set(rooms_height)
    summits = []
    enclosed, under_water = set(vocab.terrain("enclosed")), set(vocab.terrain("water_and_under"))
    for room_id, room in sorted(rooms.items(), key=lambda kv: int(kv[0])):
        if room["z"] != 0:
            continue
        cells = [(i, j) for i, j in rect_texels(rect_of(room), box, texels) if 0 <= i < width and 0 <= j < rows]
        held.update(j * width + i for i, j in cells)
        if cells and room_id not in left_out and summit_land.names_summit(room["name"], room["terrain"], enclosed, under_water):
            across, down = [i for i, _ in cells], [j for _, j in cells]
            floor = sum(surface[j * width + i] for i, j in cells) / len(cells)
            summits.append(((slice(min(down), max(down) + 1), slice(min(across), max(across) + 1)), floor))
    index = np.fromiter(held, np.int64, len(held))
    guard.ravel()[index] = h.ravel()[index] - summit_land.DROP
    out = summit_land.lowered(h, guard, summits, texels)
    return out.ravel().tolist(), int(np.count_nonzero(out < h))


def land_stage(ctx):
    """The coarse land, computed in every pass and written into the context: the areas' land, the ground and the classes, the rivers
    carved, the hand's summits, the coast, the seats and the rivers let down. It reads the stage's record (ctx.land_inputs,
    land_lay.LandInputs), the solve, Arda and the hand's layers and changes none of them; the relief areas' land is kept as pieces
    of this pass's step (land_pieces.of())."""
    inputs, solve, started = ctx.land_inputs, ctx.solve, ctx.started
    rooms, body, left_out, spaces, box, texels, width, rows, prior, shaping = (
        inputs.rooms, inputs.body, inputs.left_out, inputs.spaces, inputs.box, inputs.texels, inputs.width, inputs.rows, inputs.prior,
        inputs.shaping)
    recipe, arda, areas, height = ctx.recipe, ctx.arda, ctx.layer["surface"], ctx.height
    hand_courses, hand_summits, hand_horns = copy.deepcopy(read_hand_rivers()), read_hand_summits(), horns.read_hand_horns()
    falls, pieces = settle_rows.solve_part(getattr(ctx, "settle", None)).get("fall_cells") or [], land_pieces.of(ctx.pass_name)
    heights, land_inputs = recipe["heights"], inputs
    height_report, coast_carved = {}, None
    if not areas:
        rooms_height, corridor_water = land_lay.laid(land_inputs, height, height_report)
        surface = land_lay.blended(land_inputs, rooms_height)
    else:
        before = dict(height)
        before.update(solve["first"])
        old_rooms, _ = land_lay.laid(land_inputs, before, {})
        surface = land_lay.blended(land_inputs, old_rooms)
        rooms_height, corridor_water = land_lay.laid(land_inputs, height, height_report)
        fixed = dict(rooms_height)
        for index, value in collar_texels(rooms_height, land_lay.blended(land_inputs, rooms_height), width, rows, heights.get("follow_rooms", 1) * texels).items():
            fixed.setdefault(index, value)
        changed = {index for index in set(old_rooms) | set(rooms_height)
                   if index not in old_rooms or index not in rooms_height or abs(old_rooms[index] - rooms_height[index]) > CHANGED_TEXEL}
        owned = {}
        for room_id, name in sorted(solve["owner"].items(), key=lambda kv: int(kv[0])):
            room = rooms[room_id]
            if room_id in height and room_id in body and room_id not in left_out:
                for i, j in rect_texels(rect_of(room), box, texels):
                    owned.setdefault(j * width + i, name)
        changed_of = changed_by_area(changed, owned, [area["name"] for area in areas], width, rows)
        for area in areas:
            seeds = set(changed_of[area["name"]])
            for room_id in sorted(area["mask"], key=int):
                room = rooms[room_id]
                if room_id in height and room_id in body and room["terrain"] in shaping and room_id not in left_out:
                    seeds.update(j * width + i for i, j in rect_texels(rect_of(room), box, texels))
            relief = area.get("relief") if area["settings"]["prior"] == "relief" else None
            if relief and area["settings"]["relief_land"]:
                frame = [(rooms[i]["x"], rooms[i]["y"], pair[0], pair[1]) for i, pair in sorted(relief["frame"].items(), key=lambda kv: int(kv[0]))
                         if i in height and i in body and i not in left_out]
                water_cells = {(rooms[i]["x"], rooms[i]["y"]) for i in height if rooms[i]["terrain"] in WATERY} | set(corridor_water)
                cue_rows = [{"at": cue["at"], "height": cue["height"], "kind": cue["kind"],
                             "room": (rooms[cue["room_id"]]["x"], rooms[cue["room_id"]]["y"], height[cue["room_id"]])}
                            for cue in relief["cues"] if cue.get("room_id") in height]
                surface, region, _, _ = relief_land_kept(pieces, area["name"], surface, prior, rooms_height, seeds, width, rows, texels, area["settings"],
                                                        frame, cue_rows, box, water_cells)
            else:
                surface, region, _ = area_land(surface, prior, fixed, seeds, width, rows, texels, area["settings"])
            if area["settings"].get("drops"):
                surface, _ = drop_land(surface, area["settings"]["drops"], rooms, height, rooms_height, box, texels, width, rows)
            if area["settings"].get("raises"):
                surface, _ = raise_land(surface, area["settings"]["raises"], rooms, height, rooms_height, box, texels, width, rows,
                                        falls=falls)
            if relief and not area["settings"]["relief_land"]:
                beside = {}
                for index in rooms_height:
                    i, j = index % width, index // width
                    for ni, nj in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                        if 0 <= ni < width and 0 <= nj < rows and nj * width + ni not in rooms_height:
                            beside[nj * width + ni] = 0.5
                raise_summits(surface, prior, rooms_height, beside, set(region), area["relief"]["cues"], box, width, rows,
                              texels, area["settings"])
            log("  the land of %s: %d texels (%.0fs)" % (area["name"], len(region), time.time() - started))
    per_room = box["ground_texels_per_room"]
    ground_mume, masks = arda["ground_mume"].copy(), [mask.copy() for mask in arda["masks"]]
    far_blue = arda_rivers.far_blue(masks[2])
    river = masks[2].load()
    for x, y in corridor_water:
        i, j = (x - box["west"]) * per_room, (box["north"] - y) * per_room
        for dj in range(per_room):
            for di in range(per_room):
                if 0 <= i + di < masks[2].size[0] and 0 <= j + dj < masks[2].size[1]:
                    river[i + di, j + dj] = max(river[i + di, j + dj], land_codecs.WATER_RIVER)
    height_report["footprint_classes_cleared"] = clear_footprint_classes(masks, spaces, rooms, box, per_room)
    if per_room != texels:
        sys.exit("the coast needs the ground and the heights at the same texels a cell")
    open_sides, sea_rooms = hand_open_sides(ctx.args.map)
    height_report["coast_stands_back"] = stand_back(
        rooms, left_out, settle_rows.solve_part(getattr(ctx, "settle", None)).get("floors") or set(), box, per_room, masks, surface,
        rooms_height, listed_sides(rooms, {i: open_sides[i] for i in sea_rooms}))
    log("  the coast stands back from %(rooms)d dry rooms (%(texels)d texels of the sea taken back, %(raised)d raised)" % height_report["coast_stands_back"])
    height_report["course_joins"] = course_joins.join_ends(hand_courses, far_blue, horns.rooms_of(rooms), box, per_room)
    river_mask = masks[2].load()
    for i, j in [(i, j) for c in hand_courses for i, j, _ in course_texels(c, box, per_room) if 0 <= i < masks[2].size[0] and 0 <= j < masks[2].size[1]]:
        river_mask[i, j] = max(river_mask[i, j], land_codecs.WATER_RIVER)
    if hand_courses:
        ground_mume, masks[2] = arda_rivers.paint_hand(ground_mume, masks[2], hand_courses, box, per_room, recipe["palette"]["river"])
    classes = Image.merge("RGBA", masks)
    surface, carved = carve_rivers(surface, width, rows, masks[2], heights.get("river_below", 0.4), heights.get("river_deepest", 6.0))
    height_report["river_texels_carved"], height_report["river_sides_let_down"] = carved, valleys.carve_sides(surface, width, rows, far_blue, horns.rooms_of(rooms), texels, box)
    if hand_courses:
        height_report["hand_rivers"] = {"courses": [c["id"] for c in hand_courses], "texels_let_down": level_hand_rivers(surface, hand_courses, box, texels, width, rows)}
    room_cells = horns.rooms_of(rooms, left_out)
    before_hand = np.asarray(surface, np.float64)
    if hand_summits:
        height_report["hand_summits"] = {"summits": [c["id"] for c in hand_summits], "texels_raised": stamp_hand_summits(surface, hand_summits, box, texels, width, rows, room_cells)}
    height_report["hand_horns"] = horns.lay_flat(surface, rows, width, box, texels, hand_horns, height, room_cells, horns.places_of(rooms, left_out))
    stated = np.flatnonzero(np.asarray(surface, np.float64) != before_hand)
    coast_spec = recipe.get("coast") or {}
    if coast_spec.get("carve"):
        protected = set()
        for room_id, room in rooms.items():
            if room["z"] == 0 and room_id not in left_out and room["terrain"] not in WATERY:
                protected.update(rect_texels(rect_of(room), box, texels))
        for space in spaces.values():
            for x, y in space["footprint"]:
                protected.update(cell_texels(x, y, box, texels))
        coast_carved = carve_coast(
            coast_spec["carve"], rooms, box, texels, masks, ground_mume, surface, rooms_height, protected, coast_spec.get("carve_outline", {}))
        classes = Image.merge("RGBA", masks)
        log("  the coast carved at %d rooms of the sea (%d texels)" % (
            sum(1 for row in coast_carved if row.get("carved_texels")), sum(row.get("carved_texels", 0) for row in coast_carved)))
    seated = []
    for entry in heights.get("seats", []):
        room, other = rooms.get(str(entry.get("room"))), rooms.get(str(entry.get("level_of")))
        if room is None or other is None:
            seated.append({"room": str(entry.get("room")), "skipped": "no such room"})
            continue
        source = cell_texels_of(other["x"], other["y"], box, texels, width)
        level = struct.unpack("<e", struct.pack("<e", sum(surface[index] for index in source) / len(source)))[0]
        for index in cell_texels_of(room["x"], room["y"], box, texels, width):
            surface[index] = level
        seated.append({"room": str(entry["room"]), "level_of": str(entry["level_of"]), "cell": [room["x"], room["y"]], "level": round(level, 3)})
    if seated:
        height_report["seats"] = seated
    surface, height_report["texels_under_summits"] = under_summits(
        surface, rows, width, box, texels, rooms, left_out, rooms_height, masks[2], stated)
    as_shipped = struct.Struct("<%de" % len(surface))
    surface = list(as_shipped.unpack(as_shipped.pack(*surface)))
    one = struct.Struct("<e")

    texels_of, land_at = room_land(surface, box, texels, width)

    order, _ = flow_order(solve["flows"])
    upstream = collections.defaultdict(list)
    for up, down in solve["flows"]:
        upstream[down].append(up)
    let_down = {}
    for i in order:
        for up in upstream[i]:
            rise = land_at(rooms[i]) - land_at(rooms[up])
            if rise > 0.0:
                for index in texels_of(rooms[i]):
                    surface[index] = one.unpack(one.pack(surface[index] - rise))[0]
                cell = (rooms[i]["x"], rooms[i]["y"])
                let_down[cell] = let_down.get(cell, 0.0) + rise
    rising = rising_flows(solve["flows"], rooms, lambda i: land_at(rooms[i]))
    for row in rising:
        row["solve"] = [round(height[row["from"]], 3), round(height[row["to"]], 3)]
    cuts = sorted(let_down.values())
    on_the_land = {
        "what": "The river's channel (FLOW exits water to water) read on the land as shipped (the mean of each room's cell, float16), after the "
                "cells of the channel that stood over the cell upstream of them were let down to it: how many exits "
                "still lead to a room standing higher by more than the tolerance, each listed",
        "flow_exits": len(solve["flows"]), "tolerance": RIVER_TOLERANCE,
        "cells_let_down": {"cells": len(cuts), "over_0.3": sum(1 for v in cuts if v > 0.3), "over_1": sum(1 for v in cuts if v > 1.0),
                           "median": round(cuts[len(cuts) // 2], 3) if cuts else 0, "max": round(cuts[-1], 3) if cuts else 0},
        "rising": rising}
    rivers = ctx.height_report["rivers"]
    ctx.height_report.update(height_report)
    rivers["on_the_land"] = on_the_land
    if coast_carved is not None:
        ctx.fit_report.setdefault("coast", {})["carved"] = coast_carved
    if pieces is not None:
        pieces.done(log)
    (ctx.surface, ctx.rooms_height, ctx.ground_mume, ctx.masks, ctx.classes, ctx.far_blue, ctx.hand_courses, ctx.hand_summits,
     ctx.per_room) = (surface, rooms_height, ground_mume, masks, classes, far_blue, hand_courses, hand_summits, per_room)
    ctx.mark("land")
