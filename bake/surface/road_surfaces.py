"""Road surfaces and conditions for the cover map (FEAT.248, the land cover track's "roads and trails" step 1): what each road room's way is
made of underfoot and how it is kept, decided once here and drawn by the land shader (road_surface.gdshaderinc), which decides nothing.

A road room is a room the land holds that carries a way: ROAD terrain, an exit with MUME's ROAD flag, a trail by its name
(bake/rooms/trail_rooms.py trail_name()), a city's street, or a room whose words say what its way is. Its surface (cover_codecs.ROAD_SURFACES)
and condition (ROAD_CONDITIONS), by the first rule that says one:

  1. "reading": the land reading's lc-3 `road.surface` (tools/land_fields.py check_road(): a surface whose word is not in its quote is
     already `unknown` there); its condition where it names one. Its `paved` or `cobbles` is cut stone (`flagstones`, `setts`) where
     the words (rule 2) say cut stone; otherwise the land draws them as fieldstones.
  roads-4: a country way's stone kind (rules 1 and 2) is its builders' where the readings' `provenance.built_by` names a people
     (road_words.json `builders`, `builder_looks`: Elves white stone, dwarves tiles, Dúnedain flags, orcs rough stones, hobbits fieldstones).
  2. "words": data/vocab/road_words.json over the room's stored readings' `ground.path` rows (data/world/readings, the kind and its
     quote) and the lc-3 road quote; ways whose words match no surface are counted (`unmapped`), never guessed.
  0. "street": a city street laid in stone takes its floor's look before every rule (the recorded street, MaterialRule.street_floor() shipped by the found refresh, flags
     `flagstones`, cobbles `setts`, broken paving `broken`), so the land's way and the room's floor are one stone (roads-3, the user
     2026-11-18: "two types of paved road, one layered above the other").
  3. "street": a city street of earth, sand or gravel (its recorded street) as that.
  3b. "floor": a country way whose own materials reading STATES a stone floor (readings_materials.json `floor` with `how.floor`
     "stated": "The ground in front of the entrance is covered with huge tiles", 11446 the Outer Castlegate) is that stone (FLOOR_STONE),
     its builders' look over it, a ruined or worn state its condition; before rule 4, so a room the words pave never borrows a
     neighbour's earth (it did once taken out of its instance, whose floor had drawn the tiles).
  4. "road": the nearest road room along its way (its exits, NEIGHBOUR_STEPS) whose rules 1-2 say one: a stretch of road keeps its paving.
  5. "area": its area's sure vote of the rooms of rules 1-2 of the same kind (street or country way; AREA_MIN, AREA_SHARE).
  6. "terrain": TERRAIN_DEFAULT (the looks the land drew before: an earth road, the hills' gravel).
The condition, where nothing says it: the nearest along the road, the area's sure vote, else `kept` on a street and `worn` elsewhere.

The road that runs into a town drawn beside its rooms (world.json `surface.paint.site_roads`, `town`: bake/paint/site_roads.py) is the most used
there: used_most() wears its earth to deep ruts, whatever rule named it, from the room at the gate to the town's own cell.

cells(): each road room's cell, then the cells round them with none (the corridors between the rooms' plates that a way crosses) take the
nearest road cell's, over SPREAD rings; way_cells() wears the towns' roads after that, in their own cells alone, so no land beside them takes
another way for it; cover_stage writes them into the region texel (cover_codecs.pack_region()).
"""
from __future__ import annotations

import collections
import json
import os
import re

from bake.shared import cover_codecs as cc
from bake.shared import found_layer, keyed_table

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORDS = os.path.join(PROJECT, "data", "vocab", "road_words.json")
MATERIALS = os.path.join(PROJECT, "data", "overlays", "readings_materials.json")
STORED = os.path.join(PROJECT, "data", "world", "readings")
FOUND = found_layer.PATH

ROAD_TERRAINS = ("FIELD", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "FOREST", "SHALLOW", "CITY")
TERRAIN_DEFAULT = {"ROAD": "dirt", "FIELD": "dirt", "FOREST": "dirt", "BRUSH": "dirt", "SHALLOW": "mud", "HILLS": "gravel",
                   "MOUNTAINS": "stony", "CITY": "cobbles"}
STREET_SURFACES = {"flags": "flagstones", "cobbles": "setts", "broken": "broken", "earth": "dirt", "sand": "sand", "gravel": "gravel",
                   "elven": "white_stone", "dwarven": "dwarven_tiles"}
