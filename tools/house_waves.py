#!/usr/bin/env python3
"""FEAT.271: the rollout's dry run. Every free-standing building of the census gets, by rule, its separate place, its model type and its seat, or a
reason why not. Reads the baked world; changes no room, exit or reading.

    python3 tools/house_waves.py [--world=DIR] [--data=tools/place_by_hand/house_waves.json] [--table=docs/tasks/houses/wave-dry-run.md]

The rule, for one building (a census row: its rooms joined by their exits):
  place   an instance; a miniature only where two or three of its rooms share one cell of the map (the 10-21 rule); more than three on one cell is refused.
          A space that already holds exactly these rooms keeps its id; one holding more than the building, one a hand line holds, or a room a map edit placed by hand, is refused.
  front   the main way in (house_spaces.main_way_of()): dry, by a compass exit, from a road, then a path, then the lowest floor.
  type    by words, people and state (type_of()). Towers and temples keep their own path; hobbit holes and nameless rooms are refused.
  seat    a level pad at the front room's floor, never a node of the solve. Tried in this order, the first within FILL_MOST: where the model stands by
          default; slid along the side (flatter ground in the room); smaller, down to the least of its kind with its door still a door;
          last, a cut bank: nothing filled over the limit, higher land cut back at most BANK_MOST. Never inside the doorstep room (ADR 0163).
Waves: 0 the pilot, 1 whole-cell buildings, 2 in-its-room ones, 3 instances with no model yet. tools/house_spaces.py reads the rows of the waves it is told."""
from __future__ import annotations

import argparse
import importlib.util
import json
import os
import re
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]

import gem_spec  # noqa: E402
import house_models  # noqa: E402
import house_spaces  # noqa: E402
from bake.shared.paths import ROOT
from bake.shared.keys import room_key
from bake.side_pieces import town_houses
from bake.shared import found_layer  # noqa: E402
from bake.inputs import folk  # noqa: E402
from bake.room_rules.side_records import door_models  # noqa: E402

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
FILL_MOST = 3.1                 # bake/planes/building_fronts.py: the most a footprint's land is filled
PAD = 2.0                       # building_fronts SIDE_PAD, BACK_PAD: the land laid reaches this far round the model
SLIDES = (0.0, -1.0, 1.0, -2.0, 2.0, -3.0, 3.0, -4.0, 4.0)      # units along the side
SMALLER = (0.875, 0.75)         # building_fronts SHRINK, down to the least a kind keeps
BANK_MOST = 4.5                 # units: the most a cut bank or retaining footing stands behind a pad, about a storey; a deeper one is a cliff of the house's own
DOOR_MIN = gem_spec.OPENING_MIN["door"]
NORMAL = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
PILOT = house_spaces.PILOT
DATA = os.path.join(HERE, "place_by_hand", "house_waves.json")
TABLE = os.path.join(ROOT, "docs", "tasks", "houses", "wave-dry-run.md")
SHIRE = os.path.join(HERE, "place_by_hand", "house_shire.json")     # the Shire wave's rows: each building's model, one field to swap
SHIRE_TABLE = os.path.join(ROOT, "docs", "tasks", "houses", "shire-wave-dry-run.md")
SHIRE_AREA = "the Shire"
# Left out of the Shire wave after its trial bake: their doorsteps' floors moved (0.01 to 0.03) with no other cause in reach, and the wave must move none.
SHIRE_HOLD = {"2227": "its trial moved the doorstep's floor by 0.01 (limit 0.01)", "2247": "its trial moved the doorstep's floor by 0.03 (limit 0.01)",
              "2248": "shares 2247's doorstep, whose floor its trial moved by 0.03 (limit 0.01)",
              "2371": "its trial moved 48 floors round Tookbank by up to 0.30 (limit 0.01)", "2372": "its trial moved Waymeet's floor by 0.02 (limit 0.01)"}
VARIANTS = {"house": ("Small_Cabin", "Cosy_Hut"), "cottage": ("Cosy_Hut", "Small_Cabin")}   # DoorLook.house_look()'s Mannish fallback (the entrance review, agreed 2026-12-02: never the Tudor cottage); a known second chooser (facts.json wayin.look), folded into the one chooser by FIX.797 step 3
# An elven place's house (ADR 0126: no Mannish house in an elven place; FIX.734): a cottage by its words, else either elven house by the room's
# hash, as VARIANTS picks a Mannish one (a stable look per place).
ELVEN_VARIANTS = {"house": ("Elven_Cottage", "Elven_House"), "cottage": ("Elven_Cottage",)}
HOBBIT = re.compile(r"\b(hobbit|smial|hole)\b")
TENT = re.compile(r"\b(tent|hide|yurt)\b")
SHED = re.compile(r"\b(shed|outhouse|stable|stables|byre|coop|sty|pigsty|pen)\b")
HUT = re.compile(r"\b(hut|cabin|shack|hovel|shanty|lodge)\b")
COTTAGE = re.compile(r"\b(cottage|cosy|cozy)\b")
FARM = re.compile(r"\b(farm|farmhouse|granary)\b")
RUINED = {"ruined", "razed"}
RUIN_WORDS = re.compile(r"\b(ruin|ruins|ruined|crumbling|decaying|deteriorating|dilapitated|dilapidated|remnants|broken-down|rotten|blackened)\b")
# For a building that cannot become a separate place without moving something: a member of a larger place, a room a map edit placed, a legend home.
TOWERS = {"plain": "res://assets/props/meshy-ks2/Tower_Small_Mannish.glb", "numenorean": "res://assets/props/meshy-ks2/Tower_Small_Numenorean.glb",
          "ruined": "res://assets/props/meshy-mapedit-models/Numenorean_Tower_Ruined_Shell.glb"}
EXCEPTIONS = ("no name on the map",)     # why a building has no model here: tools/place_by_hand/house_exceptions.json names the rest
EXCEPTION_FILE = os.path.join(HERE, "place_by_hand", "house_exceptions.json")     # {room: why}: a building there keeps its look, whatever the rule finds
# Every building of the open land stands as a model on a level pad at its main way's floor, its inside an instance (the user, 2026-11-25: "if a house sits
# on a socket, the walls should not drift around and down the hill"). Besides the measured house types (tools/house_models.py) a building may stand as:
TOWER = "tower"                 # the bake's tower front: its model picked by its people and state (bake/planes/building_fronts.py TOWER_LOOK, model_pool), building_fronts.SIZES
# an installed piece with no cut leaf, its way in an opening of its own (a trunk's hollow, a temple's doorless entrance): {type: (piece key, longest side in
# units, None for the piece's own size)}. The temple is the stand-in until building:temple-elven exists (docs/model-requests.md; the user, 2026-11-25).
PIECE_TYPES = {"Temple_Ancient_Stone": ("mapedits_temple_ancient_stone", house_spaces.SHARE["temple"] * CELL),
               "Tree_Trunk_Giant_Chamber": ("mapedits_b_tree_trunk_giant_chamber", None), "Single_Tree_Hollow_Old": ("single_tree_hollow_old", None),
               "Fallen_Trunk_C": ("lcplants_fallen_trunk_c", None), "Trunk_Bee_Hollow": ("instance_bee_hollow_trunk", None)}
