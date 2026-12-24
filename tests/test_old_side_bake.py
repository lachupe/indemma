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
PER_FILE = ("uid", "path", "dest_files", "source_file")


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


class AnOldBakeIsRefused(unittest.TestCase):
    def test_a_bake_of_the_block_wall_is_refused_by_its_schema(self):
        with self.assertRaises(side_pieces_file.OldSidePieces):
            side_pieces_file.of_bytes(packed(side_pieces_file.SCHEMA - 1, ["block", "rock"]))

    def test_the_games_schema_is_the_bakes(self):
        with open(os.path.join(ROOT, "src", "runtime", "rooms", "side_pieces.gd"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(int(re.search(r"^const SCHEMA: int = (\d+)", text, re.M).group(1)), side_pieces_file.SCHEMA)


@unittest.skipUnless(all(os.path.exists(os.path.join(MODELS, n)) for n in (LONG,) + SHORTS), "the model store is not in this checkout")
class TheShortModelsImportLikeTheLong(unittest.TestCase):
    def test_each_short_has_the_longs_keys_and_every_line_is_a_key(self):
        want = [k for k in keys_of(os.path.join(MODELS, LONG)) if k not in PER_FILE]
        for name in SHORTS:
            got = keys_of(os.path.join(MODELS, name))
            self.assertEqual([k for k in got if k not in PER_FILE], want, name)
            self.assertEqual([k for k in got if k in PER_FILE], ["source_file"], name)


if __name__ == "__main__":
    unittest.main()
