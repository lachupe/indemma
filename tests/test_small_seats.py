"""FIX.1304: the bake seats every waymark and thicket and lays the land for it (bake/planes/small_seats.py), on made-up land.

    python3 -m unittest tests.test_small_seats
"""
import os
import unittest

import numpy as np

from bake.planes import mouth_land as ml
from bake.planes import small_seats
from bake.shared.world_io import as_folder
from bake.verification import checks

N = 40
FOOT = np.zeros((N, N), bool)
FOOT[18:22, 18:22] = True
SPOTS = tuple(np.meshgrid(np.linspace(18.0, 21.0, 3), np.linspace(18.0, 21.0, 3), indexing="ij"))
DRY = np.zeros((N, N), bool)


def run(land, wet=DRY, keep=DRY):
    after, seat = small_seats.pad(land.astype(float), FOOT, SPOTS, wet, keep | wet)
    return after, seat, after - land


class Pad(unittest.TestCase):
    def test_flat(self):
        after, seat, delta = run(np.full((N, N), 5.0))
        self.assertEqual((seat, np.abs(delta).max()), (5.0, 0.0))

    def test_slope_is_cut_into_the_uphill_side(self):
        land = np.tile(np.arange(N) * 0.8, (N, 1))
        after, seat, delta = run(land)
        self.assertLess(np.ptp(after[FOOT]), 0.01)
        self.assertLessEqual(seat, land[FOOT].min() + small_seats.FILL + 0.01)
        self.assertGreater(-delta.min(), delta.max())
        self.assertLessEqual(np.abs(delta).max(), np.abs(delta[FOOT]).max() + 0.01)
        self.assertLessEqual(np.abs(np.diff(after, axis=1)).max(), 0.8 + small_seats.GRADE * small_seats.POINT + 0.01)

    def test_cliff_edge_is_not_filled(self):
        land = np.full((N, N), 20.0)
        land[:, 21:] = 0.0
        after, seat, delta = run(land)
        self.assertLessEqual(delta.max(), small_seats.FILL + 0.01)
        self.assertLessEqual(seat, after[FOOT].min() + 0.01)

    def test_water_stays(self):
        land = np.tile(np.arange(N) * 0.5, (N, 1))
        wet = np.zeros((N, N), bool)
        wet[:, :20] = True
        after, seat, delta = run(land, wet=wet)
        self.assertEqual(np.abs(delta[wet]).max(), 0.0)
        self.assertLessEqual(delta.max(), small_seats.FILL + 0.01)
        self.assertGreaterEqual(seat, land[wet].max())

    def test_a_way_passing_by_stays_and_no_step_is_left(self):
        land = np.tile(np.arange(N) * 0.8, (N, 1))
        way = np.zeros((N, N), bool)
        way[23:25, :] = True
        after, seat, delta = run(land, keep=way)
        self.assertEqual(np.abs(delta[way]).max(), 0.0)
        self.assertLessEqual(np.abs(np.diff(delta, axis=0)).max(), small_seats.GRADE * small_seats.POINT + 0.01)


class CliffSide(unittest.TestCase):
    def test_a_piece_at_a_cliff_s_edge_stands_further_in(self):
        box = {"west": 0.0, "north": 4.0, "east": 4.0, "south": 0.0}
        plate = {"c": [2.0, 2.0], "f": 0.0, "kind": "flat"}
        win = (0, 40, 0, 40)
        _ex, ny = np.meshgrid(np.arange(40), small_seats.north_cells(box, np.arange(40)))
        land = np.where(ny > 2.5, -30.0, 0.0)
        extra = small_seats.step_in(land, plate, "n", box, win, "waymark", True)
        self.assertGreater(extra, 0.0)
        self.assertGreater(small_seats.sample(land, small_seats.footprint(plate, "n", box, win, "waymark", True, extra)[1]).min(), -small_seats.FILL)


