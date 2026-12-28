from __future__ import annotations

import json
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import overlay_check
from bake.props import contents

PREFIX = "camp_"
EVIDENCE = "FEAT.883"
HALF_ROOM = 8.0
HALF_ARM = 1.5
WAYS_EAST_AND_WEST_ONLY = {"mume:9983410"}


def read_json(*parts: str) -> dict:
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


def camp_rooms() -> dict[str, list[dict]]:
    rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
    found = {key: [item for item in row.get("hand", []) if str(item.get("evidence", "")).startswith(EVIDENCE)]
             for key, row in rows.items()}
    return {key: items for key, items in found.items() if items}


def turned_box(x: float, y: float, width: float, depth: float, turn: float) -> tuple[float, float, float, float]:
    cos, sin = abs(math.cos(turn)), abs(math.sin(turn))
    half_x, half_y = (width * cos + depth * sin) / 2.0, (width * sin + depth * cos) / 2.0
    return x - half_x, y - half_y, x + half_x, y + half_y


class CampRoomTest(unittest.TestCase):
    def setUp(self) -> None:
        self.kinds = read_json("data", "props", "rules.json")["kinds"]
        self.sizes = read_json("data", "props", "imported_pieces.json")["pieces"]
        self.rooms = camp_rooms()
        self.assertTrue(self.rooms)

    def boxes(self, item: dict) -> list[tuple[float, float, float, float]]:
        yaw = math.radians(180.0 - item["facing"])
        own = self.kinds[item["prop"]]["pieces"]
        grown = item["height"] / max(piece.get("dy", 0.0) + piece["height"] for piece in own)
        out = []
        for key, piece in zip(item["pieces"], own, strict=True):
            native = self.sizes[key]
            scale = piece["height"] * grown / native["height"]
            dx, dz = piece.get("dx", 0.0) * grown, piece.get("dz", 0.0) * grown
            east = item["at"][0] + dx * math.cos(yaw) + dz * math.sin(yaw)
            north = item["at"][1] + dx * math.sin(yaw) - dz * math.cos(yaw)
            out.append(turned_box(east, north, native["width"] * scale, native["depth"] * scale, yaw + piece.get("yaw", 0.0)))
        return out

    def test_every_hand_row_is_well_formed_and_names_a_declared_kind(self) -> None:
        declared = {name for section in read_json("data", "props", "registry.json").values()
                    if isinstance(section, dict) for name in section}
        rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
        for key, items in self.rooms.items():
            with self.subTest(key):
                self.assertEqual(overlay_check.hand_error(rows[key]["hand"]), "")
                self.assertTrue(all(item.get("anchor") == "floor" for item in items), "a new hand line is exact (ADR 0210)")
                for item in items:
                    self.assertTrue(item["prop"].startswith(PREFIX))
                    self.assertIn(item["prop"], self.kinds)
                    self.assertIn(item["prop"], declared)

    def test_no_line_of_a_room_can_name_a_camp_kind(self) -> None:
        loaded = contents.load_contents()
        named = set(loaded["kinds"]) | set(loaded["kinds"].values())
        for _klass, noun, said in loaded["lines"].values():
            named |= {str(noun), str(noun).replace(" ", "_"), str(said)}
        self.assertFalse({name for name in named if str(name).startswith(PREFIX)})
        rows = {name: row for section in read_json("data", "props", "registry.json").values()
                if isinstance(section, dict) for name, row in section.items() if name.startswith(PREFIX)}
        for name, row in rows.items():
            with self.subTest(name):
                self.assertFalse(row["words_fill"])
                self.assertNotIn("words", self.kinds[name])

    def test_every_piece_stays_in_its_room_and_off_the_ways(self) -> None:
        for key, items in self.rooms.items():
            for item in items:
                for west, south, east, north in self.boxes(item):
                    with self.subTest(room=key, prop=item["prop"], at=item["at"]):
                        self.assertGreaterEqual(min(west, south), -HALF_ROOM)
                        self.assertLessEqual(max(east, north), HALF_ROOM)
                        self.assertTrue(south >= HALF_ARM or north <= -HALF_ARM, "across the way east or west")
                        if key not in WAYS_EAST_AND_WEST_ONLY:
                            self.assertTrue(west >= HALF_ARM or east <= -HALF_ARM, "across the way north or south")

    def test_a_camp_hides_nothing_its_words_name_and_it_does_not_replace(self) -> None:
        entry = read_json("data", "overlays", "layout_hand.json")["rooms"]["mume:7116218"]
        self.assertIn("tent", entry["suppress"])
        self.assertFalse({"barrel", "clothesline"} & set(entry["suppress"]))

    def test_no_two_camps_are_alike(self) -> None:
        sets = [tuple(sorted(item["prop"] for item in items)) for items in self.rooms.values()]
        self.assertEqual(len(set(sets)), len(sets))


class CampOutsideTest(unittest.TestCase):
    def setUp(self) -> None:
        self.rows = read_json("data", "render", "camp_outsides.json")
        self.sizes = read_json("data", "props", "imported_pieces.json")["pieces"]
        self.hand = read_json("data", "overlays", "layout_hand.json")["spaces"]
        self.found = read_json("data", "overlays", "found.json")["spaces"]
        self.assertTrue(self.rows)

    def footprint(self, space: str) -> float:
        portals = self.hand[space].get("portals", {})
        return max((max(portal["size"]) * HALF_ROOM for portal in portals.values()), default=HALF_ROOM)

    def test_a_row_answers_to_the_icon_its_space_has(self) -> None:
        for space, row in self.rows.items():
            with self.subTest(space):
                self.assertEqual(row["icon"], self.hand[space].get("icon", self.found[space].get("icon")))

    def test_every_piece_exists_and_stays_in_the_footprint(self) -> None:
        for space, row in self.rows.items():
            half = self.footprint(space)
            for piece in row["pieces"]:
                with self.subTest(space=space, piece=piece):
                    self.assertIn(piece["piece"], self.sizes)
                    west, south, east, north = turned_box(*piece["at"], piece["size"][0], piece["size"][2],
                                                          math.radians(piece["turn"]))
                    self.assertGreaterEqual(min(west, south), -half - 0.01)
                    self.assertLessEqual(max(east, north), half + 0.01)

    def test_no_outpost_is_drawn_twice(self) -> None:
        gems = read_json("data", "overlays", "gems_hand.json")["gems"]
        fronted = {gem["space"] for gem in gems if gem.get("gem") == "instance_front"}
        self.assertIn("space:blackened-outpost", fronted)
        self.assertFalse(fronted & set(self.rows))

    def test_no_two_outposts_are_alike(self) -> None:
        layouts = [json.dumps(row["pieces"]) for row in self.rows.values()]
        self.assertEqual(len(set(layouts)), len(layouts))


if __name__ == "__main__":
    unittest.main()
