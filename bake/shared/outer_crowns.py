"""The outer crowns (data/house_kit/outer_crowns.json, tools/house_lab/outer_crowns.py): a space a crown walls and frames itself."""
from __future__ import annotations

import json
import os

from bake.shared import code_ran
from bake.shared.common import PROJECT

TABLE = "data/house_kit/outer_crowns.json"
KIT_TABLES = (TABLE, "data/house_kit/outer/forts.json", "data/house_kit/outer/homes.json", "data/house_kit/outer/hobbit.json",
              "data/house_kit/outer/rock_homes.json", "data/house_kit/outer/ruins.json")


@code_ran.memo()
def crowned(project=PROJECT):
    """{space id: the crown's table row} of every space an outer crown stands for."""
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return dict(json.load(handle).get("spaces") or {})


def opening_of(space, project=PROJECT):
    """The plain opening a crown's own wall frames for the way into `space`, or {} when the crown frames none."""
    return dict(crowned(project).get(space, {}).get("opening") or {})


@code_ran.memo()
def kit_plans(project=PROJECT):
    plans = {}
    for table in KIT_TABLES:
        with open(os.path.join(project, table), encoding="utf-8") as handle:
            for space, plan in (json.load(handle).get("spaces") or {}).items():
                plans.setdefault(space, plan)
    return plans


def hangs_leaf(space, way_in, key, whole, project=PROJECT):
    plans = kit_plans(project)
    plan = plans.get("%s|%s" % (space, way_in)) or (plans.get(space) if whole else None) or {}
    if plan.get("way", key) != key or plan.get("leaf_kind") in (None, "none"):
        return False
    return any(part.get("part") == "door_leaf" for part in plan.get("placements") or ())
