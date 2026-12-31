import unittest

import numpy as np

from bake.cave_shell import isles, mesh, openings, ways
from bake.cave_shell.field import StoreyField
from tests import test_cave_hall_as_laid as hall
from tests import test_cave_openings as made


def say(tag, f, parts):
    holes, folds = mesh.loose_edges(f, parts)
    built = [(k, o) for k, o in f.place.rooms.items() if o.storey != f.storey and not o.shell]
    print("PROBE", tag, "holes", len(holes), "folds", len(folds), "storey", f.storey, "built-off-storey", len(built), flush=True)
    for k, o in built:
        (cx, cy), (hx, hy) = o.centre, o.half
        inside = (np.abs(holes[:, 0] - cx) < hx + mesh.DECLARED_NEAR) & (np.abs(-holes[:, 2] - cy) < hy + mesh.DECLARED_NEAR) if len(holes) else np.zeros(0, bool)
        if inside.any():
            got = holes[inside]
            print("PROBE", tag, " room", k, "storey", o.storey, "floor", o.floor, "rect", cx - hx, cy - hy, cx + hx, cy + hy, "holes", int(inside.sum()),
                  "x", got[:, 0].min(), got[:, 0].max(), "h", got[:, 1].min(), got[:, 1].max(), "y", (-got[:, 2]).min(), (-got[:, 2]).max())
    if len(holes):
        floor = isles.floor_of(f)
        away = [h for h in holes if not any(abs(h[0] - o.centre[0]) < o.half[0] + 0.5 and abs(-h[2] - o.centre[1]) < o.half[1] + 0.5 for _k, o in built)]
        print("PROBE", tag, " floor", floor, "outside-off-storey-built", len(away), "h", holes[:, 1].min(), holes[:, 1].max())
        for name in mesh.HOLLOW:
            if name in parts:
                near = {tuple(p) for p in np.rint(parts[name][0] * 64).astype(int)}
                print("PROBE", tag, " part", name, len(near))
        for h in holes[:: max(1, len(holes) // 12)]:
            x, y = h[0], -h[2]
            print("PROBE", tag, "  at", round(float(x), 2), round(float(h[1]), 2), round(float(y), 2), "shaft", float(np.ravel(f.shaft(np.array([x]), np.array([y])))[0]))


class Probe(unittest.TestCase):
    def test_probe(self):
        pilot = hall.read("data", "cave_shell_pilot.json")
        for name, p in hall.laid(pilot).items():
            h = p.isles[0]
            f = StoreyField(p, h.storey)
            say("hall:" + name.replace(" ", "_"), f, mesh.build(f))
            keep = ways.open_points
            ways.open_points = lambda parts, stops: set()
            say("noheld:" + name.replace(" ", "_"), f, mesh.build(f))
            ways.open_points = keep
        made.Hall.setUpClass()
        say("openings", made.Hall.f, made.Hall.parts)
        print("PROBE mouths", [(k, d, o.centre, o.half) for k, d, o in getattr(made.Hall.f, "mouths", [])])
