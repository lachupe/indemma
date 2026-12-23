from __future__ import annotations

import json
import os

from bake.shared import common

NUMBERS = "room_tiles.floor_numbers"
PICTURE = "floor_picture"
EXPORT = "floor_pictures.export"
OUT = "floor_pictures.bin"
LAYOUT = os.path.join("data", "floor_pictures_layout.json")
MATERIALS = os.path.join("data", "render", "floor_tiles.json")


def layout():
    with open(os.path.join(common.PROJECT, LAYOUT), encoding="utf-8") as handle:
        return json.load(handle)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"
