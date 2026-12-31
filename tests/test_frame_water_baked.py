"""The rule of the verify's check `frame_water` (step 7sy): every frame of frame_land.bin keeps the river rules (bake/side_pieces/frame_land.py
water_faults(), itself held by tests/test_frame_land.py); the drawn check of the fact `frame.water_body`."""
import os
import sys
import types
import unittest
from typing import ClassVar

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import frame_land as fl  # noqa: E402
from bake.verification import world_rules  # noqa: E402


class FrameWaterBaked(unittest.TestCase):
    ROWS: ClassVar = {"1": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "WATER", "lake", ""]}

    def faults(self, head=None, frames=None, dry=False):
        land = fl.make(self.ROWS)
        if dry:
            land.water[:] = 0
        frames = {"space:a": {"rooms": self.ROWS}} if frames is None else frames
        return world_rules.frame_water_faults({"water_rules": fl.WATER_RULES} if head is None else head, {"space:a": land}, frames)

    def test_a_pool_on_its_own_body(self):
        self.assertEqual(self.faults(), [])

    def test_a_room_of_water_drawn_dry(self):
        self.assertEqual(self.faults(dry=True), ["space:a: {'dry': ['1']}"])
        self.assertEqual(self.faults(dry=True, frames={}), [], "a frame the edge table does not hold has no rooms to ask")

    def test_a_file_older_than_the_rules(self):
        self.assertEqual(len(self.faults(head={})), 1)


class BridgeWaterBaked(unittest.TestCase):
    ROWS: ClassVar = {"1": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "WATER", "lake", ""],
                      "2": [3.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""]}

    def judged(self, rid="2", name="Plank", desc="Water runs below the plank.", sky="open", lands=None, **facts):
        room = types.SimpleNamespace(id=rid, name=name, desc=desc)
        rows = dict(self.ROWS, **{"2": self.ROWS["2"][:8] + [sky] + self.ROWS["2"][9:]})
        lands = {"space:a": fl.make(self.ROWS)} if lands is None else lands
        found = world_rules.dry_bridges([room], {rid: facts}, lands, {"space:a": {"rooms": rows}})
        return tuple([fault.split()[0] for fault in kind] for kind in found)

    def test_a_bridge_whose_stream_was_lost_is_a_fault(self):
        self.assertEqual(self.judged(bridge=True), (["2"], []))
        self.assertEqual(self.judged(name="A Stone Bridge"), (["2"], []))

    def test_the_rooms_fact_is_no_water(self):
        self.assertEqual(self.judged(bridge=True, over_water=True), (["2"], []), "the client would draw the square sheet")
        self.assertEqual(self.judged(bridge=True, water_under="7"), (["2"], []), "room 7 is no body of this land")

    def test_a_ravine_told_of_from_far_above_is_named_and_stops_nothing(self):
        self.assertEqual(self.judged(bridge=True, desc="A stream runs far below in the ravine."), ([], ["2"]))

    def test_water_of_the_land_is_enough(self):
        self.assertEqual(self.judged(rid="1", bridge=True), ([], []))
        self.assertEqual(self.judged(bridge=True, water_under="1"), ([], []))

    def test_where_no_land_is_laid_the_sheet_is_the_water(self):
        self.assertEqual(self.judged(bridge=True, sky="underground", over_water=True), ([], []))
        self.assertEqual(self.judged(bridge=True, lands={}, over_water=True), ([], []))
        self.assertEqual(self.judged(bridge=True, sky="underground"), ([], ["2"]))

    def test_only_bridges_that_tell_of_water_are_asked(self):
        self.assertEqual(self.judged(name="A Meadow"), ([], []))
        self.assertEqual(self.judged(bridge=True, desc="It spans a gully where water collects in rainstorms."), ([], []))


class DryDecks(unittest.TestCase):
    def test_a_deck_over_dry_land_is_named_when_its_words_tell_of_water(self):
        rooms = [types.SimpleNamespace(id=rid, name="Deck", desc=desc) for rid, desc in (
            ("1", "Water runs below."), ("2", "A stream runs far below in the ravine."), ("3", "Water runs below."), ("4", "Grass grows below."), ("5", "Water runs below."))]
        self.assertEqual(sorted(world_rules.dry_decks(rooms, {"1": None, "2": "cut", "3": "water", "4": None})), ["1", "2"])


if __name__ == "__main__":
    unittest.main()