OPENING = 1.4                   # metres: the way in of a piece with no leaf (the giant trunk's rounded opening), for the door check of a smaller seat
KIND_LONG = {"crypt": house_spaces.SHARE["hut"] * CELL}     # A Burial Crypt: the chapel at a hut's share (the user, 2026-11-25)
CHAPELS = {"Temple_Ancient_Stone", "Dark_Chapel"}
# The dwellings that are no house (the census's kinds `tree home`, `hive`; FEAT.271 step 1 (i)): drawn where they stand as an installed piece of
# data/props/imported_pieces.json, picked by the words of their names: a tree's outside is its tree, a hive's its hollow trunk.
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
DWELLING_PIECES = (
    ("hive", None, "instance_bee_hollow_trunk"),                                            # a hollow broken trunk with a wild bee colony
    ("tree home", re.compile(r"\bfallen\b"), "lcplants_fallen_trunk_c"),                  # a hollow log with a root ring
    ("tree home", re.compile(r"\b(dead|decaying|rotten|rotting|rotted)\b"), "single_tree_hollow_old"),   # a huge dead split trunk, hollow at its foot
    ("tree home", None, "mapedits_b_tree_trunk_giant_chamber"),                              # a huge living trunk with a rounded opening
)
# Hobbit country (the user, 2026-11-23: "multi storey cottages in use - this is likely wrong"): low hobbit buildings. A house, shop or inn there is one of these
# unless its words call for something else; a barn, shed, mill, ruin or tree house keeps its own type. HOBBIT_TALL may stand there only with a row in HOBBIT_TALL_KEPT.
HOBBIT_PUBLIC = re.compile(r"\b(shop|store|emporium|market|tavern|taproom|inn|office|post|mayor|bakery|mathom|dragon)\b")
HOBBIT_HOMES = ("Hobbit_Thatched_Cottage", "Hobbit_Low_Thatch")
HOBBIT_TALL = {"Timbered_House", "Village_Timber", "Tudor_Cottage"}
HOBBIT_TALL_KEPT = {}                   # {first room: the room's words that call for a tall house}: none today


def model_path(name):
    """The res:// file of a type: a measured house type's, or an installed piece's (PIECE_TYPES)."""
    if name in PIECE_TYPES:
        return piece_path(PIECE_TYPES[name][0])
    return "res://assets/props/meshy-houses/%s.glb" % name


def pieces():
    with open(PIECES, encoding="utf-8") as handle:
        return json.load(handle)["pieces"]


def piece_path(key):
    """The res:// file of an installed piece (imported_pieces.json `pieces`), "" where it is not installed."""
    path = str((pieces().get(key) or {}).get("path", ""))
    return path if path.startswith("res://") and os.path.exists(os.path.join(ROOT, path.removeprefix("res://"))) else ""


def dwelling_piece(row, _culture=""):
    """The piece key of a dwelling that is no house (DWELLING_PIECES), "" for a house or a tent (a tent is a house type, type_of())."""
    words = " ".join(row["names"]).lower()
    return next((key for kind, pattern, key in DWELLING_PIECES if row["kind"] == kind and (pattern is None or pattern.search(words))), "")


def type_of(row, culture, state, shire=False):
    """(type, "") or ("", the reason it has none) of a census row, by the words of its rooms' names, its people and its state. `shire`: the Shire's
    wave, whose walls go now: a hobbit's home or a guard post takes an installed stand-in until the hobbit family exists (house_shire.json's row)."""
    words = " ".join(row["names"]).lower()
    if not "".join(row["names"]).strip():
        return "", "no name on the map: nothing says it is a building"
    if shire and HOBBIT.search(words):
        many = len(row["rooms"])
        return ("Hobbit_Overgrown" if state in RUINED else "Hobbit_Great" if many >= 4 else "Hobbit_Two_Wing" if many >= 2 else "Hobbit_Hole"), ""
    if row["kind"] == "tower":
        return TOWER, ""
    if row["kind"] == "temple":
        return "Temple_Ancient_Stone", ""           # a temple, whole or ruined (the user, 2026-11-25: models, not exceptions)
    if row["kind"] == "crypt":
        return "Dark_Chapel", ""                    # a small built crypt: the dark chapel at a hut's share (KIND_LONG)
    if row["kind"] == "dugout":
        return "Hobbit_Overgrown", ""               # a room dug half into the earth under its growth: an overgrown earthen hole
    piece = dwelling_piece(row, culture)
    if piece:
        return next(name for name, (key, _long) in PIECE_TYPES.items() if key == piece), ""
    if state in RUINED:
        return ("Ruined_Stone_Cottage" if shire else "House_Ruined"), ""        # a two-storey shell is no hobbit's ruin
    if RUIN_WORDS.search(words):
        return ("Ruined_Cabin" if HUT.search(words) or "shed" in words else "Ruined_Stone_Cottage"), ""
    if culture in ("dunland", "dunlending"):
        return "Dunland_Round", ""
    if culture == "elven" and not (SHED.search(words) or re.search(r"\b(barn|mill|boat)", words) or TENT.search(words) or row["kind"] == "tent"):
        pick = ELVEN_VARIANTS["cottage" if COTTAGE.search(words) else "house"]
        return pick[zlib.crc32(row["rooms"][0].encode()) % len(pick)], ""
    for pattern, name in ((re.compile(r"\bbarn\b"), "Barn"), (SHED, "Small_Shed"), (re.compile(r"\bmill\b"), "Old_Mill"), (re.compile(r"\bboat"), "Boat_House"),
                          (TENT, "Large_Tent"), (HUT, "Small_Cabin"), (FARM, "Farmhouse")):
        if pattern.search(words) or pattern is TENT and row["kind"] == "tent":     # a tent by its words, or by its kind (a barracks "in this long flat tent")
            return name, ""
    if shire:
        return ("Hobbit_Stone_Cottage" if HOBBIT_PUBLIC.search(words) else HOBBIT_HOMES[zlib.crc32(row["rooms"][0].encode()) % len(HOBBIT_HOMES)]), ""
    pick = VARIANTS["cottage" if COTTAGE.search(words) else "house"]
    return pick[zlib.crc32(row["rooms"][0].encode()) % len(pick)], ""


def in_place_model(row, culture, state, hobbit, chosen=""):
    """The res:// model the census reads a building drawn where it stands as, "" for none (a temple, a room with no name); its truth only says whether the
    building stands in place or is refused. It draws nothing: the rooms take `house_in_place` (house_spaces.in_place_flag()) and the game's one chooser picks
    the model (DoorLook.building_model(), FIX.797 step 3b); this second chooser goes with step 3d. `chosen`: the type a data row picked for it."""
    words = " ".join(row["names"]).lower()
    if chosen and not chosen.startswith("res://") and chosen in house_models.MODELS and row["kind"] != "temple":
        return model_path(chosen)
    if row["kind"] == "tower" and "".join(row["names"]).strip():
        if state in RUINED or RUIN_WORDS.search(words):
            return TOWERS["ruined"]
        return TOWERS["numenorean" if culture in ("dunadan", "numenorean", "arnor") else "plain"]
    name, _why = type_of(row, culture, state, hobbit)
    return model_path(name) if name else ""


OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}


def standing(model, way, members, rooms):
    inside = set(members)
    ways = [(m, d, sorted(set(t) - inside, key=lambda other: (len(other), other))[0]) for m in members for d, t, _f in rooms[m]["exits"]
            if d in OPPOSITE and set(t) - inside]
    ways.sort(key=lambda found: (len(found[0]), found[0], door_models.model_doors.SIDES.index(found[1])))
    front = next(({"room": m, "dir": d, "to": to, "door": False} for m, d, to in ways if way and to == way[0] and d == OPPOSITE[way[1]]), {})
    return door_models.fit(model, front, ways, members[0], door_models.family(model))


def type_named(path):
    name = path.rsplit("/", 1)[-1].removesuffix(".glb")
    if name in house_models.MODELS and model_path(name) == path:
        return name
    return next((kind for kind in PIECE_TYPES if model_path(kind) == path), "")


