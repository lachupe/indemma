from __future__ import annotations

import copy

from bake.layout_py import rule_settings, space_ids, space_schema
from bake.layout_py.godot_values import Vector3i
from bake.layout_py.map_layout import (HORIZONTAL, RULES, VERTICAL, WORLD, build_incoming, mmapper_cell, of_room, opposite, put,
                                       resolve_key, side_of)
from bake.layout_py.overlay_schema import without_auto
from bake.room_rules.room_facts.overlay import merge_patch

EVERY_WAY = HORIZONTAL + VERTICAL


def _by_number(rooms):
    return sorted(rooms, key=int)


def rules_entries(entries):
    return {rid: dict(entry) for rid, entry in entries.items()}


def merged_front(layout, merged, hand_front, main_room, direction):
    if hand_front or not main_room or not direction or not isinstance(merged.get("portals"), dict):
        return
    for key in sorted(merged["portals"]):
        way = space_ids.way_of(str(key))
        if way[1] == direction and way[0] and resolve_key(layout, way[0]) == main_room:
            merged["front"] = str(key)
            return


def resolve_entry(layout, rid, entry, found=None):
    found = {} if found is None else found
    entry = without_auto(entry)
    if space_ids.is_rejected(entry):
        layout.rejected.append(rid)
        return {}
    claimed = {}
    rule = str(entry.get("rule", ""))
    seed = ""
    by_hand = not found or space_schema.hand_picks_rooms(entry)
    if rule:
        if rule not in RULES:
            layout.warnings.append("Space %s: unknown rule %s" % (rid, rule))
            return {}
        seed = resolve_key(layout, str(entry.get("seed", "")))
        if not seed:
            layout.warnings.append("Space %s: its seed %s is not in this map" % (rid, entry.get("seed", "")))
            return {}
        for room in displaced_patch(layout, seed):
            claimed[room] = True
    if not by_hand:
        rule = str(found.get("rule", ""))
        for room in found.get("members", []):
            claimed[room] = True
    changed = by_hand
    for field in ("rooms", "add"):
        for key in entry.get(field, []):
            room = resolve_key(layout, str(key))
            if not room:
                layout.warnings.append("Space %s names room %s, which this map lacks" % (rid, key))
                continue
            claimed[room] = True
            changed = True
    for key in entry.get("remove", []):
        claimed.pop(resolve_key(layout, str(key)), None)
        changed = True
    if not claimed:
        layout.warnings.append("Space %s has no rooms in this map" % rid)
        return {}

    def cell_of(room):
        return mmapper_cell(layout, room) if room in layout.rooms else None

    def found_targets(room, direction):
        return of_room(layout, room, direction) if room in layout.rooms else []

    hand_front = isinstance(entry.get("front"), str) and entry["front"] != ""
    found_front = str(found["front"]) if isinstance(found.get("front"), str) else ""
    found_inside = "" if not found else space_ids.room_inside(found, found_targets, cell_of)
    said_way = space_ids.way_of(str(entry["front"]) if hand_front else found_front)
    inside_said = (hand_front and isinstance(entry.get("into"), str)) or (not hand_front and found_front != "")
    if hand_front:
        inside = str(entry["into"]) if isinstance(entry.get("into"), str) else ""
    else:
        inside = found_inside if found_front else ""
    base = space_ids.base_of(entry.get("frame", found.get("frame") if not hand_front else None))
    main_room = resolve_key(layout, said_way[0])
    said_side = said_way[1]
    side = side_of(said_side)
    way = said_side if said_side in VERTICAL else ""
    entrance = resolve_key(layout, inside)
    way_out_only = False
    entered = said_way[0] != ""
    if entered and not main_room:
        layout.warnings.append("Space %s: the room %s it was entered from is not in this map" % (rid, said_way[0]))
    if main_room:
        if main_room in claimed:
            layout.warnings.append("Space %s: its front room %s is one of its own rooms" % (rid, main_room))
            return {}
        if not entrance:
            directions = [said_side] if side >= 0 or way else list(EVERY_WAY)
            for direction in directions:
                targets = of_room(layout, main_room, direction)
                if base is not None and not entrance and not inside_said and (side >= 0 or way):
                    entrance = space_ids.way_into(targets, claimed, _by_number(claimed), base, cell_of)
                for target in targets:
                    if not entrance and target in claimed:
                        entrance = target
                        if side < 0 and not way:
                            side = side_of(direction)
                            way = direction if direction in VERTICAL else ""
            if not entrance and not inside_said and said_side and not of_room(layout, main_room, said_side):
                back = opposite(said_side)
                for room in _by_number(claimed):
                    if main_room in of_room(layout, room, back):
                        entrance = room
                        way_out_only = True
                        break
        if side < 0 and not way:
            for direction in EVERY_WAY:
                if entrance in of_room(layout, main_room, direction):
                    side = side_of(direction)
                    way = direction if direction in VERTICAL else ""
                    break
        if side < 0 and not way and entrance:
            for direction in EVERY_WAY:
                if main_room in of_room(layout, entrance, direction):
                    back = opposite(direction)
                    side = side_of(back)
                    way = back if back in VERTICAL else ""
                    break
        if side < 0 and not way:
            layout.warnings.append("Space %s: no side of its front room leads in; taken as north" % rid)
            side = 1
        if not hand_front and side >= 0 and HORIZONTAL[side] not in layout.rooms[main_room]["exits"]:
            way_in = way_in_of(layout, claimed)
            if way_in:
                main_room = way_in[0]
                side = side_of(way_in[1])
                way = way_in[1] if way_in[1] in VERTICAL else ""
                entrance = way_in[2]
    members = list(claimed)
    if changed:
        members.sort(key=int)
    if not entrance and not main_room:
        shown_by = found_inside if not found_front else ""
        entrance = shown_by if shown_by in claimed else members[0]
    way_in = way_in_of(layout, claimed) if way_out_only else []
    frame_seed = str(way_in[2]) if len(way_in) > 2 else entrance
    if entrance not in claimed:
        entrance = ""
    merged = {}
    for field in ("name", "family", "icon", "evidence", "origin", "frame", "number"):
        if field in found:
            merged[field] = found[field]
    if hand_front and "frame" not in entry:
        merged.pop("frame", None)
    merge_patch(merged, entry)
    direction = "" if not main_room else (way if way else (HORIZONTAL[side] if side >= 0 else ""))
    merged_front(layout, merged, hand_front, main_room, direction)
    return {"id": rid, "family": str(merged.get("family", "")), "entry": merged, "hand": entry, "found": found, "claimed": members,
            "front": {"room": main_room, "dir": direction, "to": entrance}, "entered": entered, "frame_seed": frame_seed,
            "rule": rule, "seed": seed, "origin": str(merged.get("origin", "hand")), "evidence": str(merged.get("evidence", ""))}


