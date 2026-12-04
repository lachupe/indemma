"""FIX.791 step 8: a hand move carries what is tied to the room, or is refused naming each tie (tools/hand_move.py)."""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import hand_move  # noqa: E402
import place_by_hand  # noqa: E402

KEYS = {"8469": "mume:14209402", "8467": "mume:5553256", "8470": "mume:1"}


def write(root, parts, value, indent="\t"):
    path = os.path.join(root, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(json.dumps(value, indent=indent) + "\n")
    return path


class HandMoveTest(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="hand_move_")
        self.spec = write(self.root, ("tools", "place_by_hand", "waterfall.json"), {
            "name": "waterfall", "who": "the user",
            "rooms": [{"room": "map:8469", "frame": "", "at": [457.0, -52.0, 0.0], "evidence": "north of 8467"},
                      {"room": "map:8467", "frame": "", "at": [457.0, -53.0, 0.0], "evidence": "the pool"},
                      {"room": "map:8470", "frame": "", "at": [456.0, -52.0, 0.0], "evidence": "the spring"}],
            "spaces": {"space:under": {"rooms": ["map:8468"], "front": "map:8469 down",
                                       "portals": {"map:8469 down": {"at": [457.0, -52.4], "size": [0.3, 0.3]}}}}})
        self.river = [[455.0, -52.25], [456.9, -52.2], [457.2, -52.3], [458.0, -52.25]]
        write(self.root, ("data", "overlays", "rivers_hand.json"),
              {"courses": [{"id": "RV.1", "points": [list(p) for p in self.river], "width": 0.5}]})
        write(self.root, ("data", "overlays", "readings.json"), {"rooms": {
            "mume:14209402": {"waterfall": {"side": "south", "role": "top"}},
            "mume:5553256": {"waterfall": {"side": "north", "role": "foot"}},
            "mume:1": {"waterfall": {"side": "east", "role": "foot"}}}})
        write(self.root, ("data", "overlays", "heights_hand.json"),
              {"statements": [{"id": "HS.9", "kind": "above", "rooms": ["8469", "8467"]}]})
        self.addCleanup(setattr, place_by_hand, "LAYER", place_by_hand.LAYER)
        place_by_hand.LAYER = os.path.join(self.root, "data", "overlays", "layout_hand.json")
        with open(place_by_hand.LAYER, "w") as handle:
            handle.write("{}\n")
        place_by_hand.write_layer({"rooms": {
            "mume:5553256": {"position": {"at": [457.0, -53.0, 0.0], "evidence": "the pool (tools/place_by_hand.py, waterfall)"}},
            "mume:1": {"position": {"at": [456.0, -52.0, 0.0], "evidence": "an older spec's (tools/place_by_hand.py, older)"}}},
            "spaces": {"space:under": {
            "front": "mume:14209402 down", "rooms": ["mume:13560506"],
            "portals": {"mume:14209402 down": {"at": [457.0, -52.4], "size": [0.3, 0.3]}}}}})
        self.room = hand_move.Room("8469", KEYS["8469"], [457.0, -52.0, 0.0], [1.0, 1.0], self.spec)
        self.said = []

    def run_move(self, **decisions):
        return hand_move.move(self.root, [self.room], [-1.0, -1.0, 0.0], "MAPEDIT.1119 one west of 8467", KEYS,
                              decisions, False, out=self.said.append)

    def course(self):
        with open(os.path.join(self.root, "data", "overlays", "rivers_hand.json")) as handle:
            return json.load(handle)["courses"][0]["points"]

    def spec_now(self):
        with open(self.spec) as handle:
            return json.load(handle)

    def ids(self):
        _, found = hand_move.move(self.root, [self.room], [-1.0, -1.0, 0.0], "x", KEYS, {}, True, out=self.said.append)
        return {tie.id for tie in found}

    def test_each_tie_is_listed_with_an_id(self):
        self.assertEqual(self.ids(), {"river:RV.1#1", "river:RV.1#2", "portal:under", "reading:8469.waterfall",
                                      "reading:8467.waterfall", "heights:HS.9"})

    def test_undecided_ties_are_refused_naming_them_and_nothing_moves(self):
        code, _ = self.run_move(carry="river:RV.1#1,river:RV.1#2")
        self.assertEqual(code, 1)
        text = "\n".join(self.said)
        self.assertIn("REFUSED", text)
        self.assertIn("undecided: portal:under", text)
        self.assertNotIn("river:RV.1#1,", text.split("undecided:")[1])
        self.assertEqual(self.course(), self.river)
        self.assertEqual(self.spec_now()["rooms"][0]["at"], [457.0, -52.0, 0.0])

    def test_carry_all_shifts_the_points_in_the_cell_by_the_vector_and_nothing_else_moves(self):
        code, _ = self.run_move(carry="all")
        self.assertEqual(code, 0)
        self.assertEqual(self.course(), [[455.0, -52.25], [455.9, -53.2], [456.2, -53.3], [458.0, -52.25]])
        layer = place_by_hand.load_layer()
        self.assertEqual(layer["spaces"]["space:under"]["portals"]["mume:14209402 down"]["at"], [456.0, -53.4])
        spec = self.spec_now()
        self.assertEqual(spec["rooms"][0]["at"], [456.0, -53.0, 0.0])
        self.assertIn("MOVED MAPEDIT.1119", spec["rooms"][0]["evidence"])
        self.assertEqual(spec["rooms"][1]["at"], [457.0, -53.0, 0.0])
        self.assertEqual(spec["spaces"]["space:under"]["portals"]["map:8469 down"]["at"], [456.0, -53.4])

    def test_a_kept_tie_stays_put_in_a_mixed_move_and_the_evidence_names_each_choice(self):
        code, _ = self.run_move(carry="river:RV.1#1,reading:8469.waterfall,heights:HS.9",
                                keep="river:RV.1#2,portal:under,reading:8467.waterfall")
        self.assertEqual(code, 0)
        self.assertEqual(self.course(), [[455.0, -52.25], [455.9, -53.2], [457.2, -52.3], [458.0, -52.25]])
        layer = place_by_hand.load_layer()
        self.assertEqual(layer["spaces"]["space:under"]["portals"]["mume:14209402 down"]["at"], [457.0, -52.4])
        evidence = self.spec_now()["rooms"][0]["evidence"]
        self.assertIn("carried: heights:HS.9, reading:8469.waterfall, river:RV.1#1", evidence)
        self.assertIn("kept: portal:under, reading:8467.waterfall, river:RV.1#2", evidence)

    def test_dropped_ties_are_removed(self):
        code, _ = self.run_move(drop="river:RV.1#1,portal:under", carry="all")
        self.assertEqual(code, 0)
        self.assertEqual(self.course(), [[455.0, -52.25], [456.2, -53.3], [458.0, -52.25]])
        self.assertNotIn("mume:14209402 down", place_by_hand.load_layer()["spaces"]["space:under"].get("portals", {}))
        self.assertNotIn("map:8469 down", self.spec_now()["spaces"]["space:under"]["portals"])
        self.assertIn("dropped: portal:under, river:RV.1#1", self.spec_now()["rooms"][0]["evidence"])

    def test_a_choice_a_tie_does_not_allow_or_an_unknown_id_is_refused(self):
        code, _ = self.run_move(carry="all", drop="reading:8469.waterfall,river:RV.9#0")
        self.assertEqual(code, 1)
        text = "\n".join(self.said)
        self.assertIn("reading:8469.waterfall: cannot drop", text)
        self.assertIn("river:RV.9#0: no such tie", text)

    def test_a_side_of_the_room_dropped_goes_through_its_writer(self):
        path = write(self.root, ("data", "overlays", "sides_hand.json"), {"_comment": [], "lines": {
            "cliffs": {"kind": "cliff", "sides": ["8469 north", "8470 west"], "origin": "hand", "evidence": "the user", "way": "up"}}},
            indent=1)
        self.assertIn("side:8469.N", self.ids())
        code, _ = self.run_move(carry="all", drop="side:8469.N")
        self.assertEqual(code, 0)
        with open(path) as handle:
            line = json.load(handle)["lines"]["cliffs"]
        self.assertEqual(line["sides"], ["8470 west"])
        self.assertIn("Dropped 8469 north", line["evidence"])

    def test_the_neighbour_of_another_spec_is_not_read_and_a_dry_run_writes_nothing(self):
        self.assertNotIn("reading:8470.waterfall", self.ids())
        self.assertEqual(self.course(), self.river)

    def test_a_point_on_the_cell_edge_is_the_line_between_rooms_not_the_room(self):
        self.assertFalse(hand_move.inside([457.5, -52.0], [hand_move.cell_box(self.room)]))
        self.assertTrue(hand_move.inside([457.4, -52.0], [hand_move.cell_box(self.room)]))


if __name__ == "__main__":
    unittest.main()
