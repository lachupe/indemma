"""Desolation states (FEAT.318 step 1): ONE record per room of how kept its place and ground are, decided once here from what the readings and the
words already say (no paid reading) and drawn by the systems that exist (the cover's state bits, the roads' condition), which decide nothing.

  state  kept | worn | overgrown | ruined | razed       a severity line (abandoned, neglected, forgotten ... are words for overgrown)
  marks  a subset of {burned, blighted}                 orthogonal to the line (a ruin can be overgrown AND burned; a living field blighted)
  basis  materials | land | words | neighbour | none    the source of the state; marks carry their own (`mark_basis`)

Merge order, the first sure source wins per field:
  1. materials.state of the room's readings (data/overlays/readings_materials.json) through desolation_words.json `materials`.
  2. lc-3 cover.state: burnt -> mark burned, withered -> mark blighted (`lc3`). Fallow and harvested are farming, no desolation.
  3. the room's name and description through data/vocab/desolation_words.json (ignore cut first; a `kept` word makes a weak (overgrown) word nothing; in a FOREST a words-only overgrown is the forest's own undergrowth unless a built thing stands beside the word).
  4. a room with no state whose words name a farm part and whose side neighbour (n, e, s, w; one ring) has a ruined or razed state of its OWN
     takes overgrown, basis neighbour. Burned and blighted are never lent.
  5. kept, basis none.
The appliers: bake/cover_stage.py apply() (ground state and weeds, where lc-3 says no state), bake/road_surfaces.py floor_condition()."""
from __future__ import annotations

import collections
import json
import os
import re

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS = os.path.join(PROJECT, "data", "vocab", "desolation_words.json")
STATES = ("kept", "worn", "overgrown", "ruined", "razed")
MARKS = ("burned", "blighted")
BASES = ("materials", "land", "words", "neighbour", "none")
SIDES = ("n", "e", "s", "w")
RUINED = ("ruined", "razed")          # the states the appliers of step 2 (side kits, field walls, ruin bodies, building models) draw as a ruin
DESOLATED = ("overgrown", "ruined", "razed")      # a place gone back to the land or worse: its fences rot, its old walls stand as a ruin course
PIECES_MOST = 3                       # step 3: at most this many desolation pieces (counted cover accents) a room
QUOTE_LEN = 80
BUILT_WINDOW = 40
UNMAPPED_LISTED = 30
# a word that says something is wrong with a place; a room whose words hold one that no pattern took is counted, never guessed
SORT_HINT = re.compile(r"\b(?:ruin\w*|abandon\w*|derelict|decay\w*|rot(?:ten|ting)|crumbl\w*|desolat\w*|blight\w*|wither\w*|burn\w+|razed|"
                       r"dilapidat\w*|neglect\w*|overgrown|collapse\w*|forsaken|barren)\b", re.I)


def load_words(path=WORDS):
    """The compiled vocabulary of data/vocab/desolation_words.json."""
    with open(path, encoding="utf-8") as handle:
        t = json.load(handle)
    for k, v in t["materials"].items():
        assert v in STATES, "desolation_words.json: materials %s -> %s is no state" % (k, v)
    for k, v in t["lc3"].items():
        assert v in MARKS, "desolation_words.json: lc3 %s -> %s is no mark" % (k, v)
    for k, _p in t["state"]:
        assert k in STATES, "desolation_words.json: %s is no state" % k
    for k, _p in t["marks"]:
        assert k in MARKS, "desolation_words.json: %s is no mark" % k
    return {"materials": t["materials"], "lc3": t["lc3"],
            "ignore": re.compile("|".join("(?:%s)" % p for p in t["ignore"]), re.I) if t.get("ignore") else None,
            "kept": re.compile(t["kept"], re.I) if t.get("kept") else None,
            "nature": re.compile(t["nature"], re.I) if t.get("nature") else None,
            "built": re.compile(t["built"], re.I) if t.get("built") else None,
            "state": [(k, re.compile(p, re.I)) for k, p in t["state"]],
            "marks": [(k, re.compile(p, re.I)) for k, p in t["marks"]],
            "farm": re.compile(t["farm_parts"], re.I),
            "elsewhere": re.compile(t["elsewhere"], re.I) if t.get("elsewhere") else None,
            "pieces": [dict(row, words=re.compile(row["words"], re.I) if row.get("words") else None) for row in t.get("pieces") or ()]}


def own_text(text, words):
    """`text` without the sentences that place a thing elsewhere (desolation_words.json `elsewhere`: "to the north lies the farmhouse", "a barn on the east side
    of the yard"): the building a room's own pieces (`own` rows) are drawn for must stand in this room, not be a neighbour's."""
    if words.get("elsewhere") is None:
        return text or ""
    return " ".join(x for x in re.split(r"(?<=[.!?])\s+", text or "") if not words["elsewhere"].search(x))


