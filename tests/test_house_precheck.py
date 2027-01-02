import contextlib
import io
import os
import sys
import unittest
from unittest import mock

from tools.house_lab import precheck, whole_houses, whole_plan


def box(part, side, low, high, foot=0.0, head=3.0):
    along = (low + high) / 2
    origin = [along, (foot + head) / 2, 8.0] if side in ("north", "south") else [8.0, (foot + head) / 2, along]
    size = [high - low, head - foot, 0.3] if side in ("north", "south") else [0.3, head - foot, high - low]
    return {"key": part, "part": part, "shape": "box", "origin": origin, "size": size, "yaw": 0.0, "pitch": 0.0}


def house(side, way, opening, size=(1.0, 1.0), **more):
    rows = [box("wall", side, -8.0, opening[0]), box("gate", side, opening[1], 8.0), box("wall", side, -8.0, 8.0, 2.7, 4.0)]
    return {"size": list(size), "miniature_ground": rows, "frames": {whole_plan.ROOM: {side: {"way": way, "rows": [0, 1, 2]}}}, **more}


class Doorways(unittest.TestCase):
    def said(self, plan):
        return " ".join(one.said for one in precheck.doorways_apart({"1": plan}))

    def test_a_doorway_found_later_is_measured_too(self):
        for opening, right in (((-1.0, 1.0), True), ((1.0, 3.0), False)):
            later = house("north", [0.0, 8.0, 2.0, 2.7], opening)
            part = {"side": "north", "ground": later["miniature_ground"], "frames": {whole_plan.ROOM: later["frames"][whole_plan.ROOM]["north"]}}
            with self.subTest(opening=opening):
                self.assertEqual(self.said({**house("west", [], (0.0, 0.0)), "doors": [part]}) == "", right)

    def test_an_opening_where_the_way_stands_is_right(self):
        for side, way, opening in (("north", [3.0, 8.0, 2.0, 2.7], (2.0, 4.0)), ("west", [-8.0, -3.0, 2.0, 2.7], (2.0, 4.0))):
            with self.subTest(side=side):
                self.assertEqual(self.said(house(side, way, opening)), "")

    def test_in_a_larger_room_the_way_is_measured_over_its_cells(self):
        """The barn 110385: its record says 2.667 in a room of 1.5 cells, which is 4 m along the wall."""
        way, size = [-8.0, -2.667, 2.0, 2.7], (1.0, 1.5)
        self.assertEqual(self.said(house("west", way, (3.0, 5.0), size)), "")
        self.assertIn("4.00 m along", self.said(house("west", way, (1.667, 3.667), size)))

    def test_a_house_drawn_smaller_has_a_doorway_as_much_smaller(self):
        way = [0.0, 8.0, 2.0, 2.7]
        self.assertEqual(self.said(house("north", way, (-0.65, 0.65), scale=0.65)), "")
        self.assertIn("1.30 m open of 2.00 m", self.said(house("north", way, (-0.65, 0.65))))

    def test_an_opening_beside_the_way_or_past_the_wall_is_found(self):
        self.assertIn("the opening 0.50 m", self.said(house("north", [0.0, 8.0, 2.0, 2.7], (-1.0, 2.0))))
        self.assertIn("past its end", self.said(house("north", [9.5, 8.0, 2.0, 2.7], (-1.0, 1.0))))


class Details(unittest.TestCase):
    def found(self, form, props=()):
        record = {"text": "A hearth warms the room.  A ladder leads up to the loft.", "look": {"baked_props": list(props)}}
        return [one.said.split('"')[1] for one in precheck.details_unmapped("1", {"not_shown": [], **form}, record)]

    def test_a_part_the_words_name_is_built_stands_or_is_explained(self):
        self.assertEqual(len(self.found({})), 3)
        self.assertEqual(len(self.found({"hearth": {"is": True, "ours": "by the wall"}})), 2)
        self.assertEqual(len(self.found({}, [{"prop": "ladder"}])), 2)
        self.assertEqual(len(self.found({}, [{"prop": "hay", "evidence": "a ladder by the loft"}])), 3)
        self.assertEqual(len(self.found({"not_shown": [{"words": "A ladder leads up to the loft", "why": "the roof is low"}]})), 1)


