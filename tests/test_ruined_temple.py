"""Both ways into the ruined temple by the Last Bridge are open in its installed model (MAPEDIT.1610): a line of sight through
the south arch and one through the iron doorway, its leaf left out, meet no face from outside the wall to inside it.

    python3 -m unittest tests.test_ruined_temple
"""
# guards: tools/blender/ruined_temple.py data/store.json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from tools import model_doors  # noqa: E402

MODEL = os.path.join(ROOT, "assets", "props", "meshy-mapedits", "East_Priest_Temple.glb")
SCALE = 14.6155         # tools/blender/ruined_temple.py: metres of one model unit; its x east, z south are the model's -z, x
STEP = 0.1
CLEAR = 0.1             # how far inside the opening's edge the lines keep
# metres: the middle across, the half width, where the arched head springs, its top, and the line's outer and inner end
ARCH = {"axis": "south", "middle": 0.07, "half": 1.25, "spring": 1.95, "top": 3.2, "ends": (6.9, 5.1)}
IRON = {"axis": "west", "middle": 1.6075, "half": 0.4385, "spring": 1.608, "top": 1.608, "ends": (-4.7, -3.3)}


def in_metres(tris):
    return np.stack([-tris[..., 2], tris[..., 1], tris[..., 0]], axis=-1) * SCALE


def lines(way):
    half, top = way["half"] - CLEAR, way["top"] - CLEAR
    across, up = np.meshgrid(np.arange(-half, half + 1e-6, STEP), np.arange(0.3, top + 1e-6, STEP))
    head = np.maximum(up - way["spring"], 0.0) / max(top - way["spring"], 1e-6)
    under = (across / half) ** 2 + head ** 2 <= 1.0 + 1e-6
    across, up = across[under] + way["middle"], up[under]
    ends = [np.full(len(up), end) for end in way["ends"]]
    return [np.stack([across, up, end] if way["axis"] == "south" else [end, up, across], axis=1) for end in ends]


def met(tris, way):
    """The (across, up) of each line through `way` that meets a triangle of `tris`, seen from either side."""
    starts, stops = lines(way)
    ray = stops[0] - starts[0]
    e1, e2 = tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]
    side = np.cross(ray, e2)
    under = np.einsum("ij,ij->i", e1, side)
    faces = np.abs(under) > 1e-9
    corner, e1, e2, side, under = tris[faces, 0], e1[faces], e2[faces], side[faces], under[faces]
    out = []
    for start in starts:
        away = start - corner
        u = np.einsum("ij,ij->i", away, side) / under
        turned = np.cross(away, e1)
        v = turned @ ray / under
        t = np.einsum("ij,ij->i", e2, turned) / under
        if ((u >= 0) & (v >= 0) & (u + v <= 1) & (t >= 0) & (t <= 1)).any():
            out.append((round(float(start[0 if way["axis"] == "south" else 2]), 2), round(float(start[1]), 2)))
    return out


def body(path):
    """The model's triangles in metres, its door leaves left out."""
    leaves, every = model_doors.nodes_tris(path)
    shut = {tri.tobytes() for leaf in leaves.values() for tri in leaf}
    return in_metres(np.array([tri for tri in every if tri.tobytes() not in shut]))


class RuinedTemple(unittest.TestCase):
    def test_a_face_across_either_way_is_seen(self):
        for way in (ARCH, IRON):
            low, high = way["middle"] - 3.0, way["middle"] + 3.0
            wall = sum(way["ends"]) / 2
            sheet = np.array([[[low, -1.0, wall], [high, -1.0, wall], [way["middle"], 9.0, wall]]])
            if way["axis"] == "west":
                sheet = sheet[..., ::-1]
            with self.subTest(way=way["axis"]):
                self.assertEqual(len(met(sheet, way)), len(lines(way)[0]))
                self.assertEqual(met(sheet + 20.0, way), [])

    @unittest.skipUnless(os.path.exists(MODEL), "the temple's model is not installed here")
    def test_the_south_arch_and_the_iron_doorway_are_open(self):
        tris = body(MODEL)
        for way in (ARCH, IRON):
            with self.subTest(way=way["axis"]):
                self.assertEqual(met(tris, way), [], "faces stand across the %s way, at (across, up) in metres" % way["axis"])


if __name__ == "__main__":
    unittest.main()
