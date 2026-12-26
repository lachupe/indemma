"""How tall a storey and a door are for each people (folk): the reader of data/folk_sizes.json, the one home of the fact (facts.json
`folk.sizes`, ADR 0215). The game's reader is src/runtime/rooms/folk_size.gd; both read the file, so no number is copied.

    size_of(folk)   {"storey", "rise", "one_storey", "door_tall", "door_wide", "k"} of a people's row (unknown: the default row's)
    cave_of(folk)   {"height", "plan", "way", "head"} a hollow dug for them is drawn over the plain cave (1.0 each where none is said)
    folk_of(word)   the row a culture word names (`words`, else the word itself where it is a row), "" for none

The people of a room (place.people, O1): the rules (build_people()); the release's people step runs them on the piece store and
writes people.json (bake/people/transform_people.py, ADR 0256). Its freshness is the bake's one answer (bake/needs.py, `arg:people` held by
content); the record carries no input stamps.
"""
from __future__ import annotations

import json
import os

from bake.inputs.instance_types import TYPES
from bake.inputs.reading_rows import reading_refused
from bake.inputs.space_records import load_spaces
from bake.shared import hand_layer_files
from bake.shared.common import PROJECT
from bake.shared import code_ran

PATH = os.path.join(PROJECT, "data", "folk_sizes.json")
CAVE_KEYS = ("height", "plan", "way", "head")


@code_ran.memo()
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
# site as the hand set it (instances_hand.json, over its space's rooms as found.json and layout_hand.json list them, stage 2) > the room's own words (place_culture.json, a row whose `how.culture` is "desc"; not where the site reading names a people sized as that one) > as the site reading set it
# (readings_instances.json: a row taken as bake/planes/sites.py takes it, its culture over the rooms of its BUILT sites; the smallest place first
# where places nest) > place_culture's spread (place_culture.json) > the room's area's people, else its region's (regions.json) > "".
# The site rule's level (bake/planes/sites.py's rule pass, which gathers its spaces from the edge table) is gone (Fable: "people must not depend on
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
## The step's inputs, under the project (besides the map and found.json's `spaces`, hand_space_rooms()).
def _rel(path):
    return os.path.relpath(path, PROJECT).replace(os.sep, "/")


def _inputs():
    return (_rel(hand_layer_files.path_of("layout")), "data/overlays/readings_materials.json", _rel(hand_layer_files.path_of("readings")),
            _rel(hand_layer_files.path_of("instances")), "data/overlays/readings_instances.json", "data/overlays/place_culture.json",
            "data/overlays/regions.json", "data/folk_sizes.json")


INPUTS = _inputs()
RECORD = os.path.join(PROJECT, "data", "world", PEOPLE_FILE)


class PeopleStale(RuntimeError):
    """people.json is missing: the reader refuses rather than read no people (the 5 Shire houses that turned to Men's timber,
    2026-12-03, read a missing file as "no people"). Whether it is current is the bake's question (bake/needs.py), not the reader's."""


def people_word(word, doc=None):
    """The row a people word names ("numenorean" -> "dunedain", "orcish" -> "orc"), "" for none or NATURAL. Pure over the table."""
    return "" if str(word or "").strip().lower() == NATURAL else folk_of(word, doc)


def decide(said, region="", doc=None, home=False, inherited_region=False):
    """(people, source) of a room from `said`: [(source, word)] in the chain's order (hand first). The first word that names a row wins;
    NATURAL ends the chain at "". A hobbit outside the Shire (`region` not SHIRE) is Men's unless the hand said it or the place is named
    a hobbit's home (`home`: its own name, or the name of a site row it belongs to, says "hobbit hole" or "smial", bake/shared/words.py home_named; ADR 0422). Pure."""
    for source, word in said:
        raw = str(word or "").strip().lower()
        if not raw:
            continue
        if raw == NATURAL:
            return "", source
        people = people_word(raw, doc)
        if not people:
            continue
        if people == "hobbit" and region not in SHIRE and source not in HAND and not home:
            return "mannish", source
        if region in SHIRE and people != "hobbit" and source not in HAND:
            if inherited_region and people != "mannish":
                return people, source
            return "hobbit", source
        return people, source
    if region in SHIRE:
        return "hobbit", "shire"
    return "", ""


def size_as(people, doc=None):
    """The row whose door and storey a people's buildings take: its own where it states sizes, else its `size_as`. Pure."""
    doc = doc or table()
    row = doc["folks"].get(people) or {}
    return people if "k" in row else str(row.get("size_as") or doc["default"])


def _own_words(entry, site=""):
    """A place_culture entry's culture where the room's own words named it (how.culture "desc"), else ""; also "" where the site reading names a
    people sized as that very one (Beorning houses under "mannish"): the site's word is the closer one."""
    if not isinstance(entry, dict) or not isinstance(entry.get("materials"), dict):
        return ""
    how = entry["materials"].get("how")
    said = _culture(entry) if isinstance(how, dict) and how.get("culture") == "desc" else ""
    near = people_word(site.strip().lower()) if said and site else ""
    return "" if near and near != people_word(said) and size_as(near) == people_word(said) else said


