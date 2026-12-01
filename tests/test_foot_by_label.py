"""A foot of rock is told apart by its label, never by its node's name (FIX.665; principle 1, ratchet 0).

The foot of rock ModelFooting.add_foot() lays under a model is the piece labelled Placement.FOOT, read by Placement.is_foot() (the
label PortalIcon.add_piece() keeps in the piece's meta). Godot renames a node whose name is already taken, so a model piece of its own
named "Foot" (a waymark's base, a dark tower's ground storey) left the rock foot under it renamed: read as part of the model, its bottom
stood 2.8 under the stone (the rivendell-2 waymark at 7488 W, entrances_smoke's door under the land). Forbidden across src/, tests/ and
tools/: comparing a piece's `name` with "Foot", and a piece of a model labelled "Foot" other than through Placement.FOOT.

    python3 -m unittest tests.test_foot_by_label
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORBIDDEN = {
    "a foot told by its node's name": re.compile(r"\.name\s*[!=]=\s*&?\"Foot\"|\.name\)\.begins_with\(\"Foot\"\)"),
    "a piece labelled \"Foot\" by hand": re.compile(r"add_piece\([^#\n]*,\s*\"Foot\"\s*\)"),
}


class FootByLabel(unittest.TestCase):
    def test_no_foot_by_name(self):
        found = []
        for top in ("src", "tests", "tools"):
            for base, _dirs, files in os.walk(os.path.join(ROOT, top)):
                for name in files:
                    if not name.endswith(".gd"):
                        continue
                    path = os.path.join(base, name)
                    rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                    with open(path, encoding="utf-8") as handle:
                        for number, line in enumerate(handle, 1):
                            for what, pattern in FORBIDDEN.items():
                                if pattern.search(line):
                                    found.append("%s:%d %s: %s" % (rel, number, what, line.strip()))
        self.assertEqual(found, [], "Tell a foot of rock by Placement.is_foot() and label it Placement.FOOT:\n" + "\n".join(found))


if __name__ == "__main__":
    unittest.main()
