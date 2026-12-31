from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

from tools.house_lab import whole_plan, whole_size  # noqa: E402
from tools.house_lab.whole_size import Block, Thing  # noqa: E402

DOOR = whole_plan.Way("east", 0.0, 2.0, 2.7)
BARE = {"key": "made-up", "kind": {"is": "shed"}, "ridge": {"is": "x"}}
HOME = {"key": "made-up", "kind": {"is": "hut"}, "ridge": {"is": "x"}, "size": {"is": "small", "ours": "made up"}}
TABLE, BED = Thing("table", 1.3, 0.85, "quadrant"), Thing("bed", 1.1, 0.0, "wall")
CELL = (1.0, 1.0)


def fault(side: float, things: list[Thing], form: dict = BARE, solids: tuple[Block, ...] = ()) -> str:
    return whole_size.fault(form, whole_size.square(side), [DOOR], [], things, "", solids)


class Sizes(unittest.TestCase):
    def test_every_number_of_the_game_is_still_read_from_its_owner(self):
        self.assertEqual(set(whole_size.numbers()), set(whole_size.OWNED))
        self.assertTrue(all(value > 0 for value in whole_size.numbers().values()))

    def test_a_floor_too_small_for_what_stands_on_it_is_refused(self):
        self.assertEqual(fault(8.4, [TABLE, BED]), "")
        self.assertRegex(fault(4.0, [TABLE, BED]), "^things")
        self.assertGreater(whole_size.least(BARE, [DOOR], [], [TABLE, BED], "").side, whole_size.least(BARE, [DOOR], [], [], "").side)

    def test_a_walk_shut_off_from_the_doorway_is_refused(self):
        self.assertEqual(fault(8.4, []), "")
        self.assertRegex(fault(8.4, [], solids=(Block(2.0, 0.0, 0.3, 4.2, False, 0.0),)), "^walk")

    def test_a_hatch_that_cannot_be_walked_to_is_refused(self):
        hatch = Block(-3.0, -3.0, 0.5, 0.5, False, 0.0)
        ring = (Block(-3.0, -1.9, 1.2, 0.2, False, 0.0), Block(-1.9, -3.0, 0.2, 1.2, False, 0.0))
        self.assertEqual(fault(8.4, [], solids=(hatch,)), "")
        self.assertRegex(fault(8.4, [], solids=(hatch, *ring)), "^walk")

    def test_nothing_stands_in_a_doorway_or_before_the_figure(self):
        room = whole_size.Room(BARE, whole_size.square(8.4), [DOOR], [])
        self.assertFalse(room.holds(Block(3.7, 0.0, 0.5, 0.5, True, 0.0), []))
        self.assertTrue(room.holds(Block(-3.7, 0.0, 0.5, 0.5, True, 0.0), []))
        self.assertFalse(room.holds(Block(0.0, 1.2, 0.5, 0.5, True, 1.9), []))
        self.assertTrue(room.holds(Block(0.0, 1.2, 0.5, 0.5, True, 0.5), []))

    def test_windows_without_a_pier_beside_the_doorway_are_refused(self):
        self.assertEqual(fault(8.4, [], HOME), "")
        self.assertRegex(fault(6.0, [], HOME), "^walls")

    def test_a_size_without_its_words_or_a_reason_is_refused(self):
        for said in ({"size": {"is": "small"}}, {"body": {"is": whole_size.square(9.0)._asdict()}}):
            with self.subTest(said=said), self.assertRaisesRegex(whole_plan.NoPlan, "needs the words"):
                whole_size.sized({**BARE, **said}, CELL, [DOOR], [], [], "")

    def test_a_stated_size_below_the_least_is_refused_and_one_far_from_its_like_is_flagged(self):
        def stated(side: float, things: list[Thing]) -> whole_size.Sized:
            return whole_size.sized({**BARE, "body": {"is": whole_size.square(side)._asdict(), "ours": "made up"}}, CELL, [DOOR], [], things, "")

        with self.assertRaisesRegex(whole_plan.NoPlan, "below the least"):
            stated(4.0, [TABLE, BED])
        self.assertTrue(stated(13.0, []).far)
        self.assertFalse(stated(8.4, []).far)

    def test_a_small_house_is_never_below_the_least_and_a_plain_one_keeps_its_cell(self):
        small = {**BARE, "size": {"is": "small", "ours": "made up"}}
        self.assertEqual(whole_size.sized(small, CELL, [DOOR], [], [], "").side, 8.4)
        crowded = [Thing(f"heap{i}", 1.6, 0.0, "wall") for i in range(7)]
        self.assertGreater(whole_size.sized(small, CELL, [DOOR], [], crowded, "").side, 8.4)
        self.assertIsNone(whole_size.sized(BARE, CELL, [DOOR], [], [TABLE], "").body)


if __name__ == "__main__":
    unittest.main()
