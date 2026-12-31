from __future__ import annotations

import json
import math
import os
import posixpath
import re

from bake.room_rules.model_pool import godot_hash
from bake.room_rules.room_facts import reads
from bake.shared import code_ran
from bake.shared.common import PROJECT

TABLE = "data/props/wall_kits.json"
ROOT = "res://assets/%s.glb"
FOLDER = "wallkits/"
PLAIN = "wall"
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


def made_of(kit):
    return tuple(row(kit).get("made_of", ()))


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


def window_file(kit):
    own = row(kit)
    details = [own.get("glazed"), own.get("files", {}).get("wall_detail"), *own.get("variants", {}).get("wall_detail", [])]
    return next((file for file in details if file and file in windows()), "")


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


def keeps_to_room(kit):
    return bool(row(kit).get("keeps_to_room", False))


def tint_of(kit):
    return tuple(row(kit).get("tint", (1.0, 1.0, 1.0)))


def rough(kit):
    return bool(row(kit).get("rough", False))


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


def outer_kit(kit):
    if not kit:
        return ""
    held = kits()
    for name in held:
        reads.touch(kit_token(name))
    return next((name for name, entry in held.items() if str(entry.get("inside", "")) == kit), "")


def listed_window(files, variants, piece, windows):
    names = [files.get(piece)] + list(variants.get(piece) or [])
    return [bool(name and name in windows) for name in names]


def pair_mismatch(kit):
    partner = inside_kit(kit)
    outer = kit
    if not partner:
        outer = outer_kit(kit)
        if not outer:
            return ""
        partner = kit
    held = kits()
    if partner not in held:
        return "wall kit %s names an inside %s that is not a kit" % (outer, partner)
    first, second = row(outer), row(partner)
    files_a, files_b = first.get("files") or {}, second.get("files") or {}
    variants_a, variants_b = first.get("variants") or {}, second.get("variants") or {}
    problems = []
    if set(files_a) != set(files_b):
        problems.append("pieces")
    if bool(files_a.get("wall_half")) != bool(files_b.get("wall_half")):
        problems.append("halves")
    if set(variants_a) != set(variants_b) or any(len(variants_a.get(piece) or []) != len(variants_b.get(piece) or [])
                                                for piece in set(variants_a) | set(variants_b)):
        problems.append("variants")
    windows = part("windows")
    if any(listed_window(files_a, variants_a, piece, windows) != listed_window(files_b, variants_b, piece, windows)
           for piece in set(files_a) | set(files_b) | set(variants_a) | set(variants_b)):
        problems.append("windows")
    varied = float(table().get("varied_share", 1.0))
    if abs(float(first.get("detail_share", varied)) - float(second.get("detail_share", varied))) > 1e-9:
        problems.append("shares")
    if not problems:
        return ""
    return "wall kit %s and its inside %s do not list the same %s" % (outer, partner, ", ".join(dict.fromkeys(problems)))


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


def standing_face(faces):
    paired = paired_face(faces)
    if paired:
        return paired
    causes = [(key, (faces.get(key) or {}).get("cause")) for key in ("a", "b")]
    return next((key for cause in ("cave", "building") for key, held in causes if held == cause), "a" if faces.get("a") else "b")


def under_roof(kit):
    return str(part("roofed").get(kit, kit))


def ruling(rules, kit, look, materials, people, said):
    name = str(said.get("name", "")).lower()
    words = name + " " + str(said.get("description", "")).lower().replace("\n", " ")
    held = {"from": kit, "look": look, "people": people, "area": str(said.get("area", "")), "town": str(said.get("town", "")), "walls": str(materials.get("walls", "")), "state": str(materials.get("state", ""))}
    how = materials.get("how")
    borrowed = isinstance(how, dict) and how.get("walls") == "building"
    for rule in rules:
        skipped = {"walls"} if borrowed and "words" in rule else set()
        if any(value not in rule[key] for key, value in held.items() if key in rule and key not in skipped):
            continue
        if ("name" in rule and not re.search(rule["name"], name)) or ("words" in rule and not re.search(rule["words"], words)):
            continue
        return str(rule["kit"])
    return ""


