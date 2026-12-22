from __future__ import annotations

import json
import math
import os
import posixpath
import re

from bake.shared.common import PROJECT
from bake.room_rules.model_pool import godot_hash
from bake.room_rules.room_facts import reads
from bake.shared import code_ran

TABLE = "data/props/wall_kits.json"
ROOT = "res://assets/%s.glb"
FOLDER = "wallkits/"
PLAIN = "wall"
PACK_WALL = "template-wall"
LEADING_NUMBER = re.compile(r"\s*[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?")


@code_ran.memo()
def table(project=PROJECT):
    with open(os.path.join(project, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


def part_token(name):
    return "table:wall_kits:%s" % name


def kit_token(kit):
    return part_token("kits:%s" % kit)


def read_back(argument):
    name = argument.partition(":")[2]
    if name.startswith("kits:"):
        return kits().get(name[len("kits:"):], {})
    return table().get(name)


def part(name):
    reads.touch(part_token(name))
    return table()[name]


def kits():
    return table()["kits"]


def row(kit):
    reads.touch(kit_token(kit))
    return kits().get(kit, {})


def look_gates():
    return part("look_gates")


def ring_gates():
    return part("ring_gates")


def packs():
    return part("packs")


def way_files():
    return part("way_files")


def has(kit):
    reads.touch(kit_token(kit))
    return kit in kits()


def base(kit):
    return str(row(kit).get("base", ""))


def windows():
    return part("windows")


def windowed(kit):
    own = row(kit)
    details = [own.get("files", {}).get("wall_detail"), *own.get("variants", {}).get("wall_detail", [])]
    return any(file in windows() for file in details if file)


def has_piece(kit, piece):
    return piece in row(kit).get("files", {})


def kit_file(own):
    return posixpath.normpath(FOLDER + own)


def kit_path(own):
    return ROOT % kit_file(own)


def path_of(kit, piece):
    own = str(row(kit).get("files", {}).get(piece, ""))
    return kit_path(own) if own else ""


def mixed(text):
    stirred = (godot_hash(text) * 2654435761) & 0xFFFFFFFF
    return (stirred ^ (stirred >> 15)) & 0x7FFFFFFF


def leading_number(text):
    found = LEADING_NUMBER.match(text)
    return float(found.group(0)) if found else 0.0


def variant(kit, piece, key):
    files = variants_of(kit, piece)
    if not files or not key:
        return ""
    if piece != "wall_detail":
        return str(files[mixed(key) % len(files)])
    share = float(row(kit).get("detail_share", part("varied_share")))
    if float(mixed(key + ":share") % 1000) >= 1000.0 * share / part("varied_share"):
        return PLAIN
    cut = key.rfind(":")
    along = math.floor(leading_number(key[cut + 1:]) / 4.0) if cut >= 0 else 0
    return str(files[(mixed(key[:max(cut, 0)]) + along) % len(files)])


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


def inside_kit(kit):
    return str(row(kit).get("inside", ""))


def is_inside(kit):
    if not kit:
        return False
    held = kits()
    for name in held:
        reads.touch(kit_token(name))
    return any(str(entry.get("inside", "")) == kit for entry in held.values())


def paired_face(faces):
    for key in ("a", "b"):
        face = faces.get(key) or {}
        if face and not face.get("inner") and inside_kit(str(face.get("kit", ""))):
            return key
    for key in ("a", "b"):
        face = faces.get(key) or {}
        if face and not face.get("inner") and is_inside(str(face.get("kit", ""))):
            return key
    return ""


def under_roof(kit):
    return str(part("roofed").get(kit, kit))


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
        entry = part("leaves").get(str(entry["leaf"]), {})
    size = entry.get("size")
    if not str(entry.get("file", "")) or not isinstance(size, list) or len(size) != 3 or min(size) <= 0.0:
        return None
    return entry


def leaf_path(leaf):
    return kit_path(str(leaf["file"]))


def look_row(look):
    return part("look_leaves").get(look, {})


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
