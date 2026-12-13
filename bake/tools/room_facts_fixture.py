"""The rooms step on a map a Godot test builds in memory (tools/lib/baked_fixture.gd BakedFixture.rooms): its rooms, overlay, layout
pieces and found facts in, the rooms table out, made by the rooms transformer's own per-room function (bake/rooms/transform_rooms.py one())
on a catalogue read as Catalogue.read() reads a seed.

    python3 -m bake.tools.room_facts_fixture --in=MAP.json --out=FACTS.json [--land=FOLDER]
    python3 -m bake.tools.room_facts_fixture --table=FACTS.json --folder=DIR    the table as the bake writes it in DIR, with DIR's binary twins
    python3 -m bake.tools.room_facts_fixture --in=OVERLAY.json --overlay=DIR    write overlay.var via bake/layout_py/overlay_bake.py
    python3 -m bake.tools.room_facts_fixture --in=MAP.json --edges=DIR [--land=FOLDER]
                                                                          the edge table (BakedFixture.ways) made by the edge step's own
                                                                          per-room run (bake/edges/per_room.py) on the map and its layout
                                                                          step emit, written as the step writes it: DIR/edges.json.gz + twin
    python3 -m bake.tools.room_facts_fixture --in=MAP.json [--emit=FILE] --ways=DIR [--land=FOLDER]
                                                                          the ways step on the map (BakedFixture.ways): the layout state JSON
                                                                          put as the land stage in a scratch store, every room's ways decided by the
                                                                          ways step's own rules (bake/ways/land_ways.py decided) on the map's World
                                                                          and DIR's edge table, then the ring gates and the face walls the side stage
                                                                          answers for a map it laid no piece on, as pieces, exported to DIR's
                                                                          ways.json.gz with its twin; the land is FOLDER's drawn land, else MAP's
                                                                          sampled cells (`land`), else none"""
from __future__ import annotations

import argparse
import array
import json
import os

from bake.side_pieces import side_pieces
from bake.ways import way_records
from bake.coarse_plan import plan_world as pw
from bake.edges import step as edges
from bake.edges import transform_edges
from bake.edges import edge_pieces
from bake.rooms import transform_rooms
from bake.shared import exit_rule, game_file, game_rows, godot_variant
from bake.edges import per_room
from bake.room_rules.room_facts import overlay as overlay_mod
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World


class GridSampler:
    def __init__(self, cells):
        self.west, _east, _south, self.north = cells["box"]
        self.rows = cells["rows"]

    def __call__(self, x, y):
        row, col = self.north - y, x - self.west
        if row < 0 or col < 0 or row >= len(self.rows) or col >= len(self.rows[row]):
            return 0.0
        return float(self.rows[row][col])

    def get_object(self):
        return None


def _to_gv(value, objects, made):
    from bake.layout import layout_rows
    from bake.layout_py import godot_values as gv
    if isinstance(value, game_file.Name):
        return str(value)
    if isinstance(value, game_file.Int):
        return int(value)
    if isinstance(value, game_file.Vec2):
        return gv.Vector2(*value)
    if isinstance(value, game_file.Vec2i):
        return gv.Vector2i(*value)
    if isinstance(value, game_file.Vec3):
        return gv.Vector3(*value)
    if isinstance(value, game_file.Vec3i):
        return gv.Vector3i(*value)
    if isinstance(value, game_file.Vec4):
        return gv.Vector4(*value)
    if isinstance(value, game_file.Colour):
        return gv.Color(*value)
    if isinstance(value, game_file.Rect):
        return gv.Rect2(*value)
    if isinstance(value, game_file.Transform):
        return gv.Transform3D(value[0], value[3], value[6], value[1], value[4], value[7],
                              value[2], value[5], value[8], value[9], value[10], value[11])
    if isinstance(value, game_file.Strings):
        return gv.PackedStringArray(value)
    if isinstance(value, game_file.Vec2s):
        return gv.PackedVector2Array(gv.Vector2(value[i], value[i + 1]) for i in range(0, len(value), 2))
    if isinstance(value, game_file.Vec3s):
        return gv.PackedVector3Array(gv.Vector3(value[i], value[i + 1], value[i + 2]) for i in range(0, len(value), 3))
    if isinstance(value, game_file.Colours):
        return gv.PackedColorArray(gv.Color(value[i], value[i + 1], value[i + 2], value[i + 3]) for i in range(0, len(value), 4))
    if isinstance(value, array.array):
        return gv.PackedInt32Array(value) if value.typecode in ("i", "q") else gv.PackedFloat32Array(value)
    if isinstance(value, list):
        return [_to_gv(item, objects, made) for item in value]
    if isinstance(value, dict):
        if len(value) == 1 and layout_rows.REFERENCE in value:
            oid = int(value[layout_rows.REFERENCE])
            if oid not in made:
                row = objects[oid]
                obj = gv.GodotObject(str(row[layout_rows.CLASS]), {})
                made[oid] = obj
                for name, item in row.items():
                    if name != layout_rows.CLASS:
                        obj.props[str(name)] = _to_gv(item, objects, made)
            return made[oid]
        return {_to_gv(key, objects, made): _to_gv(item, objects, made) for key, item in value.items()}
    return value


