"""Replay a fixed portal's isolated storey against the saved land or seat layout."""
from __future__ import annotations

from bake.inputs import input_view, portal_change
from bake.layout import baked_layout as baked, land_layout
from bake.layout_rooms import portal_move, stair_pieces
from bake.shared import game_file, manifest
from bake.ways import land_ways, way_pieces


def replay(tx, got, move, stage):
    frame, room = move.frame, move.room
    space = tx.get("layout_space", frame)
    staged = baked.Staged(tx, stage)
    previous = staged.get(baked.SPACE, frame)
    old = staged.get(baked.ROOM, room)
    if not space or not previous or not old or space["origin"] != "hand" or space["claimed"] != space["members"]:
        return None
    if old.get("layout/frames/frame_of") != frame or set(space["members"]) != move.members:
        return None
    entry = tx.get("entry", input_view.LAYOUT_ROOM.partition("#")[0] + "#spaces#" + frame)
    if not entry or portal_move.space_schema.said_display(entry) != "portal":
        return None
    fit = portal_move.space_schema.said_fit(entry)
    if "cell_at" not in fit or "size" not in fit or fit.get("own"):
        return None
    keys = {str(tx.get("room", k)["map_id"]): k for k in tx.readers("layout_room", (frame,))}
    if keys.keys() != move.members or keys.get(room) != move.key:
        return None
    views = {rid: tx.get("layout_room", key) for rid, key in keys.items()}
    if not portal_move.isolated(room, views, space):
        return None
    selected = set(keys) | {space["front"]}
    for rid, view in views.items():
        if view["frame"] != frame or view["realised"] or view["fronts_from"] or tx.get("layout_stair", keys[rid]) is not None:
            return None
        selected.update(view["incoming"])
        for targets in view["steps"].values():
            selected.update(targets)
    cat = portal_move.catalogue_of(got, selected)
    if cat is None:
        return None
    hand = {rid: tx.get("entry", input_view.LAYOUT_ROOM + key) or {} for rid, key in keys.items()}
    positions = portal_move.layout_found.room_positions({"rooms": game_file.json_parsed(hand)})
    check = portal_move.geometry(cat, frame, space, game_file.json_parsed(entry), positions)
    if not check or any(views[rid][name] != value for rid, row in check.items() for name, value in row.items()):
        return None
    pieces = baked.split(baked.way_state_of(cat, cat.layout))
    fresh = pieces[baked.ROOM, room]
    if any(not name.startswith("layout/places/") and fresh.get(name) != old.get(name) for name in old.keys() | fresh.keys()):
        return None
    cells = "layout/frames/cells"
    held = baked.plain(previous[cells])
    after = pieces[baked.SPACE, frame][cells]
    target = tuple(views[room]["cell"])
    origin = [cell for cell, rooms in held.items() if room in rooms]
    if len(origin) != 1 or origin[0][2] != target[2] or held.pop(origin[0]) != [room]:
        return None
    if any(cell[2] == target[2] for cell in held):
        return None
    held[target] = [room]
    if held != baked.plain(after):
        return None
    staged.put(baked.SPACE, frame, {**previous, cells: after}, baked.WRITER)
    staged.put(baked.ROOM, room, fresh, baked.WRITER)
    return {f"cell_rooms:{frame}|{x},{y},{z}" for x, y, z in (origin[0], target)}


def local(tx, changes, since, map_folder, source, stage, say):
    from bake.room_rules.room_facts.catalogue import Catalogue
    from bake.rooms import transform_rooms
    move = portal_change.single(tx, changes, since, (way_pieces.END,) if stage == baked.SEAT else ())
    if move is None:
        return None
    got = input_view.current(tx, map_folder, None, manifest.PROJECT)
    cells = replay(tx, got, move, stage)
    if cells is None:
        return None
    got.notes[transform_rooms.NAME] = Catalogue.read(map_folder)
    world = transform_rooms.world_of(tx, got, local=True)
    front = stair_pieces.ids_of(tx, world.catalogue.ids)
    ways = land_ways.ways_on(tx, world, land_layout.Land(source), front, stage)
    ways.changed_cells = cells
    say("ways on the %s: %s in %s, %d rooms in the portal, 2 layout pieces submitted" % (
        stage, move.room, move.frame, len(move.members)))
    return ways
