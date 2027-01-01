from __future__ import annotations

import math
import os

import numpy as np

from bake.shared import gate_tower, keyed_table, kit_ways, outer_crowns, walk_opening
from bake.room_rules import wall_kits, wall_packs
from bake.edges import doors, doorway_openings, houses
from bake.room_rules.room_facts import look, wear as room_wear, words
from bake.room_rules.room_facts import presentation as p
from bake.room_rules.room_facts.catalogue import SIDES
from bake.room_rules.room_facts.layout import GRID_SIZE, WORLD
from bake.room_rules.side_records import boundary, geometry, split_way

PARAPET_LOW = 1.6
CREST_LOW = 1.2
RAIL_LOW = 1.0
EARTH_CREST = "earth"
NATURAL_FAMILIES = ("den", "perch")
MODEL_FAMILY = "worked"
UNDER_MODEL = "under_model"
ASSETS = "res://assets/"
MODEL = ".glb"
FAMILY_CAUSES = ("cave", "building", "stone")
LOOK_CAUSES = ("cave", "building", "")
WALL_DOORS = ("wall", "furniture", "cloth")
LOOK_DOORS = ("cloth", "barred")
CLOSURES = ("closure_a", "closure_b")
TABLE_PIECES = ("wall", "wall_half", "wall_detail", "spur", "corner", "gate", "gate_hewn", "gate_open", "gate_small", "gate_carved")
WIDENED = ("gate", "gate_open")
WALLED_KINDS = ("closed", "void", "opening", "open", "drawn")
WAY_KINDS = ("opening", "open", "drawn")
NARROW_KINDS = ("open", "opening")
NARROW_TERRAINS = ["CAVERN", "TUNNEL"]
STANDS = "stands"
WORN_FROM = "worn_from"
OWNERS = (("hand", "hand"), ("rock", "cave"), ("walled", "building"), ("says", "stated"))
WORN = ("family", "hewn", "kit", "look", "tint", "walls", "culture", "palette", "saturation")
LOWERED = ("low", "crest", "crest_gaps")
# A hand's railing as the side got it: the rest of the side past its ways stands it too, where the front of a house took it off the face.
HAND_RAIL = "hand_rail"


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


def street_of(step, rid, beside):
    if room_wear.street_keeps(step, rid) & {rid, *beside}:
        return ""
    houses = room_wear.street_houses(step, rid)
    standing = [room for room in (rid, *beside) if room in step.catalogue.rooms and p.walled_building(step, room)]
    return "house" if any(room in houses for room in standing) else "wall"


def open_place(step, rid):
    c = step.catalogue
    if rid not in c.rooms or c.field(rid, "terrain", "") != "CITY" or p.is_indoor(step, rid):
        return False
    from bake.room_rules.room_facts import words
    return words.names_word(c.name(rid).lower(), p.OPEN_PLACE_NAMES)


def stated(step, rid, side, narrowed=False, walled_arch=False):
    c, layout = step.catalogue, step.layout
    if not rid or side < 0 or side > 3 or rid not in c.rooms:
        return {}
    if p.stands_aloft(step, rid) or layout.fall_cell(rid):
        return {}
    face = room_face(step, rid, side, narrowed, walled_arch)
    if not face or not taken_off(step, rid):
        return face
    if face["cause"] == "stone":
        face["cause"] = "building"
    face["built"] = True
    face.pop("town", None)
    return face


def taken_off(step, rid):
    if step.layout.keeps_inside(rid):
        return False
    return step.facts.of(UNDER_MODEL, rid, lambda: houses.under_model(step, rid))


def cut_in_rock(patch):
    return bool(patch.get("hewn", False)) or bool(patch.get("dressed", False))


def model_face(step, rid):
    patch = step.resolve(rid)
    wears = room_wear.of(step, rid, patch, MODEL_FAMILY)
    tint = tint_of(step.resolve(wears["from"]).get("materials"), look.read_culture(step.catalogue, step.overlay, step.people, step.sky, wears["from"]))
    face = {"cause": "building", "family": MODEL_FAMILY, "hewn": cut_in_rock(patch),
            "plain": not wears["kit"] and not wears["look"] and tuple(tint) == look.WHITE, "built": True, "kit": wears["kit"],
            "roofed": wears["roofed"], "look": wears["look"], "tint": rgb(tint), "palette": str(patch.get("palette", "")),
            "saturation": float(patch.get("saturation", -1.0))}
    face[STANDS] = {"hand": wears["hand"], "rock": False, "walled": p.walled_building(step, rid), "says": not wears["default"] and bool(wears["kit"] or wears["look"] or wears["walls"]),
                    "first": room_wear.by_id(min(step.layout.house(rid) or [rid], key=room_wear.by_id)), "places": room_wear.place_kits(step, rid)}
    note_own(face, step, rid, patch, MODEL_FAMILY, wears)
    face[WORN_FROM] = wears["from"]
    if wears["fallback"]:
        face["fallback"] = True
    if wears["walls"]:
        face["walls"] = wears["walls"]
    if wears["culture"]:
        face["culture"] = wears["culture"]
    return face


