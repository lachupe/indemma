"""The mountains' field by block (FEAT.517, the bake's reshaping round 2): bake/mountain.py MountainField.build() by block, with a halo, gives
the whole window's bytes (field and report); with the pits' halo cut short the bounds send a block to a wider window, never to other
bytes; a primed bake store gives after an edit the bytes an empty one gives, and reads back the blocks the edit did not reach.

    python3 -m unittest tests.test_mountain_blocks
"""
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake import mountain  # noqa: E402

BOX = {"west": 0, "east": 99, "south": 0, "north": 69}
T = 2


def fixture(seed=7):
    """A made-up range: ridges and hollows of land, mountain rooms in rows with walks between them, a river and a lake."""
    rng = np.random.default_rng(seed)
    rows, cols = (BOX["north"] - BOX["south"] + 1) * T, (BOX["east"] - BOX["west"] + 1) * T
    yy, xx = np.mgrid[0:rows, 0:cols].astype(np.float64)
    coarse = 20.0 + 70.0 * np.exp(-((xx - 90) ** 2 + (yy - 60) ** 2) / 900.0) + 50.0 * np.exp(-((xx - 150) ** 2 + (yy - 90) ** 2) / 500.0)
    coarse += 6.0 * np.sin(xx / 5.0) * np.cos(yy / 7.0) + rng.normal(0.0, 1.5, coarse.shape)
    coarse = coarse.astype(np.float32)
    water = np.zeros_like(coarse)
    water[100:112, 20:60] = 1.0
    rooms, walks, rivers = [], [], []
    for x in range(20, 90, 3):
        for y in range(15, 60, 6):
            cx, cy = int((x - BOX["west"]) * T), int((BOX["north"] - y) * T)
            floor = float(coarse[min(max(cy, 0), rows - 1), min(max(cx, 0), cols - 1)])
            rooms.append(((x - 0.5, y - 0.5, 1.0, 1.0), "MOUNTAINS" if (x + y) % 2 else "HILLS", floor))
            if x > 20:
                walks.append(((x - 3.0, float(y)), (float(x), float(y))))
    for x in range(10, 30):
        rect = (x - 0.5, 14.5, 1.0, 1.0)
        rooms.append((rect, "WATER", 18.0))
        rivers.append((rect, 18.0, str(9000 + x)))
    rooms.append(((40.5, 15.5, 2.0, 2.0), "SHALLOW", 19.0))
    return coarse, water, rooms, walks, rivers


def build(coarse, water, rooms, walks, rivers, **extra):
    return mountain.MountainField.build(BOX, coarse, water, rooms, T, say=lambda m: None, walks=walks, kept=[(60.5, 30.5, 1.0, 1.0)],
                                        rivers=rivers, **extra)


def same(a, b):
    (fa, ra), (fb, rb) = a, b
    plain = lambda r: {k: v for k, v in r.items() if "seconds" not in k and k != "blocks"}     # noqa: E731
    return (fa.relief.tobytes() == fb.relief.tobytes() and fa.share.tobytes() == fb.share.tobytes() and plain(ra) == plain(rb))


class Blocks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.inputs = fixture()
        cls.whole = build(*cls.inputs)

    def test_the_fixture_has_mountains_and_pits(self):
        field, report = self.whole
        self.assertGreater(float(np.abs(field.relief).max()), 5.0)
        self.assertGreater(report["points_unpitted"], 0, "the pits' rule has hollows to fill")

    def test_blocks_give_the_whole_window_s_bytes(self):
        for size in (96, 160):
            self.assertTrue(same(build(*self.inputs, block=size), self.whole), "block %d" % size)

    def test_a_short_pit_halo_widens_never_changes(self):
        with mock.patch.object(mountain, "PIT_HALOS", (1, 3)):
            self.assertTrue(same(build(*self.inputs, block=96), self.whole))

    def test_a_primed_store_gives_an_empty_store_s_bytes_after_an_edit(self):
        from bake.store import Store
        coarse, water, rooms, walks, rivers = self.inputs
        edited = list(rooms)
        rect, terrain, floor = edited[5]
        edited[5] = (rect, terrain, floor + 3.0)
        land = coarse.copy()
        land[100:104, 40:44] += 3.0
        with tempfile.TemporaryDirectory() as folder:
            warm = Store(os.path.join(folder, "warm.sqlite"))
            first = build(coarse, water, rooms, walks, rivers, pieces={"store": warm}, block=96)
            self.assertTrue(same(first, self.whole))
            again = build(coarse, water, rooms, walks, rivers, pieces={"store": warm}, block=96)
            self.assertTrue(same(again, self.whole))
            self.assertEqual(again[1]["blocks"]["made"], 0, again[1]["blocks"])
            inc = build(land, water, edited, walks, rivers, pieces={"store": warm}, block=96)
            empty = Store(os.path.join(folder, "cold.sqlite"))
            cold = build(land, water, edited, walks, rivers, pieces={"store": empty}, block=96)
            warm.close()
            empty.close()
            self.assertTrue(same(inc, cold))
            self.assertTrue(same(inc, build(land, water, edited, walks, rivers)))
            self.assertGreater(inc[1]["blocks"]["read_back"], 0, inc[1]["blocks"])
            self.assertGreater(inc[1]["blocks"]["made"], 0, inc[1]["blocks"])


if __name__ == "__main__":
    unittest.main()
