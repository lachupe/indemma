import unittest

import numpy as np

from bake.cave_shell import mouths
from tests import test_cave_hill as H


class Size(unittest.TestCase):
    def test_two(self):
        f = H.mouth(10, 10, (1, 0), "natural")
        parts = H.mesh.build(f)
        middle, out, _a = H.frame_of(f, (1, 0))
        line = mouths.mouths_of(f)[0].line
        v, _n, tri = parts["hill"]
        proud = (v[tri] - middle) @ out
        s = mouths.place_of(line, v)[0]
        between = ((s[tri] > 1e-6) & (s[tri] < line.length - 1e-6)).all(axis=1)
        bad = np.flatnonzero(between & (proud.max(axis=1) > 1.01))
        print("LINE", line.x0, line.y0, line.ux, line.uy, line.step, line.length, "BAD", len(bad))
        for i in bad[:8]:
            print("P s", np.round(s[tri[i]], 3).tolist(), "h", np.round(v[tri[i]][:, 1], 3).tolist(), "proud", np.round(proud[i], 3).tolist())
        side = (0, -1)
        f = H.mouth(10, 10, side, "rough")
        seen = {}
        keep = mouths.reveal

        def spy(*a):
            seen["r"] = keep(*a)
            return seen["r"]

        mouths.reveal = spy
        parts = H.mesh.build(f)
        mouths.reveal = keep
        line = mouths.mouths_of(f)[0].line
        middle, out, along = H.frame_of(f, side)
        eye = middle + out * 7.0 + [0.0, H.EYE, 0.0]
        end = eye + (middle + along * -3.0 - out * 1.5 + [0.0, 2.3, 0.0] - eye) * 1.3
        for label, part in (("reveal", (seen["r"][0], None, seen["r"][1])), ("hill", parts["hill"]), ("walls", parts["walls"])):
            for t, front, _n2 in H.met({label: part}, eye, end)[:4]:
                at = eye + (end - eye) * t
                s, deep = mouths.place_of(line, at[None, :])
                print("HIT", label, "t %.4f" % t, "front" if front else "BACK", "s %.3f h %.3f deep %.3f" % (s[0], at[1], deep[0]))


if __name__ == "__main__":
    unittest.main()