def natural_face(people, words):
    held = part("retired")["natural_face"]
    kits_of = held["people"].get(people) or held
    worked_words = held.get("worked_words")
    worked = not re.search(held["rough_words"], words, re.IGNORECASE) and (
        worked_words is None or kits_of.get("unsaid") == "worked" or bool(re.search(worked_words, words, re.IGNORECASE)))
    return str(kits_of["worked" if worked else "rough"])


def dwarven_room_rock(kit, name, description):
    reads.touch(part_token("dwarven_default"))
    if kit not in table().get("dwarven_default", {}).values():
        return ""
    held = part("retired")
    words = "%s | %s" % (name, description)
    if (re.search(held.get("dwarven_room_rough_words", r"(?!)"), words, re.IGNORECASE)
            or re.search(held["natural_face"]["rough_words"], name, re.IGNORECASE)):
        return natural_face("dwarven", "cave")
    if re.search(held.get("dwarven_room_hewn_words", r"(?!)"), words, re.IGNORECASE):
        return natural_face("dwarven", "")
    return ""


def kept_as_main(area):
    """True where retired.kept_as_main is on for `area`: its rooms keep the walls they had before the old kits were retired."""
    reads.touch(part_token("retired"))
    held = table().get("retired", {}).get("kept_as_main", {})
    return bool(held.get("on")) and str(area) in held["areas"]


def built(kit):
    return base(kit) != "natural" or row(kit).get("stone") == "hewn"


def natural_way(piece, words):
    files = row(natural_face("", words))["files"]
    return kit_file(files.get(piece) or files["gate"])


def natural_gates():
    held = table().get("retired", {}).get("natural_face")
    found = set()
    for kits_of in (held, *held["people"].values()) if held else ():
        for kit in (kits_of["worked"], kits_of["rough"]):
            files = row(str(kit))["files"]
            found |= {kit_file(files[piece]) for piece in ("gate", "gate_rock") if piece in files}
    return found


def course_kits():
    held = table().get("retired")
    if not held:
        return set()
    found = {str(kit) for choices in (*held["kits"].values(), *held["looks"].values()) for kit in choices.values()}
    found |= {str(rule["kit"]) for rule in held["rules"]}
    found |= {str(kit) for kit in table().get("dwarven_default", {}).values()}
    for kits_of in (held["natural_face"], *held["natural_face"]["people"].values()):
        found |= {str(kits_of["worked"]), str(kits_of["rough"])}
    reads.touch(part_token("retired"))
    reads.touch(part_token("dwarven_default"))
    return {kit for kit in found if built(kit)}


def stand_in_walls():
    found = {}
    for family, words in (("worked", "hewn"), ("natural", "cave")) if table().get("retired", {}).get("natural_face") else ():
        files = row(natural_face("", words))["files"]
        found.update({kit_file(files[piece]): family for piece in ("wall", "wall_half", "wall_detail", "corner", "spur") if piece in files})
    return found


def dwarven_wall(family, new, said):
    fitted = bool(said.get("fitted"))
    held = part("retired")
    said = said.get("own") or said
    words = "%s | %s" % (said.get("name", ""), said.get("description", ""))
    if family == "natural":
        return natural_face("dwarven", words)
    if fitted:
        return new
    if re.search(held["dwarven_masonry_words"], words, re.IGNORECASE):
        return new
    if re.search(held["natural_face"]["rough_words"], str(said.get("name", "")), re.IGNORECASE):
        return natural_face("dwarven", words)
    if str(said.get("area", "")) in held["dwarven_hewn_areas"] or re.search(held["dwarven_hewn_words"], words, re.IGNORECASE):
        return natural_face("dwarven", "")
    return new


def place_words():
    reads.touch(part_token("retired"))
    return [rule["words"] for rule in table()["retired"]["rules"] if rule.get("place")]


