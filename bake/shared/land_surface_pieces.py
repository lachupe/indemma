"""The land surface rasters and binary tables as pieces of the bake store (FEAT.586): kind `land_surface.<stage>`, keyed by filename
(the .bin rasters and .var Godot Variant tables that bake/layout_py/world_surface.py and bake/layout/land_layout.py read). Producer:
step 5 (`tools/world_bake.py --tile-pieces land`, owner `land.land_surface`). Reader: open_store(stage, store_file=None) or
of_reader(reader, stage) -> StoreSurface."""
from __future__ import annotations

import argparse
import hashlib
import math
import os
import sys

from bake.shared import game_file, godot_variant, paths
from bake.shared.store import Store

PREFIX = "land_surface."
BY = "land.land_surface"
LAND_FILES = (
    "classes.bin", "cuts.bin", "faces.bin", "height.bin", "height_fine.bin",
    "heights.var", "land_cells.bin", "massifs.var", "sea_mask.bin", "sea_mask.var",
    "side_banks.var", "surface.var", "surface_mask.bin", "water.bin", "water.var",
    "water_sheet.bin", "world.var",
)


def json_numbers(value):
    if isinstance(value, float):
        return int(value) if math.isfinite(value) and value == round(value) and abs(value) < 9.0e15 else value
    if isinstance(value, dict):
        return {key: json_numbers(item) for key, item in value.items()}
    if isinstance(value, list):
        return [json_numbers(item) for item in value]
    return value


def kind(stage):
    return PREFIX + stage


def put_folder(store_file, stage, folder, files=LAND_FILES):
    k = kind(stage)
    payloads = {}
    for name in files:
        path = os.path.join(folder, name)
        if not os.path.isfile(path):
            raise FileNotFoundError("land surface piece missing: %s" % path)
        with open(path, "rb") as handle:
            payloads[name] = handle.read()
    changed = 0
    store = Store(store_file)
    try:
        with store.tx() as tx:
            for name, data in sorted(payloads.items()):
                if tx.put_bytes(k, name, data, BY):
                    changed += 1
            for old in tx.keys(k):
                if old not in payloads and tx.remove(k, old, BY):
                    changed += 1
    finally:
        store.close()
    return len(payloads), changed


class StoreSurface:
    def __init__(self, stage, blobs):
        self.stage = stage
        self._blobs = dict(blobs)
        self._decoded = {}
        self._json_decoded = {}

    def exists(self, name):
        return name in self._blobs

    def has_pack(self, name):
        key = name if name.endswith(".var") else godot_variant.twin_path(name)
        return key in self._blobs

    def read_bytes(self, name):
        if name not in self._blobs:
            raise FileNotFoundError("land_surface.%s holds no %s" % (self.stage, name))
        return self._blobs[name]

    def read_var(self, name):
        key = name if name.endswith(".var") else godot_variant.twin_path(name)
        if key not in self._decoded:
            if key not in self._blobs:
                raise FileNotFoundError("land_surface.%s holds no %s" % (self.stage, key))
            self._decoded[key] = game_file.read_bytes(self._blobs[key])
        return self._decoded[key]

    def read_json(self, name):
        key = name if name.endswith(".var") else godot_variant.twin_path(name)
        if key not in self._json_decoded:
            self._json_decoded[key] = json_numbers(self.read_var(name))
        return self._json_decoded[key]

    def sums(self):
        return {name: hashlib.sha256(data).hexdigest() for name, data in sorted(self._blobs.items())}

    def keys(self):
        return sorted(self._blobs)


def of_reader(reader, stage):
    k = kind(stage)
    blobs = reader.all_bytes(k)
    if "world.var" not in blobs:
        raise LookupError("store holds no %s pieces (run step 5 first)" % k)
    return StoreSurface(stage, blobs)


def open_store(stage, store_file=None):
    store = Store(store_file or paths.bake_store(), create=False)
    try:
        return of_reader(store.reader(), stage)
    finally:
        store.close()


def main(argv=None):
    parser = argparse.ArgumentParser(description="Put a land folder's canonical .bin/.var surface files into the piece store.")
    parser.add_argument("--land", required=True)
    parser.add_argument("--stage", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    files = list(LAND_FILES)
    if a.stage == "world" and os.path.isfile(os.path.join(a.land, "ledges.var")):
        files.append("ledges.var")
    total, changed = put_folder(a.store or paths.bake_store(), a.stage, a.land, files=tuple(files))
    print("land_surface.%s: %d pieces (%d changed) from %s" % (a.stage, total, changed, a.land))
    return 0


if __name__ == "__main__":
    sys.exit(main())
