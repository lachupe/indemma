"""What a way is drawn as (facts.json way.style): the hand's line, then the laid stone floor of a room under a roof or in rock, then the terrain;
and the floor's side of it, a paved way over laid stone, boards or rushes drawn as the bare floor (FloorSlots.STREET_FLOOR_KINDS).

    python3 -m unittest tests.test_way_style
"""
import json
import os
import re
import shutil
import tempfile
import unittest

from bake.room_rules.room_facts import facts, presentation
from bake.ways import way_receipts
from tests import test_room_facts as made

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CASES = os.path.join(ROOT, "tests", "fixtures", "parity", "way_style.json")
SLOTS = os.path.join(ROOT, "src", "runtime", "rooms", "floor_slots.gd")
FLOOR_KINDS = os.path.join(ROOT, "data", "floor_kinds.json")
PAVING_KIND, CITY_GROUND = 0, 3


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def pair_records(case):
    tmp = tempfile.mkdtemp(prefix="way_style_")
    try:
        rooms = {1: ["201", "West Hall", "Nowhere", case["west_room"]["terrain"], (0, 0, 0), {"east": [2]}, {"east": ["EXIT", "ROAD"]}, case["west_room"].get("description", "A place.")],
                 2: ["202", "East Hall", "Nowhere", case["east_room"]["terrain"], (1, 0, 0), {"west": [1]}, {"west": ["EXIT", "ROAD"]}, case["east_room"].get("description", "A place.")]}
        made.write_map(os.path.join(tmp, "map"), rooms)
        made.write_project(os.path.join(tmp, "project"))
        w = made.world(tmp)
        w.overlay.data["rooms"]["1"] = case["west_room"]["patch"]
        w.overlay.data["rooms"]["2"] = case["east_room"]["patch"]
        return facts.room_of(w, "1"), facts.room_of(w, "2")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


class Style(unittest.TestCase):
    def test_every_case_from_both_rooms(self):
        for case in json.loads(read(CASES))["cases"]:
            with self.subTest(case["name"]):
                west, east = pair_records(case)
                self.assertEqual(west["exits"]["east"]["road"]["style"], case["west_style"])
                self.assertEqual(east["exits"]["west"]["road"]["style"], case["east_style"])
                here, there = west["roads"]["east"], east["roads"]["west"]
                self.assertEqual((here["style"], here["partner_style"]), (case["west_style"], case["east_style"]))
                self.assertEqual((there["style"], there["partner_style"]), (case["east_style"], case["west_style"]))
                self.assertAlmostEqual(here["edge_width"], case["edge_width"])
                self.assertAlmostEqual(there["edge_width"], case["edge_width"])

    def test_the_hands_lines_over_a_laid_floor_are_told_as_they_stand(self):
        hall = {"sky": "underground", "materials": {"floor": "marble"}}
        for line, field, asked in (({"trodden": {"east": "trail"}}, "trodden", {"east": "trail"}), ({"road_style": "dirt"}, "road_style", "dirt"),
                                   ({"road_style": "paved"}, "road_style", "paved")):
            with self.subTest(field=field, asked=asked):
                west, east = pair_records({"west_room": {"terrain": "ROAD", "patch": {**hall, **line}}, "east_room": {"terrain": "ROAD", "patch": hall}})
                self.assertEqual(way_receipts.answer(field, asked, west, {}, {})[0], "taken")
                other = {"east": "gravel"} if field == "trodden" else "gravel"
                self.assertEqual(way_receipts.answer(field, other, west, {}, {})[0], "moved")
                self.assertEqual(east["exits"]["west"]["road"]["style"], "paved")

    def test_a_night_light_is_refused_where_the_rooms_own_lamp_burns_by_day(self):
        night, bare = {"lamp": {"kind": "lamp", "night": True}}, {"terrain": "ROAD", "patch": {}}
        for sky in ("open", "underground"):
            pair_records({"west_room": {"terrain": "ROAD", "patch": {**night, "sky": sky}}, "east_room": bare})
        pair_records({"west_room": {"terrain": "ROAD", "patch": {"sky": "roofed", "lamp": {"kind": "lamp"}}}, "east_room": bare})
        with self.assertRaisesRegex(ValueError, "room 1 .West Hall.: its lamp says `night`"):
            pair_records({"west_room": {"terrain": "ROAD", "patch": {**night, "sky": "roofed"}}, "east_room": bare})

    def test_a_line_on_one_side_leaves_the_rooms_road_line_to_the_others(self):
        patch = {"sky": "underground", "materials": {"floor": "marble"}, "trodden": {"east": "trail"}}
        west, _east = pair_records({"west_room": {"terrain": "ROAD", "patch": patch}, "east_room": {"terrain": "ROAD", "patch": {}}})
        self.assertEqual(way_receipts.answer("road_style", "dirt", west, {}, {})[0], "waiting")


def street_kinds():
    found = re.search(r"STREET_FLOOR_KINDS: Array\[int\] = \[([^\]]*)\]", read(SLOTS))
    return {int(each) for each in found.group(1).split(",")}


class DrawnFloor(unittest.TestCase):
    def setUp(self):
        self.kinds = {"flagstones": PAVING_KIND, **json.loads(read(FLOOR_KINDS))["kinds"]}

    def test_a_paved_way_over_every_laid_stone_draws_the_floor(self):
        streets = street_kinds()
        for floor in presentation.LAID_STONE:
            with self.subTest(floor):
                self.assertIn(self.kinds[floor], streets)

    def test_a_paved_way_over_boards_and_rushes_draws_the_floor(self):
        streets = street_kinds()
        for floor in ("planks", "rushes"):
            with self.subTest(floor):
                self.assertIn(self.kinds[floor], streets)

    def test_the_check_tells_setts_from_the_floor(self):
        streets = street_kinds()
        self.assertNotIn(self.kinds["earth"], streets)
        self.assertNotIn(self.kinds["gravel"], streets)


if __name__ == "__main__":
    unittest.main()
