"""A bridge drawn as a model stands MODEL_CLEAR over the room below it, the model's own underside counted (settle.model_floor(), FIX.1686):
deck_floor.deck_floor() raises the deck by it, bridge_walk measures the model's `under`, the verify reads every fixed bridge back
(checks.verify_deck_headroom()).

    python3 -m unittest tests.test_bridge_headroom
"""
# reads: none
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy_kit"))
import bridge_walk  # noqa: E402
from bake.land.deck_floor import below_of, deck_floor, down_of, headroom_faults, model_hang, rim_decks  # noqa: E402
from bake.land.settle import MODEL_CLEAR, model_floor  # noqa: E402
from bake.verification.checks import verify_deck_headroom  # noqa: E402
from tests.test_bridge_walk import box, joined, trunk  # noqa: E402


class Room:
    def __init__(self, rid, exits):
        self.id = rid
        self.exits = exits


class Exit:
    def __init__(self, dir, to):
        self.dir, self.to, self.flags = dir, (to,), ()


class ModelFloor(unittest.TestCase):
    def test_the_model_hangs_under_the_clear(self):
        self.assertAlmostEqual(model_floor([0.8], 1.87), 0.8 + MODEL_CLEAR + 1.87)

    def test_the_highest_floor_below_counts(self):
        self.assertAlmostEqual(model_floor([0.0, 2.0], 1.0), 2.0 + MODEL_CLEAR + 1.0)

    def test_deck_floor_rises_to_it(self):
        now = deck_floor(3.5117, "", (), None, None, ([0.8], 1.87))
        self.assertGreaterEqual(now, model_floor([0.8], 1.87))

    def test_a_deck_high_enough_stays(self):
        self.assertEqual(deck_floor(9.0, "", (), None, None, ([0.8], 1.87)), 9.0)

    def test_no_model_no_rise(self):
        self.assertEqual(deck_floor(3.5117, "", (), None, None, None), 3.5117)

    def test_rim_decks_raises_a_hung_bridge(self):
        fixed = {"7": {"kind": "bridge", "floor": 3.5117}}
        rooms = {"7": {"name": "", "desc": "", "exits": []}}
        hung = {"7": ([0.8], 1.87)}
        raised = rim_decks(fixed, rooms, {}, hung_of=hung)
        self.assertGreaterEqual(raised["7"][1], model_floor(*hung["7"]))
        self.assertEqual(rim_decks(fixed, rooms, {}), {})


class Readback(unittest.TestCase):
    fixed = {"7": {"kind": "bridge", "floor": 3.5117}, "8": {"kind": "bridge", "floor": 9.0}, "9": {"kind": "bridge", "floor": 3.0, "held": True}}
    below = {"7": ["70"], "8": ["70"], "9": ["70"]}
    floors = {"70": 0.8}
    hang = {"7": 1.87, "8": 1.87, "9": 1.87}

    def test_a_short_bridge_is_a_fault(self):
        self.assertEqual([b for b, _c in headroom_faults(self.fixed, self.below, self.floors, self.hang)], ["7", "9"])

    def test_the_arch_counts(self):
        fixed = {"7": {"kind": "bridge", "floor": 3.5117, "arch": 3.0}}
        self.assertEqual(headroom_faults(fixed, self.below, self.floors, self.hang), [])

    def test_the_rule_clears_its_own_check(self):
        hung = below_of(self.fixed, self.below, self.floors, self.hang)
        self.assertNotIn("9", hung)
        raised = rim_decks(self.fixed, {b: {"name": "", "desc": "", "exits": []} for b in self.fixed}, {}, hung_of=hung)
        fixed = {b: dict(e, floor=raised.get(b, (0, e["floor"]))[1]) for b, e in self.fixed.items() if b != "9"}
        self.assertEqual(headroom_faults(fixed, self.below, self.floors, self.hang), [])

    def test_down_of_reads_down_ways(self):
        rooms = {"1": {"exits": [("down", [2], []), ("east", [3], [])]}}
        self.assertEqual(down_of(rooms), {"1": ["2"]})

    def test_the_verify_counts_the_short(self):
        heights = {"fixed": self.fixed, "rooms": {"70": {"floor": 0.8}}}
        rooms = [Room(7, [Exit("down", 70)]), Room(8, [Exit("down", 70)])]
        seen = []
        verify_deck_headroom(heights, rooms, lambda ok, msg, key, count: seen.append((ok, key, count)), self.hang)
        self.assertEqual(seen, [(False, "deck_headroom", 1)])


class Measure(unittest.TestCase):
    def test_a_trunk_hangs_under_its_roadway(self):
        walk = bridge_walk.measure_mesh(*trunk(16, 0.9))
        self.assertGreater(walk["under"], 1.0)
        self.assertLess(walk["under"], walk["top"] + 1e-6)

    def test_a_slab_hangs_by_its_thickness(self):
        walk = bridge_walk.measure_mesh(*joined(box((-8, 0, -1.5), (8, 0.5, 1.5))))
        self.assertAlmostEqual(walk["under"], 0.5, places=2)

    def test_a_pier_off_the_middle_is_not_counted(self):
        slab = box((-8, 0, -1.5), (8, 0.5, 1.5))
        pier = box((5.0, -3.0, -1.5), (6.0, 0.0, 1.5))
        walk = bridge_walk.measure_mesh(*joined(slab, pier))
        self.assertAlmostEqual(walk["under"], 0.5, places=2)


class Records(unittest.TestCase):
    def test_every_model_bridge_piece_records_its_hang(self):
        with open(os.path.join(ROOT, "data/props/imported_pieces.json"), encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        for name in bridge_walk.bridge_pieces():
            walk = (pieces.get(name) or {}).get("walk")
            if walk:
                self.assertIn("under", walk, name)

    def test_model_hang_reads_the_records(self):
        hang = model_hang(os.path.join(ROOT, "data/props/bridges.json"), os.path.join(ROOT, "data/props/imported_pieces.json"))
        self.assertTrue(hang)


if __name__ == "__main__":
    unittest.main()
