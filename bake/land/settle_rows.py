"""What the height solve takes of the client's settle input (bake/room_rules/settle_input.py document()), and the same values by room.

solve_part() is the one reader the solve and the land stage take them from (solve_stage(): the story's storey decision, its chasms, its
rivers under a deck, its settle floors; land_stage(): the chasms); tests/test_settle_reads.py holds bake/land to it; room_rows() and fall_rows() hand a height window's key (solve_regions.window_keys()) exactly those values, by the rooms
they name: no window is keyed by the settle whole."""
from __future__ import annotations

from bake.water.falls import fall_groups

STOREY_LISTS = ("dropped", "squeezed", "occupied")


def solve_part(settle):
    """{"decided", "fall_cells", "under_rivers", "floors"} of `settle` (None or {}: no settle input, an empty part): the storey decision
    (story.story_decided()), the fall cells, the rivers under a deck (the first room of each `under` row) and the settle's floors (its bridges
    and decks): all the solve takes of it."""
    if not settle:
        return {}
    return {"decided": settle.get("storeys"), "fall_cells": list(settle.get("fall_cells") or ()),
            "under_rivers": {str(row[0]) for row in settle.get("under") or ()},
            "floors": set(settle.get("bridges") or ()) | set(settle.get("decks") or {})}


def room_rows(part):
    """{room id: its values in solve_part() `part`}: its decided storey and its rows of the decision's lists, whether it is a river under a deck
    and whether it is a settle floor. The fall cells are fall_rows()'."""
    out = {}
    decided = part.get("decided") or {}
    for room, entry in (decided.get("storeys") or {}).items():
        out.setdefault(str(room), {})["storey"] = entry
    for name in STOREY_LISTS:
        for entry in decided.get(name) or ():
            out.setdefault(str(entry["room"]), {}).setdefault(name, []).append(entry)
    for room in part.get("under_rivers") or ():
        out.setdefault(str(room), {})["under"] = True
    for room in part.get("floors") or ():
        out.setdefault(str(room), {})["floor"] = True
    return out


def fall_rows(part, rooms):
    """[(the rooms a chasm names, the chasm)] of solve_part() `part`'s fall cells on `rooms` (bake/water/falls.py fall_groups(): a chasm is
    every fall cell touching another, the rooms stepping into it and the floor below): a window holding any of those rooms takes the chasm."""
    return [(set(g["cells"]) | set(g["above"]) | set(g["below"]), g) for g in fall_groups(rooms, part.get("fall_cells") or ())]
