"""The client's local spaces, rooms' rectangles and trodden paths from found.json's `bake` section (bake_paths ... rect_of).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B2), which re-exports every name."""
from __future__ import annotations

import json
import math
import os
import sys

from bake.shared import found_layer
from bake.shared.common import PROJECT, log
from bake.inputs.rect_points import rect_of      # a room's rectangle: the bake's one accessor (FIX.800 step 8)


def bake_paths(given, found_path=None):
    """The client's trodden paths (`found bake-input`'s `paths`, docs/current/ground-and-ways.md, "Trodden paths" P5) from `given` (a file in the
    shape `--out=FILE` writes) or found.json's `bake` section, whose staleness client_spaces() already judged: a list
    of {"kind", "from", "to" (map ids), "cells" (the free cells in order, (x, y) tuples), "river", "steep"}, sorted
    by key. Empty where there are none (an older bake section): the bake is then what it was without them. A missing or unreadable
    file is refused."""
    if given:
        with open(given) as handle:
            answer = json.load(handle)
    else:
        answer = found_part(found_path)["bake"]
    paths = []
    for _key, entry in sorted((answer.get("paths") or {}).items()):
        paths.append({"kind": str(entry.get("kind", "")), "from": str(entry.get("from", "")), "to": str(entry.get("to", "")),
                      "cells": [(int(c[0]), int(c[1])) for c in entry.get("cells", [])],
                      "river": bool(entry.get("river", False)), "steep": bool(entry.get("steep", False))})
    return paths


FOUND_PATH = found_layer.PATH


def found_read(found):
    """The bake stages' shape of found.json `found` (the parsed file, taken as found_layer.view() takes it): its `bake` section, the
    facts and the spaces (no map hash, ADR 0255: the answers are keyed by stable room keys and hold for any map they bind in). Nothing in
    it lies outside the view found_layer.sum_of() keys the bake by; the stamps are found_layer.stamps()'."""
    found = found_layer.view(found)
    return {"bake": found.get("bake") or {}, "facts": found.get("facts") or {}, "spaces": found.get("spaces") or {}}


def found_part(found_path=None):
    """found_read() of the found layer at `found_path` (default FOUND_PATH): the one way a bake stage reads found.json."""
    return found_read(found_layer.load(found_path))


def found_bake(map_path, found_path=FOUND_PATH, allow_stale=False):
    """The client's spaces as found.json keeps them (docs/current/map-knowledge.md, "The found layer"): its `bake` section, the
    list `tools/spaces.gd rooms` wrote before R.4's landing 8, made by `found bake-input` from the shipped layers alone, and the sum of
    the data it was baked from: (answer, {"data": found_layer.sum_of()}). The stamps judge, they are not recorded.
    Exits, saying what to run, where found.json is missing or holds no `bake`, or holds a `bake` stamped for other layers
    than the header's (an `accept` clears the stamp; a `run`
    that found the layers changed brings the header up to date and leaves the stamp): the land would be baked under
    the rooms of an old layout. `allow_stale` turns the stamp's refusal into a warning."""
    run_it = "run `./run.sh --headless --no-header --script tools/found.gd -- --map=%s bake-input`" % os.path.abspath(map_path)
    try:
        found = found_layer.load(found_path)
        stamps = found_layer.load(found_path, part=found_layer.stamps)
    except (OSError, ValueError) as error:
        sys.exit("cannot read %s (%s); give --spaces FILE" % (found_path, error))
    read = found_read(found)
    bake = read["bake"]
    if not bake.get("spaces") and not bake.get("positions"):
        sys.exit("%s has no `bake` section; %s (or give --spaces FILE)" % (found_path, run_it))
    stamp = stamps["bake"]
    layers = stamps.get("layers") or {}
    if not stamp or stamp != layers.get("layout_inputs", ""):
        message = ("the `bake` section of %s is stale: stamped for the layers %r, the header's are %r (found.json's spaces or "
                   "the shipped layers changed since); %s" % (found_path, stamp, layers.get("layout_inputs", ""), run_it))
        if not allow_stale:
            sys.exit(message + " (or --allow-stale-bake)")
        log("  warning: " + message)
    return bake, {"data": found_layer.sum_of(found_path)}


