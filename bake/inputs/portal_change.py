"""Identify a single local move and validate its downstream room and edge queues."""
from __future__ import annotations

from dataclasses import dataclass

from bake.inputs import input_view

KINDS = ("entry", "room", "exit", "layout_room", "layout_space", "frame", "edge", "edge_land")
PLACEMENT = {"world", "stacked", "under", "steps", "house", "house_key", "house_front"}
ROOM_APPEARANCE = {"look", "sides", "wall_tint", "tint_by_culture"}


@dataclass(frozen=True)
class Move:
    key: str
    room: str
    frame: str
    members: frozenset
    keys: frozenset


def single(tx, changes, since, local=()):
    grouped = {}
    for kind, key in changes:
        grouped.setdefault(kind, set()).add(key)
    entries = grouped.get("entry", set())
    frames = grouped.get("frame", set())
    if len(entries) != 1 or len(frames) != 1:
        return None
    if grouped.keys() - {"entry", "frame", "layout_room", "edge", "edge_land", "room_fact"} - set(local):
        return None
    entry, frame = next(iter(entries)), next(iter(frames))
    if not entry.startswith(input_view.LAYOUT_ROOM) or tx.changed_fields("entry", entry, since) != {"local"}:
        return None
    key = input_view.room_named(entry)
    changed = grouped.get("layout_room", set())
    if key not in changed:
        return None
    space = tx.get("frame", frame)
    if not space or space.get("kind") != "portal":
        return None
    members = frozenset(space["rooms"])
    room = str(tx.get("room", key)["map_id"])
    if room not in members or any(grouped.get(kind, set()) - members for kind in local):
        return None
    for name in changed:
        view = tx.get("layout_room", name)
        fields = tx.changed_fields("layout_room", name, since)
        if not view or view["frame"] != frame or view["realised"] or view["fronts_from"] or not fields:
            return None
        if fields - (PLACEMENT | {"cell", "centre"} if name == key else PLACEMENT):
            return None
    for name in grouped.get("room_fact", ()):
        fields = tx.changed_fields("room_fact", name, since)
        if name not in changed or not fields or fields - ROOM_APPEARANCE:
            return None
    for name in grouped.get("edge", set()) | grouped.get("edge_land", set()):
        edge = tx.get("edge", name)
        if not name.startswith(key + ":") or not edge or edge["a"] != room or edge.get("b") or edge["kind"] != "closed":
            return None
    return Move(key, room, frame, members, frozenset(changed))
