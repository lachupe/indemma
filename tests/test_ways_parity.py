import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import ways_parity  # noqa: E402
from bake.ways import carried, plate  # noqa: E402

REFERENCE = {
    "schema": 1,
    "tool": "the reference",
    "ends": {
        "1": {"up": {"at": [0.0, 1.0], "way": "stairs", "placed_by": "rule a", "far": "2"}},
        "2": {"down": {"at": [0.0, -1.0], "way": "hole", "placed_by": "rule a", "far": "1"},
              "up": {"at": [1.0, 0.0], "way": "ladder", "placed_by": "rule b", "far": "3"}},
    },
    "sides": {"schema": 1, "rows": {"1:east|2:west": {"kind": "open", "drawer": "none"}, "2:north|3:south": {"kind": "door", "drawer": "kit"}}},
}


def ours():
    made = copy.deepcopy(REFERENCE)
    made["tool"] = "the port"
    return made


def states(report):
    return {section: found["state"] for section, found in report.items()}


class Comparer(unittest.TestCase):
    def test_a_file_equal_but_for_its_tool_passes_whole(self):
        report = ways_parity.compare(ours(), REFERENCE)
        self.assertEqual(set(states(report).values()), {"EQUAL", "NAMED APART"})
        self.assertEqual(report["tool"]["state"], "NAMED APART")
        self.assertTrue(ways_parity.passes(report, True))

    def test_no_ends_at_all_is_named_and_fails_only_whole(self):
        made = ours()
        del made["ends"]
        report = ways_parity.compare(made, REFERENCE)
        self.assertEqual(report["ends"], {"state": "NOT PORTED", "rows": 3})
        self.assertTrue(ways_parity.passes(report, False))
        self.assertFalse(ways_parity.passes(report, True))

    def test_a_rule_none_of_whose_ends_are_made_is_named_beside_the_proved_ones(self):
        made = ours()
        del made["ends"]["2"]["up"]
        report = ways_parity.compare(made, REFERENCE)
        self.assertEqual(report["ends rule b"]["state"], "NOT PORTED")
        self.assertEqual(report["ends rule a"]["state"], "EQUAL")
        self.assertEqual(report["ends rule a"]["rows"], 2)

    def test_an_end_missing_from_a_rule_we_make_differs(self):
        made = ours()
        del made["ends"]["1"]
        found = ways_parity.compare(made, REFERENCE)["ends rule a"]
        self.assertEqual((found["state"], found["missing"]), ("DIFFERENT", 1))

    def test_a_changed_field_of_an_end_is_counted_under_its_name(self):
        made = ours()
        made["ends"]["1"]["up"]["at"] = [0.0, 1.5]
        found = ways_parity.compare(made, REFERENCE)["ends rule a"]
        self.assertEqual(found["fields"], {"at": 1})
        self.assertFalse(ways_parity.passes({"ends rule a": found}, False))

    def test_an_end_placed_by_another_rule_differs_under_the_references_rule(self):
        made = ours()
        made["ends"]["2"]["up"]["placed_by"] = "rule a"
        report = ways_parity.compare(made, REFERENCE)
        self.assertEqual(report["ends rule b"]["fields"], {"placed_by": 1})

    def test_an_end_the_reference_has_not_differs(self):
        made = ours()
        made["ends"]["3"] = {"down": {"placed_by": "rule b"}}
        report = ways_parity.compare(made, REFERENCE)
        self.assertEqual((report["ends (none)"]["state"], report["ends (none)"]["extra"]), ("DIFFERENT", 1))

    def test_the_rooms_in_another_order_differ(self):
        made = ours()
        made["ends"] = {room: made["ends"][room] for room in ("2", "1")}
        self.assertEqual(ways_parity.compare(made, REFERENCE)["ends order"]["state"], "DIFFERENT")

    def test_a_side_row_is_compared_by_key_and_field(self):
        made = ours()
        made["sides"]["rows"]["1:east|2:west"]["drawer"] = "kit"
        del made["sides"]["rows"]["2:north|3:south"]
        found = ways_parity.compare(made, REFERENCE)["sides"]
        self.assertEqual((found["fields"], found["missing"]), ({"drawer": 1}, 1))

    def test_the_sides_own_fields_are_sections(self):
        made = ours()
        made["sides"]["schema"] = 2
        self.assertEqual(ways_parity.compare(made, REFERENCE)["sides.schema"]["state"], "DIFFERENT")

    def test_no_sides_is_named(self):
        made = ours()
        del made["sides"]
        report = ways_parity.compare(made, REFERENCE)
        self.assertEqual(report["sides"]["state"], "NOT PORTED")
        self.assertEqual(report["sides.schema"]["state"], "NOT PORTED")


class Carried(unittest.TestCase):
    TABLE = {"sides": {"schema": 3.0, "rows": {"1:east|2:west": {"kind": "door", "by": {"kind": "words"}, "disagree": ["x"], "faces": {"a": {"room": "1"}}}}}}

    def test_a_row_is_carried_less_its_prose_and_nothing_else(self):
        section = carried.sides(self.TABLE)
        self.assertEqual(section, {"schema": 3, "rows": {"1:east|2:west": {"kind": "door", "faces": {"a": {"room": "1"}}}}})

    def test_every_number_is_carried_as_a_real_and_a_flag_stays_a_flag(self):
        table = {"sides": {"schema": 1, "rows": {"k": {"opening": {"width": 2, "at": [8, 0.5]}, "secret": False, "cover": None}}}}
        self.assertEqual(ways_parity.text(carried.sides(table)),
                         '{"rows":{"k":{"cover":null,"opening":{"at":[8.0,0.5],"width":2.0},"secret":false}},"schema":1.0}')

    def test_the_edge_table_is_left_as_it_was(self):
        before = copy.deepcopy(self.TABLE)
        carried.sides(self.TABLE)
        self.assertEqual(self.TABLE, before)

    def test_a_table_without_sides_is_refused(self):
        for table in ({}, {"sides": []}, None):
            with self.assertRaises(carried.NoSides):
                carried.sides(table)

    def test_rows_are_counted_by_kind(self):
        section = {"rows": {"a": {"kind": "door"}, "b": {"kind": "door"}, "c": {"kind": "open"}, "d": {}}}
        self.assertEqual(carried.counts(section), {"side door": 2, "side open": 1, "side ": 1})


class Plate(unittest.TestCase):
    def test_only_a_way_down_that_fits_nowhere_is_named(self):
        ends = {"1": {"down": {"plate_fit": "nowhere", "room_name": "A Pit", "way": "hole"}, "up": {"plate_fit": "nowhere"}},
                "2": {"down": {"plate_fit": "moved"}}, "3": {"down": {}}, "4": {"up": {}}}
        self.assertEqual(plate.unfitted(ends), ["1 (A Pit): its way down's opening (hole) fits on no spot of its plate"])

    def test_the_bake_stops_only_past_the_ceiling(self):
        most = plate.ceiling(ROOT)
        one = {"down": {"plate_fit": "nowhere"}}
        self.assertFalse(plate.over({str(i): one for i in range(most)}, ROOT)[1])
        self.assertTrue(plate.over({str(i): one for i in range(most + 1)}, ROOT)[1])

    def test_no_ratchet_file_allows_none(self):
        self.assertEqual(plate.ceiling(os.path.join(ROOT, "tests", "fixtures", "ground_map")), 0)


if __name__ == "__main__":
    unittest.main()