class Lists(unittest.TestCase):
    def test_shelves_are_explained_by_a_shelf_that_stands(self):
        record = {"text": "The shelves are stocked.", "look": {"baked_props": [{"prop": "shelf"}]}}
        self.assertEqual(list(precheck.details_unmapped("1", {"not_shown": []}, record)), [])
        self.assertTrue(list(precheck.details_unmapped("1", {"not_shown": []}, {**record, "look": {}})))

    def test_a_floor_missing_changed_or_left_over_is_found(self):
        found = precheck.floors_apart({"1": "planks", "2": "earth", "3": "planks"}, {"1": "planks", "2": "planks", "4": "earth"})
        self.assertEqual([one.room for one in found], ["2", "3", "4"])


    def test_a_room_asked_for_keeps_its_own_findings_and_the_list_of_houses(self):
        site = mock.Mock(records={})
        found = [precheck.Finding("plans", room, "x") for room in ("1-2", "3", whole_houses.OUT.stem)]
        with (mock.patch.object(precheck, "plans_apart", return_value=found), mock.patch.object(precheck, "floors_apart", return_value=[]), mock.patch.object(precheck.whole_floors, "compute"),
              mock.patch.object(whole_houses, "stored", return_value=[]), mock.patch.object(whole_plan, "forms", return_value={})):
            self.assertEqual([one.room for one in precheck.looked_at(site, {}, ["2"])], ["1-2", whole_houses.OUT.stem])


class Command(unittest.TestCase):
    def run_with(self, *given, drift=()):
        site = mock.Mock(records={}, **{"files.return_value": {}})
        with (mock.patch.object(sys, "argv", ["precheck", "--no-tests", *given]), mock.patch.object(whole_houses, "from_bake", return_value=site),
              mock.patch.object(whole_plan, "forms", return_value={}), mock.patch.object(precheck, "looked_at", return_value=list(drift)),
              mock.patch.object(whole_houses, "write", return_value=[]) as plans, mock.patch.object(precheck.whole_floors, "write") as floors,
              contextlib.redirect_stdout(io.StringIO()), self.assertRaises(SystemExit) as ended):
            precheck.main()
        return ended.exception.code, plans.called, floors.called

    def test_it_writes_only_when_asked_and_fails_on_a_finding(self):
        self.assertEqual(self.run_with(), (None, False, False))
        self.assertEqual(self.run_with("--write"), (None, True, True))
        self.assertEqual(self.run_with("--world", os.path.relpath(precheck.laid_town.WORLD)), (None, False, False))
        self.assertEqual(self.run_with(drift=[precheck.Finding("floors", "1", "x")])[0], "1 findings")

    def test_another_world_is_refused_with_the_tests_which_read_their_own(self):
        with mock.patch.object(sys, "argv", ["precheck", "--world", "elsewhere"]), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as ended:
            precheck.main()
        self.assertEqual(ended.exception.code, 2)

    def test_a_skipped_test_is_named_and_a_suite_that_does_not_start_is_found(self):
        for code, said, found in ((0, "test_a (x) ... skipped 'NEEDS BAKE'\nOK (skipped=1)", 0), (1, "ImportError", 1)):
            shown = io.StringIO()
            with self.subTest(code=code), mock.patch.object(precheck.subprocess, "run", return_value=mock.Mock(returncode=code, stderr=said)), contextlib.redirect_stdout(shown):
                self.assertEqual(len(precheck.suite_apart("x")), found)
                self.assertEqual("NEEDS BAKE" in shown.getvalue(), code == 0)


if __name__ == "__main__":
    unittest.main()