def client_spaces(map_path, given, rooms, found_path=FOUND_PATH, allow_stale=False, source=None):
    """Every local space standing in the world, as the client's rules and overlay find them: {id: {"front" (the front way's
    outside room), "rooms" (a set of map ids), "footprint" (cells), "portals"}}, and where the rooms of the
    world stand in Indemma wherever that is not MMapper's cell -- moved by a hand's `position` or by the
    client's rules (docs/current/editor-and-map-edits.md, "Hand positions the map moved"): {map id: (x, y, z)}. Also the rectangles of the rooms of the world
    that are not their own cell (sized over several cells, or floats from R2): {map id: (west, south, width, height)}
    in cells, the cell c spanning [c - 0.5, c + 0.5) (the output's `rects`, which an older client leaves out).
    Read from `given`, a file in the shape `found bake-input --out=FILE` writes (it wins over anything), else from
    found.json's `bake` section (found_bake(): the shipped layers alone). The old third way, asking the client
    headless (`tools/spaces.gd rooms`, --ask-client), went with R.4's landing 8. `source`, a dict, is filled with
    where the list came from, for world.json. (None, {}, {}) where the given file cannot be read."""
    if source is None:
        source = {}
    if not given:
        bake, said = found_bake(map_path, found_path, allow_stale)
        source["from"] = "found"
        source["found"] = said
        return spaces_of(bake, rooms, source)
    source["from"] = "file"
    try:
        with open(given) as handle:
            answer = json.load(handle)
    except (OSError, ValueError):
        return None, {}, {}
    return spaces_of(answer, rooms, source)


