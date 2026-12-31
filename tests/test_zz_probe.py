import unittest

import numpy as np

from bake.cave_shell import isles, mesh
from tests import test_cave_hall_as_laid as hall
from tests import test_cave_openings as made


def grid(tag, f, parts, xs, hs, y_from, y_to):
    holes, _folds = mesh.loose_edges(f, parts)
    lines = [((x, h, -y_from), (x, h, -y_to)) for h in hs for x in xs]
    met = hall.faces_met(lines, parts)
    print("PROBE", tag, "rays from y", y_from, "to", y_to, "x", xs[0], xs[-1], "step", xs[1] - xs[0])
    for j, h in reversed(list(enumerate(hs))):
        row = "".join("." if not met[j * len(xs) + i] else ("F" if met[j * len(xs) + i][0] > 0 else "B") for i in range(len(xs)))
        lone = "".join("#" if ((np.abs(holes[:, 0] - x) < (xs[1] - xs[0]) / 2) & (np.abs(holes[:, 1] - h) < (hs[1] - hs[0]) / 2)).any() else " " for x in xs)
        print("PROBE", tag, "%6.1f" % h, row, "|", lone)


class Probe(unittest.TestCase):
    def test_probe(self):
        made.Hall.setUpClass()
        f, parts = made.Hall.f, made.Hall.parts
        print("PROBE openings floor", isles.floor_of(f), [(o.name, o.out, o.at, o.width, o.sill if hasattr(o, "sill") else None) for o in f.place.isles[0].openings])
        print("PROBE box", f.place.isles[0].boxes[0])
        grid("openings", f, parts, np.arange(-10.0, 28.0, 0.7), np.arange(-0.5, 39.0, 1.5), 2.0, -30.0)
        pilot = hall.read("data", "cave_shell_pilot.json")
        for name, p in hall.laid(pilot).items():
            h = p.isles[0]
            f = hall.StoreyField(p, h.storey)
            parts = mesh.build(f)
            print("PROBE box", h.boxes[0])
            grid("hall", f, parts, np.arange(372.0, 438.0, 1.1), np.arange(-0.5, 39.0, 1.5), -652.0, -690.0)
