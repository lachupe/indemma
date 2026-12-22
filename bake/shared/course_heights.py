"""How tall a built course (a fence, a palisade) stands along a side and beside its gate: the bake's reader of data/course_heights.json, the
one home of the fact (facts.json `course.height`). The game's reader is src/runtime/rooms/course_heights.gd; both read the file, so no number
is copied.

    height_of(kind)       the course's height in units; a KeyError for a kind the file does not name
    hedge_width(height)   how thick a hedge of that height stands: the towns' hedge of 1.8, a low one slimmer, so that it stays a hedge
"""
from __future__ import annotations

import json
import os

from bake.shared.common import PROJECT
from bake.shared import code_ran

HEDGE_WIDTH = 1.8
HEDGE_SPREAD = 1.2
PATH = os.path.join(PROJECT, "data", "course_heights.json")


@code_ran.memo()
def table(path=PATH):
    """The file's `heights` (read once)."""
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["heights"]


def height_of(kind):
    """How tall a course of `kind` ("fence", "palisade") stands."""
    return float(table()[kind])


def hedge_width(height):
    """How thick a hedge `height` tall stands across its line."""
    return min(HEDGE_WIDTH, HEDGE_SPREAD * height)
