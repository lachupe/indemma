"""Where a space's frame stands on the grid (LayoutPlacement.frame_numbers, seed_frame, perch): the cell its entry stores, else the
cell of its seed room; a perch (an open space not laid over) also faces toward its first other room."""
from __future__ import annotations

from bake.layout.space_ways import valid_frame

LAYOUT_OVER = "over"


def perch(record):
    return bool(record.get("found", {}).get("open", False)) and str(record.get("entry", {}).get("layout", "")) != LAYOUT_OVER


def frame_numbers(state, record):
    stored = record.get("entry", {}).get("frame")
    if isinstance(stored, dict) and valid_frame(stored):
        frame = {"base": tuple(int(a) for a in stored["base"])}
        if perch(record):
            frame["toward"] = tuple(int(a) for a in stored.get("toward", [1, 0, 0]))
        return frame
    seed = str(record.get("frame_seed", ""))
    return seed_frame(state, record, seed if seed in state.rooms else str(record["front"].get("to", "")))


def seed_frame(state, record, room):
    members = record.get("members", [])
    if room not in state.rooms:
        if not members:
            return {"base": (0, 0, 0)}
        room = str(members[0])
    base = state.cell(room)
    if not perch(record):
        return {"base": base}
    toward = (1, 0, 0)
    for other in members:
        if str(other) == room:
            continue
        offset = tuple(a - b for a, b in zip(state.cell(str(other)), base))
        if abs(offset[1]) > abs(offset[0]):
            toward = (0, 1 if offset[1] > 0 else -1, 0)
        elif offset[0] != 0:
            toward = (1 if offset[0] > 0 else -1, 0, 0)
        break
    return {"base": base, "toward": toward}
