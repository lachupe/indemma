"""A trail cut on a ledge along a mountain side (FEAT.91 package 9; heights_hand.json kind `ledge`, the Redhorn Pass HS.42):
  - side_facts.ledge_facts(): a statement's `faces` sides are hand cliffs up by face_by_at_least, its `opens` sides hand cliffs down by
    drop_by_at_least held for `reach` (at most LEDGE_HELD_MOST); a statement missing its heights, reach or provenance gives none;
  - word_cliffs.held_of(): a fact's own `held` over the depth its height gives; a held fact's wall holds its fall that far;
  - the story solves no floor for a ledge but writes its row, held where its hand cliffs are made (the editor's mheight reads it);
  - the shipped HS.42: its rooms' faces and open sides only on closed sides (no walk, no death step).

    python3 -m unittest tests.test_ledge_trail
"""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.side_plan import side_facts as sf  # noqa: E402
from bake.planes import word_cliffs as wc  # noqa: E402
from bake.land import story  # noqa: E402

LEDGE = {"id": "HS.99", "kind": "ledge", "rooms": ["1", "2"], "faces": {"1": ["north"]}, "opens": {"1": ["south"], "2": ["east", "up"]},
         "face_by_at_least": 12.0, "drop_by_at_least": 18.0, "reach": 40.0, "reason": "a ledge", "author": "the user", "made": "2026-10-25"}


def written(*rows):
    fh = tempfile.NamedTemporaryFile("wt", suffix=".json", delete=False)
    json.dump({"statements": list(rows)}, fh)
    fh.close()
    return fh.name


class LedgeFacts(unittest.TestCase):
    def test_faces_and_open_sides(self):
        path = written(LEDGE)
        try:
            got = {(r, l): f for r, l, f in sf.ledge_facts(path)}
        finally:
            os.unlink(path)
        self.assertEqual(sorted(got), [("1", "n"), ("1", "s"), ("2", "e")])      # "up" is no compass side
        self.assertEqual((got[("1", "n")]["way"], got[("1", "n")]["height"], got[("1", "n")].get("held")), ("up", 12.0, None))
        self.assertEqual((got[("1", "s")]["way"], got[("1", "s")]["height"], got[("1", "s")]["held"]), ("down", 18.0, 40.0))
        self.assertEqual(got[("1", "s")]["source"], "hand")
        self.assertTrue(wc.strong(got[("1", "s")]) and wc.strong(got[("1", "n")]))   # cut by the word cliffs

    def test_refused_without_heights_or_provenance(self):
        for bad in (dict(LEDGE, reach=None), dict(LEDGE, drop_by_at_least=0), dict(LEDGE, author="")):
            path = written(bad)
            try:
                self.assertEqual(sf.ledge_facts(path), [])
            finally:
                os.unlink(path)
        path = written(dict(LEDGE, reach=500.0))
        try:
            self.assertEqual(max(f.get("held") or 0 for _r, _l, f in sf.ledge_facts(path)), sf.LEDGE_HELD_MOST)
        finally:
            os.unlink(path)

    def test_story_rows(self):
        # no floor solved for a ledge, but its row in heights.json `statements`: held where its hand cliffs are made (mheight reads it)
        path = written(LEDGE, dict(LEDGE, id="HS.98", reach=None), dict(LEDGE, id="HS.97", rooms=["1", "404"]))
        try:
            valid, rows = story.story_hand(path, {"1": {}, "2": {}})
        finally:
            os.unlink(path)
        self.assertEqual(valid, [])
        by = {r["id"]: r for r in rows}
        self.assertEqual((by["HS.99"]["held"], by["HS.99"]["why"], by["HS.99"]["cliffs"]), (True, "sides", 3))
        self.assertEqual((by["HS.98"]["held"], by["HS.98"]["why"]), (False, "malformed"))
        self.assertEqual((by["HS.97"]["held"], by["HS.97"]["why"]), (False, "no such room"))

    def test_held(self):
        self.assertEqual(wc.held_of({"height": 10.0}), wc.depth_of(10.0))
        self.assertEqual(wc.held_of({"height": 18.0, "held": 40.0}), 40.0)
        lift = wc.fin_lift(np.array([0.0, 30.0, 39.0, 45.0]), 18.0, 40.0, None)
        self.assertEqual(list(lift[:3]), [18.0, 18.0, 18.0])                    # the fall held 40 units out from the side
        self.assertLess(float(lift[3]), 18.0)


class Shipped(unittest.TestCase):
    def test_hs40_on_closed_sides(self):
        from bake.inputs import pandora_survey
        from bake.shared import paths as store_paths
        path = store_paths.map_path()
        if not os.path.exists(path):
            self.skipTest("no map here")
        mm = pandora_survey.load_mmapper(path)
        rows = [r for r in sf.hand_layers.statements(sf.hand_layers.path_of("heights")) if r.get("kind") == "ledge"]
        self.assertTrue(any(r["id"] == "HS.42" for r in rows))
        for room, letter, _f in sf.ledge_facts(sf.hand_layers.path_of("heights")):
            r = mm[int(room)]
            self.assertNotIn(letter, sf.walked_sides(r, mm) | sf.death_sides(r, mm), (room, letter))
            self.assertNotIn(letter, r["exs"], (room, letter))


if __name__ == "__main__":
    unittest.main()
