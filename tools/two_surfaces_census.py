#!/usr/bin/env python3
"""Two surfaces at one height (B8, FIX.620): a map-wide census over a baked world folder, pure Python, no Godot, nothing written.

For every place where two baked layers can lay a surface, the points where the two heights lie within GAP of each other (the depth
buffer cannot tell them apart: the player sees flicker). Counts by CLASS (the pair of layers), rooms named.

World (data/world), layers READ: the land (height_fine.bin), the water sheets (water.bin + water.json reaches' level), the plates a room
draws of its own (surface.json `plates` of kind built, floor, deck, bridge: a deck is a slab DECK_THICKNESS thick, so its top and its
underside are two faces), the pads (surface.json house_pads, sockets, terraces). Frames (frame_land.bin, edges.json.gz `frames`, the map for
names), layers READ: the frame's land, its bodies' water sheets, the rooms' floors.
NOT read, out of reach of the bake's files (the game draws them): props flush with a floor (FIX.571), a way's plate and its hole lining
(drawn at runtime from words), the game's soil skirts, the frame land under the storey cut (the client cuts and sinks it), the cave shell
(cave_shell.bin, an instance's own rock), side_pieces, a miniature's runtime plate, a prop's base.

What the client separates by a constant is modelled, so it is not counted as a fight: the world land lies LAND_UNDER under every plate
(TerrainFacts.LAND_UNDER), a frame's land lies UNDER_ROOM under every room's floor (FrameLand.UNDER_ROOM), a deck is DECK_THICKNESS thick.
The raw ties those constants clear are counted apart (`cleared`).

    python3 tools/two_surfaces_census.py [--world=DIR] [--map=FILE] [--room=ID ...] [--gap=0.032] [--json] [--tickets]

The map-wide counts are report-only bands in data/count_bands.json (two_surfaces_*): a line each, never a failure.
"""
from __future__ import annotations

import argparse
import gzip
import json
import math
import os
import re
import sys
import time
from collections import defaultdict

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import frame_land as fl  # noqa: E402
from bake.land_codecs import DECK_THICKNESS  # noqa: E402
from bake.paths import ROOT  # noqa: E402
from bake.world_io import WorldFolder, runs_labels  # noqa: E402

CLASSES = ("deck_vs_land", "deck_vs_water", "deck_vs_deck", "plate_vs_deck", "plate_vs_plate", "plate_vs_land", "plate_vs_water",
           "pad_vs_plate", "water_vs_land", "frame_water_vs_land", "frame_room_vs_water", "frame_deck_vs_water", "frame_room_vs_room")

GAP = 0.032                # two float16 steps of the land at 16-32 (0.0156 each) over 0.03, tools/deck_surfaces_probe.gd's two faces; flicker_census.gd's CLEAR is 0.02 (see --gap)
MIN_POINTS = 4             # fine points (a quarter of 1/16 cell squared... a sliver at a seam does not read as a flicker): fewer is no hit
MIN_AREA = 0.02            # cells squared two room rectangles must share (flicker_census's frame check)
LAND_UNDER = 0.3           # TerrainFacts.LAND_UNDER: the world's land lies this far under every plate
UNDER_ROOM = 0.03          # FrameLand.UNDER_ROOM: a frame's land lies this far under a room's floor
from bake.grid import CELL_UNITS as GRID  # noqa: E402  (FIX.800: the one home; Grid.SIZE: units a cell)
BRIDGE_HALF = 3.5          # bake/surface_recipe.py BRIDGE_HALF: a bridge's plate is a strip as wide as its deck (units)
PLATE_KINDS = ("built", "floor")
DECK_KINDS = ("deck", "bridge")
BRIDGE_WORDS = re.compile(r"\bbridge\b", re.I)