def pieces_of(rec, text, terrain, words):
    """Step 3: the desolation pieces of a room, [(accent, size)] in order (desolation_words.json `pieces`): every row whose states, marks,
    terrains and words hold for the record `rec` (own_record()) and the room's text and terrain, each accent once, at most PIECES_MOST. A kept room
    with no mark has none."""
    if rec["state"] == "kept" and not rec["marks"]:
        return []
    out = []
    own = own_text(text, words)
    for row in words["pieces"]:
        if row["accent"] in (a for a, _s in out):
            continue
        if row.get("states") and rec["state"] not in row["states"]:
            continue
        if any(m not in rec["marks"] for m in row.get("marks") or ()):
            continue
        if row.get("terrains") and terrain not in row["terrains"]:
            continue
        if row["words"] is not None and not row["words"].search(own if row.get("own") else text or ""):
            continue
        out.append((row["accent"], row["size"]))
    return out[:PIECES_MOST]


def words_say(text, words):
    """(state or None, {mark: quote}, state quote) the words find in `text` (ignored phrases cut out; a kept word cancels an overgrown one)."""
    text = text or ""
    if words["ignore"] is not None:
        text = words["ignore"].sub(" ", text)
    state, quote = None, ""
    for k, p in words["state"]:
        m = p.search(text)
        if m:
            state, quote = k, text[max(0, m.start() - 20):m.end() + 20].strip()[:QUOTE_LEN]
            break
    if state == "overgrown" and words["kept"] is not None and words["kept"].search(text):
        state, quote = None, ""
    marks = {}
    for k, p in words["marks"]:
        m = p.search(text)
        if m:
            marks[k] = text[max(0, m.start() - 20):m.end() + 20].strip()[:QUOTE_LEN]
    return state, marks, quote


def forest_natural(text, words):
    """True where a words-only overgrown state in a FOREST is the forest's own undergrowth: no overgrown word of the cut text stands within
    BUILT_WINDOW characters (one sentence) of a built thing (road, ruin, hut, fence, bridge ...); then it is a made thing gone wild, not nature."""
    if words["ignore"] is not None:
        text = words["ignore"].sub(" ", text or "")
    if words["built"] is None:
        return True
    over = dict(words["state"]).get("overgrown")
    for m in over.finditer(text):
        lo, hi = max(0, m.start() - BUILT_WINDOW), m.end() + BUILT_WINDOW
        for part in re.split(r"[.!?\n]", text[lo:hi]):
            if m.group(0) in part and words["built"].search(part):
                return False
    return True


def own_record(material_state, lc3_state, text, words, name=""):
    """One room's own record (rules 1-3): {"state", "marks": [..], "basis", "mark_basis": {mark: basis}, "quote"}; state kept with basis none
    where nothing says one."""
    state, basis, quote = "kept", "none", ""
    said = words["materials"].get(material_state or "")
    if said:
        state, basis, quote = said, "materials", "materials.state " + material_state
    ws, wmarks, wquote = words_say(text, words)
    if basis == "none" and ws:
        state, basis, quote = ws, "words", wquote
    marks, mark_basis = [], {}
    land = words["lc3"].get(lc3_state or "")
    if land:
        marks.append(land)
        mark_basis[land] = "land"
    for k in MARKS:
        if k in wmarks and k not in mark_basis:
            marks.append(k)
            mark_basis[k] = "words"
            quote = quote or wmarks[k]
    if basis == "none" and marks:
        basis = "land" if any(b == "land" for b in mark_basis.values()) else "words"
    # strong: the place's own field (materials.state) or the room's NAME says it (a description-only word or a neighbour is weak)
    ns = words_say(name, words)[0] if name else None
    if basis == "words" and ns:
        state, quote = ns, words_say(name, words)[2]
    strong = basis == "materials" or (basis == "words" and bool(ns))
    return {"state": state, "marks": sorted(marks), "basis": basis, "mark_basis": mark_basis, "quote": quote, "strong": strong}


def lend(records, rooms, words):
    """Rule 4. `records` {id: own_record()}, `rooms` {id: {"text", "sides": [ids n e s w]}}. A room that is kept (basis none) and whose words name a
    farm part, with a side neighbour whose OWN state is ruined or razed, takes overgrown (basis neighbour); one ring only (own states count).
    Returns the number of rooms changed."""
    changed = 0
    own = {rid: r["state"] for rid, r in records.items()}
    for rid, rec in records.items():
        if rec["basis"] != "none" or rec["marks"] or rid not in rooms or not words["farm"].search(rooms[rid]["text"]):
            continue
        near = [own.get(n) for n in rooms[rid].get("sides", ()) if n in own]
        if any(s in ("ruined", "razed") for s in near):
            rec.update(state="overgrown", basis="neighbour", quote="beside a ruined room")
            changed += 1
    return changed


