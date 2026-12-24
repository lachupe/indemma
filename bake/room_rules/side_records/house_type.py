from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, replace

from bake.shared import code_ran
from bake.shared.common import PROJECT

WORDS = os.path.join(PROJECT, "data", "house_kit", "house_types.json")
RUIN, UNDECIDED = "ruin", "undecided"
ROOM, OPEN = "room", "open"
NOTHING = ("", "", "")
SENTENCE = re.compile(r"(?<=[.!?])\s+")
ARTICLES = r"(?:an?|the|this|that|his|her|its|your) "


@dataclass(frozen=True)
class Said:
    type: str
    by: str
    word: str
    room_of: bool = False


@code_ran.memo()
def table():
    with open(WORDS, encoding="utf-8") as handle:
        return json.load(handle)


def buildings():
    return {*table()["types"], RUIN}


@code_ran.memo()
def nouns():
    held = table()
    groups = [("type", kind, words) for kind, words in held["types"].items()] + [("apart", kind, words) for kind, words in held["apart"].items()]
    return [(group, kind, re.compile(r"\b(?:%s)\b" % "|".join(words))) for group, kind, words in groups]


@code_ran.memo()
def turns():
    held = table()
    return re.compile(r"(?<![\w-])(?:(%s)|%s)\b" % ("|".join(held["room_turns"]), "|".join(held["turns"])))


@code_ran.memo()
def subject():
    held = table()
    return re.compile(r"\b(?:%s) (?:%s)?((?:[\w'-]+,? ){0,%d}[\w'-]+)" % ("|".join(held["stands_in"]), ARTICLES, held["between"]))


def last_noun(text):
    found = [(at.end(), at.end() - at.start(), group, kind, at[0]) for group, kind, pattern in nouns() for at in pattern.finditer(text)]
    return max(found)[2:] if found else NOTHING


def parts_of(name):
    low = re.sub(r"^%s" % ARTICLES, "", name.strip().lower())
    lead = re.match(r"(?:%s) %s?" % ("|".join(table()["leads"]), ARTICLES), low)
    inner = low[lead.end():] if lead and last_noun(low)[1] != "below" else low
    turn = turns().search(inner)
    return (inner[:turn.start()], inner[turn.end():] if turn[1] else "") if turn else (inner, "")


def of_name(name):
    head, whole = parts_of(name)
    said, beyond = last_noun(head), last_noun(whole)
    if said[1] == ROOM and beyond[0] == "type":
        return Said(beyond[1], "name", beyond[2], room_of=True)
    group, kind, word = said if said[0] else last_noun(name.lower())
    return Said(kind, "name", word) if group else None


def first_sentence(description):
    return SENTENCE.split(" ".join(description.lower().split()), maxsplit=1)[0]


def of_description(description):
    for at in subject().finditer(first_sentence(description)):
        words = at[1].split()
        for end in range(1, len(words) + 1):
            group, kind, word = last_noun(" ".join(words[:end]))
            if group:
                return Said(kind, "description", word)
    return None


def kind_of(said):
    return table()["builds"].get(said.type, said.type) if said.type in buildings() else ""


def is_house(said, terrains):
    return said.type in {*buildings(), ROOM, UNDECIDED} and not set(terrains) <= set(table()["no_house_on"])


def in_a_tent(rooms):
    tent, within = (re.compile(r"\b%s\b" % table()[word]) for word in ("tent", "in_tent"))
    return next((found[0] for name, description in rooms
                 for pattern, text in ((tent, name.lower()), (tent, first_sentence(description)), (within, " ".join(description.lower().split())))
                 if (found := pattern.search(text))), "")


def decided(keys):
    return next((Said(table()["decided"][key]["type"], "decided", key) for key in keys if key in table()["decided"]), None)


def open_by_hand(keys):
    return next((Said(OPEN, "decided", key) for key in keys if key in (table().get("open") or {})), None)


def type_of(rooms, ruined=False, keys=()):
    if said := open_by_hand(keys):
        return said
    if said := decided(keys):
        return said
    if tent := in_a_tent(rooms):
        return Said(OPEN, "name" if any(tent in name.lower() for name, _ in rooms) else "description", tent)
    if ruined:
        return Said(RUIN, "name", RUIN)
    types = table()["types"]
    named = [said for said in (of_name(name) for name, _ in rooms) if said]
    described = [said for said in (of_description(description) for _, description in rooms) if said]
    roomy = any(said.type == ROOM for said in named)
    for answers, wanted in ((named, lambda said: said.type in types), (named, lambda said: not roomy),
                            (described, lambda said: said.type in types), (named + described, lambda said: True)):
        said = next(filter(wanted, answers), None)
        if said:
            return replace(said, room_of=said.room_of or (answers is described and bool(named)))
    return Said(UNDECIDED, "", "")
