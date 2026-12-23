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
        mine = {"way": "ladder", "facing_way": "arrow", "drawn_here": False}
        theirs = {"way": "ladder", "drawn_here": True}
        self.assertEqual(self._cause(mine, theirs, ["way"]), agree.DEATHTRAP)
        self.assertNotIn(agree.DEATHTRAP, agree.FAULTS)

    def test_a_channel_plate_fit_stands_apart_from_a_fault(self):
        mine = {"way": "climb", "at": [1.0, 2.0], "plate_fit": "channel"}
        theirs = {"way": "climb", "at": [1.0, 3.0]}
        self.assertEqual(self._cause(mine, theirs, ["at"]), agree.PLATE)
        self.assertNotIn(agree.PLATE, agree.FAULTS)

    def test_a_difference_at_a_deck_ladder_or_a_free_climb_is_a_fault(self):
        deck = {"way": "ladder", "support": {"kind": "deck"}, "branch": "deck ladder"}
        self.assertEqual(self._cause(deck, dict(deck, branch="free"), ["branch"]), agree.DECK)
        free = {"way": "climb", "support": {"kind": "none"}, "branch": "free"}
        self.assertEqual(self._cause(free, dict(free, at=[1.0, 1.0]), ["at"]), agree.FREE)
        self.assertEqual(self._cause({"support": {"kind": "face"}}, {"support": {"kind": "post"}}, ["support"]), agree.LEAN)
        for cause in (agree.DECK, agree.FREE, agree.LEAN):
            self.assertIn(cause, agree.FAULTS)

    def test_support_and_branch_are_compared_and_counted_by_end(self):
        records = {"1:up": {"support": {"kind": "deck"}, "branch": "deck ladder"}, "2:up": {"way": "a", "plate_fit": "channel"}}
        rules = {"1:up": {"support": {"kind": "face"}, "branch": "free"}, "2:up": {"way": "b"}}
        found = agree.differences(records, rules)
        self.assertEqual(sorted({field for key, field, _, _ in found if key == "1:up"}), ["branch", "support"])
        self.assertEqual(agree.causes(records, rules, found), {"1:up": agree.DECK, "2:up": agree.PLATE})


if __name__ == "__main__":
    unittest.main()
