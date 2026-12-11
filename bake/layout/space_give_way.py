"""A rules' space gives way to the hand's (SpaceEntries.give_way, repoint_superseded): one entered by the same door, one sharing most of
its rooms both ways, or one whose rooms the hand added to a single space of its own; the hand's places made in it move to the winner."""
from __future__ import annotations

import copy

from bake.layout.space_ways import hand_picks_rooms


def _door(record):
    front = record["front"]
    return "%s>%s" % (front.get("room", ""), front.get("to", ""))


def give_way(state, candidates):
    state.repointed_positions.clear()
    by_door, hand_of, sizes = {}, {}, {}
    for record in candidates:
        if record["found"] and not hand_picks_rooms(record["hand"]):
            continue
        by_door[_door(record)] = record["id"]
        sizes[record["id"]] = len(record["claimed"])
        for room in record["claimed"]:
            hand_of[room] = record["id"]
    added_to = {}
    for record in candidates:
        for key in record["hand"].get("add", []):
            added_to[state.resolve_key(str(key))] = record["id"]
    if not sizes and not added_to:
        return candidates
    share = float(state.settings["give_way"])
    kept = []
    for record in candidates:
        if not record["found"] or record["hand"]:
            kept.append(record)
            continue
        instead = by_door.get(_door(record), "")
        if not instead:
            shared = {}
            for room in record["claimed"]:
                if room in hand_of:
                    shared[hand_of[room]] = shared.get(hand_of[room], 0) + 1
            size = len(record["claimed"])
            for other, count in shared.items():
                if count >= share * size and count >= share * sizes[other]:
                    instead = other
        claimed = record["claimed"]
        owner = added_to.get(str(claimed[0]), "") if claimed else ""
        if not instead and owner and all(added_to.get(room, "") == owner for room in claimed):
            instead = owner
        if instead:
            state.superseded[record["id"]] = instead
        else:
            kept.append(record)
    repoint_superseded(state)
    return kept


def place_in(entry, frame):
    if not frame:
        return copy.deepcopy(entry["position"]) if isinstance(entry.get("position"), dict) else {}
    local = entry.get("local")
    if not isinstance(local, dict) or str(local.get("space", "")) != frame or "at" not in local:
        return {}
    line = copy.deepcopy(local)
    line.pop("space", None)
    return line


def size_frame(entry):
    size = entry.get("size")
    if not isinstance(size, dict) or str(size.get("in", "")) != "local":
        return ""
    local = entry.get("local")
    return str(local.get("space", "")) if isinstance(local, dict) else ""


def repoint_room(entry, old, new):
    local = entry.get("local")
    if not old or not isinstance(local, dict) or str(local.get("space", "")) != old:
        return False
    if not new:
        place = place_in(entry, old)
        size = entry.get("size")
        sized = isinstance(size, dict) and str(size.get("in", "")) == "local"
        del entry["local"]
        if place:
            entry["position"] = place
        if sized:
            entry["size"].pop("in", None)
    else:
        local["space"] = new
    return True


def repoint_superseded(state):
    if not state.superseded or not state.hand:
        return
    for key in sorted(state.hand):
        entry = state.hand[key]
        if not isinstance(entry, dict):
            continue
        local = entry.get("local")
        old = str(local.get("space", "")) if isinstance(local, dict) else ""
        if old not in state.superseded:
            continue
        new = state.superseded[old]
        moved = copy.deepcopy(entry)
        repoint_room(moved, old, new)
        if "at" in place_in(entry, old):
            state.repointed_positions.append({"room": str(key), "field": "local", "from": old, "to": new})
        if size_frame(entry) == old:
            state.repointed_positions.append({"room": str(key), "field": "size", "from": old, "to": new})
        state.hand[key] = moved
