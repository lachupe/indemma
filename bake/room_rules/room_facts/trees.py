"""Whether a room stands up a tree (RoomFacts.up_a_tree, tools/found_gd/rooms/room_facts.gd): what the overlay says of the room, else the climb
from the forest floor (a FOREST room a FOREST room's way up leads to, its name not the land rising or the forest floor)."""
from __future__ import annotations

from bake.room_rules.room_facts import reads, words


def reading_says_tree(reading):
    """The reading alone, before the room rules can infer a climb from the map."""
    entry = ((reading or {}).get("verdicts") or {}).get("up_a_tree")
    return bool(entry and entry[0])


def said_up_a_tree(overlay, rid):
    if overlay is None:
        return None
    said = overlay.rooms().get(rid, {}).get("up_a_tree")
    return said if isinstance(said, bool) else None


def climbs(catalogue):
    kept = catalogue.__dict__.get("_climbs")
    if kept is None:
        kept = catalogue.__dict__["_climbs"] = reads.unread(lambda: index_climbs(catalogue))
    return kept


def index_climbs(catalogue):
    found, sources = set(), {}
    for rid in catalogue.rooms:
        for target in catalogue.targets(rid, "up"):
            sources.setdefault(target, []).append(rid)
            if catalogue.field(rid, "terrain", "") == "FOREST" and catalogue.field(target, "terrain", "") == "FOREST":
                found.add(target)
    return found, sources


def climbed_into_tree(catalogue, rid):
    found, sources = climbs(catalogue)
    reads.touch_all(sources.get(rid, ()))
    if rid not in found:
        return False
    name = words.room_words(catalogue, rid)["name"]
    if words.rx("room_facts.LAND_RISE_NAME").search(name) is not None or words.rx("room_facts.NOT_UP_A_TREE").search(name) is not None:
        return False
    return words.rx("room_facts.FOREST_GROUND_NAME").search(name) is None or words.rx("room_facts.ALOFT_NAME").search(name) is not None


def up_a_tree(catalogue, overlay, rid):
    reads.touch(rid)
    said = said_up_a_tree(overlay, rid)
    if said is not None:
        return said
    return climbed_into_tree(catalogue, rid)
