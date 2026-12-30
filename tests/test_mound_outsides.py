from __future__ import annotations

import gzip
import json
import math
import os
import sys
import unittest
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIND = "laid_mound"
PREFIX = KIND + ":"
HALF_CELL = 8.0
SPREAD = 1.15
sys.path.insert(0, ROOT)

from bake.layout_py import overlay_check
from bake.props import contents
from bake.shared import way_shape


def read_json(*parts: str) -> dict:
    opener = gzip.open if parts[-1].endswith(".gz") else open
    with opener(os.path.join(ROOT, *parts), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def mounds() -> list[tuple[str, str, list[float]]]:
    rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
    return [(key, item["prop"].removeprefix(PREFIX), item["at"])
            for key, row in rows.items() for item in row.get("hand", []) if item["prop"].startswith(PREFIX)]


class MoundTest(unittest.TestCase):
    def setUp(self) -> None:
        self.shapes = read_json("data", "props", "rules.json")["kinds"][KIND]["shapes"]
        self.ways = way_shape.table()
        self.rows = mounds()
        self.assertTrue(self.rows)

    def reach(self, style: str) -> float:
        return SPREAD * max(self.shapes[style]["a"], self.shapes[style]["b"])

    def test_every_mound_names_a_shape_and_every_shape_is_used_once(self) -> None:
        self.assertEqual(Counter(style for _key, style, _at in self.rows), Counter(list(self.shapes)))

    def test_every_mound_is_an_exact_line_as_high_as_its_shape(self) -> None:
        rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
        for key, style, _at in self.rows:
            with self.subTest(key):
                self.assertEqual(overlay_check.hand_error(rows[key]["hand"]), "")
                for item in rows[key]["hand"]:
                    self.assertEqual((item["anchor"], item["height"]), ("floor", self.shapes[style]["rise"]))

    def test_no_line_of_a_room_can_name_the_kind(self) -> None:
        found = contents.load_contents()
        for _line, (_class, noun, said) in found["lines"].items():
            self.assertNotIn(KIND, (found["kinds"].get(noun, ""), noun.replace(" ", "_"), said))
        row = read_json("data", "props", "registry.json")["kinds"][KIND]
        self.assertFalse(row["words_fill"])
        self.assertNotIn("words", read_json("data", "props", "rules.json")["kinds"][KIND])

    def test_no_two_shapes_are_alike(self) -> None:
        sizes = [(row["a"], row["b"], row["rise"], row["full"]) for row in self.shapes.values()]
        self.assertEqual(len(set(sizes)), len(sizes))

    def test_a_mound_stays_in_its_cell_and_off_the_lanes_and_the_middle_hole(self) -> None:
        lane = self.ways["trail"]["width"] / 2.0
        left, _back, width, _depth = self.ways["hole"]
        middle = max(lane, -left, left + width)
        for key, style, at in self.rows:
            with self.subTest(key):
                for axis in at[:2]:
                    self.assertLessEqual(abs(axis) + self.reach(style), HALF_CELL)
                    self.assertGreaterEqual(abs(axis) - self.reach(style), middle)

    def test_a_mound_covers_no_place_of_a_way_up_or_down(self) -> None:
        if not os.path.exists(os.path.join(ROOT, "data", "world", "rooms.json.gz")):
            self.skipTest("no baked world")
        world = read_json("data", "world", "rooms.json.gz")["rooms"]
        ids = {str((room.get("look") or {}).get("server_id", "")): room for room in world.values()}
        for key, style, at in self.rows:
            for way in set(ids[key.removeprefix("mume:")]["exits"]) & {"up", "down"}:
                x, back = self.ways["exits"][way]["at"]
                for spot in ((x, back), (x, -back)):
                    with self.subTest(key=key, way=way):
                        self.assertGreater(math.dist(at[:2], spot), self.reach(style))


if __name__ == "__main__":
    unittest.main()
