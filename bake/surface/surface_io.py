"""The surface's inputs and outputs: what tools/surface_bake.py reads (surface_inputs()), the files it writes
(write_surface(), write_paint()) and the stage that runs it (surface_stage()).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import json
import os

import numpy as np

from bake.shared import vocab
from bake.shared import keyed_table
from bake.shared import keys
from bake.surface import house_pads
from bake.planes.building_size import model_size
from bake.water import water_model
from bake.water import marsh
from bake.sockets import socket_bed, socket_fit
from bake.shared import land_codecs, steps
from bake.shared.common import WATER_TERRAINS, UnionFind, log, write_deflated
from bake.land.fine import natural_places, realised_over_cellars, water_of_the_land
from bake.shared.grid import sides_touch
from bake.inputs.miniature_levels import on_ground
from bake.inputs.rect_points import rect_of
from bake.surface.paint_files import write_paint
from bake.shared.surface_recipe import CARVED_ROCK
from bake.shared.world_io import WorldFolder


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


UP_WAY = socket_bed.UP_WAY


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


BUILT_TERRAINS = vocab.terrain("built_or_dug")


def surface_inputs(rooms, specs, info, fixed, deathtraps, realised, coarse, water, box, texels, fine, detail, extras):
    """What tools/surface_bake.py reads (a plain dict, also what --surface-dump pickles)."""
    wanted = {spec["id"] for spec in specs} | set(fixed) | set(deathtraps)
    trodden = extras.pop("trodden", {})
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
        if room.get("house_floor"):
            entry.update(terrain=house_pads.land_terrain(i, rooms), house_floor=True)
        if room.get("built_floor"):
            entry["built_floor"] = True
        if room.get("hidden"):
            entry["hidden"] = list(room["hidden"])
        if i in deathtraps or i in fixed or room["terrain"] == "SHALLOW" or (room["terrain"] == "INDOORS" and CARVED_ROCK.search(room.get("desc") or "")):
            entry["desc"] = room["desc"]
        if room.get("dry_ground"):
            entry["dry_ground"] = room["dry_ground"]
        if i in trodden:
            entry["trodden"] = trodden[i]
        if room.get("deck_front"):
            entry["deck_front"] = room["deck_front"]
        if str(i) in marshy:
            entry["marsh"] = marshy[str(i)]
        if i in bodies:
            entry["water_body"] = bodies[i]
        mp[i] = entry
    land_rooms = land_rooms_of(specs, realised, extras.pop("land_rooms", None), rooms)
    water_land = water_of_the_land(rooms, realised, (extras.get("levels") or {}).get("rooms") or {})
    return {"box": dict(box), "texels": texels, "coarse": np.asarray(coarse, np.float32), "water": None if water is None else np.asarray(water, np.float32),
            "detail": detail, "specs": [{"id": s["id"], "rect": tuple(s["rect"]), "f": land_rooms[s["id"]]["f"] if s["id"] in land_rooms else s["f"], "words": s["words"]}
                                        for s in specs],
            "land_rooms": {i: {k: v for k, v in e.items() if k != "f"} for i, e in land_rooms.items()},
            "info": {i: {"sides": e["sides"], "core": e["core"], "inset": e["inset"], "floor": e["floor"]} for i, e in info.items()},
            "fixed": {i: dict(e) for i, e in fixed.items()}, "deathtraps": sorted(deathtraps), "realised": sorted(i for i, r in realised.items() if int(r[4]) == 0 and i not in water_land),
            "water_of_the_land": sorted(water_land, key=int),
            "realised_over_cellars": realised_over_cellars(realised),
            "lifted": sorted((str(r) for r, e in ((extras.get("levels") or {}).get("rooms") or {}).items() if not on_ground(e)), key=int),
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
        water_model.write_runs(WorldFolder(folder), water["runs"], 9)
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
            "document": "surface.json", "corridors": "corridors.bin", "tiles": len(result["tiles"]), "plates": len(document["plates"]),
            "corridor_count": document["corridors"]["count"], "steep_walks": document["corridors"]["steep"], "cuts_made": document["cuts"]}


def surface_entrances(spaces):
    """Every way into a space from a room of the world, for the surface (surface_bake.room_cuts(), plate_rule()): {"room", "side"
    (north/east/south/west/up/down), "display" ("portal", "miniature", "hidden" or "plain"), "icon", "main", "by", "cells" ([x, y]: a portal's
    footprint, the cells its model takes)}, and `ground_room` where the way's cells lie on a footprint a hand gave a ground room, the main one
    of each space first. None where the client's answer says no entrances (an answer
    made before them): the surface then takes every compass exit off the grid for a portal's door, as it did."""
    if all(space.get("portals") is None for space in spaces.values()):
        return None
    found = []
    for space_id in sorted(spaces):
        ground = spaces[space_id].get("ground_room")
        footprint = set(map(tuple, spaces[space_id].get("footprint") or ()))
        for p in spaces[space_id]["portals"] or []:
            stands = {"ground_room": ground} if ground and footprint.intersection(map(tuple, p["cells"])) else {}
            found.append({"space": space_id, "room": p["room"], "side": p["dir"], "display": p["display"], "icon": p["icon"],
                          "main": p["front"], "by": p["by"], "cells": [list(c) for c in p["cells"]], **stands})
    return found


