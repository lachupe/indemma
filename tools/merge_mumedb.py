#!/usr/bin/env python3
"""Merges the MumeDB archive (data/imports/mumedb) into the mob database and the item stats.

MumeDB (https://mumedb.org) files what players saw when they cast divination on a mob or identify on an item,
with what examining and considering it showed and what the mob had on. tools/import_mumedb.py fetches the site
into a local archive; this tool reads that archive alone, never the network, and writes:

- data/mobs/mobs.json: a source "mumedb" in each mob's "sources", one record per MumeDB page: the level and kind,
  the attack, dodge and parry ratings (as the wiki's two-letter codes), the alignment (the wiki's word for MUME's
  phrase, the phrase itself and the good, neutral or evil filter MumeDB lists the mob under), the attack and
  defence aspects, the description, and "gear": what it had on, slot by slot, each item with its condition and
  the key it is filed under in item_stats.json where it is there. A mob MumeDB has and the file has not is added.
- data/items/item_stats.json: a block "mumedb" in each item's entry: the identify (type, flags, wield, combat
  numbers, absorption, affects, weight, value, keywords, the sentences no field takes), what considering it
  showed, the catalog rows it is listed in, and its picture. MumeDB comes first (the user, 2026-10-04: "I would
  use mumedb over faine, where possible"): an item only MumeDB has gets an entry of its own whose fields are the
  identify's, and an item Faine or the wiki has keeps its name, kind, slot, notes and variants but takes the
  identify's numbers wherever there are some ("source": "mumedb", basis "as_identified" for a weapon); the
  earlier source's differing values sit beside them under "other.faine" (or "other.wiki"), with the basis they
  are on, and "mumedb.replaced" holds what was there so that the next run starts from it again.
- data/items/items.json: what examining each item showed, as ItemDatabase files a copy from MumeDB ("with":
  "mumedb", its page as "source"); an item this client examined itself keeps its own.
- assets/items/pictures/: the item pictures, cut down from the archive's 1024x1536 to the card's size. An entry
  with a picture names it in "picture" (a res:// path), with "picture_alt", MumeDB's words for it.

tools/import_mobs.py and tools/import_item_stats.py call apply_mobs() and apply_items() before they write, so a
re-import keeps all of this. The tool replaces only its own part: running it twice changes nothing. So a field added
by hand to an entry whose source is mumedb, or to a mumedb block, is lost on the next run: put it elsewhere.

    python3 tools/merge_mumedb.py              # both files, and the pictures
    python3 tools/merge_mumedb.py --report     # also print what the parsers could not place

Standard library only, but cutting the pictures down needs Pillow; without it they are left as they are.
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import sys
from html import unescape

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
import mob_sides  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ARCHIVE = os.path.join(ROOT, "data", "imports", "mumedb")
MOBS = os.path.join(ROOT, "data", "mobs", "mobs.json")
ITEM_STATS = os.path.join(ROOT, "data", "items", "item_stats.json")
ITEMS = os.path.join(ROOT, "data", "items", "items.json")
PICTURES = os.path.join(ROOT, "assets", "items", "pictures")
PICTURES_RES = "res://assets/items/pictures/"
PICTURE_SIZE = (256, 384)   # the archive's are 1024x1536; the card draws them at most this big
SOURCE = "mumedb"
ARTICLES = ("a ", "an ", "the ", "some ")

# -- Words ------------------------------------------------------------------------------------------------------

UNITS = {"zero": 0, "no": 0, "a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6,
         "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14,
         "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19}
TENS = {"twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90}


def words_to_number(text: str) -> int | None:
    """MUME's numbers in words: "forty-five", "one hundred and twenty", "two thousand three hundred", or digits."""
    text = text.strip().lower()
    if re.fullmatch(r"-?\d+", text):
        return int(text)
    total, current, seen = 0, 0, False
    for word in re.split(r"[\s-]+", text):
        if word in ("and", ""):
            continue
        if word in UNITS:
            current += UNITS[word]
        elif word in TENS:
            current += TENS[word]
        elif word == "hundred":
            current = max(current, 1) * 100
        elif word == "thousand":
            total += max(current, 1) * 1000
            current = 0
        else:
            return None
        seen = True
    return total + current if seen else None


OUNCES = {"stone": 224.0, "stones": 224.0, "pound": 16.0, "pounds": 16.0, "ounce": 1.0, "ounces": 1.0, "dram": 1.0 / 16, "drams": 1.0 / 16}
_MEASURE = re.compile(r"([a-z -]+?|\d+) (stones?|pounds?|ounces?|drams?)\b")


def parse_weight(text: str) -> float | None:
    """ "one pound and eleven ounces" -> 27.0 ounces; None for words that are not an exact weight."""
    total, found = 0.0, False
    for amount, unit in _MEASURE.findall(text.lower()):
        amount = re.sub(r"^(?:and|,)\s+", "", amount.strip(" ,"))
        number = words_to_number(amount)
        if number is None:
            return None
        total += number * OUNCES[unit]
        found = True
    return round(total, 4) if found else None


_COIN = re.compile(r"([a-z -]+?|\d+) (lauren|celeb|busc|gold|silver|copper)\b")


def parse_value(text: str) -> list[list] | None:
    """ "fifteen celeb" -> [[15, "celeb"]]; "two lauren, two celeb, and fifty busc" -> each coin in order."""
    coins = []
    for amount, coin in _COIN.findall(text.lower()):
        amount = re.sub(r"^(?:and)\s+", "", amount.strip(" ,"))
        number = words_to_number(amount)
        if number is None:
            return None
        coins.append([number, coin])
    return coins or None


def value_words(coins: list[list]) -> str:
    return ", ".join("%d %s" % (amount, coin) for amount, coin in coins)


def number_of(text: str):
    value = float(text)
    return int(value) if value == int(value) and "." not in text else value


def key_of(name: str) -> str:
    """MobDatabase.key_of and ItemDatabase.item_key: spaces collapsed, lower case, trailing . and ! dropped, one
    leading article dropped."""
    text = " ".join(name.replace("*", " ").split()).lower()
    while text.endswith(".") or text.endswith("!"):
        text = text[:-1]
    for article in ARTICLES:
        if text.startswith(article):
            text = text[len(article):]
            break
    return text.strip()