def spaces_of(answer, rooms, source=None):
    """(spaces, positions, rects) of an answer in the shape `found bake-input` writes (client_spaces()). The realised
    miniature rooms (held by a space, drawn in the world frame as rectangles of it: `realised`, an answer made after
    height-field step 1) go to source["realised"] as {map id: (west, south, width, height, storey)}."""
    if source is not None and answer.get("realised"):
        source["realised"] = {str(k): tuple(float(v) for v in rect[:5]) for k, rect in (answer.get("realised") or {}).items()
                              if str(k) in rooms and isinstance(rect, list) and len(rect) >= 5}
    if source is not None and answer.get("land_rooms"):
        # FEAT.118: the realised rooms of a miniature whose rooms are land rooms of the bake ({map id: {"space", "lift"}}: the room's height over
        # its miniature's lowest level, world units); only rooms the client realised on storey 0
        source["land_rooms"] = {str(k): {"space": str(v.get("space", "")), "lift": float(v.get("lift", 0.0))}
                                for k, v in (answer.get("land_rooms") or {}).items()
                                if str(k) in rooms and isinstance(v, dict) and str(k) in (source.get("realised") or {})}
    if source is not None and answer.get("levels"):
        # FIX.366: the realised rooms' lifts off their outermost space's ground, and how each space stands (its level kind and front room):
        # the bake gives the space its level (bake/inputs/miniature_levels.py)
        # `storey` (FIX.716): its storey in the miniature less the entrance's, so miniature_levels.dug() stands a cellar under the land
        # `lift` (FIX.366): its lift alone, which miniature_levels.on_ground() reads
        # `relief_at` (FIX.914): the spot inside its front room a space stands at, where the bake reads the relief off its own land
        # (miniature_levels.relief_of()); the answer carries no relief of the last baked world (its old `offset`, never read again)
        source["levels"] = {str(k): {"space": str(v.get("space", "")), "lift": float(v.get("lift", 0.0)), "storey": int(v.get("storey") or 0)}
                            for k, v in (answer.get("levels") or {}).items()
                            if str(k) in rooms and isinstance(v, dict) and str(k) in (source.get("realised") or {})}
        source["space_levels"] = {str(k): dict({"by": str(v.get("floor_by", "")), "front": str(v.get("front_room", "")),
                                                "display": str(v.get("display", "")),
                                                "footprint": [(int(c[0]), int(c[1])) for c in v.get("footprint") or () if int(c[2]) == 0],
                                                "front_at": next((tuple(float(c) for c in p["at"][:2]) for p in v.get("portals") or ()
                                                                  if p.get("front") and len(p.get("at") or ()) >= 2), None)},
                                               **({"relief_at": tuple(float(c) for c in v["relief_at"][:2])} if v.get("relief_at") else {}),
                                               **{"ground_room": str(p.get("room", "")) for p in v.get("portals") or ()
                                                  if not p.get("front") and p.get("stands") == "room"})
                                  for k, v in (answer.get("spaces") or {}).items() if isinstance(v, dict)}
    found = answer.get("spaces", {})
    placed = answer.get("positions", {})
    shaped = answer.get("rects", {})
    rects = {}
    for room_id, rect in shaped.items():
        if str(room_id) in rooms and isinstance(rect, list) and len(rect) >= 4:
            rects[str(room_id)] = tuple(float(v) for v in rect[:4])
    positions = {}
    for room_id, cell in placed.items():
        if str(room_id) in rooms and isinstance(cell, list) and len(cell) == 3:
            positions[str(room_id)] = placed_cell(cell)
            # A place off the whole cells (the client sends whole cells today, MapLayout.cell_of(); a float `at`
            # would arrive here if it ever sent the centre): the room's cell is the one holding its centre, and
            # the land is laid under the cell-sized rectangle round that centre, unless the client sent its own.
            if any(float(v) != math.floor(float(v)) for v in cell[:2]) and str(room_id) not in rects:
                rects[str(room_id)] = (float(cell[0]) - 0.5, float(cell[1]) - 0.5, 1.0, 1.0)
    spaces = {}
    for space_id, entry in found.items():
        # The space's ways in from the world, its Portals (FEAT.83, the bake answer's `portals`), the front first; none in an
        # answer made before them. The front way's outside room (`front`, "<room> <direction>", also a way out only, which has
        # no Portal) stands for the space where the land asks for one room.
        portals = [{"room": str(p.get("room", "")), "dir": str(p.get("dir", "")), "to": str(p.get("to", "")),
                    "display": str(p.get("display", "")), "icon": str(p.get("icon", "")),
                    "by": str(p.get("by", "")), "front": bool(p.get("front", False)),
                    "cells": [(int(c[0]), int(c[1])) for c in p.get("cells", []) if int(c[2]) == 0]}
                   for p in entry.get("portals", []) if str(p.get("room", "")) in rooms]
        front = next((p for p in entry.get("portals", []) if p.get("front")), None)
        spaces[space_id] = {"front": str(entry.get("front", "")).split(" ")[0], "rule": str(entry.get("rule", "")),
                            "rooms": {str(r) for r in entry.get("rooms", []) if str(r) in rooms},
                            "footprint": [(int(c[0]), int(c[1])) for c in entry.get("footprint", []) if int(c[2]) == 0],
                            # A hand stood the space on its front Portal's outside room's floor (LayoutPlacement's floor_by).
                            "stands_front": bool(front) and front.get("stands") == "room",
                            # who made the space (a hand or the rules) and where its front Portal's model stands (cells), for
                            # the warp's anchors in a space drawn away from its rooms' MMapper cells (bake/land/warp.py with_stand_cells())
                            "origin": str(entry.get("origin", "")),
                            "front_at": (float(front["at"][0]), float(front["at"][1])) if front and len(front.get("at") or []) >= 2 else None,
                            "portals": portals if "portals" in entry else None}
        if "room_cells" in entry:
            # FIX.662: a miniature's footprint cells its rooms take on any storey (LayoutLand.ground_cells(), the client's rule); the rest is the land's
            spaces[space_id]["room_cells"] = [(int(c[0]), int(c[1])) for c in entry["room_cells"] if int(c[2]) == 0]
    return spaces, positions, rects