def bordered_model(step, rid, side, narrowed):
    if not taken_off(step, rid):
        return False
    kind = str(boundary.boundary(step, rid, side, step.land).get("kind", "none"))
    return kind != "none" or narrowed or SIDES[side] in step.catalogue.exits_of(rid)


def uncut_inside(patch, description):
    materials = patch.get("materials")
    return (patch.get("masonry") == "natural" and not patch.get("hewn")
            and isinstance(materials, dict) and materials.get("walls") in look.UNCUT_WALLS
            and look.walls_said_uncut(materials, description))


def crest_of(step, rid, side, face, placed, open_side, beside):
    """(crest, how high) of what closes stone side `side` of room `rid` in place of a room-high wall, ("", 0.0) for none: a hand's railing on
    this very side (`side_kinds` railing, its `make`) first, under a roof too; else on a side under the open sky (`open_side`) an earth wall
    top's turf, or the balustrade of the place's kit where the room's words name a rail."""
    said = p.hand_rail(step.resolve(rid), side)
    if said:
        return said, RAIL_LOW
    if p.earth_wall_top(step, rid):
        return EARTH_CREST, CREST_LOW
    rail = wall_kits.placed_rail(placed, face["kit"])
    if rail and open_side and not beside and p.railed(step, rid):
        return rail, RAIL_LOW
    return "", 0.0


def crest_gaps(layout, rid, side, patch):
    if not p.hand_rail(patch, side):
        return []
    gaps = patch["side_kinds"][SIDES[side]].get("end_gaps", {})
    if not gaps:
        return []
    low, high = map(float, geometry.side_span(geometry.piece_rect(layout, rid), side))
    if sum(gaps.values()) >= (high - low) * GRID_SIZE:
        raise ValueError(f"room {rid}: railing end gaps fill its {SIDES[side]} side")
    return [[low, low + width / GRID_SIZE] if end in ("west", "south") else [high - width / GRID_SIZE, high]
            for end, width in sorted(gaps.items())]


def builds_its_own(step, rid):
    return p.walled_building(step, rid) and not p.in_rock(step, rid) and not p.natural_city(step, rid)


def room_face(step, rid, side, narrowed, walled_arch=False):
    c, layout = step.catalogue, step.layout
    beside = layout.beside(rid, side)
    if layout.family_of(layout.space_of(rid)) in NATURAL_FAMILIES:
        return model_face(step, rid) if bordered_model(step, rid, side, narrowed) else {}
    if any(layout.eased(rid, other) and way_between(step, rid, other, side) for other in beside):
        return {}
    said = boundary.boundary(step, rid, side, step.land)
    kind = str(said.get("kind", "none"))
    if kind == "none" and not narrowed and not walled_arch:
        return model_face(step, rid) if bordered_model(step, rid, side, narrowed) else {}
    patch = step.resolve(rid)
    town_wall = kind == "stone" and bool(said.get("town_side", False))
    roofed_here = roofed_side(step, rid, beside)
    direction = SIDES[side] if 0 <= side < len(SIDES) else ""
    hand_wall = kind == "stone" and not beside and direction in (patch.get("wall_kits_by_side") or {}) and layout.frame_of(rid) != WORLD
    built = roofed_here or town_wall or hand_wall
    cause = "cave"
    rock = family = p.cave_masonry(step, rid, side, beside)
    if family and builds_its_own(step, rid):
        family = room_wear.family_of(step, rid, patch)
    if not family or not wall_packs.available(family):
        family = room_wear.family_of(step, rid, patch)
        if not (kind == "stone" or (kind == "rock" and p.is_indoor(step, rid)) or (walled_arch and (built or p.is_indoor(step, rid)))) or not wall_packs.available(family):
            return model_face(step, rid) if taken_off(step, rid) else {}
        cause = "building" if built else "stone"
    street = street_of(step, rid, beside) if built and kind == "stone" else ""
    wears = room_wear.of(step, rid, patch, family, street=street, side=direction)
    if cause == "cave" and layout.frame_of(rid) == WORLD:
        return model_face(step, rid) if taken_off(step, rid) else {}
    tint = tint_of(step.resolve(wears["from"]).get("materials"), look.read_culture(step.catalogue, step.overlay, step.people, step.sky, wears["from"]))
    face = {"cause": cause, "family": family, "hewn": cut_in_rock(patch),
            "plain": not wears["kit"] and not wears["look"] and tuple(tint) == look.WHITE, "built": built, "kit": wears["kit"],
            "roofed": wears["roofed"], "look": wears["look"], "tint": rgb(tint), "palette": str(patch.get("palette", "")),
            "saturation": float(patch.get("saturation", -1.0))}
    face[STANDS] = {"hand": wears["hand"], "rock": p.in_rock(step, rid) or p.natural_city(step, rid), "walled": p.walled_building(step, rid),
                    "house": p.is_indoor(step, rid) or p.roofless_building(step, rid),
                    "says": not wears["default"] and bool(wears["kit"] or wears["look"] or wears["walls"]),
                    "first": room_wear.by_id(min(layout.house(rid) or [rid], key=room_wear.by_id)), "across": rock if rock != family else "",
                    "places": room_wear.place_kits(step, rid),
                    "street": room_wear.street_kits(step, rid, street) if street else {}}
    note_own(face, step, rid, patch, family, wears, direction)
    face[WORN_FROM] = wears["from"]
    stands = face[STANDS]
    if family == "natural" and stands["walled"] and not (stands["rock"] or stands["says"]):
        stands["uncut"] = uncut_inside(patch, c.field(rid, "description", ""))
    if town_wall and not roofed_here and cause == "building":
        face["town"] = True
    if wears["fallback"]:
        face["fallback"] = True
    if wears["walls"]:
        face["walls"] = wears["walls"]
    if wears["culture"]:
        face["culture"] = wears["culture"]
    if kind == "stone":
        crest, low = crest_of(step, rid, side, face, stands["places"], not roofed_here, beside)
        if crest:
            face["low"] = low
            face["crest"] = crest
            gaps = crest_gaps(layout, rid, side, patch)
            if gaps:
                face["crest_gaps"] = gaps
            if p.hand_rail(step.resolve(rid), side):
                face[HAND_RAIL] = {name: face[name] for name in LOWERED if name in face}
        elif p.hand_parapet(step.resolve(rid), side) or p.wall_top(step, rid) or (town_wall and not roofed_here and (open_place(step, rid) or any(open_place(step, o) for o in beside))):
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


