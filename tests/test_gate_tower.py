from __future__ import annotations

import json
import math
import os
import unittest

from bake.layout_py import overlay_check
from bake.planes import building_size
from bake.room_rules import model_doors
from bake.side_pieces import side_small
from tools.house_lab import bree_crowns, gate_tower

CELL = 16.0
FILE = model_doors.SHELLS + bree_crowns.SHELL_PATH.name
TOWER_CELL = (0.0, -CELL, CELL, 0.0)


def is_tower(row):
    return row["key"].startswith("tower/")


def is_spur(row):
    return row["key"].startswith("spur/")


def span(row, axis):
    low, high = gate_tower.box_of([row])
    return low[axis], high[axis]


class GateTower(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(bree_crowns.OUT_PATH, encoding="utf-8") as handle:
            cls.crown = json.load(handle)["crowns"][bree_crowns.GATE_TOWER[0]]
        with open(bree_crowns.SHELL_PATH, encoding="utf-8") as handle:
            cls.shell = json.load(handle)
        cls.rows = [row for row in cls.shell["placements"] if row["shape"] != "anchor"]
        cls.tower = [row for row in cls.rows if is_tower(row)]
        cls.spur = [row for row in cls.rows if is_spur(row)]
        cls.house = [row for row in cls.rows if not is_tower(row) and not is_spur(row)]
        cls.centre = bree_crowns.GATE_TOWER_AT[0] + CELL / 2, bree_crowns.GATE_TOWER_AT[1] + CELL / 2

    def test_the_shell_is_the_crown_moved_to_the_middle_of_its_rooms(self):
        self.assertEqual(json.loads(json.dumps(bree_crowns.gate_tower_shell(self.crown))), self.shell)

    def test_the_tower_stands_in_its_cell_and_leaves_room_for_the_town_wall(self):
        west, north, east, south = TOWER_CELL
        self.assertTrue(west < self.centre[0] < east and north < self.centre[1] < south)
        self.assertGreater(min(self.centre[0] - west, south - self.centre[1]), 3.0)
        self.assertLess(max(span(row, 0)[1] for row in self.tower), east - 5.0)
        self.assertGreater(min(span(row, 2)[0] for row in self.tower), north)

    def test_the_spur_joins_the_tower_to_the_town_wall_without_a_slot(self):
        wall = TOWER_CELL[2]
        core = next(row for row in self.spur if row["part"] == "spur_core")
        self.assertLess(span(core, 0)[0], self.centre[0] + gate_tower.NECK - 0.2)
        self.assertGreater(span(core, 0)[1], wall + 0.2)
        self.assertLess(span(core, 1)[0], -1.0)
        for row in self.spur:
            self.assertLess(span(row, 0)[1], wall + 0.5, row["key"])
            self.assertGreater(span(row, 2)[0], TOWER_CELL[1], row["key"])
            self.assertLess(span(row, 2)[1], TOWER_CELL[3], row["key"])
        self.assertEqual({row["material"] for row in self.spur}, {"ashlar"})

    def test_no_slot_opens_between_the_tower_and_the_guardhouse(self):
        for y in (0.0, gate_tower.FOOT_TOP, 4.6, gate_tower.NECK_AT):
            self.assertGreater(gate_tower.reach(y), max(self.centre[0], -self.centre[1]) + 0.05, y)

    def test_the_storeys_are_the_rooms_and_the_top_is_open(self):
        roofs = [row for row in self.house if row["part"] in ("roof_plane", "ridge", "chimney", "chimney_pot")]
        self.assertTrue(roofs)
        self.assertLess(max(span(row, 1)[1] for row in roofs), gate_tower.FLOORS[3] - 2.0)
        over = [row["part"] for row in self.tower if span(row, 1)[1] > gate_tower.FLOORS[3] + 0.3]
        self.assertEqual(set(over), {"tower_rail", "tower_cap"})
        for storey, turns in gate_tower.SLITS:
            slits = [row for row in self.tower if row["part"] == "tower_slit" and gate_tower.FLOORS[storey] < row["origin"][1] < gate_tower.FLOORS[storey + 1]]
            self.assertEqual(len(slits), len(turns))
            for row in slits:
                self.assertGreater(span(row, 1)[0], gate_tower.FLOORS[storey] + 1.0)
                self.assertLess(span(row, 1)[1], gate_tower.FLOORS[storey + 1])

    def test_the_tower_wears_no_timber_and_no_plaster(self):
        self.assertLessEqual({row["material"] for row in self.tower if row["part"] != "tower_hatch"}, {"ashlar", "iron", "paint", "clay"})

    def test_sacks_lie_at_the_east_and_south_foot_only(self):
        turns = [math.degrees(math.atan2(row["origin"][2] - self.centre[1], row["origin"][0] - self.centre[0])) for row in self.tower if row["part"] == "sack"]
        self.assertGreater(len(turns), 10)
        self.assertTrue(all(-45.0 < turn < 90.0 for turn in turns), turns)

    def test_no_window_or_door_is_covered(self):
        openings = [row for row in self.house if row["part"] in ("window", "door") and row["key"].endswith("/lintel")]
        self.assertEqual(sum(row["part"] == "door" for row in openings), 1)
        glazed = [row for row in self.house if row["part"] == "blind_glass"]
        self.assertEqual(len(glazed), sum(row["part"] == "window" for row in openings))
        clear = gate_tower.FOOT + 1.0
        for row in openings:
            self.assertGreater(math.dist((row["origin"][0], row["origin"][2]), self.centre), clear + row["size"][0] / 2, row["key"])

    def test_the_door_stands_on_the_way_from_the_gate(self):
        door = next(row for row in self.house if row["part"] == "door" and row["key"].endswith("/lintel"))
        self.assertEqual((round(door["origin"][0], 2), door["yaw"]), (CELL / 2, 0.0))
        self.assertEqual(self.crown["frames"]["117641"]["south"]["way"][2], door["size"][0])

    def test_the_game_and_the_bake_take_the_plan_at_its_own_size(self):
        self.assertTrue(overlay_check.valid_model(FILE))
        self.assertFalse(overlay_check.valid_model(model_doors.SHELLS + "nothing.json"))
        size = building_size.model_size(FILE)
        self.assertEqual(list(size), self.shell["size"])
        west, south, east, north = side_small.shell_footprint({"model": FILE, "at": [0.0, 0.0], "fit": [32.0, 32.0], "facing": 180.0}, size)
        self.assertAlmostEqual(east - west, size[0], places=6)
        self.assertAlmostEqual(north - south, size[2], places=6)

    def test_the_layout_shows_the_plan_and_the_old_model_nowhere(self):
        with open(os.path.join(bree_crowns.ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(json.loads(text)["spaces"][bree_crowns.GATE_TOWER_SPACE]["model"], FILE)
        self.assertNotIn("Bree_East_Gate_Tower", text)


if __name__ == "__main__":
    unittest.main()
