"""The vertical ways census's measures (bake/tools/vertical_ways_census.py, block B10) and the way records' geometry it reads (bake/ways/way_records.py) on
made-up plates, ways and shell tops: rules of the classifier, not the map's numbers.

    python3 -m pytest tests/test_vertical_ways_census.py
"""
# reads: world
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.tools import vertical_ways_census as V  # noqa: E402
from bake.ways import way_records as W  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402


class Geometry(unittest.TestCase):
    def test_the_shape_follows_the_spot(self):
        a = {"at": (1.0, 2.0), "footprint_off": [-1.0, -3.0, 1.0, 3.0], "arrow_off": [0.0, 3.0]}
        cell = W.RoomFrame((0.0, 0.0))
        self.assertEqual(W.piece_box("down", a, cell), (0.0, -1.0, 2.0, 5.0))
        self.assertEqual(W.arrow_spot(a, cell), (1.0, 5.0))
        self.assertIsNone(W.hole_box(a, cell))


class Neighbours(unittest.TestCase):
    def test_a_room_round_the_ways_room_is_no_neighbour(self):
        """FIX.930: a room whose rectangle holds the way's room's whole (the room drawn inside it) is no neighbour; one over part of it is."""
        room = (0.0, 0.0, 1.0, 1.0)
        self.assertTrue(V.holds((-1.0, -1.0, 3.0, 3.0), room))
        self.assertTrue(V.holds(room, room), "the same rectangle")
        self.assertFalse(V.holds((0.0, 0.8, 1.0, 1.0), room), "over part of it")


class Column(unittest.TestCase):
    def test_the_room_a_way_rises_into_over_it_is_no_neighbour(self):
        w = V.Rects.__new__(V.Rects)
        w.rect = {"20": ("f", 0.0, 0.0, 1.0, 1.0, 0), "21": ("f", 0.0, 0.0, 0.5, 1.0, 0), "22": ("f", 0.5, 0.0, 0.5, 1.0, 0),
                  "23": ("f", 1.0, 0.0, 1.0, 1.0, 0)}
        w.floor = {"20": 0.0, "21": 4.6, "22": 4.6, "23": 4.6}
        self.assertEqual(V.column_of(w, "20", "up", "21"), "21", "a level up, over part of this room")
        self.assertEqual(V.column_of(w, "21", "down", "20"), "20", "a level down, under it")
        self.assertIsNone(V.column_of(w, "20", "down", "21"), "a way down never leads into the floor above")
        self.assertIsNone(V.column_of(w, "20", "up", "23"), "beside this room, not over it")
        self.assertIsNone(V.column_of(w, "20", "up", ""), "no far room")


class ShellTops(unittest.TestCase):
    def view(self, top):
        v = np.array([(-5, top, -5), (5, top, -5), (5, top, 5), (-5, top, 5)], float)
        t = np.array([[0, 2, 1], [0, 3, 2]])
        return {C.FLOOR: (v, t)}

    def test_ground_top_found_over_the_point(self):
        C._boxes.clear()
        self.assertAlmostEqual(V.tops_over(self.view(0.9), 0.0, 0.0, 0.0), 0.9)
        self.assertIsNone(V.tops_over(self.view(0.9), 9.0, 0.0, 0.0))


