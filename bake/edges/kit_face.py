from __future__ import annotations

import math

import numpy as np

from bake import wall_kits
from bake.room_facts import facts, look
from bake.room_facts import presentation as p
from bake.room_facts.catalogue import SIDES
from bake.room_facts.layout import WORLD
from bake.sides import boundary, door_models

PARAPET_LOW = 1.6
CREST_LOW = 1.2
NATURAL_FAMILIES = ("den", "perch")
PACK_WALL = "res://assets/%s/template-wall.glb"
DEFAULT_FAMILY = "natural"
TABLE_PIECES = ("wall", "wall_half", "wall_detail", "corner", "gate", "gate_open")
WALLED_KINDS = ("closed", "void", "opening", "open", "drawn")
WAY_KINDS = ("opening", "open", "drawn")
NARROW_KINDS = ("open", "opening")
NARROW_TERRAINS = ["CAVERN", "TUNNEL"]


def available(family):
    packs = wall_kits.packs()
    return door_models.exists(PACK_WALL % packs.get(family, packs[DEFAULT_FAMILY]))


def written(value):
    return float("%.15g" % value)


def snapped(value):
    return written(math.floor(value / 0.001 + 0.5) * 0.001)


def rgb(tint):
    return [snapped(float(np.float32(part))) for part in tint]


def tint_of(materials, culture):
    if not isinstance(materials, dict):
        return look.WHITE
    tint = look.KIND_TINTS.get(str(materials.get("walls", "")), look.WHITE)
    tone = str(materials.get("tone", ""))
    if tone in look.TONE_TINTS:
        return tuple(float(np.float32(a) * np.float32(b)) for a, b in zip(tint, look.TONE_TINTS[tone]))
    return look.CULTURE_TINTS.get(culture, look.WHITE) if tint == look.WHITE else tint


def way_between(step, rid, other, side):
    c = step.catalogue
    return SIDES[side] in c.exits_of(rid) or SIDES[(side + 2) % 4] in c.exits_of(other)


def roofed_side(step, rid, beside):
    return p.walled_building(step, rid) or any(other in step.catalogue.rooms and p.walled_building(step, other) for other in beside)


def open_place(step, rid):
    c = step.catalogue
    if rid not in c.rooms or c.field(rid, "terrain", "") != "CITY" or p.is_indoor(step, rid):
        return False
    from bake.room_facts import words
    return words.names_word(c.name(rid).lower(), p.OPEN_PLACE_NAMES)


def of(step, rid, side, narrowed=False):
    c, layout = step.catalogue, step.layout
    if not rid or side < 0 or side > 3 or rid not in c.rooms:
        return {}
    if p.stands_aloft(step, rid) or layout.fall_cell(rid):
        return {}
    if layout.family_of(layout.space_of(rid)) in NATURAL_FAMILIES:
        return {}
    beside = layout.beside(rid, side)
    if any(layout.eased(rid, other) and way_between(step, rid, other, side) for other in beside):
        return {}
    said = boundary.boundary(step, rid, side)
    kind = str(said.get("kind", "none"))
    if kind == "none" and not narrowed:
        return {}
    patch = step.resolve(rid)
    terrain = c.field(rid, "terrain", "FIELD")
    town_wall = kind == "stone" and bool(said.get("town_side", False))
    roofed_here = roofed_side(step, rid, beside)
    built = roofed_here or town_wall
    cause = "cave"
    family = p.cave_masonry(step, rid, side, beside)
    if not family or not available(family):
        family = str(patch.get("masonry", look.default_family(terrain)))
        if not (kind == "stone" or (kind == "rock" and p.is_indoor(step, rid))) or not available(family):
            return {}
        cause = "building" if built else "stone"
    wears = facts.room_kit(step, rid, patch, family)
    if cause == "cave" and layout.frame_of(rid) == WORLD:
        return {}
    tint = tint_of(patch.get("materials"), step.people.read_culture(rid))
    face = {"cause": cause, "family": family, "hewn": bool(patch.get("hewn", False)),
            "plain": not wears["kit"] and not wears["look"] and tuple(tint) == look.WHITE, "built": built, "kit": wears["kit"],
            "roofed": wears["roofed"], "look": wears["look"], "tint": rgb(tint), "palette": str(patch.get("palette", "")),
            "saturation": float(patch.get("saturation", -1.0))}
    if town_wall and not roofed_here and cause == "building":
        face["town"] = True
    if wears["walls"]:
        face["walls"] = wears["walls"]
    if wears["culture"]:
        face["culture"] = wears["culture"]
    if kind == "stone":
        if p.earth_wall_top(step, rid):
            face["low"] = CREST_LOW
        elif p.wall_top(step, rid) or (town_wall and not roofed_here and (open_place(step, rid) or any(open_place(step, o) for o in beside))):
            face["low"] = PARAPET_LOW
    return face


