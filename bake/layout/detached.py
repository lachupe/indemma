"""Rooms MMapper drew away from the room they open onto, put back beside it (RoomPositions.place_detached, misplaced_exits, belongs_at,
detached_group, group_fits): a small group of world rooms reached only through one exit whose drawn step is not the exit's own, moved
whole to the cell the exit points at, over or under a way up or down where the room stacks, else beside it."""
from __future__ import annotations

from bake.layout.map_state import HORIZONTAL, OFFSETS, VERTICAL, WORLD, opposite
from bake.layout.world_index import move_world_room, world_at
from bake.room_rules.room_facts import words
from bake.shared import vocab

DETACHED_RULE = "L-4"
BUILT_OR_DUG = ("CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER")


def _step(direction):
    side = HORIZONTAL.index(direction) if direction in HORIZONTAL else -1
    return OFFSETS[side] if side >= 0 else (0, 0, 1 if direction == "up" else -1)


def misplaced_exits(state):
    found = []
    for anchor in sorted(state.rooms):
        here = state.cell(anchor)
        for direction, entry in state.exits(anchor).items():
            if direction not in HORIZONTAL and direction not in VERTICAL:
                continue
            if "EXIT" not in entry["flags"]:
                continue
            offset = _step(direction)
            for target in entry["outgoing"]:
                if target == anchor or target not in state.rooms:
                    continue
                there = state.cell(target)
                if tuple(there[k] - here[k] for k in range(3)) != offset:
                    found.append((anchor, direction, target))
    return found


def stacks(state, target):
    if state.terrain_of(target) in BUILT_OR_DUG or state.terrain_of(target) in vocab.terrain("water_and_under"):
        return True
    return words.settings_rx("stacked_words").search(state.rooms[target].get("name", "").lower()) is not None


def belongs_at(state, anchor, direction, target):
    origin = state.cell_of(anchor)
    there = state.cell_of(target)
    if direction in VERTICAL:
        if stacks(state, target):
            return [(origin[0], origin[1], origin[2] + (1 if direction == "up" else -1))]
        toward = (there[0] - origin[0], there[1] - origin[1])
        order = sorted(range(4), key=lambda side: (-(OFFSETS[side][0] * toward[0] + OFFSETS[side][1] * toward[1]), side))
        found = []
        for side in order:
            through = any(other != target for other in state.targets(anchor, HORIZONTAL[side]))
            if not through:
                found.append(tuple(origin[k] + OFFSETS[side][k] for k in range(3)))
        return found
    for back in HORIZONTAL + VERTICAL:
        if anchor in state.targets(target, back) and back != opposite(direction):
            return []
    return [tuple(origin[k] + _step(direction)[k] for k in range(3))]


def detached_group(state, start, anchor, most=-1):
    if most < 0:
        most = int(state.settings["detached_rooms"])
    group = [start]
    seen = {start, anchor}
    head = 0
    incoming = state.incoming()
    while head < len(group):
        room = group[head]
        head += 1
        if state.water(room) or room in state.moved or state.kept(room):
            return []
        near = [other for direction in state.exits(room) for other in state.targets(room, direction)]
        near += incoming.get(room, [])
        for other in near:
            if other in seen or state.frame_of_room(other) != WORLD:
                continue
            seen.add(other)
            if state.deathtrap(other):
                continue
            group.append(other)
            if len(group) > most:
                return []
    return group


def group_fits(state, group, offset, reserved):
    own = set(group)
    for room in group:
        cell = state.cell_of(room)
        to = (cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2])
        if to in reserved or any(other not in own for other in world_at(state, to)):
            return False
    return True


def _rule(vertical, direction, stacked):
    if not vertical:
        return "across the side it opens onto"
    if stacked:
        return "over its way up" if direction == "up" else "under its way down"
    return "beside its way up, raised" if direction == "up" else "beside its way down, sunk"


def place_detached(state):
    reserved = set()
    reach = int(state.settings["raised_reach"])
    for anchor, direction, target in misplaced_exits(state):
        vertical = direction not in HORIZONTAL
        if state.frame_of_room(anchor) != WORLD or state.frame_of_room(target) != WORLD:
            continue
        a, t = state.cell_of(anchor), state.cell_of(target)
        step = (t[0] - a[0], t[1] - a[1], t[2] - a[2])
        if vertical:
            if step == _step(direction):
                continue
            if step[2] == 0 and max(abs(step[0]), abs(step[1])) <= reach:
                continue
        elif step == _step(direction):
            continue
        if target in state.moved or state.kept(target) or state.deathtrap(target) or state.deathtrap(anchor):
            continue
        wanted = belongs_at(state, anchor, direction, target)
        if not wanted:
            continue
        group = detached_group(state, target, anchor)
        if not group or detached_group(state, anchor, target, len(group)):
            continue
        for cell in wanted:
            offset = (cell[0] - t[0], cell[1] - t[1], cell[2] - t[2])
            if not group_fits(state, group, offset, reserved):
                continue
            distance = abs(offset[0]) + abs(offset[1]) + abs(offset[2])
            evidence = "%s (%s) leads %s to %s, which MMapper drew %d cell%s from there" % (
                state.rooms[anchor].get("name", ""), anchor, direction, "it" if len(group) == 1 else "this group of %d" % len(group),
                distance, "" if distance == 1 else "s")
            rule = _rule(vertical, direction, cell[2] != a[2])
            starts = {room: state.cell_of(room) for room in group}
            for room in group:
                to = tuple(starts[room][k] + offset[k] for k in range(3))
                move_world_room(state, room, to, {"by": "rule", "rule": rule, "evidence": evidence, "from": starts[room], "anchor": anchor})
                reserved.add(to)
            break
