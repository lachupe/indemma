from __future__ import annotations

import hashlib
import json
import os

from bake.shared import common, manifest

NUMBERS = "room_tiles.floor_numbers"
PICTURE = "floor_picture"
EXPORT = "floor_pictures.export"
OUT = "floor_pictures.bin"
LAYOUT = os.path.join("data", "floor_pictures_layout.json")
MATERIALS = os.path.join("data", "render", "floor_tiles.json")
FOLDER = os.path.join("bake", "floor_pictures")
SHADERS = tuple(os.path.join(FOLDER, name) for name in ("land.vert", "land.frag", "water.vert", "water.frag"))
DRAWN_BY = "bake.floor_pictures.produce"
WRITTEN_BY = "bake.floor_pictures.export"


def layout():
    with open(os.path.join(common.PROJECT, LAYOUT), encoding="utf-8") as handle:
        return json.load(handle)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"


def key_of(entry, files, root):
    parts = [manifest.code_key(entry, root=root, stop=manifest.NO_BYTES)]
    parts += ["%s=%s" % (rel, manifest.code_sha(os.path.join(root, rel))) for rel in files]
    return hashlib.sha256("\n".join(parts).encode()).hexdigest()


def drawing_key(root=common.PROJECT):
    return key_of(DRAWN_BY, (*SHADERS, LAYOUT), root)


def writing_key(root=common.PROJECT):
    return key_of(WRITTEN_BY, (LAYOUT,), root)
