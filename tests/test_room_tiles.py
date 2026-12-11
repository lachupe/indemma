from __future__ import annotations

import base64
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.tiles import pack  # noqa: E402
from bake.room_tiles import rooms  # noqa: E402

STEP = 0.5 / pack.QUANTUM + 1e-6


def planes(values, kind=np.float32):
    return base64.b64encode(np.asarray(values, kind).tobytes()).decode()


def dump(room, cell, key, points, uv2=None, frame="world", storey=0):
    n = len(points)
    row = {"part": "ground", "key": key, "record": {"hidden": False, "room": room}, "vertex": planes(points),
           "normal": planes(np.tile([0.0, 1.0, 0.0], (n, 1))), "index": planes(np.arange(n - n % 3), np.int32)}
    if uv2 is not None:
        row["uv2"] = planes(uv2)
    return {"id": room, "frame": frame, "storey": storey, "cell": list(cell), "batches": [row]}


class RoomTiles(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(3)
        self.points = {r: rng.uniform(-8.5, 8.5, (9, 3)) for r in ("10", "11", "12", "13")}
        self.dumps = [dump("10", (0, 0), "ground|land", self.points["10"], rng.uniform(-2, 3, (9, 2))),
                      dump("11", (7, -1), "ground|cliff", self.points["11"]),
                      dump("12", (8, 0), "ground|land", self.points["12"]),
                      dump("13", (0, 0), "ground|water", self.points["13"], storey=1),
                      {"id": "14", "frame": "world", "storey": 0, "cell": [1, 1], "batches": [{"part": "ground", "key": "ground|land", "record": {}}]}]

    def test_every_room_reads_back_from_its_tile(self):
        header, blob = rooms.pack_rooms(self.dumps)
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "room_tiles.bin")
            pack.write_store(path, header, blob)
            read, start, data = pack.read_store(path)
        self.assertEqual(sorted(read["rooms"]), ["10", "11", "12", "13", "14"])
        self.assertNotEqual(read["rooms"]["10"][2], read["rooms"]["12"][2])
        self.assertNotEqual(read["rooms"]["10"][1], read["rooms"]["13"][1])
        for room, points in self.points.items():
            frame, storey, cell, index = read["rooms"][room]
            records, batches = pack.read_tile(pack.section(data, start, read["frames"][frame]["storeys"][str(storey)][cell]))[pack.GEOMETRY]
            own = [b for b in batches if b["room"] == index]
            self.assertEqual(len(own), 1)
            self.assertEqual(records[index]["id"], room)
            self.assertEqual(records[index]["batches"][0]["record"]["room"], room)
            self.assertEqual(read["materials"][own[0]["material"]], self.dumps[int(room) - 10]["batches"][0]["key"])
            self.assertLessEqual(np.abs(own[0]["points"] - points).max(), STEP)
        frame, storey, cell, index = read["rooms"]["14"]
        records, batches = pack.read_tile(pack.section(data, start, read["frames"][frame]["storeys"][str(storey)][cell]))[pack.GEOMETRY]
        self.assertEqual(records[index]["batches"], [])
        self.assertFalse([b for b in batches if b["room"] == index])

    def test_the_ground_shades_come_back(self):
        header, blob = rooms.pack_rooms(self.dumps[:1])
        raw = pack.zstd.decompress(blob[0])
        got = pack.read_tile(raw)[pack.GEOMETRY][1][0]["uvs2"]
        want = np.frombuffer(base64.b64decode(self.dumps[0]["batches"][0]["uv2"]), np.float32).reshape(-1, 2)
        self.assertLessEqual(np.abs(got - want).max(), 0.5 / pack.UV2_STEPS + 1e-6)


if __name__ == "__main__":
    unittest.main()