class LastStep(unittest.TestCase):
    SHAPE = (9 * small_seats.FINE, 9 * small_seats.FINE)

    def land(self):
        rows = small_seats.north_cells(BOX, np.arange(self.SHAPE[0]))
        foot = np.where(np.arange(self.SHAPE[1]) < 36, 70.94, 36.78)
        return np.where(rows[:, None] > 4.5, foot[None, :], 82.31)

    def row(self, core_from):
        land = self.land()
        edges = [{"a": "1", "dir_a": "north", "b": "2", "portal": {"face": "a", "piece": "waymark", "inside": False}}]
        core = [("1", (31, 41, core_from, core_from + 3))]
        return small_seats.lay(edges, {"1": {**PLATE, "f": 82.84}}, land, BOX, np.zeros(self.SHAPE, bool), core, [],
                               np.zeros(self.SHAPE, bool))["1:north"]

    def test_the_land_at_8464_north_is_level_only_past_the_old_steps(self):
        win = ml.window_of(PLATE, "n", BOX, 0.5)
        here = self.land()[win[0]:win[1], win[2]:win[3]]
        falls = [round(small_seats.fall(here, PLATE, "n", BOX, win, "waymark", False, extra), 1) for extra in (2.5, 3.0)]
        self.assertEqual(falls, [2.3, 0.0])

    def test_a_piece_over_a_cliff_s_foot_steps_on_until_it_stands_level(self):
        row = self.row(core_from=34)
        self.assertEqual((row["back"], row["rise"]), (3.0, round(82.31 - 82.84, 2)))

    def test_no_further_step_is_taken_into_the_room_s_core(self):
        self.assertEqual(self.row(core_from=32)["back"], max(small_seats.STEPS_IN))


class Rim(unittest.TestCase):
    """A pad's points are held by the check of the land to the step a laid footprint's rim may make (E21), so the laying holds them to it."""
    SHAPE = (9 * small_seats.FINE, 9 * small_seats.FINE)

    def laid(self, slope, drop):
        east = (small_seats.east_cells(BOX, np.arange(self.SHAPE[1])) - 4.0) * ml.CELL
        north = (small_seats.north_cells(BOX, np.arange(self.SHAPE[0])) - 4.5) * ml.CELL
        east, north = np.meshgrid(east, north)
        low = drop(east, north)
        land = np.where(low, 0.0, 10.0 + slope * np.clip(east, -3.0, 3.0))
        before = land.copy()
        edges = [{"a": "1", "dir_a": "north", "b": "2", "portal": {"face": "a", "piece": "waymark", "inside": False}}]
        row = small_seats.lay(edges, {"1": {**PLATE, "f": 10.0}}, land, BOX, low, [], [], np.zeros(self.SHAPE, bool))["1:north"]
        doc = {"laid": {"1:north": row["laid"]} if row["laid"] else {}}
        self.assertEqual(checks.mouth_rims([], doc, land, None), [])
        return row, land - before

    def test_no_pad_is_laid_where_every_step_would_leave_a_rim_over_a_cliff(self):
        row, moved = self.laid(0.8, lambda east, north: east > 2.5)
        self.assertEqual((row["laid"], row["raised"], row["cut"], np.abs(moved).max()), ("", 0.0, 0.0, 0.0))
        self.assertIn("rise", row)

    def test_a_piece_whose_pad_would_reach_a_cliff_stands_further_in(self):
        row, moved = self.laid(0.4, lambda east, north: north > 3.0)
        self.assertGreater(row["back"], 0.0)
        self.assertTrue(row["laid"])
        self.assertGreater(np.abs(moved).max(), 0.0)


class Rows(unittest.TestCase):
    def test_every_small_way_has_a_row_to_find(self):
        edges = [{"a": "1", "dir_a": "north", "b": "2", "portal": {"face": "a", "piece": "waymark", "inside": True}},
                 {"a": "3", "dir_a": "east", "portal": {"face": "a", "piece": "door", "by_space": {"s": {"piece": "thicket"}}}},
                 {"a": "4", "dir_a": "west", "portal": {"face": "a", "piece": "thicket", "model": "hand.glb"}},
                 {"a": "5", "dir_a": "up", "portal": {"face": "a", "piece": "waymark"}}]
        self.assertEqual(sorted(small_seats.ways_of(edges)), [("1", "north"), ("3", "east")])


BOX = {"west": 0.0, "north": 8.0, "east": 8.0, "south": 0.0}
PLATE = {"c": [4.0, 4.0], "middle": [4.0, 4.0], "f": 0.0, "kind": "flat"}