STREET_PEOPLE = ("elven", "dwarven")
STREET_STONE = ("flags", "cobbles", "broken") + STREET_PEOPLE
CUT = {"paved": ("flagstones", "setts"), "cobbles": ("flagstones", "setts")}
FLOOR_STONE = {"flagstones": "flagstones", "cobbles": "cobbles", "tiles": "flagstones", "marble": "white_stone"}
FLOOR_STATE = {"ruined": "ruined", "worn": "worn"}
CONDITION_DEFAULT = {"street": "kept", "country": "worn"}
NEIGHBOUR_STEPS = 3
AREA_MIN = 3
AREA_SHARE = 0.5
SPREAD = 2
UNMAPPED_LISTED = 40


def load_words(path=WORDS):
    """(ignore pattern, [(surface, pattern)], [(condition, pattern)]) of data/vocab/road_words.json, compiled case-blind."""
    with open(path, encoding="utf-8") as handle:
        table = json.load(handle)
    ignore = re.compile("|".join("(?:%s)" % p for p in table["ignore"]), re.I) if table.get("ignore") else None
    surface = [(k, re.compile(p, re.I)) for k, p in table["surface"]]
    condition = [(k, re.compile(p, re.I)) for k, p in table["condition"]]
    for k, _p in surface:
        assert k in cc.ROAD_SURFACES and k != "unknown", "road_words.json: %s is no road surface" % k
    for k, _p in condition:
        assert k in cc.ROAD_CONDITIONS, "road_words.json: %s is no road condition" % k
    return ignore, surface, condition


def load_builders(path=WORDS):
    """(what pattern, [(people, pattern)], {people: {surface: surface}}) of road_words.json's builder table (roads-4)."""
    with open(path, encoding="utf-8") as handle:
        table = json.load(handle)
    what = re.compile(table.get("builder_what") or "$^", re.I)
    people = [(k, re.compile(p, re.I)) for k, p in table.get("builders", [])]
    looks = table.get("builder_looks", {})
    for k, rows in looks.items():
        for a, b in rows.items():
            assert a in cc.ROAD_SURFACES and b in cc.ROAD_SURFACES, "road_words.json: builder_looks %s: %s -> %s" % (k, a, b)
    return what, people, looks


def builder_of(stored, builders):
    """The people (a `builders` key) who made the way, by the stored reading's `provenance.built_by` rows: a {who, what} row whose `what`
    is a way (road, trail, path ...), or a plain row of a stated or implied basis; the first that names a people. None when none."""
    what, people, _looks = builders
    for row in (stored or {}).get("features") or []:
        if not (isinstance(row, list) and row[:2] == ["provenance", "built_by"] and len(row) > 2):
            continue
        who, said = row[2], ""
        if isinstance(who, dict):
            who, said = str(who.get("who", "")), str(who.get("what", ""))
            if not what.search(said):
                continue
        elif (row[3] if len(row) > 3 else "") not in ("stated", "implied"):
            continue
        who = str(who).strip().lower()
        found = next((k for k, p in people if p.search(who)), None)
        if found:
            return found
    return None


def words_say(text, words):
    """(surface or None, condition or None) the word list finds in `text` (ignored phrases cut out first)."""
    ignore, surface, condition = words
    text = text or ""
    if ignore is not None:
        text = ignore.sub(" ", text)
    s = next((k for k, p in surface if p.search(text)), None)
    c = next((k for k, p in condition if p.search(text)), None)
    return s, c


def path_texts(stored):
    """The texts of a stored reading's `ground.path` rows (its kind, a dict's values, and its quote)."""
    out = []
    for row in (stored or {}).get("features") or []:
        if isinstance(row, list) and row[:2] == ["ground", "path"]:
            kind = row[2] if len(row) > 2 else ""
            kind = " ".join(str(v) for v in kind.values()) if isinstance(kind, dict) else str(kind or "")
            if kind.lower() == "none":
                continue
            out.append(" ".join([kind] + [str(q) for q in row[4:5] if q]))
    return out


def lc3_road(reading):
    """(surface or None, condition or None, quote) of an lc-3 entry's `road.surface` (None where unknown)."""
    surface = ((reading or {}).get("road") or {}).get("surface")
    if not (isinstance(surface, list) and len(surface) >= 2):
        return None, None, ""
    s = surface[0] if surface[0] in cc.ROAD_SURFACES and surface[0] != "unknown" else None
    c = surface[1] if surface[1] in cc.ROAD_CONDITIONS else None
    return s, c, str(surface[3] or "") if len(surface) > 3 else ""


