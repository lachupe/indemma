# tier: fast
import json
import os
import sys
import unittest
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402

from bake.far import land_shown  # noqa: E402

CASE = os.path.join(ROOT, "tests", "fixtures", "land_band.json")
BOX = {"west": 0, "east": 19, "south": 0, "north": 19}


def world_of(case):
    heights = {(x, y): h for x, y, h in case["heights"]}
    closed = {tuple(cell) for cell in case["closed"]}
    return {"seeds": {(x, y): [region, z, []] for x, y, region, z in case["seeds"]}, "voters": [tuple(c) for c in case["voters"]],
            "hills": {tuple(c) for c in case["hills"]}, "filler": case["filler"], "open": lambda cell, z: cell not in closed,
            "height": lambda cell: heights.get(cell, 0.0)}


def made(**more):
    held = {"seeds": [[5, 5, "wood", 0]], "voters": [], "hills": [], "closed": [], "heights": [], "filler": {"wood": {"band": 3}}}
    return world_of(dict(held, **more))


class Band(unittest.TestCase):
    def setUp(self):
        with open(CASE, encoding="utf-8") as handle:
            self.case = json.load(handle)

    def test_the_band_is_the_games(self):
        want = {(x, y): (d, region, z, tuple(seed), factor) for x, y, d, region, z, seed, factor in self.case["band"]}
        self.assertEqual(land_shown.band(world_of(self.case)), want)

    def test_the_shares_are_the_games(self):
        for row in self.case["keep"]:
            got = land_shown.keep_at(np.array([row["at"][0]]), np.array([row["at"][1]]), row["seed"], row["keep"], row["band"])
            self.assertAlmostEqual(float(got[0]), row["share"], 5)
        for row in self.case["miniature"]:
            got = land_shown.miniature_share(row["rect"], np.array([row["at"][0]]), np.array([row["at"][1]]))
            self.assertAlmostEqual(float(got[0]), row["share"], 5)

    def test_the_nearest_seed_lights_a_cell_within_its_band_and_no_room_is_lit(self):
        band = land_shown.band(made(seeds=[[5, 5, "wood", 0], [9, 5, "wood", 0]]))
        self.assertNotIn((5, 5), band)
        self.assertEqual(band[(6, 5)][3], (5, 5))
        self.assertEqual(band[(8, 5)][3], (9, 5))
        self.assertTrue(all(max(abs(x - sx), abs(y - sy)) == d <= 3 for (x, y), (d, _, _, (sx, sy), _) in band.items()))

    def test_a_voter_nearer_than_the_seed_keeps_the_cell_open_land(self):
        band = land_shown.band(made(voters=[[7, 5]]))
        self.assertNotIn((8, 5), band)
        self.assertIn((6, 5), band)

    def test_a_closed_cell_is_never_lit(self):
        self.assertNotIn((6, 5), land_shown.band(made(closed=[[6, 5]])))

    def test_steep_and_mountain_land_grows_no_wood_and_hilly_land_less(self):
        band = land_shown.band(made(heights=[[6, 5, 8.0], [3, 3, 71.0], [5, 8, 3.0]]))
        self.assertEqual(band[(6, 5)][4], 0.0)
        self.assertEqual(band[(3, 3)][4], 0.0)
        self.assertEqual(band[(5, 8)][4], land_shown.HILL_SHARE)
        self.assertEqual(band[(5, 4)][4], 1.0)


