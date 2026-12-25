"""FIX.1682: the wall that closes a hidden gem leaf's opening is measured into the cut data (tools/gem_panel.py) and carried by the bake's leaves:
  - every swinging opening of the pieces the gem rows stand has a `panel` the file's own measure gives again (stale data goes red);
  - a panel's rect is its leaf's box, its source stretch is as wide, beside it and not over it, and its plane is no deeper than the leaf;
  - a sliding stone block is the wall's own faces and has none;
  - the bake ties the hut's panel to its exit with the leaf (socket_bed.part_leaves()), a made-up opening's too.

    python3 -m unittest tests.test_gem_panel
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_panel  # noqa: E402

from bake.sockets import socket_bed  # noqa: E402

USED = ("houses_small_cabin", "icons_castle_ruined_broken_road")
PANEL = {"axis": "z", "sign": 1, "plane": 1.0, "rect": [0.0, 1.0, 0.0, 2.0], "from": [1.0, 2.0], "band": [-0.3, 0.12]}
OPENING = {"kind": "from_wall", "nodes": [{"node": "leaf_x", "opening": "leaf_x", "hinge": [0, 0, 0], "turn": -80.0}], "panel": PANEL}


def registry():
    with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
        return json.load(handle)["pieces"]


def openings():
    for name in USED:
        piece = registry()[name]
        for key, opening in piece["gem"]["leaves"]["openings"].items():
            yield name, piece, key, opening


class PanelData(unittest.TestCase):
    def test_every_swinging_opening_has_the_measured_panel(self):
        seen = 0
        for name, piece, key, opening in openings():
            if not gem_panel.swinging(opening):
                continue
            path = os.path.join(ROOT, piece["path"].replace("res://", ""))
            got, why = gem_panel.measure(path, [n["node"] for n in opening["nodes"]])
            self.assertEqual(opening.get("panel"), got, "%s %s: %s" % (name, key, why))
            self.assertIsNotNone(got, "%s %s: %s" % (name, key, why))
            seen += 1
        self.assertGreaterEqual(seen, 3)

    def test_the_panel_stands_in_the_opening_and_is_lifted_from_beside_it(self):
        for name, _piece, key, opening in openings():
            panel = opening.get("panel")
            if panel is None:
                continue
            lo, hi, bottom, top = panel["rect"]
            a, b = panel["from"]
            self.assertAlmostEqual(b - a, hi - lo, 2, "%s %s: the stretch is as wide as the opening" % (name, key))
            self.assertTrue(b <= lo + 1e-6 or a >= hi - 1e-6, "%s %s: the stretch is beside the opening, not over it" % (name, key))
            self.assertGreater(top - bottom, 0.5)
            self.assertIn(panel["axis"], ("x", "z"))
            self.assertIn(panel["sign"], (1, -1))

    def test_a_sliding_block_has_none(self):
        stone = registry()["icons_castle_ruined_broken_road"]["gem"]["leaves"]["openings"]["15757 west"]
        self.assertFalse(gem_panel.swinging(stone))
        self.assertNotIn("panel", stone)

    def test_the_huts_panel_is_found(self):
        hut = registry()["houses_small_cabin"]["gem"]["leaves"]["openings"]["101065 east"]
        self.assertEqual(hut["panel"]["axis"], "z")
        self.assertEqual(hut["panel"]["sign"], 1)


class PanelCarried(unittest.TestCase):
    def test_leaves_of_carries_it(self):
        table = [{"room": "7", "direction": "west", "side": "E", "key": "a east"}]
        out = socket_bed.leaves_of(table, {"leaves": {"openings": {"a east": OPENING}}})
        self.assertEqual(out[0]["panel"], PANEL)
        out[0]["panel"]["plane"] = 9.0
        self.assertEqual(OPENING["panel"]["plane"], 1.0)

    def test_part_leaves_carries_it(self):
        pieces = {"hut": {"doors": [{"bearing": 90, "width": 1.0, "height": 2.0}], "leaves": {"openings": {"a east": OPENING}}}}
        table = [{"room": "7", "direction": "west", "side": "E"}]
        out = socket_bed.part_leaves(table, [{"piece": "hut", "turn": 270}], pieces, 0.0)
        self.assertEqual(out[0]["panel"], PANEL)

    def test_a_leaf_with_no_panel_gets_none(self):
        bare = {"kind": "from_wall", "nodes": OPENING["nodes"]}
        table = [{"room": "7", "direction": "west", "side": "E", "key": "a east"}]
        self.assertNotIn("panel", socket_bed.leaves_of(table, {"leaves": {"openings": {"a east": bare}}})[0])


if __name__ == "__main__":
    unittest.main()
