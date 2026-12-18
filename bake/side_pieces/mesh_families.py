"""The one reader of data/sides/mesh_families.json, the table of side mesh families (ADR 0331). The bake, the censuses and the game read it."""
from __future__ import annotations

import json
import os

PATH = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "sides", "mesh_families.json")


def load(path=PATH):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["meshes"]


def models(path=PATH):
    return {name: list(row["models"]) for name, row in load(path).items() if "models" in row}


def linear(path=PATH):
    return {name for name, row in load(path).items() if row.get("linear")}


def long_meshes(path=PATH):
    return tuple(name for name, row in load(path).items() if row.get("long"))


def grow(path=PATH):
    return {name: float(row["grow"]) for name, row in load(path).items() if "grow" in row}


def bake_linear(path=PATH):
    return tuple(name for name, row in load(path).items() if row.get("bake_linear"))
