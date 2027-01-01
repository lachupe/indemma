"""FEAT.897: a mined tunnel whose words call its ceiling low and its walls grey stands low and grey in the cave shell, at the hand values of
data/cave_shell_pilot.json, with room for a walker and closed all round.

    python3 -m unittest tests.test_low_mined_tunnel
"""
import itertools
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import mesh, space, tone  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared import mapxml  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

ROOM = "119254"
WALKER = 1.8
OVER_WALKER = 0.4


def pilot():
    with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
        return json.load(handle)


def run():
    """A mined tunnel between two others, its height the hand's."""
    p = place([room(1, 9, 10, owner="rough", chamber=False), room(ROOM, 10, 10, owner="rough", chamber=False), room(3, 10, 11, owner="rough", chamber=False)],
              [("1", ROOM), (ROOM, "3")])
    space.fill(p, {}, {"ceiling": pilot()["ceiling"]}, {}, {})
    return p


class LowMinedTunnel(unittest.TestCase):
    def test_it_is_lower_than_a_passage_of_no_told_height_and_its_neighbours_are_not(self):
        p = run()
        self.assertLessEqual(mesh.room_height(p, p.rooms[ROOM]), 0.8 * mesh.HEIGHT["passage"])
        self.assertEqual({mesh.room_height(p, p.rooms[k]) for k in ("1", "3")}, {mesh.HEIGHT["passage"]})

    def test_a_walker_clears_the_ceiling_the_whole_way_through(self):
        p = run()
        f = StoreyField(p, 0)
        for _a, _b, _way, path in p.links:
            for (ax, ay), (bx, by) in itertools.pairwise(path):
                t = np.linspace(0, 1, 40)
                floor, ceiling = mesh.heights(f, ax + (bx - ax) * t, ay + (by - ay) * t)
                self.assertGreaterEqual(float((ceiling - floor).min()), WALKER + OVER_WALKER)

    def test_grey_walls_take_no_rust_from_the_water_that_drips_on_them(self):
        desc = mapxml.read_map(mapxml.default_map())[ROOM]["desc"]
        self.assertIn("walls are dark grey", " ".join(desc.split()))
        self.assertEqual(tone.TONES[pilot()["tone"].get(ROOM, tone.of_text(desc))], tone.TONES[""])


if __name__ == "__main__":
    unittest.main()
