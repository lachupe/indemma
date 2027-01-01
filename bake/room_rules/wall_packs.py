from __future__ import annotations

from bake.room_rules import wall_kits
from bake.room_rules.side_records import door_models

DEFAULT_FAMILY = "natural"


def has(family, piece):
    stands = wall_kits.part("pack_stand_ins")
    kit = stands.get(family, stands[DEFAULT_FAMILY])
    path = wall_kits.path_of(kit, piece)
    return bool(path) and door_models.exists(path)


def available(family):
    return has(family, wall_kits.PLAIN)
