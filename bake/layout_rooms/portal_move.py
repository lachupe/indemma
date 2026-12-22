"""Re-place an isolated storey in a fixed portal using the same frame and room geometry as the complete layout."""
from __future__ import annotations

from pathlib import Path

from bake.inputs import input_view, reading_rows
from bake.layout_py import layout_found, layout_spaces, map_catalogue, map_layout as ml, rule_settings, space_schema
from bake.layout_rooms import layout_emit
from bake.layout_rooms.kinds import LAND, OUTPUT, STAIR
from bake.shared import exit_rule, map_seed


def isolated(rid, views, space):
    view = views[rid]
    if rid == space["front_to"] or view["size"] != [1, 1] or view["centre"] != view["cell"][:2]:
        return False
    if view["portals"] or view["has_side_doors"] or view["fronts_from"] or view["paths"] or view["fall_cell"] or view["is_deck"]:
        return False
    if any(other != rid and v["cell"][2] == view["cell"][2] for other, v in views.items()):
        return False
    if set(view["steps"]) - {"up", "down"} or set(view["incoming"]) - views.keys():
        return False
    return all(set(targets) <= views.keys() for targets in view["steps"].values())


def catalogue_of(got, selected):
    source = map_catalogue.Catalogue(got.project)
    doors = exit_rule.seed_doors(map_seed.read_cached(got.map_path).rooms)
    for block in sorted({map_seed.block_of(rid) for rid in selected}):
        path = Path(got.map_path) / "rooms" / block
        if not path.is_file():
            return None
        for room in map_seed.parse_rooms(path.read_text(encoding="utf-8"), str(path)):
            if str(room.id) in selected:
                source.index_room(map_catalogue.room_of(room, doors))
    if source.rooms.keys() != selected:
        return None
    catalogue = source.godot({})
    catalogue.props["rule_settings"] = rule_settings.load_file(got.project)
    ml.put(catalogue.layout, "_catalogue_ref", catalogue)
    return catalogue


def by_editor(catalogue, project, frame, members):
    """Whether the editor's file, which lies over the hand layer, says anything of `frame` or of a room in it."""
    from bake.layout_py import overlay_load
    from bake.layout_rooms import solve
    said = overlay_load.editor_layer(solve.rule_catalogue(catalogue), project)
    placed = (entry["local"].get("space") for entry in said["rooms"].values() if isinstance(entry.get("local"), dict))
    return frame in said["spaces"] or not members.isdisjoint(said["rooms"]) or frame in placed


HOUSE = ("stands", "house", "house_front", "house_key", "keeps_inside")


def buildings(tx, got, catalogue):
    from bake.layout_rooms import solve
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.room_rules.room_facts.world import World
    from bake.shared.overlay_defaults import LAYOUT
    rooms = solve.rule_catalogue(catalogue)
    people = {}
    for key, rid in rooms.ids.items():
        row = tx.get("people", key)
        if row:
            people[rid] = [str(row.get("people", "")), str(row.get("by", ""))]
    props = {key: row for key in rooms.ids if (row := tx.get("props_room", key))}
    readers = layout_emit.Readers(catalogue, None, catalogue.layout)
    emit = layout_emit.Emit(catalogue, None, readers)
    world = World(rooms, Overlay.load(rooms, got.project, LAYOUT, props), People(people), layout_emit.LiveLayout(emit))
    world.prepare()
    readers.attach(world)
    return emit


def geometry(catalogue, frame, space, entry, positions, types, rules=None, context=None):
    layout = catalogue.layout
    settled = layout_spaces.settle_spaces(layout, {frame: entry}, rules, positions)
    layout_spaces.lay_out_spaces(layout, settled["holder"], None, settled, types)
    if frame not in layout.frames.spaces or layout.warnings or layout_emit.godot_json(layout_emit.frame_space(layout, frame)) != space:
        return None
    emit = buildings(*context, catalogue) if context else layout_emit.Emit(catalogue, None, None)
    fields = ("cell", "centre", "size", "scale", "frame", "world", "stacked", "under", "level", "steps")
    if context:
        fields += HOUSE
    return layout_emit.godot_json({rid: {name: emit.field(rid, name) for name in fields} for rid in space["members"]})


def river_near(rivers, cell):
    x, y, z = cell
    return any((x + dx, y + dy, z) in rivers for dx in (-1, 0, 1) for dy in (-1, 0, 1))


def updated(before, after, moving):
    result = {}
    for rid, fields in after.items():
        old = before[rid]
        if fields["cell"][2] != old["cell"][2] or fields["centre"] != fields["cell"][:2]:
            return None
        allowed = {"world", "stacked", "under", "steps", *HOUSE}
        if rid == moving:
            allowed.update(("cell", "centre"))
        if any(value != old[name] for name, value in fields.items() if name not in allowed):
            return None
        for direction, targets in fields["steps"].items():
            for target, step in targets.items():
                previous = old["steps"][direction][target]
                if previous != step and (moving not in (rid, target) or direction not in ("up", "down") or step["rise"] != previous["rise"]):
                    return None
        result[rid] = dict(old, **fields)
    return result


def move(tx, got, key, frame, space):
    if space.get("origin") != "hand" or space["claimed"] != space["members"]:
        return None
    entry = tx.get("entry", input_view.LAYOUT_ROOM.partition("#")[0] + "#spaces#" + frame)
    if not entry or space_schema.said_display(entry) != "portal":
        return None
    fit = space_schema.said_fit(entry)
    if "cell_at" not in fit or "size" not in fit or fit.get("own"):
        return None
    keys = {str(tx.get("room", k)["map_id"]): k for k in tx.readers(OUTPUT, (frame,))}
    if set(space["members"]) != keys.keys() or key not in keys.values():
        return None
    moving = str(tx.get("room", key)["map_id"])
    before = {rid: tx.get(OUTPUT, k) for rid, k in keys.items()}
    selected = set(keys) | {space["front"]}
    for rid, view in before.items():
        if view["frame"] != frame or view["realised"] or view["fronts_from"] or tx.get(STAIR, keys[rid]) is not None:
            return None
        selected.update(view["incoming"])
        for targets in view["steps"].values():
            selected.update(targets)
    if not isolated(moving, before, space):
        return None
    catalogue = catalogue_of(got, selected)
    if catalogue is None or by_editor(catalogue, got.project, frame, keys.keys()):
        return None
    hand = {rid: tx.get("entry", input_view.LAYOUT_ROOM + k) or {} for rid, k in keys.items()}
    positions = layout_found.room_positions({"rooms": hand})
    prior = dict(positions.get(moving, {}), local={"space": frame, "at": before[moving]["cell"]})
    types = reading_rows.frame_types(tx, frame)
    check = geometry(catalogue, frame, space, entry, {**positions, moving: prior}, types, context=(tx, got))
    if not check or any(value != before[rid][name] for rid, fields in check.items() for name, value in fields.items()):
        return None
    after = geometry(catalogue, frame, space, entry, positions, types, context=(tx, got))
    views = updated(before, after, moving) if after else None
    if not views:
        return None
    cells = tx.get(LAND, "river_cells")
    if cells is None:
        return None
    rivers = set(map(tuple, cells))
    if river_near(rivers, before[moving]["cell"]) or river_near(rivers, views[moving]["cell"]):
        return None
    return {(OUTPUT, keys[rid]): view for rid, view in views.items() if view != before[rid]}