def without_article(name: str) -> str:
    for article in ARTICLES:
        if name.lower().startswith(article):
            return name[len(article):].strip()
    return name.strip()


def match_key(name: str) -> str:
    """import_item_stats.match_key: punctuation, "pair of" and "chainmail"/"chain mail" out of the way."""
    text = key_of(name).replace("'", "").replace("’", "").replace("chainmail", "chain mail")
    return " ".join(w for w in re.sub(r"[^a-z0-9]+", " ", text).split() if w not in ("a", "an", "the", "pair", "of"))


def lines_of(text: str | None) -> list[str]:
    """A section's lines as MUME printed them: the archive doubles each break; a line MUME wrapped mid-sentence
    (it wraps at about 120 columns) is joined to the one before."""
    out: list[str] = []
    for raw in (text or "").split("\n"):
        line = " ".join(raw.split())
        if not line:
            continue
        if out and not re.search(r"[.!?:;)\]\"']$", out[-1]) and (line[0].islower() or out[-1].endswith(",")):
            out[-1] += " " + line
        else:
            out.append(line)
    return out


def sentences_of(lines: list[str]) -> list[str]:
    found = []
    for line in lines:
        found.extend(s.strip() for s in re.split(r"(?<=[.!?])\s+(?=[A-Z])", line) if s.strip())
    return found


def description_of(text: str | None) -> str:
    """An examine section kept as MUME printed it, its single line breaks restored."""
    return "\n".join(" ".join(line.split()) for line in (text or "").split("\n") if line.strip())


def section(record: dict, title: str) -> str | None:
    for part in record.get("sections", []):
        if part.get("title") == title:
            return part.get("text")
    return None


def read_jsonl(path: str) -> list[dict]:
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return [json.loads(line) for line in handle if line.strip()]


def updated_day(record: dict) -> str:
    return str(record.get("updated_at") or "")[:10]

# -- Mobs -------------------------------------------------------------------------------------------------------

# Divination's words for a rating, as the wiki's two-letter codes (mobs.json's "ratings"); a word not here is
# kept as written.
RATING_CODES = {"no": "NO", "an awful": "AW", "a very bad": "VB", "a bad": "BA", "a poor": "PO", "an average": "AV",
                "a fair": "FA", "a good": "GO", "a very good": "VG", "a superb": "SP"}
# MUME's alignment phrases, as the wiki's alignment column words them.
ALIGNMENTS = [
    ("balanced individual with little concern for good or evil", "Balanced"),
    ("well-meaning person, always glad to help friends", "Well-meaning"),
    ("firm believer in the values of Right and Wrong", "Believer"),
    ("finds a form of beauty in others' pains", "Beauty"),
    ("sent to Arda to free it from the sorrows", "Sent"),
    ("evil and could be a decent follower of Sauron", "Evil"),
]
# MumeDB's mob filters, by catalog key.
ALIGNMENT_FILTERS = {"mobs_good": "good", "mobs_neutral": "neutral", "mobs_evil": "evil"}
SEXES = {"he": "male", "she": "female", "it": "neuter"}
CONDITIONS = ("flawless", "well-maintained", "satisfactory", "used", "worn", "neglected", "marred", "worn out",
              "deteriorating", "dented", "ragged", "tattered", "battered", "rusted", "cracked", "broken")

_LEVEL = re.compile(r"^Arcane magic reveals that .+ is a level (\d+) (.+?)\.$")
_BONUS = re.compile(r"^(?:He|She|It) has (.+?) offensive bonus, (.+?) dodging bonus, and (.+?) parrying bonus\.$")
_ASPECTS = re.compile(r"^(He|She|It) has the (.+?) (attack|defense) aspects?\.$")
_ALIGN = re.compile(r"^(He|She|It) (?:is|finds|must) (.+)\.$")
_GEAR = re.compile(r"^<([^>]+)>\s+(.+)$")
_MOVED = re.compile(r"\b(?:leaves|arrives from|has arrived from|flies|swims) \w+\.$")


def rating_code(words: str) -> str:
    return RATING_CODES.get(words.strip(), words.strip())


def split_aspects(text: str) -> list[str]:
    return [part.strip() for part in re.split(r",\s*(?:and\s+)?|\s+and\s+", text) if part.strip()]


def parse_divination(text: str | None, name: str) -> tuple[dict, list[str]]:
    facts: dict = {}
    left: list[str] = []
    for line in lines_of(text):
        if m := _LEVEL.match(line):
            facts["level"] = m.group(1)
            facts["kind"] = m.group(2).lower()
        elif m := _BONUS.match(line):
            facts["ob"], facts["db"], facts["pb"] = (rating_code(m.group(i)) for i in (1, 2, 3))
        elif m := _ASPECTS.match(line):
            facts["sex"] = SEXES[m.group(1).lower()]
            facts["attacks" if m.group(3) == "attack" else "defenses"] = split_aspects(m.group(2))
        elif (m := _ALIGN.match(line)) and any(phrase in line for phrase, _ in ALIGNMENTS):
            facts["sex"] = SEXES[m.group(1).lower()]
            facts["alignment"] = next(word for phrase, word in ALIGNMENTS if phrase in line)
            facts["alignment_words"] = re.sub(r"^(?:is|must have been) ", "", m.group(2))
        elif _MOVED.search(line) and line.lower().startswith(name.lower()):
            continue   # the mob walked off while it was being divined
        else:
            left.append(line)
    return facts, left


def parse_gear(text: str | None, stats_keys: dict[str, str]) -> tuple[list[dict] | None, list[str]]:
    """The mob's gear, slot by slot; [] for "No gear is equipped.", None where MumeDB has no gear text."""
    gear: list[dict] = []
    left: list[str] = []
    known = False
    for line in lines_of(text):
        if line == "No gear is equipped.":
            known = True
        elif line == "No gear text available.":
            continue
        elif line.endswith(" is using:"):
            known = True
        elif m := _GEAR.match(line):
            known = True
            piece: dict = {"slot": m.group(1).strip()}
            item, *flags = [part.strip() for part in m.group(2).split(";")]
            cond = re.search(r"\s*\(([^()]+)\)$", item)
            if cond and cond.group(1).strip().lower() in CONDITIONS:
                piece["condition"] = cond.group(1).strip()
                item = item[:cond.start()].strip()
            piece["item"] = item
            if flags:
                piece["flags"] = flags   # what MUME adds after the name: "it glows blue", "it is lit"
            contents = re.search(r" with (an? .+)$", item)
            if contents:
                piece["contents"] = contents.group(1)
            key = gear_key(item, stats_keys)
            if key:
                piece["key"] = key
            gear.append(piece)
        else:
            left.append(line)
    return (gear if known else None), left


