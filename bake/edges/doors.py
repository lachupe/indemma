from __future__ import annotations

import json
import os

from bake.shared import exit_rule, vocab
from bake.shared.common import PROJECT
from bake.edges import hand_entrances
from bake.sockets import gem_layout
from bake.inputs import hand_layers, ring_course
from bake.room_rules import model_doors
from bake.room_rules.room_facts import presentation as p
from bake.room_rules.room_facts import reads, words
from bake.room_rules.room_facts.catalogue import OPPOSITE, SIDES
from bake.room_rules.room_facts.layout import WORLD
from bake.room_rules.room_facts.world import kind_of, side_of
from bake.room_rules.side_records import boundary, door_models as house_models, geometry
from bake.room_rules.side_records.city_way import fenced_inside, into_city
from bake.shared import code_ran

DOORWAY_KINDS = ("archway", "portcullis")
DOOR_MODELS = "data/door_models.json"
DOOR_READS = "data/door_reads.json"
FACE_DIRS = ("west", "north", "east", "south", "up", "down")
ARCH_WORDS = ("archways?", "arched (?:[a-z-]+ ){0,2}(?:opening|doorway|entrance|entry|passage|portal|gate|exit|way)s?", "gateways?",
              "(?:an?|the) (?:[a-z-]+,? ){0,2}arch")
RUIN_ARCH_WORDS = ("ruined", "ruins?", "broken", "crumbl\\w+", "collapsed", "fallen", "shattered", "tumbled")
WOOD_ARCH_WORDS = ("wooden", "wood", "timber", "timbered", "oaken", "log")
RUINED_STATES = ("ruined", "broken")
WOODEN_MATERIALS = ("timber", "living_wood")
GROWN_ACCENTS = ("hedge", "trees", "growth")
WAY_KINDS = ("open", "opening")


def any_of(listed):
    return words.compiled("\\b(?:" + "|".join(listed) + ")\\b")


def before(one, other):
    return int(one) < int(other)


def door_name(step, rid, direction):
    return p.door_name(step, rid, direction) if rid in step.catalogue.rooms and direction in OPPOSITE else ""


def material_door(name):
    return bool(name) and words.rx("map_presentation.MATERIAL_DOOR").search(name.lower()) is not None


def door_wall(name):
    return bool(name) and words.rx("map_presentation.WALL_DOOR").search(name.lower()) is not None


def says_made(name):
    return bool(boundary.door_family(name)) or material_door(name)


def door_named(called, names, stated):
    if stated or material_door(called):
        return called
    for name in names:
        if material_door(name):
            return name
    if says_made(called):
        return called
    for name in names:
        if says_made(name) and boundary.door_family(name) != "wall":
            return name
    return called


def cover_of(look, name):
    if look in ("growth", "rock") and words.rx("barrier_opening.CURTAIN_NAMES").search(name):
        return "curtain"
    return "rocks" if look == "rock" else ""


def concealed_exit(entry):
    return p.visible_exit(entry) and "DOOR" in entry.get("flags", ()) and "HIDDEN" in entry.get("door_flags", ()) \
        and exit_rule.unlisted(entry.get("flags", ()))


def hand_one_sided(patch, side):
    said = patch.get("one_sided_doors", {})
    return isinstance(said, dict) and SIDES[side] in said


def hand_face_secret(step, rid, side):
    if rid not in step.catalogue.rooms or side < 0 or side > 3:
        return 0
    if hand_one_sided(step.resolve(rid), side):
        return 1
    for other in step.layout.beside(rid, side):
        if other in step.catalogue.rooms and hand_one_sided(step.resolve(other), (side + 2) % 4):
            return -1
    return 0


def hand_opened(step, rid, side, other):
    direction = SIDES[side]
    layout = step.layout
    spaces = {str(found.get("space", "")) for found in layout.portals(rid) if str(found.get("dir", "")) == direction}
    spaces.update(layout.space_of(room) for room in (rid, other) if room in step.catalogue.rooms)
    return any([hand_entrances.stated_open(space, rid, direction) for space in sorted(spaces - {"", WORLD})])


def hand_open(step, rid, side):
    if rid not in step.catalogue.rooms or side < 0 or side > 3:
        return False
    other = p.far_end(step, rid, SIDES[side])
    if hand_opened(step, rid, side, other):
        return True
    return other in step.catalogue.rooms and other != rid and step.layout.frame_of(other) == step.layout.frame_of(rid) \
        and hand_opened(step, other, (side + 2) % 4, rid)


