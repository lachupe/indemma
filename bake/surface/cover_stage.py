#!/usr/bin/env python3
"""The land cover map (FEAT.290, phase 1; design land-cover-render-2026-11-15 section 4): every open room's ground by its own words, decided
once here and drawn by the land shader (world_terrain.gdshader, cover_codecs.gdshaderinc), which decides nothing.

    python3 -m bake.surface.cover_stage WORLD [--map MAP]       write WORLD's cover.bin, cover.json and world.json `surface.cover`
    python3 -m bake.surface.cover_stage WORLD --rooms=ID,ID     print those rooms' records (no write)
    python3 -m bake.surface.cover_stage --in=IN --out=OUT [--map MAP] [--stage world]
                                                                release step 7c: the paint's fields merged, the final world.json and world.var

It runs after the paint (release step 7c; a world bake without release steps: world_bake.py planes_stage()), on the rooms heights.json lays on the
land, and reads data/overlays/readings_land.json.gz (the lc-3 reading: cover base rows with shares, accents with a size, state) and
data/vocab/cover_areas.json (the elf lands). The rules, each a function a test drives on made-up rooms:

  1. own_cover(): a room's own ground from its reading: the base rows of confidence OPEN_CONF and more (snow never: the land's own snow path
     draws it; counted), the accents with their size, the state (frozen counted, drawn as unknown). Crops (CROPS) only from a row of
     CROP_CONF and more, never on a road, a city's or built ground or water (dropped, counted), and a crop room is ONE whole field: its
     crop kind takes the whole room (the land shader keeps the road and the water over it). bare_earth whose words say cracked or parched
     carries the cracked variant; harvested crops the stubble variant.
  2. fill(): a room with no ground words takes its neighbours' (the open rooms of its area within NEIGHBOUR_STEPS exits that have words,
     each by its confidence, the nearer more), then its area's usual ground for its terrain (the vote of the area's read rooms of that
     terrain), then the terrain's default (TERRAIN_DEFAULT). A room's own read accents stay on the filled base; a neighbour's are never lent; crops are never
     voted on (a field is its own room's).
  3. cells(): each room's cell (its core's middle; an open room before an enclosed one, the larger core first); the cells with no room take
     their room neighbours' ground over SPREAD cells (crops give their HEADLAND), so the land between the rooms follows them; further out the
     cell is unknown (0) and the shader draws the land's own grass.
  3b. regional(): each cell's REGIONAL ground (FEAT.290 round 4): the weighted vote of the natural grounds of the rooms within
     cc.REGION_RADIUS cells (Gaussian cc.REGION_SIGMA, times the room's confidence: its reading's, cc.REGION_FILLED for a filled room), the
     grass family as grass at cc.REGION_GRASS_WEIGHT, crops, roads (ROAD) and water (SHALLOW: NO_VOTE) never voting, a room's cell hearing only its own area's rooms.
     patch_class(): how a room's own ground shows within it where it differs from its cell's region (cc.PATCHES: whole-room words most of the
     room, a plain reading about 0.4 of it, a weak one or a terrain default a smaller weaker patch, a room filled from its neighbours or area a
     faint small one).
     The land shader draws the region everywhere and the room's own ground only as that patch: no room squares from the wide camera.
  3c. soft_edges() (FEAT.306 step A and step 5's pairs): a room of EDGE_PAIRS meeting a neighbour whose kind (EDGE_ACROSS) it thins toward,
     through a side with a way between the two neighbouring cells and no sharp face, carries that side's bit (cc.pack_edges()), and the
     neighbour's cell its edge kind (cc.pack_edge_kind(): open, road, brush, water): the room thins toward it and its floor turns to the
     kind's ground (cc.edge_rows(): the land shader, CoverPlan and the rooms' trees read one falloff from it). From the two rooms' kinds and
     the side, never a room's id.
  4. bloom: a cell whose room's area is an elf land (cover_areas.json) carries the bloom bit (the flowers' tints at full strength).
  5. row_step(): a field's rows run along the road or the river beside it (the line through the cells of its exits to ROAD and water
     rooms; one such neighbour: along the side it lies on), else along the room's longer open axis (its core), else a direction of the
     room's own hash (one of four); written as the field cell's row step (cover_codecs ROW_STEPS) and in cover.json as `rows` (degrees).
  6. roads (FEAT.248, bake/surface/road_surfaces.py): each road room's surface and condition (its land reading, its ways' words by
     data/vocab/road_words.json, a street's floor, its area's, its terrain's), in the region texel of its cell and the cells round it.
  7. desolation (FEAT.318, bake/surface/desolation.py): each outdoor room's state record (kept .. razed, marks burned / blighted) sets the cover state where lc-3 gave
     none (apply_desolation()) and floors the roads' condition; cover.json rows carry it as `desolation`.
cover.bin: RGBA8, three texels a cell across (bake/shared/cover_codecs.py: base texel at 3c, accent texel at 3c + 1, region texel at 3c + 2), rows
north to south, the world box (faces.bin's cells). cover.json: each room's record and why (basis: reading, neighbours, area, terrain), its road
([surface, condition, basis]; `roads` the road rooms the cover holds no record of, a town's streets), the census."""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import re
import zlib

import numpy as np

from bake.shared import dry_ground, vocab
from bake.shared import cover_codecs as cc
from bake.surface import cover_field
from bake.surface import desolation
from bake.surface import paint_files
from bake.surface import road_surfaces
from bake.props import pieces as props_pieces
from bake.shared.common import log
from bake.room_rules.room_facts.death_kind import is_fall
from bake.shared.grid import FINE

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

READINGS = os.path.join(PROJECT, "data", "overlays", "readings_land.json.gz")
AREAS = os.path.join(PROJECT, "data", "vocab", "cover_areas.json")
SCHEMA = 1