# Words MUME puts before an item's name for the state it is in, not part of the item's own name: "a lit lantern".
ITEM_STATES = ("lit", "unlit", "burning", "empty", "full")


def gear_names(item: str) -> list[str]:
    """The names a piece of gear may be filed under, most exact first: as written; without a state word ("a lit
    lantern" is a lantern); without what it holds ("a weapon sheath with a dagger" is a weapon sheath)."""
    names = [item]
    plain = re.sub(r"^((?:an?|the|some) )?(?:%s) " % "|".join(ITEM_STATES), lambda m: m.group(1) or "", item)
    names.append(plain)
    for name in list(names):
        if " with " in name:
            names.append(name.split(" with ", 1)[0])
    return list(dict.fromkeys(names))


def gear_key(item: str, stats_keys: dict[str, str]) -> str | None:
    for name in gear_names(item):
        key = stats_keys.get(key_of(name)) or stats_keys.get("~" + match_key(name))
        if key:
            return key
    return None


def strip_condition(lines: list[str], name: str) -> list[str]:
    """An examine ends with how hurt the mob looks, which says nothing of the mob."""
    if lines and lines[-1].lower().startswith(name.lower()) and re.search(
            r"condition|wounds|scratch|hurt|bleeding|bruises", lines[-1]):
        return lines[:-1]
    return lines


def mob_record(record: dict, filters: list[str], stats_keys: dict[str, str]) -> tuple[dict, list[str]]:
    name = record["name"]
    facts: dict = {"url": record["url"], "updated": updated_day(record), "name": name}
    div, left = parse_divination(section(record, "Divination"), name)
    facts.update(div)
    alignment = [ALIGNMENT_FILTERS[f] for f in filters if f in ALIGNMENT_FILTERS]
    if alignment:
        facts["alignment_class"] = alignment[0]
    examine = strip_condition(description_of(section(record, "Examine")).split("\n"), name)
    if any(line.strip() for line in examine):
        facts["description"] = "\n".join(examine)
    gear, gear_left = parse_gear(section(record, "Gear"), stats_keys)
    if gear is not None:
        facts["gear"] = gear
    notes = left + gear_left
    if notes:
        facts["notes"] = notes
    return facts, notes


def mob_records(archive: str, stats_keys: dict[str, str]) -> tuple[dict[str, list[dict]], list[str]]:
    """Every MumeDB mob record, by mobs.json key; two pages under one key (two dwarven captains) stay two."""
    memberships = (store_paths.read_json(os.path.join(archive, "memberships.json"), missing_ok=True, default={}) or {}).get("mobs", {})
    out: dict[str, list[dict]] = {}
    unplaced: list[str] = []
    for record in read_jsonl(os.path.join(archive, "mobs.jsonl.gz")):
        facts, notes = mob_record(record, memberships.get(record["url"], []), stats_keys)
        out.setdefault(key_of(record["name"]), []).append(facts)
        unplaced.extend("%s: %s" % (record["name"], note) for note in notes)
    for key in out:
        out[key].sort(key=lambda facts: facts["url"])
    return out, unplaced


def apply_mobs(data: dict, archive: str = ARCHIVE, stats_keys: dict[str, str] | None = None) -> int:
    """Puts MumeDB's records into a mobs.json document as the source "mumedb", replacing what an earlier run put
    there. Returns how many mobs it gave a record."""
    path = os.path.join(archive, "mobs.jsonl.gz")
    if not os.path.exists(path):
        return 0
    if stats_keys is None:
        stats_keys = item_keys(store_paths.read_json(ITEM_STATS, missing_ok=True, default={}) or {})
    records, _ = mob_records(archive, stats_keys)
    mobs = data.setdefault("mobs", {})
    for entry in mobs.values():
        entry.get("sources", {}).pop(SOURCE, None)
    for key, facts in records.items():
        entry = mobs.setdefault(key, {"names": [], "room": [], "sources": {}})
        entry.setdefault("sources", {})[SOURCE] = facts
        for record in facts:
            if record["name"] not in entry.setdefault("names", []):
                entry["names"].append(record["name"])
        entry.setdefault("room", [])
    # A mob only MumeDB had, and has no more, leaves nothing behind.
    for key in [k for k, e in mobs.items() if not e.get("sources") and not e.get("room") and "model" not in e
                and set(e.get("names", [])) <= {f["name"] for f in records.get(k, [])}]:
        del mobs[key]
    data["mobs"] = dict(sorted(mobs.items()))
    meta = store_paths.read_json(os.path.join(archive, "manifest.json"), missing_ok=True, default={}) or {}
    data.setdefault("sources", {})[SOURCE] = {
        "note": "divination, examine and gear as players filed them on MumeDB: level, kind, ratings, alignment, "
                "aspects, description and the gear the mob had on (gear[].key is the item's key in "
                "data/items/item_stats.json); tools/merge_mumedb.py from data/imports/mumedb",
        "read": str(meta.get("retrieved_at_utc", ""))[:10],
        "url": "https://mumedb.org/mobs/",
    }
    ratings = data.get("ratings")
    if isinstance(ratings, dict):   # divination writes these words out, so they are no longer inferred
        ratings["SP"] = "superb"
        ratings["NO"] = "none"
    return len(records)

# -- Items ------------------------------------------------------------------------------------------------------

# Words identify puts before an item's kind ("an enchanted, unsellable, and anti-summoning object").
ITEM_FLAGS = ("magic", "enchanted", "unsellable", "anti-summoning", "anti-evil", "anti-good", "anti-neutral",
              "contaminated", "closeable", "cursed", "glowing", "humming", "invisible", "evil", "good", "blessed")