def icon_of(name):
    """The portal piece a type's front is drawn as (building_fronts.PIECES)."""
    if name == TOWER:
        return "tower"
    if name in CHAPELS:
        return "chapel"
    return "hut" if name in ("Small_Cabin", "Hut_Round", "Small_Shed", "Ruined_Cabin", "Treehouse", "Hobbit_Hole", "Hobbit_Overgrown") or name in PIECE_TYPES else "house"


def cellars(members, rooms, space_rooms=()):
    """The rooms a building's own cellar or loft adds to it, of any terrain (a cellar dug in the earth is a TUNNEL or a CAVERN): a room reached
    only up or down from the building, with no way out but into it (Tavern's Cellar 113044, The Chief's Cache 12892 under its tent). Never a room
    of another place the rules made (`space_rooms` {room: (space id, its rooms)}): it was never a room of the land, and held with the house it would
    become a node of the solve."""
    inside, more = set(members), []
    own = {space_rooms[m][0] for m in members if m in space_rooms}
    space_rooms = {u for u in space_rooms if space_rooms[u][0] not in own}         # a place's room is a cellar only of a building of that place
    for m in members:
        for direction, targets, _flags in rooms[m]["exits"]:
            for u in targets:
                if direction in ("up", "down") and u in rooms and u not in inside and u not in more and u not in space_rooms and all(
                        set(t) <= inside for _d, t, _f in rooms[u]["exits"]) and rooms[u]["exits"]:
                    more.append(u)
    return list(members) + sorted(more, key=int)       # the census's first room stays first: the answers are kept by it


def joins(members, rooms, space_rooms):
    """The space every way out of a building leads into (its rooms then belong to it: a closet or a cellar a new map added to a farmhouse), "" for none."""
    inside = set(members)
    out = {u for m in members for _d, targets, _f in rooms[m]["exits"] for u in targets if u not in inside}
    held = {space_rooms[u][0] for u in out if u in space_rooms}
    return next(iter(held)) if out and len(held) == 1 and all(u in space_rooms for u in out) and not inside & set(space_rooms) else ""


def held_as_it_is(members, hand, id_of_key):
    """The hand's rejected place a building's room is a member of ("" for none): the hand holds it as it is until the hand redoes it."""
    for sid, line in hand["spaces"].items():
        if isinstance(line, dict) and line.get("state") == "rejected" and {id_of_key.get(k) for k in (line.get("members") or ())} & set(members):
            return sid
    return ""


def place_of(members, cells, space_rooms):
    """(display, space id or "", reason it is refused or "") of a building's `members` on `cells` {room: (x, y, z)}; `space_rooms` {room: (space id, its rooms)}."""
    held = {space_rooms[m][0]: set(space_rooms[m][1]) for m in members if m in space_rooms}
    if len(held) > 1 or any(rooms - set(members) for rooms in held.values()):
        return "", "", "its rooms are part of a larger place: " + ", ".join(sorted(held))
    if held and set(next(iter(held.values()))) != set(members):
        return "", "", "only some of its rooms are a space (%s): the rest would stay on the land" % next(iter(held))
    per_cell = {}
    for m in members:
        per_cell.setdefault(tuple(cells[m]), []).append(m)
    most = max(len(v) for v in per_cell.values())
    if most > 3:
        return "", "", "%d rooms on one cell of the map" % most
    return ("miniature" if most > 1 else "instance"), next(iter(held), ""), ""


def within(lands, level):
    """(fill, cut): the most the land at `lands` must be raised and lowered to stand at `level`."""
    return max(max(level - v for v in lands), 0.0), max(max(v - level for v in lands), 0.0)


def footprint(rect, direction, width, depth, along):
    """(the model's middle in cells, the land's sample points in cells) of a front beyond `rect`'s side `direction` (ADR 0163)."""
    nx, ny = NORMAL[direction]
    cx, cy = rect[0] + rect[2] / 2.0, rect[1] + rect[3] / 2.0
    half = (rect[2] if nx else rect[3]) / 2.0
    ux, uy = abs(ny), abs(nx)
    near, far = 0.0, depth / CELL
    mx, my = cx + nx * half + ux * along / CELL, cy + ny * half + uy * along / CELL
    middle = (mx + nx * (near + far) / 2.0, my + ny * (near + far) / 2.0)
    pad = PAD / CELL
    points = []
    for i in range(9):
        for j in range(9):
            u = (i / 8.0 - 0.5) * (width / CELL + 2.0 * pad)
            v = near + j / 8.0 * (far - near + pad)
            points.append((mx + nx * v + ux * u, my + ny * v + uy * u))
    return middle, points


def seat(land, rect, direction, level, width, depth, door, cut_most=BANK_MOST):
    """The first seat that holds (the module's order): {how, along, scale, fill, cut, at}, or None with the best tried in `best`."""
    def tried(along, scale):
        middle, points = footprint(rect, direction, width * scale, depth * scale, along)
        fill, cut = within([land(a, b) for a, b in points], level)
        return {"along": along, "scale": scale, "fill": round(fill, 2), "cut": round(cut, 2), "at": [round(middle[0], 4), round(middle[1], 4)]}

    def holds(s):
        return s["fill"] <= FILL_MOST and s["cut"] <= FILL_MOST

    run = (rect[2] if NORMAL[direction][1] else rect[3]) * CELL / 2.0
    first = tried(0.0, 1.0)
    if holds(first):
        return dict(first, how="as it stands"), first
    best = first
    steps = [("slid along the side", a, 1.0) for a in SLIDES[1:] if abs(a) + width / 2.0 <= run]
    steps += [("smaller", a, k) for k in SMALLER if door * k >= DOOR_MIN for a in SLIDES if abs(a) + width * k / 2.0 <= run]
    # no seat inside the doorstep room: every house stands outside its doorway (the user, 2026-11-28, ADR 0163: "Same rule as the rest"); where none
    # holds outside, the bake's own last resort stands it against the wall (bake/planes/building_fronts.py rim_seat()), never a hand line
    for how, along, scale in steps:
        s = tried(along, scale)
        if max(s["fill"], s["cut"]) < max(best["fill"], best["cut"]):
            best = s
        if holds(s):
            return dict(s, how=how), best
    for how, along, scale in [("cut bank", 0.0, 1.0)] + steps:
        s = tried(along, scale)
        if s["fill"] <= FILL_MOST and s["cut"] <= cut_most:
            return dict(s, how="cut bank" if how == "cut bank" else how + ", cut bank"), best
    return None, best


def doors():
    """{type: its door's width in metres at the size it is drawn} of house_models.MODELS; a piece or a tower opens by OPENING (door_of())."""
    return {name: float(row["door"]["width"]) for name, row in house_models.MODELS.items()}


def type_size(name, kind=""):
    """(longest side in units, x, y) of an installed type, as drawn: its own proportions at its `long` (KIND_LONG of its kind first; a piece
    its own size, or PIECE_TYPES's; a tower the bake's tower front)."""
    if name == TOWER:
        from bake.planes import building_fronts
        across, deep = building_fronts.SIZES["tower"]
        return max(across, deep), across, deep
    if name in PIECE_TYPES:
        key, long = PIECE_TYPES[name]
        row = pieces()[key]
        size = (float(row["width"]), float(row["depth"]))
        long = long or max(size)
    else:
        size = gem_spec.measure(os.path.join(ROOT, model_path(name).replace("res://", "")))["size"]
        long = float(house_models.MODELS[name]["long"])
    long = KIND_LONG.get(kind, long)
    k = long / max(size)
    return long, size[0] * k, size[1] * k


def door_of(name, kind, measured):
    """The door's width in metres of a type at the size its kind draws it: a measured door scaled with its model, else OPENING."""
    if name not in measured:
        return OPENING
    return measured[name] * KIND_LONG.get(kind, float(house_models.MODELS[name]["long"])) / float(house_models.MODELS[name]["long"])


