from __future__ import annotations

import os
import struct
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tiles import pack  # noqa: E402
from tests import tile_sample  # noqa: E402

STEP = 0.5 / pack.QUANTUM + 1e-6


def angle(a, b):
    return np.abs((a - b + np.pi) % (2 * np.pi) - np.pi)


class RoundTrip(unittest.TestCase):
    def test_geometry_comes_back_within_its_steps(self):
        batches, records = tile_sample.geometry()
        back_records, back = pack.unpack_geometry(pack.pack_geometry(batches, records))
        self.assertEqual(back_records, records)
        self.assertEqual(len(back), len(batches))
        for given, got in zip(batches, back):
            self.assertEqual((got["room"], got["material"]), (given["room"], given["material"]))
            self.assertLessEqual(np.abs(got["points"] - given["points"]).max(), STEP)
            unit = given["normals"] / np.linalg.norm(given["normals"], axis=1, keepdims=True)
            self.assertGreater(np.einsum("ij,ij->i", got["normals"], unit).min(), 0.99)
            self.assertTrue((got["triangles"] == np.asarray(given["triangles"]).reshape(-1, 3)).all())
            self.assertTrue((got["layers"] == given["layers"]).all())
            if given.get("tones") is not None:
                self.assertLessEqual(np.abs(got["tones"] - np.clip(given["tones"], 0, 255 / pack.TONE_STEPS)).max(), 0.5 / pack.TONE_STEPS + 1e-6)
            for name, steps in (("uvs", pack.UV_STEPS), ("uvs2", pack.UV2_STEPS)):
                if given.get(name) is None:
                    self.assertIsNone(got[name])
                else:
                    self.assertLessEqual(np.abs(got[name] - given[name]).max(), 0.5 / steps + 1e-6)

    def test_two_tiles_meeting_at_a_seam_hold_the_same_point(self):
        seam = np.array([[128.0 + 1 / 3, 2.7182, 40.123], [128.0 + 1 / 3, 5.5, 41.0]])
        west = np.vstack([seam, [[100.0, 0.0, 40.0]]])
        east = np.vstack([[[150.0, -4.0, 30.0]], seam])
        tri = np.array([[0, 1, 2]])
        flat = np.tile([0.0, 1.0, 0.0], (3, 1))
        a = pack.unpack_geometry(pack.pack_geometry([{"material": 0, "points": west, "normals": flat, "triangles": tri}]))[1][0]["points"]
        b = pack.unpack_geometry(pack.pack_geometry([{"material": 0, "points": east, "normals": flat, "triangles": tri}]))[1][0]["points"]
        self.assertTrue((a[:2] == b[1:]).all())

    def test_instances_come_back(self):
        rows = tile_sample.instances()
        back = pack.unpack_instances(pack.pack_instances(rows))
        self.assertTrue((back["room"] == rows["room"]).all() and (back["model"] == rows["model"]).all())
        self.assertLessEqual(np.abs(back["position"] - rows["position"]).max(), STEP)
        same = np.abs(np.einsum("ij,ij->i", back["rotation"], rows["rotation"]))
        self.assertGreater(same.min(), 0.995)
        self.assertEqual(int(back["flags"][5]) & pack.TILTED, pack.TILTED)
        self.assertEqual(int(back["flags"][0]) & pack.TILTED, 0)
        self.assertTrue(((back["flags"] & ~pack.TILTED) == rows["flags"]).all())
        self.assertLessEqual(np.abs(np.log2(back["scale"]) - np.log2(rows["scale"])).max(), 0.5 / pack.SCALE_STEPS + 1e-6)
        self.assertLessEqual(np.abs(back["colour"] - rows["colour"]).max(), 0.5 / 255 + 1e-6)

    def test_placements_come_back_in_their_groups(self):
        groups = tile_sample.placements()
        back = pack.unpack_placements(pack.pack_placements(groups))
        self.assertEqual([(g["room"], g["kind"], g["own"], g["extra"]) for g in back], [(g["room"], g["kind"], g["own"], g["extra"]) for g in groups])
        for given, got in zip(groups, back):
            self.assertLessEqual(np.abs(got["position"] - given["position"]).max(), STEP)
            self.assertLessEqual(angle(got["yaw"], given["yaw"]).max(), np.pi / 256 + 1e-6)
            for name in ("scale", "rise"):
                self.assertLessEqual(np.abs(np.log2(got[name]) - np.log2(given[name])).max(), 0.5 / pack.ROW_SCALE_STEPS + 1e-6)
            self.assertTrue((got["class"] == given["class"]).all() and (got["rank"] == given["rank"]).all())
            self.assertLessEqual(np.abs(got["start"] - given["start"]).max(), 0.5 / 255 + 1e-6)

    def test_a_tile_holds_its_sections_and_a_store_reads_back(self):
        raw = tile_sample.tile()
        self.assertEqual(sorted(pack.sections_of(raw)), sorted((pack.GEOMETRY, pack.INSTANCES, pack.PLACEMENTS)))
        self.assertEqual(pack.tile_fault(raw), "")
        with tempfile.TemporaryDirectory() as folder:
            tile_sample.write(folder)
            header, start, data = pack.read_store(os.path.join(folder, "sample.bin"))
            self.assertEqual(data[:4], pack.MAGIC)
            self.assertEqual(pack.section(data, start, header["frames"]["space:sample"]["storeys"]["0"]["0,0"]), raw)

    def test_a_broken_tile_says_why(self):
        raw = tile_sample.tile()
        self.assertIn("past its tile's end", pack.tile_fault(raw[:40]))
        self.assertIn("unknown tag", pack.tile_fault(b"Z" + raw[1:]))
        wild = pack.pack_tile({pack.GEOMETRY: struct.pack("<I", 0) + pack.BATCH_HEAD.pack(pack.NO_ROOM, 0, 0, 0, 3, 3, 0, 0, 0) + bytes(33)
                               + bytes([0, 1, 4]) + bytes(3)})
        self.assertIn("name points it does not have", pack.tile_fault(wild))
        groups = pack.pack_placements(tile_sample.placements())
        self.assertIn("do not add up", pack.tile_fault(pack.pack_tile({pack.PLACEMENTS: groups[:4] + struct.pack("<HHHH", 0, 0, 99, 0) + groups[12:]})))


if __name__ == "__main__":
    unittest.main()
