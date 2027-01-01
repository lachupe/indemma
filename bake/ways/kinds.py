"""The kind of a room's way up or down (fact `way.kind`): what its words, its exit's door and flags, the terrains of its two ends
and the overlay's hand entry say, with the way's material. Read over the rooms rules' World (bake/room_rules/room_facts/world.py):
the catalogue, the overlay, the layout's spaces and the waterfront decks.

    way_of(w, rid, direction) -> {"kind", "said", "origin", "evidence", "material", "door", ["sentence", "side", "side_room"]}
"""
from __future__ import annotations

import json
import os
import re

from bake.shared import code_ran, vocab, way_shape
from bake.shared.common import PROJECT
from bake.layout_py import godot_math as gm
from bake.room_rules.room_facts import look, presentation, words

RULES = "data/props/ways.json"
OWN_KIND = {"ledge": "slope"}
NATURAL_LAND = ("FOREST", "HILLS", "MOUNTAINS", "FIELD", "BRUSH", "SHALLOW")
BUILT_TERRAINS = ("CITY", "INDOORS", "ROAD")
OPPOSITE = {"up": "down", "down": "up"}
LONGEST_SENTENCE = 160
SAID_MATERIALS = ("wood", "stone", "rock", "iron")
STONE_WALLS = ("dressed_stone", "rough_stone", "hewn_rock", "marble", "brick")
ROCK_WALLS = ("living_rock",)
WOOD_WALLS = ("timber", "living_wood")
WORKED_MASONRY = ("worked", "hewn")
BUILT_WALLS = ("dressed_stone", "marble", "brick")
DUG_TERRAINS = ("CAVERN", "TUNNEL")
UNBUILT_KINDS = ("climb", "hole", "slope")
DIRECTION_REACH = 48
DIRECTION = re.compile(r"(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])", re.ASCII)
CORNER = re.compile(r"\b(north|south)[ -]?(east|west)(?:ern)? corner\b", re.ASCII)
CORNER_LOCATIVE = r"(?:in|at|from) (?:the )?(?:far )?"
CORNER_START = re.compile(r"(?:^|[,;:] )" + CORNER_LOCATIVE + r"$", re.ASCII)
CORNER_TO_WAY = re.compile(
    r"(?: of (?:the |this )?[a-z-]+)?,? "
    r"(?:(?:there )?(?:is|are|stands?|lies?|rises?) |you (?:can|may) (?:(?:barely|just) )?(?:see|make out|find|notice) )?"
    r"(?:(?:a|an|the) )?(?:(?:large|small|narrow|wide|steep|wooden|stone|iron|rickety|old) ){0,3}(?:(?:flight|set) of )?", re.ASCII)
WAY_TO_CORNER = re.compile(
    r" (?:(?:(?:is|are|stands?|lies?(?: off)?|(?:leads?|goes|go|rises?) (?:up|down)) )?" + CORNER_LOCATIVE + r"|occupies the )", re.ASCII)
CLAUSE_CUTS = (", ", "; ", " while ", " whereas ", " but ")
VIEW_CUTS = CLAUSE_CUTS + (" which ",)


@code_ran.memo()
def rules(project=PROJECT):
    with open(os.path.join(project, RULES), encoding="utf-8") as handle:
        data = json.load(handle)
    return {"data": data,
            "kinds": [(str(row["kind"]), words.compile_pattern("(?:%s)(?!%s)" % (row["words"], data["not_before"])), bool(row.get("sided", False)), bool(row.get("built", False)))
                      for row in data.get("kinds", [])],
            "of_the_land": {str(row["kind"]) for row in data["kinds"] if row.get("of_the_land", False)},
            "landscape": words.compile_pattern(str(data["landscape"])),
            "up": words.compile_pattern(str(data.get("up", r"\bup\b"))),
            "down": words.compile_pattern(str(data.get("down", r"\bdown\b"))),
            "doors": [(str(row["kind"]), words.compile_pattern(str(row["name"]))) for row in data.get("doors", [])],
            "materials": {m: words.compile_pattern(str(p)) for m, p in data.get("materials", {}).items()}}


def water_and_under():
    return tuple(vocab.terrain("water_and_under"))


def terrain(w, rid, fallback="FIELD"):
    return w.catalogue.field(rid, "terrain", fallback)


def far_end(w, rid, direction):
    return presentation.far_end(w, rid, direction)


def ends_of(w, rid, direction):
    own = (rid, direction, w.catalogue.exits_of(rid).get(direction, {}))
    other, back = far_end(w, rid, direction), OPPOSITE[direction]
    if not other or far_end(w, other, back) != rid:
        return [own]
    theirs = (other, back, w.catalogue.exits_of(other).get(back, {}))
    return [own, theirs] if direction == "up" else [theirs, own]


