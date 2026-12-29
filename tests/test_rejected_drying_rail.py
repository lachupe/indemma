import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


class RejectedDryingRail(unittest.TestCase):
    def test_the_rail_and_pots_model_is_built_no_more(self):
        source = read("src", "runtime", "bodies", "object_variety.gd")
        body = source.split("static func build_drying_herbs(", 1)[1].split("\nstatic func ", 1)[0]
        for part in ("rail_frame(", ".cylinder("):
            self.assertNotIn(part, body)

    def test_no_two_hand_lines_of_room_76_stand_at_one_spot(self):
        rooms = json.loads(read("data", "overlays", "readings.json"))["rooms"]
        spots = [tuple(line["at"]) for line in rooms["mume:15777097"]["hand"] if "at" in line]
        self.assertEqual(len(spots), len(set(spots)))


if __name__ == "__main__":
    unittest.main()
