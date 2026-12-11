"""The old ways of deciding which ground lies where are gone from the game (FEAT.290; principle 1): the land's ground kind is the bake's cover
map (cover.bin, bake/surface/cover_stage.py), drawn by cover_ground.gdshaderinc. Forbidden across src/ (ratchet 0):

  - any reader of paint_classes.bin (its forest, marsh, stony and brush weights were the rooms' terrains blurred by the bake, read as kinds);
  - a ground picture chosen by the land's noise zones (ground_surface.gdshaderinc's dry and lush swathes deciding the grass);
  - the brush and stony grounds the land laid by those weights.

    python3 -m unittest tests.test_cover_forbid
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORBIDDEN = {
    "a reader of paint_classes.bin": re.compile(r"paint_classes|land_paint_classes"),
    "a ground kind chosen by noise zones": re.compile(r"\bdryness\b|\bfloat dry\s*=|\bfloat lush\s*="),
    "the weights' brush and stony grounds": re.compile(r"\bgp\.brush\b|\bgp\.stony\b|\bbrush_share\b|\bstony_share\b"),
}


class NoOldCoverPath(unittest.TestCase):
    def test_the_game_decides_no_ground_kind(self):
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if not name.endswith((".gd", ".gdshader", ".gdshaderinc")):
                    continue
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        for why, pattern in FORBIDDEN.items():
                            if pattern.search(line):
                                found.append("%s:%d %s" % (os.path.relpath(path, ROOT), number, why))
        self.assertEqual(found, [], "the cover map (cover.bin) is the one source of the ground's kind")


if __name__ == "__main__":
    unittest.main()
