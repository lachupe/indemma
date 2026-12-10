"""What a room's walls wear (fact wall.wears): the kit, the look and the room whose materials tint them, decided once for the room's
building or space and read by every room of it (ADR 0104; the user, 2026-12-09: "broken walls (mixed type)").

A hand's wall kit (a room patch's `wall_kit`, layout_hand.json: no other layer states one) wins, always: the room keeps it whatever its
group says, and the group takes the hand's kit over any count of readings. A room's own reading (own()) is one vote. The group is the building (layout.house(), two rooms or more) or, for a room of a space in
no such building, the space's rooms in no such building; a room of the world in no building is its own group. Of the group's rooms of
the asker's masonry family and hewn state, the wear most of them state wins (the lowest room breaks a tie); a room with no reading of
its own (the plain default kit) states nothing and takes the group's. Each room keeps its own roof: the chosen kit stands under the
room's roof as wall_kits.under_roof() gives it."""
from __future__ import annotations

from collections import Counter

from bake.room_rules import wall_kits
from bake.room_rules.room_facts import look, reads
from bake.room_rules.room_facts.layout import WORLD

INDOOR_LOOKS = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
DEFAULT_KIT = "mannish"


def own(w, rid, patch, family):
    t = w.catalogue.field(rid, "terrain", "FIELD")
    roofed = look.roofed(t, patch) or w.sky.look_sky(rid) != "open"
    kit = str(patch.get("wall_kit", ""))
    if roofed:
        kit = look.under_roof(kit)
    wall = look.wall_look(patch.get("materials"))
    culture = w.people.kit_culture(rid)
    stated, default = "", False
    fallback = family == "worked" and not kit and not wall
    if fallback:
        stated = w.layout.space_walls(rid)
        if stated == "dungeon":
            kit, wall = "", ""
        elif culture in INDOOR_LOOKS:
            kit, wall = "", INDOOR_LOOKS[culture]
        else:
            kit, wall, default = (look.under_roof(DEFAULT_KIT) if roofed else DEFAULT_KIT), "", True
    return {"kit": kit, "look": wall, "roofed": roofed, "walls": stated, "culture": culture, "default": default, "fallback": fallback, "from": rid,
            "hand": bool(look.hand_kit(w.overlay.data["rooms"].get(rid)))}


def open_kit(kit):
    for bare, roofed in wall_kits.part("roofed").items():
        if roofed == kit:
            return str(bare)
    return kit


def family_of(w, rid, patch):
    return str(patch.get("masonry", look.default_family(w.catalogue.field(rid, "terrain", "FIELD"))))


def group_of(w, rid):
    house = w.layout.house(rid)
    if len(house) > 1:
        return ("house", min(house, key=by_id))
    space = w.layout.space_of(rid)
    if space == WORLD or house:
        return None
    return ("space", space)


def members(w, group):
    kind, key = group
    if kind == "house":
        return w.layout.house(key)
    return [r for r in w.layout.space_rooms(key) if not w.layout.house(r)]


def by_id(rid):
    return (int(rid), rid) if rid.isdigit() else (0, rid)


def tint(w, rid):
    return tuple(look.wall_tint(w.resolve(rid).get("materials"), ""))


def vote(w, members, family, hewn):
    said = Counter()
    first = {}
    for rid in sorted(members, key=by_id):
        patch = w.resolve(rid)
        if family_of(w, rid, patch) != family or bool(patch.get("hewn", False)) != hewn:
            continue
        mine = own(w, rid, patch, family)
        if mine["hand"]:
            return rid
        if mine["default"]:
            continue
        key = (open_kit(mine["kit"]), mine["look"], mine["walls"], tint(w, rid))
        said[key] += 1
        first.setdefault(key, rid)
    if not said:
        return None
    best = max(said.values())
    return min((first[key] for key, n in said.items() if n == best), key=by_id)


def chosen(w, rid, family, hewn):
    group = group_of(w, rid)
    if group is None:
        return None
    return reads.memo(w._wears, (group, family, hewn), lambda: vote(w, members(w, group), family, hewn))


def of(w, rid, patch, family):
    mine = own(w, rid, patch, family)
    source = chosen(w, rid, family, bool(patch.get("hewn", False)))
    if source is None or source == rid or mine["hand"]:
        return mine
    theirs = own(w, source, w.resolve(source), family)
    kit = open_kit(theirs["kit"])
    return dict(mine, kit=look.under_roof(kit) if mine["roofed"] else kit, look=theirs["look"], walls=theirs["walls"],
                default=False, fallback=theirs["fallback"], **{"from": source})