def note_own(face, step, rid, patch, family, wears, side=""):
    if not wall_kits.inside_kit(str(wears["kit"])):
        return
    own = room_wear.own(step, rid, patch, family, side)
    materials = patch.get("materials")
    how = materials.get("how") if isinstance(materials, dict) else {}
    named = isinstance(how, dict) and str(how.get("walls", "")) in look.OWN_WORDS
    walls = str(materials.get("walls", "")) if isinstance(materials, dict) and named else ""
    own_look = own["look"] if own["hand"] else (look.wall_look(materials) if named else "")
    face[STANDS].update({"own_kit": str(own["kit"]) if own["hand"] else "", "own_look": own_look,
                         "own_stated": bool(own["hand"] or named), "own_walls": walls})


def paired_kit(face):
    kit = str(face.get("kit", ""))
    partner = wall_kits.inside_kit(kit)
    return (kit, partner) if partner else None


def own_wall(face, kit, partner):
    stands = face.get(STANDS, {})
    if not stands.get("walled", False) and not stands.get("hand", False):
        return None
    if "own_kit" in stands:
        if not stands.get("own_stated", False):
            return None
        if stands.get("own_walls") in look.KIT_WALLS:
            return kit, ""
        own_kit, own_look = str(stands["own_kit"]), str(stands["own_look"])
        if not own_kit and not own_look:
            return None
        if own_kit in (kit, partner) and not own_look:
            return None
        return own_kit, own_look
    if not (stands.get("says") or stands.get("hand")):
        return None
    wall = str(face.get("look", ""))
    own_kit = str(face.get("kit", ""))
    if not wall and own_kit in ("", kit, partner):
        return None
    return own_kit, wall


def set_finish(face, kit, wall):
    face["kit"], face["look"] = kit, wall
    face["plain"] = not kit and not wall and tuple(face.get("tint", look.WHITE)) == tuple(look.WHITE)


def keep_wall_inside(face, finish):
    set_finish(face, finish[0], finish[1])
    face["inner"] = True


def read_outer(face, source, kit):
    if face.get(STANDS, {}).get("rock"):
        return
    for name in LOWERED:
        face.pop(name, None)
    face.pop("inner", None)
    for name in (*WORN, WORN_FROM):
        if name in source:
            face[name] = source[name]
        else:
            face.pop(name, None)
    face.pop("fallback", None)
    if source.get("fallback", False):
        face["fallback"] = True
    face["kit"], face["look"] = kit, ""
    face["plain"] = not kit and tuple(face.get("tint", look.WHITE)) == tuple(look.WHITE)


def pair_inside_faces(a, b, pair_a, pair_b):
    pair = pair_a or pair_b
    for face, own_pair in ((a, pair_a), (b, pair_b)):
        if face.get(STANDS, {}).get("rock"):
            continue
        if own_pair:
            kit, partner = own_pair
            finish = own_wall(face, kit, partner)
            if finish:
                keep_wall_inside(face, finish)
            else:
                set_finish(face, partner, "")
            continue
        finish = own_wall(face, pair[0], pair[1]) if pair else None
        if finish:
            keep_wall_inside(face, finish)


def pair_sides_of(a_id, a, b_id, b, pair_a, pair_b, side):
    if a.get("roofed") != b.get("roofed"):
        roofed = (a_id, a, pair_a, b) if a.get("roofed") else (b_id, b, pair_b, a)
        if roofed[2]:
            return roofed
    if side == "a" and pair_a:
        return a_id, a, pair_a, b
    if side == "b" and pair_b:
        return b_id, b, pair_b, a
    if pair_a:
        return a_id, a, pair_a, b
    return b_id, b, pair_b, a