def land_cells(spaces):
    """FIX.662: the cells of the miniatures' footprints no room of theirs takes on any storey (the answer's `room_cells`): the world's land,
    which the surface owns (bake/surface/owned_cells.py), never the miniature's own ground. Sorted [x, y]."""
    out = set()
    for entry in (spaces or {}).values():
        if entry.get("room_cells") is None:
            continue
        taken = {tuple(c) for c in entry["room_cells"]}
        out.update(tuple(c) for c in entry.get("footprint") or () if tuple(c) not in taken)
    return [list(c) for c in sorted(out)]


WAY_IN_REACH = 3        # cells: a space's front room stands for it to a room this near (a raised pair's reach, bake/land/room_heights.py)


def way_in_of(spaces):
    """{room of a space: the space's front room} of spaces_of()'s spaces: the front room stands for the space on the land. A room in two
    spaces takes the front of the one whose id sorts last, whatever order the spaces come in."""
    return {r: spaces[sid]["front"] for sid in sorted(spaces) if spaces[sid].get("front") for r in spaces[sid]["rooms"]}


def cut_off_ways(rooms, inside, way_in):
    """The ways of the rooms of `inside` that the spaces cut off from it, every exit of the room leading into a space the land leaves out, heard
    through each space's front room (way_in_of()) where it stands within WAY_IN_REACH cells: {room: [(direction, front room, flags)]}. The Rock
    Top 14719, whose one way is down into the Crevice in the Rock 14720 (a cave instance since FEAT.212 step 2), heard no room in the height
    solve or the story and stood on the bare prior, 8.9 under the land round it (bake/land/pits.py's ringed stand; package s1126a's verify,
    2026-11-26). One rule for the solve (room_heights()) and the story (story_links()). A room any exit joins to `inside` has none."""
    out = {}
    for i in inside if way_in else ():
        room = rooms[i]
        if any(t in inside and t != i for _d, targets, _f in room["exits"] for t in targets):
            continue
        for direction, targets, flags in room["exits"]:
            for t in targets:
                j = way_in.get(t)
                if j in inside and j != i and max(abs(rooms[j]["x"] - room["x"]), abs(rooms[j]["y"] - room["y"])) <= WAY_IN_REACH:
                    out.setdefault(i, []).append((direction, j, flags))
    return out


def land_floors(floors, frames, off=(), keep=()):
    """The floors (room id -> floor) of the rooms that stand on the world's land, for the side passes (bake/coarse_plan/coarse_bodies.py, bake/side_pieces/side_compose.py):
    a room with a floor that no local frame holds. `frames` is the edge bake's export (edges.json.gz `frames`, FrameGeometry.of(): every room
    whose MapLayout.frame_of() is not the world's), so the land is what the client draws in the world's frame, one rule with the client and
    with bake/side_pieces/side_frames.py, which lays the frames' rooms (no side laid twice). A room of a space realised into the world (a miniature's room,
    762 In a Tree-top) and a room off storey 0 drawn in the world stand on the land; a room of an instance never (FIX.397: no thicket where
    the Paddock of an instance stood at its MMapper cell). FIX.411: until then a second rule (the rooms of no space, plus the realised ones)
    left out world rooms the bake had no floor for when it composed. `off` (off_land()): rooms drawn a storey over or under the land of their
    cell, not on it but those of `keep` (rooms up a tree: their sides are their canopy at their own platform)."""
    held = {str(r) for frame in (frames or {}).values() for r in (frame.get("rooms") or {})}
    held |= {str(r) for r in off} - {str(r) for r in keep}
    return {str(i): v for i, v in floors.items() if isinstance(v, (int, float)) and str(i) not in held}


