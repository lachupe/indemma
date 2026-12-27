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
            parts = H.mesh.build(f)
            middle, out, along = H.frame_of(f, side)
            for name, (v, _n, tri) in parts.items():
                flat = tri[(np.abs((v[tri] - middle) @ out) < 1e-4).all(axis=1)]
                for p in flat[:30]:
                    area = np.linalg.norm(np.cross(v[p[1]] - v[p[0]], v[p[2]] - v[p[0]])) / 2
                    print("FLAT", spot, name, "area %.6f" % area, np.round((v[p] - middle) @ along, 3).tolist(), np.round(v[p, 1], 3).tolist())
            eye = middle + out * 7.0 + [0.0, H.EYE, 0.0]
            for off in np.arange(-4.0, 4.1, 0.5):
                for height in np.arange(0.3, 6.0, 0.4):
                    end = eye + (middle + along * off - out * 1.5 + [0.0, height, 0.0] - eye) * 1.3
                    found = H.met(parts, eye, end)
                    if found and not found[0][1]:
                        at = eye + (end - eye) * found[0][0]
                        print("SIGHT", spot, round(float(off), 1), round(float(height), 1), found[:3], "hit along %.3f out %.3f h %.3f" % ((at - middle) @ along, (at - middle) @ out, at[1]))
        edges = zz_proof.edges_file()
        table, _names = R.sources(edges, None)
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
