from __future__ import annotations

import json
import os

from bake.shared import code_ran

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FILE = os.path.join(HERE, "data", "cave_shell_pilot.json")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
ARCH_DEPTH = 1.1


@code_ran.memo(maxsize=4)
def _read(path, stamp):
    with open(path, encoding="utf-8") as handle:
        domes = json.load(handle).get("domes") or {}
    out = {}
    for row in domes.values():
        for item in row.get("arch_openings") or ():
            side = str(item["side"])
            room = str(item["room"])
            to = str(item["to"])
            opening = {"width": float(item["width"]), "height": float(item["height"]), "depth": ARCH_DEPTH, "shape": "arch"}
            out[f"{room}:{side}|{to}:{OPPOSITE[side]}"] = opening
            out[f"{to}:{OPPOSITE[side]}|{room}:{side}"] = opening
    return out


def openings():
    return dict(_read(FILE, os.stat(FILE).st_mtime_ns))


def opening_of(record):
    a = "%s:%s" % (record.get("a", ""), record.get("dir_a", ""))
    b = "%s:%s" % (record.get("b", ""), record.get("dir_b", ""))
    found = openings().get(a + "|" + b)
    return dict(found) if found else {}
