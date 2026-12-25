"""The knowledge layer: the facts into the solve, its settings and the relief reading (moved verbatim from
tools/world_bake.py (docs/tasks/optimize/PLAN.md B3), which re-exports every name)."""
from __future__ import annotations

import json
import os
import re
import sys

from bake.shared import dry_ground
from bake.shared.common import TOOLS as HERE, log


# --- The knowledge layer: facts into the solve ---------------------------------------------------
#
# docs/current/map-knowledge.md, "Terrain facts". The layer is a bake layer of its own: the facts
# (the terrain_fact pieces of step 1t, generated; data/world/terrain_facts_hand.json, the user's) say how the ground rises along
# an exit, which rooms are peaks, valleys and rivers, and which heights a hand pinned. They are applied one AREA
# at a time (data/world/pandora_areas.json), and only in the areas asked for: by default every area that is not
# a draft. MMapper's graph stays the truth: a fact needs an exit of the map between its two rooms, and the map's
# own exit flags (FALL, FLOW) outrank everything but a hand.
#
# - A `local_space` area (NOC): its rooms stand in a space of their own, so they take no height from the land and
#   give it none, whatever the client's own rules say of them, and the cells MMapper drew them in are ordinary land.
# - A `surface` area: its rooms are solved again from the facts, every room outside it held where the bake's first
#   solve left it (so the land outside an area is the same bytes with the layer and without it), and the land
#   between its rooms is built from the solved heights (area_land()).

