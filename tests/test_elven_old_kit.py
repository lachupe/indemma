from __future__ import annotations

import gzip
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402
from house_drawers import dict_rows  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402
from bake.shared import game_file  # noqa: E402

SPEC = ROOT / "tools" / "place_by_hand" / "elven-old-kit-1228.json"
BAKED_ROOMS = ROOT / "data" / "world" / "rooms.json.gz"
BAKED_LAYOUT = ROOT / "data" / "world" / "layout.var"
PIN = "Pin:"


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def baked_views(catalogue):
    tables = game_file.read_file(str(BAKED_LAYOUT))["tables"]
    values = {key: next(iter(row.values())) for key, row in dict_rows(tables["fields"], {"layout/frames", "layout/buildings"}).items()}
    packed = str(values["layout/frames"]["@"])
    frames = dict_rows(tables["objects"], {packed})[packed]
    house = {}
    for cluster in values["layout/buildings"]["clusters"].values():
        rooms = [str(room) for room in cluster["house"]["rooms"]]
        house.update({room: rooms for room in rooms})
    views = {}
    for rid in catalogue.rooms:
        space = str(frames["frame_of"].get(rid, WORLD))
        parents, up = [], space
        while up != WORLD and up not in parents:
            up = str((frames["spaces"].get(up) or {}).get("parent", WORLD))
            parents.append(up)
        own = frames["spaces"].get(space) or {}
        views[rid] = {"space": space, "frame": space, "parents": parents, "house": house.get(rid, []),
                      "family": own.get("family", ""), "walls": str((own.get("entry") or {}).get("walls", ""))}
    return views, frames["spaces"]


def wear_of_every_room(lines):
    catalogue = Catalogue.read(str(ROOT / "data" / "map"))
    with gzip.open(BAKED_ROOMS) as stream:
        baked = json.load(stream)["rooms"]
    people = People({rid: [room.get("people", ""), room.get("people_by", "")] for rid, room in baked.items() if room.get("people")})
    views, spaces = baked_views(catalogue)
    worn = []
    for applied in (False, True):
        overlay = Overlay.load(catalogue)
        for rid, fields in lines.items():
            held = {key: value for key, value in (overlay.data["rooms"].get(rid) or {}).items() if key not in fields}
            overlay.data["rooms"][rid] = dict(held, **fields) if applied else held
        world = World(catalogue, overlay, people, Layout(views, spaces=spaces))
        world.prepare()
        found = {}
        for rid in catalogue.rooms:
            if rid not in baked:
                continue
            patch = world.resolve(rid)
            wears = wear.of(world, rid, patch, wear.family_of(world, rid, patch))
            found[rid] = (wears["kit"], wears["look"], wears["walls"], wears["roofed"])
        worn.append(found)
    return worn


RETIRED_UNDER_A_PIN = {"113791": ("elven_house", "rivendell_wall"), "114537": ("elven", "rivendell_wall"), "13413": ("elven_house_ruined", "old_stone_ruined")}


class ElvenOldKit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rows = read(SPEC)["rooms"]
        cls.lines = {row["room"].removeprefix("map:"): row["fields"] for row in rows}
        cls.pins = {row["room"].removeprefix("map:") for row in rows if row["evidence"].startswith(PIN)}
        cls.keys = hand.stable_keys(set(cls.lines))
        cls.layer = read(ROOT / "data" / "overlays" / "layout_hand.json")["rooms"]

    def test_every_kit_named_exists(self):
        for room, fields in self.lines.items():
            for kit in [fields["wall_kit"], *fields.get("wall_kits_by_side", {}).values()]:
                self.assertTrue(wall_kits.row(kit)["files"]["wall"], room)

    def test_the_hand_layer_holds_every_line(self):
        for room, fields in self.lines.items():
            held = self.layer.get(self.keys[room], {})
            for key, value in fields.items():
                self.assertEqual(value, held.get(key), "%s %s" % (room, key))

    def test_only_the_listed_rooms_wear_something_else(self):
        if not (BAKED_ROOMS.is_file() and BAKED_LAYOUT.is_file()):
            self.skipTest("no baked world")
        before, after = wear_of_every_room(self.lines)
        changed = {room for room in before if before[room] != after[room]}
        self.assertEqual({}, {room: (before[room], after[room]) for room in changed - set(self.lines)})
        pinned = changed & self.pins
        self.assertEqual(RETIRED_UNDER_A_PIN, {room: (before[room][0], after[room][0]) for room in pinned})
        self.assertEqual(set(), {room for room in pinned if before[room][1:] != after[room][1:]})


if __name__ == "__main__":
    unittest.main()