def flags_of(ends):
    return [flag for _room, _direction, entry in ends for flag in entry.get("flags", ())]


def door_said(names):
    for kind, pattern in rules()["doors"]:
        for name in names:
            if pattern.search(words.normalize(name)):
                return kind, name
    return "", names[0]


def way_of(w, rid, direction):
    derived = derive(w, rid, direction)
    result = dict(derived)
    result["said"] = str(derived["kind"])
    hand = hand_kind(w, rid, direction)
    if hand:
        result["kind"] = OWN_KIND.get(hand, hand)
        result["origin"] = "hand"
        result["evidence"] = "set by hand in the overlay"
        result["material"] = material_for(result["kind"], str(derived["material"]), terrains_of(w, rid, direction))
    if result["kind"] == "slope" and result["material"] != "stone" and worked(w, rid, direction):
        result["material"] = "stone"
    return result


def worked(w, rid, direction):
    worked_words = words.rx("room_ways.WORKED_WORDS")
    ruin_words = words.rx("room_ways.RUIN_WORDS")
    ends = [rid]
    other = far_end(w, rid, direction)
    if other:
        ends.append(other)
    if "ROAD" in flags_of(ends_of(w, rid, direction)):
        return True
    built = way_shape.built_spaces()
    for room in ends:
        if w.catalogue.field(room, "terrain", "") in BUILT_TERRAINS:
            return True
        if w.layout is not None and w.layout.family_of(w.layout.space_of(room)) in built:
            return True
        text = words.joined(w.catalogue, room)
        if worked_words.search(text):
            return True
        if w.catalogue.field(room, "terrain", "") not in NATURAL_LAND and ruin_words.search(text):
            return True
    return False


def hand_kind(w, rid, direction):
    kinds = way_shape.names("kinds")
    for room, way_direction, _entry in ends_of(w, rid, direction):
        line = str((w.resolve(room).get("ways") or {}).get(way_direction, ""))
        if line in kinds:
            return line
    return ""


def deck_over_water(w, rid, direction):
    other = far_end(w, rid, direction)
    if not other or w.overlay is None:
        return ""
    deck, water = (rid, other) if direction == "down" else (other, rid)
    wet = water_and_under()
    if terrain(w, water) not in wet or terrain(w, deck) in wet:
        return ""
    if presentation.waterfront_deck(w, deck).get("kind") or presentation.wharf(w, deck):
        return deck
    return ""


def derive(w, rid, direction):
    table = rules()
    data = table["data"]
    opposite = OPPOSITE[direction]
    entry = w.catalogue.exits_of(rid).get(direction, {})
    ends = ends_of(w, rid, direction)
    flags = flags_of(ends)
    terrains = terrains_of(w, rid, direction)
    wet = water_and_under()
    if "UNDERWATER" in terrains and all(t in wet for t in terrains):
        return {"kind": "water", "origin": "terrain", "evidence": "both ends are water, one the bottom of it", "material": "earth",
                "door": "DOOR" in flags}
    door_names = [str(end.get("door_name", "")) for _room, _direction, end in ends if end.get("door_name")]
    candidates = []
    deck = deck_over_water(w, rid, direction)
    if entry and deck in ("", rid):
        gather(w, rid, direction, candidates)
    other = far_end(w, rid, direction)
    if other and deck in ("", other):
        gather(w, other, opposite, candidates)
    door = "DOOR" in flags
    result = {"door": door}
    only_asides = all(candidate["aside"] for candidate in candidates)
    if candidates and not (only_asides and (door or "CLIMB" in flags or deck)):
        best = candidates[0]
        for candidate in candidates:
            if better(candidate, best):
                best = candidate
        sentence = best["sentence"]
        shown = sentence[:LONGEST_SENTENCE - 3] + "..." if len(sentence) > LONGEST_SENTENCE else sentence
        result["kind"] = best["kind"]
        result["origin"] = "words"
        result["sentence"] = sentence
        where = "this room" if best["room"] == rid else "the room " + ("above" if direction == "up" else "below")
        result["evidence"] = "“%s” in the %s of %s" % (shown, best["where"], where)
        said = said_of_kind(candidates, best)
        result["material"] = material_for(best["kind"], said if said else unsaid_material(w, rid, direction, best["kind"], terrains), terrains)
        lowered = sentence.lower()
        found = of_the_way(best["kind"], table["kinds"][best["priority"]][1], lowered)
        sides = directions_near(lowered, found) if found else []
        result["side"] = sides[0] if len(sides) == 1 else ""
        result["side_room"] = best["room"]
        if found and best["kind"] in ("ladder", "rope_ladder", "stairs", "winding"):
            corner = corner_near(lowered, found)
            if corner:
                result["corner"] = corner
        return result
    kind = ""
    if door:
        if door_names:
            kind, door_name = door_said(door_names)
            result["evidence"] = "the door's name: " + door_name
        else:
            unnamed = data.get("unnamed_door", {})
            kind = str(unnamed.get("built", "trapdoor")) if "INDOORS" in terrains or "CITY" in terrains \
                else str(unnamed.get("otherwise", "hole"))
            result["evidence"] = "a door with no name"
        result["origin"] = "door"
    elif "CLIMB" in flags:
        rule = data.get("climb_flag", {})
        built = "TUNNEL" in terrains or "CAVERN" in terrains or "INDOORS" in terrains
        kind = str(rule.get("FOREST", "tree")) if "FOREST" in terrains and not built else str(rule.get("otherwise", "climb"))
        result["origin"] = "flag"
        result["evidence"] = "the exit is flagged CLIMB"
    elif deck:
        kind = str(data.get("deck_over_water", "ladder"))
        result["origin"] = "deck"
        result["evidence"] = "a way between a deck and the water under it"
    else:
        kind = str(data.get("otherwise", "slope"))
        for row in data.get("terrain", ()):
            if str(row[0]) in terrains:
                kind = str(row[1])
                break
        result["origin"] = "terrain"
        result["evidence"] = "the words say nothing; the default for %s" % " and ".join(terrains)
    result["kind"] = kind if kind in way_shape.names("kinds") else "stairs"
    result["material"] = material_for(result["kind"], unsaid_material(w, rid, direction, result["kind"], terrains), terrains)
    return result


