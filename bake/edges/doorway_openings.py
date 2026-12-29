from __future__ import annotations

import json
import math
import os
import posixpath

from bake.room_rules import wall_kits
from bake.shared.common import PROJECT
from bake.shared import code_ran

TABLE = "data/doorway_openings.json"
SQUARE = "square"
ARCH = "arch"
STEPPED = "stepped"
LOOK_ROOT = "look/"


@code_ran.memo()
def document(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


def table():
    return document().get("openings", {})


def leaves():
    return document().get("leaves", {})


def simplified(file):
    return posixpath.normpath(file) if file else ""


def snapped(value, step):
    return float("%.15g" % (math.floor(value / step + 0.5) * step))


def drawn_file(file):
    file = simplified(file)
    if not file.startswith(LOOK_ROOT):
        return file
    return str(wall_kits.look_gates()["models"].get(file.split("/")[1], ""))


def of(file):
    file = simplified(file)
    if not file:
        return {}
    drawn = drawn_file(file)
    if not drawn:
        built = wall_kits.look_gates()
        return {"width": snapped(2.0 * built["clear_half"], 0.01), "height": float(built["clear_top"]), "shape": SQUARE,
                "depth": float(built["depth"])}
    got = table().get(drawn)
    if not isinstance(got, dict):
        return {}
    return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}