# MumeDB's catalog tables: the slot an equipment table is, in item_stats.json's words.
CATALOG_SLOTS = {"equipment_head": "Head", "equipment_neck": "Neck", "equipment_chest": "Body",
                 "equipment_back": "About body", "equipment_arms": "Arms", "equipment_hands": "Hands",
                 "equipment_legs": "Legs", "equipment_feet": "Feet", "equipment_belt": "Belts",
                 "weapons_shields": "Shields", "weapons_bucklers": "Bucklers"}
# Identify's names for what an item changes, and the stat field each is where the card shows it.
AFFECT_FIELDS = {"offensive bonus": "ob", "defensive bonus": "db", "parry bonus": "pb"}
# Sentences consider gives that say how the item suits the one considering it, not the item.
OBSERVER = re.compile(r"\bfor you\b|\byou need\b|\bfits? you\b|\bto wear\.$|^If you could only|^No consider text")
# The numbers identify and Faine's lists share, compared where both are on one basis.
COMPARED = ("ob", "db", "pb", "damage", "delay_pct", "abs", "max_abs")

_WEIGHT_VALUE = re.compile(r"^(?:It|They) weighs? (.+?)(?:,? and (?:it is|they are) worth about(.*))?\.?$")
_KEYWORDS = re.compile(r"^(?:Its|Their) keywords? (?:are|is) (.+?)\.?$")
_IS = re.compile(r"^(?:It is|They are) (.+?)\.$")
_COMBAT = re.compile(r"^(?:(One|Two)-handed )?[Oo]ffensive bonus")
_FIELD = re.compile(r"(offensive bonus|parry bonus|damage multiplier|damage|delay) (-?\d+(?:\.\d+)?)")
_ABSORB = re.compile(r"^(?:It|They) absorbs? (\d+)% of damage points(?:, up to (\d+))?\.$")
_PARRY = re.compile(r"^Its parry bonus is (-?\d+)\.$")
_CAN_WIELD = re.compile(r"^(?:It|They) (can be wielded .+?)\.$")
# Lines the archive caught that are not about the item: someone acting in the room while it was identified.
NOISE = ("Parer nods solemnly.",)
_AFFECT = re.compile(r"^(?:It|They) (?:increases?|decreases?) ")
_CHANGE = re.compile(r"(?:(increases?|decreases?) )?([a-z ]+?) by ([a-z -]+|\d+)")


def split_list(text: str) -> list[str]:
    return [part.strip() for part in re.split(r",\s*(?:and\s+)?|\s+and\s+", text) if part.strip()]


def item_kind(phrase: str) -> tuple[list[str], str]:
    """ "an enchanted, unsellable, and anti-summoning object" -> (["enchanted", "unsellable", "anti-summoning"],
    "object"); "pieces of metal plate mail armour" -> ([], "metal plate mail armour")."""
    text = re.sub(r"^(?:an?|the)\s+", "", phrase.strip())
    flags = []
    while True:
        m = re.match(r"([a-z-]+)(?:,?\s+and\s+|,\s+|\s+)", text)
        if not m or m.group(1) not in ITEM_FLAGS:
            break
        flags.append(m.group(1))
        text = text[m.end():]
    text = re.sub(r"^(?:pieces? of)\s+", "", text)
    text = {"plants": "plant", "potions": "potion", "keys": "key", "sheaths": "sheath", "belts": "belt", "objects": "object"}.get(text, text)
    return flags, text


def parse_identify(text: str | None) -> tuple[dict, list[str]]:
    facts: dict = {}
    notes: list[str] = []
    for sentence in sentences_of(lines_of(text)):
        if sentence.startswith("You ") or _MOVED.search(sentence) or sentence in NOISE:
            continue   # the identifier's own state, or someone passing by while it was cast
        if m := _KEYWORDS.match(sentence):
            facts["keywords"] = split_list(m.group(1))
        elif m := _WEIGHT_VALUE.match(sentence):
            facts["weight_words"] = m.group(1).strip()
            ounces = parse_weight(m.group(1))
            if ounces is not None:
                facts["weight_oz"] = ounces
            if m.group(2) is not None and m.group(2).strip():
                coins = parse_value(m.group(2))
                facts["value_words"] = m.group(2).strip()
                if coins:
                    facts["value"] = coins
        elif _COMBAT.match(sentence):
            row: dict = {}
            hands = _COMBAT.match(sentence).group(1)
            if hands:
                row["hands"] = hands.lower()
            for field, value in _FIELD.findall(sentence.lower()):
                row[{"offensive bonus": "ob", "parry bonus": "pb", "damage multiplier": "damage_multiplier",
                     "damage": "damage", "delay": "delay_pct"}[field]] = number_of(value)
            facts.setdefault("combat", []).append(row)
        elif m := _ABSORB.match(sentence):
            facts["abs"] = int(m.group(1))
            if m.group(2):
                facts["max_abs"] = int(m.group(2))
        elif m := _PARRY.match(sentence):
            facts["pb"] = int(m.group(1))
        elif _AFFECT.match(sentence):
            body = re.sub(r"^(?:It|They) ", "", sentence.rstrip("."))
            verb, changes = "", {}
            for clause in re.split(r",?\s+and\s+|,\s+", body):
                change = _CHANGE.fullmatch(clause.strip())
                if not change:
                    changes = None
                    break
                said_verb, what, amount = change.groups()
                verb = said_verb or verb
                number = words_to_number(amount)
                if number is None:
                    changes = None
                    break
                changes[what.strip()] = -number if verb.startswith("decrease") else number
            if changes:
                facts.setdefault("affects", {}).update(changes)
            else:
                notes.append(sentence)
        elif m := _CAN_WIELD.match(sentence):
            facts["wield"] = m.group(1)
        elif m := _IS.match(sentence):
            said = m.group(1)
            if said.startswith(("wielded", "can be wielded")):
                facts["wield"] = said
            elif said.startswith("efficient against "):
                facts.setdefault("efficient_against", []).extend(split_list(said[len("efficient against "):]))
            elif said in ("empty", "very heavy"):
                facts.setdefault("state", []).append(said)
            elif said.startswith(("a ", "an ", "pieces of ", "food", "unsellable ", "enchanted ", "magic ",
                                  "contaminated ", "plants", "potions", "keys", "sheaths")) and "type" not in facts:
                flags, kind = item_kind(said)
                facts["type"] = kind
                if flags:
                    facts["flags"] = flags
            else:
                notes.append(sentence)
        else:
            notes.append(sentence)
    if notes:
        facts["notes"] = notes
    return facts, notes


