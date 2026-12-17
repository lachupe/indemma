# tier: fast
# reads: world
import json
import os
import unittest

WORLD = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "world")


class EveryWorldFootprintHasItsLevel(unittest.TestCase):
    def test_the_bake_levelled_every_world_footprint(self):
        with open(os.path.join(WORLD, "planes_faces.json"), encoding="utf-8") as handle:
            report = json.load(handle)
        self.assertIn("footprint_levels", report, "the bake made no footprint levels (bake/planes/footprint_levels.py)")
        self.assertEqual(report["footprint_levels"]["unlevelled"], {}, "world footprints with no level: a bake defect")
        self.assertEqual(report["footprint_levels"]["left_off"], {}, "world footprints off their own level after the stamp: a bake defect")
        with open(os.path.join(WORLD, "heights.json"), encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces")
        self.assertTrue(spaces, "heights.json holds no `spaces` levels")
        self.assertEqual(sorted(report["footprint_levels"]["by"]), sorted(spaces))
        self.assertEqual([sid for sid, entry in sorted(spaces.items()) if not isinstance(entry.get("meets"), list)], [],
                         "spaces with no `meets` list (bake/planes/footprint_levels.py:meets)")


if __name__ == "__main__":
    unittest.main()