def walked_way(step, rid, side):
    if rid not in step.catalogue.rooms or side < 0 or side > 3:
        return False
    ends = [(rid, SIDES[side])]
    far = p.far_end(step, rid, SIDES[side])
    if far in step.catalogue.rooms:
        ends.append((far, SIDES[(side + 2) % 4]))
    entries = [step.catalogue.exits_of(room).get(direction, {}) for room, direction in ends]
    if any(entry.get("door_name") or "HIDDEN" in entry.get("door_flags", ()) for entry in entries):
        return False
    return any(way.get("dir") == direction and way.get("icon") == "path" and way.get("by") == "hand"
               for room, direction in ends for way in step.layout.portals(room))


def course_gate(step, rid, direction):
    layout = step.layout
    space = layout.frame_of(rid)
    if direction not in SIDES or space == WORLD or layout.storey_of(rid) != 0:
        return ""
    reads.touch(reads.room_token("space", space))
    town = (hand_layers.read("layout").get("spaces") or {}).get(space) or {}
    return ring_course.assembly_at(town.get("ring_course") or (), geometry.piece_rect(layout, rid), direction)


def gem_palisade(step, rid):
    space = step.layout.frame_of(rid)
    reads.touch(reads.room_token("space", space))
    return any(str(row.get("space", "")) == space and gem_layout.enclosure_of(row).get("kind") == "palisade" for row in hand_layers.gems())


def town_face(edge):
    shown = str((edge.get("portal") or {}).get("face", ""))
    if not into_city(edge) or shown not in ("a", "b"):
        return ""
    town = "b" if shown == "a" else "a"
    return town if edge.get(town) else ""


def town_gate(step, edge):
    town = town_face(edge)
    return town if town and course_gate(step, edge[town], edge["dir_" + town]) else ""


def on_course_gate(step, edge):
    return not edge.get("portal") and any(course_gate(step, str(edge[face]), edge.get("dir_" + face)) for face in ("a", "b") if edge.get(face))


def leafless(step, edge, face):
    rid, direction = edge.get(face), edge.get("dir_" + face)
    if not rid or direction not in SIDES:
        return False
    return hand_open(step, rid, SIDES.index(direction)) or town_face(edge) not in ("", face) or fenced_inside(edge) not in ("", face)


def hand_open_through(step, faces):
    return all(hand_open(step, rid, SIDES.index(direction)) for rid, direction in faces if rid and direction in SIDES)


def one_sided_face(step, rid, side):
    c = step.catalogue
    mine = c.exits_of(rid).get(SIDES[side], {})
    back = SIDES[(side + 2) % 4]
    hidden_mine = "DOOR" in mine.get("flags", ()) and "HIDDEN" in mine.get("door_flags", ())
    for other in step.layout.beside(rid, side):
        if other not in c.rooms:
            continue
        theirs = c.exits_of(other).get(back, {})
        hidden_theirs = "DOOR" in theirs.get("flags", ()) and "HIDDEN" in theirs.get("door_flags", ())
        if concealed_exit(mine) and other in mine.get("outgoing", ()) and p.visible_exit(theirs) and rid in theirs.get("outgoing", ()) \
                and not hidden_theirs:
            return 2
        if concealed_exit(theirs) and rid in theirs.get("outgoing", ()) and p.visible_exit(mine) and other in mine.get("outgoing", ()) \
                and not hidden_mine:
            return 1
    return {1: 2, -1: 1}.get(hand_face_secret(step, rid, side), 0)


def side_door_flags(step, rid, side):
    c = step.catalogue
    entries = [c.exits_of(rid).get(SIDES[side], {})]
    for other in step.layout.beside(rid, side):
        across = c.exits_of(other).get(SIDES[(side + 2) % 4], {})
        if rid in across.get("outgoing", ()):
            entries.append(across)
    flags = []
    for entry in entries:
        if p.visible_exit(entry) and "DOOR" in entry.get("flags", ()):
            flags.extend(flag for flag in entry.get("door_flags", ()) if flag not in flags)
    return flags


def door_entry(step, rid, side):
    c = step.catalogue
    if rid not in c.rooms or p.way_unknown(c, rid, SIDES[side]):
        return {}
    entry = c.exits_of(rid).get(SIDES[side], {})
    found = {}
    if p.visible_exit(entry) and ("DOOR" in entry.get("flags", ()) or boundary.is_door(step, rid, side)):
        found = p.named_door(step, rid, SIDES[side], entry)
    else:
        back = SIDES[(side + 2) % 4]
        for other in step.layout.beside(rid, side):
            across = c.exits_of(other).get(back, {})
            if p.visible_exit(across) and rid in across.get("outgoing", ()) and "DOOR" in across.get("flags", ()):
                found = dict(p.named_door(step, other, back, across), said_by=[other, back])
                break
    if not found:
        return {}
    return dict(found, flags_both=side_door_flags(step, rid, side), shown_face=one_sided_face(step, rid, side))


def stated_leaf(step, rid, side, entry):
    own = str((step.resolve(rid).get("door_leaves") or {}).get(SIDES[side], ""))
    if own:
        return own
    for other in entry.get("outgoing", ()):
        if other in step.catalogue.rooms:
            theirs = str((step.resolve(other).get("door_leaves") or {}).get(SIDES[(side + 2) % 4], ""))
            if theirs:
                return theirs
    return ""


