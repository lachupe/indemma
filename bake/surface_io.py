"""The surface's inputs and outputs: what tools/surface_bake.py reads (surface_inputs()), the files it writes
(write_surface(), write_paint()) and the stage that runs it (surface_stage()).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import hashlib
import json
import os
import zlib

import numpy as np

from bake import house_pads, land_codecs, marsh, socket_bed, socket_fit, steps, water_model
from bake.common import WATER_TERRAINS, UnionFind, log, write_deflated
from bake.fine import natural_places, realised_over_cellars, water_of_the_land
from bake.grid import sides_touch
from bake.rect_points import rect_of
from bake.surface_paint import PAINT_MARGIN
from bake.surface_recipe import CARVED_ROCK
from bake.world_io import WorldFolder, as_folder




def water_bodies(rooms, natural):
    """{room id: its water body} of every room of water (its terrain, a natural place's, in WATER_TERRAINS): the rooms of water its exits join,
    either way and any way (up and down too), are one body, named by its least id. Water runs from reach to reach as one sloping sheet only
    within one body; between two bodies a step is a fall (water_bake.real_fall(), FIX.267: 7658 A Washed-out Trail, a room of shallow water
    no exit joins to the river far below it, was ramped into that river, its water drawn 7 under its level)."""
    wet = sorted((i for i, r in rooms.items() if natural.get(i, r.get("terrain")) in WATER_TERRAINS), key=int)
    union = UnionFind(key=int)
    for i in wet:
        union.find(i)
    for i in wet:
        for _direction, targets, _flags in rooms[i]["exits"]:
            for t in targets:
                if t in union.parent and t != i:
                    union.join(i, t)
    return {i: union.find(i) for i in wet}


UP_WAY = socket_bed.UP_WAY   # units: a way up from a room of the world stands this over it (planes_faces.STEP_DEFAULT)


def land_rooms_of(specs, realised, given, rooms=None):
    """FEAT.118: the realised rooms of storey 0 of a miniature whose rooms are land rooms of the bake ({id: {"space", "lift", "scale", "f"}}), `given`
    by the client ({id: {"space", "lift"}}). Each has the floor its level gives it: the room's height over its miniature's lowest level (`lift`,
    world units) over the group's floor: the median of the floors its ways in give (a walked way meets the room it walks to, a way up stands over it), else of its rooms' floors (the coarse land under each rect) less their lifts: the prior the plane
    solve starts from, the ways in and the land placing the group. `scale`: the miniature's, the side of a room's rect in cells (a whole cell is 1)."""
    out = {}
    spec_f = {s["id"]: float(s["f"]) for s in specs}
    for i, e in (given or {}).items():
        if i in spec_f and i in realised and int(realised[i][4]) == 0:
            out[i] = {"space": e["space"], "lift": float(e["lift"]), "scale": min(1.0, float(realised[i][2]), float(realised[i][3]))}
    groups = {}
    for i, e in out.items():
        groups.setdefault(e["space"], []).append(i)
    for members in groups.values():
        climb_lifts(out, members, realised, rooms or {})
        # the ways in from the world's rooms place the group: a walked way meets the room it walks to at its floor, a way up stands STEP over it
        # (one rule with the sockets' beds: bake/socket_bed.py); a group of one room of a whole cell, a place the land already is, keeps its own
        # land: its neighbours' floors are no better prior for it than the coarse land under its rect, and a mountain room placed by them moved
        # a massif's floors, FEAT.118 P2
        ways = socket_bed.ways_in(members, rooms or {}, spec_f, inside=out, lift={i: out[i]["lift"] for i in members})
        base = socket_bed.bed_level([w[0] for w in ways], [spec_f[i] - out[i]["lift"] for i in members],
                                    keep_own=len(members) == 1 and out[members[0]]["scale"] >= 1.0)
        for i in members:
            out[i]["f"] = float(np.float16(base + out[i]["lift"]))
    return out


def climb_lifts(out, members, realised, rooms):
    """FEAT.118 P2: a CLIMB up between two open rooms of one miniature that touch stands the upper one over the lower by the step of a way up
    between two neighbours of the world (planes_faces.step_of(), neighbour: 6 a ledge, 8 a cliff), not by the client's storey at the miniature's
    scale: 1.5 at half scale was a grass bank under a man's height, and the climb had no wall to climb (113182 Dry Gulch up to its ledge 113193,
    "a rocky ledge higher on the gulch's steep side"; the user, 2026-10-21: "a much more radical drop. To justify the up / down exits"). The
    rooms over the upper one rise with it; a built floor keeps its lift (its model's storey)."""
    for lo in sorted(members, key=lambda m: (out[m]["lift"], int(m))):
        room = rooms.get(lo)
        if room is None or room["terrain"] in BUILT_TERRAINS:
            continue
        for direction, targets, flags in room["exits"]:
            if direction != "up" or "CLIMB" not in flags:
                continue
            for hi in targets:
                if hi not in members or hi == lo or rooms[hi]["terrain"] in BUILT_TERRAINS \
                        or not sides_touch(tuple(realised[lo][:4]), tuple(realised[hi][:4])):
                    continue
                # only a step the words name in the land (a cliff, a ledge, rocks, a hill, a slope): a climb they do not place there is
                # no face (17175 Lookout, the crown of two burnt trees over 16739: the default step stood the tree's crown on a mound)
                words = room.get("desc", "") + " " + rooms[hi].get("desc", "")
                if not any(rx.search(words) for rx, _ in steps.STEP_WORDS_NEIGHBOUR):
                    continue
                short = steps.step_of(words, neighbour=True) - (out[hi]["lift"] - out[lo]["lift"])
                if short <= 0.0:
                    continue
                over = out[hi]["lift"]
                for m in members:
                    if out[m]["lift"] >= over - 1e-6:
                        out[m]["lift"] += short


BUILT_TERRAINS = ("INDOORS", "TUNNEL", "CAVERN", "UNDERWATER", "CITY")     # surface_plates.PLATE_TERRAINS and a town's: a floor of its model


def surface_inputs(rooms, specs, info, fixed, deathtraps, realised, coarse, water, box, texels, fine, detail, extras):
    """What tools/surface_bake.py reads (a plain dict, also what --surface-dump pickles)."""
    wanted = {spec["id"] for spec in specs} | set(fixed) | set(deathtraps)
    natural = natural_places(rooms)
    bodies = water_bodies(rooms, natural)
    marshy = marsh.marshiness(rooms)
    mp = {}
    for i in wanted:
        room = rooms.get(i)
        if room is None:
            continue
        entry = {"name": room["name"], "terrain": natural.get(i, room["terrain"]), "natural": i in natural, "exits": [(d, list(t), list(f)) for d, t, f in room["exits"]],
                 "x": room["x"], "y": room["y"], "z": room["z"], "rect": tuple(rect_of(room))}
        if room.get("house_model"):
            # FIX.668: a building model stands over it: its floor is the land's round it, levelled under the model (bake/house_pads.py)
            entry.update(terrain=house_pads.land_terrain(i, rooms), house_model=room["house_model"])
        # a marsh's words give its water (bake/marsh.py); a built room carved from the rock its rock floor (surface_plates.class_of())
        if i in deathtraps or i in fixed or room["terrain"] == "SHALLOW" or (room["terrain"] == "INDOORS" and CARVED_ROCK.search(room.get("desc") or "")):
            entry["desc"] = room["desc"]
        if room.get("deck_front"):
            entry["deck_front"] = room["deck_front"]      # FIX.807: the client's deck (fine.attach_deck_fronts()); water_verdict.is_deck_room() reads it
        if str(i) in marshy:
            entry["marsh"] = marshy[str(i)]      # BAKE.5 M1: the one marsh rule (bake/marsh.py marshiness()), read by the water and planes stages
        if i in bodies:
            entry["water_body"] = bodies[i]
        mp[i] = entry
    land_rooms = land_rooms_of(specs, realised, extras.pop("land_rooms", None), rooms)
    # a realised room of water on its space's ground is the water's (fine.water_of_the_land()): not realised to the surface (a blob plate,
    # in the water bake's reaches, no terrace), and it keeps its own floor in the miniature levels as a land room does (room_planes.solve())
    water_land = water_of_the_land(rooms, realised, (extras.get("levels") or {}).get("rooms") or {})
    return {"box": dict(box), "texels": texels, "coarse": np.asarray(coarse, np.float32), "water": None if water is None else np.asarray(water, np.float32),
            "detail": detail, "specs": [{"id": s["id"], "rect": tuple(s["rect"]), "f": land_rooms[s["id"]]["f"] if s["id"] in land_rooms else s["f"], "words": s["words"]}
                                        for s in specs],
            "land_rooms": {i: {k: v for k, v in e.items() if k != "f"} for i, e in land_rooms.items()},
            "info": {i: {"sides": e["sides"], "core": e["core"], "inset": e["inset"], "floor": e["floor"]} for i, e in info.items()},
            "fixed": {i: dict(e) for i, e in fixed.items()}, "deathtraps": sorted(deathtraps), "realised": sorted(i for i, r in realised.items() if int(r[4]) == 0 and i not in water_land),
            "water_of_the_land": sorted(water_land, key=int),
            "realised_over_cellars": realised_over_cellars(realised),
            "map": mp, "fine_old": fine, "deck_fronts": {i: r["deck_front"] for i, r in sorted(rooms.items()) if r.get("deck_front")}, **extras}


def write_surface(folder, result, box, texels):
    """The solved surface's files beside the grid: cuts.bin, rock.bin, surface_mask.bin, surface.json, corridors.bin (docs/current/bake-pipeline.md, "Outputs and their readers").
    Returns world.json's `surface` entry."""
    cuts = result["cuts"]
    write_deflated(os.path.join(folder, "cuts.bin"), np.ascontiguousarray(cuts).tobytes())
    rock = result["rock"]
    write_deflated(os.path.join(folder, "rock.bin"), np.ascontiguousarray(rock).tobytes())
    owned = result["owned"]
    write_deflated(os.path.join(folder, "surface_mask.bin"), np.packbits(owned.reshape(-1), bitorder="little").tobytes())
    with open(os.path.join(folder, "surface.json"), "w") as handle:
        json.dump(result["document"], handle, separators=(",", ":"))
        handle.write("\n")
    write_deflated(os.path.join(folder, "corridors.bin"), json.dumps(result["corridors"], separators=(",", ":")).encode())
    water = result.get("water")
    if water is not None:
        water_model.write_runs(WorldFolder(folder), water["runs"], 9)          # (write_deflated()'s level)
        water_model.write_document(WorldFolder(folder), water["document"], end="\n", separators=(",", ":"))
    ys, xs = np.nonzero(owned)
    area = []
    if len(xs):
        area = [int(xs.min()) + box["west"], box["north"] - int(ys.max()), int(xs.max()) + box["west"], box["north"] - int(ys.min())]
    document = result["document"]
    return {"mode": document["mode"], "tool": "tools/surface_bake.py", "areas": [area] if area else [],
            "mask": {"file": "surface_mask.bin", "width": int(owned.shape[1]), "height": int(owned.shape[0]), "format": "1 bit a cell, least significant bit first, rows north to south, deflated", "owned_cells": int(owned.sum())},
            "cuts": {"file": "cuts.bin", "width": int(cuts.shape[1]), "height": int(cuts.shape[0]), **land_codecs.cuts_spec()},
            "rock": {"file": "rock.bin", "width": int(rock.shape[1]), "height": int(rock.shape[0]), "texels_per_room": texels,
                     "format": "RG8 a coarse texel, deflated: R share of its points with a step steeper than 45 degrees (255 = all), G the largest step between two neighbouring points (units * 8)"},
            "paint": write_paint(folder, result.get("paint")),
            "water": ({"file": "water.json", "runs": "water.bin", "format": "deflated int32 little-endian runs [row, first column, length, reach id] of height_fine's points",
                       "reaches": len(water["document"]["reaches"]), "runs_count": int(len(water["runs"])), "steps": len(water["document"]["steps"])} if water is not None else None),
            "document": "surface.json", "corridors": "corridors.bin", "timing": document["timing"], "plates": len(document["plates"]),
            "corridor_count": document["corridors"]["count"], "steep_walks": document["corridors"]["steep"], "cuts_made": document["cuts"]}


def surface_entrances(spaces):
    """Every way into a space from a room of the world, for the surface (surface_bake.room_cuts(), plate_rule()): {"room", "side"
    (north/east/south/west/up/down), "display" ("portal", "miniature", "hidden" or "plain"), "icon", "main", "by", "cells" ([x, y]: a portal's
    footprint, the cells its model takes)}, the main one of each space first. None where the client's answer says no entrances (an answer
    made before them): the surface then takes every compass exit off the grid for a portal's door, as it did."""
    # A space with no way in from the world has none listed; an answer with none at all was made before them.
    if all(space.get("portals") is None for space in spaces.values()):
        return None
    found = []
    for space_id in sorted(spaces):
        for p in spaces[space_id]["portals"] or []:
            found.append({"space": space_id, "room": p["room"], "side": p["dir"], "display": p["display"], "icon": p["icon"],
                          "main": p["front"], "by": p["by"], "cells": [list(c) for c in p["cells"]]})
    return found


def write_paint(folder, paint):
    """The paint's files it is given (surface_bake.paint_classes_layer(): paint_classes.bin, before the planes stage; paint_layers(): paint.bin and
    paint_ways.bin, after it, bake/paint_stage.py), deflated; docs/current/bake-pipeline.md, "Outputs and their readers". `folder`: a path or a
    WorldFolder. Returns world.json's `surface.paint` entry (with each file's sha256, which --verify reads back): `written` only once paint.bin
    is, or {"written": False} when the bake made none."""
    if not paint:
        return {"file": "paint.bin", "written": False}
    world = as_folder(folder)
    entry = {"written": False, "cells": paint["cells"], "seconds": paint["seconds"]}
    if paint.get("stats") is not None:
        entry["stats"] = paint["stats"]
    for key, name, array, per, fmt in (
            ("points", "paint.bin", paint.get("paint"), 8, "RGBA8 a fine point, deflated: R the plate (the room's floor share), G the walked path's distance from its centre "
             "line over its half width / 4 (0.25 its edge, 1 four half widths and more), B the path's kind and wear (a trail 0..0.5, a road 0.65, cobbles 0.9), A wet ground"),
            ("classes", "paint_classes.bin", paint.get("classes"), 2, "RGBA8, deflated: the rooms' terrains as weights, blurred over a cell with a noise warp: R forest, G marsh, "
             "B stony (hills half, mountains and rock rooms whole), A brush; grass is what is left"),
            ("ways", "paint_ways.bin", paint.get("ways"), 8, "RGBA8 a fine point, deflated, the same points as paint.bin: RG the offset from the point to the nearest walked "
             "route's centre line in units (east, south; 128 + 16 a unit), B that route's half width (32 a unit), A 255 where a route is that near (0: none)")):
        if array is None:
            continue
        data = zlib.compress(np.ascontiguousarray(array).tobytes(), 9)
        world.write_bytes(name, data)
        entry[key] = {"file": name, "width": int(array.shape[1]), "height": int(array.shape[0]), "per_cell": per, "format": fmt,
                      "sha256": hashlib.sha256(data).hexdigest(), "bytes": len(data)}
    entry["written"] = "points" in entry
    entry["file"] = "paint.bin"
    entry["what"] = ("Both over the cells `cells` [west, south, east, north] (inclusive), rows north to south: the surface's area and %d cells round it. "
                     "Snow is the shader's (height, slope, aspect); rock is rock.bin's and the cuts'." % PAINT_MARGIN)
    return entry


def edge_houses(path):
    """The edge table's house records (edges.json.gz `houses`, EdgeTable.house_records(): fact house.front), [] without the file: the one
    grouping of a house's rooms, its model and front, which bake/house_pads.py pads."""
    import gzip
    import json
    import os
    if not path or not os.path.exists(path):
        return []
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle).get("houses") or []


