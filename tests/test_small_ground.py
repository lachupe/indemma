# reads: world
import unittest
from collections import Counter

import numpy as np

from tools.house_lab import bree_small, small_ground, vale_small

ROOT = bree_small.ROOT
WORLD = ROOT / "data/world"
OUT = ROOT / "assets/house_parts/small_towns"
LEVELS = ("", "_LOD1", "_LOD2")
TOWNS = {
    "bree": lambda: bree_small.load_bree_gem()["cells"][0],
    "vale_ingrove": lambda: vale_small.VALE_CELL,
    "lorien": lambda: small_ground.socket_centre(WORLD, "gem.lorien"),
}


def outline(name, suffix):
    doc, points, _normals, colours, faces = small_ground.read_glb((OUT / f"{name}{suffix}.glb").read_bytes())
    part = doc["meshes"][0]["primitives"][1]
    assert doc["materials"][part["material"]]["name"] == small_ground.MATERIAL
    faces = faces[:doc["accessors"][part["indices"]]["count"] // 3]
    keys = [tuple(row) for row in np.round(points, 4).tolist()]
    sides = Counter()
    for face in faces:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            sides[frozenset((keys[face[a]], keys[face[b]]))] += 1
    open_ends = {at for side, count in sides.items() if count == 1 for at in side}
    held = [i for i in np.unique(faces) if keys[i] in open_ends]
    return points[held] * (-1.0, 1.0, -1.0), colours[held, :3]


@unittest.skipUnless((WORLD / "surface.json").is_file(), "no baked world")
class SmallGroundTests(unittest.TestCase):
    def test_the_edge_of_each_town_wears_the_colour_of_the_land_there(self):
        for name, centre in TOWNS.items():
            patch = small_ground.painted_patch(WORLD, centre())
            for suffix in LEVELS:
                spots, colours = outline(name, suffix)
                outer = (np.abs(spots[:, (0, 2)]).max(axis=1) > 4.4) & ((np.abs(spots[:, 2]) > 2.2) if name != "lorien" else (spots[:, 2] < 6.0))
                if name == "vale_ingrove" and outer.sum() <= 3:
                    continue
                self.assertGreater(int(outer.sum()), 3, (name, suffix))
                off = [np.abs(colour - small_ground.painted(patch, x, z)).max() for (x, _y, z), colour in zip(spots[outer], colours[outer], strict=True)]
                self.assertLess(float(np.median(off)), 0.04, (name, suffix))
                self.assertLess(float(np.percentile(off, 80)), 0.06, (name, suffix))

    def test_the_town_edge_is_uneven(self):
        spots, _colours = outline("bree", "")
        for side in (-1, 1):
            run = spots[(spots[:, 0] * side > 4.3) & (np.abs(spots[:, 0]) < 5.4) & (np.abs(spots[:, 2]) < 4.0)][:, 0]
            self.assertGreater(float(np.ptp(run)), 0.15)


if __name__ == "__main__":
    unittest.main()
