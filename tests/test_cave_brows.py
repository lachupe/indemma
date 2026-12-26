import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402
from tests.test_cave_throats import OWNERS, SPOTS, WINDOW, overhead, wide  # noqa: E402

HIGH, LOW = 12.0, 4.4
WALLS = ("walls", "walls_high")
PERSON = 1.9


def openings():
    for kind, window in (("framed", WINDOW), ("bare", None)):
        for owner in OWNERS:
            for x, y in SPOTS:
                high, low = room(1, x, y, owner=owner, ceiling=HIGH), room(2, x, y + 1, owner=owner, ceiling=LOW)
                p = place([high, low], [("1", "2")])
                if window is not None:
                    p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
                f = StoreyField(p, 0)
                yield "%s %s at %s" % (kind, owner, (x, y)), f, mesh.build(f), high.centre[0], high.centre[1] + high.half[1]


def wall_from(parts, x, line, height, reach=6.0):
    start = (x, height, -(line - reach))
    for deep in np.arange(0.1, 2.0 * reach, 0.1):
        stop = (x, height, -(line - reach + deep))
        if any(len(parts[name][2]) and C.segment_hits(start, stop, parts[name][0], parts[name][2]).any() for name in WALLS):
            return reach - deep
    return -reach


class Brows(unittest.TestCase):
    def test_the_rooms_wall_goes_on_over_a_lower_passage(self):
        for said, f, parts, x, line in openings():
            start = float(np.subtract(*mesh.unparted(f, np.array([x]), np.array([line]))[::-1])[0])
            self.assertLess(start, HIGH - 2.0, said)
            for off in (-0.6, 0.0, 0.6):
                for height in start + (HIGH - start) * np.array([0.4, 0.6, 0.8]):
                    self.assertGreater(wall_from(parts, x + off, line, height), 0.2, "%s: open at %s, %s" % (said, off, height))

    def test_a_person_passes_under_the_wall(self):
        for said, _f, parts, x, line in openings():
            self.assertGreater(wide(parts, x, line, PERSON), 1.2, said)
            for d in np.arange(-3.0, 3.1, 0.5):
                self.assertGreater(overhead(parts, x, line + d), 2.6, "%s: low at %s" % (said, d))

    def test_the_wall_over_a_passage_is_joined_to_the_rock_around_it(self):
        for said, f, parts, _x, _line in openings():
            loose, folded = mesh.loose_edges(f, parts)
            self.assertEqual((len(loose), len(folded)), (0, 0), said)


if __name__ == "__main__":
    unittest.main()