def door_called(step, rid, side, entry):
    stated = stated_leaf(step, rid, side, entry)
    if stated:
        return stated
    own = str(entry.get("door_name", ""))
    c = step.catalogue
    if rid not in c.rooms:
        return own
    direction = SIDES[side]
    other = p.far_end(step, rid, direction)
    if not other:
        return own
    back = c.exits_of(other).get(OPPOSITE[direction], {})
    theirs = str(back.get("door_name", "")) if rid in back.get("outgoing", ()) else ""
    if not own or not theirs:
        return own + theirs
    return own if before(rid, other) else theirs


def growth_look(step, rid, side, name):
    look = {"style": "thicket", "tall": 1.0, "thorny": False, "origin": "land", "evidence": ""}
    lowered = name.lower()
    said = []
    if lowered:
        look["origin"] = "name"
        said.append('the door\'s name "%s"' % name)
    if words.rx("map_presentation.BRANCH_DOOR").search(lowered):
        look["style"] = "branches"
    if words.rx("map_presentation.GROWTH_THORN").search(lowered):
        look["thorny"] = True
    tall, thin = words.rx("map_presentation.GROWTH_TALL_SAID"), words.rx("map_presentation.GROWTH_THIN_SAID")
    thorny, stand = words.rx("map_presentation.GROWTH_THORN"), words.rx("map_presentation.GROWTH_STAND")
    for room in sorted([rid] + list(step.layout.beside(rid, side)), key=int):
        if room not in step.catalogue.rooms:
            continue
        for sentence in step.catalogue.field(room, "description", "").replace("\n", " ").split("."):
            if not sentence:
                continue
            heard = sentence.lower()
            if look["tall"] == 1.0 and tall.search(heard):
                look["tall"] = 1.3
                said.append('%s\'s words "%s"' % (room, sentence.strip()))
            elif look["tall"] == 1.0 and thin.search(heard):
                look["tall"] = 0.8
                said.append('%s\'s words "%s"' % (room, sentence.strip()))
            if not look["thorny"] and thorny.search(heard) and stand.search(heard):
                look["thorny"] = True
    if not lowered and said:
        look["origin"] = "words"
    look["evidence"] = "; ".join(said)
    return look


def prop_opening(step, rid, direction):
    if rid not in step.catalogue.rooms:
        return {}
    for name, entry in step.room_items(rid):
        if kind_of(name) in DOORWAY_KINDS and side_of(name) == direction:
            return dict(entry, prop=name, dropped=direction in step.layout.model_portal_dirs(rid))
    return {}


def way_prop(step, rid, side):
    c = step.catalogue
    if side < 0 or side > 3 or rid not in c.rooms:
        return {}
    direction = SIDES[side]
    found = prop_opening(step, rid, direction)
    if found:
        return found
    far = p.far_end(step, rid, direction)
    if not far or far == rid or far not in c.rooms:
        return {}
    return prop_opening(step, far, OPPOSITE[direction])


def way_reading(step, rid, side):
    said = arch_reading(step, rid, side)
    prop = way_prop(step, rid, side)
    if not prop:
        return said
    if not said:
        said = {"word": "arch", "ruin": str(prop.get("state", "")) in RUINED_STATES, "wood": str(prop.get("material", "")) in WOODEN_MATERIALS}
    else:
        said = dict(said)
    if boundary.portcullis_on(step, rid, side):
        said["bars"] = True
    return said


def standing_model(step, rid):
    return house_models.standing_model(step, rid) if step.layout.house(rid) else ""


def house_stands(step, rooms):
    stood = [rid for rid in rooms if step.layout.stands(rid)]
    if not stood:
        return False
    if p.is_smial(step, rooms):
        return True
    return any(standing_model(step, rid) for rid in stood)


def open_wide(step, rid, side, closure):
    if closure.get("door", False) or closure.get("mouth", False) or closure.get("named", False):
        return False
    for room in [rid] + step.layout.beside(rid, side):
        if room not in step.catalogue.rooms:
            continue
        if p.is_indoor(step, room) or step.sky.look_sky(room) != "open":
            return False
    return True


def face_of(edge, rid):
    return "a" if rid == edge["a"] else "b" if rid == edge["b"] else ""


def appearance_of(name):
    base = name.split("@", 1)[0]
    return base.split(":", 1)[1].split(":", 1)[0] if ":" in base else ""


