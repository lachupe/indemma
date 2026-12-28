import os
import pickle
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import mesh, secrets, step  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

WINDOW = {"width": 2.7, "height": 3.4, "depth": 1.2, "at": [0.0, 8.0]}


class StoreyBrows(unittest.TestCase):
    def test_tasks_handed_the_storeys_brows_make_what_each_would_make_on_its_own(self):
        for window in (None, WINDOW):
            p = place([room(1, 10, 10, ceiling=12.0), room(2, 10, 11, ceiling=4.4)], [("1", "2")])
            if window is not None:
                p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
            sent, spots = pickle.dumps(p), p.way_spots
            cuts = step.brows_task(sent, spots, 0)
            self.assertTrue(cuts, "the made-up storey has a brow")

            def made(sent=sent, spots=spots, cuts=cuts):
                parts = [step.plan_part(sent, spots, 0, cuts, 0, 2)]
                plans, aprons = step.joined_plan(sent, spots, 0, parts)
                return pickle.dumps((parts, step.tiles_task(sent, spots, 0, cuts, aprons), step.openings_task(sent, spots, 0, cuts, aprons),
                                     step.rooms_part(sent, spots, 0, cuts, plans, aprons, 0, 2)), protocol=4)

            handed = made()
            with mock.patch.object(mesh, "give_brow_cuts", return_value=None):
                own = made()
            self.assertEqual(handed, own, window)


class WindowedJambs(unittest.TestCase):
    def test_a_windows_jambs_cropped_to_its_box_are_the_whole_storeys_cropped(self):
        xs = range(10, 17)
        p = place([room(i, x, 10) for i, x in enumerate(xs)] + [room(100 + i, x, 11, owner="built") for i, x in enumerate(xs)],
                  [(str(i), str(i + 1)) for i in range(len(xs) - 1)])
        for i, _x in enumerate(xs):
            if i % 2:
                p.stubs.append((str(i), (0, 1), "open", str(100 + i)))
            else:
                built = p.rooms[str(100 + i)]
                y = built.centre[1] - built.half[1]
                p.closings.append((built.id, "south", (built.centre[0] - built.half[0], y, built.centre[0] + built.half[0], y), (0, -1)))
        cropped = 0
        for i in (1, 2, 5):
            cx, cy = p.rooms[str(i)].centre
            box = (cx - 6.5, cy - 1.0, cx + 6.5, cy + 9.0)
            f = StoreyField(p, 0, window=tuple(v + s * secrets.WINDOW for v, s in zip(box, (-1, -1, 1, 1), strict=True)))
            near = mesh.jambs(f)
            f.window = None
            whole = mesh.jambs(f)
            self.assertLess(sum(len(tri) for _v, tri in near), sum(len(tri) for _v, tri in whole), "rows past the window are left out")
            a, b = (secrets.crop({str(n): (v, mesh.normals(v, tri), tri) for n, (v, tri) in enumerate(got)}, box, None) for got in (near, whole))
            self.assertEqual(sorted(a), sorted(b))
            for name in a:
                for one, two in zip(a[name], b[name], strict=True):
                    self.assertEqual(np.asarray(one).tobytes(), np.asarray(two).tobytes(), (i, name))
                cropped += len(a[name][2])
        self.assertGreater(cropped, 0)


if __name__ == "__main__":
    unittest.main()