# `reading` (TODO Y.1, docs/readings-proposals/heights.md): the room readings' soft facts, under the hand and the map's
# exits, over the old word cues they are to replace. A fact the generator wrote "held" (a context row, decision D
# "soft") is never applied. A fact of the Pandora map (source "pandora") is never applied either: Pandora only seeds
# a room's first position, it holds no slope or storey against the readings (the user, 2026-11-01).
SOURCE_RANK = {"hand": 1, "exits": 2, "exit_desc": 3, "reading": 5, "room_desc": 6}
# A peak fact also comes from a flank or a shoulder (the name's lift), which stands under the top: a "range" prior
# does not tie such a room to the heightmap's highest point near it.
RANGE_NOT_A_TOP = re.compile(r"\b(flank|slopes?|shoulder|side|ledge|below|beside|foot|base|bottom)\b", re.I)
LAYER_DEFAULTS = {
    # Hand drops (B.5, the Redhorn): beside a room whose words say the land falls away on a side with no way, the land
    # in a strip beyond that side is let down `depth` under the room, its edge wandering (drop_land()); never raised.
    # [{"room": "<map room id>", "side": "north|east|south|west", "depth": units, "reach": cells, "evidence": "..."}].
    "drops": [],
    # Hand climbs (the Great Gates, docs/current/map-layout.md, "Named places"): ways between two rooms, by hand, whose step may go up to the
    # entry's `limit` (default heights.climb_max) where a walked step would hold it to step_max or rough_step_max: a
    # flight of stairs the words name. Never a rule. [{"rooms": ["<map room id>", "<map room id>"], "limit": units,
    # "evidence": "..."}].
    "climbs": [],
    # Hand raises (the Great Gates): beside a room, the land in a strip beyond one side raised to `height` over the
    # room, a cliff face with its lip wandering, eased in over the first half cell and out over the strip's last cell
    # (raise_land()); never lowered, and a room's own texels never moved. [{"room": "<map room id>", "side":
    # "north|east|south|west", "height": units, "reach": cells, "through": ["<a fall's room id>", ...], "evidence": "..."}];
    # `through` lists rooms whose cells it may cover all the same (a deathtrap never drawn, whose cell is the land's).
    "raises": [],
    # A violated peak, valley, river or FLOW becomes an edge of this weight, for at most `rounds` solves.
    "inequality_weight": 4.0, "rounds": 5,
    # A peak stands at least peak_above over its neighbours; the edge aims `slack` past each bound.
    "peak_above": 0.5, "slack": 0.25, "flow_drop": 0.3,
    # Gauss-Seidel passes of one solve at most, and the change it stops at; the passes of the exact pass after.
    "passes": 2000, "tolerance": 0.0001, "settle_passes": 50,
    # Whether a word step of MapElevation's on a way up or down is put into the land (and the client told to skip it).
    "consume_elevation": True,
    # How much the heightmap under a room of the area weighs in its solve; None: as everywhere (heights.prior_weight).
    "prior_weight": None,
    # What the heightmap gives a room of the area. None: its height under the room, as everywhere. "range": its
    # large shape (a blur of prior_blur cells) for a room no fact names, at prior_weight; its highest point within
    # range_reach cells for a peak and its lowest for a valley or a river, at range_weight -- so the area's highs go
    # as high as the heightmap's and its lows as low, and the facts shape what lies between; the heights are then
    # stretched about their middle to the heightmap's own 5th and 95th percentiles under the area's rooms, fading
    # to nothing over range_fade exits from the area's edge. Where the steps a player walks cannot hold that, the
    # exit becomes a climb: its step may go up to climb_max, and it is listed.
    # "relief": the heights of the relief reading (tools/relief_read.py, data/world/relief.json; docs/current/map-knowledge.md, "The relief reading")
    # for the rooms it read and for its ring outside the mask, held as a hand's pins are: the reading is the one
    # owner of those heights, its climbs stand, and this solve moves only the rooms of the mask it left out (caves
    # and inner rooms that stand on the land). The channel is then cut so that no room of it stands over a room
    # upstream; the land between the rooms is area_land()'s, and the reading's summits beside rooms are raised on it
    # in the heightmap's own local shape (raise_summits()): within summit_reach cells, a shape found within
    # summit_search cells that stands at least summit_relief over its surroundings; no rise over summit_most, no
    # cut deeper than hollow_most.
    "prior": None, "prior_blur": 7.0, "range_reach": 3, "range_weight": 6.0, "range_fade": 6,
    # relief_with: the areas read and solved WITH this one (tools/relief_read.py --with, which takes this list when it is not given):
    # the reading must have been made with exactly these, or the bake refuses it (load_relief()); a re-solve that forgot them stood
    # the block's west without its eoghha-hills seam (the map of 2026-11-25: 101143 Wide Trail sunk 5 under the land round it).
    "relief_with": [],
    "summit_reach": 3.0, "summit_search": 5, "summit_relief": 8.0,
    "summit_most": 46.0, "hollow_most": 20.0,
    # Round 3: the land of a "relief" area is relief_land()'s (False: area_land() and raise_summits(), as round 2
    # drew it). The heightmap's shape in the reading's frame: its rank between its own low and high within
    # frame_radius cells, put between the reading's floor and summit level (spread frame_blur cells from the rooms,
    # a band of frame_band at least); the rooms' own membrane beside them, the frame's land from near_cells out;
    # the heightmap's own frame and the old land over the last rim_cells of the relief_reach cells.
    # A high point is sited up to summit_far cells out where summit_clear cells are free round it, stands
    # summit_gain higher for every cell further out (summit_rise_least to summit_rise_most over its room, the
    # zone's summit level plus summit_over at most) on a tent summit_width cells wide; sites within ridge_join
    # cells are joined by a crest sagging by ridge_sag between them; a hollow is hollow_width cells wide. The clamp:
    # within face_first of a room a cell away, face_further more for every cell beyond, to face_cells cells.
    "relief_land": True, "relief_reach": 10, "frame_radius": 4.0, "frame_blur": 3.0, "frame_band": 12.0, "frame_thin": 0.02,
    "rim_cells": 5.0, "near_cells": 1.75, "summit_far": 8, "summit_clear": 1.5, "summit_rise_least": 14.0,
    "summit_rise_most": 70.0, "summit_gain": 6.0, "summit_over": 8.0, "summit_width": 3.0, "ridge_join": 6.0,
    "ridge_sag": 0.25, "hollow_width": 2.0, "face_first": 12.0, "face_further": 40.0, "face_cells": 4,
    # Round 4, "as steep as the range": the heightmap's own FINS (what is left of it after a blur of fin_sigma
    # cells) are made as rough as the untouched range's: where their spread within fin_spread cells is under
    # fin_std (16.5 to 16.8 in the range south and north of the Misty block) they are raised to it, by fin_gain
    # times at the most, where the reading's band between floor and summit says mountains (none of it under
    # fin_band[0] units, all of it from fin_band[1]); a fin_gain of 0 leaves round 3's land. The fins are
    # soft-limited to fin_limit either way, fade to nothing on a valley floor (the heightmap's rank under
    # fin_floor) and on water, and lift nothing over the reading's summit level plus summit_over or over the
    # zone's top. A top left standing more than spire_most over everything a cell out is cut down to that (a
    # needle, not a ridge). The land turns from the rooms' membrane into the frame's from near_from cells off a
    # room, over near_cells (round 3: 0.25 and 3).
    "fin_gain": 3.5, "fin_std": 18.0, "fin_spread": 3.0, "fin_sigma": 1.5, "fin_band": [20.0, 50.0], "fin_limit": 30.0,
    "fin_floor": 0.25, "spire_most": 14.0, "near_from": 0.5,
    # Round 8, the land's scarps: a free texel within one cell of rooms whose levels stand scarp_least or more apart
    # (and the other free texels of its cell) takes the levels of the held texels within a cell of it, weighted by
    # the inverse of their distance to the power scarp_power -- the nearest room's level, the mean on a tie --, and
    # is not clamped to a face's reach: at the empty cell past the end of a row of rooms over a lower row the upper
    # level runs on to the midline and falls there as the land's own drape, so the rooms' cliff ends in the
    # mountain and not on a plumb line. 0: none (the membrane there, as rounds 3 to 7 drew it).
    "scarp_least": 0.0, "scarp_power": 4.0,
    # Cells the scarps leave to the membrane, [[x, y], ...] (2026-10-09, TODO MAPEDIT.19): a free row between a climb
    # and a river, where the upper level run on to the midline is a plumb wall and the membrane is a hillside.
    "scarp_not": [],
    # The land of a surface area: how many cells from its rooms it is built over, the blur (cells) that parts the
    # heightmap's large shape from its detail, the share of the detail kept beside the rooms, the solve's sweeps.
    "land_reach": 8, "land_blur": 3.0, "dem_share": 0.12, "land_sweeps": 300, "land_omega": 1.6,
}