class Knobs(unittest.TestCase):
    SHAPE = (9 * small_seats.FINE, 9 * small_seats.FINE)

    def row(self, past=None, slope=0.0, wet=False, way=None, laid=None, plate=PLATE, sites=None, way_kind="portal", portal=None):
        ex = small_seats.east_cells(BOX, np.arange(self.SHAPE[1]))
        out = (ex - 4.0) * ml.CELL - ml.CELL / 2.0
        land = np.tile(np.where(out > (99.0 if past is None else past), -30.0, 0.0) - slope * out, (self.SHAPE[0], 1))
        edges = [{"kind": "drawn", "way_kind": way_kind, "key": "1:east|2:west", "a": "1", "dir_a": "east", "b": "2",
                  "portal": {"face": "a", **(portal or {})}}]
        corridors = [] if way is None else [["3", "4", 4.0, 0, 0, 0, 0, 0, [4.4, 3.0, way, 4.4, 5.0, way]]]
        return small_seats.knob_rows(edges, {"1:east": {"drawn": "knob"}}, {"1": plate} if plate else {}, land, BOX,
                                     np.full(self.SHAPE, wet), [], corridors, sites, laid)["1:east"]

    def test_a_knob_on_level_land_keeps_the_side(self):
        self.assertEqual(self.row(), {"piece": "knob", "inside": True, "back": small_seats.BACK})

    def test_a_knob_over_a_drop_stands_further_in(self):
        row = self.row(past=-1.0)
        self.assertGreater(row["back"], small_seats.BACK)
        self.assertLessEqual(row["back"], max(small_seats.STEPS_IN) + small_seats.BACK)

    def test_a_knob_with_no_place_says_why(self):
        building = {"sites": {"house": [{"entrances": [{"way": "1:east|2:west", "set_into": "building"}]}]}}
        taken = " ".join("%d:0-%d" % (j, self.SHAPE[1]) for j in range(self.SHAPE[0]))
        for why, given in (("no level step", {"slope": 0.5}), ("water under it", {"wet": True}), ("a walked way", {"way": 0.0}),
                           ("another seat", {"laid": {"9:north": taken}}), ("no plate", {"plate": None}),
                           ("a building's doorway", {"sites": building}), ("not a way to walk through", {"way_kind": "open"}),
                           ("a hand's front keeps its place", {"portal": {"hand_front": {"depth": 2.0}}}),
                           ("the room's standing spot", {"plate": {**PLATE, "part": [8.0, 8.0]}})):
            with self.subTest(why):
                self.assertEqual(self.row(**given).get("no_place"), why)

    def test_a_way_far_above_passes(self):
        self.assertNotIn("no_place", self.row(way=20.0))


class KnobMouth(unittest.TestCase):
    SHAPE = (9 * small_seats.FINE, 9 * small_seats.FINE)

    def laid(self, rise, at=(-6.0, -4.0)):
        ex = small_seats.east_cells(BOX, np.arange(self.SHAPE[1]))
        out = (ex - 4.0) * ml.CELL - ml.CELL / 2.0
        land = np.tile(np.where((out > at[0]) & (out < at[1]), rise, 0.0), (self.SHAPE[0], 1))
        edges = [{"kind": "drawn", "way_kind": "portal", "key": "1:east|2:west", "a": "1", "dir_a": "east", "b": "2", "portal": {"face": "a"}}]
        before = land.copy()
        row = small_seats.knob_rows(edges, {"1:east": {"drawn": "knob"}}, {"1": PLATE}, land, BOX, np.full(self.SHAPE, False), [], [], None, {})["1:east"]
        return row, before, land, out

    def test_the_land_before_the_opening_is_cut_to_the_sill(self):
        row, before, after, out = self.laid(0.8)
        self.assertEqual(row["back"], small_seats.BACK)
        self.assertGreater(float((before - after).max()), 0.7)
        self.assertLessEqual(float((after - before).max()), 0.0)
        rows = [int(run.split(":")[0]) for run in row["laid"].split()]
        self.assertTrue(rows)
        self.assertLess(float(after[min(rows), (out > -6.0) & (out < -4.0)].max()), 0.01)

    def test_level_land_is_left_as_it_is(self):
        row, before, after, _out = self.laid(0.0)
        self.assertNotIn("laid", row)
        np.testing.assert_array_equal(before, after)


class Baked(unittest.TestCase):
    def test_every_small_piece_of_a_baked_map_has_a_row(self):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "world")
        world = as_folder(path) if os.path.isdir(path) else None
        if world is None or not world.exists(ml.SEATS) or "markers" not in world.load(ml.SEATS):
            self.skipTest("no baked map with the markers table")
        ways = {"%s:%s" % key for key in small_seats.ways_of(ml.edges_of(world))}
        self.assertEqual(ways - set(world.load(ml.SEATS)["markers"]), set())

    def test_every_knob_of_rock_of_a_baked_map_has_a_seat_or_says_why(self):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "world")
        world = as_folder(path) if os.path.isdir(path) else None
        doc = world.load(ml.SEATS) if world is not None and world.exists(ml.SEATS) else {}
        if "markers" not in doc:
            self.skipTest("no baked map with the markers table")
        knobs = {key for key, row in doc.get("drawn", {}).items() if row.get("drawn") in small_seats.KNOBS}
        rows = doc["markers"]
        self.assertEqual({key for key in knobs if "back" not in rows.get(key, {}) and "no_place" not in rows.get(key, {})}, set())


if __name__ == "__main__":
    unittest.main()
