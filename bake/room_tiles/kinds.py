from __future__ import annotations

import hashlib
import os
import struct

from bake.shared import common, manifest

IN = "room_tiles.in"
NUMBERS = "room_tiles.floor_numbers"
GROUND = "room_tiles.ground"
TREES = "room_tiles.trees"
PROPS = "room_tiles.props"
PAYLOADS = (GROUND, TREES, PROPS)
FILE = "room_tiles.file"
HELD = "room_tiles.held"
TILE = "room_tiles.tile"
TILE_OF = "room_tiles.tile_of"
EXPORT = "room_tiles.export"
OUT = "room_tiles.bin"
LEVELS = "floor_levels.var"
LEVELS_KEY = "levels"
CELLS = 8
KITS = ("full", "light")
FAMILIES = ("ground",) + tuple("trees." + kit for kit in KITS) + ("props",)
FAMILY_BITS = {"ground": 1, "trees.full": 2, "trees.light": 4, "props": 8}
PRODUCER = "src/shared/rooms/ground_producer.gd"
DRESSING = "src/shared/rooms/dressing_site.gd"
NUMBERS_CODE = "src/shared/rooms/floor_numbers.gd"
HARNESS = "bake/room_tiles/produce.gd"
RAW_SIZE = struct.Struct("<I")


def code_stamp(root=manifest.PROJECT):
    return {rel: manifest.code_sha(os.path.join(root, rel)) for rel in manifest.gd_files(PRODUCER, DRESSING, NUMBERS_CODE, HARNESS, root=root)}


def code_key(stamp):
    return hashlib.sha256("".join("%s=%s\n" % item for item in sorted(stamp.items())).encode()).hexdigest()


def payload(key):
    room, family = key.split("|", 1)
    if family == "ground":
        return GROUND, room
    if family == "props":
        return PROPS, room
    return TREES, "%s|%s" % (room, family.split(".", 1)[1])


def tile_key(value):
    x, y = value["cell"]
    return "%s|%d|%d,%d" % (value["frame"], int(value["storey"]), x // CELLS, y // CELLS)


def parse_tile(key):
    frame, storey, cell = key.rsplit("|", 2)
    tx, ty = cell.split(",")
    return frame, int(storey), int(tx), int(ty)


def tile_value(raw_size, packed):
    return RAW_SIZE.pack(raw_size) + packed


def split(value):
    return RAW_SIZE.unpack_from(value, 0)[0], value[RAW_SIZE.size:]


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"
