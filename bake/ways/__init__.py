from __future__ import annotations

import json

from bake import edge_pieces
from bake.ways import carried, plate

SCHEMA = 1
TOOL = "bake/ways"


def edge_table(path):
    with open(path, "rb") as handle:
        raw = handle.read()
    return json.loads(edge_pieces.ungz(raw) if path.endswith(".gz") else raw)


def records(edges_path):
    """The way records file's sections this package decides so far, from the edge step's table at `edges_path`."""
    return {"schema": SCHEMA, "tool": TOOL, "sides": carried.sides(edge_table(edges_path))}


def unfitted(ends):
    return plate.unfitted(ends)
