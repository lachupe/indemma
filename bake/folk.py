"""How tall a storey and a door are for each people (folk): the reader of data/folk_sizes.json, the one home of the fact (facts.json
`folk.sizes`, ADR 0215). The game's reader is src/shared/core/folk_size.gd; both read the file, so no number is copied.

    size_of(folk)   {"storey", "rise", "one_storey", "door_tall", "door_wide", "k"} of a people's row (unknown: the default row's)
    cave_of(folk)   {"height", "plan", "way", "head"} a hollow dug for them is drawn over the plain cave (1.0 each where none is said)
    folk_of(word)   the row a culture word names (`words`, else the word itself where it is a row), "" for none

The people of a room (place.people, O1): the release's people step, before the Godot steps:
    python3 -m bake.folk write [--map M] [--out FILE]     people.json (default data/world/people.json)
    python3 -m bake.folk check [--map M] [--record FILE]  exit 1 where the record is missing or its inputs moved
"""
from __future__ import annotations

import functools
import json
import os
import sys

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
# their own, sized as `size_as` says). Decided once, here, by the release's own step "people" (bake/recipe.py inputs(): after the reading
# facts, BEFORE the Godot steps and the edge bake, Fable's order 2026-12-03), from stage 0-2 inputs only: the map, the hand's layers, the
# readings and the spread. No edge table, no site table, no gathering of spaces: people never depend on edges. Written to people.json (the release's
# scratch folder; the bake ships it as data/world/people.json); every other reader asks people_of() / people_of_id() (Python) or
# PlacePeople (the game), never a culture table of its own (tests/test_fact_owners.py forbids them).
#
# The chain, first word wins (the Coordinator's call, 2026-12-03; the room's own words before its place's): the hand's `culture` for the
# room (layout_hand.json, a room's or its materials') > the room's own reading (readings_materials.json, readings.json) > its place's
# site as the hand set it (instances_hand.json, over its space's rooms as found.json and layout_hand.json list them, stage 2) > as the site reading set it
# (readings_instances.json: a row taken as bake/sites.py takes it, its culture over the rooms of its BUILT sites; the smallest place first
# where places nest) > place_culture's spread (place_culture.json) > the room's area's people, else its region's (regions.json) > "".
# The site rule's level (bake/sites.py's rule pass, which gathers its spaces from the edge table) is gone (Fable: "people must not depend on
# it"). "natural" (a lair, a cave nobody built) ends the chain at "". ADR 0126: a hobbit's room outside the Shire is drawn as Men's unless
# the hand says so, and a room of the Shire is the hobbits' (the user, 2026-11-01) unless the hand says so.

PEOPLE_FILE = "people.json"
SCHEMA = 3
## The sites whose culture is their builders' (instance_rules BUILDING and WALLED, the mine and the hall dug by a people, a tree's house):
## any other's (a camp, a cave, a barrow, a lair) names who is there now and never decides a room's people.
BUILT_SITES = ("house", "hut", "inn", "shop", "farm", "barn", "mill", "temple", "tower", "cellar", "ruin", "elven_home",
               "city", "town", "village", "fort", "mine", "underground_hall", "ent_house", "tree_house")
NATURAL = "natural"
SHIRE = ("shire", "buckland")
HAND = ("hand", "site hand")
## The step's inputs, under the project (besides the map): each one's sha is recorded in people.json and checked by every reader.
def _rel(path):
    return os.path.relpath(path, PROJECT).replace(os.sep, "/")


def _inputs():
    from bake import hand_layers
    return (_rel(hand_layers.path_of("layout")), "data/overlays/readings_materials.json", _rel(hand_layers.path_of("readings")),
            _rel(hand_layers.path_of("instances")), "data/overlays/readings_instances.json", "data/overlays/place_culture.json",
            "data/overlays/regions.json", "data/folk_sizes.json")


INPUTS = _inputs()
RECORD = os.path.join(PROJECT, "data", "world", PEOPLE_FILE)
SPACES_INPUT = "data/overlays/found.json#spaces of instances_hand"     # the hand spaces' rooms (hand_space_rooms())


