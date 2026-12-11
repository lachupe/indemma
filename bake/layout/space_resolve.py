"""One space's record from the hand's entry and the rules' (SpaceEntries.resolve_entry, merged_front): the rooms it claims, its front
(the room it is entered from, the way, the room inside) and its entry, the hand's laid over the rules'."""
from __future__ import annotations

import copy

from bake.layout.map_state import HORIZONTAL, RULES, VERTICAL, opposite
from bake.layout.space_patch import displaced_patch
from bake.layout.space_ways import base_of, hand_picks_rooms, is_rejected, room_inside, way_into, way_of, without_auto
from bake.layout.way_in import way_in_of
from bake.room_rules.room_facts.overlay import merge_patch

FOUND_FIELDS = ("name", "family", "icon", "evidence", "origin", "frame", "number")
WAYS = HORIZONTAL + VERTICAL


def _side(direction):
    return HORIZONTAL.index(direction) if direction in HORIZONTAL else -1


def _ordered(claimed):
    return sorted(claimed, key=int)


def merged_front(state, merged, hand_front, main_room, direction):
    if hand_front or not main_room or not direction or not isinstance(merged.get("portals"), dict):
        return
    for key in sorted(merged["portals"]):
        room, side = way_of(str(key))
        if side == direction and room and state.resolve_key(room) == main_room:
            merged["front"] = str(key)
            return


def _claimed(state, sid, entry, found, by_hand):
    claimed = {}
    rule, seed = str(entry.get("rule", "")), ""
    if rule:
        if rule not in RULES:
            state.warnings.append("Space %s: unknown rule %s" % (sid, rule))
            return None
        seed = state.resolve_key(str(entry.get("seed", "")))
        if not seed:
            state.warnings.append("Space %s: its seed %s is not in this map" % (sid, entry.get("seed", "")))
            return None
        claimed.update(dict.fromkeys(displaced_patch(state, seed), True))
    if not by_hand:
        rule = str(found.get("rule", ""))
        claimed.update(dict.fromkeys(found.get("members", []), True))
    changed = by_hand
    for field in ("rooms", "add"):
        for key in entry.get(field, []):
            room = state.resolve_key(str(key))
            if not room:
                state.warnings.append("Space %s names room %s, which this map lacks" % (sid, key))
                continue
            claimed[room] = True
            changed = True
    for key in entry.get("remove", []):
        claimed.pop(state.resolve_key(str(key)), None)
        changed = True
    return claimed, rule, seed, changed


def resolve_entry(state, sid, entry, found=None):
    found = found or {}
    entry = without_auto(entry)
    if is_rejected(entry):
        state.rejected.append(sid)
        return {}
    by_hand = not found or hand_picks_rooms(entry)
    made = _claimed(state, sid, entry, found, by_hand)
    if made is None:
        return {}
    claimed, rule, seed, changed = made
    if not claimed:
        state.warnings.append("Space %s has no rooms in this map" % sid)
        return {}
    cell_of = state.cell_or_none
    targets_of = lambda room, direction: state.targets(room, direction) if room in state.rooms else []
    hand_front = isinstance(entry.get("front"), str) and bool(entry["front"])
    found_front = found["front"] if isinstance(found.get("front"), str) else ""
    found_inside = room_inside(found, targets_of, cell_of) if found else ""
    said_room, said_side = way_of(entry["front"] if hand_front else found_front)
    inside_said = (hand_front and isinstance(entry.get("into"), str)) or (not hand_front and bool(found_front))
    if hand_front:
        inside = entry["into"] if isinstance(entry.get("into"), str) else ""
    else:
        inside = found_inside if found_front else ""
    base = base_of(entry.get("frame", found.get("frame") if not hand_front else None))
    main_room = state.resolve_key(said_room)
    side = _side(said_side)
    way = said_side if said_side in VERTICAL else ""
    entrance = state.resolve_key(inside)
    way_out_only = False
    entered = bool(said_room)
    if entered and not main_room:
        state.warnings.append("Space %s: the room %s it was entered from is not in this map" % (sid, said_room))
    if main_room:
        if main_room in claimed:
            state.warnings.append("Space %s: its front room %s is one of its own rooms" % (sid, main_room))
            return {}
        if not entrance:
            directions = [said_side] if side >= 0 or way else list(WAYS)
            for direction in directions:
                targets = state.targets(main_room, direction)
                if base is not None and not entrance and not inside_said and (side >= 0 or way):
                    entrance = way_into(targets, claimed, _ordered(claimed), base, cell_of)
                for target in targets:
                    if not entrance and target in claimed:
                        entrance = target
                        if side < 0 and not way:
                            side = _side(direction)
                            way = direction if direction in VERTICAL else ""
            if not entrance and not inside_said and said_side and not state.targets(main_room, said_side):
                back = opposite(said_side)
                for room in _ordered(claimed):
                    if main_room in state.targets(room, back):
                        entrance = room
                        way_out_only = True
                        break
        if side < 0 and not way:
            for direction in WAYS:
                if entrance in state.targets(main_room, direction):
                    side = _side(direction)
                    way = direction if direction in VERTICAL else ""
                    break
        if side < 0 and not way and entrance:
            for direction in WAYS:
                if main_room in state.targets(entrance, direction):
                    back = opposite(direction)
                    side = _side(back)
                    way = back if back in VERTICAL else ""
                    break
        if side < 0 and not way:
            state.warnings.append("Space %s: no side of its front room leads in; taken as north" % sid)
            side = 1
        if not hand_front and side >= 0 and HORIZONTAL[side] not in state.exits(main_room):
            found_way = way_in_of(state, claimed)
            if found_way:
                main_room, entrance = found_way[0], found_way[2]
                side = _side(found_way[1])
                way = found_way[1] if found_way[1] in VERTICAL else ""
    members = list(claimed)
    if changed:
        members.sort(key=int)
    if not entrance and not main_room:
        shown_by = found_inside if not found_front else ""
        entrance = shown_by if shown_by in claimed else members[0]
    found_way = way_in_of(state, claimed) if way_out_only else []
    frame_seed = str(found_way[2]) if len(found_way) > 2 else entrance
    if entrance not in claimed:
        entrance = ""
    merged = {field: copy.deepcopy(found[field]) for field in FOUND_FIELDS if field in found}
    if hand_front and "frame" not in entry:
        merged.pop("frame", None)
    merge_patch(merged, entry)
    direction = "" if not main_room else (way or (HORIZONTAL[side] if side >= 0 else ""))
    merged_front(state, merged, hand_front, main_room, direction)
    return {"id": sid, "family": str(merged.get("family", "")), "entry": merged, "hand": entry, "found": found, "claimed": members,
            "front": {"room": main_room, "dir": direction, "to": entrance}, "entered": entered, "frame_seed": frame_seed,
            "rule": rule, "seed": seed, "origin": str(merged.get("origin", "hand")), "evidence": str(merged.get("evidence", ""))}
