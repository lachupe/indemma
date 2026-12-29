import json
import struct
import unittest
from pathlib import Path

import numpy as np

REPO = Path(__file__).resolve().parents[1]


def read(path):
    return json.loads((REPO / path).read_text(encoding="utf-8"))


def surfaces(path):
    data = (REPO / path).read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20 : 20 + length])
    body = data[28 + length :]
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            accessor = doc["accessors"][part["attributes"]["POSITION"]]
            view = doc["bufferViews"][accessor["bufferView"]]
            start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
            stride = view.get("byteStride", 12)
            rows = [struct.unpack_from("<fff", body, start + i * stride) for i in range(accessor["count"])]
            yield doc["materials"][part["material"]]["name"], np.array(rows)


class KeptDeckTree(unittest.TestCase):
    def test_no_leaf_of_the_kept_tree_hangs_low_over_its_deck(self):
        row = read("data/props/deck_tree.json")["kept"]
        piece = read("data/props/imported_pieces.json")["pieces"][row["model"]]
        files = [piece["path"], *piece["lod"]]
        self.assertGreaterEqual(row["head"], 5.0)
        for path in files:
            for material, points in surfaces(path.removeprefix("res://")):
                if "leaves" not in material:
                    continue
                crown = points[points[:, 1] > piece["height"] * 0.25, 1]
                self.assertGreaterEqual(float(crown.min()), row["crown"] - 0.05, path)


if __name__ == "__main__":
    unittest.main()