def names_a_model(space, hand_spaces):
    """True if the hand layer or the census under it names a real model for the place `space` (`hand_spaces`: merged_spaces(); a `model` key on the
    space or on one of its portals). The
    portal look "model" and a laid seat ("stood model") only say the place is drawn as a 3D building, the generic front included: no model was chosen."""
    line = hand_spaces.get(space) or {}
    return bool(line.get("model")) or any(isinstance(p, dict) and p.get("model") for p in (line.get("portals") or {}).values())


def wave_of(row, hand_spaces=None):
    """The wave of a census row. With `hand_spaces`, a place drawn as a "stood model" that no hand line gives a model is wave 3 (an instance with no model
    yet), not skipped as already a model (the Way Station of Tower Hills, MAPEDIT.229)."""
    if set(row["rooms"]) & PILOT:
        return 0
    wave = {"whole cell": 1, "in its room": 2}.get(row["where"], 3 if "no seat" in row["faults"] else None)
    if wave is None and hand_spaces is not None and row.get("drawn") == "stood model" and not names_a_model(row.get("space"), hand_spaces):
        return 3
    return wave


def load_census():
    spec = importlib.util.spec_from_file_location("houses_census", os.path.join(ROOT, "docs", "tasks", "houses", "census.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def drawn_on_land(members, realised):
    """Why a place the rules made stays where it stands, "" if it may become an instance: the layout draws its rooms in the world's frame (found.json
    bake `realised`, a miniature on the land), and so they are rooms of the land solve, the land round them levelled to their terrace (tools/room_planes.py
    level pins). As an instance they would leave the solve and the land outside would move (the trial s1125t: 94 such rooms of 63 buildings moved
    250 floors outside the houses, up to 1.1 round 110488 Wooden Shelter). The rule the floors check holds: no floor outside a house moves."""
    drawn = sorted((m for m in members if m in realised), key=int)
    return "the layout draws its room %s on the land (a miniature the rules made): as an instance it would leave the land's solve and move the floors round it" % drawn[0] if drawn else ""


def doorstep_taken(members, way, rooms, layer_rooms):
    """Why a building stays where it stands because a place the rules found (found.json's layer, drawn or not: `layer_rooms` {room: (space id, its rooms)})
    holds its rooms and its doorstep, and nothing but rooms with a way into it: a hand line on the building binds to that place, which takes the doorstep
    off the land (103125 Dugout Room in the Brambles: space:bramble-tunnel took Bramble Tunnel 103124, and 18 floors round it moved)."""
    inside = set(members)
    held = {layer_rooms[m][0]: set(layer_rooms[m][1]) for m in members if m in layer_rooms}
    if len(held) != 1:
        return ""
    sid, place = next(iter(held.items()))
    doorsteps = {o for o, _d in house_spaces.ways_in(members, rooms)}
    beyond = place - inside
    if inside <= place and beyond and beyond <= doorsteps and way[0] in beyond:
        return "its rooms and its doorstep %s are one place the rules found (%s): a space would take the doorstep off the land" % (way[0], sid)
    return ""


def moved_under(found_rooms, room, *, map_id=None):
    """Whether the rules (L-4) stand this map room under its way up: its found row's move."""
    row = found_rooms.get(room_key(map_id, room.get("server"))) or {}
    return ((row.get("found") or {}).get("move") or {}).get("how") == "under its way up"


def stacked_on_land(members, rooms, positions):
    """Why a building whose room the layout stands on another storey, over or under a room of the land, stays where it stands, "" if none does.
    `positions`: found.json bake `positions` (the layout's cell of each room it moved). bake/land/house_solve.py held() keeps a house's rooms in the
    land solve at their MMapper cells and stands a room over or under only another room of the house (stand_over(), stand_under()): a cellar
    the layout stood under its way up from a field (11145 Dusty Cellar under 11110) would come down onto storey 0 on the cell beside it, a
    land node with a way up to its neighbour, and the story would lift the land a storey there (the trial of 2026-11-24)."""
    inside = set(members)
    for m in members:
        ways = rooms[m]["exits"]
        if m in positions and not (len(ways) == 1 and ways[0][0] in ("up", "down") and set(ways[0][1]) <= inside):
            return "the layout stands its room %s on storey %d at %s, not at its map cell: as a space's room it would come down onto the land" % (
                m, int(positions[m][2]), "%d,%d" % tuple(positions[m][:2]))
    return ""


def nearest_area(room, rooms):
    """The room's area, else that of the nearest room by exits that has one ("" for none): many of the map's indoor rooms carry no area of their own."""
    seen, ring = {room}, [room]
    while ring:
        for at in ring:
            if rooms[at]["area"]:
                return rooms[at]["area"]
        ring = [u for at in ring for _d, targets, _f in rooms[at]["exits"] for u in targets if u in rooms and u not in seen and not seen.add(u)]
    return ""


def shire_choices():
    """{first room: type} of the Shire wave's data rows (a swap of a building's model is an edit of its row there)."""
    if not os.path.exists(SHIRE):
        return {}
    with open(SHIRE, encoding="utf-8") as handle:
        return {row["rooms"][0]: row["model"] for row in json.load(handle)["rows"]
                if row.get("model") and not row["model"].startswith("res://") and (row["model"] not in HOBBIT_TALL or row["rooms"][0] in HOBBIT_TALL_KEPT)}


def next_choices():
    """{first room: type} of tools/place_by_hand/house_next_models.json: where each of the eleven new models goes."""
    with open(os.path.join(HERE, "place_by_hand", "house_next_models.json"), encoding="utf-8") as handle:
        return {row["rooms"][0]: row["model"] for row in json.load(handle)["rows"]}


def shire_listed():
    """The first rooms of the Shire wave's rows, whatever their state: the wave file leaves them to it."""
    if not os.path.exists(SHIRE):
        return set()
    with open(SHIRE, encoding="utf-8") as handle:
        return {row["rooms"][0] for row in json.load(handle)["rows"]}


def run(world, shire=False):
    from bake.planes import mouth_land
    from bake.land import story
    from bake.shared import mapxml, paths
    census = load_census()
    map_path = mapxml.default_map()
    found_path = found_layer.PATH
    rows = census.run(world, map_path, found_path)
    rooms = mapxml.read_map(paths.map_path())
    chosen = shire_choices() if shire else next_choices()
    shire_rooms = set(shire_choices()) | shire_listed() if not shire else set()
    if shire:       # the Shire's walled homes: drawn with kit walls on the land, town or not, by the nearest area the map names
        rows = [r for r in rows if r["where"] in ("whole cell", "in its room") and r["drawn"] == "kit walls" and nearest_area(r["rooms"][0], rooms) == SHIRE_AREA]
    else:
        rows = [r for r in rows if not r["town"] or r["drawn"] == "kit walls" or r["drawn"].startswith("door only")]
    land = census.Land(world)
    with open(os.path.join(world, "heights.json"), encoding="utf-8") as handle:
        floors = {str(k): float(v["floor"]) for k, v in json.load(handle)["rooms"].items()}
    import gzip
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        placed = json.load(handle)["world"]
    with open(os.path.join(world, "sites.json"), encoding="utf-8") as handle:
        sites = json.load(handle)["sites"]
    found = found_layer.load(found_path)
    spaces = found["bake"]["spaces"]
    found_rooms, positions, realised = found["rooms"], found["bake"].get("positions") or {}, found["bake"].get("realised") or {}
    space_rooms = {r: (sid, sp.get("rooms") or ()) for sid, sp in spaces.items() for r in sp.get("rooms") or ()}
    by_way = {}
    for sid, of in sites.items():
        for site in of:
            for entrance in site.get("entrances") or ():
                for part in str(entrance.get("way", "")).split("|"):
                    by_way.setdefault(part.split(":")[0], site)
    with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
        hand = json.load(handle)
    hand_spaces = set(hand["spaces"])
    modelled = merged_spaces(hand["spaces"])     # a place whose model the census holds is already a model (FIX.797 H1)
    id_of_key = story.overlay_ids(rooms, map_path)
    layer_rooms = {}            # the places of found.json's layer, drawn or not, by their map ids
    for sid, sp in (found.get("spaces") or {}).items():
        ids = [id_of_key[k] for k in sp.get("rooms") or () if k in id_of_key]
        layer_rooms.update({r: (sid, ids) for r in ids})
    hand_placed = {id_of_key[k] for k, line in hand["rooms"].items() if k in id_of_key and isinstance(line, dict) and {"position", "size", "local"} & set(line)}
    with open(os.path.join(HERE, "place_by_hand", "houses.json"), encoding="utf-8") as handle:
        ours = set(json.load(handle)["spaces"])           # the lines this rollout wrote (a hand line of its own is no hand's work)
    pilot_spaces = {house_spaces.SPACE_OF.get(r, "space:house-" + r) for r in PILOT}
    cut_most = min(BANK_MOST, mouth_land.rim_most("outcrop")[1])
    measured = doors()
    in_city = {str(k): v for k, v in town_houses.cities(rooms).items()}
    out = []
    with open(EXCEPTION_FILE, encoding="utf-8") as handle:
        excepted = json.load(handle)["rooms"]
    for r in sorted(rows, key=lambda x: int(x["rooms"][0])):
        if r["rooms"][0] in shire_rooms:
            continue
        members = r["rooms"] if shire or r["drawn"].startswith("door only") else cellars(r["rooms"], rooms, space_rooms)
        site = (sites[r["space"]][0] if r.get("space") in sites else next((by_way[m] for m in members if m in by_way), None)) or {}
        state = str(site.get("state") or "").lower()
        culture = folk.people_of_id(members[0])      # the building's people: the one owner's (bake/inputs/folk.py, O1), never a site's word here
        row = {"rooms": members, "name": r["name"], "kind": r["kind"], "where": r["where"], "wave": "shire" if shire else wave_of(r, modelled), "culture": culture, "state": state,
               "pad_move": r["worst"].get("pad_move"), "drawn": r["drawn"], "town": bool(r["town"])}
        out.append(row)
        if (row["pad_move"] or 0.0) > FILL_MOST:
            box = (placed.get(members[0]) or [rooms[members[0]]["x"] - 0.5, rooms[members[0]]["y"] - 0.5, 1.0, 1.0])[:4]
            heights = [land.at(box[0] + box[2] * i / 6.0, box[1] + box[3] * j / 6.0) for i in range(7) for j in range(7)]
            around = sorted({str(rooms[u]["terrain"]).lower() for m in members for _d, targets, _f in rooms[m]["exits"] for u in targets if u in rooms and u not in members})
            row["land"] = "%s; land in the room %.1f to %.1f" % ("/".join(around) or "no neighbour", min(heights), max(heights))
        walled = r["drawn"] == "kit walls" or r["drawn"].startswith("door only")
        if row["wave"] in (None, 0) and not walled:
            row["status"] = "pilot" if row["wave"] == 0 else "already a model"
            continue
        names = [rooms[m]["name"] for m in members]
        hobbit = shire or culture == "hobbit" or bool(HOBBIT.search(" ".join(names).lower())) or nearest_area(members[0], rooms) == SHIRE_AREA

        def stands(reason):
            """The row drawn where it stands, or refused where it has no model or is no building with kit walls (one drawn with its model already keeps it)."""
            model = in_place_model({"names": names, "kind": r["kind"], "rooms": members}, culture, state, hobbit, chosen.get(members[0], "")) if (
                walled or r["drawn"] == "model") and not reason.startswith(EXCEPTIONS) else ""
            stood = standing(model, house_spaces.main_way_of(members, rooms, floors), members, rooms) if model else {"model": "", "by": ""}
            if stood["model"]:
                row.update(status="in place", why=reason, model=stood["model"])
            else:
                row.update(status="refused", why="; ".join(part for part in (reason, stood["by"]) if part))
        city = next((in_city[m] for m in members if m in in_city), None)
        if city and not shire:      # FEAT.116, ADR 0128: no cottage model in a city; its building stays its own roofed rooms
            row.update(status="refused", why="a building of the city of %s: no cottage in a city (bake/side_pieces/town_houses.py); its town house is %s" % (
                city[0], "installed: " + town_houses.town_house(city[1])["piece"] if town_houses.town_house(city[1]) else
                "a model request (%s)" % town_houses.MODEL_GAPS.get(city[1], city[1])))
            continue
        said = next((excepted[m] for m in members if m in excepted), "")
        if said and not shire:
            row.update(status="refused", why="an exception (house_exceptions.json): " + said)
            continue
        hold = held_as_it_is(members, hand, id_of_key) if not shire else ""
        if hold:
            row.update(status="as it is", why="a room of %s, a place the hand rejected: it stays as it is until the hand redoes that place" % hold)
            continue
        into = joins(members, rooms, space_rooms) if not shire else ""
        if into:
            row.update(status="joins", space=into, why="every way out of it leads into %s: its rooms are that place's" % into)
            continue
        if r["drawn"].startswith("door only") and not shire:
            legend_home(row, r, spaces, rooms, in_place_model({"names": names, "kind": r["kind"], "rooms": members}, culture, state, hobbit, chosen.get(members[0], "")))
            continue
        display, space, why = place_of(members, {m: (rooms[m]["x"], rooms[m]["y"], rooms[m]["z"]) for m in members}, space_rooms)
        way = house_spaces.main_way_of(members, rooms, floors) if not why else None
        if not why and way is None:
            why = "no dry compass way in from outside (its ways: %s)" % (", ".join(sorted({d for m in members for d, _t, _f in rooms[m]["exits"]})) or "none")
        if not why and r["town"] and not shire:
            why = "it stands by a town: its place in the town's layout stays"
        kind_type, no_type = type_of({"names": names, "kind": r["kind"], "rooms": members}, culture, state, hobbit) if not why else ("", "")
        kind_type = chosen.get(members[0], kind_type) if not no_type else kind_type
        why = why or no_type or (SHIRE_HOLD.get(members[0], "") if shire else "")
        if not why and set(members) & hand_placed:
            why = "a hand placed its room %s (a map edit's position or size): a space would drop that line" % sorted(set(members) & hand_placed, key=int)[0]
        if not why and space in hand_spaces and space not in ours | pilot_spaces:
            why = "a hand line already holds this place (%s): a hand's work is not overwritten" % space
        why = why or stacked_on_land(members, rooms, positions) or (doorstep_taken(members, way, rooms, layer_rooms) if not space and not shire else "")
        if not why and space and space not in pilot_spaces:
            why = drawn_on_land(members, realised)
        if not why and kind_type != TOWER:
            stood = standing(model_path(kind_type), way, members, rooms)
            kind_type = type_named(stood["model"])
            why = "" if kind_type else stood["by"] if not stood["model"] else "the model that offers its doorways (%s) is no house type" % stood["model"]
        if why:
            stands(why)
            continue
        others = sorted({"%s %s" % (o, d) for o, d in house_spaces.ways_in(members, rooms) if (o, d) != way})
        row.update(display=display, space=space or "space:house-" + members[0], front="%s %s" % way, type=kind_type, others=others, icon=icon_of(kind_type))
        if kind_type != TOWER:
            row["model"] = model_path(kind_type)
        if any(moved_under(found_rooms, rooms[m], map_id=m) for m in members):
            row["under"] = True
        if space and space not in pilot_spaces:
            row["apart"] = True     # a place the rules made (a miniature): its rooms were never the land's, so they stay out of its solve (house_apart)
        if display == "miniature":
            stands("two or three of its rooms share a cell of the map")
            continue
        _long, sx, sy = type_size(kind_type, r["kind"])
        across, deep = sx, sy
        rect = (placed.get(way[0]) or [rooms[way[0]]["x"] - 0.5, rooms[way[0]]["y"] - 0.5, 1.0, 1.0])[:4]
        level = floors.get(way[0])
        if level is None:
            stands("its doorstep %s stands in a place drawn apart: it has no floor on the land" % way[0])
            continue
        got, best = seat(land.at, rect, way[1], level, across, deep, door_of(kind_type, r["kind"], measured), cut_most)
        if got is None:
            stands("no seat within the fill limit: least move %.2f (fill %.2f, cut %.2f)" % (max(best["fill"], best["cut"]), best["fill"], best["cut"]))
            continue
        row.update(status="proposed", seat=got, size=[round(across * got["scale"] / CELL, 3), round(deep * got["scale"] / CELL, 3)])
    if not shire:
        out += legend_rows(rooms, spaces, sites, {m for r in out for m in r["rooms"]} | set(shire_rooms))
    return out


def unlevel(row):
    """A building drawn where it stands has no pad of its own (MapRoof stands its model over its rooms on the land as the solve left it): one whose land
    under the room lies off its door's floor by more than the walk limit says so in its reason (the user, 2026-11-25: no walls drifting down the hill)."""
    from bake.side_pieces import walk_step
    if row.get("status") == "in place" and (row.get("pad_move") or 0.0) > walk_step.WALK_STEP and "not level" not in row.get("why", ""):
        row["why"] += "; the land under it is not level (%.2f off its door's floor, walk limit %.1f): it waits for a pad where it stands" % (row["pad_move"], walk_step.WALK_STEP)


def legend_home(row, r, spaces, rooms, model):
    """A legend home drawn as a door alone: on open land it takes a model on its front way (status `apart`: the space stays a place of its own, its rooms stay off the land, the door
    is the model's). On a town's street, from the water, or with no model it stays as it is."""
    front = str((spaces.get(r.get("space")) or {}).get("front", "")).split(" ")
    terrain = str(rooms.get(front[0] if len(front) == 2 else str(r.get("front")), {}).get("terrain", "")).upper()
    why = ("a legend home on a town's street stays as it is" if terrain == "CITY" else "a legend home entered from the water: no ground for a house" if terrain in house_spaces.WET else "")
    why = why or ("" if len(front) == 2 and front[1] in house_spaces.COMPASS else "no compass way in")
    why = why or ("" if model else "no owned model fits its words")
    if why:
        row.update(status="refused", why=why)
        return
    size = gem_spec.measure(os.path.join(ROOT, model.replace("res://", "")))["size"]
    name = model.split("/")[-1].removesuffix(".glb")
    k = float(type_size(name, r["kind"])[0] if name in house_models.MODELS or name in PIECE_TYPES else 8.0) / max(size)
    # Pinned to what the home holds today, or a portal's placement grows over the cells beside it and the floors round it move (trial of 2026-11-24: Dwaling's village
    # lost its cell). A home with a footprint keeps that cell (a whole cell is a footprint, the model at its kind's size: SpaceEntries.hand_front()); one with none
    # stands outside its doorway, its front on the side line (ADR 0163: "Outside, may overlap neighbour").
    space = spaces.get(r.get("space")) or {}
    whole = bool(space.get("footprint"))
    across, deep = round(size[0] * k / CELL, 3), round(size[1] * k / CELL, 3)
    door = next((p for p in space.get("portals") or () if p.get("front")), {})
    at = [float(v) for v in door.get("at") or ()]
    if at and not whole:
        nx, ny = NORMAL[front[1]]
        at = [round(at[0] + nx * deep / 2.0, 4), round(at[1] + ny * deep / 2.0, 4)]
    row.update(status="apart", space=r["space"], front=" ".join(front), model=model, at=at, size=[1.0, 1.0] if whole else [across, deep], why="a legend home on open land: the door is its model's")


def legend_rows(rooms, spaces, sites, done):
    """The legend homes whose door opens off open land and no census row holds: LegendHouse draws kit walls and a roof unless its entrance room has a model.
    A home on a town's street (CITY) stays as it is."""
    with open(EXCEPTION_FILE, encoding="utf-8") as handle:
        excepted = json.load(handle)["rooms"]
    out = []
    for sid, space in sorted(spaces.items()):
        front = str(space.get("front", "")).split(" ")
        members = [str(m) for m in space.get("rooms") or ()]
        if space.get("display") != "legendhome" or len(front) != 2 or not members or set(members) & done or str(rooms.get(front[0], {}).get("terrain", "")).upper() in ("CITY", "INDOORS"):
            continue
        site = (sites.get(sid) or [{}])[0]
        culture, state = str(site.get("culture") or "").lower(), str(site.get("state") or "").lower()
        names = [rooms[m]["name"] for m in members if m in rooms]
        kind = load_census().kind_of(names, [rooms[m].get("desc") for m in members if m in rooms])
        hobbit = culture == "hobbit" or bool(HOBBIT.search(" ".join(names).lower())) or nearest_area(front[0], rooms) == SHIRE_AREA
        named = load_census().kind_of(names, []) != "other"       # a rock hallway, a cavern, a grove: its words name no house to stand there
        model = ""      # a home no census row holds stands on no front the census knows: named only
        row = {"rooms": members, "name": names[0] if names else "", "kind": kind, "where": "legend home", "wave": 3, "culture": culture, "state": state, "pad_move": None, "drawn": "door only (legend)", "town": False,
               "why": "a legend home on open land: its model over its entrance" if named else "a legend home whose words name no house: it needs its own look"}
        said = next((excepted[m] for m in members if m in excepted), "")
        if said:
            row["why"] = "an exception (house_exceptions.json): " + said
        row.update(status="in place", model=model) if model else row.update(status="refused")
        out.append(row)
    return out


def table(rows):
    """The dry run as Markdown: the counts, every refusal with its reason, the hard pads, then one line per building."""
    lines = ["# Houses: the rollout's dry run (FEAT.271)", "", "Written by `python3 tools/house_waves.py` from the baked world. Nothing here is applied: the scope is still the pilot.", ""]
    lines += ["| Wave | Buildings | Proposed | Refused |", "|---|---:|---:|---:|"]
    for wave in (0, 1, 2, 3, None):
        sel = [r for r in rows if r["wave"] == wave]
        lines.append("| %s | %d | %d | %d |" % ({0: "0 pilot", 1: "1 whole cell", 2: "2 in its room", 3: "3 instance, no model", None: "has its model"}[wave], len(sel),
                                                 sum(r["status"] == "proposed" for r in sel), sum(r["status"] == "refused" for r in sel)))
    lines += ["", "## Refused, and why", "", "| Rooms | Name | Wave | Why |", "|---|---|---:|---|"]
    lines += ["| %s | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"] or "(no name)", r["wave"], r["why"]) for r in rows if r["status"] == "refused"]
    hard = [r for r in rows if (r.get("pad_move") or 0.0) > FILL_MOST]
    lines += ["", "## Drawn where they stand (the model over the room, no kit wall, nothing moved)", "", "| Rooms | Name | Model | Why not a separate place |", "|---|---|---|---|"]
    lines += ["| %s | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"] or "(no name)", r["model"].split("/")[-1].removesuffix(".glb"), r["why"]) for r in rows if r["status"] == "in place"]
    lines += ["", "## The hard pads (a level pad of 0.8 of the room would move the land over %.1f)" % FILL_MOST, "",
              "| Rooms | Name | Land moved (census) | Land there | Answer | Seat: fill / cut |", "|---|---|---:|---|---|---|"]
    for r in hard:
        s = r.get("seat") or {}
        answer = s.get("how", "") + (" (%+.0f along, x%.3g)" % (s["along"], s["scale"]) if s else "") if s else "left out: " + r.get("why", "not a wave row")
        lines.append("| %s | %s | %.2f | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"] or "(no name)", r["pad_move"], r.get("land", ""), answer,
                                                          "%.2f / %.2f" % (s["fill"], s["cut"]) if s else "-"))
    lines += ["", "## Every building", "", "| Rooms | Name | Wave | Place | Front way | Type | Seat | Other ways in |", "|---|---|---:|---|---|---|---|---|"]
    for r in rows:
        if r["status"] == "proposed":
            s = r.get("seat") or {}
            lines.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % (" ".join(r["rooms"][:4]) + (" +%d" % (len(r["rooms"]) - 4) if len(r["rooms"]) > 4 else ""), r["name"] or "(no name)", r["wave"],
                                                                     r["display"], r["front"], r["type"], s.get("how", "-"), ", ".join(r["others"]) or "-"))
    return "\n".join(lines) + "\n"


