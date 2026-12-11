"""The land's answers to the edge step's questions (bake/edges/land_ask.py) that the store's pieces hold: a river's bank (`side_bank`,
bake/edge_land/side_banks.py's), the land and the sea at a cell (`land_cells`, bake/edge_land/land_cells_step.py's). The rock face (`face`) is not a land file's: it is the layout's
on that land, asked of Godot (bake/steps/edge_land.gd) until the layout on the land is pieces."""
from __future__ import annotations

import numpy as np

from bake.edges import land_ask
from bake.edge_land.land_cells import CellTiles

OF_FILES = (land_ask.BANK, land_ask.LAND, land_ask.SEA)
NO_BANK = ("", "", "", "")


class NotAQuestion(ValueError):
    pass


def kind_of(question):
    return question.split("|", 1)[0]


def parse(question):
    parts = question.split("|")
    if parts[0] not in OF_FILES or len(parts) != (3 if parts[0] == land_ask.BANK else 4):
        raise NotAQuestion(question)
    try:
        side = int(parts[2])
    except ValueError:
        raise NotAQuestion(question) from None
    if not 0 <= side < 4:
        raise NotAQuestion(question)
    if parts[0] == land_ask.BANK:
        return parts[0], parts[1], side, None
    xy = parts[3].split(",")
    if len(xy) != 2:
        raise NotAQuestion(question)
    try:
        return parts[0], parts[1], side, (int(xy[0]), int(xy[1]))
    except ValueError:
        raise NotAQuestion(question) from None


def of_land(questions, box, tiles, banks):
    """{question: answer} of every bank, land and sea question of `questions`: the bank rows `banks` {room: [w, n, e, s]} and the cell facts
    of `tiles` {"tx,ty": bytes} over `box` (the `side_bank` and `land_cells` pieces of one stage)."""
    parsed = {q: parse(q) for q in questions}
    out = {}
    cells = {land_ask.LAND: [], land_ask.SEA: []}
    for q, (kind, rid, side, where) in parsed.items():
        if kind == land_ask.BANK:
            out[q] = (banks.get(rid) or NO_BANK)[side]
        else:
            cells[kind].append((q, where))
    facts = CellTiles(box, tiles) if any(cells.values()) else None
    for kind, asked in cells.items():
        if not asked:
            continue
        xs = np.array([w[0] for _, w in asked], np.int64)
        ys = np.array([w[1] for _, w in asked], np.int64)
        said = facts.land(xs, ys) if kind == land_ask.LAND else facts.sea(xs, ys)
        for (q, _), value in zip(asked, said):
            out[q] = bool(value)
    return out