OPEN = ("FIELD", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "FOREST", "SHALLOW")
NO_CROP = vocab.terrain("built_or_dug") + vocab.terrain("water") + ("ROAD",)
CROPS = ("crop_grain", "crop_vegetables", "crop_other", "vineyard", "orchard")
OPEN_CONF = 0.4
CROP_CONF = 0.7
NEIGHBOUR_STEPS = 2
NEIGHBOUR_WEIGHT = (1.0, 0.5)
SPREAD = 2
NEVER_LENT = ("ash",)
BARE_STONE = ("bare_rock", "scree", "gravel")
HEADLAND = "grass"
NO_VOTE = ("ROAD", "SHALLOW")
TERRAIN_DEFAULT = {
    "FIELD": ([("grass", 1.0)], []),
    "HILLS": ([("grass", 0.7), ("gravel", 0.3)], []),
    "BRUSH": ([("dry_grass", 1.0)], [("bushes", "patches")]),
    "FOREST": ([("leaf_litter", 1.0)], []),
    "MOUNTAINS": ([("bare_rock", 0.6), ("scree", 0.4)], []),
    "SHALLOW": ([("marsh_grass", 1.0)], []),
    "ROAD": ([("grass", 1.0)], []),
}
DRY_BED = ([("gravel", 1.0)], [("stones", "patches")])
EDGE_ACROSS = {"FIELD": "open", "HILLS": "open", "ROAD": "road", "BRUSH": "brush", "WATER": "water", "SHALLOW": "water", "RAPIDS": "water"}
EDGE_PAIRS = {"FOREST": ("open", "road", "brush", "water"), "FIELD": ("water",)}
SHORES = vocab.terrain("open_water")
ROW_LINES = ("ROAD",) + vocab.terrain("water")
ROW_LONG = 1.25
CRACKED = re.compile(r"\bcrack|\bparch|\bsun-?baked\b", re.I)
WILD = re.compile(r"\bwild", re.I)
LITTERED = re.compile(r"\blitter|\bstrewn\b|\bstrew|\bheaps?\b|\bpiles?\b|\bcountless\b|\bthousands\b|\beverywhere\b|\bcovered\b", re.I)


def load_areas(path=AREAS):
    """The elf lands' area names (cover_areas.json `bloom`), lower case."""
    with open(path, encoding="utf-8") as handle:
        return {a.lower() for a in json.load(handle)["bloom"]}


def load_readings(path=READINGS):
    """{reading key: lc-3 entry} of readings_land.json.gz."""
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


def top_two(weights):
    """[(kind, share)] of the two heaviest kinds of {kind: weight}, shares summing to 1 (ties: the kind's name); [] for none."""
    best = sorted(((w, k) for k, w in weights.items() if w > 0), key=lambda e: (-e[0], e[1]))[:2]
    total = sum(w for w, _k in best)
    return [(k, round(w / total, 3)) for w, k in best] if total > 0 else []


TREE_STANDS = {"none": "none", "scattered": "scattered", "open": "light", "thick": "ordinary", "impenetrable": "deep"}


UNDERGROWTH = ("thicket", "bushes", "brambles", "gorse", "thorns")


def growth_hands(rows, rooms, ids):
    from bake.inputs import hand_layers
    out = {}
    for key, row in hand_layers.room_rows(hand_layers.path_of("growth"), rows).items():
        rid = str(ids.get(key))
        if rid not in rooms or rooms[rid]["terrain"] not in OPEN or rooms[rid]["terrain"] == "SHALLOW":
            raise ValueError(f"growth needs a dry land room: {key}")
        if (not isinstance(row, dict) or set(row) - {"trees", "under", "bare", "ground", "lush", "saplings", "without", "reason", "request"}
                or not all(isinstance(row.get(k), str) and row[k].strip() for k in ("reason", "request"))
                or not {"trees", "under", "bare", "ground", "saplings", "without"}.intersection(row)
                or ("without" in row and (not isinstance(row["without"], list) or not row["without"]
                                          or any(name == "none" or name not in cc.ACCENT_KINDS for name in row["without"])))
                or ("ground" in row and row["ground"] not in cc.BASE_KINDS)
                or ("lush" in row and (row["lush"] is not True or row.get("ground") not in ("tall_grass", "heath", "moss") or "bare" in row))
                or ("trees" in row and row["trees"] not in tuple(TREE_STANDS))
                or ("under" in row and row["under"] not in cc.SIZES)
                or ("saplings" in row and (row["saplings"] is not True or "bare" in row))
                or ("bare" in row and (row["bare"] is not True or "trees" in row or "under" in row))):
            raise ValueError(f"invalid growth request for room {key}")
        out[rid] = row
    return out


def refuse_accents(rec, hand):
    refused = (hand or {}).get("without", ())
    rec["accents"] = [a for a in rec["accents"] if a[0] not in refused]


def room_growth(mm, keys, readings, hands):
    out = {}
    for i, room in mm.items():
        rid, terrain = str(i), room["terrain"]
        if terrain not in OPEN or terrain == "SHALLOW":
            continue
        row = readings.get(keys.get(i))
        if not row and rid not in hands:
            continue
        cover = own_cover(row, terrain) if row and row.get("name_facts", {}).get("trees") else None
        hand = hands.get(rid)
        if hand and set(hand) <= {"without", "reason", "request"}:
            hand = None
        growth = growth_of(row, terrain, cover, hand)
        if growth:
            out[rid] = growth
    return out


def growth_of(reading, terrain, cover, hand=None):
    if terrain not in OPEN or terrain == "SHALLOW":
        return None
    growth = tree_growth(reading, terrain, cover) or {}
    accents = ((reading or {}).get("cover") or {}).get("accents") or []
    sizes = [cc.S[a[2]] for a in accents if a[0] in UNDERGROWTH
             and a[2] in cc.S and a[3] >= OPEN_CONF]
    if sizes and max(sizes):
        growth.update(under=cc.SIZES[max(sizes)], under_basis="reading")
    if hand:
        growth.update(request=hand["request"], reason=hand["reason"])
        if hand.get("bare") or "trees" in hand:
            density = hand.get("trees", "none")
            growth.update(density=density, stand=TREE_STANDS[density], age="unknown", canopy="unknown", basis="hand")
        if hand.get("bare") or "under" in hand:
            growth.update(under=hand.get("under", "none"), under_basis="hand")
        if hand.get("bare"):
            growth["bare"] = True
        if hand.get("saplings"):
            growth["saplings"] = True
    return growth or None


def tree_growth(reading, terrain, cover):
    if not reading or terrain not in OPEN or terrain == "SHALLOW":
        return None
    trees = reading.get("trees")
    if trees and trees[5] >= OPEN_CONF:
        density, _, age, canopy = trees[:4]
        basis = "reading"
    else:
        fact = reading.get("name_facts", {}).get("trees")
        if cover or not fact or fact[1] < OPEN_CONF:
            return None
        density, age, canopy, basis = fact[0], "unknown", "unknown", "name"
    stand = "deep" if density == "thick" and canopy == "closed" else TREE_STANDS[density]
    return {"density": density, "stand": stand, "age": age, "canopy": canopy, "basis": basis}