def better(a, b):
    if a["score"] != b["score"]:
        return a["score"] > b["score"]
    if a["priority"] != b["priority"]:
        return a["priority"] < b["priority"]
    if a["room"] != b["room"]:
        return a["room"] < b["room"]
    return a["sentence"] < b["sentence"]


def clause_of(text, start, end):
    clause_from, clause_to = 0, len(text)
    for cut in VIEW_CUTS:
        before = text.rfind(cut, 0, start)
        if before >= 0:
            clause_from = max(clause_from, before + len(cut))
        after = text.find(cut, end)
        if 0 <= after < clause_to:
            clause_to = after
    return text[clause_from:clause_to]


def of_the_way(kind, pattern, said):
    if kind not in rules()["of_the_land"]:
        return pattern.search(said)
    far = rules()["landscape"]
    for found in pattern.finditer(said):
        if far.search(clause_of(said, found.start(), found.end())) is None:
            return found
    return None


def gather(w, rid, direction, into):
    table = rules()
    room = w.catalogue.rooms[rid]
    other_way = presentation.visible_exit(room["exits"].get(OPPOSITE[direction], {}))
    for where in ("name", "description"):
        text = str(room.get("name", "")) if where == "name" else w.catalogue.field(rid, "description", "")
        for sentence in words.way_sentences(text):
            said = words.normalize(sentence)
            says_up = table["up"].search(said) is not None
            says_down = table["down"].search(said) is not None
            mine, theirs = (says_up, says_down) if direction == "up" else (says_down, says_up)
            score = 2 if mine and not theirs else (1 if mine == theirs else 0)
            if score == 0 and other_way:
                continue
            level = not says_up and not says_down and any(presentation.visible_exit(room["exits"].get(side, {})) for side in directions_in(said))
            if where == "name" and score > 0:
                score += 1
            for priority, (kind, pattern, sided, built) in enumerate(table["kinds"]):
                found = of_the_way(kind, pattern, said)
                if found and not (score == 0 and sided):
                    into.append({"score": score, "priority": priority, "kind": kind, "room": rid, "where": where,
                                 "match": found.group(0), "sentence": words.strip_edges(sentence), "aside": level and not built})


def terrains_of(w, rid, direction):
    result = [terrain(w, rid)]
    other = far_end(w, rid, direction)
    if other:
        theirs = terrain(w, other)
        if theirs not in result:
            result.append(theirs)
    return result


def said_of_kind(candidates, best):
    same = gm.sorted_by([candidate for candidate in candidates if candidate["kind"] == best["kind"]], better)
    for candidate in same:
        if best["kind"] == "climb" and rules()["materials"]["vine"].search(words.normalize(candidate["sentence"])):
            return "vine"
        said = said_material(candidate["sentence"], candidate["match"])
        if said:
            return said
    return ""


