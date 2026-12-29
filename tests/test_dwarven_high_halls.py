import itertools
import json
from pathlib import Path
from unittest import TestCase

from bake.layout_py import overlay_check
from bake.shared import map_seed, paths
from bake.shared.grid import LEVEL_HEIGHT, WALL_HEIGHT

DATA = Path(__file__).resolve().parents[1] / "data"


class HighHalls(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.readings = json.loads((DATA / "overlays/readings.json").read_text())["rooms"]
        kit = json.loads((DATA / "props/wall_kits.json").read_text())["kits"]["dwarven"]
        cls.fitted = {key for group in kit["fitted_rooms"].values() for key in group}
        cls.rooms = {room.key: room for room in map_seed.read_cached(paths.map_path()).rooms if room.key in cls.fitted}
        cls.words = {key: " ".join(room.first("description", "").lower().split()) for key, room in cls.rooms.items()}

    def matching(self, phrase):
        rooms = [key for key, words in self.words.items() if phrase in words]
        self.assertTrue(rooms, phrase)
        return [self.readings[key] for key in rooms]

    def test_pillars_disappear_into_darkness_above_the_normal_vault(self):
        for phrase in ("reaching ever upwards into the darkness", "rising into murky darkness"):
            for room in self.matching(phrase):
                self.assertTrue(room["ceiling_unseen"])
                self.assertGreater(room["ceiling_rise"], 2 * LEVEL_HEIGHT)

    def test_shared_vaults_cross_internal_seams(self):
        for phrase in ("long, wide hall with a high ceiling", "part of a large hall. the ceiling is painted"):
            first = self.matching(phrase)[0]
            group = first["ceiling_hall"]
            members = {key for key in self.fitted if self.readings.get(key, {}).get("ceiling_hall") == group}
            words = [self.words[key] for key in members]
            if phrase.startswith("long, wide"):
                self.assertEqual(len(members), len(self.matching(phrase)))
            else:
                for corner in ("northwestern", "northeastern", "southeastern", "southwestern"):
                    self.assertTrue(any(corner + " part" in text for text in words), corner)
            self.assertGreater(len(members), 1)
            for key in members:
                room = self.readings[key]
                self.assertEqual(room["ceiling_rise"], first["ceiling_rise"])
                self.assertGreater(room["ceiling_rise"], LEVEL_HEIGHT)
                self.assertFalse(room.get("dome") or room.get("ceiling_unseen"))

    def test_domes_stand_alone(self):
        for phrase in ("where they form a dome", "in this echoing dome"):
            keys = [key for key, text in self.words.items() if phrase in text]
            self.assertTrue(keys, phrase)
            for key in keys:
                room = self.readings[key]
                self.assertTrue(room["dome"])
                self.assertFalse(room.get("ceiling_hall") or room.get("ceiling_unseen"))
                if any(way.dir == "up" for way in self.rooms[key].exits):
                    self.assertGreater(room["ceiling_rise"], 0)
                    self.assertLess(WALL_HEIGHT + room["ceiling_rise"], LEVEL_HEIGHT)
                else:
                    self.assertGreater(room["ceiling_rise"], LEVEL_HEIGHT)

    def test_bearings_leave_an_aisle_and_the_stairs_clear(self):
        for phrase in ("great pillars tower", "massive pillars tower", "doric columns run",
                       "several pillars decorated", "shadows draping from the enormous pillars"):
            for room in self.matching(phrase):
                self.assertEqual(overlay_check.hand_error(room["hand"]), "")
                self.assertIn("column", room["suppress"])
                columns = [item for item in room["hand"] if item["prop"] == "column"]
                self.assertGreaterEqual(len(columns), 4)
                row = {tuple(item["at"]) for item in columns}
                self.assertEqual(len(row), len(columns))
                for item in columns:
                    self.assertNotIn("pieces", item)
                    x, y = item["at"]
                    self.assertIn((-x, y), row)
                    self.assertGreater(abs(x) - 1.0, 2.0)
                    self.assertLessEqual(max(abs(x), abs(y)) + 1.0, 7.0)
                    if phrase != "doric columns run":
                        self.assertGreater(abs(y) - 1.0, 2.0)
                for a, b in itertools.combinations(row, 2):
                    self.assertGreater(max(abs(a[0] - b[0]), abs(a[1] - b[1])), 2.0)
                if phrase == "doric columns run":
                    self.assertEqual(len(row), 6)

    def test_broken_pillars_do_not_bear_the_roof(self):
        for room in self.matching("many pillars are broken"):
            ruins = [item for item in room["hand"] if item["prop"] == "ruins"]
            self.assertGreaterEqual(len(ruins), 2)
            for item in ruins:
                self.assertLess(item["height"], LEVEL_HEIGHT)
                self.assertGreater(abs(item["at"][1]), 3.0)
