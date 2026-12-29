from __future__ import annotations

import json
import os

import numpy as np

from bake.floor_pictures import kinds
from bake.shared import common

BED_KIND = 4
MARSH_KIND = 5
NEUTRAL_FLAT = 0.3
PAVING = 3
RIVER_TYPES = (4, 6)
STREET_FLOOR_KINDS = (0, 4, 5, 6, 9)
CULTURE_PICTURE = 1
DWARVEN = {2: "dwarven_tiles", 3: "dwarven_grand"}
FLOOR_MATERIALS = {0: "paving", 1: "planks", 2: "earth", 3: "rushes", 4: "setts", 5: "flags", 6: "marble", 7: "rock", 8: "sand",
                   9: "broken_flags", 10: "gravel"}


class Look:
    def __init__(self, p):
        self.terrain = int(p["terrain_type"])
        self.floor_kind = int(p.get("floor_kind", 0))
        self.culture = int(p.get("culture_floor", 0))
        self.worn = bool(p.get("weathered", False))
        self.smooth_rock = bool(p.get("smooth_rock", False))


class MissingMaterial(RuntimeError):
    pass



class Table:
    def __init__(self, document):
        self.kinds = {int(k): v for k, v in document["kinds"].items()}
        self.road_styles = {int(k): v for k, v in document["road_styles"].items()}
        self.worn = dict(document.get("worn", {}))
        self.beds = {int(k): v for k, v in document.get("beds", {}).get("terrain_types", {}).items()}
        self.bed_kinds = {int(k): v for k, v in document.get("beds", {}).get("floor_kinds", {}).items()}
        self.mean = {name: row["mean"] for name, row in document["materials"].items() if "mean" in row}

    def name_of(self, kind):
        if kind not in self.kinds:
            raise MissingMaterial("floor pictures (8u): the ground kind %d is not in the table 'kinds' of %s; add it with tools/floor_tiles.py" % (kind, kinds.MATERIALS))
        return self.kinds[kind]

    def style_name(self, style):
        if style not in self.road_styles:
            raise MissingMaterial("floor pictures (8u): the road style %d is not in the table 'road_styles' of %s; add it with tools/floor_tiles.py" % (style, kinds.MATERIALS))
        return self.road_styles[style]

    def bed_name(self, look):
        if look.terrain in RIVER_TYPES and look.floor_kind in self.bed_kinds:
            return self.bed_kinds[look.floor_kind]
        if look.terrain not in self.beds:
            raise MissingMaterial("floor pictures (8u): the table 'beds' of %s names no bed for the terrain type %d" % (kinds.MATERIALS, look.terrain))
        return self.beds[look.terrain]

    def own_name(self, look):
        if look.terrain in self.beds:
            return self.bed_name(look)
        if look.terrain != PAVING:
            return self.name_of(look.terrain)
        if look.culture in DWARVEN:
            return DWARVEN[look.culture]
        if look.culture == CULTURE_PICTURE:
            return "grass"
        name = FLOOR_MATERIALS.get(look.floor_kind, "paving")
        return "smooth_rock" if name == "rock" and look.smooth_rock else name

    def ground_name(self, kind, look):
        name = self.name_of(kind)
        if name == "street_flags" and look.culture:
            return self.own_name(Look({"terrain_type": PAVING, "culture_floor": look.culture}))
        return name

    def is_street(self, look):
        return look.terrain == PAVING and (look.culture != 0 or look.floor_kind in STREET_FLOOR_KINDS)

    def road_name(self, style, look):
        if style != PAVING:
            return self.style_name(style)
        if self.is_street(look):
            return self.own_name(look)
        return "setts_road" if look.terrain == PAVING else "field"

    def worn_name(self, name, look):
        return self.worn.get(name, name) if look.worn else name

    def row(self, name, look, worn=True):
        name = self.worn_name(name, look) if worn else name
        if name not in self.mean:
            raise MissingMaterial("floor pictures (8u): the material %s has no row 'mean' in %s; run tools/floor_tiles.py" % (name, kinds.MATERIALS))
        return self.mean[name]

    def flat(self, name, ground_srgb, look):
        row = self.row(name, look)
        return np.asarray(row["colour"], float) + np.asarray(row["ground"], float) * np.asarray(ground_srgb, float)

    def fixed(self, name, look):
        return not np.any(np.asarray(self.row(name, look)["ground"], float))

    def flat_road(self, style, look):
        if style is None:
            return np.full(3, NEUTRAL_FLAT)
        return np.asarray(self.row(self.road_name(int(style), look), look, worn=False)["colour"], float)

    def key(self, kind_ids, styles, look):
        worn = {self.worn_name(name, look) for name in {self.ground_name(k, look) for k in kind_ids} | {self.own_name(look)}}
        roads = {self.road_name(int(s), look) for s in styles}
        return {name: self.row(name, look, worn=False) for name in sorted(worn | roads)}


def table():
    with open(os.path.join(common.PROJECT, kinds.MATERIALS), encoding="utf-8") as handle:
        return Table(json.load(handle))


def encode(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)
