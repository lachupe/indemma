from __future__ import annotations

import functools
import json
import os

from bake.common import PROJECT

TABLE = "data/props/wall_kits.json"


@functools.lru_cache(maxsize=None)
def table(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


def kits():
    return table()["kits"]


def row(kit):
    return kits().get(kit, {})


def look_gates():
    return table()["look_gates"]


def packs():
    return table()["packs"]


def way_files():
    return table()["way_files"]


def has(kit):
    return kit in kits()


def base(kit):
    return str(row(kit).get("base", ""))


def has_piece(kit, piece):
    return piece in row(kit).get("files", {})


def variants_of(kit, piece):
    return row(kit).get("variants", {}).get(piece, [])


def own_colour(kit):
    return bool(row(kit).get("own_colour", False))


def tint_of(kit):
    return tuple(row(kit).get("tint", (1.0, 1.0, 1.0)))


def bare_outside(kit):
    return bool(row(kit).get("bare_outside", False))


def outside_kit(kit):
    return str(row(kit).get("outside", kit))


def under_roof(kit):
    return str(table()["roofed"].get(kit, kit))


def face_kit(own, across_roofed):
    instead = str(row(own).get("beside_roof", ""))
    return instead if across_roofed and instead else own


def side_kit(a, a_roofed, b, b_roofed):
    first, second = face_kit(a, b_roofed), face_kit(b, a_roofed)
    if not first or not second:
        return first + second
    return min(first, second)


def stone_leaf(kit):
    return str(row(kit).get("leaf", "base")) == "stone"


def leaf_from(entry):
    if not isinstance(entry, dict):
        return None
    if "leaf" in entry:
        entry = table()["leaves"].get(str(entry["leaf"]), {})
    size = entry.get("size")
    if not str(entry.get("file", "")) or not isinstance(size, list) or len(size) != 3 or min(size) <= 0.0:
        return None
    return entry


def look_row(look):
    return table()["look_leaves"].get(look, {})


def leaf_of(kit, name=""):
    held = row(kit)
    said = name.lower()
    if said:
        for entry in held.get("named_leaves", []):
            if any(str(word) in said for word in entry.get("has", [])):
                return leaf_from(entry) or leaf_from(held.get("own_leaf"))
    return leaf_from(held.get("own_leaf"))


def hangs_leaf(kit):
    return leaf_of(kit) is not None or str(row(kit).get("leaf", "base")) != "none"
