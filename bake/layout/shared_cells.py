"""Rooms of one frame crowded into one cell (SpaceNesting.warn_shared_cells): two or more rooms whose rectangles overlap there, a deck,
a bridge and a river under its bridge apart, are a warning of the layout."""
from __future__ import annotations

from bake.layout.map_state import WORLD
from bake.room_rules.side_records.geometry import RECT_EPSILON
from bake.shared.grid import rects_overlap

BRIDGE = "bridge"


def _decked(state, rid):
    return rid in state.decks or BRIDGE in state.room_name(rid).lower() or rid in state.bridges


def warn_shared_cells(state, frame, cells):
    for cell, there in cells.items():
        if len(there) < 2:
            continue
        standing = []
        for rid in there:
            if rid in state.under and str(state.under[rid][0]) in there:
                continue
            crowded = any(other != rid and not _decked(state, rid) and not _decked(state, other)
                          and rects_overlap(state.rect_of(rid), state.rect_of(other), float(RECT_EPSILON)) for other in there)
            if crowded and state.room_name(rid) not in standing:
                standing.append(state.room_name(rid))
        if len(standing) >= 2:
            state.warnings.append("%s has %d rooms in one cell, (%d, %d, %d): %s" % (
                "The world" if frame == WORLD else "Space %s" % frame, len(standing), *cell, ", ".join(standing)))