class Classes(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(4)
        self.classes = rng.integers(0, 40, (40, 40, 4), np.uint8)
        self.band = land_shown.band(made())

    def test_the_lit_band_only_raises_the_wood_of_its_own_dry_cells(self):
        self.classes[(19 - 5) * 2, 6 * 2, land_shown.WATER] = 255
        out = land_shown.forested(self.classes, self.band, {"wood": {"band": 3}}, BOX)
        self.assertTrue((out[..., 0] >= self.classes[..., 0]).all())
        self.assertTrue((out[..., 0] > self.classes[..., 0]).any())
        self.assertTrue(np.array_equal(out[..., 1:], self.classes[..., 1:]))
        self.assertEqual(out[28, 12, 0], self.classes[28, 12, 0])
        rows, columns = np.nonzero(out[..., 0] != self.classes[..., 0])
        self.assertLessEqual({(c // 2, 19 - r // 2) for r, c in zip(rows, columns, strict=True)}, set(self.band))

    def test_a_miniature_lays_its_own_ground_under_it_and_nothing_past_its_ring(self):
        foot = land_shown.Footprint("space:a", (7.5, 7.5, 2.0, 2.0), "FOREST")
        out = land_shown.with_miniature(self.classes, foot, BOX)
        inside = out[(19 - 9) * 2:(19 - 7) * 2, 8 * 2:10 * 2]
        self.assertTrue((inside[..., 0] == 255).all() and (inside[..., 1:3] == 0).all())
        self.assertTrue(np.array_equal(out[..., 3], self.classes[..., 3]))
        x0, y0, x1, y1 = land_shown.changed(self.classes, out)
        reach = land_shown.RING + land_shown.RING_WANDER
        self.assertGreaterEqual(x0, (7.5 - reach + 0.5) * 2 - 1)
        self.assertLessEqual(x1, (9.5 + reach + 0.5) * 2 + 1)
        self.assertGreaterEqual(y0, (19.5 - 9.5 - reach) * 2 - 1)
        self.assertLessEqual(y1, (19.5 - 7.5 + reach) * 2 + 1)

    def test_a_miniature_on_its_own_ground_changes_nothing(self):
        self.classes[..., :3] = 0
        foot = land_shown.Footprint("space:a", (7.5, 7.5, 2.0, 2.0), "FIELD")
        self.assertIsNone(land_shown.changed(self.classes, land_shown.with_miniature(self.classes, foot, BOX)))


class NearPoints(unittest.TestCase):
    def test_a_sheet_height_replaces_its_reachs_level_on_water_alone(self):
        runs = np.array([[1, 2, 3, 1], [2, 0, 2, 2]], np.int32)
        heads = np.array([[1, 3, 3, 1], [2, 0, 1, 2]], np.int32)
        level = land_shown.water_levels(runs, [{"id": 1, "level": 4.0}, {"id": 2, "level": 9.0}],
                                        (heads, np.array([3.5, np.nan, 7.0, 8.5], np.float16)), (4, 8))
        dry = land_shown.DRY
        self.assertEqual(level[1].tolist(), [dry, dry, 4.0, 3.5, 4.0, dry, dry, dry])
        self.assertEqual(level[2].tolist(), [8.5, 9.0] + [dry] * 6)

    def test_a_window_past_the_edge_holds_the_edges_height_no_cut_no_paint_and_no_water(self):
        box = {"west": 0, "east": 1, "south": 0, "north": 1}
        heights = np.arange(256, dtype=np.float16).reshape(16, 16)
        points = land_shown.Points(box, heights, np.full((16, 16), 3, np.uint8), np.full((16, 16, 2), 7, np.uint8), np.full((16, 16), 2.0, np.float32))
        height, cuts, paint, level = points.window(-1, -2, 2)
        self.assertEqual(height[0, 0], 0.0)
        self.assertEqual(height[0, 9], heights[0, 1])
        self.assertEqual(height[9, 9], heights[1, 1])
        self.assertEqual((cuts[7, 9], cuts[8, 7], cuts[8, 8]), (0, 0, 3))
        self.assertEqual(paint[7, 9].tolist(), [0, 255, 0, 0])
        self.assertEqual(paint[8, 8].tolist(), [7, 255, 0, 7])
        self.assertTrue((paint[:, 16:] == (255, 255, 0, 0)).all())
        self.assertEqual((level[8, 8], level[7, 8]), (2.0, land_shown.DRY))

    def test_painted_tiles_fill_their_own_points(self):
        block = np.arange(2 * 3 * 4, dtype=np.uint8).reshape(2, 3, 4)
        held = land_shown.painted({"1_3_2_5": zlib.compress(block.tobytes() + bytes(24))}, (4, 6))
        self.assertTrue(np.array_equal(held[1:3, 2:5], block[..., (0, 3)]))
        self.assertEqual(int(held.astype(int).sum()), int(block[..., (0, 3)].astype(int).sum()))


if __name__ == "__main__":
    unittest.main()
