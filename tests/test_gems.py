"""FEAT.287: the special places' hand layer (data/overlays/gems_hand.json) through its one reader (bake/inputs/hand_layers.py):
  - the bake's row rule (hand_layers.gem_fault()) passes the sound rows and refuses each bad one for its reason (tests/fixtures/gems_rows.json,
    which tests/gems_schema_smoke.gd holds GemSchema.gem_fault() to: one rule in both readers);
  - a file with a bad row stops the reader with the file and the reason;
  - the shipped rows pass; each names installed pieces only, a room model's piece carries the `gem` block the bake reads (size, floor, sink)
    instead of opening the model; socket_bed.resolve() takes every shipped row whose rooms are on the map;
  - a gem's model stands only in its socket: no prop kind (data/props rules.json, registry.json) and no other overlay (a hand prop line in
    layout_hand.json, the crown's old way) names a piece that carries a `gem` block (the whole-model hand prop line does not come back).
  - no floor gem stands a piece that stands in for a way up or down (its `way`): the way draws that model, never a second stair
    beside it (MAPEDIT.1433).

    python3 -m unittest tests.test_gems
"""
import copy
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.sockets import socket_bed, waterway
from bake.inputs import hand_layers  # noqa: E402
from bake.edges import doors as door_rules  # noqa: E402
from bake.shared import keys, mapxml, paths as store_paths  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "gems_rows.json")
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")


def changed(good, case):
    row = copy.deepcopy(good)
    row.update(copy.deepcopy(case.get("set") or {}))
    for key in case.get("drop") or ():
        row.pop(key, None)
    return row


class Rows(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(FIXTURE, encoding="utf-8") as handle:
            cls.fixture = json.load(handle)

    def test_sound_rows_pass(self):
        self.assertEqual(hand_layers.gem_fault(self.fixture["good"]), "")
        for case in self.fixture["good_too"]:
            self.assertEqual(hand_layers.gem_fault(changed(self.fixture["good"], case)), "", case)

    def test_bad_rows_refused_for_their_reason(self):
        for case in self.fixture["bad"]:
            why = hand_layers.gem_fault(changed(self.fixture["good"], case))
            self.assertIn(case["why"], why, case)

    def test_exit_rows_refused_for_their_reason(self):
        # the bad rows with an `exits` field in the shared fixture: each refused for its field, and a row without a table stays sound
        cases = [c for c in self.fixture["bad"] if "exits" in (c.get("set") or {})]
        self.assertGreaterEqual(len(cases), 8)
        for case in cases:
            self.assertIn(case["why"], hand_layers.gem_fault(changed(self.fixture["good"], case)), case)
        self.assertEqual(hand_layers.gem_fault(self.fixture["good"]), "")

    def test_turn_auto_accepted(self):
        row = changed(self.fixture["good"], {"set": {"turn": "auto"}})
        self.assertEqual(hand_layers.gem_fault(row), "")
        sockets, refused = socket_bed.resolve([row], {"mume:1": "1", "mume:2": "2"}, {"test_piece": {"size": [6, 6]}})
        self.assertEqual(refused, [])
        self.assertEqual(sockets[0]["turn"], 0.0)
        self.assertTrue(sockets[0]["turn_auto"])
        self.assertIn("turn", hand_layers.gem_fault(changed(self.fixture["good"], {"set": {"turn": "sideways"}})))

    def test_a_bad_row_stops_the_reader(self):
        folder = tempfile.mkdtemp(dir=store_paths.scratch())
        path = os.path.join(folder, "gems_hand.json")
        with open(path, "w", encoding="utf-8") as handle:
            json.dump({"gems": [changed(self.fixture["good"], self.fixture["bad"][0])]}, handle)
        self.addCleanup(lambda: (os.unlink(path), os.rmdir(folder)))
        with self.assertRaises(SystemExit) as caught:
            hand_layers.gems(path)
        self.assertIn(path, str(caught.exception))
        self.assertIn("gem.test", str(caught.exception))


class Shipped(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = hand_layers.gems()
        with open(PIECES, encoding="utf-8") as handle:
            cls.pieces = json.load(handle)["pieces"]

    def test_pieces_installed_and_gem_blocks(self):
        for row in self.rows:
            names = ([row["piece"]] if row.get("piece") else []) + [p["piece"] for p in row.get("parts") or []]
            names += [v for k, v in (row.get("enclosure") or {}).items() if k in ("run", "corner", "gate")]
            for name in names:
                self.assertIn(name, self.pieces, "%s: piece %s is installed" % (row["id"], name))
            if row["gem"] == "room_model":
                gem = self.pieces[row["piece"]].get("gem") or {}
                for key in ("size", "floor"):
                    self.assertIn(key, gem, "%s: the piece's gem block has its %s" % (row["id"], key))
                if row.get("base") == "sunk":
                    self.assertGreater(gem.get("sink", 0.0), 0.0, "%s: a sunk base has its sink" % row["id"])

    def test_no_gem_stands_as_a_ways_door(self):
        doors = {str(entry.get("model", "")) for entry in door_rules.door_models().values() if isinstance(entry, dict)} - {""}
        self.assertTrue(doors)
        for row in self.rows:
            names = ([row["piece"]] if row.get("piece") else []) + [p["piece"] for p in row.get("parts") or []]
            for name in names:
                self.assertNotIn(str((self.pieces.get(name) or {}).get("path", "")), doors,
                                 "%s: piece %s is a way's door (data/door_models.json): the way hangs it in its opening" % (row["id"], name))

    def test_no_gem_stands_as_a_way(self):
        for row in self.rows:
            if row.get("socket") == "floor":
                self.assertNotIn("way", self.pieces.get(str(row.get("piece", ""))) or {},
                                 "%s: piece %s stands in for a way up or down (its `way`): the way draws it, never a floor model beside it"
                                 % (row["id"], row.get("piece")))

    def test_every_shipped_row_resolves(self):
        keys = {key for row in self.rows for key in row["rooms"]}
        for row in self.rows:
            if way := row.get("waterway"):
                keys.update([way["inlet"], way["outlet"], *waterway.portals(way)])
        id_of = {key: str(n + 1) for n, key in enumerate(sorted(keys))}
        # an exit table names rooms by the map's own ids (the bake's): this made-up map holds them as well
        id_of.update({"map:" + e["key"].split(" ")[0]: e["key"].split(" ")[0] for row in self.rows for e in row.get("exits") or ()})
        sockets, refused = socket_bed.resolve(self.rows, id_of, socket_bed.gem_pieces())
        self.assertEqual(refused, [])
        self.assertEqual(len(sockets), sum(1 for row in self.rows if row["socket"] != "floor"))     # a floor row has no bed: floor_rows()

    def test_every_shipped_floor_model_fits_the_map(self):
        rooms = mapxml.read_map(store_paths.map_path())
        laid = socket_bed.floor_rows(self.rows, keys.room_index(rooms), socket_bed.gem_pieces(), rooms)
        self.assertEqual({row["id"]: row["reason"] for row in laid if not row["drawn"]}, {})


if __name__ == "__main__":
    unittest.main()
