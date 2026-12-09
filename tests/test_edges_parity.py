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


class LayoutLooks(unittest.TestCase):
    TABLE = {"doors": {"1:east": {"look": "growth"}, "2:west": {"look": "growth"}, "3:north": {"look": ""}}}

    def test_every_answer_the_layout_got_matching_the_table_is_no_difference(self):
        found = edges_parity.looks_census({"1:east": ["growth"], "3:north": [""]}, self.TABLE)
        self.assertEqual((found["faces"], found["answers"], found["differ"]), (2, 2, []))

    def test_an_answer_the_table_does_not_hold_differs(self):
        found = edges_parity.looks_census({"1:east": ["growth", "rock"]}, self.TABLE)
        self.assertEqual(found["differ"], [("1:east", "rock", "growth")])

    def test_a_face_the_table_holds_no_door_on_wants_no_look(self):
        found = edges_parity.looks_census({"9:south": ["wall"], "9:west": [""]}, self.TABLE)
        self.assertEqual(found["differ"], [("9:south", "wall", "")])


class Way:
    def __init__(self, to):
        self.to = [str(target) for target in to]


class Room:
    def __init__(self, rid, to):
        self.id, self.exits = rid, [Way(to)]


class Seed:
    def __init__(self, ways):
        self.rooms = [Room(rid, to) for rid, to in ways.items()]

    def by_id(self):
        return {room.id: room for room in self.rooms}


class Cut(unittest.TestCase):
    def test_a_cut_holds_the_rooms_within_its_steps(self):
        seed = Seed({1: [2], 2: [3], 3: [4], 4: []})
        self.assertEqual(edges_parity.rooms_near(seed, 1, 2), {1, 2, 3})

    def test_a_room_that_only_leads_in_is_near(self):
        seed = Seed({1: [], 2: [1], 3: [2]})
        self.assertEqual(edges_parity.rooms_near(seed, 1, 1), {1, 2})

    def test_a_way_to_a_room_off_the_map_adds_none(self):
        seed = Seed({1: [9], 2: []})
        self.assertEqual(edges_parity.rooms_near(seed, 1, 3), {1})


if __name__ == "__main__":
    unittest.main()
