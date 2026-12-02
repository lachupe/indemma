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

    def run_move(self, carry):
        return hand_move.move(self.root, [self.room], [-1.0, -1.0, 0.0], "MAPEDIT.1119 one west of 8467", KEYS,
                              carry, False, out=self.said.append)

    def course(self):
        with open(os.path.join(self.root, "data", "overlays", "rivers_hand.json")) as handle:
            return json.load(handle)["courses"][0]["points"]

    def test_a_move_over_a_river_without_carry_is_refused_naming_the_course(self):
        code, _ = self.run_move(carry=False)
        self.assertEqual(code, 1)
        text = "\n".join(self.said)
        self.assertIn("REFUSED", text)
        self.assertIn("rivers_hand.json RV.1", text)
        self.assertIn("layout_hand.json space:under portal mume:14209402 down", text)
        self.assertEqual(self.course(), self.river)
        with open(self.spec) as handle:
            self.assertEqual(json.load(handle)["rooms"][0]["at"], [457.0, -52.0, 0.0])

    def test_with_carry_the_points_in_the_cell_shift_by_the_vector_and_nothing_else_moves(self):
        code, _ = self.run_move(carry=True)
        self.assertEqual(code, 0)
        self.assertEqual(self.course(), [[455.0, -52.25], [455.9, -53.2], [456.2, -53.3], [458.0, -52.25]])
        layer = place_by_hand.load_layer()
        self.assertEqual(layer["spaces"]["space:under"]["portals"]["mume:14209402 down"]["at"], [456.0, -53.4])
        with open(self.spec) as handle:
            spec = json.load(handle)
        self.assertEqual(spec["rooms"][0]["at"], [456.0, -53.0, 0.0])
        self.assertIn("MOVED MAPEDIT.1119", spec["rooms"][0]["evidence"])
        self.assertEqual(spec["rooms"][1]["at"], [457.0, -53.0, 0.0])
        self.assertEqual(spec["spaces"]["space:under"]["portals"]["map:8469 down"]["at"], [456.0, -53.4])

    def test_side_rows_of_the_room_and_of_its_neighbour_facing_it_are_listed_by_hand(self):
        _, found = self.run_move(carry=True)
        hand = {tie.where for tie in found if tie.kind == "hand"}
        self.assertIn("readings.json mume:14209402 waterfall", hand)
        self.assertIn("readings.json mume:5553256 waterfall (map:8467, beside the old cell)", hand)
        self.assertNotIn("readings.json mume:1 waterfall (map:8470, beside the old cell)", hand,
                         "8470's live line is another spec's: this spec's line for it is history")
        self.assertIn("CHECK BY HAND", "\n".join(self.said))
        travels = {tie.where for tie in found if tie.kind == "travels"}
        self.assertEqual(travels, {"heights_hand.json HS.9"})

    def test_a_dry_run_writes_nothing(self):
        code, found = hand_move.move(self.root, [self.room], [-1.0, -1.0, 0.0], "x", KEYS, False, True,
                                     out=self.said.append)
        self.assertEqual(code, 0)
        self.assertTrue(found)
        self.assertEqual(self.course(), self.river)

    def test_a_point_on_the_cell_edge_is_the_line_between_rooms_not_the_room(self):
        self.assertFalse(hand_move.inside([457.5, -52.0], [hand_move.cell_box(self.room)]))
        self.assertTrue(hand_move.inside([457.4, -52.0], [hand_move.cell_box(self.room)]))


if __name__ == "__main__":
    unittest.main()