def vacated_cells(rooms, spaces, realised=None):
    """The cells on storey 0 the rooms of the local spaces left (FIX.442; the user, 2026-11-10: instances "will be a very common case"):
    {(x, y): [room ids]}, each a cell MMapper draws a room of a space on (storey 0, not realised into the world) that no room standing on
    the world's land takes (a world room's rect on storey 0, a realised room's) and that has a room of the land among its eight neighbours.
    A space's footprint on such a cell keeps its own level (the entrance model's ground: world_bake laid() lays it first), held as the
    cell's plain land all the same (MAPEDIT.530: the stone temple's footprint over Alkarambar's cell was dug by 12664's drop). The one rule the land and the side pass read:
    the land lays such a cell as plain ground at its neighbours' level, never solved free under a neighbour's drop (bake/planes/planes_region.py);
    heights.json `vacated` hands the cells to the side pass, which lays a course facing one as a course facing land (bake/side_pieces/side_pieces.py).
    `rooms`: the world's rooms after apply_positions()/apply_rects(); `spaces`: client_spaces()'; `realised`: {room: (west, south, width,
    height, storey)}."""
    realised = realised or {}
    held = {r for space in spaces.values() for r in space["rooms"]}
    taken = set()
    for room_id, room in rooms.items():
        if room_id in realised:
            rect, storey = tuple(realised[room_id][:4]), int(realised[room_id][4])
        elif room_id not in held:
            rect, storey = rect_of(room), int(room["z"])
        else:
            continue
        if storey == 0:
            west, south, wide, deep = rect
            taken.update((x, y) for y in range(math.floor(south + 0.5), math.ceil(south + deep + 0.5))
                         for x in range(math.floor(west + 0.5), math.ceil(west + wide + 0.5)))
    out = {}
    for room_id in sorted(held - set(realised), key=str):
        room = rooms.get(room_id)
        if room is None or int(room["z"]) != 0:
            continue
        cell = (int(room["x"]), int(room["y"]))
        if cell in taken:
            continue
        if any((cell[0] + dx, cell[1] + dy) in taken for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy):
            out.setdefault(cell, []).append(room_id)
    return out


def vacated_levels(cells, room_cells, land_of, seat_limit):
    """The level the land lays each vacated cell at (FIX.442, vacated_cells()): the mean of the floors of the land's rooms round it (its eight
    neighbours; `room_cells`: {(x, y): [floor of each room there]}), seated on the land the rooms shape without it (`land_of(cell)`: its
    heights) where that mean stands more than `seat_limit` off it, as a footprint is (world_bake laid()). {cell: level}; a cell with no room
    round it is left out (the land there is the land's own)."""
    out = {}
    for (x, y) in sorted(cells):
        around = [v for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy for v in room_cells.get((x + dx, y + dy), ())]
        if not around:
            continue
        level = sum(around) / len(around)
        under = list(land_of((x, y)) or ())
        land = sum(under) / len(under) if under else level
        out[(x, y)] = land if abs(level - land) > seat_limit else level
    return out


def lay_vacated(by_texel, cells, room_cells, texels_of, land_at, seat_limit):
    """world_bake laid(): each vacated cell's texels no room, rect, ramp or footprint laid yet (`by_texel`: texel -> [levels], changed in place;
    `texels_of(cell)`, `land_at(texel)`: the land without the rooms) laid at vacated_levels(); a room's rect or a gap's ramp already there wins.
    Solved free such a cell was a hollow (MAPEDIT.530: Alkarambar's cells under the drop north of 12664, 7.2 deep). Returns the cells laid."""
    free_of = {cell: [t for t in texels_of(cell) if not by_texel.get(t)] for cell in cells}
    levels = vacated_levels({c: f for c, f in free_of.items() if f}, room_cells, lambda cell: [land_at(t) for t in free_of[cell]], seat_limit)
    for cell, level in levels.items():
        for texel in free_of[cell]:
            by_texel[texel] = [level]
    return len(levels)


