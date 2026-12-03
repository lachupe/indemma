"""How tall a storey and a door are for each people (folk): the reader of data/folk_sizes.json, the one home of the fact (facts.json
`folk.sizes`, ADR 0215). The game's reader is src/shared/core/folk_size.gd; both read the file, so no number is copied.

    size_of(folk)   {"storey", "rise", "one_storey", "door_tall", "door_wide", "k"} of a people's row (unknown: the default row's)
    cave_of(folk)   {"height", "plan", "way", "head"} a hollow dug for them is drawn over the plain cave (1.0 each where none is said)
    folk_of(word)   the row a culture word names (`words`, else the word itself where it is a row), "" for none
"""
from __future__ import annotations

import functools
import json
import os

from bake.common import PROJECT

PATH = os.path.join(PROJECT, "data", "folk_sizes.json")
CAVE_KEYS = ("height", "plan", "way", "head")


@functools.lru_cache(maxsize=None)
def table(path=PATH):
    """The parsed file (read once)."""
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def folk_of(word, doc=None):
    """The row a culture word names ("dunlending" -> "dunland", "elven" -> "elven"), "" where none does. Pure over the table."""
    doc = doc or table()
    word = str(word or "").strip().lower().replace("-", " ")
    if word in doc["folks"]:
        return word
    return doc["words"].get(word, doc["words"].get(word.replace(" ", ""), ""))


def size_of(folk, doc=None):
    """A people's sizes: storey and rise (k times the base's; a row's own `rise` where it states one), one storey at most (storey + rise),
    the door's [least, most] tall and wide. An unknown or empty folk is the default row (mannish). Pure over the table."""
    doc = doc or table()
    name = folk_of(folk, doc) or doc["default"]
    row = doc["folks"][size_as(name, doc)]
    k = float(row["k"])
    storey = round(k * float(doc["base"]["storey"]), 3)
    rise = round(float(row["rise"]) if "rise" in row else k * float(doc["base"]["rise"]), 3)
    return {"folk": name, "k": k, "storey": storey, "rise": rise, "one_storey": round(storey + rise, 3),
            "door_tall": tuple(float(v) for v in row["door_tall"]), "door_wide": tuple(float(v) for v in row["door_wide"])}


def cave_of(folk, doc=None):
    """How much larger a hollow dug for `folk` is drawn over the plain cave (bake/cave_shell/rooms.py Size): the row's `cave`, 1.0 for
    every column it does not state, and for a folk with no row. Pure over the table."""
    doc = doc or table()
    name = folk_of(folk, doc)
    cave = (doc["folks"].get(size_as(name, doc) if name else "") or {}).get("cave") or {}
    return {k: float(cave.get(k, 1.0)) for k in CAVE_KEYS}


# --- The people of a room (facts.json `place.people`, O1; ADR 0231): the one owner ---------------------------------------------
#
# Which people built a room, one row word of data/folk_sizes.json per room (the words stay distinct: silvan, rohan, beorning are rows of
# their own, sized as `size_as` says). Decided once, here, at the start of the bake (tools/world_bake.py read_stage(), right after the sites
# it reads: bake/sites.py decides a place's site, never this), written to data/world/people.json; every other reader asks people_of()
# (Python) or PlacePeople (the game), never a culture table of its own (tests/test_fact_owners.py forbids them).
#
# The chain, first word wins (the Coordinator's call, 2026-12-03; the room's own words before its place's): the hand's `culture` for the
# room (layout_hand.json, a room's or its materials') > the room's own reading (readings_materials.json, readings.json) > its place's
# site as the hand set it (instances_hand.json through sites.json `by: hand`), then as the reading set it (`by: reading`), the smallest
# place first where places nest > place_culture's spread (place_culture.json) > the site's rule pass > the room's area's people, else its region's
# (regions.json) > "". "natural" (a lair, a cave nobody built) ends the chain at "". ADR 0126: a hobbit's room outside the Shire is drawn as
# Men's unless the hand says so, and a room of the Shire is the hobbits' (the user, 2026-11-01) unless the hand says so.

PEOPLE_FILE = "people.json"
## The sites whose culture is their builders' (instance_rules BUILDING and WALLED, the mine and the hall dug by a people, a tree's house):
## any other's (a camp, a cave, a barrow, a lair) names who is there now and never decides a room's people.
BUILT_SITES = ("house", "hut", "inn", "shop", "farm", "barn", "mill", "temple", "tower", "cellar", "ruin", "elven_home",
               "city", "town", "village", "fort", "mine", "underground_hall", "ent_house", "tree_house")
NATURAL = "natural"
SHIRE = ("shire", "buckland")
LAYERS = os.path.join(PROJECT, "data", "overlays")


def people_word(word, doc=None):
    """The row a people word names ("numenorean" -> "dunedain", "orcish" -> "orc"), "" for none or NATURAL. Pure over the table."""
    return "" if str(word or "").strip().lower() == NATURAL else folk_of(word, doc)


def decide(said, region="", doc=None):
    """(people, source) of a room from `said`: [(source, word)] in the chain's order (hand first). The first word that names a row wins;
    NATURAL ends the chain at "". A hobbit outside the Shire (`region` not SHIRE) is Men's unless the hand said it (ADR 0126). Pure."""
    for source, word in said:
        raw = str(word or "").strip().lower()
        if not raw:
            continue
        if raw == NATURAL:
            return "", source
        people = people_word(raw, doc)
        if not people:
            continue
        if people == "hobbit" and region not in SHIRE and source not in ("hand", "site hand"):
            return "mannish", source
        # the Shire's dwellings are its own, whoever the words say built them (the user, 2026-11-01: never a Man's cottage in the Shire's
        # fields); only the hand says otherwise
        if region in SHIRE and people != "hobbit" and source not in ("hand", "site hand"):
            return "hobbit", source
        return people, source
    return "", ""


