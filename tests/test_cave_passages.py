import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, space  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

PILOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "cave_shell_pilot.json")
WIDTH, HEIGHT = 8.0, 6.5


def passage(width=WIDTH):
    p = place([room(1, 10, 10, name="Within a Rocky Passage", chamber=False), room(2, 11, 10, chamber=False)])
    told = {"1": {"width": width, "height": HEIGHT}}
    space.passages_of(p.rooms, told)
    return p, told


class Passages(unittest.TestCase):
    def test_a_told_passage_sets_its_rooms_ways_and_ceiling_and_no_other(self):
        p, _told = passage()
        self.assertAlmostEqual(p.rooms["1"].way, WIDTH / 2)
        self.assertEqual(mesh.own_height(p, p.rooms["1"]), HEIGHT)
        self.assertAlmostEqual(p.rooms["2"].way, WAY_NARROW)
        self.assertEqual(p.rooms["2"].passage, 0.0)

    def test_its_hollow_is_no_wider_than_its_ways(self):
        p, _told = passage()
        f = StoreyField(p, 0)
        shape = f.shape(p.rooms["1"])
        self.assertLessEqual(shape[3] * 2, WIDTH + 0.1)
        self.assertGreater(shape[3] * 2, WIDTH - 1.5)

    def test_a_passage_needs_a_cave_room_with_rock_left_round_it(self):
        p, told = passage()
        p.rooms["1"].owner = "built"
        self.assertRaises(ValueError, space.passages_of, p.rooms, told)
        p, told = passage()
        self.assertRaises(ValueError, space.passages_of, p.rooms, {"1": {"width": 16.0, "height": HEIGHT}})

    def test_the_pilot_tells_only_the_rocky_passage(self):
        with open(PILOT) as handle:
            told = json.load(handle)["passages"]
        self.assertEqual(sorted(told), ["100528"])
        self.assertGreaterEqual(told["100528"]["width"], 7.0)
        self.assertLessEqual(told["100528"]["width"], 12.0)
        self.assertTrue(told["100528"]["why"])


if __name__ == "__main__":
    unittest.main()
