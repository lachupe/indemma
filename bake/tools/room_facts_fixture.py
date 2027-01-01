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
import base64
import json
import os
import zlib

from bake.side_pieces import side_pieces
from bake.ways import way_records
from bake.coarse_plan import plan_world as pw
from bake.edges import step as edges
from bake.edges import transform_edges
from bake.edges import edge_pieces
from bake.rooms import transform_rooms
from bake.shared import exit_rule, game_file, game_rows, godot_variant, store
from bake.tools import fixture_edges
from bake.edges import per_room, plots
from bake.layout_py import godot_values as gv
from bake.layout_rooms.kinds import STAIRS_SCHEMA
from bake.room_rules.room_facts import overlay as overlay_mod
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World

LEFT_OUT = "left_out_houses.txt"


class GridSampler(gv.Bound):
    def __new__(cls, cells):
        made = super().__new__(cls, None, "", "RefCounted(sampled_land.gd)::height")
        made.west, made.east, made.south, made.north = cells["box"]
        made.rows = cells["rows"]
        made.land_folder = cells.get("land_folder") or ""
        made.banks = cells.get("banks")
        made._holder = None
        return made

    def __call__(self, x, y):
        row, col = self.north - y, x - self.west
        if row < 0 or col < 0 or row >= len(self.rows) or col >= len(self.rows[row]):
            return 0.0
        return float(self.rows[row][col])

    def get_object(self):
        if self._holder is None and (self.land_folder or self.banks is not None):
            from bake.layout_py import world_surface as ws
            land_cells = None
            if self.land_folder:
                box = {"west": self.west, "east": self.east, "south": self.south, "north": self.north}
                spec = {"file": ws.LAND_CELLS, "width": self.east - self.west + 1, "height": self.north - self.south + 1}
                land_cells = ws.LandCellFacts.read(self.land_folder, spec, box)
            side_banks = None
            if self.banks is not None:
                encoded = game_file.read_bytes(game_rows.file_of(ws.SIDE_BANKS, {"schema": 1, ws.BANKS_TABLE: self.banks}))
                side_banks = ws.WorldRows.from_doc(encoded, "sampled_side_banks", required_tables=(ws.BANKS_TABLE,))
            self._holder = ws.SampledFacts(land_cells, side_banks)
        return self._holder


def _to_gv(value, objects, made):
    from bake.layout import layout_rows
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


def _image_of_doc(spec, fmt):
    from bake.layout_py import world_surface as ws
    raw = zlib.decompress(base64.b64decode(spec["data"]))
    return ws.Image(raw, int(spec["width"]), int(spec["height"]), fmt)