def size_as(people, doc=None):
    """The row whose door and storey a people's buildings take: its own where it states sizes, else its `size_as`. Pure."""
    doc = doc or table()
    row = doc["folks"].get(people) or {}
    return people if "k" in row else str(row.get("size_as") or doc["default"])


def _culture(entry):
    """A layer entry's culture: its own, else its materials'."""
    if not isinstance(entry, dict):
        return ""
    own = entry.get("culture")
    materials = entry.get("materials")
    return str(own or (materials.get("culture") if isinstance(materials, dict) else "") or "")


def _layer(name):
    path = os.path.join(LAYERS, name)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def build_people(mm, sites_doc, gathered, layers=None, regions_doc=None, source_hash="", doc=None):
    """({overlay key: people}, the census {source: rooms}, {MMapper id: people}) of every room some source names a people for (the
    chain, decide()).
    `mm`: the map (room_reading.load()); `sites_doc`: sites.json as bake/sites.py wrote it; `gathered`: its gathered spaces (`space`,
    `members` by MMapper id); `layers`: {file: document} (default: the overlay files); `regions_doc`: regions.json."""
    from bake import keys as keys_mod, regions as regions_mod
    layers = layers if layers is not None else {n: _layer(n) for n in ("layout_hand.json", "readings_materials.json", "readings.json", "place_culture.json")}
    regions_doc = regions_doc if regions_doc is not None else regions_mod.load()
    keys = keys_mod.overlay_keys(mm, source_hash)
    rooms_of = lambda name: (layers.get(name) or {}).get("rooms") or {}
    members = {rec["space"]: [keys[i] for i in rec.get("members") or () if i in keys] for rec in gathered}
    site_hand, site_by, site_rule = {}, {}, {}
    # the smallest place first: where places nest (a city's dungeons in the city), the most particular site's word is the room's
    for space, rows in sorted((sites_doc.get("sites") or {}).items(), key=lambda kv: (len(members.get(kv[0]) or ()), kv[0])):
        for site in rows or ():
            word = site.get("culture") or ""
            if not word or site.get("type") not in BUILT_SITES:
                continue        # a camp, a cave, a barrow, a lair: its culture is who is there now, never who built the rooms (Weathertop)
            into = site_hand if site.get("by") == "hand" else site_by if site.get("by") == "reading" else site_rule
            for key in site.get("rooms") or members.get(space) or ():
                into.setdefault(key, word)
    area_region = regions_mod.region_of_areas(regions_doc)
    areas, regs = regions_doc.get("areas") or {}, regions_doc.get("regions") or {}
    out, ids, census = {}, {}, {}
    for i, room in mm.items():
        key = keys.get(i)
        area = str(room.get("area") or "")
        region = area_region.get(area, "")
        said = [("hand", _culture(rooms_of("layout_hand.json").get(key))),
                ("room reading", _culture(rooms_of("readings_materials.json").get(key)) or _culture(rooms_of("readings.json").get(key))),
                ("site hand", site_hand.get(key, "")),
                ("site", site_by.get(key, "")),
                ("spread", _culture(rooms_of("place_culture.json").get(key))),
                ("site rule", site_rule.get(key, "")),
                ("area", _culture(areas.get(area))),
                ("region", _culture(regs.get(region)))]
        people, source = decide(said, region, doc)
        if people:
            out[key] = people
            ids[str(i)] = people
            census[source] = census.get(source, 0) + 1
    return out, census, ids


def write_people(map_path, out_dir, sites_doc, gathered, mm=None, say=print):
    """OUT/people.json: {"people": {overlay key: people}, "census"}; the one writer of the fact."""
    if mm is None:
        from bake import room_reading
        mm = room_reading.load(map_path)
    people, census, ids = build_people(mm, sites_doc, gathered)
    document = {"schema": 1, "tool": "bake/folk.py", "what": "which people built each room (facts.json place.people, ADR 0231); `ids`: the same "
                "by this map's MMapper id, for the bake's own readers (ids_of())", "census": census, "people": dict(sorted(people.items())),
                "ids": ids}
    with open(os.path.join(out_dir, PEOPLE_FILE), "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    say("  people: %d rooms (%s)" % (len(people), ", ".join("%s %d" % kv for kv in sorted(census.items(), key=lambda kv: -kv[1]))))
    return document


@functools.lru_cache(maxsize=None)
def recorded(path=None):
    """data/world/people.json's {overlay key: people} ({} where the bake wrote none yet)."""
    path = path or os.path.join(PROJECT, "data", "world", PEOPLE_FILE)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return dict(json.load(handle).get("people") or {})


@functools.lru_cache(maxsize=None)
def recorded_ids(path=None):
    """data/world/people.json's {MMapper id (str): people} for the map it was baked from ({} where none)."""
    path = path or os.path.join(PROJECT, "data", "world", PEOPLE_FILE)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return ids_of(json.load(handle))


def people_of_id(room_id, recorded=None):
    """The people of the room of MMapper id `room_id` ("" for none), as the last bake recorded it: the tools' question (O1)."""
    return (recorded if recorded is not None else recorded_ids()).get(str(room_id), "")


def ids_of(document):
    """{MMapper id (str): people} of a people.json document as this bake wrote it ({} for none): the bake's stages ask by room id."""
    return dict((document or {}).get("ids") or {})


def people_of(key, recorded_people=None):
    """The people who built the room of overlay key `key` ("" for none): the one question every Python reader asks (O1)."""
    return (recorded_people if recorded_people is not None else recorded()).get(key, "")
