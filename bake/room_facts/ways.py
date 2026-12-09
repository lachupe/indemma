"""What the map says a way up or down is (RoomWays.derive and way_of): its kind, where the words said it, its material."""
from __future__ import annotations

import functools
import json
import os
import re

from bake import vocab
from bake.common import PROJECT
from bake.room_facts import presentation as p, reads, words

RULES = "data/props/ways.json"
KINDS = ("stairs", "winding", "ladder", "rope", "rope_ladder", "trapdoor", "slope", "climb", "tree", "hole", "water", "ledge")
WATER_TERRAINS = tuple(vocab.terrain("water_and_under"))
OWN_KIND = {"ledge": "slope"}
NATURAL_LAND = ("FOREST", "HILLS", "MOUNTAINS", "FIELD", "BRUSH", "SHALLOW")
BUILT_SPACES = ("house", "compact", "keep", "village", "quarter", "stack", "tower")
DIRECTION_REACH = 48
DIRECTION = re.compile(r"(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])", re.ASCII)
BREAKS = (", ", "; ", " while ", " whereas ", " but ")


@functools.lru_cache(maxsize=None)
def rules(project=PROJECT):
    with open(os.path.join(project, RULES), encoding="utf-8") as handle:
        doc = json.load(handle)
    return {"doc": doc,
            "kinds": [{"kind": str(row["kind"]), "words": words.compile_pattern(str(row["words"]))} for row in doc.get("kinds", [])],
            "up": words.compile_pattern(str(doc.get("up", r"\bup\b"))), "down": words.compile_pattern(str(doc.get("down", r"\bdown\b"))),
            "doors": [{"kind": str(row["kind"]), "name": words.compile_pattern(str(row["name"]))} for row in doc.get("doors", [])],
            "materials": {m: words.compile_pattern(str(v)) for m, v in doc.get("materials", {}).items()}}


def directions_in(text):
    found = []
    for seen in DIRECTION.finditer(text):
        if seen.group(1) not in found:
            found.append(seen.group(1))
    return found


def directions_near(text, found):
    start, end = found.start(), found.end()
    lo, hi = max(0, start - DIRECTION_REACH), min(len(text), end + DIRECTION_REACH)
    stop = text.rfind(".", 0, start + 1)
    if stop >= lo:
        lo = stop + 1
    stop = text.find(".", end)
    if 0 <= stop < hi:
        hi = stop
    clause_lo, clause_hi = lo, hi
    for boundary in BREAKS:
        before = text.rfind(boundary, 0, start + len(boundary))
        if before >= clause_lo and before + len(boundary) <= start:
            clause_lo = before + len(boundary)
        after = text.find(boundary, end)
        if 0 <= after < clause_hi:
            clause_hi = after
    result = directions_in(text[clause_lo:clause_hi])
    return result or directions_in(text[lo:hi])


def sentences(text):
    result = []
    flat = text.replace("\n", " ")
    start = 0
    for i, ch in enumerate(flat):
        if ch in ".!?;" and (i + 1 >= len(flat) or flat[i + 1] == " "):
            piece = flat[start:i + 1].strip()
            if piece:
                result.append(piece)
            start = i + 1
    rest = flat[start:].strip()
    if rest:
        result.append(rest)
    return result


def terrains_of(w, rid, direction):
    found = [w.catalogue.field(rid, "terrain", "FIELD")]
    other = p.far_end(w, rid, direction)
    if other:
        theirs = w.catalogue.field(other, "terrain", "FIELD")
        if theirs not in found:
            found.append(theirs)
    return found


def said_material(sentence):
    for material in ("wood", "stone"):
        found = rules()["materials"].get(material)
        if found is not None and found.search(words.normalize(sentence)):
            return material
    return ""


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
        if said in ("wood", "stone"):
            return said
        return "wood" if "INDOORS" in terrains and not underground and "CITY" not in terrains else "stone"
    if kind in ("climb", "hole") and not built:
        return "rock"
    if kind == "slope" and underground and built:
        return "stone"
    if said == "stone" or underground or "MOUNTAINS" in terrains or "HILLS" in terrains:
        return "rock" if not built or underground else "stone"
    return "stone" if built else "earth"


def gather(w, rid, direction, into):
    room = w.catalogue.rooms[rid]
    other_way = p.visible_exit(room["exits"].get(p.OPPOSITE[direction], {}))
    table = rules()
    for where in ("name", "description"):
        said_text = room["name"] if where == "name" else w.catalogue.field(rid, "description")
        for sentence in sentences(said_text):
            said = words.normalize(sentence)
            says_up = table["up"].search(said) is not None
            says_down = table["down"].search(said) is not None
            mine = says_up if direction == "up" else says_down
            theirs = says_down if direction == "up" else says_up
            score = 2 if mine and not theirs else (1 if mine == theirs else 0)
            if score == 0 and other_way:
                continue
            if where == "name" and score > 0:
                score += 1
            for priority, row in enumerate(table["kinds"]):
                found = row["words"].search(said)
                if found:
                    into.append({"score": score, "priority": priority, "kind": row["kind"], "room": rid, "where": where,
                                 "match": found.group(0), "sentence": sentence.strip()})


def better(a, b):
    if a["score"] != b["score"]:
        return a["score"] > b["score"]
    if a["priority"] != b["priority"]:
        return a["priority"] < b["priority"]
    if a["room"] != b["room"]:
        return a["room"] < b["room"]
    return a["sentence"] < b["sentence"]


