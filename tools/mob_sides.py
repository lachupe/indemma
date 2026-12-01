#!/usr/bin/env python3
"""Writes whose side each mob is on, what it is, and whom its anger brings, into data/mobs/mobs.json.

The Indemma client's friend guard has to know whether an NPC is a friend, a guard whose crowd must
not be roused, or a shopkeeper. MUME says none of that of an NPC, so it is filled in here from what
is known, and a field that cannot be known is left out rather than guessed. Per mob, at the top
level beside "names" and "room":

    side           "free", "shadow" or "neutral": whose side of MUME's war the mob is on
    race           a lower-case word: orc, troll, man, elf, dwarf, hobbit, wolf, spider, plant, ...
    aggro_group    a kebab-case id of the crowd its anger brings (a town's guards, a garrison)
    do_not_anger   true for a guard, shopkeeper, guildmaster, innkeeper... whose anger costs a
                   player of the mob's own side; absent when false
    mount          true for a creature a player can lead and ride (a horse, pony, mule, donkey sold
                   or kept as one); absent when false. From the mobs.yml flag "mount" or a hand line;
                   never from a word rule, so that a wild or young horse is not made one by its name
                   (FEAT.58 decision 9: the details dialog offers Lead and Ride on a mount)

and under the mob's "sources" a key "sides" saying how each field present was known:

    hand    a line in data/mobs/sides_hand.json "mobs" (it wins over everything, and says why)
    wiki    the wiki's kind code and family (TRO, ORC, GIA, UND win outright; PLA, SPI, ANI, ... name
            only a class, which a word rule may make more exact -- an ent, a wolf, a wight -- and
            which stands when no word rule says more)
    flags   mobs.yml flags: shop, guild and rent make a mob whose anger is costly (do_not_anger);
            mount makes a mount
    name    a word rule in data/mobs/sides_hand.json "rules", applied to the words of the mob's
            name, in order, the first that fits deciding each field
    logs    the user's old logs; kept in sides_hand.json as a hand line citing file:line, so a mob
            by "logs" is one whose hand line says so ("how": "logs")

Order per field: hand mob line, wiki, flags, word rules, then the wiki's class as a last resort.
The top level also gets "aggro_groups": the groups the mobs use, as {"label", "side"} (the labels
are shown to the player as the reason not to attack).

A rule in the hand file reads {"words": [...], "with": [...], "not": [...], "race": ..., "side": ...,
"aggro_group": ..., "do_not_anger": true, "if_race": [...], "requires_side": true, "note": "..."};
words match whole words of the name (hyphens count as spaces, accents as written) and one must be
there; if "with" is given one of those must be there too, and none of "not"; "in_room" lets the mob's
room lines (what MUME prints of it) count as part of the name. "if_race" holds the rule
to mobs of those races, "requires_side" to mobs whose side is known and not neutral. The wiki's
defence column ("NORM ELF", "NORM TRO GIA") also gives a race, and a side for elves, dwarves,
hobbits, trolls and orcs.

The tool reads and writes the mobs file only where it owns something: the five fields,
sources.sides and the top-level aggro_groups. Run it again and nothing changes. tools/import_mobs.py
calls apply() at the end of a build, so a re-import keeps the fields.

    python3 tools/mob_sides.py              # data/mobs/mobs.json with data/mobs/sides_hand.json
    python3 tools/mob_sides.py --check      # print the summary, write nothing
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MOBS = os.path.join(HERE, "..", "data", "mobs", "mobs.json")
HAND = os.path.join(HERE, "..", "data", "mobs", "sides_hand.json")

FIELDS = ("side", "race", "aggro_group", "do_not_anger", "mount")
SIDES = ("free", "shadow", "neutral")
HOWS = ("hand", "wiki", "flags", "name", "logs")
FLAG_DO_NOT_ANGER = ("shop", "guild", "rent")
FLAG_MOUNT = "mount"

# The wiki's codes after a level. These name the thing exactly, and win over a word rule.
WIKI_RACE = {"TRO": "troll", "ORC": "orc", "GIA": "giant", "DRA": "dragon", "DRAGON": "dragon", "UND": "undead"}
WIKI_SIDE = {"TRO": "shadow", "ORC": "shadow"}
# The wiki's defence column names the race a mob defends as ("NORM ELF", "NORM TRO GIA"); the first of
# these, in this order, is taken. MAN says a man and no more, so it gives a race and no side.
WIKI_DEFENCE_RACE = (("TRO", "troll"), ("ORC", "orc"), ("ELF", "elf"), ("DWA", "dwarf"), ("HOB", "hobbit"),
                     ("MAN", "man"))
WIKI_DEFENCE_SIDE = {"TRO": "shadow", "ORC": "shadow", "ELF": "free", "DWA": "free", "HOB": "free"}
# These name only a class. A word rule may be more exact, and the class stands when none is.
WIKI_CLASS_RACE = {"PLA": "plant", "ROO": "plant", "SPI": "spirit", "ANI": "animal", "MULT": "animal",
                   "BIRD": "bird", "SNAKE": "snake", "FLY-IN": "animal"}
WIKI_CLASS_FAMILY = {"undead": "undead", "plants and ents": "plant", "animals": "animal"}
WIKI_CLASS_SIDE = {"plant": "neutral", "spirit": "neutral", "undead": "neutral", "animal": "neutral",
                   "bird": "neutral", "snake": "neutral"}


def words_of(text: str) -> str:
    """Lower-case words, anything that is not a letter or digit counted as a space, one space
    between, and a space at each end so that a word is found whole."""
    return " " + " ".join(re.sub(r"[^\w]+", " ", text.lower().replace("_", " ")).split()) + " "


def mob_text(key: str, mob: dict) -> str:
    """The words of the mob's name. A key "line:<in-room line>" is a whole sentence with the creature
    at its head, so only its first seven words count: "a hobbit fishtrader loudly advertises his fresh
    fish here" is a hobbit, not a fish."""
    if key.startswith("line:"):
        return " " + " ".join(words_of(key[5:]).split()[:7]) + " "
    return words_of(" ".join([key] + list(mob.get("names", []))))


