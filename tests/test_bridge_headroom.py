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
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy_kit"))
import bridge_walk  # noqa: E402

from bake.land import fine_stage  # noqa: E402
from bake.land.deck_floor import below_of, deck_floor, down_of, headroom_faults, model_hang, rim_decks  # noqa: E402
from bake.land.settle import MODEL_CLEAR, MODEL_KEPT, MODEL_SEAT, model_floor  # noqa: E402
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
        self.assertAlmostEqual(model_floor([0.8], 1.87), 0.8 + MODEL_CLEAR + 1.87 + MODEL_SEAT)

    def test_the_game_seat_is_counted(self):
        self.assertAlmostEqual(model_floor([0.0], 1.0), MODEL_CLEAR + 1.0 + MODEL_SEAT)
        self.assertGreater(MODEL_SEAT, 0.0)

    def test_the_highest_floor_below_counts(self):
        self.assertAlmostEqual(model_floor([0.0, 2.0], 1.0), 2.0 + MODEL_CLEAR + 1.0 + MODEL_SEAT)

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
    def setUp(self):
        self.fixed = {"7": {"kind": "bridge", "floor": 3.5117}, "8": {"kind": "bridge", "floor": 9.0}, "9": {"kind": "bridge", "floor": 3.0, "held": True}}
        self.below = {"7": ["70"], "8": ["70"], "9": ["70"]}
        self.floors = {"70": 0.8}
        self.hang = {"7": 1.87, "8": 1.87, "9": 1.87}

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
        expect = lambda ok, msg, key, count: seen.append((ok, key, count))
        expect.note = lambda *_a, **_k: None
        verify_deck_headroom(heights, rooms, expect, self.hang)
        self.assertEqual(seen, [(False, "deck_headroom", 1)])


class Seat(unittest.TestCase):
    def test_the_seat_is_the_games(self):
        import re
        with open(os.path.join(ROOT, "src/runtime/rooms/bridge_model.gd"), encoding="utf-8") as handle:
            seat = float(re.search(r"const SINK: float = ([0-9.]+)", handle.read()).group(1))
        self.assertEqual(MODEL_SEAT, seat)


class Kept(unittest.TestCase):
    def setUp(self):
        self.bid = sorted(MODEL_KEPT)[0]
        self.fixed = {self.bid: {"kind": "bridge", "floor": 3.0}}
        self.below = {self.bid: ["70"]}

    def test_every_kept_bridge_says_why(self):
        for bid, reason in MODEL_KEPT.items():
            self.assertTrue(bid.isdigit())
            self.assertTrue(reason.strip())

    def test_a_kept_bridge_is_not_raised(self):
        self.assertEqual(below_of(self.fixed, self.below, {"70": 0.8}, {self.bid: 1.87}), {})

    def test_a_kept_bridge_is_not_a_fault(self):
        self.assertEqual(headroom_faults(self.fixed, self.below, {"70": 0.8}, {self.bid: 1.87}), [])

    def test_the_check_names_what_it_leaves_out(self):
        seen = []
        notes = []
        expect = lambda ok, msg, key, count: seen.append((ok, key, count))
        expect.note = lambda key, line, **more: notes.append((key, more))
        verify_deck_headroom({"fixed": self.fixed, "rooms": {"70": {"floor": 0.8}}}, [Room(int(self.bid), [Exit("down", 70)])], expect, {self.bid: 1.87})
        self.assertEqual(seen, [(True, "deck_headroom", 0)])
        self.assertEqual(notes, [("deck_headroom_kept", {"kept": [self.bid]})])

    def test_another_bridge_is_not_kept(self):
        other = {"1": {"kind": "bridge", "floor": 3.0}}
        self.assertEqual(len(headroom_faults(other, {"1": ["70"]}, {"70": 0.8}, {"1": 1.87})), 1)


class Files(unittest.TestCase):
    def test_a_missing_file_raises(self):
        with self.assertRaises(OSError):
            model_hang(os.path.join(ROOT, "no_such_bridges.json"), os.path.join(ROOT, "data/props/imported_pieces.json"))

    def test_a_broken_file_raises(self):
        with self.assertRaises((ValueError, LookupError)):
            model_hang(os.path.join(ROOT, "data/props/imported_pieces.json"), os.path.join(ROOT, "data/props/bridges.json"))


class Stub:
    def __init__(self):
        self.cell = {"1": 0}
        self.ids = ["1"]
        self.bridge_set = {"1"}
        self.decks = set()
        self.under = {}
        self.deathtraps = ()
        self.afloat = ()
        self.waded = ()
        self.way_down_reach = 0
        self.way_hole_margin = 0

    def river_under(self, _room):
        return None

    def targets(self, _room, _direction):
        return []

    def water(self, _room):
        return False


class TheFineStage(unittest.TestCase):
    def stamped(self, reach, hang=None):
        rooms = {
            "1": {"x": 2, "y": 2, "z": 0, "terrain": "FIELD", "name": "A Bridge", "desc": "", "exits": [("down", ["2"], [])]},
            "2": {"x": 2, "y": 3, "z": 0, "terrain": "FIELD", "name": "A Ford", "desc": "", "exits": [("up", ["1"], [])]},
        }
        side = 12
        box = {"west": 0, "east": 5, "south": 0, "north": 5}
        result = {"surface": {"1": 1.0}, "touched": [], "deck_water": [], "deck_end_pairs": [], "deck_ends_unmet": [], "deck_end_sides": [], "stated": {}}

        def levels(_specs, _rooms, _realised, _fixed, _traps, _lakes, _falls, reach_levels=None, **_named):
            reach_levels.update(reach)
            return 0

        solved = {"hand": True, "floors_only": False}
        with mock.patch("bake.shared.common.log", return_value=None), mock.patch.object(fine_stage, "settling_of", return_value=Stub()), \
                mock.patch.object(fine_stage, "settle_surface", return_value=result), mock.patch.object(fine_stage, "water_floors", levels), \
                mock.patch("bake.land.deck_floor.model_hang", return_value=hang or {"1": 1.0}):
            return fine_stage.fine_stamp(rooms, {"1": 1.0, "2": 0.5}, {j * side + i: 0.0 for j in range(side) for i in range(side)},
                                         np.zeros(side * side, np.float32), np.zeros((side, side), np.float32), set(), {}, box, 2, side, side,
                                         0.0, {"any": True}, None, solved)

    def test_the_stage_raises_a_model_bridge(self):
        state = self.stamped({"2": 2.0})
        self.assertGreaterEqual(state["extra"]["fixed"]["1"]["floor"], model_floor([2.0], 1.0) - 0.05)

    def test_the_stage_reads_the_level_of_the_reach(self):
        state = self.stamped({"2": 2.0})
        self.assertGreater(state["extra"]["fixed"]["1"]["floor"], model_floor([0.5], 1.0) + 1.0)

    def test_a_bridge_without_a_model_stays(self):
        state = self.stamped({"2": 2.0}, hang={"x": 1.0})
        self.assertEqual(state["extra"]["fixed"]["1"]["floor"], 1.0)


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