def recorded_streets(path=FOUND):
    """{room id: what its street is laid in} of every CITY room: found.json's `bake.streets`, shipped by the found refresh's bake step
    (tools/found_gd/steps/bake_answer.gd, MaterialRule.street_floor(), the one rule; "" its paving, here "flags"). {} where the record holds none
    yet (a found layer from before FIX.800 step 7: no street looks; the next refresh writes them). A missing or unreadable found layer
    is refused."""
    from bake.inputs.spaces import found_part
    streets = found_part(path)["bake"].get("streets") or {}
    return {str(k): (str(v) or "flags") for k, v in streets.items()}


def street_surface(said, materials):
    """A CITY room's street look: `said`, its recorded street (recorded_streets()), its people's own stone where the town is paved
    (STREET_PEOPLE: the Elves' paving, the dwarves' tiles; `materials` its readings' materials)."""
    return materials["culture"] if said == "flags" and materials.get("culture") in STREET_PEOPLE else said


def own_road(terrain, reading, stored, street, words, census=None, builders=None, materials=None):
    """Rules 0-3b for one room: (surface or None, condition or None, basis or None). `reading` its lc-3 entry, `stored` its stored reading,
    `street` a CITY room's street_surface() (else None), `materials` its readings_materials entry (rule 3b). `census` counts the ways whose
    words name no surface (`unmapped`, a Counter of texts)."""
    s, c, quote = lc3_road(reading)
    texts = path_texts(stored) + ([quote] if quote else [])
    ws, wc = None, None
    for text in texts:
        ts, tc = words_say(text, words)
        ws, wc = ws or ts, wc or tc
    c = c or wc
    if terrain == "CITY" and street in STREET_STONE:
        return STREET_SURFACES[street], c, "street"
    folk = builder_of(stored, builders) if builders is not None and terrain != "CITY" else None
    looks = builders[2].get(folk, {}) if folk else {}
    if s:
        s = ws if s in CUT and ws in CUT[s] else s
        return looks.get(s, s), c, "reading"
    if ws:
        if looks.get(ws, ws) != ws and census is not None:
            census["builders"] = census.get("builders", 0) + 1
        return looks.get(ws, ws), c, "words"
    if terrain != "CITY":
        stone = stated_floor(materials)
        if stone:
            return looks.get(stone, stone), c or FLOOR_STATE.get(str((materials or {}).get("state", ""))), "floor"
    if census is not None and texts:
        census.setdefault("unmapped", collections.Counter())[texts[0].lower()[:60]] += 1
    if terrain == "CITY":
        return STREET_SURFACES.get(street, "flagstones"), c, "street"
    return None, c, None


def stated_floor(materials):
    """Rule 3b: the road surface of a stone floor the room's own words state (readings_materials `floor`, `how.floor` "stated"), else None."""
    materials = materials or {}
    if (materials.get("how") or {}).get("floor") != "stated":
        return None
    return FLOOR_STONE.get(str(materials.get("floor", "")))


def is_road_room(room, stored, reading):
    """Whether a room carries a way the land draws: ROAD terrain, a ROAD-flagged exit, a trail name, a city street, or words of its way."""
    from bake.rooms import trail_rooms
    if room["terrain"] not in ROAD_TERRAINS:
        return False
    if room["terrain"] in ("ROAD", "CITY") or room.get("road_exit") or trail_rooms.trail_name(room.get("name")):
        return True
    return bool(path_texts(stored)) or lc3_road(reading)[0] is not None