def renewed(family, kit, look, materials, people, said=None):
    reads.touch(part_token("retired"))
    reads.touch(part_token("dwarven_default"))
    held, dwarven = table()["retired"], table().get("dwarven_default", {})
    stated = materials if isinstance(materials, dict) else {}
    if kit in dwarven and str((said or {}).get("area", "")) not in held["dwarven_held_areas"]:
        return dwarven_wall(family, str(dwarven[kit]), said or {}), look, ""
    if people in held["kept_people"]:
        return kit, look, ""
    worked = family in held["families"]
    if not worked and not look and kit in held["natural"]:
        return str(held["natural"][kit]), look, ""
    choices = held["kits"].get(kit)
    looks = held["looks"].get(look) if worked else None
    state = str(stated.get("state", ""))
    if not choices and (kit or not looks):
        finish = ruling(held["rules"], kit, look, stated, people, said or {}) if kit and state != "ruined" else ""
        return finish or kit, "" if looks else look, ""
    ruled = "" if state == "ruined" else ruling(held["rules"], kit, look, stated, people, said or {})
    if choices:
        keys = [state if state == "ruined" else "", str(stated.get("walls", "")), look, "aged" if state in held["aged"] else ""]
        new = ruled or next((choices[key] for key in keys if key and key in choices), choices[""])
        return new, "", str(choices.get("desolated", ""))
    return ruled or str(looks.get(people, looks[""])), "", ""


def aged(state):
    return state in part("retired")["aged"]


def state_form(kit, state):
    if not kit or (state != "ruined" and not aged(state)):
        return kit
    reads.touch(part_token("forms"))
    row = part("forms").get(kit)
    return str(row.get(state, row["worn"])) if row else kit


def place_row(spaces):
    places = part("places")
    return next((places[space] for space in spaces if space in places), {})


def stands_for(row):
    return part("stand_ins")[row]["kits"] if isinstance(row, str) else row


def placed_kits(spaces):
    return stands_for(place_row(spaces))


def return_row(spaces):
    """How a place closes a street's side beside its way where no room's own kit does ({} where it says nothing): `kit`, and `low`, the height
    of its parapet by side key where the place stays open to the eye (a park's, a quay's), and `open`, the keys of the ways nothing stands
    beside (a pier's end where a ship lies)."""
    returns = part("returns")
    return next((returns[space] for space in spaces if space in returns), {})


def placed_open(spaces):
    row = place_row(spaces)
    return isinstance(row, str) and bool(part("stand_ins")[row].get("open", False))


def street_row(spaces):
    streets = part("streets")
    return next((streets[space] for space in spaces if space in streets), {})


def street_kits(spaces, street):
    return {people: kits[street] for people, kits in street_row(spaces).get("kits", {}).items() if street in kits}


def all_street_kits(spaces):
    return frozenset(kit for kits in street_row(spaces).get("kits", {}).values() for kit in kits.values())


def town_stone_beyond(spaces, frame, kit):
    row = street_row(spaces)
    return not street_row([frame]) and (outer_kit(kit) or kit) in {placed for kits in row.get("kits", {}).values() for placed in kits.values()}


def street_houses(spaces):
    return frozenset(str(room) for room in street_row(spaces).get("houses", ()))


def people_kit(kit):
    outer = outer_kit(kit) or kit
    stands = [(people, placed) for row_of in part("places").values() for people, placed in stands_for(row_of).items()]
    stands += [(people, placed) for row_of in part("streets").values() for people, kits in row_of.get("kits", {}).items() for placed in kits.values()]
    return next((str(people) for people, placed in stands if placed == outer), outer)


def people_of(kit):
    return str(row(kit).get("people", "")) or people_kit(kit)


def placed_rail(placed, kit):
    """A selected local kit keeps its rail even when no further place substitution is needed."""
    if rail := row(kit).get("rail"):
        return str(rail)
    instead = placed.get(under_roof(kit), "")
    return str(row(instead).get("rail", "")) if instead else ""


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


def timber_leaf(kit):
    return bool(row(kit).get("own_leaf", {}).get("timber", False))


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


def plain_leaves():
    reads.touch(part_token("plain_leaves"))
    return table().get("plain_leaves", [])


def leaf_of(kit, name="", gate=""):
    held = row(kit)
    made_for = held.get("gate_leaves", {}).get(gate)
    if made_for:
        return leaf_from(made_for)
    said = name.lower()
    if said:
        for entry in held.get("named_leaves", []):
            if any(str(word) in said for word in entry.get("has", [])):
                return leaf_from(entry) or leaf_from(held.get("own_leaf"))
    return leaf_from(held.get("own_leaf"))


def hangs_leaf(kit):
    return leaf_of(kit) is not None or str(row(kit).get("leaf", "base")) != "none"