def land_spaces(spaces_source):
    """The ids of the spaces whose realised rooms are land rooms of the bake (FEAT.118: layout_hand.json `land: rooms`, found bake-input `land_rooms`)."""
    return {e["space"] for e in (spaces_source.get("land_rooms") or {}).values()}


VACATED_IN = 1.0         # units: a course facing a vacated cell whose pieces all fell is laid again from this far into the cell (bake/side_pieces/side_pieces.py)


def faces_vacated(world, e, sides):
    """Whether edge `e` (bake/side_pieces/side_pieces.py) is one room's side (no room across) facing a vacated cell (FIX.442: world["vacated"], heights.json's;
    `sides`: direction -> (dx, dy)): its course is a course facing land, never `emptied`."""
    vacated = world.get("vacated") or ()
    a = world["rooms"].get(e.get("a"))
    if not vacated or e.get("b") or a is None or e.get("dir_a") not in sides:
        return False
    dx, dy = sides[e["dir_a"]]
    return (int(a["x"]) + dx, int(a["y"]) + dy) in vacated


def cells_mask(cells, ex_c, ny_c, owner):
    """The points of a planes window in `cells` (`ex_c`, `ny_c`: each point's position in cells, the cell c spanning [c - 0.5, c + 0.5)) that
    no room's stand owns (`owner` < 0): the spaces' footprints and the vacated cells (FIX.442), plain land the planes stage holds at the
    level the bake laid it, which no neighbour's side fact reaches into (bake/planes/planes_region.py)."""
    import numpy as np
    out = np.zeros(np.shape(owner), bool)
    if not cells:
        return out
    fx, fy = np.floor(np.asarray(ex_c) + 0.5).astype(np.int64), np.floor(np.asarray(ny_c) + 0.5).astype(np.int64)
    for (x, y) in cells:
        if fx.min() <= x <= fx.max() and fy.min() <= y <= fy.max():
            out |= (fx == x) & (fy == y)
    return out & (np.asarray(owner) < 0)


def drawn_floors(rows, levels=None, fixed=None):
    """The floor each room of heights.json's `rows` is drawn at (LayoutLand.baked_floor(): a realised room's `stand` where it has one, else its
    `floor`), for the side passes (FIX.411: 762 In a Tree-top stands 4.6 over its floor, on 619 Majestic Trees' cell). Before the planes stage
    writes the stands and levels (the fine grid's rows), `levels` (found.json bake.levels: room -> {space, lift}) stands a room lifted off its
    space's ground by more than LIFT_OFF_LAND, or dug under it (a cellar, miniature_levels.lifted_off()), its lift off its floor (its own floor:
    no relief of its front room, FIX.914). `fixed` (heights.json `fixed`): a bridge or a
    deck, which the grid does not hold, at its deck's floor."""
    from bake.inputs.miniature_levels import STOREY, lift_of, lifted_off
    out = {}
    for rid, row in rows.items():
        floor = row["floor"]
        if "stand" in row:
            floor = row["stand"]
        elif "level" not in row and lifted_off((levels or {}).get(rid)):
            floor = float(floor) + lift_of(levels[rid])
        out[rid] = floor + STOREY * int(row.get("realised_storey") or 0)       # a realised room on another storey (off_storey_rows())
    for rid, row in (fixed or {}).items():
        out.setdefault(str(rid), row["floor"])
    return out


def off_land(rows, levels=None):
    """The rooms of heights.json's `rows` drawn a storey or more over or under the land of their cell (FIX.957): a room the story keeps off
    storey 0 (bake/land/story.py story_document(): a `storey`), or a room whose drawn floor (drawn_floors(), `levels` its) stands half a storey
    or more off its floor, a land room (`land`, FEAT.118) on its own floor aside. The land's side passes lay none of their sides on the land
    but a tree room's canopy at its own platform (side_compose.land_world()); side_frames.world_storeys() lays them on their own floors
    (off_storeys())."""
    from bake.inputs.miniature_levels import STOREY
    drawn = drawn_floors(rows, levels)
    return {str(rid) for rid, row in rows.items()
            if int(row.get("storey") or 0) != 0 or (not row.get("land") and abs(float(drawn[rid]) - float(row["floor"])) >= STOREY / 2)}


