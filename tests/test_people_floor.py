"""The floor people can stand on in one room (bake/people_floor.py, FEAT.768), on made-up ground."""
import json
import os
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import people_floor
from bake.play_zones import FIGURE_ROOM, area2, edge_distance, inside, simple
from bake.shared import fineio, godot_variant, land_codecs, land_surface_pieces
from bake.shared.store import Store

SIZE = (16.0, 16.0)
NORTH, EAST, SOUTH, WEST = (0.0, -8.0), (8.0, 0.0), (0.0, 8.0), (-8.0, 0.0)
MARGIN = people_floor.LIMITS.margin


def flat(xs, zs):
    return np.zeros_like(xs)


class PeopleFloorTest(unittest.TestCase):
    def floor(self, height, ways=(), stand=(0.0, 0.0), level=0.0):
        found = people_floor.floor_of(height, SIZE, level, stand, list(ways))
        self.assertNotIn("none", found)
        zone = found["zone"]
        self.assertTrue(simple(zone))
        self.assertGreater(area2(zone), 0)
        self.assertTrue(inside(zone, stand))
        self.assertGreaterEqual(edge_distance(zone, stand), FIGURE_ROOM)
        return found

    def test_a_flat_room_is_all_floor_up_to_its_closed_sides(self):
        found = self.floor(flat, [NORTH])
        zone = found["zone"]
        self.assertGreater(area2(zone) / 2, (16 - 2 * MARGIN) * (16 - MARGIN) - 2)
        self.assertLessEqual(max(x for x, _ in zone), 8 - MARGIN + 0.3)
        self.assertEqual(min(z for _, z in zone), -8)
        self.assertEqual(found["unreached"], [])
        self.assertLessEqual(len(zone), 12)

    def test_a_ramp_is_floor_only_near_the_rooms_height(self):
        found = self.floor(lambda xs, zs: 0.4 * xs)
        reach = people_floor.LIMITS.off / 0.4
        self.assertAlmostEqual(max(x for x, _ in found["zone"]), reach, delta=0.6)
        self.assertAlmostEqual(min(x for x, _ in found["zone"]), -reach, delta=0.6)

    def test_nobody_stands_beyond_a_ledge(self):
        found = self.floor(lambda xs, zs: np.where(xs > 3, -6.0, 0.0))
        self.assertFalse(inside(found["zone"], (5.0, 0.0)))
        self.assertLessEqual(max(x for x, _ in found["zone"]), 3.3)

    def test_ground_cut_off_from_the_stand_point_is_left_out(self):
        found = self.floor(lambda xs, zs: np.where((xs > 2) & (xs < 4), -6.0, 0.0))
        self.assertFalse(inside(found["zone"], (6.0, 0.0)))
        self.assertTrue(inside(found["zone"], (-6.0, 0.0)))

    def test_an_exit_up_a_bank_gets_a_way_up(self):
        def bank(xs, zs):
            return np.clip((-zs - 3) * 0.6, 0.0, 3.0)

        found = self.floor(bank, [NORTH])
        self.assertEqual(found["climbing"], [0])
        self.assertEqual(found["unreached"], [])
        self.assertTrue(inside(found["zone"], (0.0, -7.5)))
        self.assertFalse(inside(found["zone"], (5.0, -7.5)))

    def test_an_exit_behind_a_wall_of_ground_is_named_unreached(self):
        found = self.floor(lambda xs, zs: np.where(zs < -4, 6.0, 0.0), [NORTH, SOUTH])
        self.assertEqual(found["unreached"], [0])
        self.assertFalse(inside(found["zone"], (0.0, -6.0)))

    def test_a_ridge_between_the_stand_point_and_an_exit_is_crossed_where_it_can_be(self):
        def ridge(xs, zs):
            return np.clip(3.0 - 0.6 * np.abs(xs - 3.0), 0.0, None)

        found = self.floor(ridge, [EAST])
        self.assertEqual((found["climbing"], found["unreached"]), ([0], []))
        self.assertTrue(inside(found["zone"], (3.0, 0.0)))
        self.assertTrue(inside(found["zone"], (7.5, 0.0)))
        self.assertFalse(inside(found["zone"], (3.0, 5.0)))

    def test_a_hole_in_the_middle_is_not_floor(self):
        def pit(xs, zs):
            return np.where(np.hypot(xs - 3, zs) < 1.5, -5.0, 0.0)

        found = self.floor(pit)
        self.assertFalse(inside(found["zone"], (3.0, 0.0)))
        for at in ((3.0, 3.0), (6.0, 0.0), (3.0, -3.0), (-3.0, 0.0)):
            self.assertTrue(inside(found["zone"], at), at)

    def test_a_stand_point_off_the_floor_gets_no_floor_and_says_why(self):
        self.assertEqual(people_floor.floor_of(flat, SIZE, 5.0, (0.0, 0.0), []), {"none": people_floor.OFF_STAND})
        self.assertEqual(people_floor.floor_of(lambda xs, zs: 2.0 * xs, SIZE, 0.0, (0.0, 0.0), []),
                         {"none": people_floor.STEEP_STAND})

    def test_a_small_room_keeps_an_eighth_of_its_size_clear_not_the_whole_margin(self):
        zone = people_floor.floor_of(flat, (4.0, 4.0), 0.0, (0.0, 0.0), [])["zone"]
        self.assertEqual((max(x for x, _ in zone), min(x for x, _ in zone)), (1.5, -1.5))

    def test_deep_water_is_not_floor(self):
        found = people_floor.floor_of(flat, SIZE, 0.0, (0.0, 0.0), [], deep=lambda xs, zs: xs > 3)
        self.assertLessEqual(max(x for x, _ in found["zone"]), 3.3)
        self.assertEqual(people_floor.floor_of(flat, SIZE, 0.0, (0.0, 0.0), [], deep=lambda xs, zs: xs < 3),
                         {"none": people_floor.DEEP_STAND})


