from __future__ import annotations

from bake import exit_rule
from bake.room_facts import presentation as p
from bake.room_facts import words
from bake.room_facts.catalogue import OPPOSITE, SIDES
from bake.room_facts.world import kind_of, side_of
from bake.sides import boundary

DOORWAY_KINDS = ("archway", "portcullis")
ARCH_WORDS = ("archways?", "arched (?:[a-z-]+ ){0,2}(?:opening|doorway|entrance|entry|passage|portal|gate|exit|way)s?", "gateways?",
              "(?:an?|the) (?:[a-z-]+,? ){0,2}arch")
RUIN_ARCH_WORDS = ("ruined", "ruins?", "broken", "crumbl\\w+", "collapsed", "fallen", "shattered", "tumbled")
WOOD_ARCH_WORDS = ("wooden", "wood", "timber", "timbered", "oaken", "log")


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
    if rid not in c.rooms:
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
                found = p.named_door(step, other, back, across)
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


def opening_on(step, rid, direction):
    if rid not in step.catalogue.rooms:
        return {}
    for name in step.room_props(rid):
        if kind_of(name) in DOORWAY_KINDS and side_of(name) == direction:
            return {"prop": name, "dropped": direction in step.layout.model_portal_dirs(rid)}
    return {}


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
        flags = list(entry.get("flags_both", entry.get("door_flags", ())))
        family = boundary.door_family(named)
        hidden = "HIDDEN" in flags
        for rid, direction in ((a, dir_a), (b, dir_b)):
            own = c.exits_of(rid).get(direction, {}) if rid else {}
            hidden = hidden or (p.visible_exit(own) and "HIDDEN" in own.get("door_flags", ()))
        made = {"flags": flags, "names": names, "called": called, "named": named, "family": family, "look": look,
                "secret": p.secret_door(entry), "cover": cover_of(look, named) if hidden else "", "face": "a" if face == a else "b",
                "size": float(boundary.stated_side(step, "door_sizes", face, side, other, 1.0))}
        if look == "growth" or family == "growth":
            made["growth"] = growth_look(step, a, SIDES.index(dir_a), named)
        if stated:
            made["leaf_said"] = stated
        return made

    def unmapped(self, rid, direction):
        own = self.step.catalogue.exits_of(rid).get(direction, {})
        leads = [to for to in own.get("outgoing", ()) if to != rid]
        if not p.visible_exit(own) or "DOOR" not in own.get("flags", ()) or leads:
            return {}
        key = "%s:%s|" % (rid, direction)
        if key not in self.held:
            self.held[key] = self.make((rid, direction, "", ""))
        return self.held[key]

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
        if key not in self.held:
            self.held[key] = self.make(faces)
        return self.held[key] or self.across(rid, direction, key) or self.unmapped(rid, direction)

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
            opening = opening_on(self.step, rid, direction)
            if not opening:
                continue
            name = opening["prop"]
            return {"kind": kind_of(name), "look": appearance_of(name), "room": rid, "dropped": opening["dropped"],
                    "loose_arch": not closed(edge["closure_a"]) and not closed(edge["closure_b"]) and edge["passage"] != "into-space",
                    "with_door": bool(edge["door"])}
        return {}
