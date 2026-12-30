"""Checks the plain lids over wall-kit buildings (FEAT.896, fact house.plain_lid).

    python3 -m unittest tests/test_plain_lids.py
"""
import json
import os
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from tools.house_lab import own_lids, plain_lids  # noqa: E402

KIT = ROOT / "data" / "house_kit"
WORLD = Path(os.environ.get("INDEMMA_WORLD", ROOT / "data" / "world"))
DOOR_CLEAR = 4.05
TRIANGLES = 6000
FINISHES = 6


def read(name):
    return json.loads((KIT / name).read_text(encoding="utf-8"))


def lowest(row):
    return row["origin"][1] + (min(point[1] for point in row["points"]) if row.get("points") else -row["size"][1] / 2)


class Stored(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        table = read("plain_lids.json")
        cls.of, cls.roofs = table["of"], table["roofs"]

    def test_the_fortress_and_the_keep_wear_one_lid_each(self):
        self.assertLessEqual({"5616", "5617", "103155", "119746"}, {room for room, key in self.of.items() if key == self.of["5616"]})
        self.assertLessEqual({"5087", "5088", "103448"}, {room for room, key in self.of.items() if key == self.of["5087"]})

    def test_every_lid_covers_two_rooms_or_more_or_a_room_asked_for_alone(self):
        self.assertEqual(self.of, {room: key for key, plan in self.roofs.items() for room in plan["at"]})
        self.assertEqual(sum(len(plan["at"]) for plan in self.roofs.values()), len(self.of))
        for key, plan in self.roofs.items():
            self.assertEqual(len(plan["at"]) < 2, key in plain_lids.ALONE, key)
            self.assertIn(plan["block"], plan["at"])
            self.assertFalse(set(plan["at"]) & set(plan["bare"]), key)

    def test_the_lids_shaped_by_hand_cover_their_whole_place(self):
        for block, at, bare in (("3150", own_lids.MAGGOT, own_lids.MAGGOT_BARE), ("116183", own_lids.COURT, (own_lids.TEMPLE,)),
                                ("1385", own_lids.FARMHOUSE, own_lids.FARMHOUSE_BARE), ("117828", own_lids.TRACK, ())):
            self.assertEqual((set(self.roofs[block]["at"]), set(self.roofs[block]["bare"])), (set(at), set(bare)))

    def test_no_lid_over_a_tower_or_a_room_with_a_roof_of_its_own(self):
        bodies = read("tower_bodies.json")["crowns"]
        taken = set(bodies) | {room for body in bodies.values() if body.get("placements") for room in body.get("rooms", ())}
        for name in plain_lids.CROWN_FILES:
            for key, plan in read(f"{name}.json")["crowns"].items():
                taken |= {key, *plan.get("rooms", ())}
        for name in ("elven_roofs", "shack_roofs"):
            table = read(f"{name}.json")
            taken |= set(table["roofs"]) | set(table.get("homes", {}))
        self.assertEqual(taken & set(self.of), set())

    def test_every_exit_door_is_free_under_the_eaves(self):
        for key, plan in self.roofs.items():
            for row in plan["placements"] + plan["board"]:
                self.assertGreaterEqual(lowest(row), DOOR_CLEAR, f"{key} {row['key']}")

    def test_no_lid_brings_a_wall_of_a_room(self):
        for key, plan in self.roofs.items():
            self.assertEqual({row["part"] for row in plan["placements"]} & {"tower_wall", "ashlar"}, set(), key)

    def test_a_lid_stays_cheap(self):
        for key, plan in self.roofs.items():
            self.assertLessEqual(plain_lids.triangles(plan), TRIANGLES, key)
            self.assertLessEqual(len({row["material"] + row.get("colour", "") for row in plan["placements"]}), FINISHES, key)


class Generator(unittest.TestCase):
    @unittest.skipUnless((WORLD / "layout.var").is_file(), "no baked world here")
    def test_the_stored_file_is_what_the_generator_writes(self):
        roofs, _ = plain_lids.build(plain_lids.World(WORLD))
        self.assertEqual(plain_lids.document(roofs), (KIT / "plain_lids.json").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
