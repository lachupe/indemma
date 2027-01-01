"""The floor people can stand on in one room (bake/people_floor.py, FEAT.768), on made-up ground."""
import json
import os
import sys
import tempfile
import types
import unittest
import zlib
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import people_floor
from bake.layout import baked_layout
from bake.play_zones import FIGURE_ROOM, area2, edge_distance, inside, simple
from bake.shared import fineio, godot_variant, land_codecs, land_surface_pieces, piece_runner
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
        self.assertEqual((max(x for x, _ in zone), min(x for x, _ in zone)), (6.0, -6.0))

    def test_deep_water_is_not_floor(self):
        found = people_floor.floor_of(flat, SIZE, 0.0, (0.0, 0.0), [], deep=lambda xs, zs: xs > 3)
        self.assertLessEqual(max(x for x, _ in found["zone"]), 3.3)
        self.assertEqual(people_floor.floor_of(flat, SIZE, 0.0, (0.0, 0.0), [], deep=lambda xs, zs: xs < 3),
                         {"none": people_floor.DEEP_STAND})


class HandSpotTest(unittest.TestCase):
    def test_the_hands_spot_is_east_and_north_and_the_floor_is_measured_from_there(self):
        stand = people_floor.stand_of({"at": [2.0, 5.0]})
        self.assertEqual((stand, people_floor.stand_of(None)), ((2.0, -5.0), (0.0, 0.0)))
        zone = people_floor.floor_of(lambda xs, zs: np.where(np.abs(zs) < 1.0, -6.0, 0.0), SIZE, 0.0, stand, [])["zone"]
        self.assertLess(max(z for _, z in zone), 0.0)


class RoomUnitsTest(unittest.TestCase):
    HALF_SIZE, ONE_AND_A_HALF, OBLONG = (8.0, 8.0), (24.0, 24.0), (16.0, 8.0)

    def test_a_room_of_any_size_gets_its_zone_in_sixteen_units_across(self):
        for size in (self.HALF_SIZE, self.ONE_AND_A_HALF, self.OBLONG):
            with self.subTest(size=size):
                found = people_floor.floor_of(lambda xs, zs, edge=size[0] / 4: np.where(xs > edge, -6.0, 0.0), size, 0.0, (-4.0, 0.0), [])
                xs, zs = zip(*found["zone"], strict=True)
                self.assertEqual(found["stand"], (-4.0, 0.0))
                self.assertTrue(inside(found["zone"], (-4.0, 0.0)))
                self.assertAlmostEqual(max(xs), 4.0, delta=1.0)
                margin = [min(MARGIN, side / 8) * 16 / side for side in size]
                self.assertAlmostEqual(min(xs), margin[0] - 8, delta=0.1)
                self.assertAlmostEqual(max(zs), 8 - margin[1], delta=0.1)
                self.assertAlmostEqual(min(zs), margin[1] - 8, delta=0.1)

    def test_the_way_points_are_in_room_units(self):
        open_side = {"targets": [1]}
        sides = {"found": [open_side, open_side, {}, {}]}
        self.assertEqual(people_floor.ways_of(sides, (0.0, 0.0), self.OBLONG), [(-8.0, 0.0), (0.0, -8.0)])


