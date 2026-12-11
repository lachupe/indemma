"""Every model file the game can read has its loading stand-in row (PERF.3, fact model.stand_in), written from this very file."""
from __future__ import annotations

import hashlib
import json
import os
import unittest

from bake.room_rules import wall_kits

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RECORD = os.path.join(ROOT, "data", "render", "model_stand_ins.json")
ASSETS = os.path.join(ROOT, "assets")
SKIPPED = ("creatures", "animations", "texture_variants")
EXTENSIONS = (".glb", ".gltf", ".fbx", ".obj", ".tscn", ".scn")
HASH_CHARS = 16


def model_files():
    found = []
    for top in sorted(os.listdir(ASSETS)) if os.path.isdir(ASSETS) else []:
        if top in SKIPPED or top.startswith(".") or not os.path.isdir(os.path.join(ASSETS, top)):
            continue
        for folder, dirs, files in os.walk(os.path.join(ASSETS, top)):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in files:
                if name.lower().endswith(EXTENSIONS):
                    found.append(os.path.join(folder, name))
    return found


def res_path(path):
    return "res://" + os.path.relpath(path, ROOT).replace(os.sep, "/")


def short_hash(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()[:HASH_CHARS]


class Coverage(unittest.TestCase):
    def test_every_model_file_has_a_current_row(self):
        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        missing, stale = [], []
        for path in model_files():
            row = rows.get(res_path(path))
            if row is None:
                missing.append(res_path(path))
            elif row[3] != short_hash(path):
                stale.append(res_path(path))
        self.assertEqual([], missing, "model files without a stand-in row: run tools/model_stand_ins.gd")
        self.assertEqual([], stale, "rows written from another version of the file: run tools/model_stand_ins.gd")

    def test_every_wall_kit_file_is_written_as_the_path_its_row_has(self):
        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        for kit, row in wall_kits.kits().items():
            owns = list((row.get("files") or {}).values()) + [own for listed in (row.get("variants") or {}).values() for own in listed]
            for own in owns:
                path = wall_kits.kit_path(own)
                if os.path.exists(os.path.join(ROOT, path[len("res://"):])):
                    self.assertIn(path, rows, "%s: %s" % (kit, own))

    def test_rows_are_whole(self):
        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        for path, row in rows.items():
            self.assertTrue(path.startswith("res://assets/"), path)
            self.assertEqual(4, len(row), path)
            self.assertTrue(isinstance(row[0], str) and row[0], path)
            self.assertEqual(3, len(row[1]), path)
            self.assertTrue(len(row[2]) == 3 and all(size >= 0.0 for size in row[2]) and max(row[2]) > 0.0, path)


if __name__ == "__main__":
    unittest.main()