def sign_of(value):
    return (value > 1e-9) - (value < -1e-9)


def layer_settings(recipe, name):
    """bake.json's `facts` for one area: the defaults, then the recipe's, then its `areas.<name>`."""
    merged = dict(LAYER_DEFAULTS)
    section = recipe.get("facts", {}) if isinstance(recipe, dict) else {}
    merged.update({k: v for k, v in section.items() if k in LAYER_DEFAULTS})
    merged.update({k: v for k, v in section.get("areas", {}).get(name, {}).items() if k in LAYER_DEFAULTS})
    return merged


def area_facts(generated, name):
    """The generated facts of one area the bake applies, sorted by id, and how many it holds back: a fact written
    "held" (a context reading, decision D "soft", TODO Y.1) or one of the Pandora map (source "pandora": Pandora seeds
    positions only, it holds nothing) is never applied."""
    taken, held = [], 0
    for raw in sorted(generated.get("facts", []), key=lambda f: str(f.get("id"))):
        if raw.get("area") != name:
            continue
        if raw.get("held") or raw.get("source") == "pandora":
            held += 1
        else:
            taken.append(raw)
    return taken, held


def load_layer(rooms, map_path, wanted, paths, recipe, masks=None):
    """The knowledge layer as the bake applies it: {"areas": [area...], "surface": [...], "absent": set of room ids,
    "key_of": {room id: overlay key}, "report": {...}}. `wanted`: the areas' names, None for every area of
    pandora_areas.json that is not a draft, [] for none. An area: name, kind, draft, mask and border (room ids),
    facts (generated and the hand's, by id), pins (room id -> height), veto (fact ids), settings.
    `masks`: the area masks {name: piece} (bake/inputs/area_masks.py, step 1m's pieces), None to read them from the store.
    An area asked for, by name or by the default, that cannot be applied stops the bake: a missing or unreadable file, terrain facts
    or masks naming rooms this map has not, an area step 1m found faulty. Only an empty `wanted` leaves the layer out."""
    layer = {"areas": [], "surface": [], "absent": set(), "key_of": {},
             "report": {"applied": [], "not_applied": {}, "notes": [], "hand_ignored": []}}
    report = layer["report"]

    def refuse(text):
        sys.exit("the knowledge layer: " + text)

    if wanted is not None and not wanted:
        report["notes"].append("no area asked for")
        return layer
    try:
        with open(paths["areas"], encoding="utf-8") as handle:
            configs = json.load(handle)["areas"]
    except (OSError, ValueError, KeyError):
        refuse("no areas in %s" % paths["areas"])
    known = {config["name"]: config for config in configs}
    if wanted is None:
        names = [config["name"] for config in configs if not config.get("draft")]
        for config in configs:
            if config.get("draft"):
                report["not_applied"][config["name"]] = "a draft: applied only when named (--areas=%s) and never into data/world" % config["name"]
    else:
        names = list(wanted)
        for name in names:
            if name not in known:
                sys.exit("the knowledge layer: no area %r in %s" % (name, paths["areas"]))
    if not names:
        return layer
    from bake.shared import step_pieces
    from bake.shared.store import NoStore
    facts_label = step_pieces.label(step_pieces.TERRAIN_FACT)
    try:
        generated = step_pieces.terrain_facts(require_step=True)
    except (NoStore, LookupError) as error:
        refuse("%s cannot be read (%s): release step 1t makes it from the map" % (facts_label, error))
    hand = {}
    try:
        with open(paths["hand"], encoding="utf-8") as handle:
            hand = json.load(handle)
    except (OSError, ValueError):
        report["notes"].append("no hand file at %s" % paths["hand"])
    from bake.inputs import area_masks, pandora_survey
    from bake.shared import keys as room_keys
    mm = pandora_survey.load_mmapper(map_path)
    keys = room_keys.overlay_keys(mm)
    if masks is None:
        masks, problem = area_masks.load_for_map(mm, keys)
        if problem:
            refuse(problem)
    else:
        stale = area_masks.unknown_rooms({name: masks[name] for name in names if name in masks}, keys.values())
        if stale:
            refuse("the area masks of %s name rooms this map has not: release step 1m makes them from the map" % ", ".join(stale))
    key_of = {str(i): key for i, key in keys.items() if str(i) in rooms}
    id_of = {key: i for i, key in key_of.items()}
    layer["key_of"] = key_of

    def fact_of(entry, source=None):
        """A fact of the files with its rooms as ids; None with a note where a key is not of this map."""
        a, b = entry.get("a"), entry.get("b")
        if a not in id_of or (b is not None and b not in id_of):
            report["notes"].append("fact %s names a room that is not in the map" % entry.get("id"))
            return None
        source = source or entry.get("source")
        made = {"id": str(entry.get("id")), "kind": entry.get("kind"), "a": id_of[a], "b": id_of[b] if b is not None else None,
                "value": float(entry.get("value") or 0.0), "sigma": float(entry.get("sigma") or 1.0), "source": source,
                "rank": SOURCE_RANK.get(source, 9)}
        if entry.get("kind") == "order":
            # The readings' order (TODO Y.1, the user's correction): `b` stands at least `value` over `a`. `rise`
            # names the exit's rise fact, whose loss to a higher rank drops the order too; `tier` exit or long.
            made.update({"rise": entry.get("rise"), "tier": entry.get("tier", "exit")})
        return made

    for name in names:
        config, area = known[name], masks.get(name)
        if area is None or not area.get("ok"):
            refuse("%s: %s" % (name, "no area mask (release step 1m)" if area is None else area.get("message", "faulty")))
        entry = {"name": name, "kind": config.get("kind", "surface"), "draft": bool(config.get("draft")),
                 "title": config.get("title", ""), "mask": {id_of[k] for k in area.get("mask", []) if k in id_of},
                 "border": {id_of[k] for k in area.get("border", []) if k in id_of},
                 "facts": [], "pins": {}, "veto": set(), "settings": layer_settings(recipe, name)}
        if entry["kind"] == "surface" and entry["settings"]["prior"] == "relief":
            entry["relief"] = load_relief(name, id_of, rooms, entry["settings"]["relief_with"])
        taken, held = area_facts(generated, name)
        unknown = sorted(str(raw.get("id")) for raw in taken
                         if raw.get("a") not in id_of or (raw.get("b") is not None and raw.get("b") not in id_of))
        if unknown:
            refuse("%s: %s names rooms this map has not (%s): release step 1t makes it from the map" % (name, facts_label, ", ".join(unknown[:4])))
        for raw in taken:
            entry["facts"].append(fact_of(raw))
        if held:
            report["notes"].append("%s: %d facts not applied (context readings, decision D; Pandora's, which seeds only)" % (name, held))
        layer["areas"].append(entry)
        report["applied"].append(name)
    def area_of(*room_ids):
        for entry in layer["areas"]:
            if entry["kind"] != "local_space" and any(i in entry["mask"] for i in room_ids if i is not None):
                return entry
        return None

    def why_not(*room_ids):
        local = any(i in entry["mask"] for entry in layer["areas"] if entry["kind"] == "local_space" for i in room_ids if i is not None)
        return "a room of a local space has no height on the land" if local else "its rooms are in no applied surface area"

    ids_of_facts = {fact["id"]: entry for entry in layer["areas"] for fact in entry["facts"]}
    for key, value in sorted((hand.get("height") or {}).items()):
        entry = area_of(id_of.get(key))
        if entry is None:
            report["hand_ignored"].append("height of %s: %s" % (key, why_not(id_of.get(key))))
        else:
            entry["pins"][id_of[key]] = float(value)
    for raw in sorted(hand.get("facts") or [], key=lambda f: str(f.get("id"))):
        fact = fact_of(raw, "hand")
        entry = area_of(fact["a"], fact["b"]) if fact is not None else None
        if entry is None:
            report["hand_ignored"].append("fact %s: %s" % (raw.get("id"), why_not(fact["a"], fact["b"]) if fact is not None
                                                           else "it names a room that is not in the map"))
        elif fact["kind"] == "height":
            entry["pins"][fact["a"]] = fact["value"]
        else:
            entry["facts"].append(fact)
    for fact_id in sorted(hand.get("veto") or []):
        if fact_id in ids_of_facts:
            ids_of_facts[fact_id]["veto"].add(fact_id)
        else:
            report["notes"].append("veto %s names no fact of an applied area" % fact_id)
    for line in report["hand_ignored"]:
        log("  THE HAND'S LINE IS NOT APPLIED -- " + line)
    for entry in layer["areas"]:
        if entry["kind"] == "local_space":
            layer["absent"] |= entry["mask"]
        else:
            layer["surface"].append(entry)
    return layer


