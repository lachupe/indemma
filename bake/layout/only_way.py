"""A world room whose one way is up or down to one room, stacked on it (RoomPositions.place_cellars, place_treetops, only_way_anchor): an
indoor room led to only up is the cellar under its room (only down: the hollow over it), and a room led to only down whose words put it up a
tree is the tree's crown over its foot."""
from __future__ import annotations

from bake.layout.map_state import VERTICAL, WORLD
from bake.layout.world_index import move_world_room, world_at
from bake.room_rules.room_facts import words

TREETOP_WORDS = "room_positions.TREETOP_WORDS"


def only_way_anchor(state, room):
    if state.frame_of_room(room) != WORLD or room in state.moved or state.kept(room) or state.deathtrap(room):
        return ""
    anchor = ""
    ways = 0
    for direction, entry in state.exits(room).items():
        if "EXIT" not in entry["flags"]:
            continue
        if direction not in VERTICAL:
            return ""
        ways += 1
        for target in entry["outgoing"]:
            if target == room or target not in state.rooms:
                continue
            if anchor and anchor != target:
                return ""
            anchor = target
    if not anchor or ways != 1 or state.frame_of_room(anchor) != WORLD or state.deathtrap(anchor):
        return ""
    if any(other not in (anchor, room) for other in state.incoming().get(room, ())):
        return ""
    return anchor


def _stack(state, room, anchor, rise, rule, evidence):
    a = state.cell_of(anchor)
    to = (a[0], a[1], a[2] + rise)
    origin = state.cell_of(room)
    if to == origin or any(other != room for other in world_at(state, to)):
        return
    move_world_room(state, room, to, {"by": "rule", "rule": rule, "evidence": evidence, "from": origin, "anchor": anchor})


def place_cellars(state):
    for room in sorted(state.rooms):
        if state.terrain_of(room) != "INDOORS":
            continue
        anchor = only_way_anchor(state, room)
        if not anchor:
            continue
        rise = -1 if "up" in state.exits(room) else 1
        evidence = "%s (%s) is INDOORS and leads only %s, to %s (%s): a cellar or a hollow %s it" % (
            state.rooms[room].get("name", ""), room, "up" if rise < 0 else "down", state.rooms[anchor].get("name", ""), anchor,
            "under" if rise < 0 else "over")
        _stack(state, room, anchor, rise, "under its way up" if rise < 0 else "over its way down", evidence)


def treetop_words(state, room):
    text = state.rooms[room].get("name", "")
    said = state.rooms[room].get("fields", {}).get("description", [])
    if said:
        text += " " + str(said[0])
    return words.rx(TREETOP_WORDS).search(text) is not None


def place_treetops(state):
    for room in sorted(state.rooms):
        if "down" not in state.exits(room) or not treetop_words(state, room):
            continue
        anchor = only_way_anchor(state, room)
        if not anchor:
            continue
        evidence = "%s (%s) leads only down, to %s (%s), and its words put it up a tree: the tree's crown over its foot" % (
            state.rooms[room].get("name", ""), room, state.rooms[anchor].get("name", ""), anchor)
        _stack(state, room, anchor, 1, "over its way down, up its tree", evidence)
