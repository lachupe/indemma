import re
from pathlib import Path

HAND_PATH = Path("data/overlays/layout_hand.json")
OWNER = re.compile(r"\(tools/place_by_hand\.py, ([^)]+)\)\s*$")


def tag_of(spec):
    return "(tools/place_by_hand.py, %s)" % spec["name"]


def room_lines(entry, move, frame, at, was, evidence):
    line = {"at": at, "origin": "hand", "evidence": evidence}
    if was is not None:
        line["was"] = was
    for flag in ("over", "afloat"):
        if move.get(flag):
            line[flag] = True
    if frame:
        line["space"] = frame
        entry["local"] = line
    else:
        entry["position"] = line


def room_size(entry, size, frame, evidence):
    entry["size"] = {"cells": [float(value) for value in size], "origin": "hand", "evidence": evidence}
    if frame:
        entry["size"]["in"] = "local"
        entry.setdefault("local", {"space": frame})
