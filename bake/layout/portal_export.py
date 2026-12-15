"""Publish the seated room and its frame into the final layout on a verified portal edit."""
from __future__ import annotations

import contextlib
import json
import os
import sys

from bake.inputs import portal_change
from bake.layout import baked_layout as baked
from bake.shared import game_file, manifest, paths

ROOM = baked.kind_of(baked.ROOM, baked.SEAT)
SPACE = baked.kind_of(baked.SPACE, baked.SEAT)
INPUTS = portal_change.KINDS + (ROOM, SPACE, "frame_land:out", "frame_storeys:out")
PACKS = {"7:edges.var", "7:edges.json.gz", "7:manifest.json", "7:hand_receipts.json", "7s:side_pieces.bin",
         "7s:frame_land.bin", "7s:side_ways.json.gz", "7s:hand_receipts.json", "8w:ways.var", "8w:ways.json.gz"}
PLACES = "layout/places/"
CELLS = "layout/frames/cells"


def plan(tx, held, change):
    since = held["seq"]
    changed = tx.changed(tuple(held["kinds"]), since)
    local = [(kind, key) for kind, key in changed if kind in portal_change.KINDS]
    move = portal_change.single(tx, local, since)
    if not move or move.room != change["room"] or move.frame != change["frame"]:
        return None
    targets = {(ROOM, move.room), (SPACE, move.frame)}
    if not targets.issubset(changed):
        return None
    for kind, key in changed:
        if kind in portal_change.KINDS or (kind, key) in targets:
            continue
        if kind == "frame_land:out" and key == move.frame:
            continue
        if kind == "frame_storeys:out" and key.rsplit("|", 2)[0] == move.frame:
            continue
        return None
    return dict(room=move.room, frame=move.frame, cell=tx.get("layout_room", move.key)["cell"])


def pieces(tx, room, frame):
    old = tx.get(baked.ROOM, room)
    space = tx.get(baked.SPACE, frame)
    fresh = tx.get(ROOM, room)
    seated = tx.get(SPACE, frame)
    if not old or not space or not fresh or not seated or old.get("layout/frames/frame_of") != frame:
        return None
    if any(v != old.get(k) for k, v in fresh.items() if not k.startswith(PLACES)):
        return None
    if CELLS not in seated or any(v != space.get(k) for k, v in seated.items() if k != CELLS):
        return None
    before, after = (baked.plain(row[CELLS]) for row in (space, seated))
    at = [key for key, ids in before.items() if room in ids]
    to = [key for key, ids in after.items() if room in ids]
    if len(at) != 1 or len(to) != 1 or at[0][2] != to[0][2] or before.pop(at[0]) != [room] or after.pop(to[0]) != [room]:
        return None
    if before != after or any(cell[2] == at[0][2] for cell in before):
        return None
    kept = {k: v for k, v in old.items() if not k.startswith(PLACES)}
    return {**kept, **fresh}, {**space, CELLS: seated[CELLS]}


def export(store, base, change):
    from bake.layout_py import found_tool, layout_found, overlay_bake, overlay_load
    from bake.layout_rooms import solve
    from bake.people import people_pieces
    from bake.props import pieces as props_pieces
    from bake.shared import found_layer
    tx = store.reader()
    updates = pieces(tx, change["room"], change["frame"])
    if not updates:
        return 76
    old = os.path.join(base, "tmp", "previous")
    out = os.path.join(base, "out")
    with open(os.path.join(old, layout_found.LAND_FILE)) as handle:
        file = json.load(handle)
    previous = game_file.read_file(os.path.join(old, overlay_bake.FILE))["found_land"]
    if file["placements"] != previous["placements"] or file["land"] != previous["land"]:
        return 76
    project, map_path = manifest.PROJECT, paths.map_path()
    people, props = people_pieces.doc_of(tx), props_pieces.rooms_of(tx)
    path = os.path.join(project, overlay_load.FOUND_LAYER[len(overlay_load.RES):])
    search = found_tool.tool_state(map_path, project, people, layout_found.read(path), found_layer.load(path, part=found_layer.stamps),
                                   props, solve.PROPS_LAYER)
    previous["placements"] = file["placements"] = layout_found.placement_inputs(search.overlay.props["data"])
    layout_found.write_land(out, file)
    del search
    laid = found_tool.game_state(map_path, project, people, file, props, solve.PROPS_LAYER)
    laid.overlay.props["found_land"] = previous
    overlay_bake.write(laid.overlay, laid.catalogue, out, solve.PROPS_LAYER)
    with store.tx() as tx:
        tx.put(baked.ROOM, change["room"], updates[0], baked.WRITER)
        tx.put(baked.SPACE, change["frame"], updates[1], baked.WRITER)
    print("layout: retained placements, updated overlay, one seated room and its portal")
    return 0


if __name__ == "__main__":
    from bake.shared.store import Store
    with contextlib.closing(Store(paths.bake_store())) as opened:
        sys.exit(export(opened, sys.argv[1], json.loads(sys.argv[2])))
