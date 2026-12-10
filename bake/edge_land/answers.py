"""The land's answers to the edge step's questions (bake/edges/land_ask.py) that a land folder holds: a river's bank (surface.json's
`borders.banks`), the land and the sea at a cell (land_cells.bin, bake/land_cells_step.py's). The rock face (`face`) is not a land file's: it is the layout's
on that land, asked of Godot (bake/steps/edge_land.gd) until the layout on the land is pieces."""
from __future__ import annotations

import json

import numpy as np

from bake.edges import land_ask
from bake.land_cells import CellFile
from bake.world_io import as_folder

SIDE_LETTERS = ("w", "n", "e", "s")
OF_FILES = (land_ask.BANK, land_ask.LAND, land_ask.SEA)


class NotAQuestion(ValueError):
    pass


def kind_of(question):
    return question.split("|", 1)[0]


def banks_of(world):
    meta = world.meta
    document = (meta.get("surface") or {}).get("document")
    if not document or not world.exists(document):
        return {}
    banks = (json.loads(world.read_bytes(document)).get("borders") or {}).get("banks")
    return banks if isinstance(banks, dict) else {}


def bank(banks, rid, side, neighbours):
    own = (banks.get(rid) or {}).get(SIDE_LETTERS[side])
    if own is not None:
        return str(own)
    back = SIDE_LETTERS[(side + 2) % 4]
    for neighbour in neighbours:
        theirs = (banks.get(str(neighbour)) or {}).get(back)
        if theirs is not None:
            return str(theirs)
    return ""


def parse(question):
    parts = question.split("|")
    if len(parts) != 4 or parts[0] not in OF_FILES:
        raise NotAQuestion(question)
    try:
        side = int(parts[2])
    except ValueError:
        raise NotAQuestion(question) from None
    if not 0 <= side < 4:
        raise NotAQuestion(question)
    if parts[0] == land_ask.BANK:
        return parts[0], parts[1], side, [n for n in parts[3].split(",") if n]
    xy = parts[3].split(",")
    if len(xy) != 2:
        raise NotAQuestion(question)
    try:
        return parts[0], parts[1], side, (int(xy[0]), int(xy[1]))
    except ValueError:
        raise NotAQuestion(question) from None


def of_land(questions, land):
    """{question: answer} of every bank, land and sea question of `questions`, read from the land folder `land`."""
    world = as_folder(land)
    parsed = {q: parse(q) for q in questions}
    out = {}
    banks = None
    cells = {land_ask.LAND: [], land_ask.SEA: []}
    for q, (kind, rid, side, where) in parsed.items():
        if kind == land_ask.BANK:
            if banks is None:
                banks = banks_of(world)
            out[q] = bank(banks, rid, side, where)
        else:
            cells[kind].append((q, where))
    facts = CellFile(world) if any(cells.values()) else None
    for kind, asked in cells.items():
        if not asked:
            continue
        xs = np.array([w[0] for _, w in asked], np.int64)
        ys = np.array([w[1] for _, w in asked], np.int64)
        said = facts.land(xs, ys) if kind == land_ask.LAND else facts.sea(xs, ys)
        for (q, _), value in zip(asked, said):
            out[q] = bool(value)
    return out