def shire_table(rows):
    done = [r for r in rows if r["status"] == "proposed"]
    lines = ["# Houses: dry run of the Shire wave (FEAT.271)", "", "Written by `python3 tools/house_waves.py --shire`. Nothing is applied. Who is in: every building drawn with kit walls on the land "
             "whose room, or nearest room with a named area, is in the Shire. To swap a model, edit the row's `model` in `tools/place_by_hand/house_shire.json` and run this again.", "",
             "**%d buildings: %d become separate places, %d are drawn where they stand, %d refused.**" % (len(rows), len(done), sum(r["status"] == "in place" for r in rows), sum(r["status"] == "refused" for r in rows)), "",
             "| Rooms | Name | Drawn today | Place | Front way | Model (installed) | Door m | Seat | Fill / cut | Other ways in |", "|---|---|---|---|---|---|---:|---|---|---|"]
    door = doors()
    for r in done:
        s = r.get("seat") or {}
        lines.append("| %s | %s | %s | %s | %s | %s | %.2f | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"], r["where"], r["display"], r["front"], r["type"], door[r["type"]] * s.get("scale", 1.0),
                                                                          s.get("how", "-"), "%.2f / %.2f" % (s["fill"], s["cut"]) if s else "-", ", ".join(r["others"]) or "-"))
    lines += ["", "## Refused, and why", "", "| Rooms | Name | Drawn today | Why |", "|---|---|---|---|"]
    lines += ["| %s | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"], r["where"], r["why"]) for r in rows if r["status"] == "refused"]
    lines += ["", "## Drawn where they stand (the model over the room, no kit wall, nothing moved)", "", "| Rooms | Name | Model | Why not a separate place |", "|---|---|---|---|"]
    lines += ["| %s | %s | %s | %s |" % (" ".join(r["rooms"][:4]), r["name"], r["model"].split("/")[-1].removesuffix(".glb"), r["why"]) for r in rows if r["status"] == "in place"]
    return "\n".join(lines) + "\n"


