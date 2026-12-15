"""Publish the seated room and its frame into the final layout on a verified portal edit."""
from __future__ import annotations

import contextlib
import json
import os
import sys
from types import SimpleNamespace

from bake.inputs import input_view, portal_change
from bake.layout import baked_layout as baked, land_layout, portal_frame
from bake.shared import game_file, manifest, paths

ROOM = baked.kind_of(baked.ROOM, baked.SEAT)
SPACE = baked.kind_of(baked.SPACE, baked.SEAT)
INPUTS = portal_change.KINDS + (ROOM, SPACE, "cell", "frame_land:out")
PACKS = {"7:edges.var", "7:edges.json.gz", "7:manifest.json", "7:hand_receipts.json", "7s:side_pieces.bin",
         "7s:frame_land.bin", "7s:side_ways.json.gz", "7s:hand_receipts.json", "8w:ways.var", "8w:ways.json.gz"}
PLACES = "layout/places/"
CELLS = portal_frame.CELLS
FIT = "layout/fit_answers"
POSE = {CELLS, portal_frame.SPACES, "layout/frames/chain"}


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
        return None
    return dict(room=move.room, frame=move.frame, key=move.key, cell=tx.get("layout_room", move.key)["cell"])


def pieces(tx, room, frame):
    old = tx.get(baked.ROOM, room)
    space = tx.get(baked.SPACE, frame)
    fresh = tx.get(ROOM, room)
    seated = tx.get(SPACE, frame)
    if not old or not space or not fresh or not seated or old.get("layout/frames/frame_of") != frame:
        return None
    if any(v != old.get(k) for k, v in fresh.items() if not k.startswith(PLACES)):
        return None
    if CELLS not in seated or any(v != space.get(k) for k, v in seated.items() if k not in POSE):
        return None
    before, after = (baked.plain(row[CELLS]) for row in (space, seated))
    at = [key for key, ids in before.items() if room in ids]
    to = [key for key, ids in after.items() if room in ids]
    if len(at) != 1 or len(to) != 1 or at[0][2] != to[0][2] or before.pop(at[0]) != [room] or after.pop(to[0]) != [room]:
        return None
    if before != after or any(cell[2] == at[0][2] for cell in before):
        return None
    kept = {k: v for k, v in old.items() if not k.startswith(PLACES)}
    return {**kept, **fresh}, {**space, **seated}


def grounds(tx, cat, views, folder):
    from bake.layout_rooms import solve
    from bake.ways import ground_asks
    laid = land_layout.LandLayout.of_state(cat.layout, land_layout.Land(folder), {})
    asks = ground_asks.GroundAsks(laid)
    world = SimpleNamespace(catalogue=solve.rule_catalogue(cat))
    changes = {}
    for rid, view in views.items():
        if not ({"up", "down"} & view["steps"].keys()):
            continue
        old = tx.get(baked.GROUND, rid)
        if old is None or "pc" in old:
            return None
        sides = asks.way_sides(world, cat.layout, rid)
        new = {k: v for k, v in old.items() if k != "gw"}
        if sides:
            new["gw"] = baked.Encoder().value(sides)
        if old != new:
            changes[rid] = new
    return changes


def records(tx, change, folder):
    room, frame = change["room"], change["frame"]
    updates = pieces(tx, room, frame)
    if not updates:
        return None
    got = input_view.current(tx, paths.map_path(), None, manifest.PROJECT)
    rebuilt = portal_frame.rebuild(tx, got, frame, room, change["key"], tx.get(baked.SPACE, frame))
    if not rebuilt:
        return None
    cat, fresh, views = rebuilt
    space = updates[1]
    if any(space.get(k) != v for k, v in fresh[baked.SPACE, frame].items()):
        return None
    if frame not in cat.layout.fit_answers or FIT not in space:
        return None
    space[FIT] = baked.Encoder().value(cat.layout.fit_answers[frame])
    changed = grounds(tx, cat, views, folder)
    if changed is None:
        return None
    return updates[0], space, changed


def export(store, base, change):
    from bake.layout_py import found_tool, layout_found, overlay_bake, overlay_load
    from bake.layout_rooms import solve
    from bake.people import people_pieces
    from bake.props import pieces as props_pieces
    from bake.shared import found_layer
    tx = store.reader()
    updates = records(tx, change, os.path.join(base, "in"))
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
        for rid, record in updates[2].items():
            tx.put(baked.GROUND, rid, record, baked.WRITER)
    print("layout: retained placements, updated overlay, one seated room, its portal and %d ground records" % len(updates[2]))
    return 0


if __name__ == "__main__":
    from bake.shared.store import Store
    with contextlib.closing(Store(paths.bake_store())) as opened:
        sys.exit(export(opened, sys.argv[1], json.loads(sys.argv[2])))