def pair_outside_faces(a_id, a, b_id, b, pair_a, pair_b, side):
    source_id, source, (kit, partner), other = pair_sides_of(a_id, a, b_id, b, pair_a, pair_b, side)
    finish = own_wall(source, kit, partner)
    if finish:
        keep_wall_inside(source, finish)
    elif source.get("roofed"):
        set_finish(source, partner, "")
    else:
        set_finish(source, kit, "")
    record_outside = {"outside_kit": kit, "outside_bare": wall_kits.bare_outside(kit)}
    if not other:
        return record_outside
    if other.get(STANDS, {}).get("rock"):
        return record_outside
    finish = own_wall(other, kit, partner)
    if finish:
        keep_wall_inside(other, finish)
        return record_outside
    if not other.get("roofed"):
        other_pair = pair_a if source_id == b_id else pair_b
        if other_pair:
            set_finish(other, other_pair[0], "")
        else:
            read_outer(other, source, kit)
            other["of"] = source_id
        return record_outside
    other["inner"] = True
    return record_outside


def pair_lone_face(record, rid, face, pair):
    kit, partner = pair
    if not face.get(STANDS, {}).get("rock"):
        if face.get("roofed"):
            finish = own_wall(face, kit, partner)
            if finish:
                keep_wall_inside(face, finish)
            else:
                set_finish(face, partner, "")
        else:
            set_finish(face, kit, "")
    record["outside_kit"] = kit
    record["outside_bare"] = wall_kits.bare_outside(kit)
    across = face.get(STANDS, {}).get("across")
    if across:
        face["across"] = across


def kits_in_one_line(first, second):
    return first == second or (bool(first) and bool(second) and (wall_kits.inside_kit(first) == second or wall_kits.inside_kit(second) == first))


def keep_second_pair_inner(a_id, a, b_id, b, pair_a, pair_b, side):
    if a.get("inner") or b.get("inner"):
        return
    _, source, pair, other = pair_sides_of(a_id, a, b_id, b, pair_a, pair_b, side)
    if not pair or not other:
        return
    if not kits_in_one_line(str(source.get("kit", "")), str(other.get("kit", ""))):
        other["inner"] = True


def pair_one_wall(record, a_id, a, b_id, b, pair_a, pair_b):
    if a and b:
        side, by = owner_of(a_id, a, b_id, b)
        if a.get("roofed") and b.get("roofed"):
            pair_inside_faces(a, b, pair_a, pair_b)
        else:
            record.update(pair_outside_faces(a_id, a, b_id, b, pair_a, pair_b, side))
        keep_second_pair_inner(a_id, a, b_id, b, pair_a, pair_b, side)
        return side, by
    rid, face, pair = (a_id, a, pair_a) if a else (b_id, b, pair_b)
    pair_lone_face(record, rid, face, pair)
    return ("a" if a else "b"), "alone"


def pair_standing(a, b):
    key = wall_kits.paired_face({"a": a, "b": b})
    return str((a if key == "a" else b or {}).get("kit", "")) if key else ""


def owner_of(a_id, a, b_id, b):
    mine, theirs = a.get(STANDS, {}), b.get(STANDS, {})
    for name, by in OWNERS:
        if bool(mine.get(name)) != bool(theirs.get(name)):
            return ("a" if mine.get(name) else "b"), by
    if all(a.get(name) == b.get(name) for name in WORN):
        return "a", "group"
    first = (mine.get("first", room_wear.by_id(a_id)), room_wear.by_id(a_id)) <= (theirs.get("first", room_wear.by_id(b_id)), room_wear.by_id(b_id))
    return ("a" if first else "b"), "first"


def streets_kit(face, owner, kit):
    stands = owner.get(STANDS, {})
    if stands.get("hand") or stands.get("rock") or owner.get("hewn"):
        return kit
    street = {**stands.get("street", {}), **face.get(STANDS, {}).get("street", {})}
    return street.get(kit, kit)


def read_owner(face, owner, outside):
    kit = streets_kit(face, owner, room_wear.open_kit(str(owner.get("kit", ""))))
    if kit != room_wear.open_kit(str(owner.get("kit", ""))):
        owner["kit"] = kit
    if face.get("roofed", False):
        kit = wall_kits.under_roof(kit)
        kit = face.get(STANDS, {}).get("places", {}).get(kit, kit)
    wall = str(owner.get("look", ""))
    if outside:
        for name in LOWERED:
            face.pop(name, None)
        kit = wall_kits.outside_kit(kit)
        wall = "" if kit else wall
    for name in (*WORN, WORN_FROM):
        if name in owner:
            face[name] = owner[name]
        else:
            face.pop(name, None)
    face.pop("fallback", None)
    if owner.get("fallback", False):
        face["fallback"] = True
    face["kit"], face["look"] = kit, wall
    face["plain"] = not kit and not wall and tuple(face.get("tint", look.WHITE)) == tuple(look.WHITE)