def run(mm, keys, heights, readings, materials, say=None, words_path=WORDS):
    """Every outdoor room's record of the map `mm` (room_reading.load()): `keys` {id: reading key}, `heights` heights.json's rooms, `readings` the
    lc-3 entries, `materials` {reading key: materials} (road_surfaces.load_materials()). Returns ({id: record}, census)."""
    from bake import room_reading as rr
    words = load_words(words_path)
    records, rooms, unmapped = {}, {}, collections.Counter()
    for rid, row in heights.items():
        m = mm.get(int(rid)) if rid.isdigit() else None
        if not row.get("core") or m is None or m["terrain"] in ("INDOORS", "CAVERN", "TUNNEL", "UNDERWATER"):
            continue
        key = keys.get(int(rid)) or ""
        text = "%s\n%s" % (m.get("name") or "", m.get("desc") or "")
        lc3 = (((readings or {}).get(key) or {}).get("cover") or {}).get("state")
        rec = own_record((materials.get(key) or {}).get("state"), lc3, text, words, m.get("name") or "")
        natural = False
        if rec["basis"] == "words" and rec["state"] == "overgrown" and m["terrain"] == "FOREST" and forest_natural(text, words):
            rec.update(state="kept", basis="none", quote="", strong=False)        # a forest's undergrowth is overgrown by nature
            natural = True
        records[rid] = rec
        rooms[rid] = {"text": text, "sides": [str(t) for d in SIDES if d in m["exs"] for t in m["exs"][d]]}
        if rec["basis"] == "none" and not rec["marks"]:
            cut = words["ignore"].sub(" ", text) if words["ignore"] else text
            cut = words["nature"].sub(" ", cut) if words["nature"] else cut
            hint = SORT_HINT.search(cut)
            if hint and hint.group(0).lower() == "overgrown" and (natural or (words["kept"] is not None and words["kept"].search(cut))):
                hint = None                                             # overgrown on purpose kept: a forest's own, or a kept word cancelled it
            if hint:
                unmapped[hint.group(0).lower()] += 1
    lent = lend(records, rooms, words)
    for rid, rec in records.items():
        m = mm[int(rid)]
        rec["pieces"] = pieces_of(rec, rooms[rid]["text"], m["terrain"], words)
    census = {"rooms": len(records), "lent": lent,
              "states": dict(collections.Counter(r["state"] for r in records.values())),
              "marks": dict(collections.Counter(k for r in records.values() for k in r["marks"])),
              "basis": dict(collections.Counter(r["basis"] for r in records.values())),
              "unmapped": sum(unmapped.values()), "unmapped_words": dict(unmapped.most_common(UNMAPPED_LISTED)),
              "pieces": dict(collections.Counter(a for r in records.values() for a, _s in r["pieces"]))}
    if say:
        say("desolation: %d outdoor rooms; states %s; marks %s; by %s; %d rooms hint a desolation no pattern took" % (
            len(records), ", ".join("%s %d" % kv for kv in sorted(census["states"].items())),
            ", ".join("%s %d" % kv for kv in sorted(census["marks"].items())), ", ".join("%s %d" % kv for kv in sorted(census["basis"].items())),
            census["unmapped"]))
    return records, census


def load_states(folder):
    """{room id: (state, marks)} of the record the cover stage wrote (`folder`/cover.json rooms' `desolation`); {} where the folder has none (an
    older bake): every room kept. The one way the side and building passes read the record (FEAT.318 step 2): never the words."""
    try:
        with open(os.path.join(folder, "cover.json"), encoding="utf-8") as handle:
            rooms = json.load(handle).get("rooms") or {}
    except (OSError, ValueError):
        return {}
    return {str(rid): (r["desolation"][0], tuple(r["desolation"][1])) for rid, r in rooms.items() if r.get("desolation")}


def ruined(states, rid):
    """Whether room `rid` is a ruin or razed in `states` (load_states())."""
    return (states or {}).get(str(rid), ("kept", ()))[0] in RUINED


def desolated(states, rid):
    """Whether room `rid` is overgrown, ruined or razed in `states` (DESOLATED): a place left to the land or worse."""
    return (states or {}).get(str(rid), ("kept", ()))[0] in DESOLATED


def burned(states, rid):
    """Whether room `rid` carries the burned mark in `states`."""
    return "burned" in (states or {}).get(str(rid), ("kept", ()))[1]


_MEMO = {}


def records_of(heights_rooms, map_path=None):
    """{room id: (state, marks)} of every outdoor room, made by run() from the map and the readings the cover stage reads (FEAT.318 step 2): for the
    land stage's building fronts, which run before cover.json is written. One process, one answer (memo by the room table's size)."""
    from bake import cover_stage, road_surfaces, room_reading as rr
    from bake import paths as store_paths
    key = (map_path or "", len(heights_rooms))
    if key not in _MEMO:
        mm = rr.load(map_path or store_paths.map_path())
        keys, _ = rr.by_key(mm)
        recs, _census = run(mm, keys, heights_rooms, cover_stage.load_readings(cover_stage.READINGS), road_surfaces.load_materials())
        _MEMO[key] = {str(rid): (r["state"], tuple(r["marks"])) for rid, r in recs.items()}
    return _MEMO[key]
