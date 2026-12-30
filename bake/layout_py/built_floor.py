"""Which rooms have a built floor (fact floor.built): indoors, no water, and a wall kit, worked masonry or a floor the room's words state."""
from __future__ import annotations

from bake.room_rules.room_facts import look, wear
from bake.shared import vocab

WATER = tuple(vocab.terrain("water_and_under"))


def built(view, rid, *, street_stair=False):
    reads = view.reads
    if reads.overlay is None or rid not in view.rooms:
        return False
    if street_stair and reads.floors.terrain_of(rid) == "CITY":
        return True
    if not reads.sky.indoor(rid) or reads.floors.terrain_of(rid) in WATER:
        return False
    if rid not in reads.worked:
        reads.worked[rid] = worked(reads, rid)
    return reads.worked[rid]


def worked(reads, rid):
    patch = reads.resolve(rid)
    said = patch.get("materials")
    stated = str(said.get("floor", "")) if isinstance(said, dict) else ""
    return bool(patch.get("wall_kit")) or stated in look.BUILT_FLOORS or wear.family_of(reads, rid, patch) == "worked"