class HiddenWays(unittest.TestCase):
    """The tiles hold a hidden way's place as rock; its arrow is drawn only once it is found, over its patch."""

    def slab(self, top, batch):
        v = np.array([(-5, top, -5), (5, top, -5), (5, top, 5), (-5, top, 5)], float)
        return {batch: (v, np.array([[0, 2, 1], [0, 3, 2]]))}

    def top(self, tiles, kept, way, hidden):
        C._boxes.clear()
        tops = []
        for known in V.arrow_states(way, hidden):
            patches = [(key, (-2.0, -2.0, 2.0, 2.0), view) for key, view in kept.items() if known(key)]
            tops.append(V.tops_over(V.shown_view(tiles, patches, 0.0, 0.0), 0.0, 0.0, 0.0))
        return max(t for t in tops if t is not None)

    def test_a_found_way_is_read_on_its_patch(self):
        rock = self.slab(3.0, C.RIM_CAP)
        self.assertAlmostEqual(self.top(rock, {"1:up": self.slab(0.0, C.FLOOR)}, "1:up", True), 0.0)

    def test_an_arrow_truly_in_the_rock_is_still_found(self):
        rock, open_floor = self.slab(3.0, C.RIM_CAP), self.slab(0.0, C.FLOOR)
        self.assertAlmostEqual(self.top(rock, {"1:up": self.slab(2.5, C.RIM_CAP)}, "1:up", True), 2.5, msg="the patch keeps rock over it")
        self.assertAlmostEqual(self.top(rock, {}, "1:up", True), 3.0, msg="no patch opens the tiles' rock")
        self.assertAlmostEqual(self.top(rock, {"2:up": open_floor}, "1:up", True), 3.0, msg="another way's patch leaves it in the rock while it alone is found")
        self.assertAlmostEqual(self.top(rock, {"1:up": open_floor}, "1:up", False), 3.0, msg="a shown way's arrow is drawn over the bare tiles")
        self.assertAlmostEqual(self.top(open_floor, {"2:up": self.slab(3.0, C.RIM_CAP)}, "1:up", False), 3.0, msg="a neighbour's patch buries it")


class Gate(unittest.TestCase):
    """The ceilings are rules (a count above one fails, a key the ratchet lacks allows none); the baked world is held to them below."""
    OUT = {"counts": {"opening_off_plate": 5, "arrow_buried": 2, "piece_into_neighbour": 0}, "holds_nowhere": 3}

    def test_over_names_only_counts_above_their_ceiling(self):
        held = {"opening_off_plate": 5, "arrow_buried": 1, "piece_into_neighbour": 0, "plate_nowhere": 3}
        self.assertEqual(V.over(self.OUT, held), [("arrow_buried", 2, 1)])

    def test_a_missing_key_allows_none(self):
        import json
        import tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump({"most": {"plate_nowhere": 4}}, f)
        try:
            held = V.ceilings(f.name)
        finally:
            os.unlink(f.name)
        self.assertEqual(held, {"opening_off_plate": 0, "arrow_buried": 0, "piece_into_neighbour": 0, "plate_nowhere": 4})
        self.assertEqual([k for k, _n, _m in V.over(self.OUT, held)], ["opening_off_plate", "arrow_buried"])

    def test_the_ratchet_names_every_gated_count(self):
        import json
        with open(V.RATCHET, encoding="utf-8") as handle:
            most = json.load(handle)["most"]
        self.assertEqual(sorted(k for k in V.GATED if k not in most), [])

    @unittest.skipUnless(os.path.exists(os.path.join(ROOT, "data", "world", "ways.json.gz"))
                         and os.path.exists(os.path.join(ROOT, "data", "world", "cave_shell.bin")), "no baked world here")
    def test_the_baked_world_holds_its_ceilings(self):
        # Report only (FIX.795 step 7: setting the ceilings as failing waits for the user's word; tests guard rules, not map
        # counts): a rise is printed, and `vertical_ways_census.py --gate` is the failing form once the user says so.
        # piece_into_neighbour fails (the ratchet's `fail`, FIX.930: a way's piece never sticks into a neighbour room; the count only falls).
        out = V.census(os.path.join(ROOT, "data", "world"))
        fail = V.failing()
        for k, n, most in V.over(out, V.ceilings()):
            print("%s: %s %d above the ceiling %d of tests/way_plate_ratchet.json" % ("FAIL" if k in fail else "WARNING", k, n, most))
        self.assertEqual([k for k, _n, _m in V.over(out, V.ceilings()) if k in fail], [])

    def test_the_failing_counts_are_gated_ones(self):
        self.assertTrue(V.failing() <= set(V.GATED))


if __name__ == "__main__":
    unittest.main()
