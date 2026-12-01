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


def ledge(x, z, rooms=("1", "2")):
    return {"rooms": list(rooms), "course": [[x, 0.0, z], [x + 4.0, 1.0, z + 4.0]]}


class PlanesAndLedges(unittest.TestCase):
    """FEAT.223 J5: moved room planes and changed ledge courses are touched too."""

    def test_planes_moved_by_tolerance(self):
        old = {"1": [1.0, 0.1, 0.2], "2": [2.0, 0.0, 0.0], "3": [3.0, 0.0, 0.0]}
        new = {"1": [1.0, 0.1, 0.2 + 5e-5], "2": [2.0, 0.0 + 2e-4, 0.0], "4": [1.0, 0.0, 0.0]}
        self.assertEqual(touched.moved_planes(old, new), {"2", "3", "4"})
        self.assertEqual(touched.moved_planes(old, old), set())

    def test_plane_rects_grown_and_missing_core(self):
        rects, missing = touched.plane_rects({"1", "9"}, {"1": [10, 20, 30, 40]})
        self.assertEqual(rects, [touched.grow((10, 20, 30, 40), touched.MARGIN_CELLS)])
        self.assertEqual(missing, ["9"])

    def test_ledge_courses_added_removed_moved(self):
        a = {"ledges": [ledge(800.0, -800.0), ledge(1600.0, -800.0, ("3", "4"))]}
        self.assertEqual(touched.ledge_rects(a, a, BOX), [])
        added = {"ledges": a["ledges"] + [ledge(2400.0, -800.0)]}
        self.assertEqual(len(touched.ledge_rects(a, added, BOX)), 1)
        self.assertEqual(len(touched.ledge_rects(added, a, BOX)), 1)       # removed
        moved = {"ledges": [ledge(800.0, -800.0), ledge(1600.0, -792.0, ("3", "4"))]}
        self.assertEqual(len(touched.ledge_rects(a, moved, BOX)), 2)        # where it was and where it is
        self.assertEqual(len(touched.ledge_rects(None, a, BOX)), 2)

    def test_ledge_rect_in_fine_points(self):
        (i0, i1, j0, j1), = touched.ledge_rects({"ledges": []}, {"ledges": [ledge(800.0, -800.0)]}, BOX, margin=0)
        # x 800 = cell 50 east -> point (50.5)*8-0.5 = 403.5; z -800 = cell 50 north -> row (100.5-50)*8-0.5 = 403.5
        self.assertTrue(i0 <= 403 <= i1 and j0 <= 403 <= j1 and i1 - i0 < 10)

    def test_stage_two_touched_is_stage_one_plus_the_ledges(self):
        stage1 = {"rooms": ["1"], "rects": [[1, 2, 3, 4]]}
        same = {"ledges": [ledge(800.0, -800.0)]}
        self.assertEqual(touched.stage2_touched(stage1, same, same, BOX)["rects"], [[1, 2, 3, 4]])
        more = {"ledges": same["ledges"] + [ledge(1600.0, -800.0)]}
        self.assertEqual(len(touched.stage2_touched(stage1, same, more, BOX)["rects"]), 2)
        self.assertEqual(stage1["rects"], [[1, 2, 3, 4]])

    def test_stage_two_against_its_own_stage_one_is_every_notch(self):
        both = {"ledges": [ledge(800.0, -800.0), ledge(1600.0, -800.0, ("3", "4"))]}
        doc = touched.notches_touched(both, BOX)
        self.assertEqual(len(doc["rects"]), 2)
        (i0, i1, _, _), = touched.ledge_rects(None, {"ledges": both["ledges"][:1]}, BOX, margin=0)
        self.assertEqual(doc["rects"][0][0], i0 - touched.NOTCH_MARGIN_CELLS * touched.FINE)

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
