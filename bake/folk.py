"""How tall a storey and a door are for each people (folk): the reader of data/folk_sizes.json, the one home of the fact (facts.json
`folk.sizes`, ADR 0215). The game's reader is src/shared/core/folk_size.gd; both read the file, so no number is copied.

    size_of(folk)   {"storey", "rise", "one_storey", "door_tall", "door_wide", "k"} of a people's row (unknown: the default row's)
    cave_of(folk)   {"height", "plan", "way", "head"} a hollow dug for them is drawn over the plain cave (1.0 each where none is said)
    folk_of(word)   the row a culture word names (`words`, else the word itself where it is a row), "" for none
"""
from __future__ import annotations

import functools
import json
import os

from bake.common import PROJECT

PATH = os.path.join(PROJECT, "data", "folk_sizes.json")
CAVE_KEYS = ("height", "plan", "way", "head")


@functools.lru_cache(maxsize=None)
def table(path=PATH):
    """The parsed file (read once)."""
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def folk_of(word, doc=None):
    """The row a culture word names ("dunlending" -> "dunland", "elven" -> "elven"), "" where none does. Pure over the table."""
    doc = doc or table()
    word = str(word or "").strip().lower().replace("-", " ")
    if word in doc["folks"]:
        return word
    return doc["words"].get(word, doc["words"].get(word.replace(" ", ""), ""))


def size_of(folk, doc=None):
    """A people's sizes: storey and rise (k times the base's; a row's own `rise` where it states one), one storey at most (storey + rise),
    the door's [least, most] tall and wide. An unknown or empty folk is the default row (mannish). Pure over the table."""
    doc = doc or table()
    name = folk_of(folk, doc) or doc["default"]
    row = doc["folks"][name]
    k = float(row["k"])
    storey = round(k * float(doc["base"]["storey"]), 3)
    rise = round(float(row["rise"]) if "rise" in row else k * float(doc["base"]["rise"]), 3)
    return {"folk": name, "k": k, "storey": storey, "rise": rise, "one_storey": round(storey + rise, 3),
            "door_tall": tuple(float(v) for v in row["door_tall"]), "door_wide": tuple(float(v) for v in row["door_wide"])}


def cave_of(folk, doc=None):
    """How much larger a hollow dug for `folk` is drawn over the plain cave (bake/cave_shell/rooms.py Size): the row's `cave`, 1.0 for
    every column it does not state, and for a folk with no row. Pure over the table."""
    doc = doc or table()
    name = folk_of(folk, doc)
    cave = (doc["folks"].get(name) or {}).get("cave") or {}
    return {k: float(cave.get(k, 1.0)) for k in CAVE_KEYS}
