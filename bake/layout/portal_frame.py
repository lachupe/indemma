"""Reconstruct the old portal before accepting its new fit and placement."""
from __future__ import annotations

from types import SimpleNamespace

from bake.inputs import input_view, reading_rows
from bake.layout import baked_layout as baked
from bake.layout_py import ground_choice, layout_placement, map_layout as ml, rule_settings
from bake.layout_rooms import portal_move
from bake.shared import game_file

CELLS = "layout/frames/cells"
SPACES = "layout/frames/spaces"


def rebuild(tx, got, frame, room, moving_key, previous):
    members = set(tx.get("frame", frame)["rooms"])
    space = tx.get("layout_space", frame)
    if not space or not previous or space["origin"] != "hand" or space["claimed"] != space["members"]:
        return None
    if set(space["members"]) != members:
        return None
    entry = tx.get("entry", input_view.LAYOUT_ROOM.partition("#")[0] + "#spaces#" + frame)
    if not entry or portal_move.space_schema.said_display(entry) != "portal":
        return None
    fit = portal_move.space_schema.said_fit(entry)
    if "cell_at" not in fit or "size" not in fit or fit.get("own"):
        return None
    keys = {str(tx.get("room", k)["map_id"]): k for k in tx.readers("layout_room", (frame,))}
    if keys.keys() != members or keys.get(room) != moving_key:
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
    if cat is None or portal_move.by_editor(cat, got.project, frame, members):
        return None
    direction = ml.side_of(space["front_way"]["dir"])
    if direction < 0:
        return None
    dx, dy, _ = ml.OFFSETS[direction]
    x, y, z = ml.mmapper_cell(cat.layout, space["front"])
    reach = rule_settings.of(cat.layout).fit_reach
    for side in range(-reach, reach + 1):
        for depth in range(1, reach + 1):
            cell = (x + dx * depth + dy * side, y + dy * depth + dx * side, z)
            blockers = tx.get("cell", "%d,%d,%d" % cell)
            if blockers:
                selected.update(str(tx.get("room", k)["map_id"]) for k in blockers)
                break
    hand = {rid: tx.get("entry", input_view.LAYOUT_ROOM + key) or {} for rid, key in keys.items()}
    positions = portal_move.layout_found.room_positions({"rooms": game_file.json_parsed(hand)})
    entry = game_file.json_parsed(entry)
    stored = baked.plain(previous[SPACES])
    found = stored.get("found")
    rules = SimpleNamespace(entries={frame: found}, census={}, dropped=[], source="saved") if found else None
    entry = stored.get("hand", entry)
    if stored["parent"] != ml.WORLD:
        return None
    level = {"level": stored["land"], "meets": stored["meets"]}
    old_cells = baked.plain(previous[CELLS])
    origin = [cell for cell, rooms in old_cells.items() if room in rooms]
    if len(origin) != 1 or old_cells[origin[0]] != [room]:
        return None
    prior = dict(positions.get(room, {}), local={"space": frame, "at": list(origin[0])})
    types = reading_rows.frame_types(tx, frame)
    for before in (True, False):
        cat = portal_move.catalogue_of(got, selected)
        if cat is None:
            return None
        use = {**positions, room: prior} if before else positions
        check = portal_move.geometry(cat, frame, space, entry, use, types, rules)
        if not check or not before and any(views[rid][name] != value for rid, row in check.items() for name, value in row.items()):
            return None
        cat.layout.ground.land.props.update(source=ground_choice.FINE, surface=SimpleNamespace(space_heights={frame: level}))
        layout_placement.stand_spaces(cat.layout)
        pieces = baked.split(baked.way_state_of(cat, cat.layout))
        if before and any(previous.get(k) != v for k, v in pieces[baked.SPACE, frame].items()):
            return None
    return cat, pieces, views