def _culture(entry):
    """A layer entry's culture: its own, else its materials'."""
    if not isinstance(entry, dict):
        return ""
    own = entry.get("culture")
    materials = entry.get("materials")
    return str(own or (materials.get("culture") if isinstance(materials, dict) else "") or "")


def _read(rel, project=PROJECT):
    """An input's document ({} where it is missing); a hand layer through bake/inputs/hand_layers.py, the one reader of those files (BAKE.8)."""
    from bake.inputs import hand_layers
    path = os.path.join(project, rel)
    if any(rel == _rel(hand_layer_files.path_of(layer)) for layer in ("layout", "readings", "instances")):
        return hand_layers.read(path)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def layers(project=PROJECT):
    """{input path: document} of INPUTS ({} for a missing file)."""
    return {rel: _read(rel, project) for rel in INPUTS}


def hand_space_rooms(hand_rows, index=None):
    """{space: [overlay key]} of the spaces the hand's sites speak for: the space's own rooms as the found layer and the hand's
    layout spaces list them (instance_rules.load_spaces(): stage 2, no edge table, no frame). `index`: {overlay key: MMapper id}."""
    spaces = load_spaces()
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
    hand, read, unseated = [], [], []
    for space, row in (reading_rows or {}).items():
        if not isinstance(row, dict) or reading_refused(row) or not row.get("culture"):
            continue
        for d in row.get("sites") or ():
            typ = d.get("type") if d.get("type") in TYPES else row.get("type")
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


def _space_rooms(docs, keys):
    """{space: [overlay key]} of the hand's spaces (hand_space_rooms()) with `keys` {MMapper id: overlay key} of the whole map."""
    return hand_space_rooms((docs.get(INPUTS[3]) or {}).get("spaces"), {v: k for k, v in keys.items()})


def unseated(docs, keys, space_rooms=None):
    """[why] of the hand's lines no room takes: a hand site whose space lists no room, a layout_hand culture on a room not on the map
    (`keys`: {MMapper id: overlay key} of the whole map) or naming no people. Reads only the layers and the set of keys."""
    get = lambda rel: docs.get(rel) or {}       # noqa: E731
    if space_rooms is None:
        space_rooms = _space_rooms(docs, keys)
    out = list(_site_words(get(INPUTS[3]).get("spaces"), get("data/overlays/readings_instances.json").get("rows"), space_rooms)[2])
    hand_rooms = get(INPUTS[0]).get("rooms") or {}
    known = set(keys.values())
    for key in sorted(hand_rooms):
        word = _culture(hand_rooms[key])
        if word and key not in known:
            out.append("layout_hand %s: culture %r on a room not on this map" % (key, word))
        elif word and word.strip().lower() != NATURAL and not people_word(word):
            out.append("layout_hand %s: culture %r names no people (data/folk_sizes.json)" % (key, word))
    return out


def _empty_area_shire(mm, area_region):
    adj = {i: set() for i in mm}
    for i, room in mm.items():
        for targets in (room.get("exs") or {}).values():
            for t in targets or ():
                if t in mm:
                    adj[i].add(t)
                    adj[t].add(i)
    seen, out = set(), {}
    for start, room in mm.items():
        if start in seen or str(room.get("area") or ""):
            continue
        comp, border, queue = [], set(), [start]
        seen.add(start)
        while queue:
            cur = queue.pop()
            comp.append(cur)
            for nb in adj[cur]:
                nb_area = str(mm[nb].get("area") or "")
                if not nb_area:
                    if nb not in seen:
                        seen.add(nb)
                        queue.append(nb)
                else:
                    border.add(area_region.get(nb_area, ""))
        if border and all(reg in SHIRE for reg in border):
            reg = next(iter(border)) if len(border) == 1 else SHIRE[0]
            for i in comp:
                out[i] = reg
    return out


def _legend_fronts(docs):
    spaces = (docs.get(INPUTS[0]) or {}).get("spaces") or {}
    out = {}
    for rec in spaces.values():
        if not isinstance(rec, dict) or rec.get("family") != "legend":
            continue
        front = str(rec.get("front") or "").split(" ")[0]
        if not front:
            continue
        for key in rec.get("rooms") or ():
            out[str(key)] = front
    return out