def rule_matches(rule: dict, text: str, room: str = " ", key: str = "") -> bool:
    """Whether a rule's words fit the name `text`; with "in_room" the mob's room lines count too, and
    "key_not" names words that must not be in the key itself ("Dori the armourer" is somebody's name)."""
    if any(words_of(word) in words_of(key) for word in rule.get("key_not", []) if word.strip()):
        return False
    if rule.get("in_room"):
        text = text + room.lstrip()
    wanted = [words_of(word) for word in rule.get("words", []) if word.strip()]
    if wanted and not any(word in text for word in wanted):
        return False
    if not wanted and not rule.get("if_race"):
        return False
    also = [words_of(word) for word in rule.get("with", []) if word.strip()]
    if also and not any(word in text for word in also):
        return False
    return not any(words_of(word) in text for word in rule.get("not", []) if word.strip())


def wiki_kinds(mob: dict) -> tuple[list[str], list[str]]:
    """The kind codes and the families the wiki's stat tables give this mob."""
    codes, families = [], []
    for source in ("wiki", "wiki:raise dead"):
        for facts in mob.get("sources", {}).get(source, []):
            if facts.get("kind_code"):
                codes.append(str(facts["kind_code"]))
            if facts.get("family"):
                families.append(str(facts["family"]).lower())
    return codes, families


def flags_of(mob: dict) -> set[str]:
    found: set[str] = set()
    for facts in mob.get("sources", {}).get("mobs.yml", []):
        found.update(facts.get("flags", []))
    return found


def wiki_defence(mob: dict) -> str | None:
    """The race code the wiki's defence column gives ("NORM ELF" is ELF), or None."""
    tokens: set[str] = set()
    for source in ("wiki", "wiki:raise dead"):
        for facts in mob.get("sources", {}).get(source, []):
            tokens.update(re.findall(r"[A-Z]+", str(facts.get("defenses", ""))))
    return next((code for code, _ in WIKI_DEFENCE_RACE if code in tokens), None)


def wiki_race(mob: dict) -> tuple[str | None, str | None]:
    """(exact race, class race) the wiki gives: the first says what it is, the second only the kind."""
    codes, families = wiki_kinds(mob)
    exact = next((WIKI_RACE[code] for code in codes if code in WIKI_RACE), None)
    defence = wiki_defence(mob)
    if exact is None and defence:
        exact = dict(WIKI_DEFENCE_RACE)[defence]
    if "undead" in families:
        klass = "undead"
    else:
        klass = next((WIKI_CLASS_RACE[code] for code in codes if code in WIKI_CLASS_RACE), None)
        if klass is None and defence == "ANI":
            klass = "animal"
        if klass is None:
            klass = next((WIKI_CLASS_FAMILY[family] for family in families if family in WIKI_CLASS_FAMILY), None)
    return exact, klass


