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
DRAWING = tuple(os.path.join(FOLDER, name) for name in ("room.py", "materials.py", "picture.py", "renderer.py", "floor_numbers.py", "noise_picture.py",
                                                         "produce.py", "kinds.py"))
WRITING = tuple(os.path.join(FOLDER, name) for name in ("export.py", "file.py", "picture.py", "kinds.py"))


def layout():
    with open(os.path.join(common.PROJECT, LAYOUT), encoding="utf-8") as handle:
        return json.load(handle)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"


def stamp_of(files, root):
    out = {rel: manifest.code_sha(os.path.join(root, rel)) for rel in (*files, LAYOUT)}
    out["versions"] = manifest.versions()
    return out


def code_stamp(root=common.PROJECT):
    return stamp_of((*SHADERS, *DRAWING), root)


def export_stamp(root=common.PROJECT):
    return stamp_of(WRITING, root)


def code_key(stamp):
    return hashlib.sha256("".join("%s=%s\n" % item for item in sorted(stamp.items())).encode()).hexdigest()
