import unittest

import numpy as np

from bake.cave_shell import joins, mouths
from tests import test_cave_hill as H


class Size(unittest.TestCase):
    def test_hole(self):
        side = (0, -1)
        f = H.mouth(41, 30, side)
        parts = H.mesh.build(f)
        line = mouths.mouths_of(f)[0].line
        for name in ("walls_high", "walls", "hill"):
            v, tri = parts[name][0], parts[name][-1]
            v = v[np.unique(tri)]
            s, deep = mouths.place_of(line, v)
            keep = (s > 6.0) & (s < 6.9) & (v[:, 1] > 3.0) & (v[:, 1] < 5.0) & (deep < 0.7)
            for i in np.flatnonzero(keep)[np.argsort(v[keep, 1])]:
                print("PT", name, "s %.3f h %.3f deep %.3f" % (s[i], v[i, 1], deep[i]))
        s = np.array([6.0, 6.2, 6.4, 6.6, 6.8])
        print("SOLID", np.round(joins.solid_depth(f, line, s), 3).tolist())


if __name__ == "__main__":
    unittest.main()
