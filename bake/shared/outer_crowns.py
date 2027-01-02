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


def own_leaf(space, room, side, project=PROJECT):
    for part in (kit_plans(project).get(space) or {}).get("placements") or ():
        if part.get("part") == "door_leaf" and part.get("way") == [room, side]:
            return part
    return {}


def door_along(space, room, side, project=PROJECT):
    leaf = own_leaf(space, room, side, project)
    if not leaf:
        return None
    east, _up, south = leaf["origin"]
    return float(east) if side in ("north", "south") else -float(south)


INTO = {"west": (-1, 0), "north": (0, 1), "east": (1, 0), "south": (0, -1)}
BACK = {"west": "east", "north": "south", "east": "west", "south": "north"}
FACING = {"south": 0, "west": 90, "north": 180, "east": 270}


def plot_deep(site):
    """How far, in cells, a land plot reaches from the field's side its way goes through back into the field."""
    return site["plot"][2 if INTO[site["way"]][0] else 3]


def plot_on_side(site, field):
    """Whether the plot lies inside `field` (x, y, wide, deep), against the side its way goes through and at the middle of it."""
    x, y, wide, deep, _ = site["plot"]
    east, north = INTO[site["way"]]
    at = (x + wide / 2 - field[0] - field[2] / 2, y + deep / 2 - field[1] - field[3] / 2)
    return at == (east * (field[2] - wide) / 2, north * (field[3] - deep) / 2)


@code_ran.memo()
def land_plots():
    """Single-room houses that keep their miniature as a land stamp under a separate playable frame. `way`: the side of the field the house is entered through."""
    with open(os.path.join(PROJECT, "data/house_kit/land_plots.json"), encoding="utf-8") as handle:
        return json.load(handle)["spaces"]
