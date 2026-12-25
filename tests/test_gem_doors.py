"""FIX.1682: a door way into a gem's space is the model's own door or a leaf the model's own size (bake/sockets/gem_doors.py):
  - an exit whose side meets a door of the model's pieces (turned by the part's turn) is owned: the way hangs no kit leaf, the gem's rows say so
    (way_records.gem_doors()), its width and height are the measured door at the part's scale;
  - an exit no door meets keeps a leaf cut to the model: at its scale, never higher than the lowest wall of the model, never wider than before;
  - a hidden way is owned like any other: nothing of it is drawn before it is found.

    python3 -m unittest tests.test_gem_doors
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.sockets import gem_doors, gem_fronts, gem_layout, socket_bed  # noqa: E402
from bake.ways import way_records  # noqa: E402

PIECES = {"hut": {"doors": [{"bearing": 90, "width": 1.24, "height": 2.26}], "model_height": 5.5},
          "shed": {"doors": [{"bearing": 90, "width": 1.0, "height": 2.0}], "model_height": 2.4}}
OPENING = {"width": 2.75, "height": 3.4, "depth": 1.3, "shape": "arch"}


def row(parts, exits, turn=0.0, scale=1.0):
    return {"piece": None, "parts": parts, "turn": turn, "scale": scale,
            "exits": [dict(e, room=e["key"].split()[0], direction=e["key"].split()[1]) for e in exits]}


class Owned(unittest.TestCase):
    def test_a_side_on_a_door_of_the_model_is_owned_at_its_measured_size(self):
        s = row([{"piece": "hut", "at": [0, 0], "turn": 270, "scale": 0.6}], [{"key": "7 west", "side": "E", "way": "door"}])
        way, = gem_doors.door_ways(s, PIECES)
        self.assertTrue(way["owned"])
        self.assertAlmostEqual(way["height"], 2.26 * 0.6, 3)
        self.assertAlmostEqual(way["width"], 1.24 * 0.6, 3)

    def test_the_part_turn_decides_which_side_the_door_stands_on(self):
        s = row([{"piece": "hut", "at": [0, 0], "turn": 0, "scale": 1.0}], [{"key": "7 west", "side": "E", "way": "door"}])
        way, = gem_doors.door_ways(s, PIECES)
        self.assertFalse(way["owned"])

    def test_only_door_ways_are_judged(self):
        s = row([{"piece": "hut", "at": [0, 0], "turn": 270, "scale": 1.0}], [{"key": "7 west", "side": "E", "way": "gate"}])
        self.assertEqual(gem_doors.door_ways(s, PIECES), [])

    def test_an_owned_way_is_one_the_gem_draws_itself(self):
        s = row([{"piece": "hut", "at": [0, 0], "turn": 270, "scale": 0.6}], [{"key": "7 west", "side": "E", "way": "door"}])
        socket = {"space": "space:x", "laid": True, "drawn": True, "door_ways": gem_doors.door_ways(s, PIECES)}
        self.assertEqual(list(way_records.gem_doors(socket)), [("7", "west")])
        socket["drawn"] = False
        self.assertEqual(list(way_records.gem_doors(socket)), [])


class Leaf(unittest.TestCase):
    def way(self, scale, parts):
        s = row(parts, [{"key": "7 west", "side": "E", "way": "door"}], scale=scale)
        way, = gem_doors.door_ways(s, PIECES)
        self.assertFalse(way["owned"])
        return way

    def test_a_leaf_is_never_higher_than_the_lowest_wall(self):
        way = self.way(1.0, [{"piece": "shed", "at": [0, 0], "turn": 0, "scale": 1.0}])
        cut = gem_fronts.leaf_opening(OPENING, way)
        self.assertLessEqual(cut["height"], 2.4)
        self.assertLessEqual(cut["width"], OPENING["width"])

    def test_a_leaf_takes_the_scale_of_a_small_model_and_never_grows(self):
        way = self.way(0.5, [{"piece": "shed", "at": [0, 0], "turn": 0, "scale": 1.0}])
        cut = gem_fronts.leaf_opening(OPENING, way)
        self.assertAlmostEqual(cut["width"], OPENING["width"] * 0.5, 3)
        big = self.way(1.4, [{"piece": "hut", "at": [0, 0], "turn": 0, "scale": 1.0}])
        self.assertEqual(gem_fronts.leaf_opening(OPENING, big)["width"], OPENING["width"])
        self.assertEqual(gem_fronts.leaf_opening(OPENING, big)["height"], OPENING["height"])

    def test_the_rule_cuts_the_doorway_of_the_edge_and_restore_gives_it_back(self):
        s = row([{"piece": "shed", "at": [0, 0], "turn": 0, "scale": 0.6}], [{"key": "7 west", "side": "E", "way": "door"}], scale=0.6)
        s["door_ways"] = gem_doors.door_ways(s, PIECES)
        s.update(id="gem.x", space="space:x", gem="instance_front", rooms={"7": "away"})
        edge = {"a": "7", "b": "8", "dir_a": "west", "dir_b": "east", "key": "7:west|8:east", "kind": "drawn",
                "doorway": {"piece": "gate", "file": "g", "opening": dict(OPENING)}, "portal": {"space": "space:x", "piece": "hut", "face": "a"}}
        gem_fronts.apply([edge], gem_fronts.fronts_of([s]))
        self.assertLess(edge["doorway"]["opening"]["width"], OPENING["width"])
        self.assertLessEqual(edge["doorway"]["opening"]["height"], 2.4)
        gem_fronts.restore([edge])
        self.assertEqual(edge["doorway"]["opening"], OPENING)


class Hand(unittest.TestCase):
    def test_no_hand_gem_leaves_a_door_leaf_taller_than_its_wall(self):
        pieces = socket_bed.gem_pieces()
        with open(os.path.join(ROOT, "data", "overlays", "gems_hand.json")) as handle:
            gems = json.load(handle)["gems"]
        for gem in gems:
            exits = [dict(e, room=e["key"].split()[0], direction=e["key"].split()[1]) for e in gem.get("exits") or ()]
            if not any(e.get("way") == "door" for e in exits):
                continue
            parts, _ = gem_layout.expand(list(gem.get("parts") or ()), gem.get("drop"), gem.get("add"))
            s = {"piece": gem.get("piece"), "parts": parts, "turn": 0.0, "scale": 1.0, "exits": exits,
                 "doors": (pieces.get(gem.get("piece")) or {}).get("doors"), "enclosure": gem_layout.enclosure_of(gem)}
            turn = socket_bed.solve_turn(s) if gem.get("turn") == "auto" else float(gem.get("turn", 0.0))
            for way in gem_doors.door_ways(s, pieces, turn):
                if not way["owned"] and way["wall"] > 0.0:
                    self.assertLessEqual(gem_fronts.leaf_opening(OPENING, way)["height"], way["wall"], gem["id"])


if __name__ == "__main__":
    unittest.main()
