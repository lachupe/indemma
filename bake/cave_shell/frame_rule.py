"""The automatic cave wave and its input filter use the same test for a frame."""

from bake.shared import vocab

TRUNK = "trunk"
WET_TERRAINS = vocab.terrain("water_and_under")


def under_rock(frame) -> bool:
    """Whether every room of a frame (the edge table's `frames` entry) lies under rock: a cavern, a tunnel or water, its sky underground."""
    rows = list(frame.get("rooms", {}).values())
    return bool(rows) and not frame.get("vessel") and all(
        r[8] == "underground" and (r[9] in ("CAVERN", "TUNNEL") or r[9] in WET_TERRAINS) for r in rows)


def in_trunk(frame) -> bool:
    return frame.get("hollow") == TRUNK


def shell_takes(frame) -> bool:
    return under_rock(frame) or in_trunk(frame)
