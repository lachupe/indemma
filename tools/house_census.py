#!/usr/bin/env python3
"""FEAT.271 / FEAT.297: the census of free-standing buildings of the open world. Read-only: reads a baked world, writes nothing unless --json.

    python3 tools/house_census.py --world=DIR [--json=FILE] [--near=ROOM[,ROOM...]]

Who counts (one row per building, a room in one row only):
  whole cell   INDOORS rooms on the world grid in no space, each on a whole cell, joined by their exits into one building; also a room of
               any other terrain in no frame whose own words say it is a building (names_itself(): a hollow oak in a FOREST, an inn
               of CITY terrain) while the bake lays kit walls round it, and the storey up or down a tree home its words put in that tree
  in its room  the same, drawn small inside the room it is entered from (edges `world` row with a scale under 1: layout_placement's
               "small building with no room beyond its front room's side"; found.json still calls these spaces miniature)
  instance     a baked frame of kind portal or legendhome, mostly INDOORS, with a compass way in from the land
  miniature    the same, of kind miniature
  Left out and counted on their own lines: INDOORS rooms whose name is no building (canyons, ledges, trees: MUME's terrain, not a house,
  but a dwelling the name says: Inside an Oak, Forest Shelter, A Burial Crypt);
  spaces entered by a stair, shaft, cave or path head (nothing building-shaped stands outside); hidden spaces.
  town: rooms or doorstep are a town's (CITY terrain, or a place the walls census calls a town): counted apart, no fault is about them.

The faults, thresholds in the constants below:
  slope       the land under the wall lines (grid rooms) or the model's footprint (fronts) differs by more than SLOPE units
  wall foot   grid rooms: the lowest kit piece of each spot along the walls differs by more than FOOT round the room (a wall stepping down a slope)
  hover       grid rooms: a wall's lowest piece more than HOVER over the land under it
  sunk        grid rooms: a wall's lowest piece more than SUNK under the room's floor
  off line    grid rooms: a kit piece of the room's sides more than OFF_LINE units off the room's outline
  apart       grid rooms: the room's rectangle stands more than APART cells from the room of a walked way in (the way is stretched)
  gap         grid rooms: the walls census (FIX.616) finds a wall with a gap, or a closed side with no wall under open sky
  door step   grid rooms: a walked way in between floors more than STEP apart. Stood fronts: the doorstep's floor more than STEP from the
              land at the model's door
  no seat     frames: the bake laid no footprint for a model at the main way in (mouth_seats.json `buildings`: missing or unlaid)
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]

import numpy as np  # noqa: E402

from bake.planes import building_size, house_footprint  # noqa: E402
from bake.tools import place_walls_census as walls  # noqa: E402
from bake.shared import found_layer, land_samples, mapxml  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.shared.paths import ROOT  # noqa: E402

SLOPE = 1.0
FOOT = 1.0
HOVER = 0.5
SUNK = 1.0
OFF_LINE = 1.5
STEP = 1.0
APART = 0.25
COMPASS = {"north", "east", "south", "west"}
WET = {"WATER", "RAPIDS", "UNDERWATER", "SHALLOW"}
FILL_MOST = 3.1         # bake/building_fronts.py: the most a footprint's land is filled
BUILDING_FAMILIES = {"house", "tower", "keep", "legend"}
BUILDING_ICONS = {"house", "hut", "cabin", "chapel", "tower", "dark_tower", "legend_home"}
# The dwellings the words name besides a house (FEAT.271 step 1 (i)): a home in or of a tree, a hive, a tent (before a house's words: an Ent-home is a tree's,
# and in a description before all, as a barracks "in this long flat tent ... of the fort" is a tent, not a tower). A crypt is a building whose model is the
# user's choice (house_exceptions.json).
TREE_HOME = r"\b(inside|within|belly of)\b(?:[\w' -]+?)?\b(tree|oak|trunk)\b|\bhollow(?:ed)?(?: out)?\b(?:[\w' -]+?)?\b(tree|oak|trunk)\b|\bent-?home\b"
DWELLINGS = (
    ("tree home", TREE_HOME),
    ("hive", r"\b(bee-?)?hive\b"),
    ("tent", r"\b(tent|tents|tented)\b"),
    ("crypt", r"\b(crypt|mausoleum|sepulchre)\b"),
    ("dugout", r"\b(dugout|dug-out)\b"),             # a room dug half into the earth (Dugout Room in the Brambles 103125)
)
# A description whose first sentence stands the reader inside a hollow trunk (Huge, Rotten Trunk 107236: "Inside the hollow, rotten trunk of this giant,
# fallen tree"): a tree home, whatever its name says.
HOLLOW_DESC = r"\b(?:inside|within)(?: the| a| an)? hollow(?:ed)?(?:,? [\w'-]+){0,2}? (?:trunk|tree|oak|log)\b"
HOUSES = (
    ("temple", r"\b(temple|shrine|chapel|sanctuary|altar)\b"),
    ("tower", r"\b(tower|keep|fort|fortress|castle|citadel|watchtower|stronghold|outpost)\b"),
    ("mill", r"\b(mill|windmill|watermill)\b"),
    ("farm", r"\b(farm|farmhouse|barn|stable|stables|granary|shed|byre|pigsty|coop|sty)\b"),
    ("inn or shop", r"\b(inn|tavern|alehouse|pub|shop|store|smithy|forge|bakery|workshop|brewery|metalworks)\b"),
)
HOMES = (
    ("hut", r"\b(hut|cabin|shack|hovel|cottage|shanty|lodge)\b"),
    ("house", r"\b(house|home|hall|manor|dwelling|residence|mansion|hole|smial)\b"),
)
KINDS = HOUSES + DWELLINGS + HOMES                 # the order a room's name is read in: a tower named with a tent beside it is still the tower
DESC_KINDS = DWELLINGS + HOUSES + HOMES            # the order a description is read in, the dwellings first
KIND = dict(KINDS)
NOT_BUILDING = re.compile(r"\b(canyon|valley|slope|cliff|ledge|crevice|pit|rocks?|waterfall|falling|clouds|branches|tree|grove|forest|bridge|causeway|stakes|"
                          r"misty|chasm|abyss|ravine|gorge|cave|cavern|burrow|den|crypt|grave|tomb|ending|bottom|deep|depths|mountain|ferry|hollow|oak|barrow|cairn|causeway)\b")
# A name in NOT_BUILDING's words that still names a building: a house, hut or shelter, or a dwelling (Inside an Oak, Forest Shelter, A Burial Crypt).
HOME_NAME = re.compile("|".join(KIND[k] for k in ("tree home", "hive", "tent", "crypt", "hut", "house")) + r"|\bshelter\b")
# A room of the open land whose map terrain is no INDOORS (a FOREST hollow oak, a CITY inn) counts where its own words say it is a building: its name
# names a dwelling, or ends in a building's noun with no place word in it ("Tailor's Shop", not "Bushy Fields behind a Shack"), or its description's first
# sentence stands the reader in it ("As you enter this small house", "You stand in a small inn"); and only while the bake lays kit walls round it.
# A room up or down a tree home that its words put in that same tree (Tree-top Vantage: "deep inside of an old oak tree") is a storey of it.
OWN_NAME = re.compile(r"^(?!.*\b(?:before|outside|behind|near|by|beside|in front of|on|along|above|below|under|at|across|around|between|off|over|past|top of|edge of|road|path|track|north|south|east|west)\b)"
                      r".*\b(inn|tavern|alehouse|pub|shop|store|smithy|forge|bakery|workshop|brewery|metalworks|hut|cabin|shack|hovel|cottage|shanty|lodge|tent|"
                      r"house|farmhouse|barn|stables?|granary|shed|barracks|hive)$")
SELF_DESC = re.compile(r"\b(?:this|these|this is the|you stand in an?|you are in an?|you(?: have)? enter(?:ed)? (?:this|an?))\s+(?:[\w'-]+\s+){0,3}?"
                       r"(inn|tavern|pub|shop|house|cottage|cabin|hut|tent|barracks|stables|metalworks|workshop|smithy)\b")
TREE_STOREY = re.compile(r"\b(tree-?top|treetop|branches)\b")


def names_itself(name, desc):
    """Whether a room's own words say it is a building (OWN_NAME, a dwelling's name, SELF_DESC on the first sentence)."""
    low = re.sub(r"^the\s+", "", (name or "").strip().lower())
    first = re.split(r"(?<=[.!?])\s", " ".join((desc or "").lower().split()), maxsplit=1)[0]
    return bool(re.search("|".join(KIND[k] for k in ("tree home", "hive", "tent", "dugout")), low) or OWN_NAME.search(low) or SELF_DESC.search(first)
                or re.search(HOLLOW_DESC, first))


FRONT_PIECES = ("house", "hut", "tower", "dark_tower", "chapel", "gate")
NO_FRONT_PIECES = ("stairwell", "cut", "mouth", "thicket", "waymark", "path", "ship", "course")


def kind_of(names, descs):
    first = [re.split(r"(?<=[.!?])\s", " ".join((d or "").lower().split()), maxsplit=1)[0] for d in descs]
    if any(re.search(HOLLOW_DESC, f) for f in first):
        return "tree home"
    for texts, kinds in ((names, KINDS), (descs, DESC_KINDS)):
        low = " ".join(t or "" for t in texts).lower()
        for kind, pattern in kinds:
            if re.search(pattern, low):
                return kind
    return "other"


def piece_table(world):
    head, rec = walls.read_pieces(os.path.join(world, "side_pieces.bin"))
    n = len(rec)
    x, y, frame, storey = np.zeros(n), np.zeros(n), np.zeros(n, int), np.zeros(n, int)
    for tx, ty, first, count, f, s in head["tiles"]:
        x[first:first + count], y[first:first + count] = tx * head["tile"], ty * head["tile"]
        frame[first:first + count], storey[first:first + count] = f, s
    x += rec["x"] / 65535.0 * head["tile"]
    y += rec["y"] / 65535.0 * head["tile"]
    kit = np.array([str(m).startswith("kit:") and not any(r in str(m) for r in walls.RING_MESHES) for m in head["meshes"]])[rec["mesh"]]
    return head, rec, x / CELL, y / CELL, frame, storey, kit


class Land:
    def __init__(self, world):
        with open(os.path.join(world, "world.json"), encoding="utf-8") as handle:
            self.box = json.load(handle)["box"]
        self.fine = land_samples.load_fine(world)

    def at(self, east, north):
        return land_samples.sample(self.fine, self.box, east, north)

    def span(self, points):
        v = [self.at(a, b) for a, b in points]
        return (max(v) - min(v), min(v), max(v)) if v else (0.0, 0.0, 0.0)


def model_support(house, rect, size, floor, sample):
    """Signed soil height relative to the floor, on the fitted envelope.
    The face centre is a reference point, not a measured mesh door socket.
    A roof overhang can extend past a wall, so these are inspection leads.
    """
    side = (house.get("front") or {}).get("dir")
    if side not in COMPASS or not size or floor is None:
        return {"unknown": "missing front, model bounds or floor"}
    x, y, w, h = rect[:4]
    (cx, cy), (hx, hy) = house_footprint.footprint([(x, y, x + w, y + h)], size, (side,))
    a, b = hx / CELL, hy / CELL
    points = rect_line((cx - a, cy - b, 2 * a, 2 * b), step=0.25 / CELL)
    dx, dy = {"west": (-a, 0), "east": (a, 0), "north": (0, b), "south": (0, -b)}[side]
    points.append((cx + dx, cy + dy))
    offsets = np.asarray(sample(*np.asarray(points).T)) - floor
    return {"front": side, "to": house["front"].get("to"),
            "span": [round(2 * hx, 3), round(2 * hy, 3)],
            "low": round(float(offsets.min()), 3), "high": round(float(offsets.max()), 3),
            "front_centre": round(float(offsets[-1]), 3)}


def rect_line(rect, step=0.125):
    w, s, dw, dh = rect[:4]
    n = max(2, int(max(dw, dh) / step))
    out = []
    for i in range(n + 1):
        t = i / n
        out += [(w + dw * t, s), (w + dw * t, s + dh), (w, s + dh * t), (w + dw, s + dh * t)]
    return out


def off_line(rect, x, y):
    """Units from (x, y), in cells, to the outline of the rectangle."""
    w, s, dw, dh = rect[:4]
    ox, oy = max(w - x, x - w - dw, 0.0), max(s - y, y - s - dh, 0.0)
    return (math.hypot(ox, oy) if ox or oy else min(x - w, w + dw - x, y - s, s + dh - y)) * CELL


def rect_gap(a, b):
    """Cells between two rectangles (0 where they touch or overlap)."""
    dx = max(a[0] - (b[0] + b[2]), b[0] - (a[0] + a[2]), 0.0)
    dy = max(a[1] - (b[1] + b[3]), b[1] - (a[1] + a[3]), 0.0)
    return math.hypot(dx, dy)


def seat_box(rect, side, row):
    """(door point, 25 points of the footprint) of a stood front (bake/building_fronts.py: its front on the side line, or `inside` its room)."""
    nx, ny = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}[side]
    cx, cy = rect[0] + rect[2] / 2, rect[1] + rect[3] / 2
    mx, my = cx + nx * rect[2] / 2 + abs(ny) * row.get("along", 0.0) / CELL, cy + ny * rect[3] / 2 + abs(nx) * row.get("along", 0.0) / CELL
    width, depth = row.get("width", 8.0) / CELL, row.get("depth", 8.0) / CELL
    near = -row.get("back", 0.25) / CELL - depth if row.get("inside") else 0.0
    points = []
    for i in range(5):
        for j in range(5):
            u, v = (i / 4 - 0.5) * width, near + j / 4 * depth
            points.append((mx + nx * v + abs(ny) * u, my + ny * v + abs(nx) * u))
    door = (mx + nx * (near if not row.get("inside") else near + depth), my + ny * (near if not row.get("inside") else near + depth))
    return door, points


def run(world, map_path, found_path):
    rooms = {m.id: m for m in mapxml.rooms_of(map_path)}
    terrain = {i: m.terrain for i, m in rooms.items()}
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    found = found_layer.load(found_path)
    with open(os.path.join(world, "heights.json"), encoding="utf-8") as handle:
        floors = {k: v["floor"] for k, v in json.load(handle)["rooms"].items()}
    with open(os.path.join(world, "surface.json"), encoding="utf-8") as handle:
        sockets = json.load(handle).get("sockets") or {}
    gem_rooms = {r for row in sockets.get("list") or () for r in (row.get("rooms") or {})}
    gem_spaces = {row.get("space") for row in sockets.get("list") or () if row.get("space")}
    places, of = walls.places_of(table, found, terrain, {i: m.area for i, m in rooms.items()}, {i: (m.x, m.y) for i, m in rooms.items()})
    head, rec, px, py, pframe, pstorey, pkit = piece_table(world)
    land = Land(world)
    cuts = land_samples.load_cuts(world)
    singles = {h["rooms"][0]: h for h in table["houses"] if len(h["rooms"]) == 1}

    def drawn_land(x, y):
        return land_samples.sample_drawn_many(land.fine, cuts, land.box, x, y)

    brows = walls.run(world, map_path, found_path, buildings=True)
    verdicts = collections.defaultdict(collections.Counter)
    for r in brows:
        verdicts[r["room"]][r["verdict"] + "/" + r["cause"]] += 1

    def towny(rid):
        return terrain.get(rid) == "CITY" or bool(places.get(of.get(rid), {}).get("town"))

    # ---- in place
    frames = table.get("frames") or {}
    alone = {pid for pid, place in places.items() if pid not in frames and place["kind"] == "house"}
    inplace = {rid for pid in alone for rid in places[pid]["rooms"]}
    framed = {r for f in frames.values() for r in f["rooms"]}
    # A room whose own words say it is a building (names_itself()), on the land, with no model yet; not the doorstep of an INDOORS building (the field
    # "Abandoned Cottage" 104542 before its cottage: its words see the house from outside).
    doorstep = {rid for rid, m in rooms.items() for e in m.exits if e.dir in COMPASS for u in e.to if u in inplace}
    spoken = {rid for rid, m in rooms.items() if rid not in inplace and rid not in framed and rid not in doorstep and names_itself(m.name, m.desc)}
    tree = re.compile(KIND["tree home"])
    for rid in sorted(spoken | inplace, key=int):
        if tree.search((rooms[rid].name or "").lower()):
            for e in rooms[rid].exits:
                for u in e.to:
                    if e.dir in ("up", "down") and u in rooms and u not in inplace and u not in framed and (
                            TREE_STOREY.search((rooms[u].name or "").lower()) or tree.search(" ".join((rooms[u].desc or "").lower().split()))):
                        spoken.add(u)
    inplace |= spoken
    seen, groups = set(), []
    for rid in sorted(inplace, key=int):
        if rid in seen:
            continue
        stack, members = [rid], []
        seen.add(rid)
        while stack:
            cur = stack.pop()
            members.append(cur)
            for e in rooms[cur].exits:
                for u in e.to:
                    if u in inplace and u not in seen:
                        seen.add(u)
                        stack.append(u)
        groups.append(sorted(members, key=int))
    edge_room = collections.defaultdict(set)
    for i, key in enumerate(head["edges"]):
        for half in key.split("|"):
            if half:
                edge_room[half.split(":")[0]].add(i)
    out = []
    left = collections.Counter()
    for members in groups:
        neighbours = {u for m in members for e in rooms[m].exits for u in e.to if u not in members and u in rooms}
        town = any(towny(u) for u in neighbours)
        names = [rooms[m].name for m in members]
        row = {"kind": kind_of(names, [rooms[m].desc for m in members]), "rooms": members, "name": names[0], "town": town, "where": "whole cell",
               "at": [rooms[members[0]].x, rooms[members[0]].y], "faults": set(), "worst": {}}
        kit_any, model = False, any(m in table["models"] for m in members)
        for m in members:
            rect = (table["world"].get(m) or [rooms[m].x - 0.5, rooms[m].y - 0.5, 1.0, 1.0])[:4]
            if rect[2] < 1.0 or rect[3] < 1.0:
                row["where"] = "in its room"
            own = np.isin(rec["edge"], list(edge_room.get(m, ()))) & pkit & (pframe == 0)
            if own.any() and max(off_line(rect, a, b) for a, b in zip(px[own], py[own])) > OFF_LINE:
                row["faults"].add("off line")
            sel = own.copy()
            sel &= (px >= rect[0] - 0.3) & (px <= rect[0] + rect[2] + 0.3) & (py >= rect[1] - 0.3) & (py <= rect[1] + rect[3] + 0.3)
            floor = floors.get(m)
            if sel.any():
                kit_any = True
                spots = {}      # the lowest piece of each spot along the wall: a wall's courses stack, only the lowest stands on the land
                for a, b, h in zip(px[sel], py[sel], rec["z"][sel] / 100.0):
                    key = (round(a * CELL / 0.5), round(b * CELL / 0.5))
                    if key not in spots or h < spots[key][2]:
                        spots[key] = (a, b, float(h))
                z = np.array([v[2] for v in spots.values()])
                if z.max() - z.min() > FOOT:
                    row["faults"].add("wall foot")
                row["worst"]["foot"] = round(max(row["worst"].get("foot", 0.0), float(z.max() - z.min())), 2)
                ground = np.array([land.at(v[0], v[1]) for v in spots.values()])
                if (z - ground).max() > HOVER:
                    row["faults"].add("hover")
                if floor is not None and (floor - z).max() > SUNK:
                    row["faults"].add("sunk")
            spread = land.span(rect_line(rect))[0]
            row["worst"]["land"] = round(max(row["worst"].get("land", 0.0), spread), 2)
            if spread > SLOPE:
                row["faults"].add("slope")
            v = verdicts.get(m) or {}
            if any(k.startswith("wall_gap") or k == "no_wall/open sky, names a building" for k in v):
                row["faults"].add("gap")
            for e in rooms[m].exits:
                if e.dir in COMPASS:
                    for u in e.to:
                        if u in members or u in of and of[u] not in alone:
                            continue
                        other = (table["world"].get(u) or [rooms[u].x - 0.5, rooms[u].y - 0.5, 1.0, 1.0])[:4] if u in rooms else None
                        if other and rect_gap(rect, other) > APART:
                            row["faults"].add("apart")
                            row["worst"]["apart"] = round(max(row["worst"].get("apart", 0.0), rect_gap(rect, other)), 2)
                        if u in floors and floor is not None and abs(floors[u] - floor) > STEP:
                            row["faults"].add("door step")
                            row["worst"]["door"] = round(max(row["worst"].get("door", 0.0), abs(floors[u] - floor)), 2)
        door_floors = [floors[u] for m in members for e in rooms[m].exits if e.dir in COMPASS for u in e.to if u not in members and u in floors and terrain.get(u) not in WET]
        ground_floor = min(members, key=lambda m: floors.get(m, 1e9))
        if door_floors and ground_floor in floors:
            rect = (table["world"].get(ground_floor) or [rooms[ground_floor].x - 0.5, rooms[ground_floor].y - 0.5, 1.0, 1.0])[:4]
            level = sorted(door_floors)[len(door_floors) // 2]
            pad = [rect[0] + rect[2] * (0.1 + 0.8 * i / 6) for i in range(7)], [rect[1] + rect[3] * (0.1 + 0.8 * j / 6) for j in range(7)]
            heights = [land.at(a, b) for a in pad[0] for b in pad[1]]
            row["worst"]["pad_move"] = round(max(abs(h - level) for h in heights), 2)
        row["drawn"] = "gem" if set(members) & gem_rooms else "model" if model else "kit walls" if kit_any else "other or none"
        if row["drawn"] == "model" and len(members) == 1:
            rid = members[0]
            house = singles.get(rid)
            if house and house["model"] == table["models"].get(rid):
                plot = table["world"].get(rid) or [rooms[rid].x - .5, rooms[rid].y - .5, 1, 1]
                row["model_support"] = model_support(house, plot, building_size.model_size(house["model"]),
                                                     floors.get(rid), drawn_land)
            else:
                row["model_support"] = {"unknown": "no matching single-house record"}
        if set(members) <= spoken and row["drawn"] not in ("kit walls", "model"):       # a dwelling drawn as its model where it stands stays a building
            left["no indoors terrain, words name a building, no kit wall"] += 1
            continue
        if not (set(members) & gem_rooms or model) and all(NOT_BUILDING.search((n or "").lower()) and not HOME_NAME.search((n or "").lower()) for n in names):
            left["no building by name"] += 1
            continue
        out.append(row)

    # ---- baked frames that are a building (the edge table's own ways in; found.json lacks some frames)
    spaces = (found.get("bake") or {}).get("spaces") or {}
    named = found.get("spaces") or {}
    with open(os.path.join(world, "mouth_seats.json"), encoding="utf-8") as handle:
        seats = json.load(handle).get("buildings") or {}
    frame_of = {r: fid for fid, f in (table.get("frames") or {}).items() for r in f["rooms"]}
    ways = collections.defaultdict(list)
    for e in table["edges"]:
        ra, rb = e.get("a"), e.get("b")
        fa, fb = frame_of.get(ra), frame_of.get(rb)
        if fa == fb or not ra or not rb:
            continue
        por = e.get("portal") or {}
        for sid, outer, way in ((fb, ra, e.get("dir_a")), (fa, rb, e.get("dir_b"))):
            if sid and frame_of.get(outer) != sid and way:
                info = (por.get("by_space") or {}).get(sid) or por
                ways[sid].append({"room": outer, "dir": way, "piece": info.get("piece") or por.get("piece") or "", "front": por.get("by") == "front",
                                  "parent": frame_of.get(outer, "")})
    for sid, frame in (table.get("frames") or {}).items():
        members = [r for r in frame["rooms"] if r in rooms]
        if not members or sum(terrain[r] == "INDOORS" for r in members) * 2 < len(members):
            continue
        sp = spaces.get(sid) or {}
        info = named.get(sid) or {}
        family = sp.get("family") or info.get("family") or ""
        if frame["kind"] == "hidden":
            left["hidden space"] += 1
            continue
        town = bool(places.get(sid, {}).get("town"))
        land_ways = [w for w in ways[sid] if not w["parent"]]
        if not land_ways:
            left["reached only from inside another place"] += 1
            continue
        compass = [w for w in land_ways if w["dir"] in COMPASS]
        pick = sorted(compass or land_ways, key=lambda w: (not w["front"], w["piece"] not in FRONT_PIECES))[0]
        pieces = {w["piece"] for w in land_ways}
        if family == "cave" or not compass or pick["piece"] in NO_FRONT_PIECES:
            left["entered by a stair, shaft, cave or path head"] += 1
            continue
        if pick["piece"] in ("village", "town"):
            left["drawn as a village or town icon"] += 1
            continue
        front, way = pick["room"], pick["dir"]
        town = town or (front in rooms and towny(front))
        title = info.get("name") or rooms[members[0]].name
        if NOT_BUILDING.search(title.lower()) and not re.search("|".join(KIND[k] for k in ("house", "hut", "temple", "tower")), title.lower()):
            left["no building by name"] += 1
            continue
        seat = seats.get("%s:%s" % (front, way))
        drawn = "gem" if sid in gem_spaces else "stood model" if (seat or {}).get("laid") else ("icon " + pick["piece"]) if pick["piece"] in FRONT_PIECES else "door only (" + (pick["piece"] or "none") + ")"
        row = {"kind": kind_of([title] + [rooms[m].name for m in members], [rooms[m].desc for m in members]), "rooms": members, "name": title, "town": town,
               "where": "miniature" if frame["kind"] == "miniature" else "instance", "space": sid, "front": front, "icon": pick["piece"], "pieces": sorted(pieces),
               "at": [rooms[front].x, rooms[front].y], "faults": set(), "worst": {}, "drawn": drawn}
        if drawn != "gem" and not (seat or {}).get("laid"):
            row["faults"].add("no seat")
        if front in floors and seat and seat.get("laid"):
            rect = (table["world"].get(front) or [rooms[front].x - 0.5, rooms[front].y - 0.5, 1.0, 1.0])[:4]
            door, square = seat_box(rect, way, seat)
            spread = land.span(square)[0]
            row["worst"]["land"] = round(spread, 2)
            if spread > SLOPE:
                row["faults"].add("slope")
            step = abs(floors[front] - land.at(*door))
            row["worst"]["door"] = round(step, 2)
            if step > STEP:
                row["faults"].add("door step")
        out.append(row)
    for name, n in sorted(left.items()):
        print("left out: %s: %d" % (name, n))
    return out


def table_lines(rows):
    lines = []
    open_rows = [r for r in rows if not r["town"]]
    lines.append("buildings %d: open world %d, by a town %d" % (len(rows), len(open_rows), len(rows) - len(open_rows)))
    lines.append("rooms in the open world's buildings: %d" % sum(len(r["rooms"]) for r in open_rows))
    for where in sorted({r["where"] for r in open_rows}):
        sel = [r for r in open_rows if r["where"] == where]
        lines.append("\n[%s] %d buildings, %d rooms; one room %d, two or three %d, four or more %d" % (
            where, len(sel), sum(len(r["rooms"]) for r in sel), sum(len(r["rooms"]) == 1 for r in sel),
            sum(2 <= len(r["rooms"]) <= 3 for r in sel), sum(len(r["rooms"]) >= 4 for r in sel)))
        lines.append("  kind: " + ", ".join("%s %d" % kv for kv in collections.Counter(r["kind"] for r in sel).most_common()))
        lines.append("  drawn: " + ", ".join("%s %d" % kv for kv in collections.Counter(r["drawn"] for r in sel).most_common()))
        lines.append("  faults: " + ", ".join("%s %d" % kv for kv in collections.Counter(f for r in sel for f in r["faults"]).most_common()))
        lines.append("  with any fault: %d" % sum(bool(r["faults"]) for r in sel))
        moved = [r["worst"]["pad_move"] for r in sel if "pad_move" in r["worst"]]
        if moved:
            lines.append("  a level pad of 0.8 of the room at the door's floor: %d measured; land moved at most %.1f: %d; up to FILL_MOST (%.1f): %d; more: %d" % (
                len(moved), STEP, sum(v <= STEP for v in moved), FILL_MOST, sum(STEP < v <= FILL_MOST for v in moved), sum(v > FILL_MOST for v in moved)))
    lines.append("\nkind x where (open world)")
    wheres = sorted({r["where"] for r in open_rows})
    lines.append("%-14s %s  total" % ("", " ".join("%10s" % w for w in wheres)))
    for kind in [k for k, _ in KINDS] + ["other"]:
        c = collections.Counter(r["where"] for r in open_rows if r["kind"] == kind)
        lines.append("%-14s %s  %5d" % (kind, " ".join("%10d" % c[w] for w in wheres), sum(c.values())))
    return lines


def extras(rows, world, map_path, found_path):
    """The plan's other numbers (section 1.3 to 1.6 of plan.md), each on one line."""
    rooms = {m.id: m for m in mapxml.rooms_of(map_path)}
    hidden = mapxml.hidden_ways(rooms.values())
    with open(os.path.join(world, "heights.json"), encoding="utf-8") as handle:
        floors = {k: v["floor"] for k, v in json.load(handle)["rooms"].items()}
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    spaces = found_layer.load(found_path)["bake"]["spaces"]
    with open(os.path.join(world, "sites.json"), encoding="utf-8") as handle:
        sites = json.load(handle)["sites"]
    with open(os.path.join(world, "mouth_seats.json"), encoding="utf-8") as handle:
        seats = json.load(handle)["buildings"]
    with open(os.path.join(world, "surface.json"), encoding="utf-8") as handle:
        sockets = json.load(handle)["sockets"]["list"]
    in_space = {r for sp in spaces.values() for r in sp.get("rooms") or ()}
    open_rows = [r for r in rows if not r["town"]]
    grid = [r for r in open_rows if r["where"] in ("whole cell", "in its room")]
    lines = ["", "grid buildings (whole cell + in its room): %d" % len(grid)]
    for where in ("whole cell", "in its room"):
        sel = [r for r in grid if r["where"] == where]
        lines.append("%s: %d; with a room in a found space %d; with rooms stacked by up/down %d" % (where, len(sel), sum(any(i in in_space for i in r["rooms"]) for r in sel),
                     sum(any(e.dir in ("up", "down") and u in r["rooms"] for i in r["rooms"] for e in rooms[i].exits for u in e.to) for r in sel)))
        spread = []
        for r in sel:
            fl = [floors[u] for i in r["rooms"] for e in rooms[i].exits if e.dir in COMPASS for u in e.to
                  if u not in r["rooms"] and u in floors and u in rooms and rooms[u].terrain not in WET]
            if len(fl) > 1:
                spread.append(max(fl) - min(fl))
        lines.append("  two or more dry ways in: %d; their doorsteps differ by over 1 unit: %d, over 3: %d" % (len(spread), sum(v > 1 for v in spread), sum(v > 3 for v in spread)))
    ways = collections.Counter()
    for r in grid:
        w = [(i, e.dir) in hidden for i in r["rooms"] for e in rooms[i].exits if e.dir in COMPASS for u in e.to if u not in r["rooms"] and u in rooms]
        ways["no compass way" if not w else "every way in hidden" if all(w) else "some hidden" if any(w) else "none hidden"] += 1
    lines.append("grid buildings' ways in: " + ", ".join("%s %d" % kv for kv in ways.most_common()))
    scales = sorted(table["world"][i][5] for r in grid if r["where"] == "in its room" for i in r["rooms"] if i in table["world"])
    lines.append("in its room: drawn at scale min %.2f, median %.2f, max %.2f; under 0.25: %d of %d rooms" % (scales[0], scales[len(scales) // 2], scales[-1], sum(v < 0.25 for v in scales), len(scales)))
    widths = sorted(v["width"] for v in seats.values() if v.get("laid") and v["piece"] in ("house", "hut", "tower", "dark_tower", "chapel"))
    lines.append("stood building fronts: %d, width median %.2f, max %.2f units of a 16-unit room" % (len(widths), widths[len(widths) // 2], widths[-1]))
    seat_state = collections.Counter("laid beyond the side" if v.get("laid") and not v.get("inside") else "laid inside the room" if v.get("laid") else "unlaid" for v in seats.values())
    lines.append("building seat rows (all, towns too): %d: " % len(seats) + ", ".join("%s %d" % kv for kv in seat_state.most_common()))
    by_way = {}
    for rows_of in sites.values():
        for x in rows_of:
            for e in x.get("entrances") or ():
                for part in str(e.get("way", "")).split("|"):
                    by_way.setdefault(part.split(":")[0], x)
    culture, state, hit = collections.Counter(), collections.Counter(), 0
    for r in open_rows:
        x = sites[r["space"]][0] if r.get("space") in sites else next((by_way[i] for i in r["rooms"] if i in by_way), None)
        if x:
            hit += 1
            culture[x.get("culture") or "(none)"] += 1
            state[x.get("state") or "(none)"] += 1
    lines.append("read sites: %d of %d open-world buildings; culture %s; state %s" % (hit, len(open_rows), dict(culture.most_common()), dict(state.most_common())))
    for g in sockets:
        if g.get("socket", "land") != "floor" and g.get("level_source") in ("solve", "hand", "sill"):
            door = [floors[str(w[0])] for w in g.get("ways_in") or () if str(w[0]) in floors]
            if door:
                lines.append("gem %s: bed %.2f (%s); doorsteps %s" % (g["id"], g["level"], g["level_source"], ", ".join("%.2f" % v for v in door)))
    return lines


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--map", default="")
    ap.add_argument("--found", default=found_layer.PATH)
    ap.add_argument("--json", default="")
    ap.add_argument("--near", default="")
    args = ap.parse_args()
    rows = run(args.world, args.map or mapxml.default_map(), args.found)
    print("\n".join(table_lines(rows)))
    print("\n".join(extras(rows, args.world, args.map or mapxml.default_map(), args.found)))
    if args.near:
        want = set(args.near.split(","))
        for r in rows:
            if want & set(r["rooms"]) or r.get("front") in want:
                print(r["where"], r["kind"], r["name"], r["rooms"][:8], r["drawn"], sorted(r["faults"]), r["worst"], r.get("model_support", ""))
    if args.json:
        with open(args.json, "w", encoding="utf-8") as handle:
            json.dump([dict(r, faults=sorted(r["faults"])) for r in rows], handle, indent=0)
    return 0


if __name__ == "__main__":
    sys.exit(main())
