"""The hand-made gatehouses of a town's ring (data/props/hand_gatehouse.json): by the way's edge key, the half width of the passage and the gap the
ring's wall leaves for it. The one owner of both numbers; the part's maker and the side stage read them here."""
from __future__ import annotations

import json
import os

from bake.shared.common import PROJECT

FILE = os.path.join(PROJECT, "data", "props", "hand_gatehouse.json")
CLEARANCE = (0.0, 0.4)


def read(path=FILE):
    """{edge key: {"passage_half", "gap"}}, refused if a gap is not the passage's width plus a reveal of at most CLEARANCE."""
    with open(path, encoding="utf-8") as handle:
        rows = json.load(handle)["gatehouses"]
    for key, row in rows.items():
        half, gap = float(row["passage_half"]), float(row["gap"])
        if not CLEARANCE[0] <= gap - 2.0 * half <= CLEARANCE[1]:
            raise ValueError("hand_gatehouse %s: its gap %.2f is not the passage %.2f plus a reveal of at most %.1f" % (key, gap, 2.0 * half, CLEARANCE[1]))
    return rows


def gap_of(key, rows=None):
    """The gap the ring leaves for the hand gatehouse of edge `key`, or None where the edge has none."""
    row = (read() if rows is None else rows).get(key)
    return None if row is None else float(row["gap"])
