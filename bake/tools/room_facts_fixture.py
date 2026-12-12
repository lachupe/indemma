"""The rooms step on a map a Godot test builds in memory (tools/lib/baked_fixture.gd BakedFixture.rooms): its rooms, overlay, layout
pieces and found facts in, the rooms table out, made by the rooms transformer's own per-room function (bake/rooms/transform_rooms.py one())
on a catalogue read as Catalogue.read() reads a seed.

    python3 -m bake.tools.room_facts_fixture --in=MAP.json --out=FACTS.json
    python3 -m bake.tools.room_facts_fixture --table=FACTS.json --folder=DIR    the table as the bake writes it in DIR, with DIR's binary twins
    python3 -m bake.tools.room_facts_fixture --in=MAP.json --edges=DIR          the edge table (BakedFixture.ways) made by the edge step's own
                                                                          per-room run (bake/edges/per_room.py) on the map and its layout
                                                                          step emit, written as the step writes it: DIR/edges.json.gz + twin
    python3 -m bake.tools.room_facts_fixture --in=MAP.json --emit=FILE --ways=DIR [--land=FOLDER]
                                                                          the ways step on the map (BakedFixture.ways): the layout FILE (LayoutEmit)
                                                                          put as the land stage in a scratch store, every room's ways decided by the
                                                                          ways step's own rules (bake/ways/land_ways.py decided) on the map's World
                                                                          and DIR's edge table, then the ring gates and the face walls the side stage
                                                                          answers for a map it laid no piece on, as pieces, exported to DIR's
                                                                          ways.json.gz with its twin; the land is FOLDER's drawn land, else MAP's
                                                                          sampled cells (`land`), else none"""
from __future__ import annotations

import argparse
import json
import os

from bake.side_pieces import side_pieces
from bake.ways import way_records
from bake.coarse_plan import plan_world as pw
from bake.edges import step as edges
from bake.edges import transform_edges
from bake.edges import edge_pieces
from bake.rooms import transform_rooms
from bake.shared import exit_rule, game_rows, godot_variant
from bake.edges import per_room
from bake.room_rules.room_facts import overlay as overlay_mod
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World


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


def table(given):
    catalogue = catalogue_of(given)
    data = overlay_data(given)
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)))
    world = World(catalogue, overlay_mod.Overlay(data, given.get("found") or {}), People(given.get("people") or {}), layout)
    world.prepare()
    return {"schema": transform_rooms.SCHEMA, "rooms": {rid: transform_rooms.one(world, rid)[0] for rid in catalogue.rooms}}


def edge_table(given):
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)), given.get("spaces") or {})
    step = edges.Step(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}), People(given.get("people") or {}), layout)
    step.prepare()
    made = per_room.run(step)
    transform_edges.checked(step, made.pieces)
    return per_room.table_of(step, made.pieces)


def write_edges(given, folder):
    out = os.path.join(folder, os.path.basename(transform_edges.OUT))
    transform_edges.write(edge_pieces.text(edge_table(given)), out)
    return out


def world_of(given):
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)))
    world = World(catalogue_of(given), overlay_mod.Overlay(overlay_data(given), given.get("found") or {}), People(given.get("people") or {}), layout)
    world.prepare()
    return world


def land_of(given, folder, land=None):
    from bake.layout import land_layout
    return land_layout.Land(land) if land else land_layout.SampledLand(folder, given.get("land"))


def write_ways(given, emit, folder, land=None):
    import shutil
    import tempfile
    from bake.shared import game_file, paths
    from bake.shared.store import Store
    from bake.ways import gate_pieces, land_ways, wall_pieces, way_export
    quiet = lambda _m: None
    edges_file = os.path.join(folder, os.path.basename(transform_edges.OUT))
    scratch = tempfile.mkdtemp(prefix="fixture-ways-", dir=paths.scratch())
    try:
        store = Store(os.path.join(scratch, "pieces.sqlite"))
        try:
            land_ways.put(store, game_file.read_file(emit))
            with store.tx() as tx:
                land_ways.decided(tx, land_ways.ways_on(tx, world_of(given), land_of(given, folder, land), {}), land_ways.sides_of(edges_file), say=quiet)
            gate_pieces.step(store, folder, say=quiet)
            table = pw.read_edges(edges_file)
            answers, _unseated, _unlaid = side_pieces.face_walls({}, [], way_records.sides(way_records.taken(store, "gates")), {e["key"]: e for e in table["edges"]})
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
    a = parser.parse_args(argv)
    if a.ways:
        with open(a.source, encoding="utf-8") as handle:
            write_ways(json.load(handle), a.emit, a.ways, a.land)
        return 0
    if a.edges:
        with open(a.source, encoding="utf-8") as handle:
            write_edges(json.load(handle), a.edges)
        return 0
    if a.folder:
        write_folder(a.table, a.folder)
        return 0
    with open(a.source, encoding="utf-8") as handle:
        given = json.load(handle)
    with open(a.out, "w", encoding="utf-8") as handle:
        json.dump(table(given), handle)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
