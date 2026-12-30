"""bake/land/solve_regions.py: a room belongs to one block and is drawn in the windows round it; the merge takes each room from its own block's
window; each pass of a bake names a step of its own for its windows (tests/test_window_pieces.py: what is kept and read back)."""
import types
import unittest
from unittest import mock

from bake.land import heights_pieces, heights_report, house_solve, solve_prepare, solve_stage
from bake.land import solve_regions as sr


def room(x, y, terrain="FIELD"):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "exits": []}


class Passes(unittest.TestCase):
    def test_every_pass_has_a_step_of_its_own(self):
        self.assertEqual(len({sr.kind_of(sr.step_of(name)) for name in heights_pieces.PASSES}), 3)
        self.assertIsNone(sr.step_of(None))


class Blocks(unittest.TestCase):
    def test_a_room_is_drawn_in_its_own_blocks_window(self):
        rooms = {"1": room(10, 10), "2": room(-1, 200), "3": room(600, 10)}
        for i, one in rooms.items():
            self.assertTrue(sr.in_window(one, sr.block_of(one)), i)
            self.assertIn(i, sr.window_body(rooms, set(rooms), sr.block_of(one)))
        self.assertEqual(sr.blocks(rooms, {"1", "3", "gone"}), sorted({sr.block_of(rooms["1"]), sr.block_of(rooms["3"])}))


def window(rows):
    return {"height": {}, "rh_height": {}, "neighbours": {}, "report": {}, "story": None, "story_solved": None, "solve": {"areas": rows}}


class Merge(unittest.TestCase):
    def test_no_areas_report_comes_from_a_window_that_holds_none_of_its_rooms(self):
        rooms = {"1": room(10, 10), "3": room(600, 10)}
        without, holding = {"rooms": {"on_the_land": 0}}, {"rooms": {"on_the_land": 1}}
        results = {sr.block_of(rooms["1"]): window({"hills": without}), sr.block_of(rooms["3"]): window({"hills": holding})}
        solve = sr.merged(rooms, results, set(), None, [])[4]
        self.assertNotEqual(solve.get("areas", {}).get("hills"), without)

    def test_the_maps_report_lists_no_areas_and_no_ways_of_theirs(self):
        rooms = {"3": dict(room(600, 10), name="a field")}
        ctx = types.SimpleNamespace(rooms=rooms, height={"3": 1.0}, neighbours={"3": []}, layer={"areas": [], "report": {}}, height_report={},
                                    area_reports={"hills": {"rooms": {"on_the_land": 0}, "consumed_exits": []}})
        heights_report.report_lines(ctx)
        self.assertNotIn("areas", ctx.height_report["layer"])
        self.assertNotIn("consumed_exits", ctx.height_report)

    def moved_house(self):
        rooms = {"front": dict(room(600, 10), mmapper=(20, 10, 0)), "inside": room(21, 10), "away": room(30, 10)}
        results = {block: dict(window({}), solve={"first_solve": dict.fromkeys(sr.window_body(rooms, set(rooms), block), 0.0)})
                   for block in sr.blocks(rooms, set(rooms))}
        house_solve.follow_front(rooms, {"inside"}, {"front": "front"})
        return rooms, results

    def test_a_house_moved_past_the_halo_stops_the_step_by_room_and_block(self):
        rooms, results = self.moved_house()
        with self.assertRaises(SystemExit) as stopped:
            sr.merged(rooms, results, {"front", "inside", "away"}, None, [])
        self.assertIn("inside (block %d,%d)" % sr.block_of(rooms["inside"]), str(stopped.exception))
        self.assertNotIn("front (", str(stopped.exception))

    def test_a_room_that_takes_no_height_does_not_stop_the_step(self):
        rooms, results = self.moved_house()
        sr.merged(rooms, results, {"front", "away"}, None, [])

    def test_the_stage_asks_for_every_room_the_solve_stands_on_the_land(self):
        ctx = mock.MagicMock(recipe={"heights": {"sea_value": 0, "height_curve": 1, "displaced_cut": 1}}, rooms={}, arda={"small": None})
        begun = mock.MagicMock(solve_body={"1", "2", "aloft"}, solve_out={"aloft"})
        with mock.patch.multiple(solve_stage, main_body=mock.Mock(return_value=(set(), 1)), snapshots=mock.DEFAULT, log=mock.DEFAULT), \
                mock.patch.object(solve_prepare, "begin", return_value=begun), mock.patch.object(sr, "begun"), \
                mock.patch.object(sr, "merged", side_effect=InterruptedError) as merged, self.assertRaises(InterruptedError):
            solve_stage.solve_stage(ctx)
        self.assertEqual(merged.call_args.args[2], {"1", "2"})

    def test_each_room_comes_from_its_own_blocks_window(self):
        rooms = {"1": room(10, 10), "3": room(600, 10)}
        a, b = sr.block_of(rooms["1"]), sr.block_of(rooms["3"])
        results = {a: {"height": {"1": 1.0, "3": 9.0}}, b: {"height": {"1": 9.0, "3": 3.0}}}
        self.assertEqual(sr._per_room(results, "height", sr._owner(rooms, results)), {"1": 1.0, "3": 3.0})

    def test_rows_follow_the_whole_maps_order(self):
        rows = [("2", "3", 1.0), ("1", "2", 1.0)]
        self.assertEqual(sr.in_order(rows, {("1", "2"): 0, ("2", "3"): 1}), [("1", "2", 1.0), ("2", "3", 1.0)])
        self.assertEqual(list(sr.in_key_order({"b": 1, "a": 2}, ["a", "b"])), ["a", "b"])


if __name__ == "__main__":
    unittest.main()