_CONSIDERED = re.compile(r"^(?:It is|They are) (.+?)(?: \(([^()]+)\))?\.$")
_MADE = re.compile(r"^(?:It is|They are) made of (.+?)\.$")
_AURA = re.compile(r"^(?:It radiates|They radiate) (?:an? )?(.+?) aura\.$")
_MEND = re.compile(r"^(?:It is|They are|It looks|They look) (.*?)(?:to look )?(\w+ )?(?:difficult|impossible|easy) to mend\.$")
_WEAPON = re.compile(r"^This (\w+(?: \w+)?) weapon(?:, which has ([\w ]+?) reach,)? can be (.+?)\.$")
_FIGHT = re.compile(r"^It is (.+?) while attacking and (.+?) while defending; its speed is (.+?), and it inflicts (.+?) damage(?: upon hitting)?\.$")
_PARRYING = re.compile(r"^It is (.+?) while parrying\.$")
_ACCURACY = re.compile(r"^Its accuracy is (.+?)(?:, its speed (.+?))?,? and it (?:causes|inflicts) (.+?) damage(?: upon hitting)?\.$")
_PROTECT = re.compile(r"^(?:It|They) can absorb (.+?) amount of damage and provides? (.+?) protection\.$")
_ROUGH = re.compile(r"^(?:It|They) weighs? (.+?)\.$")


def parse_consider(text: str | None, name: str) -> tuple[dict, list[str]]:
    facts: dict = {}
    notes: list[str] = []
    for sentence in sentences_of(lines_of(text)):
        if OBSERVER.search(sentence):
            continue
        if m := _MADE.match(sentence):
            facts["material"] = split_list(m.group(1))
        elif m := _AURA.match(sentence):
            facts.setdefault("aura", []).append(m.group(1))
        elif "to mend." in sentence:
            facts["mend"] = re.sub(r"^(?:It|They) (?:is|are|looks?) ", "", sentence.rstrip("."))
        elif m := _WEAPON.match(sentence):
            facts["weapon_class"] = m.group(1)
            if m.group(2):
                facts["reach"] = m.group(2)
            facts["wield"] = m.group(3)
        elif m := _FIGHT.match(sentence):
            facts.update({"attacking": m.group(1), "defending": m.group(2), "speed": m.group(3),
                          "damage": m.group(4)})
        elif m := _PARRYING.match(sentence):
            facts["parrying"] = m.group(1)
        elif m := _ACCURACY.match(sentence):
            facts["accuracy"] = m.group(1)
            if m.group(2):
                facts["speed"] = m.group(2)
            facts["damage"] = m.group(3)
        elif m := _PROTECT.match(sentence):
            facts["absorbs"] = re.sub(r"^an? ", "", m.group(1))
            facts["protection"] = m.group(2)
        elif m := _ROUGH.match(sentence):
            facts["weight_words"] = m.group(1)
        elif (m := _CONSIDERED.match(sentence)) and key_of(m.group(1)) == key_of(name):
            if m.group(2):
                parts = [p.strip() for p in m.group(2).split(",")]
                facts["condition"] = parts[0]
                if len(parts) > 1:
                    facts["age"] = parts[1]
        else:
            notes.append(sentence)
    if notes:
        facts["notes"] = notes
    return facts, notes


class _Rows:
    """The rows of a MumeDB catalog table: {item url: {column: text}}, the header's words as the columns."""

    def __init__(self, page: str):
        self.rows: dict[str, dict] = {}
        table = re.search(r"<table.*?</table>", page, re.S)
        if not table:
            return
        heads = [unescape(re.sub(r"<[^>]+>", "", h)).strip()
                 for h in re.findall(r"<th[^>]*>(.*?)</th>", table.group(0), re.S)]
        for row in re.findall(r"<tr>(.*?)</tr>", table.group(0), re.S):
            cells = re.findall(r"<td([^>]*)>(.*?)</td>", row, re.S)
            link = re.search(r'href="([^"]+)"', row)
            if not cells or not link:
                continue
            values: dict = {}
            for head, (attrs, cell) in zip(heads, cells):
                exact = re.search(r'data-value="([^"]*)"', attrs)
                shown = unescape(re.sub(r"<[^>]+>", "", cell)).strip()
                values[head] = exact.group(1) if exact else shown
            self.rows["https://mumedb.org" + link.group(1)] = values


def catalog_rows(archive: str) -> dict[str, list[dict]]:
    """Each item's rows in MumeDB's weapon and equipment tables, by the item's page url: the table's key and its
    columns (weights in pounds, strength, OB, PB, damage, speed, DPS, DB, armour, absorption, ratio, info)."""
    catalogs = store_paths.read_json(os.path.join(archive, "catalogs.json"), missing_ok=True, default={}) or {}
    by_url = {page["url"]: key for key, catalog in catalogs.items() for page in catalog.get("pages", [])}
    path = os.path.join(archive, "raw_catalog_pages.jsonl.gz")
    out: dict[str, list[dict]] = {}
    if not os.path.exists(path):
        return out
    for page in read_jsonl(path):
        key = by_url.get(page["url"])
        if not key or key == "all_items":
            continue
        for url, values in _Rows(page["html"]).rows.items():
            row: dict = {"table": key}
            for head, value in values.items():
                field = head.lower()
                if field in ("weapon", "name"):
                    continue
                if field == "info":
                    if value:
                        row["info"] = split_flags(value)
                    continue
                if field == "weight":
                    field = "weight_lb"
                try:
                    row[field] = number_of(value)
                except ValueError:
                    if value:
                        row[field] = value
            out.setdefault(url, []).append(row)
    return out


def split_flags(text: str) -> list[str]:
    return [part.strip() for part in text.split(",") if part.strip()]


def pictures_by_url(archive: str) -> dict[str, dict]:
    found: dict[str, dict] = {}
    for picture in store_paths.read_json(os.path.join(archive, "images.json"), missing_ok=True, default=[]) or []:
        for page in picture.get("source_pages", []):
            found[page] = picture
    return found


