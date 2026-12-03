"""bake/touched.py on small fixtures: the changed rooms, the grown rectangles, the tiles they meet (FEAT.163 step 3).

    python3 -m unittest tests.test_bake_touched
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "bake"))
import touched  # noqa: E402


def doc(**floors):
    return {"rooms": {r: {"floor": f, "core": [800 + 8 * int(r), 805 + 8 * int(r), 800, 805]} for r, f in floors.items()}}


class Touched(unittest.TestCase):
    def test_changed_rooms_by_millimetre(self):
        a, b = doc(**{"1": 5.0, "2": 6.0, "3": 7.0}), doc(**{"1": 5.0005, "2": 6.001, "3": 7.0})
        self.assertEqual(touched.changed_rooms(a, b), {"2"})

    def test_room_only_one_has(self):
        self.assertEqual(touched.changed_rooms(doc(**{"1": 1.0}), doc(**{"1": 1.0, "9": 2.0})), {"9"})

    def test_rects_grown_and_water_reach_whole(self):
        a, b = doc(**{"1": 5.0, "2": 6.0}), doc(**{"1": 5.5, "2": 6.0})
        water = {"reaches": [{"id": 1, "rooms": ["1"], "bbox": [100, 100, 200, 300]}, {"id": 2, "rooms": ["2"], "bbox": [0, 0, 5, 5]}]}
        rooms, rects = touched.touched_rects(a, b, water, margin=2)
        self.assertEqual(rooms, {"1"})
        self.assertEqual(sorted(rects), [(100 - 16, 200 + 16, 100 - 16, 300 + 16), (808 - 16, 813 + 16, 800 - 16, 805 + 16)])

    def test_reach_without_area_adds_none(self):
        water = {"reaches": [{"rooms": ["1"], "bbox": []}, {"rooms": ["2"]}]}
        self.assertEqual(touched.reach_rects(water, {"1", "2"}), [])

    def test_no_change_no_area(self):
        a = doc(**{"1": 5.0})
        self.assertEqual(touched.touched_rects(a, a), (set(), []))

    def test_surface_tiles_meet_through_the_overlap(self):
        # tiles of 2 cells (16 points), overlap 1 cell (8): a point at 30 is in the windows of tiles 1 (8..40) and 2 (24..56)
        rect = (30, 30, 30, 30)
        self.assertEqual(touched.surface_tiles([rect], 64, 64, 2, 1), {(1, 1), (1, 2), (2, 1), (2, 2)})
        self.assertEqual(touched.surface_tiles([(0, 0, 0, 0)], 64, 64, 2, 1), {(0, 0)})

    def test_planes_tiles_by_cells(self):
        box = {"west": 0, "north": 100}
        tiles = [(0, 15, 85, 100), (16, 31, 85, 100), (0, 15, 69, 84)]
        rect = (16 * 8 + 1, 16 * 8 + 3, 2, 4)           # cell x 16, y 100
        self.assertEqual(touched.planes_tiles([rect], tiles, box), [1])
        self.assertEqual(touched.planes_tiles([touched.grow(rect, 1)], tiles, box), [0, 1])


BOX = {"west": 0, "north": 100}


class MovedPlanes(unittest.TestCase):
    """FEAT.223 J5: moved room planes are touched too."""

    def test_planes_moved_by_tolerance(self):
        old = {"1": [1.0, 0.1, 0.2], "2": [2.0, 0.0, 0.0], "3": [3.0, 0.0, 0.0]}
        new = {"1": [1.0, 0.1, 0.2 + 5e-5], "2": [2.0, 0.0 + 2e-4, 0.0], "4": [1.0, 0.0, 0.0]}
        self.assertEqual(touched.moved_planes(old, new), {"2", "3", "4"})
        self.assertEqual(touched.moved_planes(old, old), set())

    def test_plane_rects_grown_and_missing_core(self):
        rects, missing = touched.plane_rects({"1", "9"}, {"1": [10, 20, 30, 40]})
        self.assertEqual(rects, [touched.grow((10, 20, 30, 40), touched.MARGIN_CELLS)])
        self.assertEqual(missing, ["9"])

    def test_reach_cells_as_points_round_trip(self):
        rect = touched.points_of([50, 49, 51, 50], BOX)
        self.assertEqual(touched.cells_of(rect, BOX), (50, 51, 49, 50))

    def test_reach_extra_rooms_and_grown_rects(self):
        import json
        import tempfile
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as handle:
            json.dump({"rooms": ["7", 8], "rects": [[50, 50, 50, 50]]}, handle)
        rooms, rects = touched.reach_extra(handle.name, BOX, margin=2)
        self.assertEqual(rooms, {"7", "8"})
        self.assertEqual(rects, [touched.grow(touched.points_of([50, 50, 50, 50], BOX), 2)])
        self.assertEqual(touched.reach_extra(None, BOX), (set(), []))


if __name__ == "__main__":
    unittest.main()
