"""bake/shared/touched.py on small fixtures: grown rectangles and the planes tiles they meet (what the planes tiles' pieces read, FEAT.517), and
the old touched area's absence (the reshaping's final merge: no tolerance compare, no seal by a file's hash, no keep folder).

    python3 -m unittest tests.test_bake_touched
"""
import os
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from bake.shared import touched  # noqa: E402

BOX = {"west": 0, "north": 100}


def ledge(x, z, rooms=("1", "2")):
    return {"rooms": list(rooms), "course": [[x, 0.0, z], [x + 4.0, 1.0, z + 4.0]]}


class Rects(unittest.TestCase):
    def test_planes_tiles_by_cells(self):
        tiles = [(0, 15, 85, 100), (16, 31, 85, 100), (0, 15, 69, 84)]
        rect = (16 * 8 + 1, 16 * 8 + 3, 2, 4)           # cell x 16, y 100
        self.assertEqual(touched.planes_tiles([rect], tiles, BOX), [1])
        self.assertEqual(touched.planes_tiles([touched.grow(rect, 1)], tiles, BOX), [0, 1])

    def test_ledge_courses_added_removed_moved(self):
        a = {"ledges": [ledge(800.0, -800.0), ledge(1600.0, -800.0, ("3", "4"))]}
        self.assertEqual(touched.ledge_rects(a, a, BOX, 32), [])
        added = {"ledges": a["ledges"] + [ledge(2400.0, -800.0)]}
        self.assertEqual(len(touched.ledge_rects(a, added, BOX, 32)), 1)
        self.assertEqual(len(touched.ledge_rects(added, a, BOX, 32)), 1)       # removed
        self.assertEqual(len(touched.ledge_rects(None, a, BOX, 32)), 2)

    def test_ledge_rect_in_fine_points(self):
        (i0, i1, j0, j1), = touched.ledge_rects({"ledges": []}, {"ledges": [ledge(800.0, -800.0)]}, BOX, 0)
        self.assertTrue(i0 <= 403 <= i1 and j0 <= 403 <= j1 and i1 - i0 < 10)

    def test_cells_as_points_round_trip(self):
        rect = touched.points_of([50, 49, 51, 50], BOX)
        self.assertEqual(touched.cells_of(rect, BOX), (50, 51, 49, 50))


class NoOldKeep(unittest.TestCase):
    """The old keep path stays deleted: no tile is replayed by a tolerance compare, a touched-area file or a heights-sha seal."""
    OLD = re.compile(r"basis\.json|touched\.json|--touched\b|--planes-tiles(-from|-of)?\b|--surface-tiles(-from)?\b|PLANE_TOLERANCE|"
                     r"heights_sha|stale\.py heights-only|stale\.py reach\b")

    def test_no_bake_or_tool_file_uses_the_old_keep(self):
        found = []
        for folder in ("bake", "tools"):
            for base, _, files in os.walk(ROOT / folder):
                for name in files:
                    if name.endswith((".py", ".sh")):
                        path = Path(base) / name
                        if self.OLD.search(path.read_text(encoding="utf-8", errors="replace")):
                            found.append(str(path.relative_to(ROOT)))
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