class PeopleStale(RuntimeError):
    """people.json is missing, or was written from other inputs than the ones here now: the reader refuses rather than read no
    people (the 5 Shire houses that turned to Men's timber, 2026-12-03, read a missing file as "no people")."""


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
        if people == "hobbit" and region not in SHIRE and source not in HAND:
            return "mannish", source
        # the Shire's dwellings are its own, whoever the words say built them (the user, 2026-11-01: never a Man's cottage in the Shire's
        # fields); only the hand says otherwise
        if region in SHIRE and people != "hobbit" and source not in HAND:
            return "hobbit", source
        return people, source
    if region in SHIRE:
        return "hobbit", "shire"        # a room of the Shire no word names is the hobbits' (ADR 0126; regions.json states no culture for it)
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


def _read(rel, project=PROJECT):
    """An input's document ({} where it is missing); a hand layer through bake/hand_layers.py, the one reader of those files (BAKE.8)."""
    from bake import hand_layers
    path = os.path.join(project, rel)
    if any(rel == _rel(hand_layers.path_of(layer)) for layer in ("layout", "readings", "instances")):
        return hand_layers.read(path)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def layers(project=PROJECT):
    """{input path: document} of INPUTS ({} for a missing file)."""
    return {rel: _read(rel, project) for rel in INPUTS}


def _sha(path):
    import hashlib
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()[:16]


def input_sums(map_path, project=PROJECT):
    """{"map": sha, input path: sha or "missing"}: what a people.json was written from (held by every reader)."""
    import hashlib
    sums = {"map": _sha(map_path)}
    for rel in INPUTS:
        path = os.path.join(project, rel)
        sums[rel] = _sha(path) if os.path.exists(path) else "missing"
    # of the found layer only the room lists of the spaces the hand's sites speak for (found.json changes with every found pass)
    hand = _read(INPUTS[3], project).get("spaces") or {}
    text = json.dumps(hand_space_rooms(hand), sort_keys=True).encode("utf-8")
    sums[SPACES_INPUT] = hashlib.sha256(text).hexdigest()[:16]
    return sums


def hand_space_rooms(hand_rows, index=None):
    """{space: [overlay key]} of the spaces the hand's sites speak for: the space's own rooms as the found layer and the hand's
    layout spaces list them (instance_rules.load_spaces(): stage 2, no edge table, no frame). `index`: {overlay key: MMapper id}."""
    from bake import instance_rules as ir
    spaces = ir.load_spaces()
    out = {}
    for space in sorted(hand_rows or {}):
        record = spaces.get(space) or {}
        rooms = [str(k) for k in record.get("rooms") or ()]
        if index is not None:
            back = {v: k for k, v in index.items()}
            rooms = [back.get(int(k[4:]), k) if k.startswith("map:") and k[4:].isdigit() else k for k in rooms]
        out[space] = sorted(set(rooms))
    return out


