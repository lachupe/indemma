"""tools/world_caves_spec.py front_of(): a cave instance's front is a way INTO the cave, never a way out read backwards."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import world_caves_spec as spec  # noqa: E402


def room(name, terrain, exits):
    return {"name": name, "terrain": terrain, "exits": exits, "body": ""}


class FrontOf(unittest.TestCase):
    def test_a_one_way_way_out_is_not_the_way_in(self):
        # 17874 Bottom of the Well: entered by 2123 down, left by a one-way exit west to 2122, whose east leads to 2123.
        rooms = {"2122": room("Forgotten Trail", "ROAD", {"east": "2123"}),
                 "2123": room("Thinker's Hill", "HILLS", {"west": "2122", "down": "17874"}),
                 "17874": room("Bottom of the Well", "CAVERN", {"west": "2122"})}
        self.assertEqual(spec.front_of(rooms, {"17874"}, ["17874"], set()), ("2123", "down"))

    def test_every_front_leads_into_its_group(self):
        rooms = {"1": room("Field", "FIELD", {"east": "2", "north": "3"}),
                 "2": room("A Cave", "CAVERN", {"west": "1"}),
                 "3": room("Hill", "HILLS", {"south": "1"})}
        front = spec.front_of(rooms, {"2"}, ["2"], set())
        self.assertIn(rooms[front[0]]["exits"][front[1]], {"2"})

    def test_no_way_in_falls_back_to_the_reversed_way_out(self):
        rooms = {"1": room("Field", "FIELD", {}), "2": room("A Cave", "CAVERN", {"west": "1"})}
        self.assertEqual(spec.front_of(rooms, {"2"}, ["2"], set()), ("1", "east"))


if __name__ == "__main__":
    unittest.main()