def relief_area_problem(data, path, areas, where):
    """"" when the relief reading `data` (read from `path`) is of an area of `areas` (the areas `where` names), else why not."""
    if not data.get("area") or data["area"] not in areas:
        return "the relief reading %s is of %s, no area of %s" % (path, data.get("area") or "no area", where)
    return ""


def relief_problem(data, path, name, rooms, also=()):
    """Why the relief reading `data` (read from `path`) does not fit area `name` of this map, "" when it does: it is another area's, was
    read with other areas than `also` (bake.json's relief_with), names a room this map has not, or read a room of its area or ring
    where this map has no such room (its `at`, `name` or `terrain` is not this map's). `rooms`: this map's rooms by key, each with
    name, terrain, x and y (and `mmapper`, MMapper's own cell, where the bake stands it elsewhere)."""
    if data.get("area") != name:
        return "the relief reading %s is of %s, not of %s" % (path, data.get("area"), name)
    if sorted(data.get("with") or []) != sorted(also or []):
        return ("the relief reading %s was read with %s, bake.json's relief_with for %s says %s: run tools/relief_read.py --area=%s again"
                % (path, sorted(data.get("with") or []) or "no other area", name, sorted(also or []) or "none", name))
    read = [(key, room, ("at", "name", "terrain")) for key, room in data.get("rooms", {}).items()]
    read += [(row["room"], row, ("at", "name")) for row in data.get("ring", [])]
    unknown = sorted(key for key, _, _ in read if key not in rooms)
    if unknown:
        return "the relief reading %s names rooms this map has not (%s ...): run tools/relief_read.py again" % (path, ", ".join(unknown[:4]))
    moved = sorted("%s %s" % (key, field) for key, room, fields in read for field in fields if not read_here(room, rooms[key], field))
    if moved:
        return ("the relief reading %s read rooms where this map has them not (%s ...): run tools/relief_read.py --area=%s again"
                % (path, ", ".join(moved[:4]), name))
    return ""


