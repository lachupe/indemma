"""What the height solve takes of the client's settle input (bake/room_rules/settle_input.py document()).

solve_part() is the one reader the solve and the land stage take them from (solve_stage(): the story's storey decision, its chasms, its
rivers under a deck, its settle floors; land_stage(): the chasms); tests/test_settle_reads.py holds bake/land to it."""
from __future__ import annotations


def solve_part(settle):
    """{"decided", "fall_cells", "under_rivers", "floors"} of `settle` (None or {}: no settle input, an empty part): the storey decision
    (story.story_decided()), the fall cells, the rivers under a deck (the first room of each `under` row) and the settle's floors (its bridges
    and decks): all the solve takes of it."""
    if not settle:
        return {}
    return {"decided": settle.get("storeys"), "fall_cells": list(settle.get("fall_cells") or ()),
            "under_rivers": {str(row[0]) for row in settle.get("under") or ()},
            "floors": set(settle.get("bridges") or ()) | set(settle.get("decks") or {})}