def _surface_of_doc(spec):
    from bake.layout_py import world_surface as ws
    from bake.shared import vec32
    surface = ws.WorldSurface()
    surface.west = int(spec["west"])
    surface.east = int(spec["east"])
    surface.south = int(spec["south"])
    surface.north = int(spec["north"])
    surface.width = int(spec["width"])
    surface.height = int(spec["height"])
    surface.texels = max(1, int(spec.get("texels", 1)))
    surface.info = {"schema": ws.SCHEMA, "box": {"west": surface.west, "east": surface.east, "south": surface.south, "north": surface.north}}
    surface.fine = _image_of_doc(spec["fine"], ws.FORMAT["RH"])
    if spec.get("heights"):
        surface.baked = _image_of_doc(spec["heights"], ws.FORMAT["RH"])
        surface.heights = surface.baked
    if spec.get("cuts"):
        surface.cuts = _image_of_doc(spec["cuts"], ws.FORMAT["R8"])
    if spec.get("owned"):
        surface.owned = zlib.decompress(base64.b64decode(spec["owned"]))
        surface.owned_source = str(spec.get("owned_source", "data"))
        surface.owned_cells = int(spec.get("owned_cells", 0))
    cells = spec["land_cells"]
    surface.land_cells = ws.LandCellFacts(int(cells["west"]), int(cells["north"]), int(cells["width"]), int(cells["height"]),
                                          zlib.decompress(base64.b64decode(cells["bits"])))
    surface.side_banks = ws.WorldRows.open(spec["side_banks_path"], required_tables=(ws.BANKS_TABLE,))
    surface.room_heights = dict(spec.get("room_heights") or {})
    surface.space_heights = dict(spec.get("space_heights") or {})
    surface.room_fixed = dict(spec.get("room_fixed") or {})
    surface.plates = dict(spec.get("plates") or {})
    surface.sockets = list(spec.get("sockets") or [])
    for row in surface.sockets:
        if isinstance(row, dict):
            for rid in (row.get("rooms") or {}):
                surface._socket_rooms[str(rid)] = row
    surface.massif_rooms = {str(k): str(v) for k, v in (spec.get("massif_rooms") or {}).items()}
    levels = [vec32.r(float(v)) for v in (spec.get("water_levels") or ())]
    surface.water_levels = gv.PackedFloat32Array(levels)
    surface.water_rooms = {str(k): int(v) for k, v in (spec.get("water_rooms") or {}).items()}
    surface.water_waded = {str(k): bool(v) for k, v in (spec.get("water_waded") or {}).items()}
    surface.water_decks = {str(k): float(v) for k, v in (spec.get("water_decks") or {}).items()}
    surface.water_steps = list(spec.get("water_steps") or [])
    surface.water_falls = list(spec.get("water_falls") or [])
    if levels:
        surface._sheet_group = ws.sheet_groups(max(0, len(levels) - 1), surface.water_steps)
        surface._sheet_parted = ws.sheet_apart(surface.water_steps)
    chunks = {}
    for entry in (spec.get("water_chunks") or ()):
        chunks[gv.Vector2i(int(entry[0]), int(entry[1]))] = gv.PackedInt32Array(int(n) for n in entry[2])
    if chunks:
        surface.water_chunks = chunks
        surface._fill_reach_dense()
    if spec.get("land_cells"):
        lc = spec["land_cells"]
        surface.land_cells = ws.LandCellFacts(int(lc["west"]), int(lc["north"]), int(lc["width"]), int(lc["height"]),
                                              zlib.decompress(base64.b64decode(lc["bits"])))
    if spec.get("side_banks_path"):
        surface.side_banks = ws.WorldRows.open(spec["side_banks_path"], required_tables=(ws.BANKS_TABLE,))
    surface.loaded = True
    return surface


def _hydrate_layout(given, land=None):
    from bake.layout_py import layout_land, map_catalogue, overlay_load, rule_settings, world_surface as ws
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
        layout_land.use_land(layout, surface.sampler())
    elif given.get("surface"):
        layout_land.use_land(layout, _surface_of_doc(given["surface"]).sampler())
    elif given.get("land") and given["land"].get("rows"):
        layout_land.use_land(layout, GridSampler(given["land"]))
    catalogue.props["dry_rooms"] = overlay_load.dry_rooms(overlay_data(given))
    overlay = overlay_load.make_overlay(overlay_data(given), found=given.get("found") or {})
    readers = layout_emit.Readers(catalogue, overlay, layout)
    emit = layout_emit.Emit(catalogue, overlay, readers)
    world = World(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}),
                  People(given.get("people") or {}), layout_emit.LiveLayout(emit))
    world.prepare()
    readers.attach(world)
    return catalogue, overlay, layout, emit, world


def emitted_layout(emit, layout):
    from bake.layout_py import map_layout as ml
    from bake.layout_rooms import layout_emit
    views, spaces = emit.rooms()
    return Layout({rid: store.load(view.data) for rid, view in views.items()}, bool(layout.paths_drawn), ml.has_elevation(layout),
                  layout_emit.godot_json(spaces))


def layout_of(given, land=None):
    if "layout_state" in given and given["layout_state"]:
        _cat, _ov, layout, emit, _world = _hydrate_layout(given, land)
        return emitted_layout(emit, layout)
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
    lacking = []
    made = per_room.run(step, lacking=lacking)
    if lacking:
        raise plots.NoPlot("the fixture asks for plot house designs nobody built: %s" % " ".join(sorted(set(lacking))))
    transform_edges.checked(step, made.pieces)
    return per_room.table_of(step, made.pieces)


def write_edges(given, folder, land=None):
    out = os.path.join(folder, transform_edges.FILE)
    fixture_edges.write(edge_pieces.text(edge_table(given, land)), out)
    return out


def world_of(given, land=None):
    if "layout_state" in given and given["layout_state"]:
        return _hydrate_layout(given, land)[4]
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)))
    world = World(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}), People(given.get("people") or {}), layout)
    world.prepare()
    return world