def give_way(layout, candidates):
    layout.repointed_positions.clear()
    by_door = {}
    hand_of = {}
    sizes = {}
    for record in candidates:
        if record["found"] and not space_schema.hand_picks_rooms(record["hand"]):
            continue
        by_door["%s>%s" % (space_schema.front_room(record), space_schema.front_into(record))] = record["id"]
        sizes[record["id"]] = len(record["claimed"])
        for room in record["claimed"]:
            hand_of[room] = record["id"]
    added_to = {}
    for record in candidates:
        for key in record["hand"].get("add", []):
            added_to[resolve_key(layout, str(key))] = record["id"]
    if not sizes and not added_to:
        return candidates
    kept = []
    for record in candidates:
        if not record["found"] or record["hand"]:
            kept.append(record)
            continue
        instead = by_door.get("%s>%s" % (space_schema.front_room(record), space_schema.front_into(record)), "")
        if not instead:
            shared = {}
            for room in record["claimed"]:
                if room in hand_of:
                    shared[hand_of[room]] = shared.get(hand_of[room], 0) + 1
            size = len(record["claimed"])
            for other in shared:
                if shared[other] >= rule_settings.of(layout).give_way * size \
                        and shared[other] >= rule_settings.of(layout).give_way * sizes[other]:
                    instead = other
        owner = added_to.get(str(record["claimed"][0]), "") if record["claimed"] else ""
        if not instead and owner and all(added_to.get(room, "") == owner for room in record["claimed"]):
            instead = owner
        if not instead:
            kept.append(record)
        else:
            layout.superseded[record["id"]] = instead
    repoint_superseded(layout)
    return kept


def repoint_superseded(layout):
    if not layout.superseded or not layout.places.hand:
        return
    copied = False
    for key in sorted(layout.places.hand):
        entry = layout.places.hand[key]
        if not isinstance(entry, dict):
            continue
        local = entry.get("local")
        local_space = str(local.get("space", "")) if isinstance(local, dict) else ""
        if local_space not in layout.superseded:
            continue
        if not copied:
            put(layout.places, "hand", dict(layout.places.hand))
            copied = True
        moved = copy.deepcopy(entry)
        to = str(layout.superseded[local_space])
        space_schema.repoint_room(moved, local_space, to)
        if "at" in space_schema.place_in(entry, local_space):
            layout.repointed_positions.append({"room": str(key), "field": "local", "from": local_space, "to": to})
        if space_schema.size_frame(entry) == local_space:
            layout.repointed_positions.append({"room": str(key), "field": "size", "from": local_space, "to": to})
        layout.places.hand[key] = moved


