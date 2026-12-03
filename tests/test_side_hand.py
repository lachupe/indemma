"""Hand side lines (data/overlays/sides_hand.json) are laid or reported, never dropped (the coordinator's night plan, 2026-12-03: "wherever a hand
line about sides or walls is silently ignored, make it either applied or reported"): side_hand.hand_sides() stops on a line it cannot read;
side_hand.fates() gives every side of every line a fate; side_compose lets the hand's kind decide over a town's edge, a yard's course, a field
wall and a place. Rules over synthetic records.

    python3 -m unittest tests.test_side_hand
"""
import json
import os
import tempfile
import unittest

from bake import side_hand as sh
from bake import side_compose as sc


def overlay(lines):
    folder = tempfile.mkdtemp()
    with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
        json.dump({"lines": lines}, handle)
    return folder


class Read(unittest.TestCase):
    def test_a_line_it_cannot_lay_stops_the_bake(self):
        with self.assertRaises(sh.HandLineError):
            sh.hand_sides(overlay({"odd": {"kind": "lava", "sides": ["5 north"]}}))
        with self.assertRaises(sh.HandLineError):
            sh.hand_sides(overlay({"up": {"kind": "cliff", "sides": ["5 up"]}}))
        self.assertEqual(sh.hand_sides(overlay({"ok": {"kind": "cliff", "sides": ["5 north"]}})), {("5", "north"): ("cliff_face", "ok")})

    def test_the_shipped_lines_read(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        sh.hand_sides(os.path.join(root, "data", "overlays"))       # raises on a line it cannot lay

    def test_the_tool_writes_only_kinds_the_bake_lays(self):
        from tools import side_kinds
        path = os.path.join(tempfile.mkdtemp(), "sides_hand.json")
        with self.assertRaises(ValueError):
            side_kinds.add_line(path, "fog", "mist", ["5 north"], "test")      # a word's barrier, no kind the bake lays
        side_kinds.add_line(path, "edge", "cliff", ["5 north"], "test")
        self.assertEqual(sh.hand_sides(os.path.dirname(path)), {("5", "north"): ("cliff_face", "edge")})


class Fates(unittest.TestCase):
    HAND = {("5", "north"): ("fence", "a"), ("6", "east"): ("cliff_face", "b"), ("7", "west"): ("hedgerow", "c"), ("8", "south"): ("fence", "d"),
            ("9", "north"): ("fence", "e")}

    def test_every_side_has_a_fate(self):
        sides = {"5:north|": {"blocker": "fence", "by": "hand"}, "6:east|60:west": {"blocker": "boulder_field", "by": "words"},
                 "7:west|": {"blocker": "drystone_wall", "by": sc.HAND_UNFIT}, "8:south|80:north": {"blocker": "fence", "by": "hand"}}
        got = sh.fates(self.HAND, sides, {"5:north|": [1]}, {"8:south|80:north": "stretch"})
        self.assertEqual(got, {"a": {"5 north": "laid fence"}, "b": {"6 east": "words: boulder_field"}, "c": {"7 west": "unfit, drystone_wall laid"},
                               "d": {"8 south": "held stretch"}, "e": {"9 north": "no record"}})
        self.assertEqual([r[0] for r in sh.unapplied(got)], ["b", "c", "e"])


if __name__ == "__main__":
    unittest.main()
