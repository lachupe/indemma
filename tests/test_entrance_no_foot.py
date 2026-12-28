"""The game lays no foot of rock under a way-in (entrance) model (B3 step 2c; principle 1, ratchet 0).

The bake seats every way-in model on the final land (mouth_seats.json `entrances`) or leaves it deliberately unseated
(`entrance_unseated`, to the game's plain spot). Either way the game never raises a plinth under it: ModelFooting.add_foot() is
called only in model_footing.gd, which never foots a way-in model (add_foot() asserts it at run time). Forbidden across the tree:
add_foot() called from any other file. A waymark or a thicket gets none from seat() either, row or none (FIX.1304: the bake seats
them, bake/planes/small_seats.py), and LocalSpaceRoot.build_foot() is gone. (No check of the owner's wording: tests guard rules, not a source file's text.)

    python3 -m unittest tests.test_entrance_no_foot
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CALL = re.compile(r"(?<![.\w])add_foot\(|ModelFooting\.add_foot\(")
OWNER = "src/runtime/world/model_footing.gd"


def calls():
    found = []
    for top in ("src", "tools", "tests", "bake"):
        for base, _dirs, files in os.walk(os.path.join(ROOT, top)):
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        code = line.split("#", 1)[0]
                        if CALL.search(code) and "func add_foot" not in code:
                            found.append((rel, number, code.strip()))
    return found


class EntranceNoFoot(unittest.TestCase):
    def test_only_model_footing_lays_a_foot(self):
        elsewhere = ["%s:%d %s" % c for c in calls() if c[0] != OWNER]
        self.assertEqual(elsewhere, [], "Only ModelFooting lays a foot, and never under a way-in model:\n" + "\n".join(elsewhere))

    def test_no_foot_of_the_space_roots_own(self):
        with open(os.path.join(ROOT, "src/runtime/world/local_space_root.gd"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertNotIn("build_foot", text)
        self.assertNotIn("Placement.FOOT", text)

    def test_no_foot_under_a_waymark_or_a_thicket(self):
        with open(os.path.join(ROOT, OWNER), encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn('const MARKERS: Array[String] = [PortalIcon.WAYMARK, "thicket"]', text)
        self.assertIn("where.no_foot = marker or ", text)
        self.assertIn("if foot > 0.0 and not marker and ", text)


if __name__ == "__main__":
    unittest.main()
