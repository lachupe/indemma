from __future__ import annotations

import json

from bake import edge_pieces
from bake.room_facts.catalogue import Catalogue
from bake.ways import carried, plate, stairs, step

SCHEMA = 1
TOOL = "bake/ways"


def edge_table(path):
    with open(path, "rb") as handle:
        raw = handle.read()
    return json.loads(edge_pieces.ungz(raw) if path.endswith(".gz") else raw)


def records(map_folder, edges_path, stairs_path):
    """The way records file as this package decides it so far: the map seed, the edge step's table and its front stairs."""
    catalogue = Catalogue.read(map_folder)
    return {"schema": SCHEMA, "tool": TOOL, "ends": step.ends(catalogue, stairs.read(stairs_path)), "sides": carried.sides(edge_table(edges_path))}


def unfitted(ends):
    return plate.unfitted(ends)