class WriterTest(unittest.TestCase):
    BOX = {"west": 0, "north": 3}
    FIELD, INDOOR, BRIDGE, ZONED, WATER, FLOODED = range(1, 7)

    def test_only_outdoor_dry_land_rooms_without_an_owner_get_a_record(self):
        with tempfile.TemporaryDirectory() as folder:
            store_file = os.path.join(folder, "pieces.sqlite")
            self.tiny_world(store_file)
            said = []
            with mock.patch.object(people_floor, "hand_records", return_value={str(self.ZONED): {}}):
                people_floor.write(folder, store_file, said.append)
            with open(os.path.join(folder, people_floor.FILE), encoding="utf-8") as handle:
                rooms = json.load(handle)["rooms"]
            self.assertTrue(os.path.exists(os.path.join(folder, "people_floors.var")))
        self.assertEqual(list(rooms), [str(self.FIELD)])
        self.assertTrue(inside(rooms[str(self.FIELD)]["zone"], (0.0, 0.0)))
        self.assertIn(people_floor.DEEP_STAND, said[0])

    def tiny_world(self, store_file):
        land = np.zeros((32, 48), np.float32)
        runs = np.array([[row, 32, 16, 1] for row in range(32)], np.int32)
        water = np.full(32 * 16, 2.0, np.float32)
        dry = {"floor": 0.0, "sides": "OOOO", "core": [8, 16, 8, 16], "inset": [0, 0, 0, 0]}
        flooded = dict(dry, core=[36, 44, 8, 16])
        meta = {"box": self.BOX, "height_fine": {"file": "height_fine.bin", "codec": "zstd", "width": 48, "height": 32},
                "surface": {"water_sheet": {"file": "water_sheet.bin", "runs_count": len(runs), "points": len(water)}}}
        ids = (self.FIELD, self.INDOOR, self.BRIDGE, self.ZONED, self.WATER, self.FLOODED)
        heights = {str(rid): flooded if rid == self.FLOODED else dry for rid in ids}
        blobs = {"world.var": godot_variant.file_bytes(meta), "heights.var": godot_variant.file_bytes({"rooms": heights}),
                 "height_fine.bin": fineio.encode_fine(land), "water_sheet.bin": zlib.compress(land_codecs.encode_sheet(runs, water))}
        store = Store(store_file)
        try:
            with store.tx() as tx:
                for name, data in blobs.items():
                    tx.put_bytes(land_surface_pieces.kind("land"), name, data, "test")
                for rid in ids:
                    tx.put("room_fact", str(rid), {"id": rid, "indoor": rid == self.INDOOR, "bridge": rid == self.BRIDGE,
                                                   "sides": {"found": [], "hidden": []}}, "test")
                    tx.put("room.pm", str(rid), {"terrain": "WATER" if rid == self.WATER else "FIELD"}, "test")
        finally:
            store.close()


if __name__ == "__main__":
    unittest.main()
