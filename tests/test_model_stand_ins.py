# reads: world
"""Every model file the game can read has its loading stand-in row (PERF.3, fact model.stand_in), written from this very file."""
from __future__ import annotations

import hashlib
import json
import os
import sys
import unittest

from bake.room_rules import wall_kits
from tests.old_bake_support import needs_bake

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RECORD = os.path.join(ROOT, "data", "render", "model_stand_ins.json")
ASSETS = os.path.join(ROOT, "assets")
HOUSES = os.path.join(ROOT, "src", "runtime", "houses")
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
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
    found.extend(os.path.join(HOUSES, name) for name in sorted(os.listdir(HOUSES)) if name.endswith((".tscn", ".scn")))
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

    def test_every_level_of_a_piece_stands_in_as_the_piece_does(self):
        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        with open(PIECES, encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        differing = []
        for name, piece in pieces.items():
            for level in piece.get("lod", []):
                own, far = rows.get(piece["path"], [None])[0], rows.get(level, [None])[0]
                if far != own:
                    differing.append("%s: %s reads %s, the piece %s" % (name, level, far, own))
        self.assertEqual([], differing, "a piece's levels stand in unlike the piece: run tools/model_stand_ins.gd")

    def test_a_row_has_the_shape_its_piece_states(self):
        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        with open(PIECES, encoding="utf-8") as handle:
            pieces = json.load(handle)["pieces"]
        differing = ["%s reads %s, the piece states %s" % (name, rows[piece["path"]][0], piece["stand_in"])
                     for name, piece in pieces.items()
                     if piece.get("stand_in") and piece.get("path") in rows and rows[piece["path"]][0] != piece["stand_in"]]
        self.assertEqual([], differing, "a row is older than its piece's stand_in: run tools/model_stand_ins.gd")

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
            self.assertTrue(path.startswith(("res://assets/", "res://src/runtime/houses/")), path)
            self.assertEqual(4, len(row), path)
            self.assertTrue(isinstance(row[0], str) and row[0], path)
            self.assertEqual(3, len(row[1]), path)
            self.assertTrue(len(row[2]) == 3 and all(size >= 0.0 for size in row[2]) and max(row[2]) > 0.0, path)


@unittest.skipUnless(os.path.exists(EDGES), "no baked world")
class NamedHouses(unittest.TestCase):
    @needs_bake
    def test_every_house_the_baked_map_names_can_stand_while_it_loads(self):
        sys.path.append(os.path.join(ROOT, "tools"))
        import house_drawers

        with open(RECORD, encoding="utf-8") as handle:
            rows = json.load(handle)["models"]
        bare = []
        for cluster in house_drawers.Baked().clusters.values():
            model = ((cluster.get("roof") or {}).get("house") or {}).get("model", "")
            if not model:
                continue
            there = os.path.exists(os.path.join(ROOT, model[len("res://"):])) if model.endswith(".json") else model in rows
            if not there:
                bare.append("%s: %s" % (",".join(cluster["rooms"]), model))
        self.assertEqual([], sorted(bare), "a house the map names has nothing to stand in for it")


if __name__ == "__main__":
    unittest.main()