def settle_front(layout, record, holder):
    own = record["members"]
    if not own:
        layout.warnings.append("Space %s: every room it names is a smaller space's" % record["id"])
        return False
    if "said_front" not in record:
        record["said_front"] = dict(record["front"])
    said = record["said_front"]
    record["front"] = dict(said)
    if holder.get(str(said["to"]), "") == record["id"] and (str(said["room"]) or not bool(record.get("entered", False))):
        return True
    if not bool(record.get("entered", False)):
        record["front"]["to"] = own[0]
        return True
    held = {room: True for room in own}
    way = way_in_of(layout, held)
    was = "%s %s" % (said["room"], said["dir"])
    if not way:
        layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now, and no other way does; drawn only from inside"
                               % (record["id"], was))
        record["front"] = {"room": "", "dir": "", "to": own[0]}
        return True
    layout.warnings.append("Space %s: its way in (%s) leads into none of its rooms now; entered by %s %s" % (record["id"], was, way[0], way[1]))
    record["front"] = {"room": way[0], "dir": str(way[1]), "to": way[2]}
    return True


def parent_of(layout, record, holder, by_id):
    hand = record["hand"]
    if isinstance(hand.get("parent"), str):
        stored = str(hand["parent"])
        if not stored:
            return WORLD
        if stored in by_id and stored != record["id"]:
            return stored
        layout.warnings.append("Space %s: its parent %s is laid out nowhere; nested by its way in" % (record["id"], stored))
    main_room = space_schema.front_room(record)
    return holder.get(main_room, WORLD) if main_room else WORLD


def way_in_of(layout, claimed):
    build_incoming(layout)
    outside = {}
    for room in claimed:
        for source in layout.frames.incoming.get(room, []):
            if source not in claimed:
                outside[source] = True
    rooms = _by_number(outside)
    for directions in (HORIZONTAL, VERTICAL):
        for room in rooms:
            for direction in directions:
                for target in of_room(layout, room, direction):
                    if target in claimed:
                        return [room, direction, target]
    return []


def _apart(a, b):
    return abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)


def displaced_patch(layout, seed, cut=-1):
    if cut < 0:
        cut = rule_settings.of(layout).space_cut
    seen = {seed: True}
    queue = [seed]
    head = 0
    while True:
        while head < len(queue):
            room = queue[head]
            head += 1
            here = mmapper_cell(layout, room)
            for direction in layout.rooms[room]["exits"]:
                if direction not in HORIZONTAL and direction not in VERTICAL:
                    continue
                for other in of_room(layout, room, direction):
                    if other in seen:
                        continue
                    if _apart(mmapper_cell(layout, other), here) >= cut:
                        continue
                    seen[other] = True
                    queue.append(other)
        joining = sources_near(layout, seen, cut)
        if not joining:
            break
        for room in joining:
            seen[room] = True
            queue.append(room)
    return queue


def sources_near(layout, found, cut):
    low_x = low_y = 1 << 30
    high_x = high_y = -(1 << 30)
    for room in found:
        cell = mmapper_cell(layout, room)
        low_x, low_y = min(low_x, cell.x), min(low_y, cell.y)
        high_x, high_y = max(high_x, cell.x), max(high_y, cell.y)
    frames = layout.frames
    if frames.levels_rooms != len(layout.rooms):
        seen_levels = {}
        for cell in layout.cells:
            seen_levels[cell.z] = True
        frames.levels[:] = list(seen_levels)
        put(frames, "levels_rooms", len(layout.rooms))
    joining = []
    for z in frames.levels:
        for y in range(low_y - cut + 1, high_y + cut):
            for x in range(low_x - cut + 1, high_x + cut):
                for source in layout.cells.get(Vector3i(x, y, z), []):
                    if source in found or source in joining:
                        continue
                    for direction in layout.rooms[source]["exits"]:
                        if direction not in HORIZONTAL and direction not in VERTICAL:
                            continue
                        leads = False
                        for target in of_room(layout, source, direction):
                            there = mmapper_cell(layout, target)
                            if target in found and abs(there.x - x) + abs(there.y - y) + abs(there.z - z) < cut:
                                leads = True
                        if leads:
                            joining.append(source)
                            break
    return joining
