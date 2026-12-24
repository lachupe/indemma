"""side_pieces.bin holds more mesh names than a byte counts (bake/side_pieces/side_pieces_file.py): the mesh number is two bytes, a world baked with
one byte still reads, and a tile's own piece keeps its byte (bake/side_pieces/tile_pieces.py).

    python3 -m unittest tests.test_side_pieces_file
"""
import json
import re
import struct
import types
import unittest

import numpy as np

from bake.shared.common import PROJECT
from bake.side_pieces import kit_batches, side_kits, tile_pieces
from bake.side_pieces import side_pieces_file as spf

NAMES = ["m%d" % i for i in range(300)]


def packed(rec, schema):
    head = {"schema": schema, "tile": 64.0, "meshes": NAMES, "roles": ["core"], "frames": [""], "edges": ["1:east|"],
            "side_index": {"flags": [1]}, "tiles": [[0, 0, 0, len(rec), 0, 0]], "count": len(rec)}
    text = json.dumps(head).encode()
    return b"SIDP" + struct.pack("<I", len(text)) + text + rec.tobytes()


def records(meshes, kind=spf.RECORD):
    rec = np.zeros(len(meshes), kind)
    rec["mesh"], rec["variant"], rec["role"], rec["edge"] = meshes, 3, 0x80, 0
    rec["x"], rec["rgb"] = 1000, (1, 2, 3)
    return rec


class MeshNumber(unittest.TestCase):
    def test_a_number_over_a_byte_comes_back(self):
        head, rec = spf.of_bytes(packed(records([0, 255, 256, 299]), spf.SCHEMA))
        self.assertEqual([head["meshes"][m] for m in rec["mesh"]], ["m0", "m255", "m256", "m299"])
        self.assertEqual(spf.RECORD.itemsize, 23)

    def test_a_world_baked_with_a_byte_reads_the_same(self):
        wide = records([0, 7, 255])
        _, rec = spf.of_bytes(packed(spf.recast(wide, spf.NARROW), spf.NARROW_SCHEMA))
        self.assertEqual(rec.tobytes(), wide.tobytes())

    def test_another_schema_is_refused(self):
        with self.assertRaises(spf.OldSidePieces):
            spf.of_bytes(packed(records([1]), 1))

    def test_a_wide_number_never_falls_into_a_byte(self):
        with self.assertRaises(ValueError):
            spf.recast(records([256]), spf.NARROW)

    def test_the_kit_names_are_numbered_past_a_byte(self):
        ps = [types.SimpleNamespace(mesh="kit:%03d" % i) for i in range(290)]
        self.assertEqual(side_kits.mesh_index(ps, ["rock"]).tolist(), list(range(1, 291)))

    def test_a_tile_names_its_own_meshes(self):
        made = tile_pieces.pieces_of(packed(records([299, 256, 299]), spf.SCHEMA), None)
        head, rec, _, _, _ = tile_pieces.decode(made["|0|0|0"])
        self.assertEqual([head["meshes"][m] for m in rec["mesh"]], ["m299", "m256", "m299"])
        self.assertEqual((rec.dtype, rec["variant"].tolist()), (spf.NARROW, [3, 3, 3]))

    def test_two_kits_a_byte_apart_are_two_batches(self):
        rec = records([1, 257])
        rec["w"], rec["h"] = 400, 400
        raw = kit_batches.encode([(0, 0, 0, 2, 0, 0)], rec, np.ones(2), [""], 1, [(4.0, 4.0)] * 299, 64.0)
        words = np.frombuffer(raw, "<u4", offset=12)
        self.assertEqual((int(words[0]), int(words[14])), (1, 1))

    def test_the_game_reads_the_record_where_the_bake_writes_it(self):
        with open(PROJECT + "/src/runtime/rooms/side_pieces.gd", encoding="utf-8") as handle:
            said = dict(re.findall(r"^const (RECORD|SCHEMA|MESH_AT): int = (\d+)$", handle.read(), re.M))
        fields = spf.RECORD.fields or {}
        self.assertEqual({k: int(v) for k, v in said.items()}, {"RECORD": spf.RECORD.itemsize, "SCHEMA": spf.SCHEMA, "MESH_AT": fields["mesh"][1]})
        self.assertEqual({k: fields[k][1] for k in ("variant", "role", "x", "y", "z", "yaw", "w", "h", "rgb", "edge")},
                         {"variant": 0, "role": 1, "x": 2, "y": 4, "z": 6, "yaw": 8, "w": 10, "h": 12, "rgb": 14, "edge": 17})


if __name__ == "__main__":
    unittest.main()