def arch_reading(step, rid, side):
    c = step.catalogue
    if side < 0 or side > 3 or rid not in c.rooms:
        return {}
    arch_rx, ruin_rx, wood_rx = any_of(ARCH_WORDS), any_of(RUIN_ARCH_WORDS), any_of(WOOD_ARCH_WORDS)
    direction = SIDES[side]
    far = p.far_end(step, rid, direction)
    heard = [(rid, direction)] + ([(far, OPPOSITE[direction])] if far else [])
    away, distant = words.settings_rx("opening_away"), words.settings_rx("opening_far")
    for room, toward in heard:
        text = c.field(room, "description", "").replace("\n", " ").lower() if room in c.rooms else ""
        for found in arch_rx.finditer(text):
            if away.search(text[:found.start()]):
                continue
            begin, stop = boundary.clause_of(text, found.start(), found.end())
            clause = text[begin:stop]
            if distant.search(clause):
                continue
            named = boundary.clause_sides(text, found)
            if len(named) == 1 and named[0] == toward:
                return {"word": "gateway" if "gateway" in found.group(0) else "arch", "ruin": ruin_rx.search(clause) is not None,
                        "wood": wood_rx.search(clause) is not None}
    return {}


def arch_word(step, rid, side):
    return str(arch_reading(step, rid, side).get("word", ""))


def arch_named(step, edge, doorway):
    arch = arch_word(step, edge["a"], SIDES.index(edge["dir_a"]))
    if not arch and edge["b"]:
        arch = arch_word(step, edge["b"], SIDES.index(edge["dir_b"]))
    if not arch and doorway and not edge["portal"] and not edge["doorway_prop"].get("dropped", False):
        arch = "arch"
    return arch


def door_faces(step, rid, side, name):
    family = boundary.door_family(name)
    if family not in ("furniture", "cloth"):
        return 3
    found = words.rx("map_presentation.FURNITURE_DOOR" if family == "furniture" else "map_presentation.CLOTH_DOOR").search(name.lower())
    word = found.group(0)[:5] if found else ""
    if len(word) < 3:
        return 3
    c = step.catalogue
    near = word in p.text(step, rid).lower()
    far = any(c.drawn(other) and word in p.text(step, other).lower() for other in step.layout.beside(rid, side))
    if near == far:
        return 3
    return 1 if near else 2


def log_big(step, rid, beside):
    fallen, large = words.rx("map_presentation.LOG_WAY_WORDS"), words.rx("room_doors.LOG_BIG_WORDS")
    c = step.catalogue
    for room in [rid] + list(beside):
        if room not in c.rooms:
            continue
        for sentence in c.field(room, "description", "").replace("\n", " ").split("."):
            if sentence and fallen.search(sentence.lower()) and large.search(sentence):
                return True
    return False


def seen_gate(patch, side):
    kinds = patch.get("side_kinds", {})
    entry = kinds.get(SIDES[side]) if isinstance(kinds, dict) else None
    return isinstance(entry, dict) and bool(entry.get("gate", False)) and bool(entry.get("seen", False))


@code_ran.memo()
def door_model_table(project=PROJECT):
    with open(os.path.join(project, DOOR_MODELS), encoding="utf-8") as handle:
        return json.load(handle)


def door_models(project=PROJECT):
    return door_model_table(project).get("doors", {})


def carved_model(stuff, culture):
    entry = door_model_table().get("carved", {}).get(stuff, {})
    return str(entry.get("model", "")) if culture in entry.get("cultures", [culture]) else ""


def door_model(name):
    entry = door_models().get(name.lower(), {}) if name else {}
    return str(entry.get("model", "")) if isinstance(entry, dict) else ""


@code_ran.memo()
def door_reads(project=PROJECT):
    path = os.path.join(project, DOOR_READS)
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("rooms", {})


def door_read(step, rid, direction):
    c = step.catalogue
    if rid not in c.rooms:
        return {}
    key = c.keys[rid]
    if c.room_of_key(key) != rid:
        return {}
    cells = door_reads().get(key, {}).get(direction)
    if not isinstance(cells, list) or not cells:
        return {}
    return {"kind": str(cells[0]), "look": str(cells[1]) if len(cells) > 1 else "", "material": str(cells[2]) if len(cells) > 2 else "",
            "said": str(cells[3]) if len(cells) > 3 else ""}


def mume_door(step, edge):
    for face in ("a", "b"):
        room = edge.get(face, "")
        direction = edge.get("flight_" + face) or edge.get("dir_" + face, "")
        if room in step.catalogue.rooms and direction and "DOOR" in step.catalogue.exits_of(room).get(direction, {}).get("flags", ()):
            return True
    return False


def closed(closure):
    return bool(closure) and str(closure.get("kind", "none")) != "none"