def build_people(mm, docs=None, space_rooms=None, keys=None):
    """{"people": {overlay key: people}, "ids": {MMapper id: people}, "by": {overlay key: the chain's level that named it}, "census":
    {source: rooms}, "unseated": [why]} of every room of `mm` some source names a people for (the chain, decide()). `mm`: the map, or
    some of its rooms (room_reading.load()); `docs`: {input path: document} (layers()); `space_rooms`: {space: [overlay key]} of the
    hand's spaces (default hand_space_rooms()); `keys`: {MMapper id: overlay key} of the whole map (default: of `mm`), which the hand's
    spaces and the unseated lines read."""
    from bake.inputs import regions as regions_mod
    from bake.shared import keys as keys_mod
    docs = layers() if docs is None else docs
    get = lambda rel: docs.get(rel) or {}       # noqa: E731
    rooms_of = lambda rel: get(rel).get("rooms") or {}      # noqa: E731
    regions_doc = get("data/overlays/regions.json")
    keys = keys_mod.overlay_keys(mm) if keys is None else keys
    if space_rooms is None:
        space_rooms = _space_rooms(docs, keys)
    hand_sites, read_sites, _lines = _site_words(get(INPUTS[3]).get("spaces"), get("data/overlays/readings_instances.json").get("rows"),
                                                 space_rooms)
    from bake.shared.words import home_named
    site_hand, site_read, site_home = {}, {}, {}
    named_rows = (get(INPUTS[3]).get("spaces") or {}, get("data/overlays/readings_instances.json").get("rows") or {})
    for into, rows, named in ((site_hand, hand_sites, named_rows[0]), (site_read, read_sites, named_rows[1])):
        for rooms, word, space in rows:
            row = named.get(space)
            name = (row.get("name") if isinstance(row, dict) else "") or space.replace("-", " ")
            for key in rooms:
                if key not in into:
                    into[key] = word
                    site_home[key] = site_home.get(key) or home_named(name)
    hand_rooms = rooms_of(INPUTS[0])
    area_region = regions_mod.region_of_areas(regions_doc)
    empty_shire = _empty_area_shire(mm, area_region)
    areas, regs = regions_doc.get("areas") or {}, regions_doc.get("regions") or {}
    out, ids, census, by, silent, key_region = {}, {}, {}, {}, [], {}
    for i, room in mm.items():
        key = keys.get(i)
        area = str(room.get("area") or "")
        region = area_region.get(area, "") if area else empty_shire.get(i, "")
        key_region[key] = region
        said = [("hand", _culture(hand_rooms.get(key))),
                ("room reading", _culture(rooms_of("data/overlays/readings_materials.json").get(key))
                 or _culture(rooms_of(INPUTS[2]).get(key))),
                ("site hand", site_hand.get(key, "")),
                ("room words", _own_words(rooms_of("data/overlays/place_culture.json").get(key), site_read.get(key, ""))),
                ("site", site_read.get(key, "")),
                ("spread", _culture(rooms_of("data/overlays/place_culture.json").get(key))),
                ("area", _culture(areas.get(area))),
                ("region", _culture(regs.get(region)))]
        inherited_region = not area and bool(empty_shire.get(i))
        people, source = decide(said, region, home=home_named(room.get("name")) or site_home.get(key, False),
                                inherited_region=inherited_region)
        if people:
            out[key] = people
            ids[str(i)] = people
            by[key] = source
            census[source] = census.get(source, 0) + 1
        elif not source:
            silent.append((i, key, room, region))
    legend_fronts = _legend_fronts(docs)
    for i, key, room, region in silent:
        front = legend_fronts.get(key, "")
        front_people = out.get(front, "") if front else ""
        if not front_people:
            continue
        people, source = decide(
            [("legend front", front_people)], region or key_region.get(front, ""),
            home=home_named(room.get("name")) or site_home.get(key, False),
        )
        if people:
            out[key] = people
            ids[str(i)] = people
            by[key] = source
            census[source] = census.get(source, 0) + 1
    return {"people": dict(sorted(out.items())), "ids": ids, "by": dict(sorted(by.items())), "census": census,
            "unseated": unseated(docs, keys, space_rooms)}


def load_record(path=None):
    """A people.json document: it raises PeopleStale where the file is missing. The one door every Python reader goes through."""
    path = path or RECORD
    if not os.path.exists(path):
        raise PeopleStale("no %s: run the release's people step before reading a room's people" % path)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


@code_ran.memo()
def recorded(path=None):
    """data/world/people.json's {overlay key: people} (load_record())."""
    return dict(load_record(path).get("people") or {})


@code_ran.memo()
def recorded_ids(path=None):
    """data/world/people.json's {MMapper id (str): people} (load_record())."""
    return ids_of(load_record(path))


def people_of_id(room_id, recorded=None):
    """The people of the room of MMapper id `room_id` ("" for none): the tools' question (O1). `recorded`: a fixture {id: people}."""
    return (recorded if recorded is not None else recorded_ids()).get(str(room_id), "")


def ids_of(document):
    """{MMapper id (str): people} of a people.json document."""
    return dict((document or {}).get("ids") or {})


def people_of(key, recorded_people=None):
    """The people who built the room of overlay key `key` ("" for none): the one question every Python reader asks (O1)."""
    return (recorded_people if recorded_people is not None else recorded()).get(key, "")
