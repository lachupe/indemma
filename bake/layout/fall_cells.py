"""The layout's falls (LayoutSpaces.mark_falls): every deathtrap whose words say the way in is a step off an edge."""
from __future__ import annotations

from bake.room_rules.room_facts.death_kind import is_fall


def mark_falls(state):
    catalogue = state.catalogue
    state.falls = {rid for rid in state.rooms
                   if catalogue.deathtrap(rid) and is_fall(catalogue.name(rid), catalogue.field(rid, "description"))}
    return state.falls