def item_record(record: dict, filters: list[str], rows: list[dict], picture: dict | None) -> tuple[dict, list[str]]:
    name = record["name"]
    facts: dict = {"url": record["url"], "updated": updated_day(record), "name": name}
    if record.get("source_ids", {}).get("item_id"):
        facts["id"] = record["source_ids"]["item_id"]
    description = description_of(section(record, "Examine"))
    if description:
        facts["description"] = description
    identify, left = parse_identify(section(record, "Identify"))
    if identify:
        facts["identify"] = identify
    consider, left_consider = parse_consider(section(record, "Consider"), name)
    if consider:
        facts["consider"] = consider
    lists = [f for f in filters if f != "all_items"]
    if lists:
        facts["lists"] = lists
    if rows:
        facts["catalog"] = rows
    if picture:
        facts["picture"] = {"url": picture["url"], "alt": picture.get("alt", ""),
                            "file": os.path.basename(picture["file"])}
    return facts, ["%s: %s" % (name, s) for s in left + left_consider]


def item_records(archive: str) -> tuple[dict[str, dict], list[str]]:
    memberships = (store_paths.read_json(os.path.join(archive, "memberships.json"), missing_ok=True, default={}) or {}).get("items", {})
    rows = catalog_rows(archive)
    pictures = pictures_by_url(archive)
    out: dict[str, dict] = {}
    unplaced: list[str] = []
    for record in read_jsonl(os.path.join(archive, "items.jsonl.gz")):
        facts, left = item_record(record, memberships.get(record["url"], []), rows.get(record["url"], []),
                                  pictures.get(record["url"]))
        key = key_of(record["name"])
        if key in out:
            unplaced.append("%s: a second page under the key %r, %s; the first is kept" % (record["name"], key, record["url"]))
            continue
        out[key] = facts
        unplaced.extend(left)
    return out, unplaced


def stats_of(mumedb: dict, hands: str = "") -> dict:
    """The fields of an item_stats entry identify gives, in the file's units (weight: 10 g, 44 to the pound).
    Of a weapon identified for one hand and for two, the row for `hands` ("one", "two"), else the first."""
    identify = mumedb.get("identify", {})
    out: dict = {}
    combat = identify.get("combat", [])
    if combat:
        first = next((row for row in combat if row.get("hands") == hands), combat[0])
        for field in ("ob", "pb", "damage", "delay_pct"):
            if field in first:
                out[field] = first[field]
        if "damage_multiplier" in first:
            out["missile_damage"] = "dmg*%s" % first["damage_multiplier"]
    for field in ("pb", "abs", "max_abs"):
        if field in identify:
            out[field] = identify[field]
    for what, change in identify.get("affects", {}).items():
        field = AFFECT_FIELDS.get(what)
        if field and field not in out:
            out[field] = change
    if "weight_oz" in identify:
        out["weight"] = round(identify["weight_oz"] * 44 / 16)
    if identify.get("value"):
        out["value"] = value_words(identify["value"])
    return out


def entry_of(key: str, mumedb: dict) -> dict:
    """An item_stats entry for an item only MumeDB has."""
    identify = mumedb.get("identify", {})
    consider = mumedb.get("consider", {})
    entry: dict = {"name": without_article(mumedb["name"])}
    slots = [CATALOG_SLOTS[row["table"]] for row in mumedb.get("catalog", []) if row["table"] in CATALOG_SLOTS]
    if slots:
        entry["slot"] = slots[0]
    if identify.get("type"):
        entry["type"] = identify["type"][:1].upper() + identify["type"][1:]
    entry.update(stats_of(mumedb))
    flags = []
    for row in mumedb.get("catalog", []):
        flags.extend(f for f in row.get("info", []) if f not in flags)
    if not flags:
        flags = [f[:1].upper() + f[1:] for f in identify.get("flags", [])]
    for aura in consider.get("aura", []):
        if aura.lower() not in (f.lower() for f in flags):
            flags.append(aura[:1].upper() + aura[1:] + " aura")
    if flags:
        entry["flags"] = flags
    if identify.get("notes"):
        entry["notes"] = list(identify["notes"])
    if identify.get("combat"):
        entry["basis"] = "as_identified"
    entry["source"] = SOURCE
    return entry


# The fields of an entry MumeDB's identify takes over, and those that go with them: whose numbers they are, and what
# the numbers are the numbers of.
TAKEN_OVER = ("ob", "db", "pb", "damage", "delay_pct", "rel_damage", "missile_damage", "abs", "max_abs", "weight",
              "value", "flags", "basis", "state", "reidentified", "source", "also_in")


def take_over(entry: dict, mumedb: dict) -> dict:
    """Makes MumeDB's identify the numbers of an entry of Faine's or the wiki's, where it gives them. What the entry
    had in each field it touches is returned (None for a field it did not have), so the next run can put it back;
    the earlier source's values that differ are kept beside the new ones under other.<that source>, with the basis
    they are on, as the wiki's are beside Faine's. An identify with no numbers takes over nothing."""
    hands = "two" if entry.get("type") == "Two-Handed Weapons" else "one"
    theirs = stats_of(mumedb, hands)
    if not theirs:
        entry["also_in"] = list(dict.fromkeys(entry.get("also_in", []) + [SOURCE]))
        return {}
    if "damage" in theirs and theirs.get("delay_pct"):
        theirs["rel_damage"] = round(theirs["damage"] * 100 / theirs["delay_pct"], 1)
    flags = []
    for row in mumedb.get("catalog", []):
        flags.extend(f for f in row.get("info", []) if f not in flags)
    if flags:
        theirs["flags"] = flags
    if mumedb.get("identify", {}).get("combat"):
        theirs["basis"] = "as_identified"
    prior = entry.get("source", "faine")
    replaced = {field: entry.get(field) for field in TAKEN_OVER}
    differing = {field: entry[field] for field in theirs if field in entry and entry[field] != theirs[field]}
    for field in ("basis", "state", "reidentified"):
        if field in entry and field not in theirs:
            differing[field] = entry[field]
    # A field MumeDB says nothing of keeps the earlier value, unless it only made sense with the numbers replaced.
    for field in ("basis", "state", "reidentified"):
        entry.pop(field, None)
    entry.update(theirs)
    entry["source"] = SOURCE
    entry["also_in"] = list(dict.fromkeys([prior] + [s for s in entry.get("also_in", []) if s not in (prior, SOURCE)]))
    if differing:
        entry.setdefault("other", {})[prior] = differing
    return replaced