def one_wall(record, a, b):
    street_kit = ""
    a_id, b_id = str(record.get("a", "")), str(record.get("b", ""))
    pair_a = paired_kit(a) if a else None
    pair_b = paired_kit(b) if b else None
    if pair_a or pair_b:
        side, by = pair_one_wall(record, a_id, a, b_id, b, pair_a, pair_b)
    elif a and b:
        side, by = owner_of(a_id, a, b_id, b)
        owner, face = (a, b) if side == "a" else (b, a)
        stands = face.get(STANDS, {})
        uncut = stands.get("uncut") and owner.get("family") == "worked"
        if by != "group" and stands.get("walled") and (stands.get("says") or stands.get("rock") or uncut):
            face["inner"] = True
        else:
            kit = str(owner.get("kit", ""))
            if by == "hand" and owner.get(STANDS, {}).get("walled") and not (stands.get("walled") or stands.get("rock")) and wall_kits.outside_kit(kit) != kit:
                street_kit = wall_kits.outside_kit(kit)
            read_owner(face, owner, by == "building" or bool(street_kit))
            face["of"] = a_id if side == "a" else b_id
    else:
        side, by = ("a" if a else "b"), "alone"
        lone = a or b
        if lone.get("roofed"):
            lone["kit"] = streets_kit(lone, lone, str(lone.get("kit", "")))
        across = (a or b).get(STANDS, {}).get("across")
        if across:
            (a or b)["across"] = across
    for face, other, house in ((a, b, b_id), (b, a, a_id)):
        if other and other.get("roofed") and face and not face.get("roofed") and not face.get("of") and not face.get(STANDS, {}).get("house"):
            face["fronts"] = house
    for face in (a, b):
        face.pop(STANDS, None)
    record["owned_by"] = {"room": a_id if side == "a" else b_id, "by": by}
    return street_kit


def renew(step, face, rid):
    if not face:
        return
    rewear(step, face, rid)
    if face.get("family", "") == "natural" and not face.get("kit") and not face.get("look") and not wall_kits.kept_as_main(
            step.catalogue.field(str(face.get("of") or rid), "area", "")):
        face["rock_kit"] = natural_kit(step, str(face.get("of") or rid))


def natural_kit(step, rid):
    words = "%s %s" % (step.catalogue.name(rid), step.catalogue.field(rid, "description", ""))
    return wall_kits.natural_face(look.kit_culture(step.catalogue, step.overlay, step.people, step.sky, rid), words)


def rewear(step, face, rid):
    owner = str(face.get("of") or rid)
    source = str(face.pop(WORN_FROM, "") or owner)
    kit, wall, razed = room_wear.renewal(step, owner, source, str(face.get("family", "")), str(face.get("kit", "")), str(face.get("look", "")),
                                         str(face.get("culture", "")))
    if (kit, wall) == (face.get("kit"), face.get("look")):
        return
    set_finish(face, kit, wall)
    if razed:
        face["ruin_kit"] = razed


def of(step, rid, side, narrowed=False, walled_arch=False):
    mine = stated(step, rid, side, narrowed, walled_arch)
    if not mine:
        return {}
    for other in step.layout.beside(rid, side):
        theirs = stated(step, other, (side + 2) % 4, narrowed, walled_arch) if other in step.catalogue.rooms else {}
        if theirs:
            one_wall({"a": rid, "b": other}, mine, theirs)
            break
    mine.pop(STANDS, None)
    renew(step, mine, rid)
    return mine


def face_pack(face):
    if not face:
        return ""
    if face.get("family", "") == "natural" or wall_kits.base(str(face.get("kit", ""))) == "natural":
        return str(wall_kits.packs()["natural"])
    if face.get("walls", "") == "dungeon":
        return str(wall_kits.packs()["worked"])
    return ""


def mouth_piece(family):
    return "gate_rock" if wall_packs.has(family, "gate_rock") else "gate"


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


def owner_first(record):
    faces = [record.get("kit_a", {}), record.get("kit_b", {})]
    owned = record.get("owned_by") or {}
    return faces[::-1] if owned.get("room") and owned["room"] == str(record.get("b", "")) else faces


def clear_gate(record, faces, kit, piece):
    if piece not in WIDENED or not wall_kits.has_piece(kit, "gate_hewn"):
        return piece
    open_way = record.get("kind", "") in WAY_KINDS and not record.get("door")
    return "gate_hewn" if any(face.get("hewn", False) for face in faces) or (open_way and wall_kits.part("wide_open_ways")) else piece


def wanted_pieces(record, piece):
    if piece == "gate_rock":
        return (piece, "gate")
    form = str(record.get("arch", {}).get("form", "")) if piece == "gate_open" and isinstance(record.get("arch"), dict) else ""
    return ("gate_" + form, piece) if form else (piece,)


def way_piece(record, family, piece):
    both = owner_first(record)
    faces = both[:1] if record.get("owned_by") else both
    looked = piece == "gate" and look_says(both)
    kits = [str(record.get("side_kit", ""))] + [str(face.get("kit", "")) for face in faces]
    if looked:
        kits = [str(face.get("kit", "")) for face in faces if not face.get("fallback", False)]
    for wanted in wanted_pieces(record, piece):
        for kit in kits:
            if kit and (wall_kits.base(kit) == family or wall_kits.row(kit).get("stone") == "hewn") and wall_kits.has_piece(kit, wanted):
                stands = clear_gate(record, faces, kit, wanted)
                return {"file": model_file(wall_kits.path_of(kit, stands)), "kit": kit, "own": True, "piece": stands}
    if piece == "gate_open":
        return no_piece(piece)
    if piece == "gate":
        for face in by_cause(both if looked else faces):
            if str(face.get("look", "")) and family != face.get("across"):
                return {"file": "look/%s/%s" % (face["look"], piece), "kit": "", "own": False, "piece": piece}
    if family != "natural" and not any(face_pack(face) for face in faces):
        return no_piece(piece)
    return {"file": wall_kits.natural_way(piece, "cave" if family == "natural" else "hewn"), "kit": "", "own": False, "piece": piece}


