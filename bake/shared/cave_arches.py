from __future__ import annotations

import json
import os

from bake.shared import code_ran
from bake.shared.common import PROJECT

TABLE = "data/house_kit/cave_arches.json"
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
ARCH_DEPTH = 1.1


@code_ran.memo()
def domes(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return dict(json.load(handle).get("domes") or {})


def for_dome(name, project=PROJECT):
    return list(domes(project).get(name) or ())


@code_ran.memo()
def openings(project=PROJECT):
    out = {}
    for rows in domes(project).values():
        for item in rows:
            side = str(item["side"])
            room = str(item["room"])
            to = str(item["to"])
            opening = {"width": float(item["width"]), "height": float(item["height"]), "depth": ARCH_DEPTH, "shape": "arch"}
            out[f"{room}:{side}|{to}:{OPPOSITE[side]}"] = opening
            out[f"{to}:{OPPOSITE[side]}|{room}:{side}"] = opening
    return out


def opening_of(record, project=PROJECT):
    a = "%s:%s" % (record.get("a", ""), record.get("dir_a", ""))
    b = "%s:%s" % (record.get("b", ""), record.get("dir_b", ""))
    found = openings(project).get(a + "|" + b)
    return dict(found) if found else {}
