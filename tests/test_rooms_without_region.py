"""FIX.1602: a room the map gives no area takes its region from a room entry in data/overlays/regions.json. Every such entry names
the one region its exits reach, and an entry in layout_hand.json still wins over it."""
import collections
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.inputs import overlay_layer
from bake.room_rules.room_facts.catalogue import Catalogue
from bake.room_rules.room_facts.overlay import Overlay
from bake.shared import overlay_defaults, paths

LAYER = "data/overlays/regions.json"
REPORTED = {"111352": "mirkwood", "112278": "mirkwood", "112361": "mirkwood", "112375": "mirkwood"}
SAID_OTHERWISE = ("107233", "109082", "111765", "111955", "112377", "103782", "103783", "16341", "16343", "16505", "16506", "119248",
                  "119249", "119346", "119350", "16000", "3223", "20714", "22306", "17483", "120220")


def ways(catalogue):
    near = collections.defaultdict(set)
    for room in catalogue.rooms:
        for direction in catalogue.exits_of(room):
            for target in catalogue.targets(room, direction):
                if target != room:
                    near[room].add(target)
                    near[target].add(room)
    return near


def reached(room, near, has_area, region_of):
    """The regions of the rooms with an area that `room` reaches through rooms without one."""
    seen, queue, found = {room}, [room], set()
    while queue:
        for other in near[queue.pop()]:
            if has_area(other):
                found.add(region_of(other))
            elif other not in seen:
                seen.add(other)
                queue.append(other)
    return found


def wrong(entries, near, has_area, region_of):
    return {room: (region, reached(room, near, has_area, region_of)) for room, region in entries.items()
            if has_area(room) or reached(room, near, has_area, region_of) != {region}}


class RoomsWithoutRegionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalogue = Catalogue.read(paths.map_path())
        cls.overlay = Overlay.load(cls.catalogue)
        cls.near = ways(cls.catalogue)
        with open(os.path.join(ROOT, LAYER), encoding="utf-8") as handle:
            rooms = json.load(handle)["rooms"]
        by_key = {str(key): room for room, key in cls.catalogue.keys.items()}
        cls.entries = {by_key[key]: entry["region"] for key, entry in rooms.items()
                       if "region" in entry and "FIX.1602" in entry.get("note", "")}

    def area(self, room):
        return bool(self.catalogue.field(room, "area"))

    def region(self, room):
        return self.overlay.region_of(self.catalogue, room)

    def test_the_reported_rooms_are_mirkwood(self):
        self.assertEqual({room: self.region(room) for room in REPORTED}, REPORTED)

    def test_every_entry_is_the_one_region_its_exits_reach(self):
        self.assertTrue(self.entries)
        self.assertEqual(wrong(self.entries, self.near, self.area, self.region), {})

    def test_a_wrong_entry_is_found(self):
        entries = dict(self.entries, **{"111352": "shire"})
        self.assertEqual(list(wrong(entries, self.near, self.area, self.region)), ["111352"])

    def test_an_entry_on_a_room_with_an_area_is_found(self):
        room = next(room for room in self.near["111352"] if self.area(room))
        self.assertEqual(list(wrong({room: self.region(room)}, self.near, self.area, self.region)), [room])

    def test_every_entry_reaches_the_merged_overlay(self):
        self.assertEqual({room: self.region(room) for room in self.entries}, self.entries)

    def test_rooms_whose_words_say_otherwise_have_no_region(self):
        self.assertEqual({room: self.region(room) for room in SAID_OTHERWISE}, dict.fromkeys(SAID_OTHERWISE, ""))

    def test_the_hand_layer_wins(self):
        self.assertIn(overlay_defaults.HAND, overlay_defaults.DEFAULTS[overlay_defaults.DEFAULTS.index(LAYER) + 1:])
        with tempfile.TemporaryDirectory() as folder:
            hand = os.path.join(folder, "hand.json")
            overlay_layer.write_layer(hand, overlay_layer.layer("hand", rooms={self.catalogue.keys["111352"]: {"region": "shire"}}))
            merged = Overlay.load(self.catalogue, layers=(LAYER, hand))
        self.assertEqual(merged.region_of(self.catalogue, "111352"), "shire")
        self.assertEqual(merged.region_of(self.catalogue, "112278"), "mirkwood")


if __name__ == "__main__":
    unittest.main()
