"""Rules of the far rivers' drawing (bake/land/arda_rivers.py): the width comes from the river's size and never from TYPE, a stream's line never
breaks at its thinnest, and the warp's inverse brings a point back."""
import math
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from bake.land import arda_rivers as R  # noqa: E402
from bake.land.warp import WarpGrid  # noqa: E402

BOX = {"west": 0, "east": 39, "south": 0, "north": 39}


def line(x0, y0, x1, y1, n=30):
    return np.array([(x0 + (x1 - x0) * t / n, y0 + (y1 - y0) * t / n) for t in range(n + 1)])


class Orders(unittest.TestCase):
    def test_two_streams_meeting_make_the_river_below_one_order_up(self):
        main = line(0, 0, 10000, 0)
        a, b = line(3000, 5000, 3000, 0), line(6000, 5000, 6000, 0)
        out = R.order_segments(R.orient([main, a, b]))
        orders = {(k, f): o for k, f, _, o in out}
        self.assertEqual([o for k, _, _, o in out if k == 0], [1, 2, 2])
        self.assertEqual(orders[(1, 0)], 1)

    def test_a_line_digitised_from_its_mouth_is_turned(self):
        main = line(0, 0, 10000, 0)
        trib = line(3000, 0, 3000, 5000)          # starts on the main line
        self.assertEqual(R.orient([main, trib])[1][0][1], 5000)

    def test_width_grows_with_order_and_the_named_are_widest(self):
        widths = [R.texels_of(o, False) for o in (1, 2, 3, 9)]
        self.assertEqual(widths, sorted(widths))
        self.assertGreaterEqual(R.texels_of(1, False), R.MIN_TEXELS)
        self.assertGreater(R.NAMED_TEXELS, max(widths))


class Drawing(unittest.TestCase):
    def test_thin_line_stays_connected_at_every_angle(self):
        for deg in range(0, 180, 7):
            a = math.radians(deg)
            pts = line(20 - 15 * math.cos(a), 20 - 15 * math.sin(a), 20 + 15 * math.cos(a), 20 + 15 * math.sin(a), 200)
            mask = R.coverage([pts], [R.MIN_TEXELS], BOX, 2) >= R.COVER_CLASS
            ys, xs = np.nonzero(mask)
            seen, todo = {(ys[0], xs[0])}, [(ys[0], xs[0])]
            while todo:
                y, x = todo.pop()
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                    n = (y + dy, x + dx)
                    if n not in seen and 0 <= n[0] < mask.shape[0] and 0 <= n[1] < mask.shape[1] and mask[n]:
                        seen.add(n)
                        todo.append(n)
            self.assertEqual(len(seen), int(mask.sum()), "angle %d" % deg)

    def test_coverage_is_partial_at_the_edge(self):
        cover = R.coverage([line(5, 20.13, 35, 20.13)], [2.0], BOX, 2)
        self.assertTrue(((cover > 0.05) & (cover < 0.95)).any())


class KeepsOffRooms(unittest.TestCase):
    def test_a_river_is_not_drawn_within_2_5_cells_of_a_room_and_is_whole_from_4(self):
        box = {"west": 0, "east": 59, "south": 0, "north": 19}
        cover = R.coverage([line(0, 10, 59, 10)], [2.0], box, 2)
        ramp = R.room_ramp(R.room_distance([(30, 10)], box, 2))
        mine = cover * ramp
        row = (box["north"] + 0.5 - 10) * 2
        along = lambda cells: mine[int(row), int((30 - box["west"] + 0.5 + cells) * 2)]
        self.assertEqual(along(0.0), 0.0)
        self.assertEqual(along(2.0), 0.0)
        self.assertGreater(along(3.2), 0.0)
        self.assertGreater(along(4.5), 0.9)
        self.assertGreater(cover[int(row), int((30 - box["west"] + 0.5 + 4.5) * 2)], 0.9)


class ClassEdge(unittest.TestCase):
    def test_the_classes_blue_is_graded_by_coverage_and_the_sea_stays(self):
        from PIL import Image
        cover = np.array([[0.0, 0.1, 0.3, 0.42, 1.0, 1.0]], np.float32)
        water = Image.fromarray(np.array([[0, 0, 0, 0, 0, 255]], np.uint8), "L")
        blue = np.asarray(R.grade_class(water, cover)).astype(int)[0]
        self.assertEqual(blue[0], 0)
        self.assertTrue(0 < blue[1] < blue[2] < 150, "an edge texel is graded and not yet a carved river")
        self.assertTrue(150 <= blue[3] < blue[4] == 200)
        self.assertEqual(blue[5], 255)


class Inverse(unittest.TestCase):
    def test_the_warp_grid_is_inverted(self):
        warp = lambda x, y: (x * 3.0 + 0.01 * y * y / 40 + 5, y * 2.0 - 0.02 * x * x / 40 + 7)
        grid = WarpGrid(warp, -10, 60, -10, 60)
        xs, ys = np.array([3.3, 40.1, 12.0]), np.array([8.8, 22.2, 55.5])
        u, v = zip(*[grid(x, y) for x, y in zip(xs, ys)])
        x, y = R.invert(grid, np.array(u), np.array(v))
        self.assertTrue(np.allclose(x, xs, atol=0.01) and np.allclose(y, ys, atol=0.01))

    def test_every_point_of_the_grid_comes_back_and_one_off_it_does_not(self):
        warp = lambda x, y: (x * 3.0 + 0.01 * y * y / 40 + 5, y * 2.0 - 0.02 * x * x / 40 + 7)
        grid = WarpGrid(warp, -10, 60, -10, 60)
        rng = np.random.default_rng(3)
        xs, ys = rng.uniform(-9, 59, 500), rng.uniform(-9, 59, 500)
        u, v = zip(*[grid(x, y) for x, y in zip(xs, ys)])
        x, y = R.invert(grid, np.array(u), np.array(v))
        self.assertTrue(np.allclose(x, xs, atol=0.01) and np.allclose(y, ys, atol=0.01))
        far_x, far_y = R.invert(grid, np.array([5000.0]), np.array([5000.0]))
        self.assertTrue(np.isnan(far_x[0]) and np.isnan(far_y[0]))


if __name__ == "__main__":
    unittest.main()