def decide(rooms, own):
    """Rules 4-6. `rooms` {id: {"terrain", "area", "exits": [ids]}}, `own` {id: (surface, condition, basis)} of own_road(). Returns {id:
    (surface, condition, basis)} for every room of `own`: a room with no surface takes the nearest along its road (the road rooms its exits
    reach, within NEIGHBOUR_STEPS; of two at one step the more, then the name), then its area's sure vote of its kind (street or country
    way: AREA_MIN votes, the top AREA_SHARE of them), then its terrain's. Its condition likewise, else CONDITION_DEFAULT."""
    def kind(rid):
        return "street" if rooms[rid]["terrain"] == "CITY" else "country"

    def nearest(rid, pick):
        seen, frontier = {rid}, [rid]
        for _step in range(NEIGHBOUR_STEPS):
            found, nxt = collections.Counter(), []
            for here in frontier:
                for there in rooms[here].get("exits", ()):
                    if there in seen or there not in own:
                        continue
                    seen.add(there)
                    nxt.append(there)
                    v = pick(there)
                    if v and kind(there) == kind(rid):
                        found[v] += 1
            if found:
                return sorted(found.items(), key=lambda e: (-e[1], e[0]))[0][0]
            frontier = nxt
        return None

    def area_vote(counter):
        total = sum(counter.values())
        best = sorted(counter.items(), key=lambda e: (-e[1], e[0]))
        return best[0][0] if best and total >= AREA_MIN and best[0][1] >= AREA_SHARE * total else None

    votes, cvotes = collections.defaultdict(collections.Counter), collections.defaultdict(collections.Counter)
    for rid, (s, c, basis) in own.items():
        key = (rooms[rid]["area"], kind(rid))
        if basis in ("reading", "words"):
            votes[key][s] += 1
        if c:
            cvotes[key][c] += 1
    sure = {rid: v[0] for rid, v in own.items() if v[2] in ("reading", "words")}
    said = {rid: v[1] for rid, v in own.items() if v[1]}
    out = {}
    for rid in sorted(own):
        s, c, basis = own[rid]
        key = (rooms[rid]["area"], kind(rid))
        if not s:
            s, basis = nearest(rid, sure.get), "road"
        if not s:
            s, basis = area_vote(votes[key]), "area"
        if not s:
            s, basis = TERRAIN_DEFAULT.get(rooms[rid]["terrain"], "dirt"), "terrain"
        c = c or nearest(rid, said.get) or area_vote(cvotes[key]) or CONDITION_DEFAULT[kind(rid)]
        out[rid] = (s, c, basis)
    return out


BREAKS = ("paved", "cobbles", "broken", "white_stone", "flagstones", "setts", "dwarven_tiles", "stony", "rutted")


def floor_condition(surface, condition, state):
    """The condition a road keeps in a room of desolation `state` (bake/surface/desolation.py): at least overgrown in an overgrown room; in a ruined or razed
    one ruined on broken-able paving, else overgrown. Never kinder than `condition`."""
    if state == "overgrown":
        floor = "overgrown"
    elif state in ("ruined", "razed"):
        floor = "ruined" if surface in BREAKS else "overgrown"
    else:
        return condition
    order = cc.ROAD_CONDITIONS
    return floor if order.index(floor) > order.index(condition) else condition


TRODDEN = ("dirt", "grassy")


def used_most(roads, site_roads):
    """`roads` (decide()'s, changed in place) with the road into each town worn as the most used: earth is `rutted`, and no such road is `kept` or
    `overgrown`; stone, gravel and a ruined road stay what they are. Returns {town's cell (x, y): its road}, of two roads into one the more ruts."""
    towns = {}
    for site in site_roads:
        rid = site["room"]
        if not site["town"] or rid not in roads:
            continue
        surface, condition, basis = roads[rid]
        roads[rid] = ("rutted" if surface in TRODDEN else surface, "worn" if condition in ("kept", "overgrown") else condition, basis)
        cell = tuple(site["cell"])
        towns[cell] = max(towns.get(cell, roads[rid]), roads[rid], key=lambda road: cc.ROAD_ROWS[road[0]][7])
    return towns


def cells(placed, roads, shape, spread=SPREAD):
    """{(column, row): (surface number, condition number)}: each road room's cell (`placed` [(id, cell, priority)], the smaller priority
    wins), then the cells with none round them, ring by ring over `spread` rings, the nearest road cell's (a side neighbour before a corner
    one, then the lower surface number: deterministic)."""
    rows, cols = shape
    out, rank = {}, {}
    for rid, (cx, cy), prio in placed:
        if rid not in roads or not (0 <= cx < cols and 0 <= cy < rows):
            continue
        if (cx, cy) not in out or prio < rank[(cx, cy)]:
            s, c, _b = roads[rid]
            out[(cx, cy)], rank[(cx, cy)] = (cc.ROAD_SURFACES.index(s), cc.ROAD_CONDITIONS.index(c)), prio
    taken = set(out)
    for _ring in range(spread):
        grown = {}
        for (cx, cy) in sorted(taken):
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)):
                n = (cx + dx, cy + dy)
                if n in out or not (0 <= n[0] < cols and 0 <= n[1] < rows):
                    continue
                cand = (0 if dx == 0 or dy == 0 else 1, out[(cx, cy)])
                if n not in grown or cand < grown[n]:
                    grown[n] = cand
        for n, (_d, v) in grown.items():
            out[n] = v
        taken = set(grown)
    return out


