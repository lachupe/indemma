"""The rooms step on a map a Godot test builds in memory (tools/lib/baked_fixture.gd BakedFixture.rooms): its rooms, overlay, layout
pieces and found facts in, the rooms table out, made by the rooms transformer's own per-room function (bake/transform_rooms.py one())
on a catalogue read as Catalogue.read() reads a seed.

    python3 -m bake.room_facts.fixture --in=MAP.json --out=FACTS.json
    python3 -m bake.room_facts.fixture --table=FACTS.json --folder=DIR    the table as the bake writes it in DIR, with DIR's binary twins"""
from __future__ import annotations

import argparse
import json
import os

from bake import exit_rule, godot_variant, transform_rooms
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


def table(given):
    catalogue = Catalogue({rid: room_of(rid, room) for rid, room in given["rooms"].items()})
    data = overlay_mod.empty()
    overlay_mod.layer(data, given.get("overlay") or {})
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)), bool(given.get("has_elevation", False)))
    world = World(catalogue, overlay_mod.Overlay(data, given.get("found") or {}), People(given.get("people") or {}), layout)
    world.prepare()
    return {"schema": transform_rooms.SCHEMA, "rooms": {rid: transform_rooms.one(world, rid)[0] for rid in catalogue.rooms}}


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
    a = parser.parse_args(argv)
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
