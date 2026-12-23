import json
import os
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
from bake.shared import surface_rank as sr  # noqa: E402
import gen_surface_rank  # noqa: E402

ALLOW = ROOT / "tests" / "surface_offset_allow.json"
GD_CONST = re.compile(r"^\s*const\s+([A-Z][A-Z0-9_]*)\s*(?::\s*(\w+))?\s*:?=\s*(.+)$")
PY_COPY = re.compile(r"^(LAND_UNDER|UNDER_ROOM|EASE_LIFT|EASE_OVER_LAND)\s*=\s*-?[0-9.]")
WORDS = {"LIFT", "UNDER"}


def gd_offsets():
    found = set()
    for top in ("src", "bake", "tools/found_gd"):
        for path in sorted((ROOT / top).rglob("*.gd")):
            for line in path.read_text(encoding="utf-8").splitlines():
                m = GD_CONST.match(line)
                if not m or not WORDS & set(m.group(1).split("_")):
                    continue
                kind, value = m.group(2), m.group(3).strip()
                if kind == "float" or (kind is None and re.match(r"^(-?[0-9(]|[A-Z])", value)):
                    found.add("%s %s" % (path.relative_to(ROOT).as_posix(), m.group(1)))
    return found


def py_copies():
    found = set()
    for top in ("bake", "tools", "tests"):
        for path in sorted((ROOT / top).rglob("*.py")):
            for line in path.read_text(encoding="utf-8").splitlines():
                m = PY_COPY.match(line)
                if m:
                    found.add("%s %s" % (path.relative_to(ROOT).as_posix(), m.group(1)))
    return found


class SurfaceRankTest(unittest.TestCase):
    def test_the_game_copy_is_what_the_owner_makes(self):
        have = (ROOT / "src" / "shared" / "map" / "height" / "surface_rank.gd").read_text(encoding="utf-8")
        self.assertEqual(have, gen_surface_rank.godot_source(), "run tools/gen_surface_rank.py")

    def test_every_layer_is_on_one_rank_of_one_step(self):
        names = [name for name, _ in sr.LAYERS]
        self.assertEqual(len(names), len(set(names)))
        self.assertEqual([name for name, rank in sr.LAYERS if rank is None], ["land"])
        for name, rank in sr.LAYERS:
            if rank is not None:
                self.assertIsInstance(rank, int, name)
                self.assertAlmostEqual(sr.offset(name), rank * sr.STEP)
        self.assertEqual(sr.offset("land"), -sr.LAND_UNDER)
        self.assertGreater(sr.LAND_UNDER, max(-r * sr.STEP for _, r in sr.LAYERS if r is not None))

    def test_a_foundation_lies_under_the_frame_land_and_the_floor(self):
        foundation = sr.offset("foundation")
        self.assertLessEqual(foundation, sr.offset("frame_land") - sr.STEP)
        self.assertLess(foundation, 0.0)
        self.assertEqual([name for name, rank in sr.LAYERS if rank == sr.RANKS["foundation"]], ["foundation"])

    def test_no_new_private_surface_offset(self):
        allow = json.loads(ALLOW.read_text(encoding="utf-8"))
        for key, reason in allow.items():
            self.assertTrue(reason.strip(), "%s has no reason" % key)
        found = gd_offsets() | py_copies()
        new = sorted(found - set(allow))
        self.assertEqual(new, [], "a private lift or under at a walked height: put it on a rank in bake/shared/surface_rank.py and read "
                         "SurfaceRank.offset(), or add it to %s with the reason it is no surface" % ALLOW.relative_to(ROOT))
        gone = sorted(set(allow) - found)
        self.assertEqual(gone, [], "gone from the tree: take them off %s" % ALLOW.relative_to(ROOT))


if __name__ == "__main__":
    unittest.main()
