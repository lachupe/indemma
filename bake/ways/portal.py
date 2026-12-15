"""Replay a fixed portal's isolated storey against the saved land or seat layout."""
from __future__ import annotations

from bake.inputs import input_view, portal_change
from bake.layout import baked_layout as baked, land_layout, portal_frame
from bake.layout_rooms import stair_pieces
from bake.shared import manifest
from bake.ways import land_ways, way_pieces


def replay(tx, got, move, stage):
    frame, room = move.frame, move.room
    staged = baked.Staged(tx, stage)
    previous = staged.get(baked.SPACE, frame)
    old = staged.get(baked.ROOM, room)
    if not old or old.get("layout/frames/frame_of") != frame:
        return None
    rebuilt = portal_frame.rebuild(tx, got, frame, room, move.key, previous)
    if not rebuilt:
        return None
    _, pieces, views = rebuilt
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
    staged.put(baked.SPACE, frame, {**previous, **pieces[baked.SPACE, frame]}, baked.WRITER)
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