# --- the lattice -----------------------------------------------------------------------------------------------------------------
class Lattice:
    """Points on a lattice of `per` a cell: point (j, i) at x = west + (i + 0.5) / per, y = north - (j + 0.5) / per (`west` and `north` the grid's
    edges in cells), row 0 the north. The world's fine grid and a frame's land are both this."""

    def __init__(self, west, north, per, shape):
        self.west, self.north, self.per, self.shape = float(west), float(north), int(per), shape

    def window(self, rect):
        """(j0, j1, i0, i1) half open of the points whose middle lies in rect (x0, y0, x1, y1) (cells), clipped to the grid."""
        x0, y0, x1, y1 = rect
        i0 = int(math.ceil((x0 - self.west) * self.per - 0.5))
        i1 = int(math.ceil((x1 - self.west) * self.per - 0.5))
        j0 = int(math.ceil((self.north - y1) * self.per - 0.5))
        j1 = int(math.ceil((self.north - y0) * self.per - 0.5))
        return max(j0, 0), min(j1, self.shape[0]), max(i0, 0), min(i1, self.shape[1])

    def xy(self, j0, j1, i0, i1):
        """(x, y) of the window's points, each (rows, columns)."""
        x = self.west + (np.arange(i0, i1) + 0.5) / self.per
        y = self.north - (np.arange(j0, j1) + 0.5) / self.per
        return np.broadcast_arrays(x[None, :], y[:, None])


def overlap(a, b):
    """The rectangle two (x0, y0, x1, y1) rectangles share, or None."""
    r = (max(a[0], b[0]), max(a[1], b[1]), min(a[2], b[2]), min(a[3], b[3]))
    return r if r[0] < r[2] and r[1] < r[3] else None


def area(rect):
    return (rect[2] - rect[0]) * (rect[3] - rect[1])


class Item:
    """A flat-ish surface a layer lays: `room`, `layer` (plate, deck, pad), rect (cells), `top` its upper face, `thick` the slab under it (0 for a
    plane), tilt (per unit, east and north) about `centre`."""

    def __init__(self, room, layer, rect, top, thick=0.0, tilt=(0.0, 0.0), centre=(0.0, 0.0)):
        self.room, self.layer, self.rect, self.top, self.thick, self.tilt, self.centre = room, layer, rect, float(top), float(thick), tilt, centre

    def faces(self, x, y):
        """The item's faces' heights at points x, y: [top, underside] (the underside only for a slab)."""
        top = self.top + (self.tilt[0] * (x - self.centre[0]) + self.tilt[1] * (y - self.centre[1])) * GRID
        return [top] + ([top - self.thick] if self.thick else [])


def tied(heights, faces, gap):
    """Bool over the points: some face of `faces` (arrays) lies within gap of `heights` (array). Pure."""
    out = np.zeros(np.shape(heights), bool)
    for face in faces:
        out |= np.abs(np.asarray(heights) - face) < gap
    return out


def tied_faces(a_faces, b_faces, gap):
    """Bool over the points: some face of a lies within gap of some face of b (two lists of arrays). Pure."""
    out = np.zeros(np.shape(a_faces[0]), bool)
    for fa in a_faces:
        out |= tied(fa, b_faces, gap)
    return out


# --- hits ------------------------------------------------------------------------------------------------------------------------
class Hits:
    """class -> room -> {"points", "gap", "others": {id: points}}; counts need MIN_POINTS in a place."""

    def __init__(self):
        self.rows = defaultdict(lambda: defaultdict(lambda: {"points": 0, "gap": 9.9, "others": defaultdict(int)}))
        self.cleared = defaultdict(lambda: defaultdict(int))

    def add(self, cls, room, mask, gap_found, other=""):
        n = int(mask.sum())
        if not n:
            return
        row = self.rows[cls][str(room)]
        row["points"] += n
        row["gap"] = min(row["gap"], float(gap_found[mask].min()))
        if other:
            row["others"][str(other)] += n

    def settle(self, least=MIN_POINTS):
        """{class: {room: row}} with the places under `least` points dropped."""
        out = {}
        for cls in CLASSES:
            rooms = {r: row for r, row in self.rows.get(cls, {}).items() if row["points"] >= least}
            out[cls] = {r: {"points": row["points"], "gap": round(row["gap"], 4), "others": dict(sorted(row["others"].items(), key=lambda kv: -kv[1])[:6])}
                        for r, row in sorted(rooms.items(), key=lambda kv: -kv[1]["points"])}
        return out