def write_shire():
    rows = run(os.path.join(ROOT, "data", "world"), shire=True)
    keep = shire_choices()
    data = [r if r["status"] == "in place" else dict(r, model=keep.get(r["rooms"][0], r.get("type", ""))) for r in rows]
    with open(SHIRE, "w", encoding="utf-8") as handle:
        json.dump({"about": "FEAT.271: the Shire wave, one row per building; edit `model` (a type of tools/house_models.py; stand-ins until the hobbit family exists), then run tools/house_waves.py --shire", "rows": data},
                  handle, indent=0, ensure_ascii=False)
        handle.write("\n")
    with open(SHIRE_TABLE, "w", encoding="utf-8") as handle:
        handle.write(shire_table(rows))
    return rows


ANSWERED = ("in place", "apart", "pilot", "proposed")


def retyped(rows):
    """`rows` with each kept building drawn where it stands given the model today's rules pick (in_place_model()): an answer keeps its place, never an
    old rule's model (the Grey Havens' cottages kept the Mannish houses after the elven house came, 2026-11-30). A model a data row chose stays."""
    from bake.shared import mapxml, paths
    rooms = mapxml.read_map(paths.map_path())
    chosen = next_choices()
    for row in rows:
        first = row["rooms"][0]
        if row.get("status") != "in place" or not row.get("model") or first in chosen or not all(m in rooms for m in row["rooms"]):
            continue
        names = [rooms[m]["name"] for m in row["rooms"]]
        culture = folk.people_of_id(first)
        hobbit = culture == "hobbit" or bool(HOBBIT.search(" ".join(names).lower())) or nearest_area(first, rooms) == SHIRE_AREA
        model = in_place_model({"names": names, "kind": row["kind"], "rooms": row["rooms"]}, culture, row.get("state", ""), hobbit)
        if model:
            row.update(model=model, culture=culture)
    return rows