def item_keys(stats: dict) -> dict[str, str]:
    """Every item_stats key and, under "~"+match_key, the key its looser form finds (where only one does)."""
    keys: dict[str, str] = {}
    loose: dict[str, str | None] = {}
    for key, entry in stats.get("items", {}).items():
        keys[key] = key
        for name in [key, entry.get("name", "")] + list(entry.get("aliases", [])):
            m = match_key(name)
            if m:
                loose[m] = key if loose.get(m, key) == key else None
    for m, key in loose.items():
        if key:
            keys.setdefault("~" + m, key)
    return keys


def apply_examined(doc: dict, archive: str = ARCHIVE) -> int:
    """Files what a player's examine of each item showed on MumeDB in an items.json document, as ItemDatabase files a
    copy from MumeDB: kind "carried", the name, description and keywords, "with": "mumedb", "at" the day the page
    was last updated and "source" its page. An item this client examined itself keeps its own entry; an earlier
    copy from MumeDB is brought up to date, keeping what else was filed with it (slots, a model). Returns how many
    entries it wrote."""
    path = os.path.join(archive, "items.jsonl.gz")
    if not os.path.exists(path):
        return 0
    items = doc.setdefault("items", {})
    records, _ = item_records(archive)
    written = 0
    for key, mumedb in records.items():
        if not mumedb.get("description"):
            continue
        entry = items.get(key)
        if entry is not None and entry.get("with") != SOURCE:
            continue
        entry = entry if entry is not None else {"kind": "carried"}
        entry["names"] = list(dict.fromkeys(entry.get("names", []) + [mumedb["name"]]))
        entry["description"] = mumedb["description"]
        keywords = mumedb.get("identify", {}).get("keywords")
        if keywords:
            entry["keywords"] = keywords
        entry.update({"with": SOURCE, "at": mumedb["updated"], "source": mumedb["url"]})
        items[key] = entry
        written += 1
    doc["items"] = dict(sorted(items.items()))
    return written


# What item_stats.json's "about" says of MumeDB's part.
ABOUT_NOTE = (" Since 2026-10-04 MumeDB comes first (tools/merge_mumedb.py): where a player's identify on MumeDB gives a "
              "number, it is the entry's (source mumedb; basis as_identified for a weapon, the numbers of the one copy "
              "identified; value in MUME's coins), and Faine's or the wiki's differing value sits under other.faine "
              "or other.wiki with the basis it is on. The identify, consider, catalog rows and picture are under the "
              "entry's mumedb block (mumedb.replaced: what MumeDB's values took the place of); picture and "
              "picture_alt are a res:// path and MumeDB's words for it. What examining it showed is in items.json.")


def apply_items(doc: dict, archive: str = ARCHIVE) -> int:
    """Puts MumeDB's records into an item_stats.json document, replacing what an earlier run put there. Returns
    how many entries carry a "mumedb" block."""
    path = os.path.join(archive, "items.jsonl.gz")
    if not os.path.exists(path):
        return 0
    items = doc.setdefault("items", {})
    # What an earlier run did, undone: the values it replaced back, its own entries out, its blocks and marks off.
    for entry in items.values():
        replaced = (entry.get("mumedb") or {}).get("replaced")
        if isinstance(replaced, dict):   # the values MumeDB's took the place of, back where they were
            prior = replaced.get("source")
            for field, value in replaced.items():
                if value is None:
                    entry.pop(field, None)
                else:
                    entry[field] = value
            if isinstance(entry.get("other"), dict):
                entry["other"].pop(prior, None)
                if not entry["other"]:
                    del entry["other"]
        for field in ("mumedb", "picture", "picture_alt"):
            entry.pop(field, None)
        if SOURCE in entry.get("also_in", []):
            entry["also_in"] = [s for s in entry["also_in"] if s != SOURCE]
            if not entry["also_in"]:
                del entry["also_in"]
        if isinstance(entry.get("other"), dict):
            entry["other"].pop(SOURCE, None)
            if not entry["other"]:
                del entry["other"]
    for key in [k for k, e in items.items() if e.get("source") == SOURCE]:
        del items[key]
    keys = item_keys(doc)
    records, _ = item_records(archive)
    # An entry takes the MumeDB record of its own name first; a record found only by the looser match ("a leather
    # helmet" for the wiki's alias of the soft leather helmet) joins an entry no record has taken, and is an entry
    # of its own otherwise. An entry of Faine's or the wiki's keeps its name, kind, slot, notes and variants; its
    # numbers are MumeDB's wherever the identify gives them (the user, 2026-10-04: "I would use mumedb over faine,
    # where possible"), see take_over().
    exact = {key: key for key in records if key in items}
    taken = set(exact)
    for key in records:
        if key in exact:
            continue
        loose = keys.get(key) or keys.get("~" + match_key(key))
        if loose and loose in items and loose not in taken and items[loose].get("source") != SOURCE:
            exact[key] = loose
            taken.add(loose)
    for key, mumedb in records.items():
        target = exact.get(key)
        block = {k: v for k, v in mumedb.items() if k != "description"}   # the description is in items.json
        if target:
            entry = items[target]
            replaced = take_over(entry, mumedb)
            if replaced:
                block["replaced"] = replaced
        else:
            entry = entry_of(key, mumedb)
            items[key] = entry
        entry["mumedb"] = block
        if "picture" in mumedb:
            entry["picture"] = PICTURES_RES + os.path.splitext(mumedb["picture"]["file"])[0] + ".png"
            entry["picture_alt"] = mumedb["picture"]["alt"]
    add_worn_by(items, archive)
    doc["items"] = dict(sorted(items.items()))
    meta = store_paths.read_json(os.path.join(archive, "manifest.json"), missing_ok=True, default={}) or {}
    sources = [s for s in doc.setdefault("sources", []) if s.get("key") != SOURCE]
    sources.append({"key": SOURCE, "name": "MumeDB (identify, consider, examine; weapon and equipment tables; pictures)",
                    "url": "https://mumedb.org/items/", "fetched": str(meta.get("retrieved_at_utc", ""))[:10],
                    "items": len(records)})
    doc["sources"] = sources
    if ABOUT_NOTE.strip() not in doc.get("about", ""):
        doc["about"] = doc.get("about", "") + ABOUT_NOTE
    return len(records)