def own_cover(reading, terrain, census=None):
    """A room's own cover from its lc-3 entry (rule 1): {"base": [(kind, share)], "accents": [(kind, size)], "state", "variant", "conf"}, or None
    where its words say nothing of the ground (no base row of OPEN_CONF). Words that name only accents give a record with an empty base:
    fill() lays the accents on the filled base. `census` (a Counter) counts what is dropped."""
    census = census if census is not None else collections.Counter()
    cover = (reading or {}).get("cover") or {}
    weights, conf, cracked, crop, wild = collections.Counter(), 0.0, False, None, False
    for row in cover.get("base") or []:
        kind, share, row_conf, quote = row[0], float(row[1]), float(row[2]), row[3] if len(row) > 3 else None
        if kind == "unknown" or row_conf < OPEN_CONF:
            continue
        if kind in cc.UNDRAWN_BASE:
            census["snow_rows"] += 1
            continue
        if kind in CROPS:
            if row_conf < CROP_CONF:
                census["crop_unsure"] += 1
                continue
            if terrain in NO_CROP:
                census["crop_on_road_or_built"] += 1
                continue
            crop = crop or kind
            if kind == "crop_grain" and quote and WILD.search(quote):
                wild = True
        if kind == "bare_earth" and quote and CRACKED.search(quote):
            cracked = True
        weights[kind] += share
        conf = max(conf, row_conf)
    if not weights:
        accents = accents_of(cover)
        return {"base": [], "accents": accents, "state": "unknown", "variant": cc.VARIANT_PLAIN, "conf": 0.0,
                "littered": littered_of(cover)} if accents else None
    state = cover.get("state") or "unknown"
    if state == "frozen":
        census["frozen"] += 1
        state = "unknown"
    base = [(crop, 1.0)] if crop else top_two(weights)
    variant = cc.VARIANT_PLAIN
    if crop == "crop_grain" and wild:
        variant = cc.VARIANT_WILD
    elif crop and state == "harvested":
        variant = cc.VARIANT_STUBBLE
    elif cracked and any(k == "bare_earth" for k, _s in base):
        variant = cc.VARIANT_CRACKED
    return {"base": base, "accents": accents_of(cover), "state": state if state in cc.STATES else "unknown", "variant": variant, "conf": conf,
            "littered": littered_of(cover)}


def littered_of(cover):
    """The accent kinds a cover's words say lie littered or strewn (LITTERED in a row's quantity word or its quote), sorted."""
    found = set()
    for row in cover.get("accents") or []:
        words = " ".join(str(x) for x in (row[1], row[4] if len(row) > 4 else None) if isinstance(x, str))
        if row[0] in cc.A and LITTERED.search(words):
            found.add(row[0])
    return sorted(found)


def accents_of(cover):
    """[(kind, size)] of a cover's accent rows: each kind once at its largest size, the largest first, at most ACCENT_SLOTS."""
    best = {}
    for row in cover.get("accents") or []:
        kind, size = row[0], row[2]
        if kind in cc.A and size in cc.S and cc.S[size] > 0:
            best[kind] = max(best.get(kind, 0), cc.S[size])
    ranked = sorted(best.items(), key=lambda e: (-e[1], cc.A[e[0]]))[:cc.ACCENT_SLOTS]
    return [(k, cc.SIZES[s]) for k, s in ranked]


def lendable(kind, terrain):
    return kind not in NEVER_LENT and not (terrain == "FOREST" and kind in BARE_STONE)


def fill(rooms, own):
    """Rule 2. `rooms` {id: {"terrain", "area", "exits": [ids]}} (the open rooms), `own` {id: own_cover() or None}. Returns {id: record} for
    every room of `rooms`: its own cover with basis "reading", or the filled base with basis "neighbours", "area" or "terrain" and only the room's own read accents.
    A river's dry bed (`dry_ground` "bed") whose words name no ground is gravel and stones, never its neighbours' grass."""
    by_area = collections.defaultdict(collections.Counter)
    for rid, c in own.items():
        if c is None or rid not in rooms:
            continue
        for kind, share in c["base"]:
            if kind not in CROPS and lendable(kind, rooms[rid]["terrain"]):
                by_area[(rooms[rid]["area"], rooms[rid]["terrain"])][kind] += share * c["conf"]
    out = {}
    for rid in sorted(rooms):
        room = rooms[rid]
        c = own.get(rid)
        if c is not None and c["base"]:
            out[rid] = dict(c, basis="reading")
            continue
        if room.get("dry_ground") == dry_ground.BED:
            out[rid] = _filled(DRY_BED, "terrain", c)
            continue
        votes = collections.Counter()
        seen, frontier = {rid}, [rid]
        for step in range(NEIGHBOUR_STEPS):
            nxt = []
            for here in frontier:
                for there in rooms.get(here, {}).get("exits", ()):
                    if there in seen or there not in rooms:
                        continue
                    seen.add(there)
                    nxt.append(there)
                    other = own.get(there)
                    if other is None or rooms[there]["area"] != room["area"]:
                        continue
                    for kind, share in other["base"]:
                        if not lendable(kind, room["terrain"]):
                            continue
                        votes[HEADLAND if kind in CROPS else kind] += share * other["conf"] * NEIGHBOUR_WEIGHT[step]
            frontier = nxt
        base, basis = top_two(votes), "neighbours"
        if not base:
            base, basis = top_two(by_area.get((room["area"], room["terrain"]), {})), "area"
        accents = []
        if not base:
            base, accents = TERRAIN_DEFAULT.get(room["terrain"], ([("grass", 1.0)], []))
            basis = "terrain"
        out[rid] = _filled((base, accents), basis, c)
    return out


def _filled(ground, basis, own):
    base, accents = ground
    return {"base": list(base), "accents": list(own["accents"] if own else accents), "state": "unknown", "variant": cc.VARIANT_PLAIN,
            "conf": 0.0, "basis": basis, **({"littered": own["littered"]} if own else {})}


def trunk_drawn(entry, words):
    """Whether the room's props piece `entry` already draws a lying trunk: a log, on the ground or as a bridge, or a tree whose evidence lays it down."""
    for prop in (entry or {}).get("baked_props") or ():
        kind = prop["prop"].split("@")[0]
        if kind in ("log", "bridge:log") or (kind == "tree" and desolation.lays_a_tree(prop.get("evidence", ""), words)):
            return True
    return False


