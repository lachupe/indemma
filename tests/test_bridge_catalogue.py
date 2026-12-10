"""FEAT.124: the bridge catalogue (data/props/bridges.json) gives every deck room a kind read from its words, and every kind its things.

  - every room a reading puts a bridge in (data/overlays/readings.json, `bridge`, `bridge_cross`, `drawbridge`) is in the catalogue;
  - every room has a known kind, role and the fields the deck builder reads; every kind names things that exist in data/things/;
  - with the map at hand (tools/store_paths.py map): every room named for a bridge is either on a deck or listed in `not_decks`.

    python3 -m unittest tests.test_bridge_catalogue
"""
import json
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import mapxml  # noqa: E402

FIELDS = ("map_id", "name", "kind", "role", "material", "rails", "arch", "condition", "width", "features", "said", "today")
ROLES = ("span", "junction", "platform", "spur", "stub")
TOKEN = re.compile(r"^(?:bridge|bridge_cross|drawbridge)(?:[:@]|$)")


def load(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return json.load(handle)


def reading_decks(node, key=None, found=None):
    """The room keys whose reading entry adds a bridge, a crossing of bridges or a drawbridge."""
    found = set() if found is None else found
    if isinstance(node, dict):
        adds = node.get("add")
        if isinstance(adds, list) and key and any(TOKEN.match(str(a)) for a in adds):
            found.add(key)
        for k, v in node.items():
            reading_decks(v, k, found)
    elif isinstance(node, list):
        for v in node:
            reading_decks(v, key, found)
    return found


class Catalogue(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = load("data/props/bridges.json")

    def test_every_reading_deck_has_a_kind(self):
        decks = {k for k in reading_decks(load("data/overlays/readings.json")) if k.startswith(("mume:", "mm:", "fp:"))}
        missing = sorted(decks - set(self.catalogue["rooms"]))
        self.assertEqual(missing, [], "rooms a reading puts a bridge in, with no kind in data/props/bridges.json")

    def test_rooms_are_whole(self):
        kinds = self.catalogue["kinds"]
        for key, room in self.catalogue["rooms"].items():
            for field in FIELDS:
                self.assertIn(field, room, "%s %s" % (key, field))
            self.assertIn(room["kind"], kinds, key)
            self.assertIn(room["role"], ROLES, key)
        self.assertFalse(set(self.catalogue["rooms"]) & set(self.catalogue["not_decks"]), "a room both on and off a deck")

    def test_kinds_count_and_name_their_things(self):
        counted = {}
        for room in self.catalogue["rooms"].values():
            counted[room["kind"]] = counted.get(room["kind"], 0) + 1
        for kind, spec in self.catalogue["kinds"].items():
            self.assertEqual(spec["rooms"], counted.get(kind, 0), kind)
            self.assertIn(spec["covered"], ("yes", "partly", "no"), kind)
            for thing in spec["things"]:
                family, slug = thing.split(":", 1)
                self.assertTrue(os.path.exists(os.path.join(ROOT, "data/things", family, slug + ".json")), thing)

    def test_every_room_named_for_a_bridge_is_placed(self):
        path = store_paths.map_path()
        if not path or not os.path.exists(path):
            self.skipTest("no map on this machine")
        named = set()
        for room in mapxml.rooms_of(path):
            if "bridge" in room.name.lower():
                named.add(int(room.id))
        placed = {r["map_id"] for r in self.catalogue["rooms"].values()} | {r["map_id"] for r in self.catalogue["not_decks"].values()}
        self.assertEqual(sorted(named - placed), [], "rooms named for a bridge in neither `rooms` nor `not_decks`")


if __name__ == "__main__":
    unittest.main()
