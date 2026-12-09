from __future__ import annotations

import math

import numpy as np

from bake import wall_kits
from bake.edges import doors, doorway_openings
from bake.room_facts import facts, look
from bake.room_facts import presentation as p
from bake.room_facts.catalogue import SIDES
from bake.room_facts.layout import WORLD
from bake.sides import boundary, door_models

PARAPET_LOW = 1.6
CREST_LOW = 1.2
NATURAL_FAMILIES = ("den", "perch")
PACK_FILE = "res://assets/%s/%s.glb"
WALL_FILE = "template-wall"
DEFAULT_FAMILY = "natural"
ASSETS = "res://assets/"
MODEL = ".glb"
FAMILY_CAUSES = ("cave", "building", "stone")
LOOK_CAUSES = ("cave", "building", "")
WALL_DOORS = ("wall", "furniture", "cloth")
LOOK_DOORS = ("cloth", "barred")
CLOSURES = ("closure_a", "closure_b")
TABLE_PIECES = ("wall", "wall_half", "wall_detail", "corner", "gate", "gate_open")
WALLED_KINDS = ("closed", "void", "opening", "open", "drawn")
WAY_KINDS = ("opening", "open", "drawn")
NARROW_KINDS = ("open", "opening")
NARROW_TERRAINS = ["CAVERN", "TUNNEL"]


def pack_of(family):
    packs = wall_kits.packs()
    return str(packs.get(family, packs[DEFAULT_FAMILY]))


def available(family):
    return door_models.exists(PACK_FILE % (pack_of(family), WALL_FILE))


def pack_has(pack, piece):
    return door_models.exists(PACK_FILE % (pack, wall_kits.way_files()[piece]))


def under_assets(path):
    return path[len(ASSETS):] if path.startswith(ASSETS) else path


def model_file(path):
    file = under_assets(path)
    return file[:-len(MODEL)] if file.endswith(MODEL) else file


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
    said = boundary.boundary(step, rid, side, step.land)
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
    if wears["fallback"]:
        face["fallback"] = True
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


def mouth_piece(family):
    return "gate_rock" if pack_has(pack_of(family), "gate_rock") else "gate"


def by_cause(faces):
    out = []
    for cause in LOOK_CAUSES:
        for face in faces:
            if face and face not in out and (not cause or str(face.get("cause", "")) == cause):
                out.append(face)
    return out


def no_piece(piece):
    return {"file": "", "kit": "", "own": False, "piece": piece}


def look_says(faces):
    return any(str(face.get("look", "")) and not face.get("fallback", False) for face in faces) \
        and any(str(face.get("kit", "")) and face.get("fallback", False) for face in faces)


def way_piece(record, family, piece):
    faces = [record.get("kit_a", {}), record.get("kit_b", {})]
    kits = [str(record.get("side_kit", ""))] + [str(face.get("kit", "")) for face in faces]
    if piece == "gate" and look_says(faces):
        kits = [str(face.get("kit", "")) for face in faces if not face.get("fallback", False)]
    for wanted in ((piece, "gate") if piece == "gate_rock" else (piece,)):
        for kit in kits:
            if kit and wall_kits.base(kit) == family and wall_kits.has_piece(kit, wanted):
                return {"file": model_file(wall_kits.path_of(kit, wanted)), "kit": kit, "own": True, "piece": wanted}
    if piece == "gate_open":
        return no_piece(piece)
    if piece == "gate":
        for face in by_cause(faces):
            if str(face.get("look", "")):
                return {"file": "look/%s/%s" % (face["look"], piece), "kit": "", "own": False, "piece": piece}
    packs = wall_kits.packs()
    worn = [packs["natural"] if family == "natural" else ""] + [face_pack(face) for face in faces]
    pack = packs["natural"] if packs["natural"] in worn else packs["worked"] if packs["worked"] in worn else ""
    if not pack or not pack_has(pack, piece):
        return no_piece(piece)
    return {"file": "%s/%s" % (pack, wall_kits.way_files()[piece]), "kit": "", "own": False, "piece": piece}


def prop_stands(record):
    prop = record.get("doorway_prop", {})
    return isinstance(prop, dict) and bool(prop) and not prop.get("dropped", False)


def walled_door(door):
    made = str(door.get("family", ""))
    if not made and str(door.get("look", "")) in LOOK_DOORS:
        made = str(door["look"])
    return made in WALL_DOORS or (made == "rock" and doors.door_wall(str(door.get("named", "")))) \
        or p.seamless_door({"door_flags": door.get("flags", [])})


def piece_in(record, family, door, mouth, arch, open_arch):
    if not door and prop_stands(record):
        return ""
    if mouth:
        return mouth_piece(family)
    if door and not walled_door(door):
        return "gate"
    if open_arch["own"]:
        return "gate_open" if str(record.get("arch", {}).get("kind", "")) == "elven_open" else ""
    if not door and arch["file"]:
        kind = str(record.get("kind", ""))
        stone = any(str(record.get(closure, {}).get("kind", "")) == "stone" for closure in CLOSURES)
        if (arch["own"] and kind in WAY_KINDS) or (kind == "open" and stone):
            return "gate"
    return ""


def doorway(record):
    faces = [record.get("kit_a", {}), record.get("kit_b", {})]
    family = ""
    for cause in FAMILY_CAUSES:
        for face in faces:
            if not family and face and str(face.get("cause", "")) == cause:
                family = str(face["family"])
    door = record.get("door", {}) if isinstance(record.get("door", {}), dict) else {}
    mouth = bool(record.get("narrows", False)) or any(bool(record.get(closure, {}).get("mouth", False)) for closure in CLOSURES)
    arch = way_piece(record, family, "gate")
    open_arch = way_piece(record, family, "gate_open")
    piece = piece_in(record, family, door, mouth, arch, open_arch)
    if not piece:
        return {"piece": "", "file": "", "family": family, "kit": arch["kit"] or str(record.get("side_kit", "")), "arch": arch["file"]}
    stands = way_piece(record, family, piece)
    if not stands["file"]:
        return {"piece": "", "file": "", "family": family, "kit": "", "arch": ""}
    named = "client" if piece == "gate" and not mouth and open_arch["own"] and not wall_kits.hangs_leaf(open_arch["kit"]) else piece
    file = stands["file"]
    if stands["own"]:
        varied = wall_kits.variant(stands["kit"], stands["piece"], str(record.get("key", "")))
        if varied and varied != wall_kits.PLAIN:
            file = model_file(wall_kits.ROOT % varied)
    return {"piece": named, "file": file, "family": family, "kit": stands["kit"], "arch": arch["file"], "of": stands["piece"],
            "opening": doorway_openings.of(file), "drawn": doorway_openings.drawn_file(file)}


def void_way(record):
    return record.get("kind", "") == "void" and not str(record.get("b", "")) and bool(record.get("exit_a", False))


def climb_doorway(record):
    if not record.get("kit_a", {}) and not record.get("kit_b", {}):
        return {}
    return doorway({**record, "kind": "opening", "narrows": True, "door": {}, "doorway_prop": {}})


def wear(step, record, narrowing):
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


def stand(record, narrowing):
    if record["kind"] not in ("closed", "void"):
        record["doorway"] = doorway({**record, "narrows": narrowing})
    elif void_way(record):
        record["doorway"] = doorway({**record, "kind": "opening", "narrows": narrowing})
    record["climb_doorway"] = climb_doorway(record)


def annotate(step, record):
    if record.get("kind", "") not in WALLED_KINDS:
        return
    narrowing = narrows(step, record)
    if wear(step, record, narrowing):
        stand(record, narrowing)
