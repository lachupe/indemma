"""A side_pieces.bin baked before the wall models were named is refused, not drawn without its wall; the short wall pieces' import files
keep the long model's import keys."""
from __future__ import annotations

import json
import os
import re
import struct
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.side_pieces import side_pieces_file  # noqa: E402

MODELS = os.path.join(ROOT, "assets", "props", "meshy-urgent")
LONG = "Dry_Stone_Field_Wall_Run.glb.import"
SHORTS = ("Dry_Stone_Field_Wall_Short_A.glb.import", "Dry_Stone_Field_Wall_Short_B.glb.import")


def packed(schema, meshes):
    head = json.dumps({"schema": schema, "meshes": meshes, "count": 0}).encode()
    return b"SIDP" + struct.pack("<I", len(head)) + head


def keys_of(path):
    keys = []
    with open(path, encoding="utf-8") as handle:
        for number, line in enumerate(handle, 1):
            line = line.rstrip("\n")
            if not line or line.startswith("[") or line.startswith(";"):
                continue
            found = re.match(r"^([A-Za-z0-9_/\.]+)=", line)
            assert found, "%s line %d is not key=value: %r" % (path, number, line)
            keys.append(found.group(1))
    return keys


def values_of(path, key):
    with open(path, encoding="utf-8") as handle:
        return [line.rstrip("\n").split("=", 1)[1] for line in handle if line.startswith(key + "=")]


class AnOldBakeIsRefused(unittest.TestCase):
    def test_a_bake_of_an_older_schema_is_refused_whatever_it_names(self):
        for schema in range(0, side_pieces_file.SCHEMA):
            for meshes in (["block", "rock"], ["field_wall", "rock"]):
                with self.assertRaises(side_pieces_file.OldSidePieces):
                    side_pieces_file.of_bytes(packed(schema, meshes))

    def test_the_games_schema_is_the_bakes(self):
        with open(os.path.join(ROOT, "src", "shared", "map", "side_pieces_file.gd"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(int(re.search(r"^const SCHEMA: int = (\d+)", text, re.M).group(1)), side_pieces_file.SCHEMA)


@unittest.skipUnless(all(os.path.exists(os.path.join(MODELS, n)) for n in (LONG,) + SHORTS), "the model store is not in this checkout")
class TheShortModelsImportLikeTheLong(unittest.TestCase):
    def test_each_short_imports_with_the_longs_lod_setting_and_every_line_is_a_key(self):
        want = values_of(os.path.join(MODELS, LONG), "meshes/generate_lods")
        self.assertTrue(want)
        for name in SHORTS:
            path = os.path.join(MODELS, name)
            keys_of(path)
            self.assertEqual(values_of(path, "meshes/generate_lods"), want, name)


if __name__ == "__main__":
    unittest.main()
