"""The outer crowns (data/house_kit/outer_crowns.json, tools/house_lab/outer_crowns.py): a space a crown walls and frames itself."""
from __future__ import annotations

import json
import os

from bake.shared import code_ran
from bake.shared.common import PROJECT

TABLE = "data/house_kit/outer_crowns.json"


@code_ran.memo()
def crowned(project=PROJECT):
    """{space id: the crown's table row} of every space an outer crown stands for."""
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return dict(json.load(handle).get("spaces") or {})


def opening_of(space, project=PROJECT):
    """The plain opening a crown's own wall frames for the way into `space`, or {} when the crown frames none."""
    return dict(crowned(project).get(space, {}).get("opening") or {})