def land_of(given, folder, land=None, surface=None):
    from bake.layout import land_layout
    if surface is not None:
        return land_layout.Land.of_surface(surface, land or "")
    if land:
        from bake.layout_py import world_surface as ws
        loaded = ws.WorldSurface()
        if not loaded.load_file(os.path.join(land, "world.json")):
            raise RuntimeError("WorldSurface.load_file(%s) failed: %s" % (land, loaded.error))
        return land_layout.Land.of_surface(loaded, land)
    if given.get("surface"):
        return land_layout.Land.of_surface(_surface_of_doc(given["surface"]), "")
    return land_layout.SampledLand(folder, given.get("land"))


def write_overlay(state_path, folder):
    from bake.layout_py import map_catalogue, overlay_bake, overlay_load
    with open(state_path, encoding="utf-8") as handle:
        decoded = _decode_encoded(json.load(handle))
    overlay = overlay_load.make_overlay(
        decoded["data"], warnings=decoded["warnings"], unplaced=decoded["unplaced"], sources=decoded["sources"],
        found=decoded["found"],
        provenance_index=decoded["provenance_index"], provenance_paths=decoded["provenance_paths"],
    )
    catalogue = map_catalogue.Catalogue.of_rooms({str(rid): {} for rid in decoded["room_ids"]}).godot({})
    os.makedirs(folder, exist_ok=True)
    return overlay_bake.write(overlay, catalogue, folder)


def _unrecorded(_kept, _tx, _run):
    """The record of the code that ran, left out: the store of a made-up map is thrown away, so no later run reads it."""
    return ""


def _write_ways_state(layout_state, world, land, folder):
    import shutil
    import tempfile
    from unittest import mock
    from bake.edge_land import side_way_pieces
    from bake.shared import code_ran, paths
    from bake.shared.store import Store
    from bake.ways import land_ways, wall_pieces, way_export
    quiet = lambda _m: None
    edges_file = os.path.join(folder, transform_edges.FILE)
    scratch = tempfile.mkdtemp(prefix="fixture-ways-", dir=paths.scratch())
    try:
        store = Store(os.path.join(scratch, "pieces.sqlite"))
        try:
            land_ways.put(store, layout_state)
            with store.tx() as tx, mock.patch.object(code_ran.Kept, "settle", _unrecorded):
                land_ways.decided(tx, land_ways.ways_on(tx, world, land, {}), say=quiet)
                rows = way_records.sides(paths.read_json(edges_file))
                side_way_pieces.put(tx, {key: side_way_pieces.row_of(row) for key, row in rows.items()})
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


def write_ways(given, emit, folder, land=None):
    if emit:
        with open(emit, encoding="utf-8") as handle:
            layout_state = json.load(handle)
    else:
        layout_state = given["layout_state"]
    if "layout_state" in given and given["layout_state"]:
        _cat, _ov, layout, _emit, world = _hydrate_layout(given, land)
        surface = layout.ground.land.surface if (land or given.get("surface")) else None
        ground = land_of(given, folder, land, surface=surface)
    else:
        world = world_of(given, land)
        ground = land_of(given, folder, land)
    return _write_ways_state(layout_state, world, ground, folder)


def write_layout(given, folder, land=None):
    from bake.layout import baked_layout, land_layout, transform_layout
    from bake.layout_py import ground_records, layout_facts, rule_views
    from bake.ways import ground_asks
    catalogue, overlay, layout, _emit, world = _hydrate_layout(given, land)
    reads = rule_views.Reads(catalogue, overlay, layout)
    records = ground_records.Records(reads, layout)
    positions = {rid: tuple(world.catalogue.rooms[rid]["coord"]) for rid in world.catalogue.keys}
    surface = layout.ground.land.surface if (land or given.get("surface")) else None
    ground = land_of(given, folder, land, surface=surface)
    asks = ground_asks.GroundAsks(land_layout.LandLayout.of_state(layout, ground, positions, records))
    layout_facts.fill(layout_facts.Facts(reads, world, catalogue, overlay, layout), asks, records.grounds)
    state = baked_layout.state_of(catalogue, layout)
    os.makedirs(folder, exist_ok=True)
    return transform_layout.pack_state(state, os.path.join(folder, transform_layout.OUT))


def _shell_rooms(land_dir, map_path):
    from bake.cave_shell import tight_ways
    from bake.layout_py import world_surface as ws
    from bake.shared.cave_way_size import way_radius
    from bake.tiles import pack
    path = os.path.join(land_dir, "cave_shell.bin")
    if not os.path.isfile(path):
        raise ws.NoLand("no cave_shell.bin at %s" % land_dir)
    tight = tight_ways.tight_rooms(map_path)
    return {str(room): way_radius(str(room) in tight) for frame in json.loads(pack.read_header(path)[0])["frames"].values() for room in frame["rooms"]}


