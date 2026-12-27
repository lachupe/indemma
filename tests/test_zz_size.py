import os
import pickle
import sys
import tempfile
import unittest

import numpy as np

from bake.cave_shell import mouths
from bake.cave_shell import rooms as R
from bake.cave_shell import step, ways
from bake.cave_shell.field import StoreyField
from tests import test_cave_hill as H
from tests import zz_measure, zz_proof


class Size(unittest.TestCase):
    def test_diag(self):
        sys.stdout.reconfigure(line_buffering=True)
        for spot, side in (((10, 10), (0, -1)), ((41, 30), (0, -1))):
            f = H.mouth(*spot, side)
            seen = {}
            keep_face = mouths.face

            def spy(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at):
                seen.update(mouth=mouth, roof=roof_cuts, runs=runs, arch=arch_at, hill=hill_cut)
                return keep_face(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at)

            mouths.face = spy
            parts = H.mesh.build(f)
            mouths.face = keep_face
            middle, out, along = H.frame_of(f, side)
            line = seen["mouth"].line
            v, _n, tri = parts["hill"]
            used = v[np.unique(tri)]
            s, deep = mouths.place_of(line, used)
            far = (used - middle) @ out > 1.01
            print("PROUD", spot, "length", line.length, "n", int(far.sum()), "s", np.round([s[far].min(), s[far].max()], 2).tolist(), "h", np.round([used[far, 1].min(), used[far, 1].max()], 2).tolist())
            print("PROUD inside side", int((far & (s > 1e-6) & (s < line.length - 1e-6)).sum()), np.round(np.stack([s, deep, used[:, 1]], axis=1)[far][::max(1, int(far.sum()) // 12)], 2).tolist())
            eye = middle + out * 7.0 + [0.0, H.EYE, 0.0]
            for off in np.arange(-4.0, 4.1, 0.5):
                for height in np.arange(0.3, 6.0, 0.4):
                    end = eye + (middle + along * off - out * 1.5 + [0.0, height, 0.0] - eye) * 1.3
                    found = H.met(parts, eye, end)
                    if found and not found[0][1]:
                        cross = eye + (end - eye) * (7.0 / (1.5 + 7.0) / 1.3)
                        at, _d = mouths.place_of(line, cross[None])
                        x, y = line.at(at, 0.0)
                        roof_at = seen["arch"].__defaults__
                        print("SIGHT", spot, round(float(off), 1), round(float(height), 1), found[:2], "through side at s %.3f h %.3f" % (at[0], cross[1]),
                              "roofcut", np.round(mouths.highest(seen["roof"], at), 3).tolist(), "hillcut", np.round(mouths.highest(seen["hill"], at), 3).tolist(),
                              "arch", np.round(seen["arch"](at, x, y), 3).tolist(), "runs", np.round(seen["runs"], 3).tolist())
                        near = [c for c in seen["roof"] if min(c[0], c[2]) - 0.01 <= at[0] <= max(c[0], c[2]) + 0.01]
                        print("ROOFCUTS", np.round(near, 3).tolist())
                        hit = eye + (end - eye) * found[0][0]
                        a, b = mouths.place_of(line, hit[None])
                        print("HIT s %.3f deep %.3f h %.3f" % (a[0], b[0], hit[1]))
        edges = zz_proof.edges_file()
        table, _names = R.sources(edges, R.default_map())
        keep = R.natural_mouth
        for rid in ("8595", "112157", "116197", "13761", "7912"):
            frame = next(k for k, v in table["frames"].items() if rid in v["rooms"])
            for tag in ("before", "after"):
                R.natural_mouth = keep if tag == "after" else (lambda *a: False)
                place = R.load(frame, edges)
                storey = place.rooms[rid].storey
                for r in place.rooms.values():
                    r.tint = (0.5, 0.5, 0.5)
                ways.seat({s: StoreyField(place, s) for s in place.storeys()}, place)
                ways.floor_rises(place)
                f = StoreyField(place, storey)
                parts = step.built_parts(f, place, storey)
                R.natural_mouth = keep
                f2 = StoreyField(place, storey)
                print("WINDOWS", rid, [m.windows for m in mouths.mouths_of(f2) if m is not None])
                print("LOOSE", rid, tag, H.mesh.loose_edges(f, parts))
                pkl = os.path.join(tempfile.mkdtemp(), "%s-%s.pkl" % (tag, rid))
                pickle.dump((parts, place, storey), open(pkl, "wb"))
                zz_measure.main(pkl, [rid])
