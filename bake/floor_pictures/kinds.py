from __future__ import annotations

import hashlib
import json
import os

from bake.shared import code_ran, common, manifest

NUMBERS = "room_tiles.floor_numbers"
PICTURE = "floor_picture"
EXPORT = "floor_pictures.export"
OUT = "floor_pictures.bin"
LAYOUT = os.path.join("data", "floor_pictures_layout.json")
MATERIALS = os.path.join("data", "render", "floor_tiles.json")
FOLDER = os.path.join("bake", "floor_pictures")
SHADERS = tuple(os.path.join(FOLDER, name) for name in ("land.vert", "land.frag", "water.vert", "water.frag"))


def layout():
    with open(os.path.join(common.PROJECT, LAYOUT), encoding="utf-8") as handle:
        return json.load(handle)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"


def drawing_key(root=common.PROJECT):
    """What a picture is drawn from beside its numbers and the Python code: the shaders, the layout and the versions (the code is code_ran's record)."""
    parts = [code_ran.interpreter()] + ["%s=%s" % (rel, manifest.code_sha(os.path.join(root, rel))) for rel in (*SHADERS, LAYOUT)]
    return hashlib.sha256("\n".join(parts).encode()).hexdigest()