def min_gap(heights, faces):
    out = np.full(np.shape(heights), 9.9)
    for face in faces:
        out = np.minimum(out, np.abs(np.asarray(heights) - face))
    return out


def pair_hits(hits, cls, a, b, lat, gap, shift_b=0.0):
    """Count the points where item a's faces lie within gap of item b's faces over their common rectangle (a and b not the same room)."""
    common = overlap(a.rect, b.rect)
    if common is None:
        return
    j0, j1, i0, i1 = lat.window(common)
    if j0 >= j1 or i0 >= i1:
        return
    x, y = lat.xy(j0, j1, i0, i1)
    fa, fb = a.faces(x, y), [f - shift_b for f in b.faces(x, y)]
    mask = tied_faces(fa, fb, gap)
    hits.add(cls, a.room, mask, min_gap_faces(fa, fb), b.room)
    hits.add(cls, b.room, mask, min_gap_faces(fa, fb), a.room)


def min_gap_faces(fa, fb):
    out = np.full(np.shape(fa[0]), 9.9)
    for x in fa:
        out = np.minimum(out, min_gap(x, fb))
    return out


# --- the world --------------------------------------------------------------------------------------------------------------------
def plate_rect(p):
    """A kind plate's footprint (x0, y0, x1, y1) cells: a bridge's strip (a cell along its span, BRIDGE_HALF units across), else its `part`."""
    cx, cy = p["c"]
    if p.get("kind") == "bridge":
        along = 0.5, BRIDGE_HALF / GRID
        hx, hy = along if p.get("along") == "x" else (along[1], along[0])
    else:
        pw, ph = (p.get("part") or (16.0, 16.0))[:2]
        hx, hy = pw / (2 * GRID), ph / (2 * GRID)
    return (cx - hx, cy - hy, cx + hx, cy + hy)


def stands_of(heights):
    """{room: where its floor is drawn} for the rooms whose heights.json `stand` differs from their `floor` (the game's LayoutLand.baked_floor
    reads entry.get("stand", entry["floor"])): a miniature's storey rows. `heights`: heights.json's `rooms`."""
    return {str(rid): float(row["stand"]) for rid, row in heights.items()
            if row.get("stand") is not None and abs(float(row["stand"]) - float(row.get("floor", row["stand"]))) > 1e-6}


def terrace_of(surface):
    """{room: terrace index} over surface.json `terraces`: the rooms of one terrace lie side by side on ONE plate at its `level` (bake/miniature_levels.py),
    so their surface.json plates are one surface's inputs, never two surfaces."""
    return {str(rid): n for n, t in enumerate((surface.get("terraces") or {}).get("list", ())) for rid in t.get("rooms", ())}


def one_terrace(terraces, a, b):
    """True when rooms a and b are members of the same terrace."""
    return str(a) in terraces and terraces.get(str(a)) == terraces.get(str(b))


