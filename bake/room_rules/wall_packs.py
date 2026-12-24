from __future__ import annotations

from bake.room_rules import wall_kits
from bake.room_rules.side_records import door_models

PACK_FILE = "res://assets/%s/%s.glb"
DEFAULT_FAMILY = "natural"


def pack_of(family):
    packs = wall_kits.packs()
    return str(packs.get(family, packs[DEFAULT_FAMILY]))


def has(pack, piece):
    return door_models.exists(PACK_FILE % (pack, piece))


def available(family):
    return has(pack_of(family), wall_kits.PACK_WALL)