def _decode_encoded(node, objects=None, made=None):
    from bake.layout import layout_rows
    if objects is None:
        objects = {}
    if made is None:
        made = {}
    return _to_gv(layout_rows.native(node, objects), objects, made)


def _hydrate_layout(given, land=None):
    from bake.layout_py import (godot_values as gv, ground_choice, map_catalogue, overlay_load, rule_settings,
                                world_surface as ws)
    from bake.layout_rooms import layout_emit
    from bake.shared.common import PROJECT
    rooms = {}
    for rid, raw in given["rooms"].items():
        rid = str(rid)
        exits = {}
        for direction, entry in (raw.get("exits") or {}).items():
            exits[str(direction)] = dict(
                entry,
                outgoing=[str(t).strip() for t in entry.get("outgoing") or []],
                door_name=str(entry.get("door_name") or ""),
                flags=exit_rule.finish_flags([str(f).strip() for f in entry.get("flags") or []]),
                door_flags=[str(f).strip() for f in entry.get("door_flags") or []],
            )
        pos = raw.get("map_position_enu") or [0, 0, 0]
        rooms[rid] = {
            "name": str(raw.get("name", "")),
            "server_id": str(raw.get("server_id", "")),
            "map_position_enu": [int(pos[0]), int(pos[1]), int(pos[2])],
            "fields": dict(raw.get("fields") or {}),
            "exits": exits,
        }
    catalogue = map_catalogue.Catalogue.of_rooms(rooms, PROJECT).godot(given.get("people") or {})
    catalogue.props["rule_settings"] = rule_settings.load_file(PROJECT)
    layout = catalogue.props["layout"]
    layout.props["_catalogue_ref"] = catalogue
    state = given["layout_state"]
    objects, made = {}, {}
    cat_fields = _decode_encoded(state.get("catalogue") or {}, objects, made)
    for name in ("open_skies", "house_floors", "rock_floors", "laid_floors"):
        if name in cat_fields:
            catalogue.props[name] = cat_fields[name]
    decoded_layout = _decode_encoded(state.get("layout") or {}, objects, made)
    sub_objects = {"frames", "claimed", "places", "lifted", "land", "rects", "doors"}
    for name, value in decoded_layout.items():
        if name in sub_objects and isinstance(value, gv.GodotObject) and isinstance(layout.props.get(name), gv.GodotObject):
            layout.props[name].props.update(value.props)
        else:
            layout.props[name] = value
    decoded_meta = _decode_encoded(state.get("meta") or {}, objects, made)
    for name, value in decoded_meta.items():
        layout.meta[name] = value
    if land:
        surface = ws.WorldSurface()
        if not surface.load_file(os.path.join(land, "world.json")):
            raise RuntimeError("WorldSurface.load_file(%s) failed: %s" % (land, surface.error))
        ground_choice.attach(layout, surface)
    elif given.get("land") and given["land"].get("rows"):
        ground_choice.attach_sampler(layout, GridSampler(given["land"]))
    overlay = overlay_load.make_overlay(overlay_data(given), found=given.get("found") or {})
    readers = layout_emit.Readers(catalogue, overlay, layout)
    emit = layout_emit.Emit(catalogue, overlay, readers)
    world = World(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}),
                  People(given.get("people") or {}), layout_emit.LiveLayout(emit))
    world.prepare()
    readers.attach(world)
    return catalogue, overlay, layout, emit, world


def layout_of(given, land=None):
    if "layout_state" in given and given["layout_state"]:
        from bake.layout_py import map_layout as ml
        from bake.layout_rooms import layout_emit
        _cat, _ov, layout, emit, _world = _hydrate_layout(given, land)
        views, spaces = emit.rooms()
        return Layout(layout_emit.godot_json(views), bool(layout.paths_drawn), ml.has_elevation(layout), layout_emit.godot_json(spaces))
    return Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)), given.get("spaces") or {})


def room_of(rid, room):
    exits = {}
    for direction, entry in (room.get("exits") or {}).items():
        exits[direction] = dict(entry, outgoing=[str(t).strip() for t in entry.get("outgoing") or []], door_name=str(entry.get("door_name") or ""),
                                flags=exit_rule.finish_flags([str(f).strip() for f in entry.get("flags") or []]),
                                door_flags=[str(f).strip() for f in entry.get("door_flags") or []])
    return {"room_id": rid, "server_id": str(room.get("server_id", "")), "name": str(room.get("name", "")), "fields": room.get("fields") or {},
            "exits": exits, "coord": tuple(room.get("map_position_enu") or (0, 0, 0)), "key": rid}


