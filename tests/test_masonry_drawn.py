"""FIX.816 step 2, the drawn check of room.masonry: every room the baked cave shell draws (data/world/cave_shell.bin, each frame's `forms`) is
drawn in the form the owner recorded for it (found.json `facts.masonry`, MasonryRule.drawer()), or in the hand's (data/cave_shell_pilot.json
`finish`). Reads the baked world: red until the package's bake has written the forms.

    python3 -m unittest tests.test_masonry_drawn
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.cave_shell import masonry  # noqa: E402
from bake.shared import paths  # noqa: E402
from bake.tiles import pack  # noqa: E402

SHELL = os.path.join(ROOT, "data", "world", "cave_shell.bin")


class Drawn(unittest.TestCase):
    def test_every_drawn_room_wears_the_owners_form(self):
        header = pack.read_store(SHELL)[0]
        frames = header.get("frames") or {}
        self.assertTrue(frames and all("forms" in row for row in frames.values()),
                        "data/world/cave_shell.bin has no `forms` per frame: the bake before FIX.816 (waits for the bake)")
        with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
            hand = {k: f for f, ids in (json.load(handle).get("finish") or {}).items() for k in ids}
        form = masonry.forms(paths.map_path())
        wrong = sorted("%s %s: drawn %s, the owner %s" % (frame, k, drawn, form(k)) for frame, row in frames.items()
                       for k, drawn in row["forms"].items() if drawn != hand.get(k, form(k)))
        self.assertEqual(wrong, [], "%d rooms drawn in another form than the owner's: %s" % (len(wrong), wrong[:10]))


if __name__ == "__main__":
    unittest.main()