def narrows(step, record):
    c = step.catalogue
    a, b = str(record.get("a", "")), str(record.get("b", ""))
    if record.get("kind", "") not in NARROW_KINDS or a not in c.rooms or b not in c.rooms:
        return False
    return sorted((str(c.field(a, "terrain", "")), str(c.field(b, "terrain", "")))) == NARROW_TERRAINS


def outdoors(step, rid):
    c = step.catalogue
    return bool(rid) and rid in c.rooms and str(c.field(rid, "terrain", "")) == "INDOORS" and not p.walled_building(step, rid)


def across_kit(face, other):
    theirs = str(other.get("kit", ""))
    if face.get("kit", "") or face.get("look", "") or not theirs:
        return ""
    if wall_kits.base(theirs) != str(face.get("family", "")):
        return ""
    return wall_kits.under_roof(theirs) if face.get("roofed", False) else theirs


def face_pack(face):
    if not face:
        return ""
    if face.get("family", "") == "natural" or wall_kits.base(str(face.get("kit", ""))) == "natural":
        return str(wall_kits.packs()["natural"])
    if face.get("walls", "") == "dungeon":
        return str(wall_kits.packs()["worked"])
    return ""


def wear(step, record):
    narrowing = narrows(step, record)
    c = step.catalogue
    a_id, b_id = str(record.get("a", "")), str(record.get("b", ""))
    if outdoors(step, a_id):
        record["outdoors_a"] = True
    if a_id in c.rooms and b_id in c.rooms and step.layout.eased(a_id, b_id) and record["kind"] in WAY_KINDS:
        record["eased"] = True
    for face in ("a", "b"):
        direction = str(record.get("dir_" + face, ""))
        said = of(step, str(record.get(face, "")), SIDES.index(direction) if direction in SIDES else -1, narrowing)
        if said:
            record["kit_" + face] = said
    a, b = record.get("kit_a", {}), record.get("kit_b", {})
    if not a and not b:
        return False
    if a and b:
        for face, kit in ((a, across_kit(a, b)), (b, across_kit(b, a))):
            if kit:
                face["kit"], face["plain"], face["kit_by"] = kit, False, "across"
    for face, other in ((a, b), (b, a)):
        if face:
            face["face_kit"] = wall_kits.face_kit(str(face["kit"]), bool(other.get("roofed", False)))
            face["pack"] = face_pack(face)
    if not b_id and a and (a["kit"] or a["roofed"]):
        record["outside_kit"] = wall_kits.outside_kit(str(a["kit"]))
        record["outside_bare"] = wall_kits.bare_outside(str(a["kit"]))
    record["side_kit"] = wall_kits.side_kit(str(a.get("kit", "")), bool(a.get("roofed", False)), str(b.get("kit", "")), bool(b.get("roofed", False)))
    return True


def annotate(step, record):
    if record.get("kind", "") not in WALLED_KINDS:
        return
    wear(step, record)