def read_here(read, room, field):
    """True when the reading's room `read` holds this map's `room` in `field`: on MMapper's own cell (map_cell()), with
    its own `name` and the terrain the map calls it, dried or not. The one rule step 1r, preflight and the bake hold a reading to."""
    if field == "terrain":
        return read.get(field) == dry_ground.map_terrain(room)
    if field != "at":
        return read.get(field) == room.get(field)
    return map_cell(read) is not None and map_cell(read) == map_cell(room)


def map_cell(room):
    """MMapper's own (x, y) of a map room (its `mmapper` cell where the client stands it elsewhere) or of a reading's
    room (the `mmapper` map_cell_of() writes beside the `at` it was read at, else that `at`); None for neither."""
    if room.get("mmapper"):
        return tuple(room["mmapper"])[:2]
    if "x" in room:
        return room["x"], room["y"]
    return tuple(room["at"])[:2] if room.get("at") else None


def map_cell_of(room):
    """The `mmapper` a reading writes beside a room's `at` when it reads the room where the client stands it."""
    return {"mmapper": list(room["mmapper"][:2])} if room.get("mmapper") else {}


def load_relief(name, id_of, rooms, also=(), data=None):
    """The relief reading of one area as the bake takes it ("prior": "relief"), from step 1r's `relief` piece (or `data` in tests):
    {"heights": {room id: height} of the rooms it read, "ring": the same of its ring outside the mask, "climbs": the exits it lists as
    climbs (as frozensets of two room ids), "cues": its high and low points beside rooms, "file", "sha1"}. Refused, loudly, when the
    piece is missing or relief_problem() finds it stale against this map's `rooms` (by id, keyed by `id_of`) and `also` (bake.json's
    relief_with): a stale reading would stand rooms where they no longer are."""
    from bake.shared import step_pieces
    from bake.shared.store import NoStore
    where = step_pieces.label(step_pieces.RELIEF)
    if data is None:
        try:
            data = step_pieces.relief(name)
        except NoStore as error:
            sys.exit("the relief reading %s cannot be read (%s): %s asks for \"prior\": \"relief\" (release step 1r)" % (where, error, name))
    if not data:
        sys.exit("no relief piece for %s in %s: %s asks for \"prior\": \"relief\" (release step 1r)" % (name, where, name))
    problem = relief_problem(data, where, name, {key: rooms[i] for key, i in id_of.items() if i in rooms}, also)
    if problem:
        sys.exit(problem)
    ring = {id_of[row["room"]]: float(row["height"]) for row in data.get("ring", [])}
    ring.update({id_of[key]: float(room["height"]) for key, room in data["rooms"].items() if room.get("area")})
    return {"heights": {id_of[key]: float(room["height"]) for key, room in data["rooms"].items() if not room.get("area")},
            "ring": ring,
            "with": {id_of[key]: room["area"] for key, room in data["rooms"].items() if room.get("area")},
            "climbs": {frozenset((id_of[c["upper"]], id_of[c["lower"]])) for c in data.get("climbs", [])},
            "cues": [{"at": (int(c["at"][0]), int(c["at"][1])), "height": float(c["height"]), "kind": c["kind"],
                      "room": c.get("room"), "room_id": id_of.get(c.get("room"))} for c in data.get("cues", [])],
            "frame": {id_of[key]: (float(room["zone"]["floor"]), float(room["zone"]["summit"]))
                      for key, room in data["rooms"].items() if isinstance(room.get("zone"), dict) and "floor" in room["zone"]},
            "file": where, "sha1": step_pieces.digest(data), "schema": data.get("schema")}