CLIENT_ARCHES = ("ruin", "timber", "growth")


def prop_stands(record):
    prop = record.get("doorway_prop", {})
    return isinstance(prop, dict) and bool(prop) and not prop.get("dropped", False)


def client_arch(record):
    arch = record.get("arch", {})
    prop = record.get("doorway_prop", {})
    if isinstance(arch, dict) and (str(arch.get("kind", "")) in CLIENT_ARCHES or bool(arch.get("bars", False))):
        return True
    return isinstance(prop, dict) and str(prop.get("kind", "")) == "portcullis" and not prop.get("dropped", False)


def arch_way(record):
    return record.get("kind", "") in WAY_KINDS and record.get("passage", "") != "water" and (prop_stands(record) or bool(record.get("arch")))


def walled_door(door):
    made = str(door.get("family", ""))
    if not made and str(door.get("look", "")) in LOOK_DOORS:
        made = str(door["look"])
    return made in WALL_DOORS or (made == "rock" and doors.door_wall(str(door.get("named", "")))) \
        or p.seamless_door({"door_flags": door.get("flags", [])})


def walked(record):
    portal = record.get("portal") or {}
    door = record.get("door") or {}
    return portal.get("piece") == "path" and portal.get("by") == "hand" and not any(door.get(key) for key in ("named", "hidden", "secret"))


def piece_in(record, family, door, mouth, arch, open_arch):
    if walked(record) or (not door and client_arch(record)):
        return ""
    if mouth:
        return mouth_piece(family)
    if door and not walled_door(door):
        return "gate"
    if open_arch["own"]:
        return "gate_open" if str(record.get("arch", {}).get("kind", "")) == "elven_open" or prop_stands(record) else ""
    if not door and arch["file"]:
        kind = str(record.get("kind", ""))
        stone = any(str(record.get(closure, {}).get("kind", "")) == "stone" for closure in CLOSURES)
        if (arch["own"] and kind in WAY_KINDS) or (kind == "open" and stone) or (prop_stands(record) and kind in WAY_KINDS):
            return "gate"
    return ""


def family_of(record):
    faces = owner_first(record)
    family = str(faces[0].get("family", "")) if record.get("owned_by") and faces[0] else ""
    for cause in FAMILY_CAUSES:
        for face in faces:
            if not family and face and str(face.get("cause", "")) == cause:
                family = str(face["family"])
    return family


def worn_file(record, stands):
    if stands["own"]:
        varied = wall_kits.variant(stands["kit"], stands["piece"], str(record.get("key", "")))
        if varied and varied != wall_kits.PLAIN:
            return model_file(wall_kits.kit_path(varied))
    return stands["file"]


def width_of(way):
    return float((way.get("opening") or {}).get("width", 0.0))


def tower_leaf():
    return doorway_openings.leaves()[model_file(wall_kits.leaf_path(wall_kits.leaf_from({"leaf": gate_tower.LEAF})))]


def of_rock(file):
    return file in wall_kits.natural_gates()


def built_face(face):
    return bool(face) and face.get("family", "") != "natural" and wall_kits.built(str(face.get("kit", "")))


def wall_gates(record, wall):
    stands = way_piece({**record, "kit_a": wall, "kit_b": {}, "owned_by": None, "side_kit": ""}, str(wall.get("family", "")), "gate")
    wide = []
    if stands["own"] and wall_kits.has_piece(stands["kit"], "gate_hewn"):
        wide = [{**stands, "piece": "gate_hewn", "file": model_file(wall_kits.path_of(stands["kit"], "gate_hewn"))}]
    return [made for made in [stands, *wide] if made["file"] and not of_rock(made["file"])]


def from_its_wall(record, way):
    faces = {"a": record.get("kit_a") or {}, "b": record.get("kit_b") or {}}
    wall = faces[wall_kits.standing_face(faces)]
    if not built_face(wall) and not record.get("moria"):
        wall = next((face for face in faces.values() if face.get("inner") and face.get("kit") and built_face(face)), wall)
    if not of_rock(way.get("file", "")) or not built_face(wall):
        return way
    for stands in wall_gates(record, wall):
        file = worn_file(record, stands)
        opening = doorway_openings.of(file)
        if opening and opening["width"] >= width_of(way):
            return {**way, "piece": "gate", "file": file, "family": str(wall.get("family", "")), "kit": stands["kit"], "arch": file,
                    "of": stands["piece"], "opening": opening, "drawn": doorway_openings.drawn_file(file)}
    return way


def half_ways(record, way):
    faces = {"a": record.get("kit_a") or {}, "b": record.get("kit_b") or {}}
    standing = wall_kits.standing_face(faces)
    order = (standing, "b" if standing == "a" else "a")
    return {face: from_its_wall({**record, "kit_a": faces[face], "kit_b": {}}, way) for face in order if faces[face]}


def doorway(record):
    return doorways(record)["doorway"]


