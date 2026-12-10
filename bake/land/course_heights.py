"""How tall a built course (a fence, a palisade) stands along a side and beside its gate: the bake's reader of data/course_heights.json, the
one home of the fact (facts.json `course.height`). The game's reader is src/runtime/rooms/course_heights.gd; both read the file, so no number
is copied.

    height_of(kind)   the course's height in units; a KeyError for a kind the file does not name
"""
from __future__ import annotations

import functools
import json
import os

from bake.shared.common import PROJECT

PATH = os.path.join(PROJECT, "data", "course_heights.json")


@functools.lru_cache(maxsize=None)
def table(path=PATH):
    """The file's `heights` (read once)."""
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["heights"]


def height_of(kind):
    """How tall a course of `kind` ("fence", "palisade") stands."""
    return float(table()[kind])
