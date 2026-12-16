from __future__ import annotations

from bake.shared import vocab
from bake.room_rules.room_facts import words
from bake.room_rules.room_facts.catalogue import OPPOSITE

GROWN = ("FOREST", "BRUSH")
STRONG_SLIDE = ("slid", "slip", "slick", "scree", "slither", "loose", "shale", "tumbl", "chute")
WORD_KINDS = {"water": "one_way_kind.WATER", "chute": "one_way_kind.CHUTE", "slide": "one_way_kind.SLIDE", "drop": "one_way_kind.DROP",
              "magic": "one_way_kind.MAGIC", "guard": "one_way_kind.GUARD", "growth": "one_way_kind.GROWTH"}
DIRECTION_WORDS = {"north": "one_way_kind.DIR_NORTH", "south": "one_way_kind.DIR_SOUTH", "east": "one_way_kind.DIR_EAST",
                   "west": "one_way_kind.DIR_WEST", "up": "one_way_kind.DIR_UP", "down": "one_way_kind.DIR_DOWN"}
CUE_LENGTH = 240


def sentences(text):
    spaced = words.rx("one_way_kind.WHITESPACE").sub(" ", text).strip()
    cut = words.rx("one_way_kind.SENTENCE_END").sub("\n", spaced)
    return [part.strip() for part in cut.split("\n") if part.strip()]


def direction_sentences(text, direction):
    named = words.rx(DIRECTION_WORDS[direction])
    return [sentence for sentence in sentences(text) if named.search(words.normalize(sentence))]


def words_of(said):
    found = {}
    for kind, key in WORD_KINDS.items():
        pattern = words.rx(key)
        hits = {hit.group(0).lower() for sentence in said for hit in pattern.finditer(words.normalize(sentence))}
        if hits:
            found[kind] = sorted(hits)
    return found


def strong_slide(found):
    return any(str(word).startswith(start) for word in found for start in STRONG_SLIDE)


def classify(w, origin, direction, flags, reverse, deathtrap, wa, wb, arrival, dz, jump, terrain_a, terrain_b):
    down = direction == "down" or dz < 0
    if deathtrap:
        return "into-deathtrap"
    if reverse == "unmapped":
        return "reverse-unmapped"
    if "RANDOM" in flags or "SPECIAL" in flags:
        return "random-or-special"
    if w.maze.is_maze(origin):
        return "maze"
    watery = vocab.terrain("water_and_under")
    if "FLOW" in flags or ((terrain_a in watery or terrain_b in watery) and "water" in wa) or "RAPIDS" in (terrain_a, terrain_b):
        return "water-current"
    if "chute" in wa and (down or "drop" in wa or "slide" in wa):
        return "trapdoor-or-chute"
    if "slide" in wa and strong_slide(wa["slide"]):
        return "slide-or-slope"
    if "FALL" in flags or ("drop" in wa and (down or arrival)):
        return "drop-or-ledge"
    if "CLIMB" in flags:
        return "climb-one-side"
    if "slide" in wa and down:
        return "slide-or-slope"
    if "magic" in wa or (jump and "magic" in wb):
        return "portal-or-magic"
    if "GUARDED" in flags or "guard" in wa or "DOOR" in flags:
        return "guarded-or-door"
    if "drop" in wa:
        return "drop-or-ledge"
    if ("growth" in wa or "growth" in wb) and terrain_b in GROWN:
        return "growth-closes-behind"
    if jump:
        return "far-jump"
    return "bent-way" if reverse == "elsewhere" else "silent"


def of(w, origin, direction, to):
    c = w.catalogue
    back = OPPOSITE.get(direction, "")
    if origin not in c.rooms or to not in c.rooms or origin == to or not back or origin in c.targets(to, back):
        return {"kind": "", "cue": ""}
    entry = c.exits_of(origin).get(direction, {})
    back_entry = c.exits_of(to).get(back, {})
    reverse = "none"
    if "EXIT" in back_entry.get("flags", ()):
        reverse = "elsewhere" if c.targets(to, back) else "unmapped"
    said = direction_sentences(c.field(origin, "description"), direction)
    cue = said[0][:CUE_LENGTH] if said else ""
    there = sentences(c.field(to, "description")) + [c.name(to)]
    arrival = words.rx("one_way_kind.ARRIVAL").search(words.normalize(c.field(to, "description"))) is not None
    ax, ay, az = c.rooms[origin]["coord"]
    bx, by, bz = c.rooms[to]["coord"]
    jump = max(abs(bx - ax), abs(by - ay)) > 2 or abs(bz - az) > 1
    kind = classify(w, origin, direction, entry.get("flags", ()), reverse, c.deathtrap(to), words_of(said + [c.name(origin)]), words_of(there),
                    arrival, bz - az, jump, c.field(origin, "terrain", ""), c.field(to, "terrain", ""))
    return {"kind": kind, "cue": cue}