def said_material(sentence, named):
    said = words.normalize(sentence)
    at = max(said.find(named), 0)
    nearest, nearest_gap = "", len(said) + 1
    for material in SAID_MATERIALS:
        pattern = rules()["materials"].get(material)
        if pattern is None:
            continue
        for found in pattern.finditer(said):
            gap = abs(found.start() - at)
            if gap < nearest_gap:
                nearest_gap, nearest = gap, material
    return nearest


def built_of(w, rid, direction):
    found = ""
    for room in (rid, far_end(w, rid, direction)):
        if not room or room not in w.catalogue.rooms:
            continue
        resolved = w.resolve(room)
        materials = resolved.get("materials")
        walls = str(materials.get("walls", "")) if isinstance(materials, dict) else ""
        masonry = str(resolved.get("masonry", ""))
        if walls in STONE_WALLS or (not walls and masonry in WORKED_MASONRY):
            return "stone"
        if walls in ROCK_WALLS or (not walls and masonry == "natural"):
            if not found:
                found = "rock"
        elif walls in WOOD_WALLS:
            found = "wood"
    return found


def unsaid_material(w, rid, direction, kind, terrains):
    found = built_of(w, rid, direction)
    if found == "stone" and kind in UNBUILT_KINDS and any(t in DUG_TERRAINS for t in terrains) and not any(t in BUILT_TERRAINS for t in terrains) and not built_walls(w, rid, direction):
        return "rock"
    return found


def built_walls(w, rid, direction):
    for room in (rid, far_end(w, rid, direction)):
        if room and room in w.catalogue.rooms:
            materials = w.resolve(room).get("materials")
            if isinstance(materials, dict) and str(materials.get("walls", "")) in BUILT_WALLS:
                return True
    return False


def material_for(kind, said, terrains):
    underground = "TUNNEL" in terrains or "CAVERN" in terrains
    built = "INDOORS" in terrains or "CITY" in terrains
    if kind in ("ladder", "rope_ladder", "trapdoor"):
        return "wood"
    if kind == "rope":
        return "rope"
    if kind == "tree":
        return "bark"
    if kind in ("stairs", "winding"):
        if said in ("wood", "stone", "iron"):
            return said
        if said == "rock":
            return "stone"
        return "wood" if "INDOORS" in terrains and not underground and "CITY" not in terrains else "stone"
    if kind == "climb" and said == "vine":
        return "vine"
    if kind in ("climb", "hole"):
        if said in ("stone", "wood", "iron"):
            return said
        if said == "rock":
            return "rock"
        return "stone" if built and not underground else "rock"
    if kind == "slope" and underground and built:
        return "stone"
    if said in ("stone", "rock") or underground or "MOUNTAINS" in terrains or "HILLS" in terrains:
        return "rock" if not built or underground else "stone"
    return "stone" if built else "earth"


def corner_near(text, found):
    matches = list(CORNER.finditer(text))
    if len(matches) != 1:
        return ""
    corner = matches[0]
    if corner.end() <= found.start():
        if not CORNER_START.search(text[:corner.start()]):
            return ""
        linked = CORNER_TO_WAY.fullmatch(text[corner.end():found.start()])
    elif found.end() <= corner.start():
        linked = WAY_TO_CORNER.fullmatch(text[found.end():corner.start()])
    else:
        linked = re.fullmatch(r"(?:stairs?|staircases?|stairways?|steps) occupies the ", text[found.start():corner.start()])
    return corner[1][0] + corner[2][0] if linked else ""


def directions_near(text, found):
    start, end = found.start(), found.end()
    begin = max(0, start - DIRECTION_REACH)
    stop_at = min(len(text), end + DIRECTION_REACH)
    stop = text.rfind(".", 0, start + 1)
    if stop >= begin:
        begin = stop + 1
    stop = text.find(".", end)
    if 0 <= stop < stop_at:
        stop_at = stop
    clause_from, clause_to = begin, stop_at
    for cut in CLAUSE_CUTS:
        before = text.rfind(cut, 0, start + len(cut))
        if before >= clause_from and before + len(cut) <= start:
            clause_from = before + len(cut)
        after = text.find(cut, end)
        if 0 <= after < clause_to:
            clause_to = after
    result = directions_in(text[clause_from:clause_to])
    return result or directions_in(text[begin:stop_at])


def directions_in(text):
    result = []
    for seen in DIRECTION.finditer(text):
        if seen.group(1) not in result:
            result.append(seen.group(1))
    return result