def _site_words(hand_rows, reading_rows, space_rooms):
    """([(rooms, word, space)] of the hand's sites, the same of the readings' built sites, each the smallest place first, and the hand
    lines no room takes ([why]). A hand row speaks over its space's rooms (`space_rooms`, hand_space_rooms()); a reading row over its own
    built sites' room lists (no gathering from the edge table)."""
    from bake import instance_rules as ir
    from bake import sites as sites_mod
    hand, read, unseated = [], [], []
    for space, row in (reading_rows or {}).items():
        if not isinstance(row, dict) or sites_mod.reading_refused(row) or not row.get("culture"):
            continue
        for d in row.get("sites") or ():
            typ = d.get("type") if d.get("type") in ir.TYPES else row.get("type")
            rooms = [str(r) for r in d.get("rooms") or ()]
            if typ in BUILT_SITES and rooms:
                read.append((rooms, str(row["culture"]), space))
    for space, row in (hand_rows or {}).items():
        if not isinstance(row, dict):
            continue
        rows = [row] if "sites" not in row else [dict(s, type=s.get("type") or row.get("type")) for s in row.get("sites") or () if isinstance(s, dict)]
        words = [(str(s["culture"]), s.get("type")) for s in rows if s.get("culture")]
        if not words:
            continue
        # the space's own rooms only, never its reading's: a hand row often overrules the reading of its space ("the stored village
        # reading of this space no longer describes it", a-hollow-ridge, MAPEDIT.693)
        rooms = sorted(set(space_rooms.get(space) or ()))
        for word, typ in words:
            if word != NATURAL and typ and typ not in BUILT_SITES:
                continue        # a camp, a cave, a barrow, a lair: who is there now, never who built the rooms (Weathertop)
            if not rooms:
                unseated.append("instances_hand %s: culture %r has no rooms (no space of that name lists any)" % (space, word))
                continue
            hand.append((rooms, word, space))
    order = lambda rows: sorted(rows, key=lambda r: (len(r[0]), r[2]))      # noqa: E731  the most particular place first
    return order(hand), order(read), unseated


def build_people(mm, docs=None, space_rooms=None, source_hash=""):
    """{"people": {overlay key: people}, "ids": {MMapper id: people}, "by": {overlay key: the chain's level that named it}, "census":
    {source: rooms}, "unseated": [why]} of every room some
    source names a people for (the chain, decide()). `mm`: the map (room_reading.load()); `docs`: {input path: document} (layers());
    `space_rooms`: {space: [overlay key]} of the hand's spaces (default hand_space_rooms())."""
    from bake import keys as keys_mod, regions as regions_mod
    docs = layers() if docs is None else docs
    get = lambda rel: docs.get(rel) or {}       # noqa: E731
    rooms_of = lambda rel: get(rel).get("rooms") or {}      # noqa: E731
    regions_doc = get("data/overlays/regions.json")
    keys = keys_mod.overlay_keys(mm, source_hash)
    hand_rows = get(INPUTS[3]).get("spaces")
    if space_rooms is None:
        space_rooms = hand_space_rooms(hand_rows, {v: k for k, v in keys.items()})
    hand_sites, read_sites, unseated = _site_words(hand_rows, get("data/overlays/readings_instances.json").get("rows"), space_rooms)
    site_hand, site_read = {}, {}
    for into, rows in ((site_hand, hand_sites), (site_read, read_sites)):
        for rooms, word, _space in rows:
            for key in rooms:
                into.setdefault(key, word)
    hand_rooms = rooms_of(INPUTS[0])
    known = set(keys.values())
    for key in sorted(hand_rooms):
        word = _culture(hand_rooms[key])
        if word and key not in known:
            unseated.append("layout_hand %s: culture %r on a room not on this map" % (key, word))
        elif word and word.strip().lower() != NATURAL and not people_word(word):
            unseated.append("layout_hand %s: culture %r names no people (data/folk_sizes.json)" % (key, word))
    area_region = regions_mod.region_of_areas(regions_doc)
    areas, regs = regions_doc.get("areas") or {}, regions_doc.get("regions") or {}
    out, ids, census, by = {}, {}, {}, {}
    for i, room in mm.items():
        key = keys.get(i)
        area = str(room.get("area") or "")
        region = area_region.get(area, "")
        said = [("hand", _culture(hand_rooms.get(key))),
                ("room reading", _culture(rooms_of("data/overlays/readings_materials.json").get(key))
                 or _culture(rooms_of(INPUTS[2]).get(key))),
                ("site hand", site_hand.get(key, "")),
                ("site", site_read.get(key, "")),
                ("spread", _culture(rooms_of("data/overlays/place_culture.json").get(key))),
                ("area", _culture(areas.get(area))),
                ("region", _culture(regs.get(region)))]
        people, source = decide(said, region)
        if people:
            out[key] = people
            ids[str(i)] = people
            by[key] = source
            census[source] = census.get(source, 0) + 1
    return {"people": dict(sorted(out.items())), "ids": ids, "by": dict(sorted(by.items())), "census": census, "unseated": unseated}