# A mob's gear slot, as item_stats.json words an item's slot.
GEAR_SLOTS = {"worn on body": "Body", "worn on legs": "Legs", "worn on feet": "Feet", "worn on head": "Head",
              "worn on arms": "Arms", "worn on hands": "Hands", "worn about body": "About body", "worn as belt": "Belts",
              "worn around neck": "Neck", "worn as shield": "Shields", "worn on finger": "Finger",
              "worn on wrist": "Wrist", "worn on forearm": "Forearm", "worn on belt": "On belt",
              "worn across back": "Back", "worn on back": "Back", "held": "Held"}


def add_worn_by(items: dict, archive: str) -> None:
    """Which mobs MumeDB saw with each item, under its mumedb block as "worn_by": [{mob, slot, condition}]. A piece
    of gear no item entry answers to is an item all the same (the user: "All gear listed in mumedb is real and must
    be imported"): it gets an entry of its own, source mumedb, with the slot it was worn in."""
    if not os.path.exists(os.path.join(archive, "mobs.jsonl.gz")):
        return
    records, _ = mob_records(archive, {})
    keys = item_keys({"items": items})
    for mob, facts in sorted(records.items()):
        for record in facts:
            for piece in record.get("gear", []):
                key = gear_key(piece["item"], keys)
                if key is None:
                    name = without_article(gear_names(piece["item"])[-1])
                    key = key_of(name)
                    entry = {"name": name, "source": SOURCE}
                    if piece["slot"].startswith("wielded"):
                        entry["type"] = "Weapon"
                    else:
                        entry["slot"] = GEAR_SLOTS.get(piece["slot"], piece["slot"])
                    entry["mumedb"] = {"name": gear_names(piece["item"])[-1], "from": "gear"}
                    items[key] = entry
                    keys[key] = key
                    keys.setdefault("~" + match_key(name), key)
                block = items[key].setdefault("mumedb", {})
                seen = {"mob": mob, "slot": piece["slot"]}
                for field in ("condition", "flags", "contents"):
                    if field in piece:
                        seen[field] = piece[field]
                if seen not in block.setdefault("worn_by", []):
                    block["worn_by"].append(seen)


def cut_pictures(archive: str, out: str = PICTURES) -> list[str]:
    """The archive's pictures at the card's size, as PNG in assets/items/pictures/. Pictures already cut are left
    alone unless the archive's is newer."""
    try:
        from PIL import Image
    except ImportError:
        print("Pillow is not installed: the pictures are not cut down.", file=sys.stderr)
        return []
    written = []
    os.makedirs(out, exist_ok=True)
    for picture in store_paths.read_json(os.path.join(archive, "images.json"), missing_ok=True, default=[]) or []:
        source = os.path.join(archive, picture["file"])
        target = os.path.join(out, os.path.splitext(os.path.basename(picture["file"]))[0] + ".png")
        if not os.path.exists(source):
            continue
        if os.path.exists(target) and os.path.getmtime(target) >= os.path.getmtime(source):
            continue
        with Image.open(source) as image:
            image = image.convert("RGBA") if image.mode not in ("RGB", "RGBA") else image
            image.thumbnail(PICTURE_SIZE, Image.LANCZOS)
            image.save(target, optimize=True)
        written.append(target)
    return written

# -- Writing ----------------------------------------------------------------------------------------------------


def write_json(path: str, data: dict, sort_keys: bool) -> None:
    pending = path + ".tmp"
    with open(pending, "w", encoding="utf-8") as handle:
        json.dump(data, handle, indent=1, sort_keys=sort_keys, ensure_ascii=False)
        handle.write("\n")
    os.replace(pending, path)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    parser.add_argument("--archive", default=ARCHIVE)
    parser.add_argument("--mobs", default=MOBS)
    parser.add_argument("--items", default=ITEM_STATS)
    parser.add_argument("--report", action="store_true", help="print the sentences no field took")
    args = parser.parse_args(argv)
    doc = store_paths.read_json(args.items)
    if doc is None:
        print("%s is missing: run tools/import_item_stats.py first." % args.items, file=sys.stderr)
        return 1
    n_items = apply_items(doc, args.archive)
    write_json(args.items, doc, sort_keys=False)
    data = store_paths.read_json(args.mobs)
    if data is None:
        print("%s is missing: run tools/import_mobs.py first." % args.mobs, file=sys.stderr)
        return 1
    examined = store_paths.read_json(ITEMS, missing_ok=True, default={"items": {}})
    n_examined = apply_examined(examined, args.archive)
    write_json(ITEMS, examined, sort_keys=True)
    n_mobs = apply_mobs(data, args.archive, item_keys(doc))
    # A mob only MumeDB has gets its side and race from its name, as tools/import_mobs.py would give it.
    if os.path.exists(mob_sides.HAND):
        mob_sides.apply(data, mob_sides.load_hand())
    write_json(args.mobs, data, sort_keys=True)
    cut = cut_pictures(args.archive)
    own = sum(1 for e in doc["items"].values() if e.get("source") == SOURCE and "replaced" not in e.get("mumedb", {}))
    led = sum(1 for e in doc["items"].values() if "replaced" in e.get("mumedb", {}))
    print("item_stats.json: %d MumeDB items, %d of them new entries, %d entries of Faine's or the wiki's now led by "
          "MumeDB's numbers; items.json: %d descriptions from MumeDB; "
          "mobs.json: %d mobs with a MumeDB record; %d pictures cut." % (n_items, own, led, n_examined, n_mobs, len(cut)))
    if args.report:
        _, mob_left = mob_records(args.archive, item_keys(doc))
        _, item_left = item_records(args.archive)
        print("Mob lines no field took (%d):" % len(mob_left))
        for line in mob_left:
            print("  " + line)
        print("Item sentences no field took (%d):" % len(item_left))
        for line in item_left:
            print("  " + line)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