def apply_desolation(records, desol, census, drawn=()):
    """FEAT.318 step 1 (bake/surface/desolation.py): the room's desolation record sets the cover STATE. Where lc-3 gave none (unknown): razed or burned ->
    burnt (char speckle; never an ash base), blighted -> withered, overgrown or ruined -> fallow with the `weeds` accent. Where lc-3 says growing or
    harvested and the record is overgrown, ruined or razed from a STRONG basis (materials.state, the room's own name), the field yields (an
    abandoned field is untended): fallow, or burnt when razed, weeds `whole`, a plain grain field the wild variant; the record's step-3 pieces
    (desolation.pieces_of(): charred beams, debris, burned trees, a fallen-in barn, a burned house shell) take the first accent slots; lc-3's burnt and withered always win (lc-3 fallow stays fallow but gets the weeds and wild rows), a description-only word or a neighbour never overrides. lc-3's own value stays in the record as `lc3_state`. A room of `drawn` (trunk_drawn(): its props already lay a trunk) takes no `fallen_trees` piece unless it burned."""
    applied, won, yielded = collections.Counter(), 0, 0
    for rid, rec in records.items():
        d = desol.get(rid)
        if d is None:
            continue
        rec["lc3_state"] = rec["state"]
        rec["desolation"] = [d["state"], list(d["marks"]), d["basis"], d["quote"]]
        held = [a[0] for a in rec["accents"]]
        if rid in drawn and "burned" not in d["marks"]:
            held.append("fallen_trees")
        lay = [p for p in d.get("pieces") or () if p[0] not in held]
        if lay:
            rec["accents"] = [tuple(p) for p in lay] + rec["accents"][:cc.ACCENT_SLOTS - len(lay)]
            applied["pieces"] += len(lay)
        if d["state"] == "kept" and not d["marks"]:
            continue
        gone = d["state"] in ("overgrown", "ruined", "razed")
        yields = gone and d.get("strong") and rec["state"] in ("growing", "harvested", "fallow")
        if rec["state"] != "unknown" and not yields:
            won += 1
            continue
        if d["state"] == "razed" or (rec["state"] == "unknown" and "burned" in d["marks"]):
            state = "burnt"
        elif rec["state"] == "unknown" and "blighted" in d["marks"]:
            state = "withered"
        elif gone:
            state = "fallow"
        else:
            continue
        rec["state"] = state
        applied[state] += 1
        if yields:
            yielded += 1
            if rec["base"] and rec["base"][0][0] == "crop_grain" and rec["variant"] == cc.VARIANT_PLAIN:
                rec["variant"] = cc.VARIANT_WILD
        if gone:
            weeds = [a for a in rec["accents"] if a[0] == "weeds"]
            if yields or not [a for a in rec["accents"] if a[0] not in cc.ACCENT_COUNTS]:
                rec["accents"] = [a for a in rec["accents"] if a[0] != "weeds"][:cc.ACCENT_SLOTS - 1] + [("weeds", "whole" if yields else "patches")]
                applied["weeds"] += 1
            elif rec.get("basis") != "reading" and not weeds and len(rec["accents"]) < cc.ACCENT_SLOTS:
                rec["accents"] = rec["accents"] + [("weeds", "patches")]
                applied["weeds"] += 1
    census["lc3_state_won"] = won
    census["fields_yielded"] = yielded
    census["applied"] = dict(applied)


def bank_pieces(shores, desol, drawn=()):
    """The water rooms' pieces {id: [(accent, size)]}: what their words lay on their banks (desolation.pieces_of()), by apply_desolation()'s rules.
    A water room holds no cover record, so these are all the cover says of it."""
    records = {rid: {"base": [], "accents": [], "state": "unknown", "variant": cc.VARIANT_PLAIN} for rid in shores if rid in desol}
    apply_desolation(records, desol, {}, drawn)
    named = {rid: {p[0] for p in desol[rid].get("pieces") or ()} for rid in records}
    laid = {rid: [a for a in rec["accents"] if a[0] in named[rid]] for rid, rec in records.items()}
    return {rid: accents for rid, accents in laid.items() if accents}


def lay_banks(tex, taken, shores, banks):
    """Writes `banks` (bank_pieces()) into the accent texels of the water rooms' cells; a cell of `taken` (a room's own, {cell: id}) stays that
    room's. Returns the rooms laid {id: cell}."""
    rows, cols = tex.shape[0], tex.shape[1] // cc.TEXELS_PER_CELL
    laid, held = {}, set(taken)
    for rid in sorted(banks, key=int):
        cx, cy = cell = tuple(shores[rid]["cell"])
        if cell in held or not (0 <= cx < cols and 0 <= cy < rows):
            continue
        held.add(cell)
        laid[rid] = cell
        for slot, (kind, size) in enumerate(banks[rid][:cc.ACCENT_SLOTS]):
            tex[cy, cc.TEXELS_PER_CELL * cx + 1, slot] = cc.accent_byte(cc.A[kind], cc.S[size], True)
    return laid


