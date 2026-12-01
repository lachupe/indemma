"""No code in src/ picks a way-in's icon or piece from the land (FEAT.224 package 2): which piece stands at a way into a place is the
bake's (the edge's portal `piece`, DoorLook.piece_of(), from the room's facts it reads once in the edge bake). A line that sets an icon
or a piece and tests a terrain, a sky or rock on the same line is such a pick; there were two (SpaceEntries.place_side_doors() and
LocalSpaceRoot's side door, "cave" for TUNNEL/CAVERN rooms, else "hut"). Held at 0.

    python3 -m unittest tests.test_no_terrain_icon_picks
"""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Setting an icon or a piece: a dictionary's "icon"/"piece" key, or a variable named so.
SETS = re.compile(r'''\[\s*"(?:icon|piece)"\s*\]\s*=[^=]|"(?:icon|piece)"\s*:|\b(?:icon|piece)\s*(?::\s*\w+\s*)?=[^=]''')
# Testing the land: a terrain, its dug kinds, the sky, rock.
LAND = re.compile(r'''TUNNEL|CAVERN|terrain_of\(|"terrain"|sky_of\(|UNDERGROUND|under_rock''')
ALLOWED = 0


def picks(root=ROOT):
    found = []
    for path in glob.glob(os.path.join(root, "src", "**", "*.gd"), recursive=True):
        with open(path, encoding="utf-8") as handle:
            for number, line in enumerate(handle, 1):
                code = line.split("#", 1)[0]
                if SETS.search(code) and LAND.search(code):
                    found.append("%s:%d: %s" % (os.path.relpath(path, root), number, line.strip()))
    return found


class NoTerrainIconPicks(unittest.TestCase):
    def test_no_icon_from_the_land(self):
        found = picks()
        self.assertLessEqual(len(found), ALLOWED, "the bake picks the way-in piece (portal `piece`); read it:\n" + "\n".join(found))

    def test_the_rule_sees_a_pick(self):
        made = 'shown["icon"] = "cave" if layout.terrain_of(member) in ["TUNNEL", "CAVERN"] else "hut"'
        self.assertTrue(SETS.search(made) and LAND.search(made))
        self.assertFalse(SETS.search('var dug: bool = terrain == "CAVERN"') and LAND.search('var dug: bool = terrain == "CAVERN"'))


if __name__ == "__main__":
    unittest.main()