def off_storeys(rows, levels=None):
    """{room: storey} of off_land()'s rooms: the story's `storey`, else the realised storey the game draws it on (0 for a room of storey 0
    drawn off its land)."""
    return {rid: int(rows[rid].get("storey") or rows[rid].get("realised_storey") or 0) for rid in off_land(rows, levels)}


def land_kept(source):
    """The land rooms (FEAT.118: spaces.json `land_rooms`) of storey 0, which keep their own floor (heights.json's `land`)."""
    realised = source.get("realised") or {}
    return {i: e for i, e in (source.get("land_rooms") or {}).items() if int(realised.get(i, (0, 0, 0, 0, 1))[4]) == 0}


def story_rows(fine_rooms, story, finished, realised_rows=None, land=()):
    """heights.json's rows as bake/land/story.py story_document() will write them, for a pass that runs before the file (the side plan, FIX.411): the stamped
    rooms' (those of `land` marked `land`, land_kept()) and each room off storey 0 with its `floor` and `storey`."""
    rows = {k: dict(v, land=True) if k in land else v for k, v in fine_rooms.items()}
    for i, entry in (story["storeys"].items() if finished else ()):
        rows[i] = {"floor": round(finished["floors"][i], 3), "storey": entry["storey"]}
    rows.update(realised_rows or {})
    return rows


def placed_cell(at):
    """The cell (x, y, z) of a place the client gave as three numbers: the cell holding the point, the cell c
    spanning [c - 0.5, c + 0.5). `int()` cut a fractional place towards zero, which west of x 0 and south of y 0 is
    the wrong cell (-78.6 became -78, not -79), so the land and the room would have disagreed
    (docs/current/bake-pipeline.md, "Inputs")."""
    return (math.floor(float(at[0]) + 0.5), math.floor(float(at[1]) + 0.5), math.floor(float(at[2]) + 0.5))


def apply_positions(rooms, positions):
    """Stands each room of the world where Indemma has it (client_spaces()), keeping MMapper's cell as
    `mmapper`: the land is shaped, flattened and cut under the rooms where they are drawn. MMapper's own
    coordinates never change. How many rooms moved."""
    for room_id, cell in positions.items():
        room = rooms[room_id]
        room["mmapper"] = (room["x"], room["y"], room["z"])
        room["x"], room["y"], room["z"] = cell
    return len(positions)


def mmapper_cells(rooms):
    """The rooms on MMapper's own cells (the `mmapper` cell apply_positions() keeps), for the warp of Arda to MUME's
    cells (fit_warp()): the warp is the map's georeference, so a room the hand moves for the layout moves no named
    place, river or road of the fit. Until FIX.303 the fit read the moved cells: 119159 alone stands for Caradhras,
    and moving it 6 cells west re-fitted the thin-plate warp 2 km at Hollin and 5 km at the Dark Stream, which raised
    Hollin and the Redhorn road by 7 and dropped the Ancient Broken Road by 35. A copy where a room moved."""
    out = {}
    for room_id, room in rooms.items():
        cell = room.get("mmapper")
        if cell is None:
            out[room_id] = room
        else:
            out[room_id] = dict(room, x=cell[0], y=cell[1], z=cell[2])
    return out


def apply_rects(rooms, rects):
    """Gives each room of the world the client draws over more than its cell its rectangle (client_spaces()),
    as `rect`: the land is laid level under all of it. How many rooms."""
    for room_id, rect in rects.items():
        rooms[room_id]["rect"] = rect
    return len(rects)


