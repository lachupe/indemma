"""Whether a room stands up a tree (RoomFacts.up_a_tree, bake/rooms/room_facts.gd): what the overlay says of the room, else the climb
from the forest floor (a FOREST room a FOREST room's way up leads to, its name not the land rising or the forest floor)."""
from __future__ import annotations

from bake.room_rules.room_facts import words


def said_up_a_tree(overlay, rid):
    if overlay is None:
        return None
    said = overlay.rooms().get(rid, {}).get("up_a_tree")
    return said if isinstance(said, bool) else None


def climbed(catalogue):
    kept = catalogue.__dict__.get("_climbed")
    if kept is None:
        kept = catalogue.__dict__["_climbed"] = set()
        for rid in catalogue.rooms:
            if catalogue.field(rid, "terrain", "") != "FOREST":
                continue
            for target in catalogue.targets(rid, "up"):
                if catalogue.field(target, "terrain", "") == "FOREST":
                    kept.add(target)
    return kept


def climbed_into_tree(catalogue, rid):
    if rid not in climbed(catalogue):
        return False
    name = words.room_words(catalogue, rid)["name"]
    if words.rx("room_facts.LAND_RISE_NAME").search(name) is not None or words.rx("room_facts.NOT_UP_A_TREE").search(name) is not None:
        return False
    return words.rx("room_facts.FOREST_GROUND_NAME").search(name) is None or words.rx("room_facts.ALOFT_NAME").search(name) is not None


def up_a_tree(catalogue, overlay, rid):
    said = said_up_a_tree(overlay, rid)
    if said is not None:
        return said
    return climbed_into_tree(catalogue, rid)
