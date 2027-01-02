"""FEAT.287 step 1: a socket's bed, one rule (docs/tasks/backlog/features/FEAT.287.md; the design note's section 2).

A special place (data/overlays/gems_hand.json, a gem in a socket) stands on a level bed in the land:
  - the bed's height (the user, 2026-11-22: readings win, a hilltop place is never dropped to the ways at its foot): a gem with rooms ON or
    ATOP it stands at its members' own solved floors (which carry the readings, statements and relief), less their lift (the median for
    several); the ways in climb to it by the stair rule. An AWAY gem (no room of its own in the solve) stands where the height solve places
    its bed as a node (bake/sockets/gem_nodes.py, `solved_level`), else at the FALLBACK the lowest walked way in (the bed cut, never filled). A hand `level` (a number,
    "highest", "lowest", or "way": the floor of its main way in, and no node, so the rooms round it keep their floors) wins. bed_level()'s median
    of the ways stays FEAT.118's rule for a miniature's land rooms (surface_io.land_rooms_of()); a group of one whole-cell room keeps its own
    solved floor (its ways are already in its
    height solve); a room ATOP the gem stands over the bed by the gem's floor (less its sink for a sunk base), so the ways meet the room;
  - the bed is the gem's footprint and a BORDER round it, at most the cells' side times the share (the whole cell on open land, 80% in the
    mountains: the user, 2026-11-15); a gem that fails the fit check's geometry (bake/sockets/socket_fit.py pre(): R1-R5, R7) is not laid, its row
    names the room, the rule and the numbers (`fails`); its ways' walk (R6) is the corridors' (socket_fit.stairs()) and the final land's (post());
  - the bed is a flat plate of the surface ("socket" kind, plate_sd()): the surface solve eases the land over its rim as round any plate,
    and the planes stage holds it flat at its level (planes_faces.classify(): a socket is held flat as a built floor);
  - the rooms outside the rim keep their plates and floors: only the socket's own rooms' plates change; a socket in a named cell with no room
    of its own (an instance front beside the rooms it is entered from, `away`) gets a bed plate of its own (FEAT.349: a pseudo room in C.beds,
    beside C.bridges) at its node's solved floor (away_level()), and one corridor from each entering room ends at its door point on the bed's edge.
Sockets S3: before the bed is placed, solve() turns `turn: auto` into a quarter turn and `scale: auto` / `size: auto` into one uniform scale
(the bed, the gem, its parts and ring scale together; the row's `size` stays the gem's own frame), and a composed gem's parts are placed by
bake/sockets/gem_layout.py once the ring's gates are known.
Only the gems_hand.json rows are laid this way; every other miniature keeps miniature_terraces()'s median until the user has seen these two.

Stage order (water first, terrain, entrances, sides and props): the beds are laid with the plates, before the corridors, the cuts, the
entrances' doors and the solve; they move no water and read no side.
"""
from __future__ import annotations

import json
import math
import zlib

import numpy as np

from bake.shared import exit_rule
from bake.shared import keyed_table
from bake.sockets import bed_outline
from bake.sockets import curtain_walls, gem_layout
from bake.sockets import waterway
from bake.inputs import ditch_spec, earthworks_spec, hand_layers
from bake.shared.surface_recipe import CLASS_OF

UP_WAY = 2.0            # units: a way up from a room stands this over it (surface_io.UP_WAY, planes_faces.STEP_DEFAULT)
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; units a cell)
BORDER = 0.5            # units: the bed's apron round the gem's footprint, each side
ROUND = 1.0             # units: the bed's corners rounded by this (no square corner cut into the land)
MOUNTAIN_SHARE = 0.8    # the most of its cells a gem takes in the mountains (the user, 2026-11-15)
MOUNTAIN_CLASSES = ("mountains", "rock")
PIECES = keyed_table.path_of(keyed_table.PIECES)


# =============================================================================================================================
# The level: the ways in
# =============================================================================================================================
def ways_in(members, rooms, floor_of, inside=(), lift=None):
    """The ways into `members` from rooms outside them: [(floor, outside room, member, direction)], `floor` the height the way puts the
    member's base at (the outside room's floor, UP_WAY over it for a way up into the member, less the member's `lift`). `rooms` {id: {"exits":
    [(direction, targets, flags)]}}; `floor_of` {id: floor} (a room without one gives no way); `inside` rooms that are no outside (other
    groups' members: no way from them counts)."""
    members = set(members)
    skip = set(inside) | members
    lift = lift or {}
    out = []
    for t, room in rooms.items():
        for direction, targets, _flags in room["exits"]:
            for u in targets:
                if t in floor_of and t not in skip and u in members:
                    out.append((floor_of[t] + (UP_WAY if direction == "up" else 0.0) - lift.get(u, 0.0), t, u, direction))
                elif u in floor_of and u not in skip and t in members:
                    out.append((floor_of[u] + (UP_WAY if direction == "down" else 0.0) - lift.get(t, 0.0), u, t, direction))
    return out


