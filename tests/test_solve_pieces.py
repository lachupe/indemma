"""bake/solve_pieces.py: the global solves' stored states as store pieces (FEAT.517 final merge, ADR 0260). Rules over made-up states:
what is put is what the next solve reads, exactly; a changed code key or none stored reads None (the cold solve); stage 2 reads stage 1's
where it has none."""
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import solve_pieces as sp  # noqa: E402
from bake.store import Store  # noqa: E402


class SolvePieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.tmp.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def test_first_solve_round_trip_and_code_key(self):
        self.assertIsNone(sp.load_first(self.store, code="c1"))
        first = {"5": 1.0 + 1 / 1024, "7": -3.25, "9": 0.1 + 0.2}
        sp.put_first(first, self.store, code="c1")
        self.assertEqual(sp.load_first(self.store, code="c1"), first)
        self.assertIsNone(sp.load_first(self.store, code="c2"))
        sp.put_first({"5": 2.0}, self.store, code="c1")        # a room gone is removed
        self.assertEqual(sp.load_first(self.store, code="c1"), {"5": 2.0})

    def test_planes_state_round_trip_and_base(self):
        col = {"11": 0, "3": 3}
        x = np.array([1.5, 0.1 + 0.2, -1e-10, 2.0, 0.0, 1 / 3])
        extra = {("ineq", "11", "3"): ({0: 1.0, 3: -1.0}, 0.05, 40.0), ("door", "3", 1, 0): ({4: 8.0}, 0.0, 50.0)}
        self.assertIsNone(sp.load_planes("planes.land", store=self.store, code="c"))
        sp.put_planes("planes.land", {"col": col, "x": x, "extra": extra}, self.store, code="c")
        got = sp.load_planes("planes.land", store=self.store, code="c")
        self.assertEqual(got["col"], col)
        self.assertEqual(got["x"].tobytes(), x.tobytes())
        self.assertEqual(got["extra"], extra)
        world = sp.load_planes("planes.world", "planes.land", store=self.store, code="c")
        self.assertEqual(world["x"].tobytes(), x.tobytes())
        self.assertIsNone(sp.load_planes("planes.world", store=self.store, code="c"))
        self.assertIsNone(sp.load_planes("planes.land", store=self.store, code="other"))

    def test_clear_forgets_every_state(self):
        sp.put_first({"1": 1.0}, self.store, code="c")
        sp.put_planes("planes.land", {"col": {"1": 0}, "x": np.zeros(3), "extra": {}}, self.store, code="c")
        self.assertEqual(sorted(sp.clear(self.store)), ["planes.land.solve", "solve_state.first"])
        self.assertIsNone(sp.load_first(self.store, code="c"))
        self.assertIsNone(sp.load_planes("planes.land", store=self.store, code="c"))


class CleanByDefault(unittest.TestCase):
    """The user: "we always start clean, from clean inputs": the stored solve states are read only in the trial mode --solve-states."""

    def test_the_planes_flags_carry_the_states_only_when_asked(self):
        import argparse
        from bake import tile_keep
        p = argparse.ArgumentParser()
        tile_keep.add_arguments(p)
        self.assertNotIn("--solve-states", tile_keep.planes_flags(p.parse_args(["--tile-pieces", "world"])))
        self.assertFalse(tile_keep.planes_keep_of(p.parse_args(["--tile-pieces", "land"]))["states"])
        self.assertIn("--solve-states", tile_keep.planes_flags(p.parse_args(["--tile-pieces", "world", "--solve-states"])))


if __name__ == "__main__":
    unittest.main()