def kept_answers(rows, path):
    """`rows` with the answers of the data file at `path` kept: a world baked with a building's answer (its model where it stands, a legend home's
    model on its door) no longer draws the kit walls that answer was made for, so the census sees it as a model, or not at all; its old row stays, and
    running this again on that world changes no answered row. A building still drawn with kit walls takes its new row."""
    if not os.path.exists(path):
        return rows
    with open(path, encoding="utf-8") as handle:
        old = {r["rooms"][0]: r for r in json.load(handle)["rows"] if r.get("status") in ANSWERED}
    out, seen = [], set()
    for r in rows:
        first = r["rooms"][0]
        seen.add(first)
        walled = r.get("drawn") == "kit walls" or str(r.get("drawn", "")).startswith("door only")
        # an answer drawn where it stands gives way to a separate place the rules now find (FEAT.271 step 3: the user, 2026-11-25, houses on sockets)
        superseded = first in old and old[first].get("status") == "in place" and r.get("status") in ("proposed", "in place", "joins")
        out.append(old[first] if first in old and not walled and not superseded else r)
    for first, r in old.items():       # in the run's order: the census's rows by first room, the legend homes after them
        if first not in seen:
            at = next((i for i, o in enumerate(out) if o.get("where") != "legend home" and int(o["rooms"][0]) > int(first) or o.get("where") == "legend home" and r.get("where") != "legend home"), len(out))
            out.insert(at, r)
    return out


# --- The house census layer (FIX.797 H1, ADR 0232, ADR 0416) -------------------------------------------------------------------------
# data/overlays/house_census.json (OverlaySchema.HOUSE_CENSUS_LAYER): what this tool's and tools/house_spaces.py's rules chose for buildings
# (a model no hand line names, a room's `house_in_place` flag). Under the hand layer, over the chooser: a hand's line wins field by field.
# write_census() is the file's one writer; a rule never writes its output into the hand layer.
CENSUS = os.path.join(ROOT, "data", "overlays", "house_census.json")
CENSUS_COMMENT = ["FIX.797 H1, FIX.850 (ADR 0232, ADR 0416): what the house rules (tools/house_waves.py, tools/house_spaces.py, FEAT.271) chose "
                  "for buildings: a model no hand line names, kept where the one chooser (DoorLook.building_model()) does not yet reach it, and the "
                  "rooms' `house_in_place` flags of buildings drawn where they stand.",
                  "Written only through tools/house_waves.py write_census(). Never edited by hand: a person's line goes in "
                  "data/overlays/layout_hand.json and wins field by field."]
