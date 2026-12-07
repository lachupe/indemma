import os
import sqlite3
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "bake", "tools"))
import stage_twice  # noqa: E402

BOX = {"west": 0, "east": 9, "south": 0, "north": 9}


class NotchRects(unittest.TestCase):
    def test_a_course_gives_one_rectangle_a_lane_stretch_inside_the_grid(self):
        course = [[40.0, 0.0, -40.0], [48.0, 1.0, -40.0], [56.0, 2.0, -40.0], [64.0, 3.0, -40.0], [72.0, 4.0, -40.0]]
        rects = stage_twice.notch_rects([{"course": course}], BOX, 80, 80)
        self.assertEqual(len(rects), 2)
        for j0, j1, i0, i1 in rects:
            self.assertTrue(0 <= j0 < j1 <= 80 and 0 <= i0 < i1 <= 80)

    def test_a_course_with_no_lane_gives_none(self):
        self.assertEqual(stage_twice.notch_rects([{"course": [[0, 0, 0], [1, 0, 0], [2, 0, 0]]}, {}], BOX, 80, 80), [])


class StoreReport(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.folder.name, "pieces.sqlite")
        db = sqlite3.connect(self.path)
        db.execute("CREATE TABLE piece (kind TEXT, key TEXT, hash BLOB, value BLOB, seq INTEGER, by TEXT)")
        db.execute("CREATE TABLE step (name TEXT, code TEXT, seen INTEGER)")
        rows = [("planes.land.tile", "a", b"1"), ("planes.land.tile", "b", b"2"), ("planes.land.tile", "c", b"3"),
                ("planes.world.tile", "a", b"1"), ("planes.world.tile", "b", b"9"), ("planes.world.tile", "d", b"4"),
                ("planes.land.gone", "a", None), ("surface_tile", "a", b"1"), ("land.land.real.area", "x", b"5")]
        db.executemany("INSERT INTO piece VALUES (?, ?, ?, NULL, 1, 'test')", rows)
        db.executemany("INSERT INTO step VALUES (?, ?, 1)", [("planes.land", "k"), ("planes.world", "k")])
        db.commit()
        db.close()

    def tearDown(self):
        self.folder.cleanup()

    def test_a_kind_kept_once_a_stage_is_counted_piece_by_piece(self):
        lines = stage_twice.store_report(self.path)
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].split()[:9], ["planes.*.tile", "same", "1", "differ", "1", "land", "only", "1", "world"])
        self.assertIn("same code key", lines[0])

    def test_a_store_with_one_stage_only_says_so(self):
        db = sqlite3.connect(self.path)
        db.execute("DELETE FROM piece WHERE kind LIKE 'planes.world.%'")
        db.commit()
        db.close()
        self.assertEqual(len(stage_twice.store_report(self.path)), 1)
        self.assertIn("no kind", stage_twice.store_report(self.path)[0])


if __name__ == "__main__":
    unittest.main()
