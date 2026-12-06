import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import edges_parity  # noqa: E402

REFERENCE = {
    "schema": 1,
    "rooms": 3,
    "edges": [{"key": "1:east|2:west", "kind": "open", "passage": "walk"}, {"key": "2:north|", "kind": "closed"}],
    "doors": {"1:east": {"leaf": "kit"}, "2:west": {"leaf": "kit"}},
}


def copy(table):
    import copy as copier
    return copier.deepcopy(table)


class Parity(unittest.TestCase):
    def test_a_table_equals_itself_in_every_section(self):
        report = edges_parity.compare(copy(REFERENCE), REFERENCE)
        self.assertEqual({found["state"] for found in report.values()}, {"EQUAL"})

    def test_a_section_the_port_does_not_make_is_named_not_passed(self):
        ours = copy(REFERENCE)
        del ours["doors"]
        report = edges_parity.compare(ours, REFERENCE)
        self.assertEqual(report["doors"]["state"], "NOT PORTED")
        self.assertEqual(report["edges"]["state"], "EQUAL")

    def test_a_changed_field_is_counted_under_its_name(self):
        ours = copy(REFERENCE)
        ours["edges"][0]["passage"] = "swim"
        found = edges_parity.compare(ours, REFERENCE)["edges"]
        self.assertEqual(found["state"], "DIFFERENT")
        self.assertEqual(found["fields"], {"passage": 1})

    def test_a_field_only_one_side_holds_differs(self):
        ours = copy(REFERENCE)
        del ours["edges"][0]["passage"]
        self.assertEqual(edges_parity.compare(ours, REFERENCE)["edges"]["fields"], {"passage": 1})

    def test_a_record_missing_or_added_differs(self):
        ours = copy(REFERENCE)
        ours["edges"].pop()
        ours["doors"]["3:up"] = {}
        report = edges_parity.compare(ours, REFERENCE)
        self.assertEqual((report["edges"]["missing"], report["edges"]["extra"]), (1, 0))
        self.assertEqual((report["doors"]["missing"], report["doors"]["extra"]), (0, 1))

    def test_the_order_of_the_edges_is_part_of_the_table(self):
        ours = copy(REFERENCE)
        ours["edges"].reverse()
        found = edges_parity.compare(ours, REFERENCE)["edges"]
        self.assertEqual(found["state"], "DIFFERENT")
        self.assertTrue(found["order"])

    def test_a_section_the_reference_lacks_differs(self):
        ours = copy(REFERENCE)
        ours["extra"] = {}
        self.assertEqual(edges_parity.compare(ours, REFERENCE)["extra"]["state"], "DIFFERENT")

    def test_a_number_differs_from_its_text(self):
        ours = copy(REFERENCE)
        ours["rooms"] = "3"
        self.assertEqual(edges_parity.compare(ours, REFERENCE)["rooms"]["state"], "DIFFERENT")


if __name__ == "__main__":
    unittest.main()
