import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
import types  # noqa: E402

from bake.edges import exits  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402


def way(to, flags=("EXIT",), door_flags=(), name=""):
    return {"outgoing": list(to), "flags": list(flags), "door_flags": list(door_flags), "door_name": name}


def step_of(rooms):
    made = {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {}, "exits": ways, "coord": (at, 0, 0), "key": "mm:" + rid}
    return types.SimpleNamespace(catalogue=Catalogue(made))


class ExitDoors(unittest.TestCase):
    def test_a_plain_exit_has_no_door_facts(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}})
        self.assertEqual(exits.exit_doors(step), {})

    def test_a_hidden_door_is_secret_on_its_own_face_only(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"), ("HIDDEN",))}, "2": {"west": way(["1"], ("EXIT", "DOOR"))}})
        self.assertEqual(sorted(exits.exit_doors(step)), ["1:east"])
        self.assertTrue(exits.exit_doors(step)["1:east"]["secret"])

    def test_hidden_without_a_door_is_secret_too(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT",), ("HIDDEN",))}, "2": {}})
        self.assertEqual(sorted(exits.exit_doors(step)), ["1:east"])
        self.assertTrue(exits.exit_doors(step)["1:east"]["secret"])

    def test_a_door_takes_its_name_from_the_far_face(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"))}, "2": {"west": way(["1"], ("EXIT", "DOOR"), (), "gate")}})
        found = exits.exit_doors(step)
        self.assertEqual((found["1:east"]["label"], found["2:west"]["label"]), ("gate", "gate"))

    def test_a_far_face_that_does_not_lead_back_gives_no_name(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"))}, "2": {"west": way(["3"], ("EXIT", "DOOR"), (), "gate")}, "3": {}})
        self.assertNotIn("1:east", exits.exit_doors(step))

    def test_a_secret_door_with_a_name_is_marked(self):
        step = step_of({"1": {"up": way(["2"], ("EXIT", "DOOR"), ("HIDDEN",), "hatch")}, "2": {}})
        label = exits.exit_doors(step)["1:up"]["label"]
        self.assertTrue(label.endswith("hatch") and label != "hatch")

    def test_seamless_needs_all_three_flags(self):
        two = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"), ("NO_BLOCK", "NO_BREAK"))}, "2": {}})
        three = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"), ("NO_BLOCK", "NO_BREAK", "NO_PICK"))}, "2": {}})
        self.assertEqual(exits.exit_doors(two), {})
        self.assertTrue(exits.exit_doors(three)["1:east"]["seamless"])

    def test_a_delayed_door_is_listed(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT", "DOOR"), ("DELAYED",))}, "2": {}})
        self.assertTrue(exits.exit_doors(step)["1:east"]["delayed"])


class Unplaced(unittest.TestCase):
    def test_an_exit_on_a_side_or_a_storey_has_its_place(self):
        step = step_of({"1": {"east": way(["2"]), "up": way(["2"])}, "2": {}})
        self.assertEqual(exits.unplaced(step), [])

    def test_an_exit_in_no_direction_is_listed_with_its_rooms(self):
        step = step_of({"1": {"unknown": way(["2"])}, "2": {}})
        self.assertEqual(exits.unplaced(step), [{"room": "1", "dir": "unknown", "to": ["2"]}])

    def test_a_row_that_is_no_exit_is_not_listed(self):
        step = step_of({"1": {"unknown": way(["2"], ())}, "2": {}})
        self.assertEqual(exits.unplaced(step), [])

    def test_rooms_are_listed_in_number_order(self):
        step = step_of({"10": {"unknown": way(["2"])}, "9": {"unknown": way(["2"])}, "2": {}})
        self.assertEqual([row["room"] for row in exits.unplaced(step)], ["9", "10"])


if __name__ == "__main__":
    unittest.main()
