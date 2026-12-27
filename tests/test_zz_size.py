import unittest

import numpy as np

from bake.cave_shell import mouths
from tests import test_cave_hill as H


class Size(unittest.TestCase):
    def test_hole(self):
        side = (0, -1)
        f = H.mouth(41, 30, side)
        seen = {}
        keep_face, keep_hung = mouths.face, mouths.hung

        def spy(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at):
            seen.update(mouth=mouth, roof=roof_cuts, arch=arch_at, marks=marks)
            return keep_face(mouth, cuts, marks, roof_cuts, runs, ground_at, arch_at, hill_cut, hill_at)

        def hung(ends, feet, levels, out):
            seen.setdefault("hung", (ends, feet))
            made = keep_hung(ends, feet, levels, out)
            seen.setdefault("face", made)
            return made

        mouths.face, mouths.hung = spy, hung
        parts = H.mesh.build(f)
        mouths.face, mouths.hung = keep_face, keep_hung
        line = seen["mouth"].line
        for end, foot in zip(*seen["hung"]):
            s = mouths.place_of(line, np.array(end))[0]
            if s[1] > 5.4 and s[0] < 7.4:
                print("COL s", np.round(s, 3).tolist(), "top", np.round(np.array(end)[:, 1], 3).tolist(), "foot", np.round(foot, 3).tolist())
        for c in sorted(seen["roof"], key=lambda c: min(c[0], c[2])):
            if max(c[0], c[2]) > 5.4 and min(c[0], c[2]) < 7.4:
                print("ROOFCUT", np.round(c, 3).tolist())
        for label, (v, tri) in (("faceunmoved", seen["face"]), ("hill", (parts["hill"][0], parts["hill"][-1])), ("walls_high", (parts["walls_high"][0], parts["walls_high"][-1]))):
            print("GRID", label, "s 5.6..7.2 step 0.1, rows h 6.0 down to 3.0; digit = depth into rock (n = minus)")
            for height in np.arange(6.0, 2.9, -0.25):
                row = ""
                for s in np.arange(5.62, 7.2, 0.1):
                    x, y = line.at(np.array(s), -3.0)
                    start = np.array([float(x), height + 0.013, -float(y)])
                    x, y = line.at(np.array(s), 3.0)
                    end = np.array([float(x), height + 0.013, -float(y)])
                    found = H.met({label: (v, None, tri)}, start, end)
                    if not found:
                        row += "    ."
                    else:
                        row += " %4.1f" % (-3.0 + 6.0 * found[0][0])
                print("GRID", "%.2f" % height, row)


if __name__ == "__main__":
    unittest.main()
