"""Which rooms have a built floor (fact floor.built): indoors, no water, and a wall kit, worked masonry or a floor the room's words state."""
from __future__ import annotations

from bake.room_rules.room_facts import look, people, wear
from bake.shared import vocab

WATER = tuple(vocab.terrain("water_and_under"))


def built(view, rid):
    reads = view.reads
    if reads.overlay is None or rid not in view.rooms or not reads.sky.indoor(rid) or reads.floors.terrain_of(rid) in WATER:
        return False
    if rid not in reads.worked:
        reads.worked[rid] = worked(reads, rid)
    return reads.worked[rid]


def worked(reads, rid):
    patch = look.resolve(reads.catalogue, reads.overlay, folk(reads), reads.floors, reads.sky, rid)
    said = patch.get("materials")
    stated = str(said.get("floor", "")) if isinstance(said, dict) else ""
    return bool(patch.get("wall_kit")) or stated in look.BUILT_FLOORS or wear.family_of(reads, rid, patch) == "worked"


def folk(reads):
    if reads.folk is None:
        reads.folk = people.People.of_doc(reads.catalogue, reads.catalogue.state.meta["place_people"])
    return reads.folk
