"""What became of a hand's place the layout could not use (RoomPositions.stale_entry, note_stale, frame_reason, stale_text): made in
another frame, in a turned-down or unmade one, or on a base the map has moved since."""
from __future__ import annotations

from bake.layout.map_state import WORLD

LINE_SEED = "pandora"
LINES = {"size": "size", "local": "place in its space"}


def frame_reason(state, frame):
    if not frame:
        return "room_not_in_frame"
    if frame in state.rejected:
        return "frame_rejected"
    if not state.space(frame):
        return "frame_undefined"
    return "room_not_in_frame"


def cell_text(cell):
    return "<null>" if cell is None else "(%d, %d, %d)" % tuple(cell)


def stale_text(entry):
    frame = str(entry.get("frame", ""))
    named = "the world" if not frame else frame
    now_in = "the world" if not str(entry.get("in", "")) else str(entry.get("in", ""))
    line = LINES.get(str(entry.get("field", "position")), "position")
    reason = str(entry.get("reason", ""))
    if reason == "frame_rejected":
        return "its %s was made in %s, which is turned down; it is in %s now" % (line, named, now_in)
    if reason == "frame_undefined":
        return "its %s was made in %s, which no layer or rule makes now; it is in %s now" % (line, named, now_in)
    if reason == "room_not_in_frame":
        return "its %s was made in %s; it is in %s now" % (line, named, now_in)
    if reason == "moved_by_map":
        return "the base of the room moved from %s to %s in %s; the hand's position still applies" % (
            cell_text(entry.get("was")), cell_text(entry.get("now")), now_in)
    return "its %s no longer matches" % line


def stale_entry(state, rid, hand, reason, now, now_in):
    entry = {"room": rid, "frame": str(hand["frame"]), "reason": reason, "was": hand["was"], "now": now, "in": str(now_in),
             "entry": state.hand[rid]}
    if str(hand.get("field", "")) == "local":
        entry["field"] = "local"
    entry["text"] = stale_text(entry)
    return entry


def seed_answered(entry, field, reason):
    if reason != "frame_rejected" or not isinstance(entry, dict):
        return False
    line = entry.get(field)
    return isinstance(line, dict) and str(line.get("origin", "")) == LINE_SEED


def note_stale(state, rid, hand, reason, now, now_in=WORLD):
    if not seed_answered(state.hand.get(rid), str(hand.get("field", "position")), reason):
        state.stale.append(stale_entry(state, rid, hand, reason, now, now_in))
