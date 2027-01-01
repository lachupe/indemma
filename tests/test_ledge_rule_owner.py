"""BAKE.19: the ledge stretch rule (the steepest a stretch between two lane points may rise) has one owner, bake/ways/ledge_course.py
ledge_whole(). The bake holds no steepness number of its own, so a second copy (a constant, a literal grade in a stretch check) cannot return."""
import glob
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)


def text(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


class LedgeRuleOwner(unittest.TestCase):
    def test_the_bake_holds_no_copy(self):
        files = glob.glob(os.path.join(ROOT, "tools", "*.py")) + glob.glob(os.path.join(ROOT, "bake", "*.py"))
        for path in files:
            source = open(path, encoding="utf-8").read()
            self.assertNotRegex(source, r"LEDGE_STRETCH_MOST|NOTCH_GRADE_MOST|def ledge_whole\b", os.path.basename(path))
            # a lane stretch check by a grade literal: abs(b[1] - a[1]) > 0.8 * ...
            self.assertIsNone(re.search(r"abs\([^)]*\[1\][^)]*\[1\]\)\s*>\s*[0-9.]+\s*\*", source), os.path.basename(path))

    def test_the_godot_twin_holds_the_same_numbers(self):
        from bake.ways import ledge_course
        twin = text("tools", "found_gd", "ground", "ground_ledges.gd")
        for name, value in (("LEDGE_LANE_LONG", ledge_course.LANE_LONG),
                            ("LEDGE_OFF", ledge_course.LEDGE_OFF), ("LEDGE_STEP", ledge_course.STEP),
                            ("LEDGE_STRETCH_MOST", ledge_course.STRETCH_MOST), ("LEDGE_BAND_MOST", ledge_course.BAND_MOST),
                            ("LEDGE_BAND_STEP", ledge_course.BAND_STEP), ("LEDGE_BAND_LEAST", ledge_course.BAND_LEAST),
                            ("LEDGE_BAND_MARGIN", ledge_course.BAND_MARGIN), ("LEDGE_LANES_MOST", ledge_course.LANES_MOST),
                            ("LEDGE_END_IN", ledge_course.END_IN), ("LEDGE_BACK", ledge_course.BACK),
                            ("LEDGE_LANES_MORE", ledge_course.LANES_MORE), ("LEDGE_SHELF_OUT", ledge_course.SHELF_OUT),
                            ("LEDGE_BESIDE", ledge_course.BESIDE), ("LEDGE_JUT_MOST", ledge_course.JUT_MOST),
                            ("LEDGE_BACK_TOP", ledge_course.BACK_TOP), ("LEDGE_ON_LAND", ledge_course.ON_LAND), ("LEDGE_NEAR", ledge_course.NEAR),
                            ("LEDGE_FACE_STEP", ledge_course.FACE_STEP), ("LEDGE_LEVEL_ROUNDS", ledge_course.LEVEL_ROUNDS),
                            ("LEDGE_BURIED_MOST", ledge_course.BURIED_MOST), ("LEDGE_HANGING_MOST", ledge_course.HANGING_MOST)):
            found = re.search(r"^const %s: (?:float|int) = ([0-9.]+)$" % name, twin, re.M)
            self.assertIsNotNone(found, name)
            self.assertEqual(float(found.group(1)), float(value), name)
        behind = re.search(r"^const LEDGE_BEHIND: Array\[float\] = \[([^]]+)\]$", twin, re.M)
        self.assertEqual(tuple(float(n) for n in behind.group(1).split(",")), ledge_course.BEHIND)

    def test_the_drawn_shelf_holds_the_same_numbers(self):
        from bake.ways import ledge_course, ledge_shelf
        twin = text("src", "shared", "map", "ledge_shelf.gd")
        said = dict(re.findall(r"^const ([A-Z_]+): float = ([0-9.]+)$", twin, re.M))
        self.assertEqual({name: float(value) for name, value in said.items()},
                         {name: value for name, value in vars(ledge_shelf).items() if name.isupper()})
        self.assertAlmostEqual(ledge_shelf.STAND_OUT + ledge_course.LEDGE_OFF, ledge_course.BEHIND[-1])

    def test_the_gd_tools_hold_no_literal_grade(self):
        for parts in (("tools", "way_contact.gd"),):
            self.assertNotRegex(text(*parts), r">\s*0\.8\s*\*", parts[-1])


if __name__ == "__main__":
    unittest.main()
