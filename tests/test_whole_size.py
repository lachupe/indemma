from __future__ import annotations

import sys
import unittest
from pathlib import Path
from unittest import mock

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

    def test_a_failed_sample_does_not_rule_out_a_ninth_placement(self):
        room = mock.Mock()
        room.holds.return_value = True
        blocks = [Block(float(i), 0.0, 0.1, 0.1, True, 0.0) for i in range(9)]
        room.walked.side_effect = lambda placed: placed == [blocks[-1]]
        with mock.patch.object(whole_size, "places", return_value=blocks):
            with self.assertRaisesRegex(whole_size.SearchExhausted, "sample"):
                whole_size.arranged(room, [BED], "")
            self.assertEqual(room.walked.call_args_list, [mock.call([block]) for block in blocks[:8]])
            self.assertTrue(room.walked([blocks[-1]]))

    def test_an_impossible_last_object_spends_the_budget_on_partial_placements(self):
        room = mock.Mock()
        room.holds.return_value = True
        blocks = [Block(float(i), 0.0, 0.1, 0.1, True, 0.0) for i in range(whole_size.TRIES)]
        stuck = Thing("stuck", 0.1, 0.0, "wall", "north")
        with mock.patch.object(whole_size, "places", side_effect=lambda _, thing: [] if thing == stuck else blocks) as places:
            self.assertIsNone(whole_size.arranged(room, [stuck], ""))
            places.reset_mock()
            with self.assertRaisesRegex(whole_size.SearchExhausted, "search exhausted"):
                whole_size.arranged(room, [BED._replace(side="west")] * 6 + [stuck], "")
            self.assertLessEqual(places.call_count, whole_size.BUDGET + 1)
        with mock.patch.object(whole_size, "BUDGET", 0), self.assertRaises(whole_size.SearchExhausted):
            whole_size.sized(BARE, CELL, [DOOR], [], [BED], {})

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
                whole_size.sized({**BARE, **said}, CELL, [DOOR], [], [], {})

    def test_a_stated_size_below_the_least_is_refused(self):
        with self.assertRaisesRegex(whole_plan.NoPlan, "below the least"):
            whole_size.sized({**BARE, "body": {"is": whole_size.square(4.0)._asdict(), "ours": "made up"}}, CELL, [DOOR], [], [TABLE, BED], {})

    def small(self, things: list[Thing], kind: str = "hut", word: str = "small") -> whole_size.Sized:
        return whole_size.sized({**HOME, "kind": {"is": kind}, "size": {"is": word, "ours": "made up"}}, CELL, [DOOR], [], things, {})

    def test_houses_of_one_class_that_hold_unlike_things_differ_in_size(self):
        crowd = [TABLE, BED, *[Thing(f"heap{i}", 1.4, 0.0, "wall") for i in range(5)]]
        self.assertGreater(self.small(crowd, "tavern").side, self.small([BED], "tavern").side)

    def test_an_empty_house_is_sized_for_what_its_kind_is_for(self):
        self.assertEqual({thing.name for thing in whole_size.of_its_kind([], "hut")}, {"bed", "table"})
        self.assertEqual([thing.name for thing in whole_size.of_its_kind([BED], "hut")], ["bed", "table"])
        self.assertEqual({thing.name for thing in whole_size.of_its_kind([], "shop")}, {"counter", "shelf"})
        empty, barren = self.small([]), self.small([], "tavern")
        self.assertGreater(empty.use, barren.use)

    def test_what_the_hand_adds_counts_the_same_before_and_after_its_bake(self):
        said = {"add": [{"prop": "table", "origin": "hand"}, {"prop": "bed", "origin": "hand"}, {"prop": "bed", "origin": "hand"}]}
        before = {"look": {"baked_props": [{"prop": "hay", "origin": "reading"}, {"prop": "cobweb", "origin": "words"}]}}
        after = {"look": {**said, "baked_props": [{"prop": "cobweb", "origin": "words"}]}}
        names = [item["prop"] for item in whole_size.shown_in(before, said)]
        self.assertEqual(names, ["cobweb", "table", "bed", "bed"])
        self.assertEqual(names, [item["prop"] for item in whole_size.shown_in(after, said)])

    def test_a_thing_the_hand_puts_on_its_spot_is_not_sought_a_place_in_a_whole_cell(self):
        record = {"look": {"hand": [{"prop": "trough", "anchor": "floor", "at": [3.0, 2.0]}, {"prop": "bed"}]}}
        self.assertEqual([thing.name for thing in whole_size.things_of(record, BARE)], ["bed"])
        self.assertEqual([thing.name for thing in whole_size.things_of(record, HOME)], ["trough", "bed"])

    def test_exact_wall_pieces_overhead_and_flat_rugs_take_no_floor(self):
        height, flat = whole_size.numbers()["figure_high"], whole_size.numbers()["flat"]
        jar = {"prop": "pot", "anchor": "wall", "side": "east", "along": 0.4, "up": height, "pieces": ["jar"], "height": 0.25}
        rug = {"prop": "rug", "anchor": "floor", "at": [0.0, 0.0], "pieces": ["woven"], "height": flat}

        def counted(*items):
            return [thing.name for thing in whole_size.things_of({"look": {"hand": list(items)}}, HOME)]

        self.assertEqual(counted(jar, rug, {"prop": "stove@east"}), ["stove"])
        self.assertEqual(counted(dict(jar, up=height - 0.1), dict(rug, height=flat + 0.1)), ["pot", "rug"])
        self.assertEqual(counted(dict(jar, pieces=[]), dict(rug, pieces=[])), ["pot", "rug"])

    def test_a_sized_home_makes_room_for_every_counted_bed_on_its_wall(self):
        def furniture(count: int, **extra) -> list[Thing]:
            return whole_size.things_of({"look": {"baked_props": [{"prop": "bed@west", "n": count, **extra}, {"prop": "table@west"}]}}, HOME)

        self.assertEqual([(t.name, t.side) for t in furniture(2)], [("bed", "west"), ("bed", "west"), ("table", "west")])
        self.assertGreater(self.small(furniture(2)).side, self.small(furniture(1)).side)
        self.assertEqual(furniture(2, at=[0, 0]), furniture(1))
        self.assertEqual(furniture(2, stand=1), furniture(1))

    def test_a_stove_stands_at_the_fire_of_the_plan_where_the_room_has_no_hearth(self):
        form = {**HOME, "hearth": {"is": "west"}}

        def sides(*props: str) -> list[str]:
            return [thing.side for thing in whole_size.things_of({"look": {"baked_props": [{"prop": prop} for prop in props]}}, form)]
        self.assertEqual(sides("stove", "bed"), ["west", ""])
        self.assertEqual(sides("hearth", "stove"), ["west", ""])

    def test_the_size_is_what_walls_or_use_need_and_tiny_words_only_take_less_room_to_walk(self):
        full, tight = self.small([TABLE, BED], "shack"), self.small([TABLE, BED], "shack", "tiny")
        for found in (full, tight):
            self.assertGreaterEqual(found.side, found.walls)
            self.assertGreaterEqual(found.side, found.use + 2 * found.allowance - 1e-6)
        self.assertLess(tight.allowance, full.allowance)
        self.assertLessEqual(tight.side, full.side)

    def test_a_plain_house_keeps_its_cell(self):
        self.assertIsNone(whole_size.sized(BARE, CELL, [DOOR], [], [TABLE], {}).body)

    def test_a_house_far_from_the_others_of_its_words_is_flagged(self):
        found = {str(side): whole_size.Sized(whole_size.square(side), side, "small", side, side, 1.2) for side in (8.4, 8.6, 13.0)}
        self.assertEqual(whole_size.far(found), ["13.0"])

    def test_no_finished_size_is_typed_in_the_rules(self):
        rules = whole_plan.words()["rules"]
        self.assertNotIn("sizes", rules)
        self.assertEqual(set(rules["allowance"]["is"]), set(rules["small sizes"]["is"]))
        self.assertTrue(all(value < 2.0 for value in rules["allowance"]["is"].values()))
        for row in rules["function"]["is"].values():
            self.assertTrue(all(name in whole_size.catalogue() for slot in row["holds"] for name in slot))


if __name__ == "__main__":
    unittest.main()