def write_people(map_path, out_path, mm=None, project=PROJECT, say=print):
    """`out_path` (people.json): {"inputs": {input: sha}, "people": {overlay key: people}, "ids", "census", "unseated"}; the one writer
    of the fact. A hand line no room takes is listed and said, never dropped silently (the Coordinator's condition 2)."""
    if mm is None:
        from bake import room_reading
        mm = room_reading.load(map_path)
    built = build_people(mm, layers(project))
    document = {"schema": SCHEMA, "tool": "bake/folk.py", "what": "which people built each room (facts.json place.people, ADR 0231), "
                "decided before the edge bake from stage 0-2 inputs; `ids`: the same by this map's MMapper id; `by`: the chain's level that named "
                "each room; `inputs`: the sha of each "
                "input it was written from (a reader refuses a record whose inputs moved)", "inputs": input_sums(map_path, project)}
    document.update(built)
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
        handle.write("\n")
    say("people: %d rooms (%s)" % (len(built["people"]), ", ".join("%s %d" % kv for kv in sorted(built["census"].items(), key=lambda kv: -kv[1]))))
    for line in built["unseated"]:
        say("people: NOT SEATED: " + line)
    return document


def load_record(path=None, map_path=None, project=PROJECT):
    """A people.json document, held: it raises PeopleStale where the file is missing or any input it records (the map at `map_path`,
    default the project's map; INPUTS) has moved since. The one door every Python reader goes through."""
    path = path or RECORD
    if not os.path.exists(path):
        raise PeopleStale("no %s: run `python3 -m bake.folk write` (the release's people step) before reading a room's people" % path)
    with open(path, encoding="utf-8") as handle:
        document = json.load(handle)
    if map_path is None:
        from bake import paths
        map_path = paths.map_path()
    now = input_sums(map_path, project)
    moved = sorted(k for k, v in now.items() if (document.get("inputs") or {}).get(k) != v)
    if moved:
        raise PeopleStale("%s is stale: %s moved since it was written; run `python3 -m bake.folk write`" % (path, ", ".join(moved)))
    return document


@functools.lru_cache(maxsize=None)
def recorded(path=None, map_path=None):
    """data/world/people.json's {overlay key: people}, held (load_record())."""
    return dict(load_record(path, map_path).get("people") or {})


@functools.lru_cache(maxsize=None)
def recorded_ids(path=None, map_path=None):
    """data/world/people.json's {MMapper id (str): people}, held (load_record())."""
    return ids_of(load_record(path, map_path))


def people_of_id(room_id, recorded=None):
    """The people of the room of MMapper id `room_id` ("" for none): the tools' question (O1). `recorded`: a fixture {id: people}."""
    return (recorded if recorded is not None else recorded_ids()).get(str(room_id), "")


def ids_of(document):
    """{MMapper id (str): people} of a people.json document."""
    return dict((document or {}).get("ids") or {})


def people_of(key, recorded_people=None):
    """The people who built the room of overlay key `key` ("" for none): the one question every Python reader asks (O1)."""
    return (recorded_people if recorded_people is not None else recorded()).get(key, "")


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description="The people of every room (facts.json place.people): the release's people step.")
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("write", help="write people.json from the map and the stage 0-2 inputs")
    one.add_argument("--map", default=None)
    one.add_argument("--out", default=RECORD)
    two = sub.add_parser("check", help="exit 1 where people.json is missing or stale")
    two.add_argument("--map", default=None)
    two.add_argument("--record", default=RECORD)
    a = parser.parse_args(argv)
    from bake import paths
    map_path = a.map or paths.map_path()
    if a.what == "write":
        write_people(map_path, a.out)
        return 0
    try:
        load_record(a.record, map_path)
    except PeopleStale as error:
        print(error)
        return 1
    print("people: %s is current" % a.record)
    return 0


if __name__ == "__main__":
    sys.exit(main())
