import json
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import folk, pandora_survey  # noqa: E402
from bake.room_rules.room_facts import overlay  # noqa: E402
from bake.rooms import room_floors  # noqa: E402
from bake.shared import keys, overlay_defaults, room_materials  # noqa: E402
from bake.surface import road_surfaces  # noqa: E402

READING = {"state": "ruined", "floor": "cobbles", "culture": "elven", "how": {"floor": "stated"}}
NAMES = tuple(os.path.basename(rel) for rel in room_materials.LAYERS)


class Layers(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.folder, True)
        for name in NAMES:
            self.put(name, {})

    def put(self, name, rooms):
        with open(os.path.join(self.folder, name), "w", encoding="utf-8") as handle:
            json.dump({"rooms": rooms}, handle)

    def readers(self):
        said = room_materials.said(folder=self.folder)
        return said, road_surfaces.load_materials(self.folder)

    def test_a_hand_layer_wins_only_for_what_it_names(self):
        for hand in ("readings.json", "layout_hand.json"):
            with self.subTest(hand):
                self.put("readings_materials.json", {"k1": {"materials": READING}})
                self.put(hand, {"k1": {"materials": {"state": "abandoned"}}})
                for said in self.readers():
                    self.assertEqual(said["k1"], dict(READING, state="abandoned"))
                self.put(hand, {})

    def test_a_part_the_hand_names_drops_the_readings_ground_for_it(self):
        self.put("readings_materials.json", {"k1": {"materials": READING}})
        self.put("layout_hand.json", {"k1": {"materials": {"floor": "planks"}}})
        for said in self.readers():
            self.assertEqual(said["k1"], {"state": "ruined", "culture": "elven", "floor": "planks"})

    def test_the_later_hand_layer_wins(self):
        self.put("readings.json", {"k1": {"materials": {"floor": "rock", "state": "kept"}}})
        self.put("layout_hand.json", {"k1": {"materials": {"floor": "planks"}}})
        for said in self.readers():
            self.assertEqual(said["k1"], {"floor": "planks", "state": "kept"})

    def test_the_overlays_merge_reads_a_hand_layer_the_same_way(self):
        data = overlay.empty()
        overlay.layer(data, {"rooms": {"k1": {"materials": READING}}})
        overlay.layer(data, {"rooms": {"k1": {"materials": {"floor": "planks"}}}}, hand=True)
        self.assertEqual(data["rooms"]["k1"]["materials"], {"state": "ruined", "culture": "elven", "floor": "planks"})
        overlay.layer(data, {"rooms": {"k1": {"materials": {"state": "kept"}}}})
        self.assertEqual(data["rooms"]["k1"]["materials"], {"state": "kept"})

    def test_a_hand_line_of_other_fields_keeps_the_reading(self):
        self.put("readings_materials.json", {"k1": {"materials": READING}})
        self.put("layout_hand.json", {"k1": {"size": {"cells": [2, 1]}}})
        for said in self.readers():
            self.assertEqual(said["k1"]["floor"], "cobbles")

    def test_a_missing_layer_is_refused(self):
        os.remove(os.path.join(self.folder, "readings.json"))
        with self.assertRaises(FileNotFoundError):
            room_materials.said(folder=self.folder)


class Order(unittest.TestCase):
    def test_the_layers_stand_in_the_overlays_order(self):
        order = list(overlay_defaults.DEFAULTS)
        self.assertEqual(sorted(room_materials.LAYERS, key=order.index), list(room_materials.LAYERS))

    def test_only_the_spread_states_materials_outside_the_layers(self):
        for rel in overlay_defaults.DEFAULTS:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                doc = json.load(handle)
            for group in ("terrain", "regions", "areas", "rooms"):
                said = any(isinstance(entry, dict) and "materials" in entry for entry in (doc.get(group) or {}).values())
                held = group == "rooms" and (rel in room_materials.LAYERS or rel == room_materials.SPREAD)
                self.assertFalse(said and not held, "%s %s" % (rel, group))

    def test_the_bake_opens_the_readings_materials_through_one_door(self):
        allowed = {"shared/room_materials.py", "shared/overlay_defaults.py", "shared/keyed_table.py", "bake_inputs.py"}
        found = []
        for folder, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
            for name in files:
                path = os.path.join(folder, name)
                rel = os.path.relpath(path, os.path.join(ROOT, "bake")).replace(os.sep, "/")
                if name.endswith(".py") and rel not in allowed:
                    with open(path, encoding="utf-8") as handle:
                        if re.search(r"""["']readings_materials\.json["']|/readings_materials\.json["']""", handle.read()):
                            found.append(rel)
        self.assertEqual(found, [], "read a room's materials with bake/shared/room_materials.py")


class Readers(unittest.TestCase):
    def test_a_hand_floor_of_the_last_layer_is_laid(self):
        with mock.patch.object(room_materials, "said", return_value={"k1": {"floor": "rock"}}), \
                mock.patch.object(pandora_survey, "load_mmapper", return_value={}), mock.patch.object(keys, "overlay_keys", return_value={1: "k1"}):
            self.assertEqual(room_floors.readings_materials("map")[0], {"1": {"floor": "rock"}})

    def test_the_hands_culture_stands_over_the_readings(self):
        docs = {"data/overlays/readings_materials.json": {"rooms": {"mume:1": {"materials": {"culture": "elven"}}}},
                "data/overlays/readings.json": {"rooms": {"mume:1": {"materials": {"culture": "dwarven"}}}}}
        said = folk.build_people({1: {"area": "A", "name": "a room"}}, docs, space_rooms={}, keys={1: "mume:1"})
        self.assertEqual(said["people"], {"mume:1": "dwarven"})


if __name__ == "__main__":
    unittest.main()
