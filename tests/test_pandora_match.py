"""Checks tools/pandora_match.py on its made-up pair of maps: a split, a merge, a moved room, a sheet MMapper
draws elsewhere, an edited room, a river of twins, areas by traversal and by hand, a refused area, the keys.
Needs no map file; the real maps are checked by `tools/pandora_match.py --all --holdout`.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import contextlib
import io
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.inputs import pandora_match  # noqa: E402


class PandoraMatch(unittest.TestCase):
    def test_selftest(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            failures = pandora_match.selftest()
        self.assertEqual(failures, [], out.getvalue())
        self.assertIn("selftest: passed", out.getvalue())

    def test_same_maps_same_result(self):
        mm, pd, _ = pandora_match.synthetic()
        runs = [pandora_match.Matcher(pandora_match.Side(mm), pandora_match.Side(pd)).run() for _ in range(2)]
        self.assertEqual(runs[0].pd, runs[1].pd)
        self.assertEqual(runs[0].conf, runs[1].conf)

    def test_mask_follows_exits_past_area_labels_and_stops_at_anchor_source(self):
        rooms = {
            1: dict(name="Courtyard", desc="", area="Keep", terrain="CITY", exs={"e": [2]}),
            2: dict(name="Gatehouse", desc="", area="Keep", terrain="INDOORS", exs={"w": [1], "d": [3]}),
            3: dict(name="Cellar", desc="", area="Keep", terrain="INDOORS", exs={"u": [2], "e": [4]},
                    xf={"e": {"DOOR"}}),
            4: dict(name="Passage", desc="", area="Caves", terrain="CAVERN", exs={"w": [3], "u": [5]},
                    xf={"u": {"CLIMB"}}),
            5: dict(name="Gallery", desc="", area="", terrain="CAVERN", exs={"d": [4]}),
        }
        config = {"anchors": [{"from": 2, "exit": "d", "room": 3}]}
        areas = pandora_match.Areas(rooms, pandora_match.Side(rooms), {})

        mask, _ = areas.mask(config)

        self.assertEqual(set(mask), {3, 4, 5})

    def test_wilson(self):
        self.assertGreater(pandora_match.wilson(4000, 4000), 0.998)
        self.assertLess(pandora_match.wilson(99, 100), 0.99)
        self.assertEqual(pandora_match.wilson(0, 0), 0.0)


if __name__ == "__main__":
    unittest.main()