def edge_houses(table):
    return (table or {}).get("houses") or []


def surface_stage(solved, rooms, specs, info, fixed, deathtraps, realised, in_spaces, coarse, water, box, texels, fine, detail, beside=None):
    from bake.shared.common import Clock
    from bake.surface import surface_bake
    clock = Clock()
    if water is None:
        water = np.zeros_like(coarse)
    extras = {"summits": solved.get("summits") or [], "rivers": solved.get("rivers") or [], "open_sides": solved.get("open_sides") or {},
              "ridges": (solved.get("land_extras") or {}).get("ridges", []), "lakes": (solved.get("land_extras") or {}).get("lakes", []),
              "entrances": solved.get("entrances"), "falls": solved.get("falls") or [],
              "waded": solved.get("waded") or [],
              "canyon_members": solved.get("canyon_members") or [], "canyon_gorges": solved.get("canyon_gorges") or [], "mountain": solved.get("mountain"),
              "sea_rooms": sorted(solved.get("sea_rooms") or (), key=int), "sea_water": sorted(solved.get("sea_water") or (), key=int),
              "water_held": sorted(solved.get("water_held") or (), key=int),
              "banks": solved.get("banks") or {},
              "sea_cliffs": [list(c) for c in solved.get("sea_cliffs") or ()]}
    from bake.inputs.hand_readers import walk_grades
    grades = walk_grades((solved.get("land_extras") or {}).get("walks"))
    extras["walks"] = sorted(({"rooms": sorted(pair, key=int), "grade": grade} for pair, grade in grades.items()), key=lambda row: [int(room) for room in row["rooms"]])
    if solved.get("sea_level") is not None:
        extras["sea_level"] = float(solved["sea_level"])
    extras["land_rooms"] = solved.get("land_rooms") or {}
    extras["houses"] = edge_houses(solved.get("edges"))
    extras["house_sizes"] = {h["model"]: model_size(h["model"]) for h in extras["houses"] if h.get("model")}
    if solved.get("resume"):
        missing = [path for path, size in extras["house_sizes"].items() if size is None]
        if missing:
            raise ValueError("Cannot measure house models for the kept surface. Check the worktree assets before step 5: %s" % ", ".join(missing))
    extras["way_down_reach"] = float(solved.get("way_down_reach") or 0.0)
    extras["way_hole_margin"] = float(solved.get("way_hole_margin") or 0.0)
    from bake.inputs import hand_layers
    id_of = keys.room_index(rooms)
    hand_ways = keyed_table.column(keyed_table.load(hand_layers.path_of("readings"))["rooms"], "trodden")
    extras["trodden"] = {id_of[key]: sorted(d for d, style in sides.items() if style == "trail") for key, sides in hand_ways.items() if key in id_of}
    extras["sockets"], extras["sockets_refused"] = socket_bed.resolve(hand_layers.gems(), id_of, socket_bed.gem_pieces())
    socket_fit.give_hidden(extras["sockets"], rooms)
    extras["floor_sockets"] = socket_bed.floor_rows(hand_layers.gems(), id_of, socket_bed.gem_pieces(), rooms)
    from bake.sockets import gem_nodes
    gem_nodes.give_levels(extras["sockets"], solved.get("bed_floors") or {})
    extras["miniatures"] = solved.get("miniatures") or {}
    extras["land_cells"] = [list(c) for c in solved.get("land_cells") or ()]
    extras["levels"] = solved.get("levels") or {"rooms": {}, "spaces": {}}
    from bake.land.fine import under_water_of
    from bake.inputs.miniature_levels import lift_of
    offsets = extras["levels"].get("rooms") or {}
    extras["under_water"] = {i: {"rect": list(realised[i][:4]), "host": host, "lift": lift_of(offsets.get(i))}
                             for i, host in sorted(under_water_of(rooms, in_spaces, realised).items(), key=lambda kv: int(kv[0]))}
    extras["room_cells"] = [list(c) for c in solved["room_cells"]]
    inputs = surface_inputs(rooms, specs, info, fixed, deathtraps, realised, coarse, water, box, texels, fine, detail, extras)
    clock.lap("inputs gathered")
    if solved.get("dump"):
        import pickle
        with open(solved["dump"], "wb") as handle:
            pickle.dump(inputs, handle, protocol=4)
        log("  the surface's inputs written to %s" % solved["dump"])
        clock.lap("inputs written")
    from bake.surface import constraint_pieces
    constraint_pieces.announce(solved.get("tile_keep"))
    result = surface_bake.build(inputs, solved["mode"], solved.get("workers"), log, cache=solved.get("cache"), resume=solved.get("resume"), keep=solved.get("tile_keep"), beside=beside)
    result["old_fine"] = fine
    clock.lap("surface")
    log(clock.line("surface_stage"))
    return result