def decide(key: str, mob: dict, hand: dict) -> dict:
    """The fields for one mob, as {field: (value, how)}; a field that cannot be known is not there."""
    line = hand.get("mobs", {}).get(key, {})
    text = mob_text(key, mob)
    lines = list(mob.get("room", []))
    for seen in mob.get("sources", {}).get("seen", []):
        lines.extend(seen.get("room", []) if isinstance(seen, dict) else [])
    room = words_of(" ".join(lines))
    out: dict = {}

    def settle(field: str, candidates) -> None:
        if field in line:
            if line[field] is not None and line[field] is not False:
                how = line.get("how")
                how = how.get(field) if isinstance(how, dict) else how
                out[field] = (line[field], how if how in HOWS else "hand")
            return
        for value, how in candidates():
            if value is not None:
                out[field] = (value, how)
                return

    def by_rules(field: str):
        def candidates():
            for rule in hand.get("rules", []):
                if field not in rule or not rule_matches(rule, text, room, key):
                    continue
                if rule.get("if_race") and (out.get("race", (None,))[0] not in rule["if_race"]):
                    continue
                if rule.get("requires_side") and out.get("side", (None,))[0] in (None, "neutral"):
                    continue
                yield rule[field], "name"
        return candidates

    exact, klass = wiki_race(mob)
    settle("race", lambda: [(exact, "wiki"), *by_rules("race")(), (klass, "wiki")])
    codes, _ = wiki_kinds(mob)
    side_exact = next((WIKI_SIDE[code] for code in codes if code in WIKI_SIDE), None) \
        or WIKI_DEFENCE_SIDE.get(wiki_defence(mob) or "")
    settle("side", lambda: [(side_exact, "wiki"), *by_rules("side")(),
                            (WIKI_CLASS_SIDE.get(out.get("race", ("",))[0]) if out.get("race", ("", ""))[1] == "wiki" else None, "wiki")])
    settle("aggro_group", by_rules("aggro_group"))
    flagged = bool(flags_of(mob) & set(FLAG_DO_NOT_ANGER))
    settle("do_not_anger", lambda: [(True if flagged else None, "flags"), *by_rules("do_not_anger")()])
    if out.get("do_not_anger", (None,))[0] is not True:
        out.pop("do_not_anger", None)
    settle("mount", lambda: [(True if FLAG_MOUNT in flags_of(mob) else None, "flags")])
    if out.get("mount", (None,))[0] is not True:
        out.pop("mount", None)
    return out


def apply(data: dict, hand: dict) -> dict:
    """Writes the five fields, sources.sides and aggro_groups into `data`, taking away what an
    earlier run wrote first. Returns the summary: counts by side, race, group and how."""
    used: set[str] = set()
    for key, mob in data["mobs"].items():
        for field in FIELDS:
            mob.pop(field, None)
        sources = mob.get("sources", {})
        sources.pop("sides", None)
        got = decide(key, mob, hand)
        how = {}
        for field in FIELDS:
            if field in got:
                mob[field] = got[field][0]
                how[field] = got[field][1]
        if "aggro_group" in mob:
            used.add(mob["aggro_group"])
        if how:
            mob.setdefault("sources", {})["sides"] = how
    groups = hand.get("groups", {})
    data["aggro_groups"] = {name: {"label": groups[name]["label"], "side": groups[name]["side"]}
                            for name in sorted(used) if name in groups}
    data.setdefault("sources", {})["sides"] = {
        "note": "side, race, aggro_group, do_not_anger and mount per mob: tools/mob_sides.py from data/mobs/sides_hand.json, "
                "the wiki's kind codes and the mobs.yml flags; kept by hand, never by the client"}
    return summary(data)


def summary(data: dict) -> dict:
    mobs = data["mobs"].values()
    count = lambda field: sorted(_tally(m[field] for m in mobs if field in m).items(), key=lambda item: -item[1])
    return {
        "mobs": len(data["mobs"]),
        "side": dict(count("side")),
        "race": dict(count("race")),
        "aggro_group": dict(count("aggro_group")),
        "do_not_anger": sum(1 for m in mobs if m.get("do_not_anger")),
        "mount": sum(1 for m in mobs if m.get("mount")),
        "no_side": sum(1 for m in mobs if "side" not in m),
        "no_race": sum(1 for m in mobs if "race" not in m),
        "how": {field: dict(_tally(m.get("sources", {}).get("sides", {})[field] for m in mobs
                                   if field in m.get("sources", {}).get("sides", {})))
                for field in FIELDS},
    }


def _tally(values) -> dict:
    counted: dict = {}
    for value in values:
        counted[value] = counted.get(value, 0) + 1
    return counted


def load_hand(path: str = HAND) -> dict:
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def dump(data: dict) -> str:
    """The file's own layout, as tools/import_mobs.py writes it."""
    return json.dumps(data, indent=1, sort_keys=True, ensure_ascii=False) + "\n"


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("--mobs", default=MOBS)
    parser.add_argument("--hand", default=HAND)
    parser.add_argument("--check", action="store_true", help="print the summary, write nothing")
    args = parser.parse_args(argv)
    with open(args.mobs, encoding="utf-8") as handle:
        data = json.load(handle)
    result = apply(data, load_hand(args.hand))
    if not args.check:
        pending = args.mobs + ".tmp"
        with open(pending, "w", encoding="utf-8") as handle:
            handle.write(dump(data))
        os.replace(pending, args.mobs)
    print("%d mobs: side %s (none: %d); race none: %d; do_not_anger %d; mount %d" % (
        result["mobs"], result["side"], result["no_side"], result["no_race"], result["do_not_anger"], result["mount"]))
    print("aggro_group:", result["aggro_group"])
    print("race:", result["race"])
    print("how:", result["how"])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
