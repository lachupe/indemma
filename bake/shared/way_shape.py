from __future__ import annotations

import json
import os

from bake.shared import code_ran
from bake.shared.common import PROJECT

TABLE = "data/props/way_shapes.json"


@code_ran.memo()
def table(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


def names(row, project=PROJECT):
    return tuple(table(project)[row])


def built_spaces(project=PROJECT):
    return names("built_spaces", project)


def number(name, project=PROJECT):
    return float(table(project)["numbers"][name])


def deck_half(project=PROJECT):
    return number("deck_width", project) / 2.0
