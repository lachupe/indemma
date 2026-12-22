from __future__ import annotations

import json
import os

from bake.shared import code_ran
from bake.shared.common import PROJECT

PATH = os.path.join(PROJECT, "data", "tree_heights.json")


@code_ran.memo()
def classes(path=PATH):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["classes"]


def usual(growth):
    return float(classes()[growth]["usual"])


def draw(growth, rng):
    row = classes()[growth]
    return rng.uniform(float(row["least"]), float(row["most"]))
