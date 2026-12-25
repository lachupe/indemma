"""FIX.1208: the comparison of the way records' ends with the GDScript rules' lists every end that differs, and nothing else."""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import way_ends_agree as agree  # noqa: E402


class WayEndsAgreeTest(unittest.TestCase):
    def test_a_rounding_of_the_dump_is_no_difference(self):
        records = {"2:down": {"way": "ladder", "at": [1.0, 2.0], "reach": -1.0}}
        rules = {"2:down": {"way": "ladder", "at": [1.01, 2.0], "reach": -1.0}}
        self.assertEqual(agree.differences(records, rules), [])

    def test_each_field_and_each_missing_end_is_listed(self):
        records = {"10:up": {"way": "stairs", "at": [0.0, 0.0]}, "3:up": {"way": "x"}, "2:down": {"way": "ladder"}}
        rules = {"10:up": {"way": "ladder", "at": [0.0, 0.5]}, "2:down": {"way": "ladder"}}
        found = agree.differences(records, rules)
        self.assertEqual([(key, field) for key, field, _, _ in found], [("3:up", "end"), ("10:up", "at"), ("10:up", "way")])

    def test_two_dumps_of_one_source_or_one_without_a_source_are_refused(self):
        self.assertEqual(agree.refusal({"source": "records"}, {"source": "records"}).startswith("both dumps"), True)
        self.assertNotEqual(agree.refusal({"source": "rules"}, {"ends": {}}), "")
        self.assertNotEqual(agree.refusal({"source": "none"}, {"source": "rules"}), "")
        self.assertEqual(agree.refusal({"source": "records"}, {"source": "rules"}), "")

    def test_a_refused_pair_exits_with_its_own_code(self):
        with tempfile.TemporaryDirectory() as folder:
            paths = []
            for name, source in (("a", "rules"), ("b", "rules")):
                path = os.path.join(folder, name + ".json")
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump({"source": source, "ends": {}}, handle)
                paths.append(path)
            with mock.patch.object(sys, "argv", ["way_ends_agree", *paths]), contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(agree.main(), agree.REFUSED)
        self.assertNotIn(agree.REFUSED, (0, 1))

    def _cause(self, mine, theirs, fields):
        return agree.cause_of(mine, theirs, fields)

    def test_an_open_deathtrap_end_stands_apart_from_a_fault(self):
        mine = {"way": "ladder", "facing_way": "arrow", "drawn_here": False, "no_opening": True}
        theirs = {"way": "ladder", "drawn_here": True}
        self.assertEqual(self._cause(mine, theirs, ["way"]), agree.DEATHTRAP)
        self.assertNotIn(agree.DEATHTRAP, agree.FAULTS)

    def test_a_deathtrap_end_stands_apart_whatever_the_rules_draw(self):
        mine = {"way": "hole", "facing_way": "arrow", "drawn_here": False, "no_opening": True, "branch": "toward"}
        theirs = {"way": "slope", "facing_way": "arrow", "drawn_here": False, "branch": "ground"}
        self.assertEqual(self._cause(mine, theirs, ["branch", "way"]), agree.DEATHTRAP)

    def test_a_spot_the_shell_seat_moved_is_named_only_from_the_spot_before_the_seat(self):
        theirs = {"way": "climb", "at": [1.0, 2.0], "branch": "free", "support": {"kind": "none"}}
        mine = dict(theirs, at=[3.0, 2.0], bake={"seated_by": "shell", "unseated_at": [1.0, 2.0]})
        self.assertEqual(self._cause(mine, theirs, ["at"]), agree.SEAT)
        self.assertNotIn(agree.SEAT, agree.FAULTS + agree.OPEN)
        elsewhere = dict(mine, bake={"seated_by": "shell", "unseated_at": [2.0, 2.0]})
        self.assertEqual(self._cause(elsewhere, theirs, ["at"]), agree.FREE)
        unseated = dict(mine, bake={"unseated_at": [1.0, 2.0]})
        self.assertEqual(self._cause(unseated, theirs, ["at"]), agree.FREE)
        self.assertEqual(self._cause(dict(mine, way="ladder"), theirs, ["at", "way"]), agree.FREE)

    def test_a_reach_is_the_shell_floor_rise_only_when_the_rise_accounts_for_it(self):
        theirs = {"way": "slope", "reach": 4.6}
        mine = {"way": "slope", "reach": 4.0, "bake": {"shell_rise": 0.6}}
        self.assertEqual(self._cause(mine, theirs, ["reach"]), agree.RISE)
        self.assertEqual(self._cause(dict(mine, reach=3.0), theirs, ["reach"]), agree.REACH)
        self.assertEqual(self._cause(dict(mine, bake={"seated_by": "shell"}), theirs, ["reach"]), agree.REACH)
        self.assertIn(agree.REACH, agree.OPEN)

    def test_what_the_seat_does_not_account_for_stays_open(self):
        theirs = {"way": "slope", "at": [1.0, 2.0], "reach": 4.6}
        mine = {"way": "slope", "at": [3.0, 2.0], "reach": 3.0, "bake": {"seated_by": "shell", "unseated_at": [1.0, 2.0]}}
        self.assertEqual(self._cause(mine, theirs, ["at", "reach"]), agree.REACH)

    def test_a_pulled_end_and_a_plate_fit_without_a_channel_are_named_and_stay_open(self):
        theirs = {"way": "slope", "at": [1.0, 2.0]}
        pulled = {"way": "slope", "at": [1.0, 1.0], "stepped": "pulled"}
        self.assertEqual(self._cause(pulled, theirs, ["at", "stepped"]), agree.PULLED)
        fitted = {"way": "slope", "at": [1.0, 1.0], "plate_fit": "moved"}
        self.assertEqual(self._cause(fitted, theirs, ["at", "plate_fit"]), agree.FITTED)
        self.assertTrue({agree.PULLED, agree.FITTED} <= set(agree.OPEN))

    def test_what_the_bake_says_of_its_seat_is_not_compared(self):
        records = {"1:up": {"way": "climb", "bake": {"seated_by": "shell"}}}
        self.assertEqual(agree.differences(records, {"1:up": {"way": "climb"}}), [])

    def test_an_arrow_without_no_opening_is_no_deathtrap(self):
        mine = {"way": "ladder", "facing_way": "arrow", "drawn_here": False}
        theirs = {"way": "ladder", "drawn_here": True}
        self.assertEqual(self._cause(mine, theirs, ["way"]), agree.OTHER)

    def test_a_deck_ladder_against_free_stairs_is_not_excused_by_a_deathtrap_or_a_plate_fit(self):
        mine = {"way": "ladder", "branch": "deck ladder", "support": {"kind": "deck"}, "plate_fit": "support", "plate_channel": True}
        theirs = {"way": "stairs", "branch": "free", "support": {"kind": "none"}}
        self.assertEqual(self._cause(mine, theirs, ["way", "branch", "support"]), agree.DECK)
        self.assertEqual(self._cause(mine, theirs, ["way"]), agree.DECK)

    def test_a_free_ladder_against_free_stairs_elsewhere_is_a_fault_even_with_a_plate_fit(self):
        mine = {"way": "ladder", "at": [1.0, 2.0], "branch": "free", "support": {"kind": "none"}, "plate_fit": "nowhere", "plate_channel": True}
        theirs = {"way": "stairs", "at": [3.0, 2.0], "branch": "free", "support": {"kind": "none"}}
        self.assertEqual(self._cause(mine, theirs, ["way", "at"]), agree.FREE)

    def test_a_plate_fit_stands_apart_only_over_a_channel(self):
        mine = {"way": "climb", "at": [1.0, 2.0], "plate_fit": "nowhere", "plate_channel": True}
        theirs = {"way": "climb", "at": [1.0, 3.0]}
        self.assertEqual(self._cause(mine, theirs, ["at"]), agree.PLATE)
        self.assertNotIn(agree.PLATE, agree.FAULTS)
        self.assertEqual(self._cause({"way": "climb", "at": [1.0, 2.0], "plate_fit": "support"}, theirs, ["at"]), agree.OTHER)

    def test_a_difference_at_a_deck_ladder_or_a_free_climb_is_a_fault(self):
        deck = {"way": "ladder", "support": {"kind": "deck"}, "branch": "deck ladder"}
        self.assertEqual(self._cause(deck, dict(deck, branch="free"), ["branch"]), agree.DECK)
        free = {"way": "climb", "support": {"kind": "none"}, "branch": "free"}
        self.assertEqual(self._cause(free, dict(free, at=[1.0, 1.0]), ["at"]), agree.FREE)
        self.assertEqual(self._cause({"support": {"kind": "face"}}, {"support": {"kind": "post"}}, ["support"]), agree.LEAN)
        for cause in (agree.DECK, agree.FREE, agree.LEAN):
            self.assertIn(cause, agree.FAULTS)

    def test_other_and_every_fault_print_both_sides(self):
        with tempfile.TemporaryDirectory() as folder:
            paths = []
            for name, source, way in (("a", "records", "ladder"), ("b", "rules", "stairs")):
                path = os.path.join(folder, name + ".json")
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump({"source": source, "ends": {"7:down": {"way": way, "branch": "free", "support": {"kind": "none"}}}}, handle)
                paths.append(path)
            out = io.StringIO()
            with mock.patch.object(sys, "argv", ["way_ends_agree", *paths]), contextlib.redirect_stdout(out):
                self.assertEqual(agree.main(), 1)
        self.assertIn("room 7, direction down", out.getvalue())
        self.assertIn('"way": "ladder"', out.getvalue())
        self.assertIn('"way": "stairs"', out.getvalue())

    def test_support_and_branch_are_compared_and_counted_by_end(self):
        records = {"1:up": {"support": {"kind": "deck"}, "branch": "deck ladder"}, "2:up": {"way": "a", "plate_fit": "nowhere", "plate_channel": True}}
        rules = {"1:up": {"support": {"kind": "face"}, "branch": "free"}, "2:up": {"way": "b"}}
        found = agree.differences(records, rules)
        self.assertEqual(sorted({field for key, field, _, _ in found if key == "1:up"}), ["branch", "support"])
        self.assertEqual(agree.causes(records, rules, found), {"1:up": agree.DECK, "2:up": agree.PLATE})


if __name__ == "__main__":
    unittest.main()