def world_items(surface, stands=None):
    """(plates, decks, pads): Items of surface.json's kind plates (built, floor), decks (deck, bridge) and the pads. `stands` (stands_of): a room whose
    stand differs from its floor has its plate compared where it is drawn (a deck keeps its own `f`)."""
    stands = stands or {}
    plates, decks, pads = [], [], []
    for rid, p in sorted(surface.get("plates", {}).items(), key=lambda kv: int(kv[0])):
        kind = p.get("kind")
        if kind not in PLATE_KINDS + DECK_KINDS:
            continue
        top = p["f"] if kind in DECK_KINDS else stands.get(str(rid), p["f"])
        item = Item(rid, "deck" if kind in DECK_KINDS else "plate", plate_rect(p), top, DECK_THICKNESS if kind in DECK_KINDS else 0.0,
                    tuple(p.get("tilt") or (0.0, 0.0)), tuple(p["c"]))
        (decks if kind in DECK_KINDS else plates).append(item)
    for pad in (surface.get("house_pads") or {}).get("list", ()):
        if pad.get("laid"):
            for rid, level in (pad.get("levels") or {}).items():
                pads.append(Item(rid, "pad", rect_about(pad["centre"], pad["half"]), level))
    for pad in (surface.get("sockets") or {}).get("list", ()):
        if pad.get("laid") and pad.get("level") is not None:
            pads.append(Item("socket:" + pad["id"], "pad", rect_about(pad["centre"], pad["half"]), pad["level"]))
    plate_of = {i.room: i for i in plates + decks}
    for t in (surface.get("terraces") or {}).get("list", ()):
        for rid in t.get("rooms", ()):
            if rid in plate_of:
                pads.append(Item(rid, "pad", plate_of[rid].rect, t["level"]))
    return plates, decks, pads


def rect_about(centre, half):
    """A pad's footprint (cells) from `centre` (cells) and `half` (units, east and north); a turned pad takes its bounding box."""
    return (centre[0] - half[0] / GRID, centre[1] - half[1] / GRID, centre[0] + half[0] / GRID, centre[1] + half[1] / GRID)


def pairs_near(items):
    """Index pairs (a, b) of items whose rectangles overlap, by a sweep along x."""
    order = sorted(range(len(items)), key=lambda k: items[k].rect[0])
    for n, a in enumerate(order):
        for b in order[n + 1:]:
            if items[b].rect[0] >= items[a].rect[2]:
                break
            if overlap(items[a].rect, items[b].rect):
                yield a, b


def world_pass(hits, lat, land, labels, levels, plates, decks, pads, gap, terraces=None):
    """The world's pairs: items against the land and the water sheets, and against each other (rooms of one terrace are one surface: no pair)."""
    terraces = terraces or {}
    for item in plates + decks + pads:
        j0, j1, i0, i1 = lat.window(item.rect)
        if j0 >= j1 or i0 >= i1:
            continue
        x, y = lat.xy(j0, j1, i0, i1)
        faces = item.faces(x, y)
        h = land[j0:j1, i0:i1].astype(np.float64)
        wet = labels[j0:j1, i0:i1] > 0
        level = levels[labels[j0:j1, i0:i1]]
        if item.layer == "deck":
            hits.add("deck_vs_land", item.room, tied(h, faces, gap), min_gap(h, faces))
            hits.add("deck_vs_water", item.room, wet & tied(level, faces, gap), min_gap(level, faces))
        elif item.layer == "plate":
            raw = tied(h, faces, gap)
            hits.cleared["plate_vs_land"][item.room] += int(raw.sum())
            hits.add("plate_vs_land", item.room, tied(h - LAND_UNDER, faces, gap), min_gap(h - LAND_UNDER, faces))
            hits.add("plate_vs_water", item.room, wet & tied(level, faces, gap), min_gap(level, faces))
    for a, b in pairs_near(decks):
        pair_hits(hits, "deck_vs_deck", decks[a], decks[b], lat, gap)
    for a in decks:
        for b in plates:
            if overlap(a.rect, b.rect):
                pair_hits(hits, "plate_vs_deck", a, b, lat, gap)
    for a, b in pairs_near(plates):
        if not one_terrace(terraces, plates[a].room, plates[b].room):
            pair_hits(hits, "plate_vs_plate", plates[a], plates[b], lat, gap)
    for pad in pads:
        for other in plates + decks:
            if other.room != pad.room and overlap(pad.rect, other.rect) and not one_terrace(terraces, pad.room, other.room):
                pair_hits(hits, "pad_vs_plate", pad, other, lat, gap)