def row_step(cell, lines, core, rid):
    """Rule 5: a field's row step (cover_codecs.row_step(); 0..ROW_STEPS-1). `cell` the field's (column, row), `lines` the cells of its
    neighbours across ROW_LINES exits, `core` its core [x0, x1, y0, y1] (fine points), `rid` its id (the hash). Columns run east, rows south,
    as the world's x and z."""
    others = sorted({tuple(c) for c in lines if tuple(c) != tuple(cell)})
    if len(others) >= 2:
        far, best = -1, None
        for i, a in enumerate(others):
            for b in others[i + 1:]:
                d = (b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2
                if d > far:
                    far, best = d, (b[0] - a[0], b[1] - a[1])
        return cc.row_step(*best)
    if len(others) == 1:
        dx, dz = others[0][0] - cell[0], others[0][1] - cell[1]
        return cc.row_step(-dz, dx)
    if core:
        wide, deep = core[1] - core[0] + 1, core[3] - core[2] + 1
        if wide >= deep * ROW_LONG:
            return cc.row_step(1, 0)
        if deep >= wide * ROW_LONG:
            return cc.row_step(0, 1)
    return (zlib.crc32(str(rid).encode()) % 4) * (cc.ROW_STEPS // 4)


def sharp_edges(sides, cell_of):
    """The cell edges that stay a hard line (an abrupt face or a wall: a closed side between different land). `sides` the room pairs
    ("a-b" keys or (a, b)) of the faces, `cell_of` {room id: (column, row)}. Returns ({((column, row), "E"|"S")}, how many pairs were not
    two neighbouring cells): an edge is the cell's east or south side, the neighbour on the far side."""
    out, apart = set(), 0
    for pair in sides:
        a, b = pair.split("-") if isinstance(pair, str) else pair
        if a not in cell_of or b not in cell_of:
            continue
        (ax, ay), (bx, by) = cell_of[a], cell_of[b]
        if (bx, by) in ((ax + 1, ay), (ax - 1, ay)):
            out.add((min((ax, ay), (bx, by)), "E"))
        elif (bx, by) in ((ax, ay + 1), (ax, ay - 1)):
            out.add((min((ax, ay), (bx, by), key=lambda c: c[1]), "S"))
        else:
            apart += 1
    return out, apart


def soft_edges(rooms, records, cell_of, sharp=(), shores=None):
    """Rule 3c: ({cell: side mask (cc.EDGE_SIDES order)} of the cells whose room thins toward a neighbour through an open side, {cell: edge kind
    (cc.EDGE_KINDS index)} of the cells those sides look into (open, kind 0, left out), Counter of the sides by pair ("FOREST-road" ...)).
    A pair is the two rooms' kinds (EDGE_PAIRS: the soft room's terrain, EDGE_ACROSS: the across room's terrain -> its edge kind), never a
    room's id. `rooms` map_rooms()'s ({id: {"terrain", "exits"}}), `records` fill()'s (a planted field's cell carries its row step, never a
    side), `cell_of` {room id: (column, row)} of the rooms that own their cell, `sharp` sharp_edges()'s edges (an abrupt face or a wall: never
    soft), `shores` map_rooms()'s water rooms ({id: {"terrain", "exits", "cell"}}: the cover holds no record of them; a cell a room owns is
    never a water's). A way either way between the two rooms makes the side open."""
    steps = ((-1, 0), (0, -1), (1, 0), (0, 1))
    shores = shores or {}
    kinds = {rid: r.get("terrain") for rid, r in rooms.items()}
    cells = dict(cell_of)
    owned = set(cell_of.values())
    for rid in sorted(shores):
        if shores[rid]["cell"] not in owned:
            kinds[rid], cells[rid] = shores[rid]["terrain"], tuple(shores[rid]["cell"])
            owned.add(cells[rid])
    exits = {rid: set(r.get("exits", ())) for rid, r in list(rooms.items()) + list(shores.items())}
    back = collections.defaultdict(set)
    for other, there in exits.items():
        if kinds.get(other) in EDGE_ACROSS:
            for to in there:
                back[to].add(other)
    out, across, pairs = {}, {}, collections.Counter()
    for rid, room in rooms.items():
        wants = EDGE_PAIRS.get(room.get("terrain"), ())
        if not wants or rid not in cell_of:
            continue
        rec = records.get(rid)
        if rec and rec["base"] and rec["base"][0][0] in CROPS and rec.get("variant") != cc.VARIANT_WILD:
            continue
        cx, cy = cell_of[rid]
        for other in sorted(exits.get(rid, set()) | back[rid]):
            kind = EDGE_ACROSS.get(kinds.get(other))
            if kind not in wants or other not in cells:
                continue
            ox, oy = cells[other]
            if (ox - cx, oy - cy) not in steps:
                continue
            side = steps.index((ox - cx, oy - cy))
            edge = (min((cx, cy), (ox, oy)), "E") if oy == cy else (min((cx, cy), (ox, oy), key=lambda c: c[1]), "S")
            if edge in sharp or (out.get((cx, cy), 0) >> side) & 1:
                continue
            out[(cx, cy)] = out.get((cx, cy), 0) | (1 << side)
            if cc.EDGE_KINDS.index(kind):
                across[(ox, oy)] = cc.EDGE_KINDS.index(kind)
            pairs["%s-%s" % (room["terrain"], kind)] += 1
    return out, across, pairs


def _grass_as_one(kind):
    """The grass family as one kind (grass: the land's own), every other kind itself."""
    return "grass" if kind in cc.GRASS_FAMILY else kind


def vote_weight(rec):
    """A lush stand outweighs two full readings. Other ground uses reading confidence or the fill weight."""
    if rec.get("lush"):
        return 2.5
    if rec.get("basis", "reading") == "reading":
        return float(rec.get("conf", PATCH_DEFAULT_CONF))
    return cc.REGION_FILLED.get(rec.get("basis"), 0.0)


PATCH_DEFAULT_CONF = 0.7


def regional(owner, records, shape, meta=None, radius=cc.REGION_RADIUS, sigma=cc.REGION_SIGMA):
    """Rule 3b: {cell: [(kind, share)]} of every cell within `radius` of a voting room: the top two kinds of the weighted vote of the natural
    grounds of the rooms round it (owner {cell: room id}, records fill()'s; meta {id: {"terrain", "area"}}: rooms of NO_VOTE terrains never
    vote, a cell of a room hears only the rooms of its area). Weight exp(-(d / sigma)^2) (cc.REGION_SELF in the room's own cell) times vote_weight(); crops and NEVER_LENT kinds never
    vote, the grass family votes as grass at cc.REGION_GRASS_WEIGHT. A second kind under cc.REGION_MIN_B is dropped."""
    meta = meta or {}
    rows, cols = shape
    reach = int(np.floor(radius))
    offsets = [(dx, dy, cc.REGION_SELF if dx == dy == 0 else float(np.exp(-((dx * dx + dy * dy) / (sigma * sigma))))) for dx in range(-reach, reach + 1)
               for dy in range(-reach, reach + 1) if dx * dx + dy * dy <= radius * radius]
    votes = collections.defaultdict(collections.Counter)
    for (cx, cy), rid in owner.items():
        rec = records.get(rid)
        if rec is None or meta.get(rid, {}).get("terrain") in NO_VOTE or any(k in CROPS for k, _s in rec["base"]):
            continue
        weight = vote_weight(rec)
        kinds = [(_grass_as_one(k), sh) for k, sh in rec["base"] if k not in NEVER_LENT]
        if weight <= 0 or not kinds:
            continue
        area = meta.get(rid, {}).get("area")
        for dx, dy, w in offsets:
            n = (cx + dx, cy + dy)
            if not (0 <= n[0] < cols and 0 <= n[1] < rows):
                continue
            there = owner.get(n)
            if there is not None and there != rid and meta.get(there, {}).get("area") != area:
                continue
            for kind, share in kinds:
                votes[n][kind] += share * weight * w * (cc.REGION_GRASS_WEIGHT if kind == "grass" else 1.0)
    out = {}
    for cell, v in votes.items():
        best = top_two(v)
        if len(best) > 1 and best[1][1] < cc.REGION_MIN_B:
            best = [(best[0][0], 1.0)]
        out[cell] = best
    return out


def patch_class(rec, region):
    """Rule 3b: the patch class (cc.PATCH_*) a room's own ground draws within its region `region` ([(kind, share)], [] none: the land's grass)."""
    if not rec or not rec["base"]:
        return cc.PATCH_NONE
    top, share = rec["base"][0]
    if top in CROPS and rec.get("variant") != cc.VARIANT_WILD:
        return cc.PATCH_NONE
    if _grass_as_one(top) == _grass_as_one(region[0][0] if region else "grass"):
        return cc.PATCH_NONE
    basis = rec.get("basis", "reading")
    if basis == "terrain":
        return cc.PATCH_LOW
    if basis != "reading":
        return cc.PATCH_FILLED
    conf = float(rec.get("conf", PATCH_DEFAULT_CONF))
    if conf >= cc.PATCH_WHOLE_CONF and share >= cc.PATCH_WHOLE_SHARE:
        return cc.PATCH_WHOLE
    return cc.PATCH_PLAIN if conf >= cc.PATCH_PLAIN_CONF else cc.PATCH_LOW


def cells(placed, records, shape, bloom_rooms=(), spread=SPREAD, sharp=(), meta=None, regions_out=None, edges=None, edge_kinds=None):
    """Rules 3 and 3b: the cover map's texels (rows, 3 * columns, 4) uint8 and {cell: room id} of the rooms' own cells. `placed` [(room id, (column, row),
    priority)] (the smaller priority wins a cell), `records` fill()'s, `shape` (rows, columns), `bloom_rooms` the rooms of elf lands, `sharp` sharp_edges()'s
    edges (the base texel's SHARP_EAST / SHARP_SOUTH bits: the shader draws no blend across them), `meta` regional()'s; `regions_out` (a dict)
    takes {cell: (region, patch class)} of the rooms' cells; `edges` and `edge_kinds` soft_edges()'s {cell: side mask} and {cell: edge kind}
    (rule 3c; a water cell with no ground of its own still takes its kind)."""
    rows, cols = shape
    owner, rank = {}, {}
    for rid, (cx, cy), prio in placed:
        if rid not in records or not (0 <= cx < cols and 0 <= cy < rows):
            continue
        if (cx, cy) not in owner or prio < rank[(cx, cy)]:
            owner[(cx, cy)], rank[(cx, cy)] = rid, prio
    bloom_rooms = set(bloom_rooms)
    weights = {}
    bloom = set()
    for cell, rid in owner.items():
        weights[cell] = collections.Counter(dict(records[rid]["base"]))
        if rid in bloom_rooms:
            bloom.add(cell)
    known = set(weights)
    for _ring in range(spread):
        grown = {}
        for (cx, cy) in list(known):
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    n = (cx + dx, cy + dy)
                    if n in known or not (0 <= n[0] < cols and 0 <= n[1] < rows):
                        continue
                    w = 1.0 if dx == 0 or dy == 0 else 0.7
                    votes = grown.setdefault(n, [collections.Counter(), False])
                    for kind, share in weights[(cx, cy)].items():
                        if kind in NEVER_LENT:
                            continue
                        votes[0][HEADLAND if kind in CROPS else kind] += share * w
                    votes[1] = votes[1] or (cx, cy) in bloom
        for n, (votes, b) in grown.items():
            weights[n] = collections.Counter(dict(top_two(votes)))
            if b:
                bloom.add(n)
        known |= set(grown)
    T = cc.TEXELS_PER_CELL
    tex = np.zeros((rows, cols * T, 4), np.uint8)
    region = regional(owner, records, shape, meta)
    for (cx, cy), rb in region.items():
        rid = owner.get((cx, cy))
        patch = patch_class(records[rid], rb) if rid is not None else cc.PATCH_NONE
        b, share = (rb[1][0], rb[0][1]) if len(rb) > 1 else (rb[0][0], 1.0)
        tex[cy, T * cx + cc.REGION_TEXEL] = cc.pack_region(cc.B[rb[0][0]], cc.B[b], share, patch)
    for cell, rid in owner.items():
        rb = region.get(cell, [])
        patch = patch_class(records[rid], rb)
        if cell not in region:
            tex[cell[1], T * cell[0] + cc.REGION_TEXEL] = cc.pack_region(0, 0, 0.0, patch)
        if regions_out is not None:
            regions_out[cell] = (rb, patch)
    for (cx, cy), w in weights.items():
        base = top_two(w)
        if not base:
            continue
        a = base[0][0]
        b, share = (base[1][0], base[0][1]) if len(base) > 1 else (a, 1.0)
        rid = owner.get((cx, cy))
        rec = records[rid] if rid is not None else None
        state = cc.ST[rec["state"]] if rec else cc.ST["unknown"]
        variant = rec["variant"] if rec else cc.VARIANT_PLAIN
        row = rec.get("row", 0) if rec and a in CROPS and variant != cc.VARIANT_WILD else 0
        tex[cy, T * cx] = cc.pack_base(cc.B[a], cc.B[b], share, state, (cx, cy) in bloom, variant, row)
        tex[cy, T * cx, 3] |= (cc.SHARP_EAST if ((cx, cy), "E") in sharp else 0) | (cc.SHARP_SOUTH if ((cx, cy), "S") in sharp else 0)
        if edges and (cx, cy) in edges and a not in CROPS:
            tex[cy, T * cx] = cc.pack_edges(tex[cy, T * cx], edges[(cx, cy)])
        if rec:
            for slot, (kind, size) in enumerate(rec["accents"][:cc.ACCENT_SLOTS]):
                tex[cy, T * cx + 1, slot] = cc.accent_byte(cc.A[kind], cc.S[size], True)
                if kind in rec.get("littered", ()):
                    channel, bit = cc.littered_bit(slot)
                    tex[cy, T * cx + cc.REGION_TEXEL, channel] |= 1 << bit
    crops = {cc.B[k] for k in CROPS}
    for (cx, cy), kind in (edge_kinds or {}).items():
        if 0 <= cx < cols and 0 <= cy < rows and int(tex[cy, T * cx, 0]) & cc.KIND_MASK not in crops:
            tex[cy, T * cx] = cc.pack_edge_kind(tex[cy, T * cx], kind)
    return tex, owner


def map_rooms(mm, keys, heights, readings, box, elf, shores_out=None):
    """The map's rooms as the rules take them: (open rooms {id: {"terrain", "area", "exits", "name"}}, own covers {id: own_cover()},
    placed [(id, cell, priority)], bloom room ids, census). `shores_out` (a dict) takes the water rooms (SHORES) soft_edges() looks
    into: {id: {"terrain", "exits", "cell"}}."""
    from bake.inputs import room_reading as rr
    census = collections.Counter()
    rooms, own, placed, bloom = {}, {}, [], []
    for rid, row in heights.items():
        core = row.get("core")
        m = mm.get(int(rid)) if rid.isdigit() else None
        if core and m is not None and m["terrain"] in SHORES and shores_out is not None:
            shores_out[rid] = {"terrain": m["terrain"], "exits": [str(t) for d in rr.exit_dirs(m) for t in m["exs"][d]],
                               "cell": (((core[0] + core[1]) // 2) // FINE, ((core[2] + core[3]) // 2) // FINE)}
        if not core or m is None or m["terrain"] not in OPEN or (rr.deathtrap(m) and is_fall(m.get("name"), m.get("desc"))):
            continue
        area = rr.area_of(mm, int(rid))
        rooms[rid] = {"terrain": m["terrain"], "area": area, "name": m.get("name") or "", "core": list(core), "dry_ground": m.get("dry_ground", ""),
                      "exits": [str(t) for d in rr.exit_dirs(m) for t in m["exs"][d]]}
        lines = []
        for there in rooms[rid]["exits"]:
            other, there_core = mm.get(int(there)) if there.isdigit() else None, (heights.get(there) or {}).get("core")
            if other is not None and there_core and other["terrain"] in ROW_LINES:
                lines.append((((there_core[0] + there_core[1]) // 2) // FINE, ((there_core[2] + there_core[3]) // 2) // FINE))
        rooms[rid]["lines"] = lines
        reading = readings.get(keys.get(int(rid)) or "")
        own[rid] = own_cover(reading, m["terrain"], census) if reading else None
        census["read" if own[rid] and own[rid]["base"] else "no_ground_words"] += 1
        cell = (((core[0] + core[1]) // 2) // FINE, ((core[2] + core[3]) // 2) // FINE)
        placed.append((rid, cell, -(core[1] - core[0] + 1) * (core[3] - core[2] + 1)))
        if (area or "").lower() in elf:
            bloom.append(rid)
    return rooms, own, placed, bloom, census


def run(world, map_path, readings_path=READINGS, areas_path=AREAS, say=log, write=True, rooms_out=None, field_step=None, workers=None, out=None,
        paint=None, given=None):
    """The cover map of the world folder `world` (a path or a WorldFolder): cover.bin, cover.json and world.json `surface.cover` written where
    `write`, into `out` (a release step's out/; `world` itself unless given). `paint`: the paint's world.json fields to merge
    (paint_files.merge_entry(); None: world.json has them). Returns the census."""
    from bake.inputs import room_reading as rr
    from bake.shared.world_io import WorldFolder, as_folder
    world = WorldFolder(world, out=out, given=given) if out else as_folder(world)
    meta = world.load("world.json")
    box = meta["box"]
    shape = (box["north"] - box["south"] + 1, box["east"] - box["west"] + 1)
    mm = rr.load(map_path)
    keys, ids = rr.by_key(mm)
    shores = {}
    heights_document = world.load("heights.json")
    heights = heights_document["rooms"]
    mm = dry_ground.laid(mm, heights_document.get(dry_ground.RECORD))
    readings = load_readings(readings_path)
    rooms, own, placed, bloom, census = map_rooms(mm, keys, heights, readings, box, load_areas(areas_path), shores_out=shores)
    from bake.inputs import hand_layers
    hands = growth_hands(hand_layers.read("growth").get("rooms", {}), {str(i): m for i, m in mm.items()}, ids)
    profiles = room_growth(mm, keys, readings, hands)
    records = fill(rooms, own)
    desol, desol_census = desolation.record(map_path, say=say)
    stood = props_pieces.load()
    words = desolation.load_words()
    drawn = {rid for rid in [*records, *shores] if trunk_drawn(stood.get(keys.get(int(rid))), words)}
    apply_desolation(records, desol, desol_census, drawn)
    census["desolation"] = desol_census
    cell_of = {rid: cell for rid, cell, _p in placed}
    for rid, rec in records.items():
        growth = profiles.get(rid)
        if growth:
            rec["growth"] = growth
            if growth.get("under") == "none":
                rec["accents"] = [a for a in rec["accents"] if a[0] not in UNDERGROWTH]
        refuse_accents(rec, hands.get(rid))
        ground = hands.get(rid, {}).get("ground")
        if ground:
            rec["base"] = [(ground, 1.0)]
            if hands[rid].get("lush"):
                rec["lush"] = True
                rec["variant"] = cc.VARIANT_WILD
        if rec["base"] and rec["base"][0][0] in CROPS and rid in cell_of:
            rec["row"] = row_step(cell_of[rid], rooms[rid].get("lines", ()), rooms[rid].get("core"), rid)
    census["fields_by_line"] = sum(1 for rid, r in records.items() if "row" in r and rooms[rid].get("lines"))
    faces = world.load("planes_faces.json").get("abrupt_face_sides", {}).get("sides", {}) if world.exists("planes_faces.json") else {}
    sharp, apart = sharp_edges(faces, {rid: cell for rid, cell, _p in placed})
    regions = {}
    owners = {}
    for rid, cell, prio in placed:
        if rid in records and (cell not in owners or prio < owners[cell][1]):
            owners[cell] = (rid, prio)
    owner_cells = {rid: cell for cell, (rid, _p) in owners.items()}
    shore_sharp, _apart = sharp_edges(faces, {**{rid: tuple(w["cell"]) for rid, w in shores.items()}, **owner_cells})
    edges, edge_kinds, pairs = soft_edges(rooms, records, owner_cells, sharp | shore_sharp, shores)
    census["soft_edges"] = sum(bin(m).count("1") for m in edges.values())
    census["soft_edge_cells"] = len(edges)
    census["soft_edge_pairs"] = dict(sorted(pairs.items()))
    tex, owner = cells(placed, records, shape, bloom, sharp=sharp, meta=rooms, regions_out=regions, edges=edges, edge_kinds=edge_kinds)
    plots = split_crop_plots(owner, rooms, records, placed, box)
    banks = bank_pieces(shores, desol, drawn)
    bank_cells = lay_banks(tex, owner, shores, banks)
    census["banks"] = {"rooms": len(banks), "laid": len(bank_cells)}
    T = cc.TEXELS_PER_CELL
    roads, road_census = road_surfaces.run(mm, keys, heights, readings, lambda i: rr.area_of(mm, i), say=say,
                                           desolation={rid: d["state"] for rid, d in desol.items()})
    road_placed = [(rid, (((h["core"][0] + h["core"][1]) // 2) // FINE, ((h["core"][2] + h["core"][3]) // 2) // FINE),
                    -(h["core"][1] - h["core"][0] + 1) * (h["core"][3] - h["core"][2] + 1)) for rid, h in heights.items() if rid in roads]
    road_cells = road_surfaces.way_cells(road_placed, roads, paint_files.site_roads(meta, paint), box, shape)
    for (cx, cy), (surface, condition) in road_cells.items():
        tex[cy, T * cx + cc.REGION_TEXEL] = cc.set_road(tex[cy, T * cx + cc.REGION_TEXEL], surface, condition)
    road_census["cells"] = len(road_cells)
    census["roads"] = road_census
    census.update({"rooms": len(records), "cells_owned": len(owner), "cells_drawn": int(np.count_nonzero(tex[:, 0::T, 0])),
                   "cells_with_region": int(np.count_nonzero(tex[:, cc.REGION_TEXEL::T, 0] & cc.KIND_MASK)),
                   "bloom_rooms": len(bloom), "sharp_edges": len(sharp), "face_pairs_apart": apart})
    census["basis"] = dict(collections.Counter(r["basis"] for r in records.values()))
    census["base"] = dict(collections.Counter(r["base"][0][0] for r in records.values()))
    census["patches"] = dict(collections.Counter(cc.PATCHES[p] for _r, p in regions.values()))
    census["accents"] = dict(collections.Counter(k for r in records.values() for k, _s in r["accents"]))
    if rooms_out is not None:
        rooms_out.update(records)
    if write:
        world.put_raster("cover.bin", tex, 9)
        cell_of = {rid: list(cell) for cell, rid in owner.items()}
        region_of = {rid: regions.get(cell, ([], 0)) for cell, rid in owner.items()}
        doc = {"schema": SCHEMA, "rooms": {rid: {"cell": cell_of.get(rid), "base": [list(b) for b in r["base"]],
                                                  "accents": [list(a) for a in r["accents"]], "state": r["state"], "variant": r["variant"],
                                                  **({"growth": r["growth"]} if "growth" in r else {}),
                                                  **({"desolation": r["desolation"]} if "desolation" in r else {}),
                                                  "basis": r["basis"], "region": [list(b) for b in region_of.get(rid, ([], 0))[0]],
                                                  "patch": cc.PATCHES[region_of.get(rid, ([], 0))[1]], **({"rows": round(float(np.degrees(cc.row_angle(r["row"]))), 1)}
                                                                          if "row" in r else {}), **({"road": list(roads[rid])} if rid in roads else {})}
                                for rid, r in sorted(records.items(), key=lambda e: int(e[0]))},
               "local_growth": {rid: v for rid, v in profiles.items() if rid not in records},
               "roads": {rid: list(v) for rid, v in sorted(roads.items(), key=lambda e: int(e[0])) if rid not in records},
               "census": {k: v for k, v in census.items()}}
        world.dump("cover.json", doc, separators=(",", ":"))
        meta = world.load("world.json")
        if paint is not None:
            paint_files.merge_entry(meta, paint)
        meta["surface"]["cover"] = {"file": "cover.bin", "width": int(tex.shape[1]), "height": int(tex.shape[0]), "per_cell": T,
                                    "layout": "RGBA8, three texels a cell across (base, accent, region), rows north to south, deflated (bake/shared/cover_codecs.py)",
                                    "plots": plots,
                                    "growth": {rid: {k: v for k, v in profile.items() if k in ("stand", "under", "bare", "saplings")}
                                               for rid, profile in profiles.items()},
                                    **cc.specs()["cover"], "road": cc.specs()["road"]}
        meta["surface"]["ground_field"] = ground_field(world, tex, box, plots, field_step, workers, say)
        world.dump("world.json", meta, indent="\t", ensure_ascii=False)
        world.flush()
    say("cover: %d open rooms (%s), %d cells of rooms, %d drawn; dropped: %d snow rows, %d unsure crops, %d crops on roads or built ground" % (
        len(records), ", ".join("%s %d" % kv for kv in sorted(census["basis"].items())), len(owner), census["cells_drawn"],
        census["snow_rows"], census["crop_unsure"], census["crop_on_road_or_built"]) + "; %d cell edges left sharp (faces and walls)" % len(sharp)
        + "; own patches %s" % ", ".join("%s %d" % kv for kv in sorted(census["patches"].items())))
    return dict(census)


def field_window(tex, box):
    return cover_field.Window.from_cover(tex, box)


def split_crop_plots(owner, rooms, records, placed, box):
    by_cell = collections.defaultdict(list)
    for rid, cell, _priority in placed:
        if rid in records:
            by_cell[cell].append(rid)
    plots = []
    for cell, rid in sorted(owner.items()):
        if not any(kind in CROPS for kind, _share in records[rid]["base"]):
            continue
        siblings = [other for other in by_cell[cell] if other != rid
                    and not any(kind in CROPS for kind, _share in records[other]["base"])]
        if not siblings:
            continue
        own = rooms[rid]["core"]
        others = [rooms[other]["core"] for other in siblings]
        bounds = [0.0, 0.0, cover_field.CELL, cover_field.CELL]
        for axis in range(2):
            own_low, own_high = own[axis * 2], own[axis * 2 + 1]
            below = [(other[axis * 2 + 1] + own_low) * 0.5 for other in others if other[axis * 2 + 1] <= own_low]
            above = [(own_high + other[axis * 2]) * 0.5 for other in others if other[axis * 2] >= own_high]
            origin = cell[axis] * FINE
            if below:
                bounds[axis] = (max(below) - origin) * cover_field.CELL / FINE
            if above:
                bounds[axis + 2] = (min(above) - origin) * cover_field.CELL / FINE
        if bounds != [0.0, 0.0, cover_field.CELL, cover_field.CELL] and bounds[2] > bounds[0] and bounds[3] > bounds[1]:
            plots.append({"cell": [cell[0] + box["west"], cell[1] - box["north"]],
                          "bounds": [round(v, 6) for v in bounds]})
    return plots


def ground_field(world, tex, box, plots, step, workers, say):
    from bake.shared import ctx
    data = cover_field.build(cover_field.Window.from_cover(tex, box, plots), step, workers or ctx.machine_workers(), say)
    world.write_bytes(cover_field.FILE, data)
    return cover_field.spec()


def release(in_dir, out_dir, map_path, stage, say=log):
    """Release step 7c: the cover map of the world in `in_dir` and world.json from the piece store (world_io.given_of()), the paint's world.json fields from the piece store (the paint step's,
    paint_files.entry_of()), and the world's final world.json and its game twin world.var written into `out_dir` with cover.bin,
    cover.json and ground_field.bin."""
    from bake.shared import game_rows, world_io
    from bake.shared.store import Store, store_path
    store = Store(store_path(), create=False)
    try:
        reader = store.reader()
        paint = paint_files.entry_of(reader, stage)
        given = world_io.given_of(reader, stage, (world_io.META,))
    finally:
        store.close()
    census = run(in_dir, map_path, say=say, field_step="cover_field." + stage, out=out_dir, paint=paint, given=given)
    game_rows.write(os.path.join(out_dir, "world.json"))
    return census


def main(argv=None):
    from bake.shared import paths as store_paths
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world", nargs="?", default=os.path.join(PROJECT, "data", "world"))
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--rooms", default="", help="room ids (comma separated) whose records to print; nothing is written")
    ap.add_argument("--in", dest="in_dir", help="release step 7c: the step's in/ folder (the world as the world bake wrote it)")
    ap.add_argument("--out", help="release step 7c: the step's out/ folder (the cover map, the ground field and the final world.json)")
    ap.add_argument("--stage", default="world", help="release step 7c: the bake stage whose pieces it reads and writes")
    args = ap.parse_args(argv)
    if args.in_dir:
        if not args.out or args.rooms:
            ap.error("--in goes with --out, without --rooms")
        print(json.dumps(release(args.in_dir, args.out, args.map, args.stage), indent=1))
        return
    records = {}
    census = run(args.world, args.map, write=not args.rooms, rooms_out=records)
    for rid in [r for r in args.rooms.split(",") if r]:
        print(rid, json.dumps(records.get(rid)))
    if not args.rooms:
        print(json.dumps(census, indent=1))


if __name__ == "__main__":
    main()
