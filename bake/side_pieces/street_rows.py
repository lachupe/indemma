from __future__ import annotations

import json
import os

from bake.shared.paths import ROOT

KIT = os.path.join(ROOT, "data", "house_kit")
ROWS_PATH = os.path.join(KIT, "street_rows.json")
PLANS_PATH = os.path.join(KIT, "street_row_houses.json")
FACING = {"north": "south", "south": "north", "east": "west", "west": "east"}
CORNERS = ("west", "south", "east", "north")
NEAR = 0.05


def read(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def rows(resolve):
    plans = read(PLANS_PATH)
    return [dict(row, name=name, houses=plans.get(name, []), faces=[dict(face, room=str(resolve(face["room"]))) for face in row["faces"]])
            for name, row in read(ROWS_PATH).items()]


def spans_on(row, room, side, line):
    if not row["houses"] or not any(face["room"] == room and face["side"] == side for face in row["faces"]):
        return []
    along = 0 if side in ("north", "south") else 1
    (start, stop), at = (line[0][along], line[1][along]), line[0][1 - along]
    ends = dict(zip(CORNERS, row["footprint"], strict=True))
    if abs(ends[FACING[side]] - at) > NEAR:
        return []
    low, high = row["footprint"][along::2]
    middle = (low + high) / 2.0
    walls = [(low, high)] if along != row["houses"][0].get("axis", 0) else [(middle + low, middle + high) for low, high in (house["span"] for house in row["houses"])]
    return [(max(low, start) - start, min(high, stop) - start) for low, high in walls if min(high, stop) - max(low, start) > NEAR]
