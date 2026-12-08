"""The rooms step on a map a Godot test builds in memory (tools/lib/baked_fixture.gd BakedFixture.rooms): its rooms, overlay, layout
pieces and found facts in, the rooms table out, made by the rooms transformer's own per-room function (bake/transform_rooms.py one())
on a catalogue read as Catalogue.read() reads a seed.

    python3 -m bake.room_facts.fixture --in=MAP.json --out=FACTS.json
    python3 -m bake.room_facts.fixture --table=FACTS.json --folder=DIR    the table as the bake writes it in DIR, with DIR's binary twins
    python3 -m bake.room_facts.fixture --in=MAP.json --edges=DIR          the edge table (BakedFixture.edges) made by the edge step's own
                                                                          per-room run (bake/edges/per_room.py) on the map and its layout
                                                                          step emit, written as the step writes it: DIR/edges.json.gz + twin"""
from __future__ import annotations

import argparse
import json
import os

from bake import edge_pieces, edges, exit_rule, godot_variant, transform_edges, transform_rooms
from bake.edges import per_room
from bake.room_facts import overlay as overlay_mod
from bake.room_facts.catalogue import Catalogue
from bake.room_facts.layout import Layout
from bake.room_facts.people import People
from bake.room_facts.world import World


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
    transform_edges.write(edge_pieces.gz(edge_pieces.text(edge_table(given))), out)
    return out


def write_folder(table_path, folder):
    with open(table_path, encoding="utf-8") as handle:
        doc = json.load(handle)
    transform_rooms.write(doc, os.path.join(folder, "rooms.json.gz"))
    return godot_variant.twin_all(folder)


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="source")
    parser.add_argument("--out")
    parser.add_argument("--table")
    parser.add_argument("--folder")
    parser.add_argument("--edges")
    a = parser.parse_args(argv)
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