def surface_stage(solved, rooms, specs, info, fixed, deathtraps, realised, in_spaces, coarse, water, box, texels, fine, detail):
    """The solved surface (tools/surface_bake.py): replaces the stamped grid. `solved`: {"mode", "workers", "dump", "land_extras", "summits", "rivers", "open_sides"}."""
    from bake import surface_bake
    if water is None:
        water = np.zeros_like(coarse)
    extras = {"summits": solved.get("summits") or [], "rivers": solved.get("rivers") or [], "open_sides": solved.get("open_sides") or {},
              "ridges": (solved.get("land_extras") or {}).get("ridges", []), "lakes": (solved.get("land_extras") or {}).get("lakes", []),
              "entrances": solved.get("entrances"), "falls": solved.get("falls") or [], "ledges": solved.get("ledges") or [],
              "waded": solved.get("waded") or [],
              "canyon_members": solved.get("canyon_members") or [], "canyon_gorges": solved.get("canyon_gorges") or [], "mountain": solved.get("mountain"),
              # the sea (FIX.271): the hand's rooms of the sea, its level, the rooms of water the floor stage stood at it (water_floors())
              "sea_rooms": sorted(solved.get("sea_rooms") or (), key=int), "sea_water": sorted(solved.get("sea_water") or (), key=int),
              "water_held": sorted(solved.get("water_held") or (), key=int),
              "sea_cliffs": [list(c) for c in solved.get("sea_cliffs") or ()]}      # FIX.617: the water runs to a sea cliff's foot (water_bake.cliff_feet())
    if solved.get("sea_level") is not None:
        extras["sea_level"] = float(solved["sea_level"])
    extras["land_rooms"] = solved.get("land_rooms") or {}
    extras["houses"] = edge_houses(solved.get("edges"))      # FIX.934 slice 3: the house records the pads stand on (bake/house_pads.py)
    extras["way_down_reach"] = float(solved.get("way_down_reach") or 0.0)     # FIX.731: the settle input's (WayRules.small_plate_reach())
    # FEAT.287: the special places (gems_hand.json) whose beds the surface lays (bake/socket_bed.py), their rooms by the bake's ids
    from bake import hand_layers
    id_of = {"mume:%s" % room["server"]: i for i, room in rooms.items() if room.get("server")}
    extras["sockets"], extras["sockets_refused"] = socket_bed.resolve(hand_layers.gems(), id_of, socket_bed.gem_pieces())
    socket_fit.give_hidden(extras["sockets"], rooms)        # a HIDDEN way into a model: its wall stays plain wall (R5)
    extras["floor_sockets"] = socket_bed.floor_rows(hand_layers.gems(), id_of, socket_bed.gem_pieces(), rooms)
    from bake import gem_nodes
    gem_nodes.give_levels(extras["sockets"], solved.get("bed_floors") or {})     # an AWAY gem's bed at its node's solved floor
    extras["miniatures"] = solved.get("miniatures") or {}
    extras["land_cells"] = [list(c) for c in solved.get("land_cells") or ()]      # FIX.662: a miniature's footprint cells no room takes (bake/spaces.py land_cells())
    extras["levels"] = solved.get("levels") or {"rooms": {}, "spaces": {}}
    # the rooms under the water (bake/fine.py under_water_of(): no plate of the land): the water's bed goes down to their stand
    from bake.fine import under_water_of
    from bake.miniature_levels import lift_of        # its lift under the water's level (FIX.914: no relief of a front room elsewhere)
    offsets = extras["levels"].get("rooms") or {}
    extras["under_water"] = {i: {"rect": list(realised[i][:4]), "host": host, "lift": lift_of(offsets.get(i))}
                             for i, host in sorted(under_water_of(rooms, in_spaces, realised).items(), key=lambda kv: int(kv[0]))}
    # every room's cell on the land as the bake places it (a space's rooms too, which have no plate): the land a river's gentle bank keeps
    # off (bake/valleys.py near_rooms(), FIX.372), the cells the far rivers keep off (arda_cache.room_cells())
    from bake.arda_cache import room_cells
    extras["room_cells"] = [list(c) for c in room_cells(rooms)]
    inputs = surface_inputs(rooms, specs, info, fixed, deathtraps, realised, coarse, water, box, texels, fine, detail, extras)
    if solved.get("dump"):
        import pickle
        with open(solved["dump"], "wb") as handle:
            pickle.dump(inputs, handle, protocol=4)
        log("  the surface's inputs written to %s" % solved["dump"])
    from bake import constraints_cache
    constraints_cache.announce(solved.get("resume"), solved.get("dump"))         # the whole map's constraints kept for the planes stage and the paint (FEAT.223 J2)
    result = surface_bake.build(inputs, solved["mode"], solved.get("workers"), log, cache=solved.get("cache"), resume=solved.get("resume"), keep=solved.get("tile_keep"))
    result["old_fine"] = fine
    return result