def water_vs_land(hits, land, labels, levels, gap, rooms_at, lat, chunk=400):
    """The water sheet against the land under it, over the whole grid (water_vs_land): the rooms by the map's cell of the point."""
    n_rows = land.shape[0]
    for j in range(0, n_rows, chunk):
        sub = labels[j:j + chunk]
        if not sub.any():
            continue
        h = land[j:j + chunk].astype(np.float32)
        gap_found = np.abs(levels[sub] - h)
        mask = (sub > 0) & (gap_found < gap)
        jj, ii = np.nonzero(mask)
        for r, c in zip(jj, ii):
            x = lat.west + (c + 0.5) / lat.per
            y = lat.north - (j + r + 0.5) / lat.per
            room = rooms_at.get((int(math.floor(x + 0.5)), int(math.floor(y + 0.5))), "cell")
            row = hits.rows["water_vs_land"][str(room)]
            row["points"] += 1
            row["gap"] = min(row["gap"], float(gap_found[r, c]))


# --- the frames -------------------------------------------------------------------------------------------------------------------
def frame_pass(hits, fid, land, rows, names, gap, decks=frozenset()):
    """One frame's pairs: the water sheets against the land, the rooms' floors against the sheets and against each other. `decks`: the rooms
    the client draws as a deck over water (water.json `deck_fronts`, FIX.807)."""
    lat = Lattice(land.west, land.north + 1, fl.PER, land.height.shape)
    levels = np.zeros(max([b["id"] for b in land.bodies] + [0]) + 1)
    for b in land.bodies:
        levels[b["id"]] = b["level"]
    wet = land.water > 0
    sheet = levels[land.water]
    gap_found = np.abs(sheet - land.height)
    hits.add("frame_water_vs_land", fid, wet & (gap_found < gap), gap_found)
    in_body = {rid for b in land.bodies for rid in b["rooms"]}
    items = []
    for rid, row in rows.items():
        if rid in in_body:
            continue
        r = fl.lattice_rect(row)
        items.append(Item(rid, "room", r, int(row[4]) * fl.LEVEL_HEIGHT + float(row[5])))
    for item in items:
        j0, j1, i0, i1 = lat.window(item.rect)
        if j0 >= j1 or i0 >= i1:
            continue
        cls = "frame_deck_vs_water" if item.room in decks or BRIDGE_WORDS.search(names.get(item.room, "")) else "frame_room_vs_water"
        w = wet[j0:j1, i0:i1]
        s = sheet[j0:j1, i0:i1]
        hits.add(cls, item.room, w & (np.abs(s - item.top) < gap), np.abs(s - item.top), "frame " + fid)
    for a, b in pairs_near(items):
        common = overlap(items[a].rect, items[b].rect)
        if area(common) < MIN_AREA:
            continue
        pair_hits(hits, "frame_room_vs_room", items[a], items[b], lat, gap)


# --- the census -------------------------------------------------------------------------------------------------------------------
def room_cells(map_path):
    """({(x, y): room id} of the map's storey 0 rooms, {room id: name}); both empty without a map."""
    if not map_path or not os.path.exists(map_path):
        return {}, {}
    from bake import mapxml
    cells, names = {}, {}
    for r in mapxml.rooms_of(map_path):
        names[r.id] = r.name
        if r.z == 0:
            cells.setdefault((r.x, r.y), r.id)
    return cells, names


