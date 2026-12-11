"""The hand's groups (LayoutSpaces.settle_groups): rooms named together inside one frame, smaller groups first; a group keeps the rooms
of its frame no other group took, and is named by the hand or by its rooms' most common name."""
from __future__ import annotations

from bake.layout.map_state import WORLD
from bake.layout.space_settle import by_size


def most_common(counts):
    best, most = "", -1
    for key in sorted(counts):
        if counts[key] > most:
            best, most = key, counts[key]
    return best


def settle_groups(state, groups, holder):
    for record in sorted(groups, key=by_size):
        stored = record.get("entry", {}).get("parent")
        parent = stored if isinstance(stored, str) else holder.get(str(record["front"].get("to", "")), WORLD)
        members, names = [], {}
        for room in record["claimed"]:
            if holder.get(room, WORLD) == parent and room not in state.group_of:
                members.append(room)
                name = state.catalogue.name(room)
                names[name] = names.get(name, 0) + 1
        if not members:
            state.warnings.append("Group %s: every room it names is another group's or another space's" % record["id"])
            continue
        record.update({"members": members, "parent": parent, "display": "group", "display_by": "hand",
                       "name": str(record["entry"].get("name", most_common(names)))})
        state.groups[record["id"]] = record
        for room in members:
            state.group_of[room] = record["id"]
