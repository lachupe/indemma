"""The word lists the room rules read: data/vocab/room_words.json (WordLists) and the patterns of data/world/rule_settings.json
(RuleSettings), compiled once. Godot's RegEx is PCRE2 without UCP: \\w and \\b are ASCII, as re.ASCII makes them."""
from __future__ import annotations

import json
import os
import re

from bake.shared import code_ran
from bake.shared.common import PROJECT

ROOM_WORDS = "data/vocab/room_words.json"
RULE_SETTINGS = "data/world/rule_settings.json"
NEVER = "(?!)"
SETTING_WORDS = {"tower_hint": "tower_hint", "tree": "tree_words", "cliff": "cliff_words", "maze_name": "maze_name", "front": "front_words",
                 "proper_of": "proper_of", "roadish": "roadish", "camp": "camp_names", "stacked": "stacked_words", "bank": "bank_words",
                 "way": "way_words", "roofed": "roofed_words", "under_rock": "under_rock_words", "sunless": "sunless_words",
                 "open_way": "open_way_names", "building": "building_names", "open_way_words": "open_way_words",
                 "building_look": "building_look_names"}
BUILT_IN = {
    "opening_words": r"\b(?:gates?|gateways?|doorways?|archways?|wicket)\b",
    "opening_away": r"\b(?:in front of|before|outside|beyond|past|from|near|leaves?|leaving|towards?|to|approach(?:es|ing)?|of) "
                    r"(?:the |a |an |its |this |that )?(?:[a-z'-]+ ){0,2}$",
    "opening_far": r"\b(?:can (?:be )?(?:seen|spotted|see)|you (?:can )?see|see|seen|ahead|in the distance|distant|far|some way|nearby|lies?|looms?)\b",
    "gap_words": r"\b(?:gaps?|openings?|passages?|breach|breaks?|ways?|gates?|gateways?|archways?|doors?|doorways?) (?:in|through) "
                 r"(?!its\b)(?:the |a |an |this |that )?(?:[a-z'-]+ ){0,2}(walls?|palisades?|hedges?|hedgerows?|fences?|stockades?|ramparts?)\b",
}


def compile_pattern(pattern):
    return re.compile(pattern, re.ASCII)


@code_ran.memo()
def _room_words(project=PROJECT):
    with open(os.path.join(project, ROOM_WORDS), encoding="utf-8") as handle:
        return {k: compile_pattern(v) for k, v in json.load(handle).items()}


def rx(key):
    found = _room_words().get(key)
    if found is None:
        raise KeyError("room_words.json has no list %s" % key)
    return found


def walls_said(material, desc):
    return rx("material_rule.WALLS_SAID_%s" % material.upper()).search(" ".join(desc.split()))


def said_of_damage(pattern, sentence):
    for found in rx(pattern).finditer(sentence):
        hit, before = found.group(0), sentence[:found.start()]
        thing = rx("material_rule.STATE_NOT_DAMAGE").search(sentence)
        if (rx("material_rule.STATE_DENIED").search(before) or rx("material_rule.STATE_DENIAL_WITHIN").search(hit)
                or rx("material_rule.STATE_FROM_FALLING").search(hit) or (thing and thing.start() < found.end() + 40)
                or (rx("material_rule.STATE_ROAD").search(sentence) and rx("material_rule.STATE_ROAD_WEAR").search(hit))
                or (rx("material_rule.STATE_THING").search(sentence) and rx("material_rule.STATE_THING_WEAR").search(hit))
                or rx("material_rule.STATE_OF_A_FITTING").search(before)
                or rx("material_rule.STATE_OF_A_HANGING").search(sentence[found.end():])):
            continue
        return True
    return False


def damage_said(name, description):
    if rx("material_rule.STATE_NAMED").search(name) and not rx("material_rule.STATE_NAMED_APART").search(name):
        return name
    for sentence in re.split(r"(?<=[.!?])\s+", " ".join(str(description).split())):
        if rx("material_rule.STATE_SOUND").search(sentence) or rx("material_rule.STATE_APART").search(sentence):
            continue
        if said_of_damage("material_rule.STATE_ON_WALLS", sentence) or (
                not rx("material_rule.STATE_ELSEWHERE").search(sentence) and said_of_damage("material_rule.STATE_ON_BUILDING", sentence)):
            return sentence
    return ""


def windows_said(description):
    sides, amount = set(), ""
    for sentence in re.split(r"(?<=[.!?])\s+", " ".join(str(description).split())):
        excepted = rx("window_rule.BUT").search(sentence)
        if excepted and rx("window_rule.NONE").search(sentence[:excepted.start()]):
            sentence = sentence[excepted.end():]
        if not rx("window_rule.SAID").search(sentence) or rx("window_rule.NONE").search(sentence) or rx("window_rule.NOT_IN_THE_WALL").search(sentence):
            continue
        all_but = rx("window_rule.ALL_BUT").search(sentence)
        if all_but:
            sides |= {"north", "south", "east", "west"} - {all_but.group(1).lower()}
            continue
        sides |= {side.lower() for side in rx("window_rule.SIDE").findall(sentence)}
        if rx("window_rule.EACH").search(sentence):
            amount = "each"
        elif amount != "each" and rx("window_rule.MANY").search(sentence):
            amount = "many"
        amount = amount or "one"
    return frozenset(sides or ({amount} if amount else ()))


def windows_chosen(said, free):
    if "each" in said:
        return list(free)
    if "many" in said:
        return list(free[:max(1, len(free) - 1)])
    if "one" in said:
        return list(free[:1])
    return [side for side in free if side in said]