class WriterTest(unittest.TestCase):
    BOX = types.MappingProxyType({"west": 0, "north": 3})
    FIELD, INDOOR, BRIDGE, ZONED, WATER, FLOODED = range(1, 7)

    def test_only_outdoor_dry_land_rooms_without_an_owner_get_a_record(self):
        with tempfile.TemporaryDirectory() as folder:
            store_file = os.path.join(folder, "pieces.sqlite")
            self.tiny_world(store_file)
            said = []
            with mock.patch.object(people_floor, "hand_records", return_value={str(self.ZONED): {}}), \
                    mock.patch.object(people_floor.play_zones, "hand_rows", return_value=[]):
                people_floor.write(folder, store_file, said.append)
            with open(os.path.join(folder, people_floor.FILE), encoding="utf-8") as handle:
                rooms = json.load(handle)["rooms"]
            self.assertTrue(os.path.exists(os.path.join(folder, "people_floors.var")))
        self.assertEqual(list(rooms), [str(self.FIELD)])
        self.assertTrue(inside(rooms[str(self.FIELD)]["zone"], (0.0, 0.0)))
        self.assertIn(people_floor.DEEP_STAND, said[0])

    def test_the_record_is_in_the_units_of_the_room_as_it_is_drawn(self):
        for size, scale in (((0.5, 0.5), 1.0), ((1.5, 1.5), 1.0), ((1.0, 0.5), 1.0), ((1.0, 1.0), 0.5)):
            with self.subTest(size=size, scale=scale), tempfile.TemporaryDirectory() as folder:
                store_file = os.path.join(folder, "pieces.sqlite")
                self.tiny_world(store_file, size, scale)
                store = Store(store_file, create=False)
                try:
                    with mock.patch.object(people_floor, "hand_records", return_value={}):
                        zone = people_floor.records(store.reader())[0][str(self.FIELD)]["zone"]
                finally:
                    store.close()
                for axis, cells in enumerate(size):
                    across = cells * scale * 16
                    reach = 8 - min(MARGIN, across / 8) * 16 / across
                    self.assertAlmostEqual(max(point[axis] for point in zone), reach, delta=0.1)
                    self.assertAlmostEqual(min(point[axis] for point in zone), -reach, delta=0.1)

    def test_any_number_of_workers_gives_the_same_floors(self):
        def room(k):
            stand = (0.0, 7.9) if k % 9 == 0 else (0.0, 0.0)
            return people_floor.LandRoom(str(k), {}, (0.0, 0.0), lambda xs, zs: np.where(np.hypot(xs - k % 7, zs - 6.0) < 2.0, 9.0, 0.05 * xs), (16.0, 16.0 + k % 3),
                                         9.0 if k % 5 == 0 else 0.0, stand, [(8.0, 0.0)], None, False)

        got = []
        for workers in (1, 4):
            with mock.patch.object(people_floor, "land_rooms", return_value=map(room, range(60))), \
                    mock.patch.object(piece_runner, "workers_for", return_value=workers):
                rooms, none = people_floor.records(None)
            got.append((list(rooms.items()), sorted(none.items())))
        self.assertEqual(got[0], got[1])
        self.assertTrue(got[0][0] and got[0][1])

    def tiny_world(self, store_file, size=(1.0, 1.0), scale=1.0, neighbours=None):
        land = np.zeros((32, 48), np.float32)
        runs = np.array([[row, 32, 16, 1] for row in range(32)], np.int32)
        water = np.full(32 * 16, 2.0, np.float32)
        dry = {"floor": 0.0, "sides": "OOOO", "core": [8, 16, 8, 16], "inset": [0, 0, 0, 0]}
        flooded = dict(dry, core=[36, 44, 8, 16])
        meta = {"box": dict(self.BOX), "height_fine": {"file": "height_fine.bin", "codec": "zstd", "width": 48, "height": 32},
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
                    cell = {"x": 4.5 if rid == self.FLOODED else 1, "y": 2, "z": 0}
                    tx.put("room.pm", str(rid), dict(cell, terrain="WATER" if rid == self.WATER else "FIELD"), "test")
                layout = {"frames": {"frame_of": {}, "chain": {}}, "places": {"local": {}},
                          "rects": {"centres": {}, "sizes": {str(self.FIELD): list(size)}, "realised": {}},
                          "neighbours": {str(rid): [[], [], [], []] for rid in ids} | (neighbours or {})}
                baked_layout.put(tx, {"rooms": 0, "room_ids": [], "layout": layout, "meta": {}, "catalogue": {}, "room_rows": {}},
                                 "test")
                tx.put("baked_ground", str(self.FIELD), {"s": scale}, "test")
        finally:
            store.close()


if __name__ == "__main__":
    unittest.main()