def deck_over_water(w, rid, direction):
    other = p.far_end(w, rid, direction)
    if not other:
        return ""
    deck, water = (rid, other) if direction == "down" else (other, rid)
    if w.catalogue.field(water, "terrain") not in WATER_TERRAINS or w.catalogue.field(deck, "terrain") in WATER_TERRAINS:
        return ""
    return deck if p.waterfront_deck(w, deck) or p.wharf(w, deck) else ""


def derive(w, rid, direction):
    table = rules()
    doc = table["doc"]
    entry = w.catalogue.exits_of(rid).get(direction, {})
    flags = list(entry.get("flags", []))
    ends = terrains_of(w, rid, direction)
    if "UNDERWATER" in ends and all(t in WATER_TERRAINS for t in ends):
        return {"kind": "water", "origin": "terrain", "evidence": "both ends are water, one the bottom of it", "material": "earth",
                "door": "DOOR" in flags}
    name = str(entry.get("door_name", ""))
    candidates = []
    deck = deck_over_water(w, rid, direction)
    if deck in ("", rid):
        gather(w, rid, direction, candidates)
    other = p.far_end(w, rid, direction)
    if other:
        if deck in ("", other):
            gather(w, other, p.OPPOSITE[direction], candidates)
        back = w.catalogue.exits_of(other).get(p.OPPOSITE[direction], {})
        if rid in back.get("outgoing", ()):
            flags.extend(back.get("flags", []))
            if not name:
                name = str(back.get("door_name", ""))
    terrains = terrains_of(w, rid, direction)
    door = "DOOR" in flags
    result = {"door": door}
    if candidates:
        best = candidates[0]
        for candidate in candidates:
            if better(candidate, best):
                best = candidate
        sentence = best["sentence"]
        if len(sentence) > 160:
            sentence = sentence[:157] + "..."
        result["kind"] = best["kind"]
        result["origin"] = "words"
        result["sentence"] = best["sentence"]
        result["evidence"] = "“%s” in the %s of %s" % (sentence, best["where"], "this room" if best["room"] == rid else
                                                                 "the room " + ("above" if direction == "up" else "below"))
        result["material"] = material_for(best["kind"], said_material(best["sentence"]), terrains)
        lowered = best["sentence"].lower()
        found = table["kinds"][best["priority"]]["words"].search(lowered)
        sides = directions_near(lowered, found) if found else []
        result["side"] = sides[0] if len(sides) == 1 else ""
        result["side_room"] = best["room"]
        return result
    kind = ""
    if door:
        if name:
            for row in table["doors"]:
                if row["name"].search(words.normalize(name)):
                    kind = row["kind"]
                    break
            result["evidence"] = "the door's name: " + name
        else:
            unnamed = doc.get("unnamed_door", {})
            kind = str(unnamed.get("built", "trapdoor")) if "INDOORS" in terrains or "CITY" in terrains else str(unnamed.get("otherwise", "hole"))
            result["evidence"] = "a door with no name"
        result["origin"] = "door"
    elif "CLIMB" in flags:
        rule = doc.get("climb_flag", {})
        built = "TUNNEL" in terrains or "CAVERN" in terrains or "INDOORS" in terrains
        kind = str(rule.get("FOREST", "tree")) if "FOREST" in terrains and not built else str(rule.get("otherwise", "climb"))
        result["origin"] = "flag"
        result["evidence"] = "the exit is flagged CLIMB"
    elif deck:
        kind = str(doc.get("deck_over_water", "ladder"))
        result["origin"] = "deck"
        result["evidence"] = "a way between a deck and the water under it"
    else:
        kind = str(doc.get("otherwise", "slope"))
        for row in doc.get("terrain", []):
            if str(row[0]) in terrains:
                kind = str(row[1])
                break
        result["origin"] = "terrain"
        result["evidence"] = "the words say nothing; the default for %s" % " and ".join(terrains)
    result["kind"] = kind if kind in KINDS else "stairs"
    result["material"] = material_for(result["kind"], "", terrains)
    return result


def derived_way(w, rid, direction):
    return reads.memo(w.__dict__.setdefault("_ways", {}), (rid, direction), lambda: derive(w, rid, direction))


def hand_kind(w, rid, direction):
    own = str((w.resolve(rid).get("ways") or {}).get(direction, ""))
    if own in KINDS:
        return own
    other = p.far_end(w, rid, direction)
    if not other:
        return ""
    theirs = str((w.resolve(other).get("ways") or {}).get(p.OPPOSITE[direction], ""))
    return theirs if theirs in KINDS else ""


def worked(w, rid, direction):
    ends = [rid]
    other = p.far_end(w, rid, direction)
    if other:
        ends.append(other)
    entry = w.catalogue.rooms[rid]["exits"].get(direction, {})
    if "ROAD" in entry.get("flags", ()):
        return True
    for room in ends:
        t = w.catalogue.field(room, "terrain")
        if t in ("CITY", "INDOORS", "ROAD"):
            return True
        if w.layout.family_of(w.layout.space_of(room)) in BUILT_SPACES:
            return True
        said = words.joined(w.catalogue, room)
        if words.rx("room_ways.WORKED_WORDS").search(said):
            return True
        if t not in NATURAL_LAND and words.rx("room_ways.RUIN_WORDS").search(said):
            return True
    return False


def way_of(w, rid, direction):
    derived = derived_way(w, rid, direction)
    result = dict(derived)
    result["said"] = derived["kind"]
    hand = hand_kind(w, rid, direction)
    if hand:
        result["kind"] = OWN_KIND.get(hand, hand)
        result["origin"] = "hand"
        result["evidence"] = "set by hand in the overlay"
        result["material"] = material_for(result["kind"], derived["material"], terrains_of(w, rid, direction))
    if result["kind"] == "slope" and result["material"] != "stone" and worked(w, rid, direction):
        result["material"] = "stone"
    return result
