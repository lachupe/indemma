"""Baked kit poses are Godot's Basis(Vector3.UP, yaw) * Basis.from_scale(along, high, deep) at the piece's tile-local place,
written as MultiMesh 3D rows (PERF.105): the game draws kit pieces with these rows and nothing else.

    python3 -m unittest tests.test_kit_batches
"""
import math
import os
import struct
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_pieces import kit_batches  # noqa: E402
from bake.side_pieces import side_pieces as sp  # noqa: E402


def godot_turn(yaw):
    c, s = math.cos(yaw), math.sin(yaw)
    return np.array([[c, 0., s], [0., 1., 0.], [-s, 0., c]])


def rows_of(blob):
    count = struct.unpack_from("<I", blob)[0]
    local = struct.unpack_from("<%dI" % count, blob, 4)
    poses = np.frombuffer(blob, "<f4", count * 12, 4 + 4 * count).reshape(count, 3, 4)
    return dict(zip(local, poses))


class BakedPosesAreGodotPoses(unittest.TestCase):
    def test_every_yaw_at_each_pieces_own_depth(self):
        yaws = [0, 5000, 16384, 30000, 45000, 65535]
        rows = np.zeros(len(yaws) * 2, sp.RECORD)
        rows["mesh"] = [1] * len(yaws) + [2] * len(yaws)
        rows["yaw"] = yaws * 2
        rows["x"] = np.linspace(0, 65535, len(rows)).astype(int)
        rows["y"] = np.linspace(65535, 0, len(rows)).astype(int)
        rows["z"] = np.arange(len(rows)) * 37 - 200
        rows["w"] = 350
        rows["h"] = 275
        sizes = [(2., 2.5), (4., 5.)]
        deep = np.linspace(.08, 1., len(rows))
        blob = kit_batches.encode([[0, 0, 0, len(rows), 0, 0]], rows, deep, [""], 1, sizes, sp.TILE)
        self.assertEqual(blob[:4], b"KTB1")
        end = struct.unpack_from("<I", blob, 8)[0]
        drawn = {}
        at = 12
        while at < 12 + end:
            count = struct.unpack_from("<I", blob, at)[0]
            drawn.update(rows_of(blob[at:at + 4 + count * 52]))
            at += 4 + count * 52
        self.assertEqual(sorted(drawn), list(range(len(rows))))
        for i, row in enumerate(rows):
            width, height = sizes[row["mesh"] - 1]
            along = row["w"] / 100 / width
            scale = np.diag([along, row["h"] / 100 / height, deep[i]])
            basis = godot_turn(row["yaw"] / 65535 * math.tau) @ scale
            origin = [float(row["x"]) / 65535 * sp.TILE, float(row["z"]) / 100, -float(row["y"]) / 65535 * sp.TILE]
            np.testing.assert_allclose(drawn[i][:, :3], basis, atol=1e-5, err_msg="piece %d basis" % i)
            np.testing.assert_allclose(drawn[i][:, 3], origin, atol=1e-4, err_msg="piece %d origin" % i)


if __name__ == "__main__":
    unittest.main()
