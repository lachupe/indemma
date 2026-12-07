"""The room facts of a map a Godot test builds in memory (tools/lib/room_fact_fixture.gd): its rooms, overlay, layout pieces and found
facts (the tree rooms RoomFacts names) in, the facts table out, made by the same rules as the bake.

    python3 -m bake.room_facts.fixture --in=MAP.json --out=FACTS.json"""
from __future__ import annotations

import argparse
import json

from bake.room_facts import facts, overlay as overlay_mod
from bake.room_facts.catalogue import Catalogue
from bake.room_facts.layout import Layout
from bake.room_facts.people import People
from bake.room_facts.world import World

SCHEMA = 1


def room_of(rid, room):
    return {"room_id": rid, "server_id": str(room.get("server_id", "")), "name": str(room.get("name", "")), "fields": room.get("fields") or {},
            "exits": room.get("exits") or {}, "coord": tuple(room.get("map_position_enu") or (0, 0, 0)), "key": rid}


def table(given):
    catalogue = Catalogue({rid: room_of(rid, room) for rid, room in given["rooms"].items()})
    data = overlay_mod.empty()
    overlay_mod.layer(data, given.get("overlay") or {})
    layout = Layout(given.get("layout") or {}, bool(given.get("paths_drawn", True)))
    world = World(catalogue, overlay_mod.Overlay(data, given.get("found") or {}), People({}), layout)
    world.prepare()
    return {"schema": SCHEMA, "rooms": {rid: facts.room_of(world, rid) for rid in catalogue.rooms}}


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="source", required=True)
    parser.add_argument("--out", required=True)
    a = parser.parse_args(argv)
    with open(a.source, encoding="utf-8") as handle:
        given = json.load(handle)
    with open(a.out, "w", encoding="utf-8") as handle:
        json.dump(table(given), handle)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