def _number(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def away_level(s, floors):
    hand = s.get("level")
    if _number(hand):
        return float(hand), "hand"
    if hand in ("highest", "lowest"):
        return (max(floors) if hand == "highest" else min(floors)), "hand"
    if _number(s.get("solved_level")):
        return float(s["solved_level"]), "solve"
    return min(floors), "fallback"


def main_way_floor(s, ways):
    """The floor of a gem's main way in, of `ways` [(floor, outside room, ...)]: the exit table's `main` way, else the lowest (a row's `level: "way"`)."""
    main = next((w for w in ways if any(e.get("main") and str(e["room"]) == w[1] for e in s.get("exits") or ())), None)
    return float((main or min(ways, key=lambda w: w[0]))[0])


def main_way_room(s, ways):
    """The outside room of a gem's main way in, of `ways` (main_way_floor()'s)."""
    main = next((w for w in ways if any(e.get("main") and str(e["room"]) == w[1] for e in s.get("exits") or ())), None)
    return (main or min(ways, key=lambda w: w[0]))[1]


def sill_of(s):
    if s.get("seen_only"):
        return 0.0, ""
    sills = sorted({round(float(d.get("sill") or 0.0), 3) if isinstance(d, dict) else 0.0 for d in s.get("doors") or ()})
    if len(sills) > 1:
        return 0.0, "its doors' sills disagree (%s): one bed cannot meet them all" % ", ".join("%.2f" % v for v in sills)
    sill = sills[0] if sills else 0.0
    if sill > 0.0 and "atop" in s["rooms"].values():
        return 0.0, "a room atop a model whose door has a sill of %.2f: no way meets that threshold" % sill
    return sill, ""


def bed_level(ways, floors, keep_own=False):
    """The bed's level: the median of the floors the ways in give (`ways`, floats), else of the members' own floors (`floors`, less their
    lifts); `keep_own`: a group of one whole-cell room, a place the land already is, keeps its own floor."""
    if ways and not keep_own:
        return float(np.median(ways))
    return float(np.median(floors))


# =============================================================================================================================
# The size: the gem, a border, the share
# =============================================================================================================================
def share_of(share, classes):
    """The most of its cells' side a gem may take: a number as given, `auto` the whole cell, MOUNTAIN_SHARE when any of its rooms' classes is
    the mountains' (or rock)."""
    if share != "auto":
        return float(share)
    return MOUNTAIN_SHARE if any(c in MOUNTAIN_CLASSES for c in classes) else 1.0


def bed_half(size, turn):
    """The bed's half extents (units, east and north, in the gem's own frame) and the half extents of its box on the grid once turned."""
    hx, hy = float(size[0]) / 2.0 + BORDER, float(size[1]) / 2.0 + BORDER
    a = math.radians(float(turn))
    c, s = abs(math.cos(a)), abs(math.sin(a))
    return (hx, hy), (hx * c + hy * s, hx * s + hy * c)


def fits(box_half, span, share):
    """Whether a bed of grid half extents `box_half` fits `span` (cells east, north) at `share`; returns (ok, reason)."""
    for k, axis in enumerate(("east-west", "north-south")):
        room = share * span[k] * CELL
        if 2.0 * box_half[k] > room + 1e-6:
            return False, "the gem's bed is %.1f %s, its cells allow %.1f (share %.2f)" % (2.0 * box_half[k], axis, room, share)
    return True, ""


# =============================================================================================================================
# S3: the scale and the turn, solved from the cells and the exit table (the design note's 4.2 and 3.3)
# =============================================================================================================================
BAND = (0.7, 1.3)       # the scale's band round the gem's told size (the user, Q4)
WAY_CLEAR = 2.5         # units clear inside a room's edge on a walked side the gem does not own (2.2)
DOOR_HIGH = {"small": 2.0, "large": 2.6, "cart": 2.6, "great": 2.6}     # units: the least door height per size class (troll high, 2.6)
QUARTERS = (0.0, 90.0, 180.0, 270.0)
FRONT = 90.0            # degrees: a gem model's front faces north at turn 0 (GemStand.FRONT_YAW)


def room_for(s, rooms, share):
    """The room the cells give a gem's bed less its border (units, east and north on the grid): the cells' span at the share, less twice the
    bed's `offset` on each axis, less 2 x WAY_CLEAR on an axis with a walked side the gem does not own (a room on it with a compass way out
    of that side, the gem not drawing its sides)."""
    rx, ry = bed_outline.room_of(s, share, CELL, BORDER)
    if "sides" not in (s.get("replaces") or ()):
        walked = set()
        for i, place in s["rooms"].items():
            if place not in ("on", "atop") or i not in rooms:
                continue
            for direction, targets, flags in rooms[i]["exits"]:
                if direction in ("east", "west", "north", "south") and exit_rule.is_exit(flags) and any(t not in s["rooms"] for t in targets):
                    walked.add(direction)
        if walked & {"east", "west"}:
            rx -= 2.0 * WAY_CLEAR
        if walked & {"north", "south"}:
            ry -= 2.0 * WAY_CLEAR
    return rx, ry


def door_bearing(d):
    """A gem door's bearing (degrees, its own frame): a number, or a measured door {bearing, ...} (gem_sheet.py, S5)."""
    return float(d["bearing"]) if isinstance(d, dict) else float(d)


def solve_turn(s):
    """`turn: auto`: the quarter turn that puts each exit table side (N/E/S/W) on a door of the gem (its piece's `doors`, within DOOR_SPREAD);
    the most sides met wins, then the turn whose front door (the door nearest the model's front) faces the `main` exit's side, then the
    smallest. An enclosure (its gates follow the exits) or a gem with no doors: 0."""
    from bake.sockets import socket_fit
    doors = s.get("doors")
    if s.get("enclosure") or s.get("gate") or not doors:
        return 0.0
    bearings = [door_bearing(d) for d in doors]
    sides = [(ditch_spec.BEARING[SIDE_NAME[e["side"]]], bool(e.get("main"))) for e in s.get("exits") or () if e.get("side") in SIDE_NAME]
    front = min(bearings, key=lambda b: socket_fit.apart(b, FRONT))
    main = next((b for b, m in sides if m), sides[0][0] if sides else FRONT)

    def score(t):
        met = sum(1 for b, _m in sides if any(socket_fit.apart(socket_fit.turned(d, t), b) <= socket_fit.DOOR_SPREAD for d in bearings))
        return (-met, socket_fit.apart(socket_fit.turned(front, t), main), t)
    return min(QUARTERS, key=score)


def door_floor(s):
    """The least scale the gem's doors allow (each measured door's height times the scale at least DOOR_HIGH of its size class), None while
    its gem block has no measured door heights (today's blocks give bearings only; an enclosure's gates are the game's ring gate: skipped)."""
    heights = [d for d in s.get("doors") or () if isinstance(d, dict) and d.get("height")]
    if not heights:
        return None
    return max(DOOR_HIGH.get(d.get("size", "small"), 2.0) / float(d["height"]) for d in heights)


def solve(s, rooms, share):
    """Solves a resolved socket's `turn: auto` and `scale: auto` / `size: auto` in place (idempotent: the hand values stay in `s`), and
    returns the R10 faults. A piece gem: s = the room for it (room_for(), after its turn) over its size, at most 1.3 of its told size
    (`told`, else its largest side), at least 0.7 of it and at least the door floor (door_floor()). A composed gem with `size: auto`: its
    size is the room for it, its scale that over its told size (at most 1.3; 1 without a told size), so its frame stays the told size and the
    parts and ring scale with it; a hand `scale` number wins. A number given by hand is never changed."""
    from bake.sockets import socket_fit
    if s.get("turn_auto"):
        s["turn"] = solve_turn(s)
    if not s.get("scale_auto") and not s.get("size_auto"):
        return []
    rx, ry = room_for(s, rooms, share)
    fails = []
    if s.get("size_auto"):
        told = s.get("told")
        if s.get("scale_auto"):
            k = min(min(rx, ry) / told, BAND[1]) if told else 1.0
            k = math.floor(k * 1e4) / 1e4
        else:
            k = s["scale"]
        if told and s.get("scale_auto") and k < BAND[0]:
            fails.append(socket_fit.fault("R10", None, "the cells allow %.1f x %.1f, under %.2f of its told %.1f" % (rx, ry, BAND[0], told)))
        k = max(k, 1e-3)
        s["size"] = (math.floor(rx / k * 1e3) / 1e3, math.floor(ry / k * 1e3) / 1e3)
        s["scale"] = k
        return fails
    w, d = s["size"]
    quarter = int(round(s["turn"] / 90.0)) % 2 == 1
    gx, gy = (d, w) if quarter else (w, d)
    told = s.get("told") or max(w, d)
    base = told / max(w, d)
    k = math.floor(min(rx / gx, ry / gy, base * BAND[1]) * 1e4) / 1e4
    if k < base * BAND[0]:
        fails.append(socket_fit.fault("R10", None, "the cells allow a scale of %.2f, under %.2f of its told %.1f" % (k, BAND[0], told)))
    floor = door_floor(s)
    if floor is not None and k < floor:
        fails.append(socket_fit.fault("R10", None, "the scale %.2f leaves its doors under their height (needs %.2f)" % (k, floor)))
    s["scale"] = max(k, 1e-3)
    return fails


# =============================================================================================================================
# The record: gems_hand.json rows -> the bake's sockets
# =============================================================================================================================
def gem_pieces(path=PIECES):
    """{piece: its `gem` block} of the installed pieces (data/props/imported_pieces.json; tools/meshy_kit/install.py writes the block from
    the kit's item): the bake's only knowledge of a gem model."""
    try:
        pieces = keyed_table.load(path)["pieces"]
    except OSError:
        return {}
    return {name: dict(gem, model_height=float(pieces[name].get("height") or 0.0))
            for name, gem in keyed_table.column(pieces, "gem").items() if isinstance(gem, dict)}


PLUG_PIECE = "urgent_palisade_run_village"   # the plug's piece when the row names none: a 4 m run of pointed palisade logs (not a gate
                                              # leaf: m1121_gate_palisade's light copy drew a plain slab, landing s1122i)
PLUG_HEIGHT = 3.5                      # units: the plug's height when the row names none (the orc camp's stakes)
PLUG_INSET = 0.5                       # units: how far inside the model's footprint the plug stands (the wall's line)


def plug_openings(doors, plugs):
    """The row's `plug` entries made whole from the model's measured doors: each {"door": its name} or {bearing, at, width} -> {bearing, at,
    width, height, piece, tint, door}. A plug that names no measured door keeps its own numbers."""
    out = []
    for pl in plugs or ():
        d = next((d for d in doors or () if isinstance(d, dict) and pl.get("door") and d.get("name") == pl["door"]), None) or {}
        whole = {"bearing": float(pl.get("bearing", d.get("bearing", 0.0))), "at": float(pl.get("at", d.get("at", 0.0))),
                 "width": float(pl.get("width", d.get("width", 1.0))), "height": float(pl.get("height", PLUG_HEIGHT)),
                 "piece": str(pl.get("piece", PLUG_PIECE)), "door": str(pl.get("door", d.get("name", "")))}
        if pl.get("tint"):
            whole["tint"] = str(pl["tint"])
        out.append(whole)
    return out


def open_doors(doors, plugs):
    """A model's doors less the openings the row's `plug` closes (plug_openings(); a piece stood in an opening the model has and no way of
    this place uses: the generated orc camp's four openings, of which a place plugs those its exits leave, 2026-11-22): a plug closes a
    measured door on its side (the door spread) whose middle lies within its width; a door given as a bearing alone is closed by any plug on
    its side. The fit check (R5) and the turn see only the doors left; the game stands the plug's piece in the opening (plug_parts())."""
    if not doors or not plugs:
        return doors
    from bake.sockets import socket_fit
    out = []
    for d in doors:
        bearing = float(d["bearing"]) if isinstance(d, dict) else float(d)
        at = float(d.get("at", 0.0)) if isinstance(d, dict) else None
        closed = any(socket_fit.apart(pl["bearing"], bearing) <= socket_fit.DOOR_SPREAD and (at is None or abs(at - pl["at"]) <= pl["width"] / 2.0)
                     for pl in plugs)
        if not closed:
            out.append(d)
    return out


def door_for(entry, turn, doors):
    from bake.sockets import socket_fit
    own = socket_fit.turned(ditch_spec.BEARING[SIDE_NAME[entry["side"]]], -turn)
    found = [d for d in doors or () if isinstance(d, dict) and "at" in d and socket_fit.apart(door_bearing(d), own) <= socket_fit.DOOR_SPREAD]
    return max(found, key=lambda d: float(d.get("width", 0.0))) if found else None


def leaves_of(table, turn, doors, gem):
    openings = ((gem or {}).get("leaves") or {}).get("openings") or {}
    out = []
    for e in table:
        if e.get("leaf", "none") == "none" or e.get("side") not in SIDE_NAME:
            continue
        cut = openings.get((door_for(e, turn, doors) or {}).get("name"))
        if cut:
            out.append(with_panel({"room": e["room"], "direction": e["direction"], "kind": cut["kind"], "nodes": [dict(n) for n in cut["nodes"]]}, cut))
    return out


def with_panel(leaf, opening):
    """`leaf` with the opening's measured `panel` (tools/gem_panel.py: the wall the game closes the opening with while its exit is secret and unfound)."""
    if isinstance(opening.get("panel"), dict):
        leaf["panel"] = json.loads(json.dumps(opening["panel"]))
    return leaf


def part_leaves(table, parts, pieces, turn):
    """The cut leaves of the row's PARTS tied to its exits (a hut standing as one part of a composed row): an exit of the table whose side meets the
    one door of a part's cut model (its bearing turned by the part's turn and the row's, within DOOR_SPREAD) gets that model's one cut leaf,
    [{"room", "direction", "kind", "nodes", "piece"}] (`piece`: the part's, which GemLeaves.hang() stands at the part's spot, turn and scale).
    A model with more than one door or one cut opening ties by none: only a leaf the model's own cut names for one door is hung."""
    from bake.sockets import socket_fit
    out = []
    for entry in table:
        if entry.get("leaf", "none") == "none" or entry.get("side") not in SIDE_NAME:
            continue
        side = ditch_spec.BEARING[SIDE_NAME[entry["side"]]]
        for part in parts or ():
            gem = (pieces or {}).get(part.get("piece")) or {}
            openings = (gem.get("leaves") or {}).get("openings") or {}
            doors = gem.get("doors") or []
            if len(openings) != 1 or len(doors) != 1:
                continue
            bearing = socket_fit.turned(door_bearing(doors[0]), float(part.get("turn", 0.0) or 0.0) + float(turn or 0.0))
            if socket_fit.apart(bearing, side) <= socket_fit.DOOR_SPREAD:
                opening = next(iter(openings.values()))
                out.append(with_panel({"room": entry["room"], "direction": entry["direction"], "kind": opening["kind"],
                                       "nodes": [dict(n) for n in opening["nodes"]], "piece": str(part["piece"])}, opening))
                break
    return out


def plug_parts(plugs, size, pieces=None):
    """The plugs as parts the game stands (GemStand: the row's `plug`, drawn as its `parts`): each piece at [east, north] units of the gem's
    own frame (its front north at turn 0) on its side of the model's footprint (`size` [x, z]) PLUG_INSET in, `at` along it, turned along
    the side, uniformly scaled to the plug's height or its width, whichever is more (never squeezed: it may stand a little wider than the
    opening, into the wall beside it)."""
    pieces = gem_layout.pieces() if pieces is None else pieces
    out = []
    for pl in plugs:
        entry = pieces.get(pl["piece"]) or {}
        w0, h0 = float(entry.get("width", 1.0)) or 1.0, float(entry.get("height", 1.0)) or 1.0
        scale = max(pl["height"] / h0, pl["width"] / w0)
        side = round(pl["bearing"] / 90.0) % 4          # 0 east, 1 north, 2 west, 3 south (the gem's own frame)
        hx, hz = float(size[0]) / 2.0 - PLUG_INSET, float(size[1]) / 2.0 - PLUG_INSET
        at = {0: [hx, pl["at"]], 1: [pl["at"], hz], 2: [-hx, pl["at"]], 3: [pl["at"], -hz]}[side]
        part = {"piece": pl["piece"], "at": [round(at[0], 3), round(at[1], 3)], "turn": 90.0 if side in (0, 2) else 0.0,
                "scale": round(scale, 4), "plug": pl["door"]}
        if pl.get("tint"):
            part["tint"] = pl["tint"]
        out.append(part)
    return out


def resolve(rows, id_of, pieces, works=None):
    """The gems_hand.json rows the bake lays (socket land), with bake room ids: [{"id", "gem", "piece", "space", "rooms" {id: place},
    "cells" [(x, y)] or None (a size centred on the rooms), "span" (w, h) cells, "turn", "base", "share", "size" (w, d), "floor", "sink"}],
    and [(row id, reason)] for the rows not laid. `id_of` {overlay key: bake room id}; `pieces` gem_pieces();
    `works` earthworks_spec.dikes(), read from the hand's layout when not given."""
    out, refused = [], []
    works = earthworks_spec.dikes() if works is None else works
    for row in rows:
        ident = str(row.get("id"))
        if row.get("socket") == "floor":
            continue                                # no bed in the land: floor_rows()
        if row.get("socket") != "land":
            refused.append((ident, "socket %s is a later step" % row.get("socket")))
            continue
        rooms = {}
        for key, place in (row.get("rooms") or {}).items():
            if key not in id_of:
                refused.append((ident, "room %s is not on the map" % key))
                rooms = None
                break
            rooms[id_of[key]] = place
        if rooms is None:
            continue
        gem = pieces.get(row.get("piece")) if row.get("piece") else None
        if row.get("piece") and gem is None:
            refused.append((ident, "piece %s has no gem block (tools/meshy_kit/install.py)" % row["piece"]))
            continue
        size = (gem or {}).get("size") or row.get("size")
        size_auto = size == "auto"
        if size_auto:
            size = (0.0, 0.0)           # S3: the cells' space, solved in solve()
        if not size:
            refused.append((ident, "no size"))
            continue
        cells = row.get("cells")
        listed = bool(cells) and isinstance(cells[0], list)
        if listed:
            xs, ys = [int(c[0]) for c in cells], [int(c[1]) for c in cells]
            span = (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1)
        else:
            span = (int(cells[0]), int(cells[1]))
        # the row's own enclosure, else its kit's (gem_layout.KITS: a row that names a kit and no enclosure is still ringed: the encampment
        # of 947 stood with no palisade and a fence across its west lane, landing s1122i)
        enclosure = gem_layout.enclosure_of(row)
        table, missing = [], None
        known = set(id_of.values())
        for entry in row.get("exits") or ():
            room, direction = hand_layers.exit_key(entry["key"])    # the map's own room id, as found.json portals and tickets name it
            if room not in known:
                missing = "exit %s: room %s is not on the map" % (entry["key"], room)
                break
            table.append(dict(entry, room=room, direction=direction))
        if missing:
            refused.append((ident, missing))
            continue
        if row["gem"] == "instance_front" and set(rooms.values()) == {"away"}:
            for entry in table:
                rooms[entry["room"]] = "away"
        turn_auto = row.get("turn") == "auto"       # S3: solve() picks one of the four quarter turns
        listed_parts, hint_faults = gem_layout.expand(list(row.get("parts") or (gem_layout.KITS.get(row.get("kit")) or {}).get("parts") or ())
                                                      + curtain_walls.parts(row, gem, gem_layout.pieces()),
                                                      row.get("drop"), row.get("add"))
        out.append({"id": ident, "gem": row["gem"], "piece": row.get("piece"), "space": row.get("space"), "also": list(row.get("also") or ()),
                    "plug": plug_parts(plug_openings((gem or {}).get("doors"), row.get("plug")), (gem or {}).get("size") or row.get("size") or (1.0, 1.0))
                    if row.get("plug") else [], "rooms": rooms,
                    "cells": [(int(c[0]), int(c[1])) for c in cells] if listed else None, "span": span, "turn": 0.0 if turn_auto else float(row.get("turn", 0.0)),
                    "cells_given": [tuple(c) for c in cells] if listed else None, "replaces": list(row.get("replaces") or ()),
                    "doors": open_doors((gem or {}).get("doors"), plug_openings((gem or {}).get("doors"), row.get("plug"))),
                    "gate": enclosure.get("gate_side"), "parts": listed_parts,
                    "enclosure": {k: v for k, v in enclosure.items() if k != "gate_side"},
                    "base": row.get("base", "pad"), "share": row.get("share", "auto"), "size": (float(size[0]), float(size[1])),
                    "floor": float((gem or {}).get("floor", 0.0)), "sink": float((gem or {}).get("sink", 0.0)) if row.get("base") == "sunk" else 0.0,
                    "model_height": float((gem or {}).get("model_height", 0.0))})
        if isinstance(row.get("curtain"), dict):
            out[-1]["curtain"] = dict(row["curtain"])
        if row.get("settlement"):
            out[-1]["settlement"] = True
        if row.get("seen_only"):
            out[-1]["seen_only"] = True
        if turn_auto:
            out[-1]["turn_auto"] = True
        if "level" in row:
            out[-1]["level"] = row["level"]
        if row.get("waterway"):
            try:
                out[-1]["waterway"] = waterway.resolved(dict(row["waterway"], openings=curtain_walls.ring_openings(row, gem_layout.pieces())), id_of)
            except KeyError as missing:
                refused.append((ident, f"unmapped waterway room {missing}"))
                out.pop()
                continue
        if row.get("ditch"):
            ditch = earthworks_spec.outside_ditch(row, works)
            if ditch is None:
                refused.append((ident, "ditch names no side and %s has no dike along its sides" % row.get("space")))
                out.pop()
                continue
            out[-1]["ditch"] = ditch
        told = row.get("told") if row.get("told") is not None else (gem or {}).get("told")
        out[-1].update(scale=1.0 if row.get("scale", "auto" if size_auto else None) in (None, "auto") else float(row["scale"]),
                       told=float(told) if told else None, offset=tuple(float(v) for v in row.get("offset") or (0.0, 0.0)),
                       hints={k: row[k] for k in ("keep_clear", "lane_width", "drop", "add") if row.get(k)}, hint_faults=hint_faults, **bed_outline.given(row))
        if row.get("scale") == "auto" or size_auto and row.get("scale") in (None, "auto"):
            out[-1]["scale_auto"] = True
        if size_auto:
            out[-1]["size_auto"] = True
        if table:
            out[-1]["exits"] = table
            own = leaves_of(table, solve_turn(out[-1]) if turn_auto else out[-1]["turn"], out[-1]["doors"], gem)
            held = {(leaf["room"], leaf["direction"]) for leaf in own}
            out[-1]["leaves"] = own + [leaf for leaf in part_leaves(table, listed_parts, pieces, solve_turn(out[-1]) if turn_auto else row.get("turn", 0.0))
                                       if (leaf["room"], leaf["direction"]) not in held]
    return out, refused


# =============================================================================================================================
# The floor socket: a model on a room's own floor (no bed, no land; the design note's 2.6)
# =============================================================================================================================
FLOOR_CLEAR = 0.5       # units a walked way's line keeps off a floor model that has no door on that side


def floor_turn(gem, ways):
    """`turn: auto` of a floor model: solve_turn() on the room's compass ways as its sides; 0 for a model with no doors."""
    letters = {name: letter for letter, name in SIDE_NAME.items()}
    return solve_turn({"doors": gem.get("doors"), "exits": [{"side": letters[d]} for d in ways]})


def cells_under(at, box):
    spans = [range(int((at[a] - box[a] + CELL / 2.0 + 1e-6) // CELL), int((at[a] + box[a] + CELL / 2.0 - 1e-6) // CELL) + 1) for a in (0, 1)]
    return [(e, n) for e in spans[0] for n in spans[1]]


def floor_row(row, id_of, pieces, map_rooms):
    from bake.sockets import socket_fit
    out = {"id": str(row.get("id")), "gem": row.get("gem"), "piece": row.get("piece"), "socket": "floor", "rooms": {}, "laid": False, "drawn": False,
           "fails": [], "reason": ""}
    if row.get("is_way"):
        out["is_way"] = row["is_way"]
    fails = out["fails"]
    places = row.get("rooms") or {}
    for key, place in places.items():
        if key not in id_of or id_of[key] not in map_rooms:
            fails.append(socket_fit.fault("R7", key, "not a room of the map"))
        else:
            out["rooms"][id_of[key]] = place
    if len(places) != 1 or any(p != "on" for p in places.values()):
        fails.append(socket_fit.fault("R7", next(iter(out["rooms"]), None), "a floor socket names exactly one room, `on`: it stands on that room's floor"))
    if row.get("floor_of"):
        out["floor_of"] = sorted({id_of[key] for key in row["floor_of"] if key in id_of and id_of[key] in map_rooms})
        fails.extend(socket_fit.fault("R7", key, "`floor_of` names no room of the map") for key in row["floor_of"] if key not in id_of or id_of[key] not in map_rooms)
    gem = pieces.get(row.get("piece")) if row.get("piece") else None
    if row.get("piece") and gem is None:
        fails.append(socket_fit.fault("R7", None, "piece %s has no gem block (tools/meshy_kit/install.py)" % row["piece"]))
    size = (gem or {}).get("size") or row.get("size")
    if not isinstance(size, (list, tuple)):
        fails.append(socket_fit.fault("R7", None, "a floor socket needs a measured size (the piece's gem block, or the row's [width, depth])"))
    if fails:
        out["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in fails)
        return out
    room = next(iter(out["rooms"]))
    m = map_rooms[room]
    walked = [(d, flags) for d, targets, flags in m["exits"] if d in ditch_spec.BEARING and targets and exit_rule.is_exit(flags)]
    told = row.get("told") if row.get("told") is not None else (gem or {}).get("told")
    k = float(row["scale"]) if _number(row.get("scale")) else (float(told) / max(size) if told else 1.0)
    turn = floor_turn(gem or {}, [d for d, _f in walked]) if row.get("turn") == "auto" else float(row.get("turn", 0.0))
    at = [float(v) for v in row.get("at") or (0.0, 0.0)]
    _half, grown = bed_half((size[0] * k, size[1] * k), turn)
    box = (grown[0] - BORDER, grown[1] - BORDER)
    out.update(at=at, turn=turn, scale=k, size=[float(size[0]), float(size[1])],
               sink=float((gem or {}).get("sink", 0.0)) if row.get("base") == "sunk" else 0.0)
    if row.get("over"):
        named = {id_of[key] for key in row["over"] if key in id_of and id_of[key] in map_rooms}
        out["over"] = sorted(named)
        for key in row["over"]:
            if key not in id_of or id_of[key] not in map_rooms:
                fails.append(socket_fit.fault("R7", key, "not a room of the map"))
        reached = cells_under(at, box)
        past = {(east, north) for east, north in row.get("past") or ()}
        if past and (0, 0) not in reached:
            fails.append(socket_fit.fault("R2", room, "a model with `past` stands over its own room's cell, and this one does not reach it"))
        for step_east, step_north in sorted(past.difference(reached)):
            fails.append(socket_fit.fault("R2", room, "`past` names the cell %d east and %d north of the room's, which the model does not reach" % (
                step_east, step_north)))
        for step_east, step_north in reached:
            x, y, z = m["x"] + step_east, m["y"] + step_north, m["z"]
            if (step_east, step_north) in past:
                if any((r["x"], r["y"], r["z"]) == (x, y, z) for r in map_rooms.values()):
                    fails.append(socket_fit.fault("R2", room, "`past` names the cell %d east and %d north of the room's, which holds a room" % (
                        step_east, step_north)))
            elif (step_east, step_north) != (0, 0) and not any((map_rooms[i]["x"], map_rooms[i]["y"], map_rooms[i]["z"]) == (x, y, z) for i in named):
                fails.append(socket_fit.fault("R2", room, "the model reaches the cell %d east and %d north of the room's, which `over` does not name" % (
                    step_east, step_north)))
    else:
        for axis, name in enumerate(("east-west", "north-south")):
            if abs(at[axis]) + box[axis] > CELL / 2.0 + 1e-6:
                fails.append(socket_fit.fault("R2", room, "the model reaches %.2f %s of the room's middle, its cell %.1f" % (
                    abs(at[axis]) + box[axis], name, CELL / 2.0)))
    doors = [socket_fit.turned(door_bearing(d), turn) for d in (gem or {}).get("doors") or ()]
    for direction, _flags in walked:
        if socket_fit.stays_wall([[room, d] for d in m.get("hidden", ())], room, direction):
            continue
        if any(socket_fit.apart(ditch_spec.BEARING[direction], d) <= socket_fit.DOOR_SPREAD for d in doors):
            continue
        along, across = (0, 1) if direction in ("east", "west") else (1, 0)
        sign = 1.0 if direction in ("east", "north") else -1.0
        facing_back = (ditch_spec.BEARING[direction] + 180.0) % 360.0
        if sign * at[along] >= box[along] and any(socket_fit.apart(facing_back, d) <= socket_fit.DOOR_SPREAD for d in doors):
            continue
        if abs(at[across]) < box[across] + FLOOR_CLEAR and sign * at[along] + box[along] > 0.0:
            fails.append(socket_fit.fault("R5", room, "the way %s runs into the model: move its `at` off that line, or a door of the model on that side" % direction))
    if fails:
        out["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in fails)
    else:
        out.update(laid=True, drawn=True)
    return out


def floor_rows(rows, id_of, pieces, map_rooms):
    """floor_row() of every `socket: floor` row of `rows`."""
    return [floor_row(row, id_of, pieces, map_rooms) for row in rows if row.get("socket") == "floor"]


def lift_of(socket, place):
    """How far a room of `place` stands over its socket's bed: ATOP, the gem's floor over its base (less what a sunk base lets into the bed),
    at the gem's scale; ON it, the door's `sill` (sill_of(): the room's floor is the threshold, the bed that much under it); else 0."""
    if place == "atop":
        return (socket["floor"] - socket["sink"]) * socket.get("scale", 1.0)
    return float(socket.get("sill") or 0.0) * socket.get("scale", 1.0) if place == "on" else 0.0


# =============================================================================================================================
# The bed in the surface
# =============================================================================================================================
def bed_id(gem):
    """The id of an AWAY gem's own bed plate (FEAT.349, after the bridges' precedent): a numeric string as every plate's (ids sort with key=int,
    surface_corridors.corridor() hashes int(a) * 31 + int(b)), negative so it never meets a room's, stable per gem id."""
    return str(-(zlib.crc32(str(gem).encode("utf-8")) % 2 ** 31) - 1)


SIDE_NAME = {"N": "north", "E": "east", "S": "south", "W": "west"}


def placement(s, rooms, has):
    """(members, away, centre, half, box, share) of a resolved socket: its rooms on or atop the gem and AWAY from it among `has` (the rooms with
    a plate), the bed's centre (cells), half extents (units, the gem's own frame) and box on the grid (units), its share; None for no room."""
    members = sorted((i for i, place in s["rooms"].items() if place in ("on", "atop") and i in has), key=int)
    away = sorted((i for i, place in s["rooms"].items() if place == "away" and i in has), key=int)
    carriers = members or away
    if not carriers:
        return None
    if s["cells"] is not None:
        cx = sum(c[0] for c in s["cells"]) / len(s["cells"])
        cy = sum(c[1] for c in s["cells"]) / len(s["cells"])
    else:
        cx = sum(rooms[i]["cx"] for i in carriers) / len(carriers)
        cy = sum(rooms[i]["cy"] for i in carriers) / len(carriers)
    ox, oy = s.get("offset", (0.0, 0.0))           # S3: the bed's `offset` [east, north] units inside its cells (a hint)
    cx, cy = cx + ox / CELL, cy + oy / CELL
    share = share_of(s["share"], [rooms[i]["cls"] for i in carriers])
    s["r10"] = solve(s, rooms, share)
    k = s.get("scale", 1.0)
    half, box = bed_half((s["size"][0] * k, s["size"][1] * k), s["turn"])
    return members, away, (cx, cy), half, box, share


def entered_sides(sockets, rooms, rivers=()):
    """{(room, letter)} the sides of rooms named in a fitting gem's exit table (FEAT.349): the gem draws the way in there, so the side leaves
    the surface's portal sides (C.portal_sides: no narrowed plate, no door face, no door box in the planes). Run before the plates, on pre()."""
    from bake.sockets import socket_fit
    out = set()
    for s in sockets:
        put = placement(s, rooms, rooms) if s.get("exits") and not socket_fit.unplated(s, rooms) else None
        if put is None or socket_fit.pre(s, rooms, put[2], put[4], put[5], rivers):
            continue
        out |= {(str(e["room"]), e["direction"][0]) for e in s["exits"] if e["direction"] in ditch_spec.BEARING}
    return out


def door_point(s, half, centre, side, offset):
    """An approach's door point on the bed's edge (FEAT.349; until S3 measures the doors): `side` east, north, west or south of the gem's own
    frame, `offset` units along it from its middle (east on a north or south side, north on an east or west one), kept off the rounded corners.
    Returns ((x, y) cells, the outward normal (east, north)) in the world, turned by the gem's `turn`."""
    hx, hy = half
    if side in ("east", "west"):
        o = max(-(hy - ROUND), min(hy - ROUND, offset))
        gx, gy, nx, ny = (hx, o, 1.0, 0.0) if side == "east" else (-hx, o, -1.0, 0.0)
    else:
        o = max(-(hx - ROUND), min(hx - ROUND, offset))
        gx, gy, nx, ny = (o, hy, 0.0, 1.0) if side == "north" else (o, -hy, 0.0, -1.0)
    a = math.radians(s["turn"])
    c, sn = math.cos(a), math.sin(a)
    point = (centre[0] + (c * gx - sn * gy) / CELL, centre[1] + (sn * gx + c * gy) / CELL)
    normal = (c * nx - sn * ny, sn * nx + c * ny)
    if s.get("bed_cells"):
        point = bed_outline.threshold(s["bed_cells"], point, normal)
    return point, normal


def measured_at(s, side):
    """The offset (units of the model at its installed size, along `side` of the gem's own frame as door_point() reads it) of the model's
    measured door on that side: its gem block's `doors` entry {bearing, at, ...} whose bearing is the side's (within the door spread), the
    widest when several; None where the block names no door there or gives only bearings. The way in then ends where the model's opening
    really is, not at the side's middle (the user, 2026-11-22: the exits "a bit off" at the gem places)."""
    from bake.sockets import socket_fit
    bearing = ditch_spec.BEARING[side]
    found = [d for d in s.get("doors") or () if isinstance(d, dict) and isinstance(d.get("at"), (int, float))
             and socket_fit.apart(float(d["bearing"]), bearing) <= socket_fit.DOOR_SPREAD]
    if not found:
        return None
    return float(max(found, key=lambda d: float(d.get("width", 0.0)))["at"])


def approaches(s, rooms, away, centre, half, gates):
    """[{"room", "direction" (the world side the way arrives at, a compass word), "climb", "side" (the gem's own), "at" (x, y) cells, "out"}] one
    per room AWAY from the gem (FEAT.349): the side from its exit table entry (`side`, N/E/S/W in the world; a `top`/`bottom` way or a row with
    no table: the side toward the room), the door point on the bed's edge at the enclosure's gate toward the room, else at the entry's `at`,
    else at the model's measured door on that side (measured_at()), else the side's middle (door_point()). A way up or down, or a CLIMB exit, is climbed."""
    from bake.sockets import socket_fit
    out = []
    for i in away:
        entry = next((e for e in s.get("exits") or () if str(e["room"]) == i), None)
        if entry is not None and entry.get("side") in SIDE_NAME:
            world = SIDE_NAME[entry["side"]]
        else:
            dx, dy = rooms[i]["cx"] - centre[0], rooms[i]["cy"] - centre[1]
            world = ("east" if dx > 0 else "west") if abs(dx) > abs(dy) else ("north" if dy > 0 else "south")
        climb = entry is not None and (entry["direction"] in ("up", "down") or any(
            d == entry["direction"] and "CLIMB" in flags for d, _ts, flags in rooms[i]["exits"]))
        gate = next((g for g in gates if g["room"] == i), None)
        if gate is not None:
            side, offset = gate["side"], gate["offset"] * s.get("scale", 1.0)
        else:
            own = (ditch_spec.BEARING[world] - s["turn"]) % 360.0
            side = min(ditch_spec.BEARING, key=lambda k: socket_fit.apart(ditch_spec.BEARING[k], own))
            at = entry.get("at") if entry is not None else None
            if not isinstance(at, (int, float)) or isinstance(at, bool):
                at = measured_at(s, side)       # the model's own door on that side (its gem block's `doors`, measured), else the middle
            offset = float(at) * s.get("scale", 1.0) if isinstance(at, (int, float)) and not isinstance(at, bool) else 0.0
        point, normal = door_point(s, half, centre, side, offset)
        out.append({"room": i, "direction": world, "climb": bool(climb), "side": side, "at": [round(point[0], 4), round(point[1], 4)],
                    "out": [round(normal[0], 6), round(normal[1], 6)]})
    return out


def bed_room(s, bid, rooms, away, centre, span, level, ways):
    first = next((str(e["room"]) for e in s.get("exits") or () if e.get("main") and str(e["room"]) in rooms), away[0])
    if s["cells"] is not None:
        xs, ys = [c[0] for c in s["cells"]], [c[1] for c in s["cells"]]
        rect = (min(xs) - 0.5, min(ys) - 0.5, float(max(xs) - min(xs) + 1), float(max(ys) - min(ys) + 1))
    else:
        rect = (centre[0] - span[0] / 2.0, centre[1] - span[1] / 2.0, float(span[0]), float(span[1]))
    cls = rooms[first]["cls"] if rooms[first]["cls"] != "water" else "field"
    terrain = rooms[first].get("terrain") or "FIELD"
    if CLASS_OF.get(terrain) == "water":
        terrain = "FIELD"
    return {"id": bid, "name": "the bed of %s" % s["id"], "terrain": terrain, "desc": "", "cls": cls, "rect": rect, "f": level,
            "w": rect[2] * CELL, "h": rect[3] * CELL, "cx": centre[0], "cy": centre[1], "sides": "FFFF", "words": False, "realised": False,
            "exits": [(w["direction"], [w["room"]], ["EXIT", "CLIMB"] if w["climb"] else ["EXIT"]) for w in ways], "kind": "bed",
            "socket": s["id"], "main": first}


def lay(rooms, plate_by_id, sockets, rivers=(), undo=None, beds=None, pt_of=None):
    """Lays each socket's bed into the plates (in place) and returns its row for surface.json `sockets`. `rooms` the surface's rooms ({id: {"f",
    "cx", "cy", "rect", "cls", "exits"}}), `plate_by_id` their plates, `sockets` resolve()'s, `rivers` [[(x, y) cells]] (the fit check's R3).
    A socket's rooms ON or ATOP the gem take a "socket" plate at the bed's level (flat, its outline the bed: plate_sd()); a socket with none,
    in cells beside the room(s) AWAY from it, gets a bed of its own (FEAT.349): a pseudo room in `beds` (bed_room(), id bed_id()) and its socket
    plate in `plate_by_id` (bed_plate(); `pt_of` the surface's cells to points, None outside a surface), at away_level(): the
    height solve's place for its node, else the LOWEST walked compass way in (the bed cut, never filled above a way); the entering rooms keep their plates and floors, each walks to its
    door point (`approaches`, the corridors' ends) and a higher one comes down by the stairs (socket_fit.stairs()) or is climbed.
    A socket that fails the fit check (socket_fit.pre()) or has no way to place it is not laid; its row says why (`laid` and `drawn` false,
    `fails` [{rule, room, detail}], `reason`). A laid row lists its compass ways in (`ways_in` [[outside room, member or bed]]) for the stairs
    (socket_fit.stairs()) and the final land's check (socket_fit.post()). `undo` (a dict, filled): {row id: what the bed changed} for unlay()."""
    from bake.sockets import socket_fit
    beds = {} if beds is None else beds
    floor_of = {i: r["f"] for i, r in rooms.items()}
    socket_rooms = {i for s in sockets for i in s["rooms"]}
    out = []
    for s in sockets:
        row = {"id": s["id"], "gem": s["gem"], "piece": s["piece"], "space": s["space"], "rooms": {i: s["rooms"][i] for i in sorted(s["rooms"], key=int)},
               "turn": s["turn"], "base": s["base"], "sink": s["sink"], "floor": s["floor"], "laid": False, "drawn": False, "reason": "",
               "fails": [], "stairs": [], "parts": s.get("parts", []), "replaces": s.get("replaces", []), "size": list(s["size"]),
               "fallback": socket_fit.fallback()}
        if s["cells"] is not None:
            row["cells"] = [list(c) for c in s["cells"]]
        if s.get("waterway"):
            row["waterway"] = s["waterway"]
        if s.get("plug"):
            row["plug"] = [dict(pl) for pl in s["plug"]]      # the pieces the game stands in the model's unused openings (GemStand.stand_plugs())
        if s.get("ditch"):
            row["ditch"] = dict(s["ditch"])         # (socket_fit.hold_beds() digs it, held_box() leaves it out of post()'s reading)
        if s.get("also"):
            row["also"] = list(s["also"])           # the other spaces whose outside this gem is (one model over two places: Fornost)
        if isinstance(s.get("curtain"), dict):
            row["curtain"] = dict(s["curtain"])
        if s.get("settlement"):
            row["settlement"] = True
        if s.get("leaves"):
            row["leaves"] = [dict(leaf) for leaf in s["leaves"]]
        out.append(row)
        row["fails"] = socket_fit.unplated(s, plate_by_id)
        if row["fails"]:
            row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
            continue
        put = placement(s, rooms, plate_by_id)
        if put is None:
            row["fails"] = socket_fit.places(s)
            row["reason"] = "none of its rooms has a plate" if not row["fails"] else "the fit check: " + "; ".join(
                "%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
            continue
        members, away, (cx, cy), half, box, share = put
        row.update(centre=[round(cx, 3), round(cy, 3)], half=[round(half[0], 3), round(half[1], 3)], share=share, turn=s["turn"],
                   size=list(s["size"]), scale=s.get("scale", 1.0), **bed_outline.row_fields(s, (cx, cy), box, CELL))
        if s.get("told"):
            row["told"] = s["told"]
        row["fails"] = socket_fit.pre(s, rooms, (cx, cy), box, share, rivers)
        if row["fails"]:
            row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
            continue
        if s.get("waterway"):
            bad = waterway.course_faults(row, rooms)
            if bad:
                row["fails"] = [socket_fit.fault("R8", room, detail) for room, detail in bad]
                row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                continue
        sill, why = sill_of(s)
        if why:
            row["fails"] = [socket_fit.fault("R14", (members or away)[0], why)]
            row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
            continue
        s.pop("sill", None)
        if sill > 0.0:
            s["sill"] = sill            # (lift_of() reads it; a row without a sill carries no key, so its record stays as it was)
        entered = [] if s.get("seen_only") else away
        gates = gates_of(s, rooms, (cx, cy), entered) if s.get("enclosure") and not members else []
        if members:
            lift = {i: lift_of(s, s["rooms"][i]) for i in members}
            ways = ways_in(members, rooms, floor_of, inside=socket_rooms, lift=lift)
            whole = len(members) == 1 and rooms[members[0]]["rect"][2] >= 1.0 - 1e-6 and rooms[members[0]]["rect"][3] >= 1.0 - 1e-6
            # the members' own solved floors (the readings are in them; the user, 2026-11-22), less their lift: ways climb to it
            level = bed_level([], [floor_of[i] - lift[i] for i in members], keep_own=whole)
            source = "rooms"
        else:
            bid = bed_id(s["id"])
            walks = approaches(s, rooms, entered, (cx, cy), half, gates)
            if s.get("waterway"):
                bad = waterway.approach_faults(s.get("exits"), rooms, walks)
                if bad:
                    row["fails"] = [socket_fit.fault("R8", room, detail) for room, detail in bad]
                    row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                    continue
            ways = [(floor_of[w["room"]], w["room"], bid, w["direction"], w["climb"]) for w in walks]
            level, source = away_level(s, [w[0] for w in ways if not w[4]] or [w[0] for w in ways])
            if sill > 0.0:
                # the threshold on the way's floor: the bed under the way in (the `main` one, else the lowest walked) by the sill at the scale
                walked = [w for w in ways if not w[4]] or ways
                way = next((w for w in walked if any(e.get("main") and str(e["room"]) == w[1] for e in s.get("exits") or ())), None) \
                    or min(walked, key=lambda w: w[0])
                level, source = way[0] - sill * s.get("scale", 1.0), "sill"
                row["sill_way"] = way[1]
            if s.get("level") == "way":
                # the main way's floor: its story floor until the room planes are solved, then its final one (socket_fit.pads_follow_ways())
                walked = [w for w in ways if not w[4]] or ways
                floor = float(s.get("way_floor", main_way_floor(s, walked)))
                level, source = floor - sill * s.get("scale", 1.0), "way"
                row.update(by_way=True, way_room=main_way_room(s, walked))
                if sill > 0.0:
                    row["sill_way"] = row["way_room"]
                    floor_of = dict(floor_of, **{row["way_room"]: floor})
        if _number(s.get("level")):
            level, source = float(s["level"]), "hand"
        level = float(np.float16(level))
        row["level_source"] = source
        if sill > 0.0:
            row.setdefault("sill_way", members[0] if members else None)
            row.update(sill=sill, threshold=round(level + sill * s.get("scale", 1.0), 3))
            row["fails"] = socket_fit.threshold_faults(row, floor_of)
            if row["fails"]:
                row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                continue
        if s["base"] == "set_in":
            row["fails"], plan = socket_fit.set_in_plan(s, rooms, (cx, cy), rivers, sockets)
            if row["fails"]:
                row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                continue
            row["set_in"] = plan
        row["ways"] = len(ways)
        if members:
            # the compass ways walked in (R6: the corridors' stairs and the final land); a way up, down or climbed climbs by the storey step
            def climbed(t, u):
                return any(u in ts and "CLIMB" in flags for _d, ts, flags in rooms[t]["exits"]) or \
                    any(t in ts and "CLIMB" in flags for _d, ts, flags in rooms[u]["exits"])
            row["ways_in"] = [list(p) for p in sorted({(w[1], w[2]) for w in ways if w[3] in ditch_spec.BEARING and not climbed(w[1], w[2])},
                                                      key=lambda p: (int(p[0]), int(p[1])))]
        else:
            row["ways_in"] = [[w[1], w[2]] for w in sorted(ways, key=lambda w: int(w[1])) if not w[4]]
            row["climbs"] = [[w[1], w[2]] for w in sorted(ways, key=lambda w: int(w[1])) if w[4]]
        if members and s.get("enclosure"):
            gates = gates_of(s, rooms, (cx, cy), sorted({w[1] for w in ways}, key=int))
        hints = s.get("hints") or {}
        if s.get("parts") and gem_layout.wanted(s["parts"], hints):
            # S3: the parts placed by the kit layout, once, here (the game stands what the row says)
            main = next((str(e["room"]) for e in s.get("exits") or () if e.get("main")), None)
            front = next((g["side"] for g in gates if g["room"] == main), None)
            laid_out = gem_layout.lay_parts(s["id"], s["size"], gates, front, s["parts"], hints)
            row["parts"], row["dropped"] = laid_out["parts"], laid_out["dropped"]
            if laid_out["faults"]:
                row["fails"] = [socket_fit.fault("R12", None, "hint %(hint)s %(part)s: %(detail)s" % f) for f in laid_out["faults"]]
                row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                continue
        if s.get("enclosure"):
            row["enclosure"] = dict(s["enclosure"], gates=gates)
        if s.get("settlement"):
            row["enclosure"].update(socket_fit.hedge_line(row))
            row["fails"] = socket_fit.settlement_faults(row, gem_layout.pieces())
            if row["fails"]:
                row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
                continue
        if undo is not None:
            undo[s["id"]] = {i: (dict(plate_by_id[i]), rooms[i]["f"]) for i in members}
        if members:
            for i in members:
                p = plate_by_id[i]
                p.update(kind="socket", f=level, tilt=(0.0, 0.0), half=half, turn=s["turn"], socket=s["id"],
                         off=((cx - rooms[i]["cx"]) * CELL, (cy - rooms[i]["cy"]) * CELL))
                p["reach"] = max(p["reach"], socket_reach(p))
                rooms[i]["f"] = float(np.float16(level + lift[i]))     # the room's floor: on the bed, or atop the gem (the ways meet it there)
            row["floors"] = {i: rooms[i]["f"] for i in members}
        else:
            beds[bid] = bed_room(s, bid, rooms, away, (cx, cy), s["span"], level, walks)
            if s.get("level") == "way":
                beds[bid]["by_way"] = True      # the pad follows its way in and is no weight on the rooms round it (tools/room_planes.py)
            plate_by_id[bid] = bed_outline.with_notches(bed_plate(beds[bid], s["id"], half, s["turn"], pt_of), row)
            row.update(floors={}, carrier=beds[bid]["main"], bed=bid, approaches=walks)
            if undo is not None:
                undo[s["id"]]["bed"] = bid
        row.update(level=level, laid=True, drawn=True)
    return out


def unlay(rows, rooms, plate_by_id, undo, beds=None, pairs=None):
    """A gem the surface's fit check failed after its bed was laid (socket_fit.stairs()), where a failed gem keeps the place's old drawing
    (socket_fit.FAILED_KEEPS_OLD): its bed taken out again, the plates and floors of its rooms as lay() found them (`undo`, lay()'s), an AWAY
    gem's own bed plate, its record (`beds`) and its walked pairs (`pairs`, walked_pairs()'s) removed, the row `laid` false. Returns the rooms
    put back (their corridors are the caller's to lay again; the caller drops the corridors of the pairs removed)."""
    from bake.sockets import socket_fit
    back = set()
    if not socket_fit.FAILED_KEEPS_OLD:
        return back
    for row in rows:
        if not row.get("laid") or row.get("drawn", True) or row["id"] not in undo:
            continue
        kept = undo.pop(row["id"])
        bid = kept.pop("bed", None)
        for i, (plate, floor) in kept.items():
            plate_by_id[i].clear()
            plate_by_id[i].update(plate)
            rooms[i]["f"] = floor
            back.add(i)
        if bid is not None:
            plate_by_id.pop(bid, None)
            (beds if beds is not None else {}).pop(bid, None)
            for key in [k for k in (pairs or {}) if bid in k]:
                pairs.pop(key)
        row.update(laid=False, stairs=[], climbs=[], floors={})
        row.pop("carrier", None)
        row["reason"] = "the fit check: " + "; ".join("%(rule)s %(room)s %(detail)s" % f for f in row["fails"])
    return back


GATE_KEEP_OFF = 7.25     # units from a ring side's end to the most a gate's middle stands: the ring's inset 0.3, its corner piece 4.0, half the
                         # Dunlending gate 2.95 (src/runtime/rooms/palisade_ring.gd INSET, CORNER reach; Settlements.RING_GATE_DUNLAND width)


def gates_of(s, rooms, centre, outside):
    """The gates of a gem's enclosure (a palisade ring, decided once here: the game builds it from the row, PalisadeRing.stand_row()): one on
    the ring's side toward each room `outside` it is entered from (`side` in the gem's own frame, before its `turn`), `offset` units along that
    side from its middle (east for a north or south side, north for an east or west side), kept off the ring's corners."""
    a = math.radians(-s["turn"])
    c, sn = math.cos(a), math.sin(a)
    k = s.get("scale", 1.0)          # (the gem's own frame is its unscaled size: the game scales it as a whole)
    out = []
    for t in outside:
        dx, dy = (rooms[t]["cx"] - centre[0]) * CELL / k, (rooms[t]["cy"] - centre[1]) * CELL / k
        x, y = c * dx - sn * dy, sn * dx + c * dy
        side = ("east" if x > 0 else "west") if abs(x) > abs(y) else ("north" if y > 0 else "south")
        along = y if side in ("east", "west") else x
        reach = max(0.0, s["size"][1 if side in ("east", "west") else 0] / 2.0 - GATE_KEEP_OFF)
        gate = {"side": side, "offset": round(max(-reach, min(reach, along)), 3), "room": t}
        if not any(g["side"] == side and abs(g["offset"] - gate["offset"]) < CELL / 2 for g in out):
            out.append(gate)
    return out


def socket_sd(p, dx, dy):
    """The signed distance (units, <= 0 inside) of a socket plate's bed at offsets (east, north) from its room's middle: a rect of the bed's
    half extents round the socket's centre (`off` from the room's middle), turned by `turn` degrees (counter clockwise), corners rounded
    by ROUND."""
    ox, oy = p.get("off", (0.0, 0.0))
    a = math.radians(p.get("turn", 0.0))
    c, s = math.cos(a), math.sin(a)
    ux, uy = dx - ox, dy - oy
    rx, ry = c * ux + s * uy, -s * ux + c * uy
    hx, hy = p["half"]
    qx, qy = np.abs(rx) - (hx - ROUND), np.abs(ry) - (hy - ROUND)
    return bed_outline.carve(p, dx, dy, np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - ROUND, CELL)


def socket_reach(p):
    """How far from its room's middle a socket plate reaches (units): the bed's far corner."""
    ox, oy = p.get("off", (0.0, 0.0))
    return math.hypot(ox, oy) + math.hypot(p["half"][0], p["half"][1]) + 2.0


def bed_plate(b, socket, half, turn, at=None):
    """The plate of an AWAY gem's own bed (FEAT.349; `b` socket_bed.bed_room()'s record), shaped like bridge_plate(): a "socket" plate, flat at
    the bed's level, its outline the bed (socket_bed.socket_sd(), `off` 0: centred on its record), no stand radii of a room. `at` the cells'
    points (ctx.pt_of; None outside a surface: no ci, cj)."""
    ci, cj = at(b["cx"], b["cy"]) if at is not None else (None, None)
    least = float(min(half))
    p = {"order": 0, "id": b["id"], "name": b["name"], "cls": b["cls"], "f": b["f"], "ci": ci, "cj": cj, "cx": b["cx"], "cy": b["cy"], "w": b["w"],
         "h": b["h"], "cap": float(math.hypot(*half)), "radii0": [least] * 8, "radii": [least] * 8, "tilt": (0.0, 0.0), "phase": (0.0, 0.0),
         "rects": [], "clip": (99.0,) * 4, "least": least, "stair": [], "edge": [], "fits": [], "nb": [], "kind": "socket", "half": tuple(half),
         "turn": float(turn), "off": (0.0, 0.0), "socket": socket}
    p["reach"] = socket_reach(p)
    return p