def doorways(record):
    if record.get("holds"):
        leaf = tower_leaf()
        return {"doorway": {"piece": gate_tower.KIND, "holds": record["holds"], "file": "", "family": family_of(record), "kit": "", "arch": "", "of": "", "drawn": "",
                            "opening": {"width": 2.0 * leaf["width"], "height": leaf["height"], "depth": leaf["depth"], "shape": leaf["shape"]}}}
    ways = [doorway_in(record, family) for family in [family_of(record)] + [face["across"] for face in owner_first(record) if face.get("across")]]
    way = max(ways, key=width_of)
    if not record.get("laid_apart"):
        return {"doorway": from_its_wall(record, way)}
    halves = half_ways(record, way)
    narrowest = min(halves.values(), key=width_of, default=way)
    return {"doorway": narrowest, **{"doorway_" + face: own for face, own in halves.items() if own != narrowest}}


def doorway_in(record, family):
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
    file = worn_file(record, stands)
    opening = doorway_openings.of(file)
    if walk_opening.natural(record) and opening and opening["width"] < walk_opening.CLEAR_WAY:
        if record.get("arch") or prop_stands(record) or piece not in ("gate", "gate_rock"):
            walk_opening.require_width(record, opening["width"])
        return {"piece": "", "file": "", "family": family, "kit": stands["kit"], "arch": ""}
    return {"piece": named, "file": file, "family": family, "kit": stands["kit"], "arch": arch["file"], "of": stands["piece"],
            "opening": opening, "drawn": doorway_openings.drawn_file(file)}


def blind(record):
    if record["kind"] != "closed" or not prop_stands(record):
        return {}
    family = family_of(record)
    stands = way_piece(record, family, "gate")
    if not stands["file"]:
        return {}
    file = worn_file(record, stands)
    return {"piece": "gate", "file": file, "family": family, "kit": stands["kit"], "of": stands["piece"],
            "opening": doorway_openings.of(file), "drawn": doorway_openings.drawn_file(file)}


def void_way(record):
    return record.get("kind", "") == "void" and not str(record.get("b", "")) and bool(record.get("exit_a", False))


def filled_with_art(step, rid, side):
    walls = keyed_table.load(os.path.join(step.project, keyed_table.WALL_ART))["walls"]
    solid = wall_kits.part("solid_for_art")
    return any(art.get("picture") and art.get("medium") != "framed_painting" and art.get("cover") in solid and not {"all", side}.isdisjoint(art.get("sides", ()))
               for art in keyed_table.value(walls, step.catalogue.keys[rid], "pieces", default=()))


def way_between_sides(step, rid, side, beside):
    def leads(room, direction, to=""):
        entry = step.catalogue.exits_of(room).get(direction, {})
        return p.visible_exit(entry) and bool(entry.get("outgoing")) and (not to or to in entry.get("outgoing", ()))

    return leads(rid, SIDES[side]) or any(other in step.catalogue.rooms and leads(other, SIDES[(side + 2) % 4], rid) for other in beside)


def takes_a_window(step, rid, side):
    beside = step.layout.beside(rid, side)
    if way_between_sides(step, rid, side, beside):
        return False
    face = of(step, rid, side)
    if not face.get("roofed") or any(other in step.catalogue.rooms and stated(step, other, (side + 2) % 4).get("roofed") for other in beside):
        return False
    return bool(wall_kits.window_file(wall_kits.face_kit(str(face["kit"]), False))) and not filled_with_art(step, rid, SIDES[side])


def window_stated(step, record, face, other, rid, side):
    if rid not in step.catalogue.rooms or not face.get("roofed") or other.get("roofed") or record.get("exit_a") or record.get("exit_b"):
        return False
    said = words.windows_said(step.catalogue.field(rid, "description", ""))
    if not said or not wall_kits.window_file(face["face_kit"]):
        return False
    if said & {"one", "many", "each"}:
        return side in words.windows_chosen(said, [name for i, name in enumerate(SIDES[:4]) if takes_a_window(step, rid, i)])
    return side in said


