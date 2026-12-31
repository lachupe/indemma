import unittest

import numpy as np

from bake.cave_shell import isles, mesh
from tests import test_cave_hall_as_laid as hall
from tests import test_cave_openings as made
from tests.test_cave_shell import segment_hits


def first(parts, a, b):
    best, tag = None, None
    d = b - a
    for name, part in parts.items():
        tri = np.asarray(part[-1], int).reshape(-1, 3)
        if not len(tri):
            continue
        c = part[0][tri]
        hit = segment_hits(a, b, c.reshape(-1, 3), np.arange(3 * len(c)).reshape(-1, 3))
        for t in c[hit]:
            n = np.cross(t[1] - t[0], t[2] - t[0])
            s = float(n @ (t[0] - a) / (n @ d))
            if best is None or s < best:
                best, tag = s, (name, "F" if n @ d > 0 else "B")
    return best, tag


def look(label, f, parts, eyes, every):
    holes, _ = mesh.loose_edges(f, parts)
    seen, tally = [], {}
    for h in holes[::every]:
        for eye in eyes:
            d = (h - eye) / np.linalg.norm(h - eye)
            best, tag = first(parts, eye, h + d * 40.0)
            reach = None if best is None else best * np.linalg.norm(h + d * 40.0 - eye) - np.linalg.norm(h - eye)
            kind = "none" if tag is None else tag[0] + ":" + tag[1] + (" before" if reach < -0.3 else " at" if reach < 0.3 else " past")
            tally[kind] = tally.get(kind, 0) + 1
            if (tag is None or tag[1] == "B" or reach > 0.3):
                seen.append((np.round(eye, 1).tolist(), np.round(h, 2).tolist(), kind, None if reach is None else round(float(reach), 2)))
    print("PROBE", label, "tally", tally)
    for row in seen[:: max(1, len(seen) // 25)]:
        print("PROBE", label, "through", row)


class Probe(unittest.TestCase):
    def test_probe(self):
        made.Hall.setUpClass()
        f, parts = made.Hall.f, made.Hall.parts
        eyes = [np.array((x, h, -y)) for x, y in ((0.0, 2.0), (16.0, 12.0)) for h in (2.0, 14.0, 26.0)]
        look("openings", f, parts, eyes, 7)
        for name, p in hall.laid(hall.read("data", "cave_shell_pilot.json")).items():
            h = p.isles[0]
            f = hall.StoreyField(p, h.storey)
            parts = mesh.build(f)
            eyes = [np.array((x, z, -y)) for x, y in ((395.0, -640.0), (420.0, -650.0)) for z in (2.0, 14.0, 26.0)]
            look("hall", f, parts, eyes, 14)