class Doors:
    def __init__(self, step, records):
        self.step, self.records = step, records
        self.held = {}

    def entry_between(self, rid, side, other):
        entry = door_entry(self.step, rid, side)
        leads = entry.get("outgoing", ())
        if other in leads or rid in leads or (not other and entry and all(to == rid for to in leads)):
            return entry
        return {}

    def make(self, faces):
        step = self.step
        c = step.catalogue
        a, dir_a, b, dir_b = faces[:4]
        face, side, other = a, SIDES.index(dir_a), b
        entry = self.entry_between(a, side, b)
        if not entry and b:
            face, side, other = b, SIDES.index(dir_b), a
            entry = self.entry_between(b, side, a)
        if not entry:
            return {}
        called = door_called(step, face, side, entry)
        names = [door_name(step, a, dir_a), door_name(step, b, dir_b)]
        stated = stated_leaf(step, face, side, entry)
        named = door_named(called, names, bool(stated))
        look = boundary.door_look(step, face, side, named)
        if look in p.INLAID_LOOKS and other and boundary.stated_room(step, "door_looks", face, side, other) == other:
            face, side, other = other, (side + 2) % 4, face
        flags = list(entry.get("flags_both", entry.get("door_flags", ())))
        family = boundary.door_family(named)
        hidden = "HIDDEN" in flags
        for rid, direction in ((a, dir_a), (b, dir_b)):
            own = c.exits_of(rid).get(direction, {}) if rid else {}
            hidden = hidden or (p.visible_exit(own) and "HIDDEN" in own.get("door_flags", ()))
        covered = hidden and not hand_open_through(step, ((a, dir_a), (b, dir_b)))
        made = {"flags": flags, "names": names, "called": called, "named": named, "family": family, "look": look,
                "secret": p.secret_door(entry), "cover": cover_of(look, named) if covered else "", "face": "a" if face == a else "b",
                "size": float(boundary.stated_side(step, "door_sizes", face, side, other, 1.0))}
        if look == "growth" or family == "growth":
            made["growth"] = growth_look(step, a, SIDES.index(dir_a), named)
        if stated:
            made["leaf_said"] = stated
        return made

    def flight(self, edge):
        from bake.edges import door_look
        step = self.step
        chosen = next((f for f in ("b", "a") if edge["flight_" + f] == "up"), "a" if edge["flight_a"] else "b")
        other = "b" if chosen == "a" else "a"
        rid, direction, far = edge[chosen], edge["flight_" + chosen], edge[other]
        side_way = edge["dir_" + chosen]
        entry = step.catalogue.exits_of(rid).get(direction, {})
        names = [door_name(step, edge[f], edge["flight_" + f] or edge["dir_" + f]) for f in ("a", "b")]
        called = door_name(step, rid, direction)
        named = door_named(called, names, False)
        look = boundary.door_look(step, rid, SIDES.index(side_way), named)
        covered = edge["discovery"]["hidden"]
        held = {"flags": list(entry.get("door_flags", ())), "names": names, "called": called, "named": named,
                "family": boundary.door_family(named), "look": look, "secret": p.secret_door(entry),
                "cover": cover_of(look, named) if covered else "", "face": chosen, "size": 1.0}
        facts = self.look_facts(rid, side_way, held=held, record=edge, entry=entry, far=far)
        return dict(held, **door_look.of(facts))

    def flight_door(self, rid, direction):
        step = self.step
        if not boundary.doored_flight(step, rid, list(step.layout.beside(rid, SIDES.index(direction)))):
            return {}
        edge = self.records.record(rid, direction)
        return edge["door"] if edge is not None and (edge.get("flight_a") or edge.get("flight_b")) else {}

    def unmapped(self, rid, direction):
        own = self.step.catalogue.exits_of(rid).get(direction, {})
        leads = [to for to in own.get("outgoing", ()) if to != rid]
        if not p.visible_exit(own) or "DOOR" not in own.get("flags", ()) or leads:
            return {}
        return self.made("%s:%s|" % (rid, direction), (rid, direction, "", ""))

    def made(self, key, faces):
        return reads.memo(self.held, key, lambda: self.make(faces))

    def across(self, rid, direction, key):
        c = self.step.catalogue
        back = OPPOSITE[direction]
        for other in self.step.layout.beside(rid, SIDES.index(direction)):
            entry = c.exits_of(other).get(back, {})
            if other == rid or not p.visible_exit(entry) or rid not in entry.get("outgoing", ()) or "DOOR" not in entry.get("flags", ()):
                continue
            faces = self.records.faces(other, back)
            if not faces or "%s:%s|%s:%s" % tuple(faces[:4]) == key:
                continue
            return self.door(other, back)
        return {}

    def door(self, rid, direction):
        if direction not in SIDES:
            return {}
        faces = self.records.faces(rid, direction)
        if not faces:
            return self.across(rid, direction, "") or self.unmapped(rid, direction)
        key = "%s:%s|%s:%s" % tuple(faces[:4])
        return self.made(key, faces) or self.across(rid, direction, key) or self.unmapped(rid, direction)

    def face_secret(self, rid, direction):
        hand = hand_face_secret(self.step, rid, SIDES.index(direction)) if direction in SIDES else 0
        if hand:
            return hand > 0
        own = self.step.catalogue.exits_of(rid).get(direction, {})
        if p.visible_exit(own):
            return p.secret_door(own)
        return bool(self.door(rid, direction).get("secret", False))

    def own_door(self, rid, direction):
        held = self.door(rid, direction)
        if not held or direction not in SIDES:
            return held
        secret = self.face_secret(rid, direction)
        if secret == bool(held.get("secret", False)):
            return held
        own = dict(held, secret=secret)
        if not secret:
            own["cover"] = ""
            own["flags"] = [flag for flag in held.get("flags", ()) if flag != "HIDDEN"]
        return own

    def doorway_prop(self, edge):
        for rid, direction in ((edge["a"], edge["dir_a"]), (edge["b"], edge["dir_b"])):
            opening = prop_opening(self.step, rid, direction)
            if not opening:
                continue
            name = opening["prop"]
            return {"kind": kind_of(name), "look": appearance_of(name), "room": rid, "dropped": opening["dropped"],
                    "loose_arch": not closed(edge["closure_a"]) and not closed(edge["closure_b"]) and edge["passage"] not in ("into-space", "none"),
                    "with_door": bool(edge["door"])}
        return {}

    def door_words(self, rid, direction, far):
        return [door_read(self.step, rid, direction), door_read(self.step, far, OPPOSITE[direction]) if far else {}]

    def plain_door(self, rid, direction, to):
        own = self.step.catalogue.exits_of(rid).get(direction, {}) if rid in self.step.catalogue.rooms else {}
        return p.visible_exit(own) and to in own.get("outgoing", ()) and "DOOR" in own.get("flags", ()) and not self.face_secret(rid, direction)

    def look_facts(self, rid, direction, held=None, record=None, entry=None, far=""):
        from bake.edges import door_look, kit_face
        from bake.room_rules.room_facts import look as look_rules
        held = held or self.own_door(rid, direction)
        if not held or direction not in SIDES:
            return {}
        step = self.step
        side = SIDES.index(direction)
        edge = record if record is not None else self.records.record(rid, direction)
        closure = {} if edge is None else edge["closure_a"] if rid == edge["a"] else edge["closure_b"] if rid == edge["b"] else {}
        kind = str(closure.get("kind", "none"))
        wall = look_rules.wall_look(step.resolve(rid).get("materials"))
        far = far or p.far_end(step, rid, direction)
        if not wall and far in step.catalogue.rooms:
            wall = look_rules.wall_look(step.resolve(far).get("materials"))
        beside = step.layout.beside(rid, side)
        named = str(held.get("named", ""))
        town = town_gate(step, edge) if edge is not None else ""
        own_gate = town != "" and rid == edge[town]
        inner = fenced_inside(edge) if edge is not None else ""
        inside_fence = inner != "" and rid == edge[inner]
        reading = next((row for row in self.door_words(rid, direction, far) if str(row.get("kind", "")) in door_look.KIND_FAMILIES), {})
        kit = kit_face.of(step, rid, side)
        built = kit or (kit_face.of(step, far, SIDES.index(OPPOSITE[direction])) if far in step.catalogue.rooms else {})
        return {"door": held, "shuts": mume_door(step, edge or {}), "entry": entry or door_entry(step, rid, side), "side_kind": kind, "kit": kit, "built_kit": built, "wall_look": wall,
                "palisade": boundary.palisade_gate(step, rid, side),
                "hedge_gate": kind == "hedge" and bool(boundary.side_style(step, rid, side, beside, kind, step.land).get("gate", False)),
                "plug": boundary.boulder_door(step, rid, side, beside), "log_big": log_big(step, rid, beside),
                "faces": door_faces(step, rid, side, named), "model": door_model(named), "culture": step.people.kit_culture(rid), "reading": reading,
                "words": self.door_words(rid, direction, far), "far_door": self.plain_door(far, OPPOSITE[direction], rid), "seen_gate": seen_gate(step.resolve(rid), side),
                "city_gate": edge is not None and into_city(edge) and rid != edge.get(town_face(edge)) and not inside_fence, "own_gate": own_gate,
                "inside_fence": inside_fence, "gem_palisade": inside_fence and gem_palisade(step, rid),
                "hand_open": hand_open(step, rid, side), "in_trunk": p.in_trunk_space(step, rid),
                "walked": walked_way(step, rid, side),
                "stated_open": bool(held.get("secret", False)) and str((step.resolve(rid).get("boundaries") or {}).get(direction, "")) == "none"}

    def look_of_face(self, rid, direction):
        from bake.edges import door_look
        facts = self.look_facts(rid, direction)
        return door_look.of(facts) if facts else {}

    def entry_of(self, rid, side):
        entry = door_entry(self.step, rid, side)
        if not entry:
            return entry
        return dict(entry, secret=p.secret_door(entry), seamless=p.seamless_door(entry), delayed=p.delayed_door(entry), label=p.door_label(entry))

    def door_of(self, rid, direction):
        if direction not in SIDES:
            edge = self.records.record(rid, direction)
            return edge["door"] if edge is not None else {}
        held = self.door(rid, direction)
        if not held:
            return {}
        door = dict(held)
        door.update(self.look_of_face(rid, direction))
        entry = self.entry_of(rid, SIDES.index(direction))
        if entry:
            door["entry"] = entry
        word = self.unfound_word(rid, direction, door)
        if word:
            door["unfound"] = word
        return door

    def unfound_word(self, rid, direction, door):
        if not door.get("secret", False) or door.get("described", False):
            return ""
        row = (self.step.resolve(rid).get("way_stands") or {}).get(direction)
        if row:
            if not row["stands"]:
                return "unnamed"
            return "open" if row["opening"] else "closed"
        return "unnamed" if self.leafless_front(rid, direction) else ""

    def leafless_front(self, rid, direction):
        step = self.step
        far = p.far_end(step, rid, direction)
        if far not in step.catalogue.rooms or not step.layout.house_model(far):
            return False
        front = step.layout.front_way(far)
        if (str(front.get("room", "")), str(front.get("dir", ""))) != (rid, direction):
            return False
        model = standing_model(step, far) or str(step.resolve(far).get("house_model", ""))
        return bool(model) and not model_doors.own_leaf(model, "front")

    def covers(self, edge):
        if edge["dir_a"] not in SIDES or not edge["discovery"].get("secret", False):
            return {}
        faces = (("a", edge["a"], edge["dir_a"]), ("b", edge["b"], edge["dir_b"]))
        return {"covered_" + f: bool(edge["discovery"].get("secret_" + f, False)) and not self.look_of_face(rid, direction).get("described", False)
                for f, rid, direction in faces if rid}

    def looked(self, edge, covers):
        if not edge["door"] or edge["passage"] == "vertical":
            return edge["door"]
        face_b = str(edge["door"].get("face", "a")) != "a"
        opened = [leafless(self.step, edge, f) for f in ("a", "b")]
        if opened[face_b] and edge["a" if face_b else "b"] and not opened[not face_b]:
            face_b = not face_b
        chosen, other = ("b", "a") if face_b else ("a", "b")
        both = edge["discovery"].get("secret_a", False) and edge["discovery"].get("secret_b", False)
        if both and covers.get("covered_" + chosen, False) and not covers.get("covered_" + other, True) and not opened[not face_b]:
            face_b = not face_b
        rid = edge["b"] if face_b else edge["a"]
        door = dict(edge["door"], face="b" if face_b else "a")
        door.update(self.look_of_face(rid, edge["dir_a"] if rid == edge["a"] else edge["dir_b"]))
        door.update(self.found_behind(edge, door))
        return door

    def found_behind(self, edge, door):
        """The found look of a way hidden from the other face only: the hung door that face knows, where this face's leaf is of other stuff."""
        from bake.edges import door_look
        mine, other = door["face"], "a" if door["face"] == "b" else "b"
        said = edge["discovery"]
        if not edge[other] or said.get("secret_" + mine, False) or not said.get("secret_" + other, False):
            return {}
        look = self.look_of_face(edge[other], edge["dir_" + other])
        if look.get("found_leaf", "") not in door_look.HUNG_FOUND or look["found_material"] == door.get("material", ""):
            return {}
        return {key: look.get(key, "") for key in ("found_leaf", "found_material", "carving")}

    def home_way(self, edge, rid, side):
        step = self.step
        layout = step.layout
        if not layout.space_of(rid) or not layout.space_door_only(rid):
            return {}
        home = {"face": face_of(edge, rid), "doorway": boundary.doorway_into(step, rid, side, str(layout.front_way(rid).get("to", ""))),
                "by": "LegendHomeWay.is_doorway(): the home's words make its way an open doorway"}
        if layout.legend_house(rid) and house_stands(step, [rid]):
            home["house"] = "model"
            home["house_by"] = "SpaceSchema.legend_house() and EdgeWays.house_stands(): the legend home's house is a hobbit's hill or a model"
        return home

    def arch_way(self, edge, rid, side, closure):
        from bake.edges import door_look, kit_face
        step = self.step
        reading = way_reading(step, rid, side)
        arch = door_look.arch_of(reading, step.people.kit_culture(rid), str(kit_face.of(step, rid, side, walled_arch=bool(reading)).get("kit", "")),
                                 str(closure.get("accent", "")) in GROWN_ACCENTS)
        if not arch or house_stands(step, [room for room in (edge["a"], edge["b"]) if room]):
            return {}
        arch["face"] = face_of(edge, rid)
        arch["by"] = "RoomFacts.way_reading() of %s: \"%s\"" % (rid, str(reading.get("word", "")))
        return arch

    def elven_open(self, edge):
        from bake.room_rules import wall_kits
        from bake.edges import door_look, kit_face
        step = self.step
        c = step.catalogue
        if edge["kind"] not in WAY_KINDS or not edge["b"] or edge["door"] or edge["portal"] or edge["passage"] != "level":
            return {}
        faces = ((edge["a"], edge["dir_a"], edge["closure_a"]), (edge["b"], edge["dir_b"], edge["closure_b"]))
        kits = [kit_face.of(step, rid, SIDES.index(direction)) for rid, direction, _ in faces]
        kit = wall_kits.side_kit(str(kits[0].get("kit", "")), bool(kits[0].get("roofed", False)),
                                 str(kits[1].get("kit", "")), bool(kits[1].get("roofed", False)))
        city = any(c.field(rid, "terrain", "") == "CITY" for rid, _, _ in faces)
        rooms = [{"wet": step.floors.water_terrain(rid) in vocab.terrain("water_and_under"), "text": c.field(rid, "description", ""), "side": direction}
                 for rid, direction, _ in faces]
        for index, (rid, direction, closure) in enumerate(faces):
            found = door_look.elven_open({"kit": kit, "family": str(kits[index].get("family", "")), "door": bool(closure.get("door", False)),
                                          "mouth": bool(closure.get("mouth", False)), "climbs": False,
                                          "wide": open_wide(step, rid, SIDES.index(direction), closure), "city": city,
                                          "exit_here": edge["exit_a"] or edge["exit_b"], "rooms": rooms})
            if found:
                found["face"] = face_of(edge, rid)
                return found
        return {}

    def lay_looks(self, edge):
        from bake.edges import door_look
        if edge["dir_a"] not in SIDES:
            return
        for rid, direction, leads, closure in ((edge["a"], edge["dir_a"], edge["exit_a"], edge["closure_a"]),
                                               (edge["b"], edge["dir_b"], edge["exit_b"], edge["closure_b"])):
            if not rid or direction not in SIDES or not leads:
                continue
            side = SIDES.index(direction)
            if not edge["home"]:
                edge["home"] = self.home_way(edge, rid, side)
            if not edge["arch"] and not edge["door"] and not edge["portal"] and edge["passage"] != "water" and not self.step.portal_way(rid, side):
                edge["arch"] = self.arch_way(edge, rid, side, closure)
        if not edge["arch"]:
            edge["arch"] = self.elven_open(edge)
        door_look.with_form(edge["arch"], [self.step.catalogue.field(rid, "description", "") for rid in (edge["a"], edge["b"]) if rid])

    def vertical(self, edge):
        from bake.edges import door_look
        step = self.step
        origin, direction = (edge["a"], edge["dir_a"]) if edge["exit_a"] else (edge["b"], edge["dir_b"])
        entry = step.catalogue.exits_of(origin).get(direction, {})
        if "DOOR" not in entry.get("flags", ()):
            return {}
        name = door_name(step, origin, direction)
        door = {"flags": list(entry.get("door_flags", ())), "names": [door_name(step, edge["a"], edge["dir_a"]), door_name(step, edge["b"], edge["dir_b"])],
                "called": name, "family": "", "look": "", "secret": p.secret_door(entry), "cover": ""}
        door["family"] = door_look.vertical_family(name, door["names"])
        for part, value in door_look.of({"door": door, "vertical": direction, "in_rock": self.floor_of_rock(edge), "panel": self.sunk_panel(edge)}).items():
            door.setdefault(part, value)
        door.pop("named", None)
        return door

    def sunk_panel(self, edge):
        step = self.step
        faces = ((str(edge.get("a", "")), edge.get("dir_a", "")), (str(edge.get("b", "")), edge.get("dir_b", "")))
        if not all(rid in step.catalogue.rooms and step.floors.water_terrain(rid) in vocab.terrain("water_and_under") for rid, _way in faces):
            return {}
        return {"readings": [door_read(step, rid, way) for rid, way in faces],
                "texts": [step.catalogue.field(rid, "description", "") for rid, _way in faces]}

    def floor_of_rock(self, edge):
        upper = str(edge["a"] if edge["dir_a"] == "down" else edge["b"])
        if self.step.sky.sky(upper) != "underground":
            return False
        look = self.step.resolve(upper)
        return look.get("masonry", "") == "natural" and not look.get("hewn", False)

    def of_room(self, rid):
        found = {}
        for direction in FACE_DIRS:
            door = self.door_of(rid, direction)
            if door:
                found["%s:%s" % (rid, direction)] = door
        return found

    def section(self):
        found = {}
        for rid in sorted(self.step.catalogue.rooms, key=int):
            found.update(self.of_room(rid))
        return found