def census(world_dir, map_path=None, gap=GAP, rooms=None):
    started = time.time()
    world = WorldFolder(world_dir)
    cells, names = room_cells(map_path)
    read, missing = [], []
    hits = Hits()
    fine_meta = world.meta["height_fine"]
    land = np.asarray(world.fine).reshape(int(fine_meta["height"]), int(fine_meta["width"]))
    box = world.box
    lat = Lattice(box["west"] - 0.5, box["north"] + 0.5, int(fine_meta["points_per_cell"]), land.shape)
    read.append("land: height_fine.bin")
    runs = world.runs
    reaches = world.load("water.json")["reaches"] if world.exists("water.json") else []
    deck_rooms = frozenset(str(r) for r in ((world.load("water.json").get("deck_fronts") or {}) if world.exists("water.json") else ()))
    levels = np.zeros(max([r["id"] for r in reaches] + [0]) + 1, np.float32)
    for r in reaches:
        levels[r["id"]] = r["level"]
    labels = runs_labels(runs, land.shape, np.uint16)
    read.append("water sheets: water.bin + water.json")
    surface = world.load("surface.json")
    plates, decks, pads = world_items(surface, stands_of(world.load("heights.json")["rooms"]) if world.exists("heights.json") else None)
    read.append("plates: surface.json plates (%d built/floor, %d deck/bridge), pads (%d)" % (len(plates), len(decks), len(pads)))
    world_pass(hits, lat, land, labels, levels, plates, decks, pads, gap, terrace_of(surface))
    water_vs_land(hits, land, labels, levels, gap, cells, lat)
    frames = 0
    if world.exists("frame_land.bin") and world.exists("edges.json.gz"):
        _, lands = fl.decode(world.read_bytes("frame_land.bin"))
        with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt") as handle:
            table = json.load(handle)
        for fid, land_of in sorted(lands.items()):
            rows = (table["frames"].get(fid) or {}).get("rooms") or {}
            if rows:
                frame_pass(hits, fid, land_of, rows, names, gap, deck_rooms)
                frames += 1
        read.append("frames: frame_land.bin (%d lands) + edges.json.gz rows%s" % (frames, "" if names else " (no map: no deck words)"))
    else:
        missing.append("frames: no frame_land.bin")
    settled = hits.settle()
    # a frame class is named by its frame's rows: fold the frame id out into its rooms
    if rooms:
        settled = {c: {r: row for r, row in d.items() if r in rooms or any(o in rooms for o in row["others"])} for c, d in settled.items()}
    return {"gap": gap, "min_points": MIN_POINTS, "seconds": round(time.time() - started, 1), "classes": settled,
            "counts": {c: len(d) for c, d in settled.items()}, "cleared": {c: {"rooms": sum(1 for n in d.values() if n >= MIN_POINTS),
                                                                               "points": sum(d.values())} for c, d in hits.cleared.items()},
            "read": read, "not_read": missing + NOT_READ}


NOT_READ = ["props flush with a floor (FIX.571: client side)", "a way's plate and hole lining (drawn at runtime)", "the frame land under the storey cut (client)",
            "cave_shell.bin, side_pieces.bin, a miniature's runtime plate, soil skirts (client)"]

# the ticket rooms (docs/tasks/backlog MAPEDIT.n, current_room) and the proofs, scored by --tickets
TICKETS = {"MAPEDIT.196": "709", "MAPEDIT.214": "902", "MAPEDIT.270": "1983", "MAPEDIT.413": "116166", "MAPEDIT.766": "13240", "MAPEDIT.778": "105219",
           "MAPEDIT.805": "17246", "MAPEDIT.860": "105219", "MAPEDIT.909": "3184", "MAPEDIT.913": "1618", "MAPEDIT.916": "108329",
           "MAPEDIT.919": "11509", "MAPEDIT.936": "117079", "MAPEDIT.957": "117087", "MAPEDIT.978": "14532", "MAPEDIT.1135": "107788",
           "MAPEDIT.1237": "118677", "MAPEDIT.1245": "1647 (not to count: the pier)", "MAPEDIT.1248": "1618", "MAPEDIT.1285": "14532"}


def classes_of(out, room):
    """{class: row} where `room` is named (as a room or as the other of a pair)."""
    return {c: d[room] if room in d else {"points": d_other(d, room)} for c, d in out["classes"].items() if room in d or d_other(d, room)}


def d_other(d, room):
    return sum(row["others"].get(room, 0) for row in d.values())