@code_ran.memo()
def compiled(text):
    try:
        return compile_pattern(text)
    except re.error:
        return compile_pattern(NEVER)


def pattern_of(value):
    if isinstance(value, str):
        return value
    if isinstance(value, list) and value:
        return r"\b(?:%s)\b" % "|".join(str(v) for v in value)
    return ""


@code_ran.memo()
def rule_settings(project=PROJECT):
    with open(os.path.join(project, RULE_SETTINGS), encoding="utf-8") as handle:
        return json.load(handle)


def setting(path):
    node = rule_settings()
    for part in path.split("."):
        node = node[part]
    return node


@code_ran.memo()
def settings_rx(member):
    if member in BUILT_IN:
        return compile_pattern(BUILT_IN[member])
    for word, name in SETTING_WORDS.items():
        if name == member:
            return compile_pattern(pattern_of(setting("words." + word)))
    raise KeyError("rule settings have no pattern %s" % member)


def names_word(text, words):
    for word in words:
        at = text.find(word)
        while at >= 0:
            end = at + len(word)
            before = at == 0 or not _is_letter(text[at - 1])
            after = end >= len(text) or not _is_letter(text[end])
            if before and after:
                return True
            at = text.find(word, at + 1)
    return False


def _is_letter(ch):
    return "a" <= ch <= "z" or "A" <= ch <= "Z"


_SPACES = re.compile(r"\s+", re.ASCII)
SEAM = " . "
EDGE_SPACE = "".join(chr(c) for c in range(33))
WAY_SENTENCE_ENDS = ".!?;"


def normalize(text):
    return _SPACES.sub(" ", text.lower()).strip(" \t\n\r\x0b\x0c")


def said_present(pattern, text):
    """The matches of `pattern` in `text` that name a thing the words do not deny."""
    return (found for found in pattern.finditer(text) if not denied(text, found.start(), found.end()))


def room_words(catalogue, rid):
    from bake.room_rules.room_facts.reads import touch
    touch(rid)
    memo = catalogue.__dict__.setdefault("_words", {})
    kept = memo.get(rid)
    if kept is None:
        name = normalize(catalogue.name(rid))
        description = normalize(catalogue.field(rid, "description"))
        lines = [one for one in (normalize(line) for line in catalogue.field(rid, "contents").split("\n")) if one]
        kept = memo[rid] = {"name": name, "description": description, "contents": SEAM.join(lines),
                            "joined": normalize(name + SEAM + description)}
    return kept


def joined(catalogue, rid):
    return room_words(catalogue, rid)["joined"]


def strip_edges(text):
    return text.strip(EDGE_SPACE)


def way_sentences(text):
    result = []
    flat = text.replace("\n", " ")
    start = 0
    for i, ch in enumerate(flat):
        if ch in WAY_SENTENCE_ENDS and (i + 1 >= len(flat) or flat[i + 1] == " "):
            piece = strip_edges(flat[start:i + 1])
            if piece:
                result.append(piece)
            start = i + 1
    rest = strip_edges(flat[start:])
    if rest:
        result.append(rest)
    return result


DENIAL_BREAKS = re.compile(r"[.;:!?()]|--", re.ASCII)
DENIAL_WORD = re.compile(r"[a-z'-]+", re.ASCII)


def denied(text, start, end):
    """Whether the words before or after `text[start:end]` (lower case) say the thing named there is not there."""
    before = text[:start]
    if rx("denial.NOT_THE_THING").match(text, start) or rx("denial.BUT_SOME").match(text, end):
        return False
    gone = rx("denial.GONE_AFTER").match(text, end) or rx("denial.TAKEN_AFTER").match(text, end)
    if gone and not rx("denial.ONLY_WHILE").search(before):
        return True
    if rx("denial.NONE_OF").search(before) and rx("denial.NOT_HERE").match(text, end):
        return True
    negators = list(rx("denial.NEGATOR").finditer(before))
    if not negators:
        return False
    said = negators[-1]
    gap = before[said.end():]
    if DENIAL_BREAKS.search(gap):
        return False
    listing = rx("denial.LIST_AND" if said.group("of") else "denial.LIST")
    parts = listing.split(rx("denial.OF_A_SIGN").sub(" ", gap))
    if "," in gap and not rx("denial.LIST_GOES_ON").search(gap + " " + text[end:]):
        return False
    stop = rx("denial.STOP_WORD")
    if rx("denial.OF_A_SORT").search(parts[-1]):
        return False
    return all(len(DENIAL_WORD.findall(part)) <= 3 and not stop.search(part) for part in parts)


BANK_SIDES = ("west", "north", "east", "south")


def bank_named(run_x, ends, descriptions):
    """LayoutLand.bank_side: the side of a river room under a bridge its way up stands on, from the bridge's run (`run_x`, the x the run
    crosses), the sides the bridge has exits on (`ends`) and the river's and the bridge's descriptions, the bank a way sentence names."""
    candidates = [0, 2] if run_x == 0 else [1, 3]
    if not ends:
        return candidates[0]
    sides = [side for side in ends if side in candidates] or ends
    bank_words, way_words = settings_rx("bank_words"), settings_rx("way_words")
    for said in descriptions:
        for sentence in way_sentences(said):
            lowered = normalize(sentence)
            if not way_words.search(lowered):
                continue
            for found in bank_words.finditer(lowered):
                name = found.group(1).lower()
                named = BANK_SIDES.index(name) if name in BANK_SIDES else -1
                if named in sides:
                    return named
    return sides[0]