def catalogue_of(given):
    return Catalogue({rid: room_of(rid, room) for rid, room in given["rooms"].items()})


def overlay_data(given):
    data = overlay_mod.empty()
    overlay_mod.layer(data, given.get("overlay") or {})
    return data


def table(given, land=None):
    world = world_of(given, land)
    return {"schema": transform_rooms.SCHEMA, "rooms": {rid: transform_rooms.one(world, rid)[0] for rid in world.catalogue.rooms}}


def edge_table(given, land=None):
    step = edges.Step(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}),
                      People(given.get("people") or {}), layout_of(given, land))
    step.prepare()
    made = per_room.run(step)
    transform_edges.checked(step, made.pieces)
    return per_room.table_of(step, made.pieces)


def write_edges(given, folder, land=None):
    out = os.path.join(folder, transform_edges.FILE)
    transform_edges.write(edge_pieces.text(edge_table(given, land)), out)
    return out


def world_of(given, land=None):
    if "layout_state" in given and given["layout_state"]:
        return _hydrate_layout(given, land)[4]
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)))
    world = World(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}), People(given.get("people") or {}), layout)
    world.prepare()
    return world


def land_of(given, folder, land=None):
    from bake.layout import land_layout
    return land_layout.Land(land) if land else land_layout.SampledLand(folder, given.get("land"))


def write_overlay(state_path, folder):
    from bake.layout_py import map_catalogue, overlay_bake, overlay_load
    with open(state_path, encoding="utf-8") as handle:
        decoded = _decode_encoded(json.load(handle))
    overlay = overlay_load.make_overlay(
        decoded["data"], warnings=decoded["warnings"], unplaced=decoded["unplaced"], sources=decoded["sources"],
        found=decoded["found"], found_land=decoded["found_land"],
        provenance_index=decoded["provenance_index"], provenance_paths=decoded["provenance_paths"],
    )
    catalogue = map_catalogue.Catalogue.of_rooms({str(rid): {} for rid in decoded["room_ids"]}).godot({})
    os.makedirs(folder, exist_ok=True)
    return overlay_bake.write(overlay, catalogue, folder)


def write_ways(given, emit, folder, land=None):
    import shutil
    import tempfile
    from bake.shared import paths
    from bake.shared.store import Store
    from bake.ways import land_ways, wall_pieces, way_export
    quiet = lambda _m: None
    edges_file = os.path.join(folder, transform_edges.FILE)
    if emit:
        with open(emit, encoding="utf-8") as handle:
            layout_state = json.load(handle)
    else:
        layout_state = given["layout_state"]
    scratch = tempfile.mkdtemp(prefix="fixture-ways-", dir=paths.scratch())
    try:
        store = Store(os.path.join(scratch, "pieces.sqlite"))
        try:
            land_ways.put(store, layout_state)
            with store.tx() as tx:
                land_ways.decided(tx, land_ways.ways_on(tx, world_of(given, land), land_of(given, folder, land), {}),
                                  land_ways.sides_of(paths.read_json(edges_file)), say=quiet)
            table_doc = pw.read_edges(edges_file)
            answers, _unseated, _unlaid = side_pieces.face_walls({}, [], way_records.sides(way_records.taken(store, "gates")),
                                                                 {e["key"]: e for e in table_doc["edges"]})
            with store.tx() as tx:
                wall_pieces.put(tx, answers)
            out = way_records.path_in(folder)
            way_export.export(store, out, say=quiet)
        finally:
            store.close()
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    return godot_variant.twin_path(out)


def write_folder(table_path, folder):
    with open(table_path, encoding="utf-8") as handle:
        doc = json.load(handle)
    transform_rooms.write(doc, os.path.join(folder, "rooms.json.gz"))
    return game_rows.write_all(folder)


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="source")
    parser.add_argument("--out")
    parser.add_argument("--table")
    parser.add_argument("--folder")
    parser.add_argument("--edges")
    parser.add_argument("--ways")
    parser.add_argument("--emit")
    parser.add_argument("--land")
    parser.add_argument("--overlay")
    a = parser.parse_args(argv)
    if a.overlay:
        write_overlay(a.source, a.overlay)
        return 0
    if a.ways:
        with open(a.source, encoding="utf-8") as handle:
            write_ways(json.load(handle), a.emit, a.ways, a.land)
        return 0
    if a.edges:
        with open(a.source, encoding="utf-8") as handle:
            write_edges(json.load(handle), a.edges, a.land)
        return 0
    if a.folder:
        write_folder(a.table, a.folder)
        return 0
    with open(a.source, encoding="utf-8") as handle:
        given = json.load(handle)
    with open(a.out, "w", encoding="utf-8") as handle:
        json.dump(table(given, a.land), handle)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