def way_cells(placed, roads, site_roads, box, shape):
    """cells() of the rooms' ways as decided, then the most used roads (used_most(), which changes `roads`) in the cells of their own rooms and of
    their towns: what a neighbour takes never turns on the wear."""
    out = cells(placed, roads, shape)
    towns = used_most(roads, site_roads)
    placed = placed + [(cell, (cell[0] - box["west"], box["north"] - cell[1]), 0) for cell in towns]
    out.update(cells(placed, {**roads, **towns}, shape, spread=0))
    return out


def load_materials(path=MATERIALS):
    """{reading key: its materials' state, culture, floor and how.floor} of the readings' materials layer. A missing layer is refused, never read as no materials: the desolation record
    and the roads keep what they make by their inputs, and a record made without the layer is not the record."""
    try:
        rooms = keyed_table.load(path)["rooms"]
    except FileNotFoundError as error:
        raise FileNotFoundError("the readings' materials layer is missing: %s" % path) from error
    taken = keyed_table.columns(rooms, ("materials", "state"), ("materials", "culture"), ("materials", "floor"), ("materials", "how", "floor"))
    return {key: row["materials"] for key, row in taken.items()}


def load_stored(path=STORED):
    """{reading key: stored reading} of data/world/readings (the newest prompt's)."""
    from bake.inputs import room_reading as rr
    return rr.stored_readings([path]) if os.path.isdir(path) else {}


def run(mm, keys, heights, readings, area_of, say=None, words_path=WORDS, materials_path=MATERIALS, stored_path=STORED, found_path=None, desolation=None):
    """Every road room's (surface, condition, basis) of the map `mm` (room_reading.load()), `keys` {id: reading key}, `heights` heights.json's
    rooms, `readings` the lc-3 entries, `area_of(id)` its area. Returns ({id: (surface, condition, basis)}, census)."""
    from bake.inputs import room_reading as rr
    words = load_words(words_path)
    builders = load_builders(words_path)
    materials = load_materials(materials_path)
    streets = recorded_streets(found_path or FOUND)
    stored = load_stored(stored_path)
    census = {}
    rooms, own = {}, {}
    for rid, row in heights.items():
        m = mm.get(int(rid)) if rid.isdigit() else None
        if not row.get("core") or m is None:
            continue
        key = keys.get(int(rid)) or ""
        room = {"terrain": m["terrain"], "name": m.get("name") or "",
                "road_exit": any("ROAD" in m["xf"].get(d, ()) for d in rr.exit_dirs(m))}
        if not is_road_room(room, stored.get(key), readings.get(key)):
            continue
        room["area"] = area_of(int(rid))
        room["exits"] = [str(t) for d in rr.exit_dirs(m) for t in m["exs"][d]]
        rooms[rid] = room
        street = street_surface(streets[rid], materials.get(key, {})) if m["terrain"] == "CITY" and rid in streets else None
        own[rid] = own_road(room["terrain"], readings.get(key), stored.get(key), street, words, census, builders, materials.get(key))
    roads = decide(rooms, own)
    floored = 0
    for rid, (s, c, b) in list(roads.items()):
        if desolation and not own[rid][1]:
            f = floor_condition(s, c, desolation.get(rid))
            if f != c:
                roads[rid] = (s, f, b)
                floored += 1
    unmapped = census.pop("unmapped", collections.Counter())
    census.update({"rooms": len(roads), "floored_by_desolation": floored, "builder_looks": census.pop("builders", 0), "surfaces": dict(collections.Counter(s for s, _c, _b in roads.values())),
                   "conditions": dict(collections.Counter(c for _s, c, _b in roads.values())),
                   "basis": dict(collections.Counter(b for _s, _c, b in roads.values())),
                   "unmapped": sum(unmapped.values()), "unmapped_words": dict(unmapped.most_common(UNMAPPED_LISTED))})
    if say:
        say("roads: %d road rooms; surfaces %s; by %s; %d ways' words unmapped" % (
            len(roads), ", ".join("%s %d" % kv for kv in sorted(census["surfaces"].items(), key=lambda e: -e[1])),
            ", ".join("%s %d" % kv for kv in sorted(census["basis"].items())), census["unmapped"]))
    return roads, census
