"""The word lists the room rules read: data/vocab/room_words.json (WordLists) and the patterns of data/world/rule_settings.json
(RuleSettings), compiled once. Godot's RegEx is PCRE2 without UCP: \\w and \\b are ASCII, as re.ASCII makes them."""
from __future__ import annotations

import functools
import json
import os
import re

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


@functools.lru_cache(maxsize=None)
def _room_words(project=PROJECT):
    with open(os.path.join(project, ROOM_WORDS), encoding="utf-8") as handle:
        return {k: compile_pattern(v) for k, v in json.load(handle).items()}


def rx(key):
    found = _room_words().get(key)
    if found is None:
        raise KeyError("room_words.json has no list %s" % key)
    return found


@functools.lru_cache(maxsize=None)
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


@functools.lru_cache(maxsize=None)
def rule_settings(project=PROJECT):
    with open(os.path.join(project, RULE_SETTINGS), encoding="utf-8") as handle:
        return json.load(handle)


def setting(path):
    node = rule_settings()
    for part in path.split("."):
        node = node[part]
    return node


@functools.lru_cache(maxsize=None)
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


def normalize(text):
    return _SPACES.sub(" ", text.lower()).strip(" \t\n\r\x0b\x0c")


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
