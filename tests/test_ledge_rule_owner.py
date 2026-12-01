"""BAKE.19: the ledge stretch rule (the steepest a stretch between two lane points may rise) has one owner, GroundLedges.ledge_whole().
bake/steps/ledge_input.gd writes its verdict as each course's `whole`; the bake reads that and holds no steepness number of its own, so a
second copy (a constant, a literal grade in a stretch check) cannot return."""
import glob
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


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

    def test_the_gd_tools_hold_no_literal_grade(self):
        for parts in (("bake", "steps", "ledge_input.gd"), ("tools", "way_contact.gd")):
            self.assertNotRegex(text(*parts), r">\s*0\.8\s*\*", parts[-1])


if __name__ == "__main__":
    unittest.main()