def _select_land(rooms, land_dir, explicit):
    from bake.layout_py import world_surface as ws
    if not land_dir:
        return None
    world_path = os.path.join(land_dir, ws.WORLD)
    if not ws.pack_exists(world_path):
        if explicit:
            raise ws.NoLand("%s: missing %s" % (land_dir, ws.WORLD))
        return None
    info = ws.pack_cached(world_path)
    if not isinstance(info, dict):
        raise ws.NoLand("%s: unreadable %s" % (land_dir, ws.WORLD))
    anchors = info.get("anchors") or []
    if anchors:
        by_id = {rid: (str(r["name"]), tuple(int(n) for n in r["coord"][:3])) for rid, r in rooms.rooms.items()}
        by_cell = {}
        for r in rooms.rooms.values():
            by_cell.setdefault(tuple(int(n) for n in r["coord"][:3]), []).append(str(r["name"]))
        if not ws.anchors_fit(anchors, by_id, lambda cell: by_cell.get(cell, [])):
            if explicit:
                raise ws.NoLand("land at %s does not fit this map" % land_dir)
            return None
    return land_dir


def bake_fixture(map_path, folder, edited=None, layers=None, land_dir=None, explicit_land=False, story_on=True, project=None):
    from bake.edges import land_ask
    from bake.layout import land_layout, transform_layout
    from bake.layout_py import (land_input, layout_load, map_layout as ml,
                                overlay_bake, overlay_load, world_surface as ws)
    from bake.layout_rooms import layout_emit, seat_vertical, solve
    from bake.room_rules.room_facts import catalogue as cat_mod
    from bake.shared import exit_rule, keys as keys_mod, map_seed
    from bake.shared.common import PROJECT
    from bake.ways import ground_placed, placed_ways
    project = project or PROJECT
    seed = map_seed.read(map_path)
    doors = exit_rule.seed_doors(seed.rooms)
    rooms = Catalogue({str(r.id): cat_mod.room_of(r, doors) for r in sorted(seed.rooms, key=lambda r: r.id)})
    selected_land = _select_land(rooms, land_dir, explicit_land)
    on_land = selected_land is not None
    people = {}
    front = {}
    ends_pass1 = None
    land_in1 = None
    if on_land:
        people_path = os.path.join(selected_land, "people.json")
        if not ws.pack_exists(people_path):
            raise ws.NoLand("no people record at %s" % people_path)
        people = ws.pack_cached(people_path)
        front_path = os.path.join(selected_land, "front_stairs.json")
        if not ws.pack_exists(front_path):
            raise ws.NoLand("no front stairs record at %s" % front_path)
        front_doc = ws.pack_cached(front_path)
        if not isinstance(front_doc, dict) or int(front_doc.get("schema", 0)) != STAIRS_SCHEMA or not isinstance(front_doc.get("rooms"), dict):
            raise ws.NoLand("%s has no front stairs rooms" % front_path)
        front = front_doc["rooms"]
        ends_pass1 = way_records.game_ends(selected_land)
        shell = _shell_rooms(selected_land, map_path)
        land_in1 = land_input.of_step("8", selected_land, heights_on=story_on, ends=ends_pass1, people=people, front=front, shell=shell)
        ground = land_layout.Land.of_surface(land_in1.surface, selected_land)
    else:
        ground = land_layout.SampledLand(solve.no_land())
    if layers:
        layer_stack = [tuple(entry) if isinstance(entry, (list, tuple)) else entry for entry in layers]
    elif edited:
        display, source = edited
        layer_stack = [p for p in overlay_load.shipped() if p != display] + [(display, source)]
    else:
        layer_stack = overlay_load.shipped()
    positions = {rid: tuple(rooms.rooms[rid]["coord"]) for rid in rooms.keys}

    def run_pass(land_in, ends, framed):
        pass_people = land_in.people if land_in is not None else {}
        pass_front = land_in.front if land_in is not None else {}
        state = layout_load.load(map_path, project, pass_people, bake_folder=land_in.folder if land_in is not None else "",
                                 land=land_in, layers=layer_stack)
        solve.place(state, land_in.surface if land_in is not None else None)
        ml.put(state.layout, "framed_sides", framed)
        readers = layout_emit.Readers(state.catalogue, state.overlay, state.layout)
        emit = layout_emit.Emit(state.catalogue, state.overlay, readers)
        world = World(rooms, overlay_mod.Overlay(state.overlay.props["data"], state.overlay.props["found"]),
                      People.of_doc(rooms, pass_people), layout_emit.LiveLayout(emit))
        world.prepare()
        made = solve.Laid(state, readers, emit, world, rooms, ground, positions)
        made.front = pass_front
        seat_vertical.commit_seat(state.layout, state.overlay,
                                  placed_ways.Ways(world, land_ask.Live(state.layout), solve.ways_laid(made), land_in.shell if land_in is not None else {},
                                                   ground_placed.Ground(), pass_front, ends))
        return made, transform_layout.baked(made)

    def write_pass(made, baked):
        os.makedirs(folder, exist_ok=True)
        transform_layout.pack_state(baked, os.path.join(folder, transform_layout.OUT))
        overlay_bake.write(made.state.overlay, made.state.catalogue, folder)
        world = made.stage_world()
        made.readers.attach(world)
        rooms_doc = {"schema": transform_rooms.SCHEMA, "rooms": {rid: transform_rooms.one(world, rid)[0] for rid in world.catalogue.rooms}}
        transform_rooms.write(rooms_doc, os.path.join(folder, "rooms.json.gz"))
        game_rows.write_all(folder)

    made1, baked1 = run_pass(land_in1, ends_pass1, {})
    write_pass(made1, baked1)
    bad = [rid for rid in rooms.rooms if not keys_mod.is_valid_int(rid)]
    if bad:
        raise ValueError("the edge step reads MMapper's integer room ids, not %s" % bad[:5])
    layout1 = emitted_layout(made1.emit, made1.state.layout)
    step = edges.Step(rooms, overlay_mod.Overlay(made1.state.overlay.props["data"], made1.state.overlay.props["found"]),
                      People.of_doc(rooms, people), layout1)
    step.prepare()
    lacking = []
    edge_out = per_room.run(step, lacking=lacking)
    left_out = os.path.join(folder, LEFT_OUT)
    if lacking:
        line = "fixture bake: %d plot house designs missing, those houses are left out: %s" % (len(set(lacking)), " ".join(sorted(set(lacking))))
        print(line)
        with open(left_out, "w", encoding="utf-8") as handle:
            handle.write(line + "\n")
    elif os.path.exists(left_out):
        os.remove(left_out)
    transform_edges.checked(step, edge_out.pieces)
    edges_table = per_room.table_of(step, edge_out.pieces)
    fixture_edges.write(edge_pieces.text(edges_table), os.path.join(folder, transform_edges.FILE))
    framed = edge_pieces.framed_sides(row for (kind, _key), row in edge_out.pieces.items() if kind == edge_pieces.SIDE_ROW)
    if framed:
        write_pass(*run_pass(land_in1, ends_pass1, framed))
    land_in2 = land_input.of_step("8s", selected_land, heights_on=story_on, people=people, front=front, shell=shell) if on_land else None
    made2, baked2 = run_pass(land_in2, None, framed)
    world2 = made2.stage_world()
    made2.readers.attach(world2)
    _write_ways_state(baked2, world2, ground, folder)
    return folder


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
    parser.add_argument("--default-land")
    parser.add_argument("--overlay")
    parser.add_argument("--layout")
    parser.add_argument("--bake")
    parser.add_argument("--map", dest="map_path")
    parser.add_argument("--edited")
    parser.add_argument("--edited-file")
    parser.add_argument("--layer", action="append")
    parser.add_argument("--layer-file", action="append")
    parser.add_argument("--no-story", action="store_true")
    a = parser.parse_args(argv)
    if a.bake:
        import sys
        from bake.layout_py import map_catalogue, overlay_load, space_rules_load, world_surface as ws
        try:
            edited = (a.edited, a.edited_file or a.edited) if a.edited else None
            layers = list(zip(a.layer, a.layer_file)) if a.layer else None
            explicit_land = bool(a.land)
            land_dir = a.land or a.default_land
            bake_fixture(a.map_path, a.bake, edited=edited, layers=layers, land_dir=land_dir,
                         explicit_land=explicit_land, story_on=not a.no_story)
        except (map_catalogue.MapError, overlay_load.OverlayError, ws.NoLand, space_rules_load.NotStored, ValueError, OSError) as error:
            print(error, file=sys.stderr)
            return 1
        return 0
    if a.layout:
        with open(a.source, encoding="utf-8") as handle:
            write_layout(json.load(handle), a.layout, a.land)
        return 0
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