def bands(counts):
    """The report-only band lines of data/count_bands.json, one a class: never a failure."""
    from bake import count_bands
    say = "two surfaces %s: %d rooms"
    return [count_bands.check("two_surfaces_deck_vs_land", counts["deck_vs_land"], say % ("deck_vs_land", counts["deck_vs_land"]))[1],
            count_bands.check("two_surfaces_deck_vs_water", counts["deck_vs_water"], say % ("deck_vs_water", counts["deck_vs_water"]))[1],
            count_bands.check("two_surfaces_deck_vs_deck", counts["deck_vs_deck"], say % ("deck_vs_deck", counts["deck_vs_deck"]))[1],
            count_bands.check("two_surfaces_plate_vs_deck", counts["plate_vs_deck"], say % ("plate_vs_deck", counts["plate_vs_deck"]))[1],
            count_bands.check("two_surfaces_plate_vs_plate", counts["plate_vs_plate"], say % ("plate_vs_plate", counts["plate_vs_plate"]))[1],
            count_bands.check("two_surfaces_plate_vs_land", counts["plate_vs_land"], say % ("plate_vs_land", counts["plate_vs_land"]))[1],
            count_bands.check("two_surfaces_plate_vs_water", counts["plate_vs_water"], say % ("plate_vs_water", counts["plate_vs_water"]))[1],
            count_bands.check("two_surfaces_pad_vs_plate", counts["pad_vs_plate"], say % ("pad_vs_plate", counts["pad_vs_plate"]))[1],
            count_bands.check("two_surfaces_water_vs_land", counts["water_vs_land"], say % ("water_vs_land", counts["water_vs_land"]))[1],
            count_bands.check("two_surfaces_frame_water_vs_land", counts["frame_water_vs_land"], say % ("frame_water_vs_land", counts["frame_water_vs_land"]))[1],
            count_bands.check("two_surfaces_frame_room_vs_water", counts["frame_room_vs_water"], say % ("frame_room_vs_water", counts["frame_room_vs_water"]))[1],
            count_bands.check("two_surfaces_frame_deck_vs_water", counts["frame_deck_vs_water"], say % ("frame_deck_vs_water", counts["frame_deck_vs_water"]))[1],
            count_bands.check("two_surfaces_frame_room_vs_room", counts["frame_room_vs_room"], say % ("frame_room_vs_room", counts["frame_room_vs_room"]))[1]]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the baked world folder (read only)")
    ap.add_argument("--map", default=None, help="the MMapper XML (room names and cells); default: the store's map")
    ap.add_argument("--room", action="append", help="only places naming this room (repeatable)")
    ap.add_argument("--gap", type=float, default=GAP)
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--tickets", action="store_true", help="score the FIX.620 tickets and the proof rooms")
    args = ap.parse_args(argv)
    map_path = args.map
    if map_path is None:
        try:
            from bake import mapxml
            map_path = mapxml.default_map()
        except Exception:   # noqa: BLE001  (no store here: no names, no cells)
            map_path = None
    out = census(args.world, map_path, args.gap, set(args.room) if args.room else None)
    if args.json:
        print(json.dumps(out, indent=1))
        return 0
    print("two surfaces census: gap %.3f, %d points least, %.1f s" % (out["gap"], out["min_points"], out["seconds"]))
    for line in bands(out["counts"]):
        print("  " + line)
    for c in CLASSES:
        rooms = out["classes"][c]
        print("  %s: %s" % (c, ", ".join("%s(%d)" % (r, row["points"]) for r, row in list(rooms.items())[:12]) + (" ..." if len(rooms) > 12 else "")))
    print("  cleared by a client constant (raw ties, not fights): " + ", ".join("%s %d rooms %d points" % (c, v["rooms"], v["points"]) for c, v in out["cleared"].items()))
    print("  read: " + "; ".join(out["read"]))
    print("  not read: " + "; ".join(out["not_read"]))
    if args.tickets:
        for name, room in TICKETS.items():
            rid = room.split()[0]
            found = classes_of(out, rid)
            print("  %s room %s: %s" % (name, room, ", ".join("%s %d" % (c, row["points"]) for c, row in found.items()) or "no hit"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
