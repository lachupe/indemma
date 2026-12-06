from __future__ import annotations

import json
import os

NOWHERE = "nowhere"
RATCHET = os.path.join("tests", "way_plate_ratchet.json")


def unfitted(ends):
    """One line per way down in `ends` whose plate held its opening nowhere, in the rooms' order."""
    out = []
    for room, own in ends.items():
        end = own.get("down")
        if isinstance(end, dict) and str(end.get("plate_fit", "")) == NOWHERE:
            out.append("%s (%s): its way down's opening (%s) fits on no spot of its plate" % (room, end.get("room_name", ""), end.get("way", "")))
    return out


def ceiling(project):
    """The most ways down no plate may hold (the ratchet file's `most.plate_nowhere`); 0 where the file gives none."""
    path = os.path.join(project, RATCHET)
    if not os.path.isfile(path):
        return 0
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    most = doc.get("most") if isinstance(doc, dict) else None
    return int(most.get("plate_nowhere", 0)) if isinstance(most, dict) else 0


def over(ends, project):
    """(lines, whether they are more than the ceiling allows)."""
    lines = unfitted(ends)
    return lines, len(lines) > ceiling(project)