# The step-2 migration's room whose hand note is the user's ask about something else (house_inside, "no stone enclosure round the
# room"), while its model is the census's: moved by its key, the note stays on the hand line.
CENSUS_TOO = {"mume:3790258": "FEAT.271 census (tools/house_waves.py type_of): 707 A Hunting Cabin's model; the user's words on its hand "
                              "line ask for no enclosure (house_inside), not for this model; moved from the hand layer (FIX.797 H1)"}
STEP2 = "FIX.797 step 2: "


def read_census(path=None):
    """The census layer ({} sections when the file is missing)."""
    from bake.inputs import overlay_layer
    path = path or CENSUS
    if not os.path.exists(path):
        return overlay_layer.layer(CENSUS_COMMENT)
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def write_census(census, path=None):
    """The one writer of the census layer: laid out as the hand layer is (one field a line), atomically."""
    from bake.inputs import overlay_layer
    path = path or CENSUS
    census["_comment"] = CENSUS_COMMENT
    temporary = path + ".tmp"
    with open(temporary, "w", encoding="utf-8") as handle:
        handle.write(overlay_layer.layout(census))
    os.replace(temporary, path)


def merged_spaces(hand_spaces, census=None):
    """{space id: line} of the hand layer's spaces with the census's under them, field by field (what the overlay stack reads)."""
    census = read_census() if census is None else census
    out = {sid: dict(line) for sid, line in (census.get("spaces") or {}).items() if isinstance(line, dict)}
    for sid, line in hand_spaces.items():
        out[sid] = dict(out.get(sid) or {}, **line) if isinstance(line, dict) else line
    return out


def census_move(layer, census, spec, drop=(), apart=()):
    """FIX.797 H1: the models a rule chose out of the hand `layer` into the `census`, in place (pictures do not move: the same model, one layer
    lower, under no hand line). Rooms: a `house_model` whose line's own words name the census's rule (the step-2 note, place_by_hand.who_chose() None)
    or CENSUS_TOO, and every `house_in_place` flag (a rule's field only, FIX.850), field by field. Spaces: a `model` whose evidence names the waves' rule, or an `apart` legend home's (house_waves.json `apart`, the model
    write_apart() wrote under the user's words); those of `drop` (the chooser picks the same model) lose it and go nowhere. `spec`: houses.json,
    whose `model` keys go too (an apply would put them back). Returns {moved rooms, moved spaces, dropped spaces}. Safe to run again."""
    import place_by_hand as hand
    moved_rooms, moved_spaces, dropped = [], [], []
    for key, line in sorted((layer.get("rooms") or {}).items()):
        if not isinstance(line, dict) or not str(line.get("house_model") or "").startswith("res://"):
            continue
        note = str(line.get("note") or "")
        if key in CENSUS_TOO:
            census.setdefault("rooms", {})[key] = {"house_model": line.pop("house_model"), "note": CENSUS_TOO[key]}
        elif note.startswith(STEP2) or hand.who_chose(line) is None:
            said = note[len(STEP2):] if note.startswith(STEP2) else note
            census.setdefault("rooms", {})[key] = {"house_model": line.pop("house_model"),
                                                   "note": "FEAT.271 census, moved from the hand layer (FIX.797 H1): " + said}
            line.pop("note", None)
        else:
            continue
        moved_rooms.append(key)
    for key, line in sorted((layer.get("rooms") or {}).items()):
        if isinstance(line, dict) and "house_in_place" in line:
            census.setdefault("rooms", {}).setdefault(key, {})["house_in_place"] = line.pop("house_in_place")
            moved_rooms.append(key)
    for key in moved_rooms:
        if key in layer["rooms"] and not layer["rooms"][key]:
            del layer["rooms"][key]
    for sid, line in sorted((layer.get("spaces") or {}).items()):
        if not isinstance(line, dict) or not line.get("model"):
            continue
        ruled = hand.who_chose({"model": line["model"], "evidence": line.get("evidence", "")}) is None
        if sid in drop and ruled:
            line.pop("model")
            dropped.append(sid)
        elif ruled or sid in apart:
            why = ("FEAT.271 legend home (house_waves.json `apart`, tools/house_waves.py legend_home): the census's model; the hand line's words ask "
                   "for a legend home, not this model; moved from the hand layer (FIX.797 H1)") if sid in apart and not ruled else \
                  "%s; its model moved from the hand layer (FIX.797 H1)" % line.get("evidence", "FEAT.271 census")
            census.setdefault("spaces", {})[sid] = {"model": line.pop("model"), "evidence": why}
            moved_spaces.append(sid)
    for sid in moved_spaces + dropped:
        entry = (spec.get("spaces") or {}).get(sid)
        if isinstance(entry, dict):
            entry.pop("model", None)
    return {"rooms": sorted(set(moved_rooms)), "spaces": moved_spaces, "dropped": dropped}


def run_census_move(drop_file=None):
    """--census-move: census_move() on the shipped hand layer (through place_by_hand.write_layer()), the census and houses.json."""
    import place_by_hand as hand
    with open(hand.LAYER, encoding="utf-8") as handle:
        layer = json.load(handle)
    spec_path = os.path.join(HERE, "place_by_hand", "houses.json")
    with open(spec_path, encoding="utf-8") as handle:
        spec = json.load(handle)
    drop = set()
    if drop_file:
        with open(drop_file, encoding="utf-8") as handle:
            listed = json.load(handle)
        drop = set(listed.get("drop") or listed) if isinstance(listed, dict) else set(listed)
    with open(DATA, encoding="utf-8") as handle:
        apart = {r["space"] for r in json.load(handle)["rows"] if r.get("status") == "apart" and r.get("model")
                 and ((layer.get("spaces") or {}).get(r["space"]) or {}).get("model") == r["model"]}
    census = read_census()
    done = census_move(layer, census, spec, drop, apart)
    if done["rooms"] or done["spaces"] or done["dropped"]:
        hand.write_layer(layer)
        write_census(census)
        with open(spec_path, "w", encoding="utf-8") as handle:
            json.dump(spec, handle, indent=1, ensure_ascii=False)
            handle.write("\n")
    print("house_waves: census move: %d room lines, %d space models moved, %d dropped" % (len(done["rooms"]), len(done["spaces"]), len(done["dropped"])))
    return done


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--data", default=DATA)
    ap.add_argument("--table", default=TABLE)
    ap.add_argument("--shire", action="store_true", help="the dry run of the Shire wave only (house_shire.json, shire-wave-dry-run.md)")
    ap.add_argument("--census-move", action="store_true", help="FIX.797 H1, FIX.850: move what a rule chose (models, in-place flags) out of the hand layer into the census")
    ap.add_argument("--drop", default=None, help="with --census-move: a JSON list (or {drop: ...}) of space ids whose rule model the chooser picks alike")
    a = ap.parse_args()
    if a.census_move:
        run_census_move(a.drop)
        return 0
    if a.shire:
        rows = write_shire()
        print("house_waves: the Shire: %d buildings, %d proposed, %d refused" % (len(rows), sum(r["status"] == "proposed" for r in rows), sum(r["status"] == "refused" for r in rows)))
        return 0
    rows = retyped(kept_answers(run(a.world), a.data))
    for row in rows:
        unlevel(row)
    with open(a.data, "w", encoding="utf-8") as handle:
        json.dump({"about": "FEAT.271, written by tools/house_waves.py: each building's place, model type and seat, or why not", "rows": rows}, handle, indent=0, ensure_ascii=False)
        handle.write("\n")
    with open(a.table, "w", encoding="utf-8") as handle:
        handle.write(table(rows))
    for wave in (1, 2, 3):
        sel = [r for r in rows if r["wave"] == wave]
        print("house_waves: wave %d: %d buildings, %d proposed, %d refused" % (wave, len(sel), sum(r["status"] == "proposed" for r in sel), sum(r["status"] == "refused" for r in sel)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