def wear(step, record, narrowing):
    c = step.catalogue
    a_id, b_id = str(record.get("a", "")), str(record.get("b", ""))
    if outdoors(step, a_id):
        record["outdoors_a"] = True
    if a_id in c.rooms and b_id in c.rooms and step.layout.eased(a_id, b_id) and record["kind"] in WAY_KINDS:
        record["eased"] = True
    walled_arch = arch_way(record)
    named = kit_ways.kit_of(record)
    for face in ("a", "b"):
        direction = str(record.get("dir_" + face, ""))
        said = stated(step, str(record.get(face, "")), SIDES.index(direction) if direction in SIDES else -1, narrowing, walled_arch)
        if said:
            record["kit_" + face] = dict(said, kit=named) if named else said
    a, b = record.get("kit_a", {}), record.get("kit_b", {})
    if not a and not b:
        return False
    street_kit = one_wall(record, a, b)
    renew(step, a, a_id)
    renew(step, b, b_id)
    for face, other in ((a, b), (b, a)):
        if face:
            kit = str(face["kit"])
            paired = wall_kits.inside_kit(kit) or wall_kits.is_inside(kit)
            face["face_kit"] = kit if paired else wall_kits.face_kit(kit, bool(other.get("roofed", False)))
            face["pack"] = face_pack(face)
    for face, rid, side in ((a, a_id, str(record.get("dir_a", ""))), (b, b_id, str(record.get("dir_b", "")))):
        if not face:
            continue
        glazed = window_stated(step, record, face, b if face is a else a, rid, side)
        if (glazed or wall_kits.windowed(face["face_kit"])) and filled_with_art(step, rid, side):
            face["art"] = True
        elif glazed:
            face["glazed"] = True
    if not b_id and a and (a["kit"] or a["roofed"]) and "outside_kit" not in record:
        kit = str(a["kit"])
        behind = kit_behind(step, a_id, str(record.get("dir_a", ""))) if wall_kits.outside_kit(kit) != kit else ""
        record["outside_kit"] = behind or wall_kits.outside_kit(kit)
        record["outside_bare"] = wall_kits.bare_outside(kit)
    owner, other = owner_first(record)
    outside = str(record.get("outside_kit", "")) if wall_kits.inside_kit(str(record.get("outside_kit", ""))) else ""
    standing = street_kit or outside or pair_standing(a, b)
    if standing:
        record["side_kit"] = standing
    else:
        kit = str(owner.get("kit", ""))
        record["side_kit"] = kit if (wall_kits.inside_kit(kit) or wall_kits.is_inside(kit)) else wall_kits.face_kit(kit, bool(other.get("roofed", False)))
    return True


def kit_behind(step, rid, direction):
    """The kit of the roofed room behind side `direction` of room `rid` on a wall whose record names one room alone (a way bent elsewhere, a room
    of another record): its back is that room's wall, never the street's face of the kit (MAPEDIT.1836). "" where the wall stands outdoors."""
    if direction not in SIDES:
        return ""
    side = SIDES.index(direction)
    for other in step.layout.beside(rid, side):
        there = stated(step, other, (side + 2) % 4)
        if there.get("roofed") and there.get("kit"):
            there["kit"] = streets_kit(there, there, str(there["kit"]))
            renew(step, there, other)
            return str(there["kit"])
    return ""


def stated_kit(step, record):
    """The kit a hand line gives the doorway of this way (`doorway_kits` {side: kit} of either room, MAPEDIT.712), whoever owns the wall; "" without one."""
    for face in ("a", "b"):
        rid, direction = str(record.get(face, "")), str(record.get("dir_" + face, ""))
        kit = str((step.resolve(rid).get("doorway_kits") or {}).get(direction, "")) if rid in step.catalogue.rooms else ""
        if kit:
            if not wall_kits.has_piece(kit, "gate"):
                raise ValueError("doorway_kits: %s %s states %s, a kit with no gate" % (rid, direction, kit))
            return kit
    return ""


def in_stated_kit(kit):
    file = model_file(wall_kits.path_of(kit, "gate"))
    return {"piece": "gate", "file": file, "family": wall_kits.base(kit), "kit": kit, "arch": file, "of": "gate",
            "opening": doorway_openings.of(file), "drawn": doorway_openings.drawn_file(file)}


def laid_apart(step, record):
    from bake.edges import frames
    rooms = [rid for rid in (str(record.get(face, "")) for face in ("a", "b")) if rid in step.catalogue.rooms]
    if len(rooms) < 2:
        return False
    layout = step.layout
    rows = {rid: [*frames.laid_rect(*geometry.piece_rect(layout, rid)), layout.storey_of(rid)] for rid in rooms}
    return split_way.apart(record, {rid: layout.frame_of(rid) for rid in rooms}, rows, {})


def lined_in_moria(step, record):
    if not any((record.get("kit_" + face) or {}).get("inner") for face in ("a", "b")):
        return False
    rooms = (str(record.get(face, "")) for face in ("a", "b"))
    return any(step.overlay.region_of(step.catalogue, rid) == "moria" for rid in rooms if rid in step.catalogue.rooms)


def stand(record, narrowing, holds="", stated="", apart=False, moria=False):
    if record["kind"] not in ("closed", "void"):
        record.update({"doorway": in_stated_kit(stated)} if stated else doorways({**record, "narrows": narrowing, "holds": holds, "laid_apart": apart, "moria": moria}))
    elif void_way(record):
        record["doorway"] = doorway({**record, "kind": "opening", "narrows": narrowing, "moria": moria})
    blind_arch = blind(record)
    if blind_arch:
        record["blind"] = blind_arch


def without_piece(way, opening):
    return {**way, "piece": "", "file": "", "arch": "", "drawn": "", "kit": "", "of": "", "opening": opening}


def framed(record):
    if record.get("kind", "") not in WAY_KINDS:
        return
    opening = outer_crowns.opening_of(str((record.get("portal") or {}).get("space", "")))
    if not opening:
        return
    old = record.get("doorway")
    if isinstance(old, dict):
        record["doorway"] = without_piece(old, opening)


def annotate(step, record):
    if record.get("kind", "") not in WALLED_KINDS:
        return
    narrowing = narrows(step, record)
    if wear(step, record, narrowing):
        stand(record, narrowing, gate_tower.holder(record, step.catalogue.keys), stated_kit(step, record), laid_apart(step, record), lined_in_moria(step, record))
    framed(record)
