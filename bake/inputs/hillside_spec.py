"""The `hillside` a hand states on a space (data/overlays/layout_hand.json `spaces`): the bake's one reader of it, and the one height the
town's ground has at a point. Heights are metres over the floor of the storey it names, places are cells of the space's frame, x east and
y north, a cell's middle at its number: `lines` run south to north, each at its own x, straight between their points and straight from one
line to the next, the outermost lines and points holding past their ends; `area` [west, south, east, north] is where the town's land takes
it; `rooms` stand on it; `ramps` {room: [[y, height]]} hold a floor of their own over it; `over` are the rooms the ground runs on under.
`stairs` {room: stair} says which of `rooms` falls by built steps: `flights` [{from, to, treads}] and level `landings` [{from, to}] run
from x to x without a break, `stair`, `kerb` and `road` are strips [south, north] across the way, `material` is the treads' stone
(a row of data/house_kit/materials.json). The ground under it stays the straight slope of the lines; the client draws the treads."""
from __future__ import annotations

import itertools
import json
import math
import os

import numpy as np

from bake.shared import grid, hand_layer_files, keys, mapxml

FIELDS = ("storey", "area", "lines", "rooms", "ramps", "over", "stairs", "groves", "evidence")
STAIR_FIELDS = ("flights", "landings", "stair", "kerb", "road", "material")
RISE = (0.14, 0.18)
GOING = (0.28, 0.45)
LEVEL = 0.001
MATERIALS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "house_kit", "materials.json")
FALL = grid.LEVEL_HEIGHT / 0.5
HIGHEST = 10.0 * grid.LEVEL_HEIGHT
RIDGE_HIGHEST = 40.0 * grid.LEVEL_HEIGHT
FLOORS_MEET = 0.6


def number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def profile_fault(points, highest=HIGHEST):
    if not isinstance(points, list) or len(points) < 2:
        return "fewer than two points"
    if not all(isinstance(point, list) and len(point) == 2 and all(number(value) for value in point) for point in points):
        return "a point that is not [y, height]"
    if any(a[0] >= b[0] for a, b in itertools.pairwise(points)):
        return "points that do not run from south to north"
    if any(abs(point[1]) > highest for point in points):
        return "a height past %.1f" % highest
    return ""


def fault(value):
    """'' where `value` is a hillside the bake reads, else its first fault."""
    if not isinstance(value, dict):
        return "not a table"
    unknown = sorted(str(key) for key in value if key not in FIELDS)
    if unknown:
        return "unknown field %s" % unknown[0]
    if not number(value.get("storey")) or float(value["storey"]) != round(value["storey"]):
        return "storey is not a whole number"
    if not isinstance(value.get("evidence"), str) or not value["evidence"].strip():
        return "no evidence"
    area = value.get("area")
    if not isinstance(area, list) or len(area) != 4 or not all(number(edge) for edge in area) or area[0] >= area[2] or area[1] >= area[3]:
        return "area is not [west, south, east, north]"
    lines = value.get("lines")
    if not isinstance(lines, list) or not lines:
        return "no lines"
    for line in lines:
        if not isinstance(line, dict) or set(line) != {"x", "points"} or not number(line["x"]):
            return "a line without its x and points"
        wrong = profile_fault(line["points"], RIDGE_HIGHEST)
        if wrong:
            return "the line at %s has %s" % (line["x"], wrong)
    if any(a["x"] >= b["x"] for a, b in itertools.pairwise(lines)):
        return "lines that do not run from west to east"
    groves = value.get("groves", [])
    if not isinstance(groves, list) or not all(isinstance(row, list) and len(row) == 5 and all(number(v) for v in row[:4])
                                               and min(row[2:4]) > 0 and row[4] in ("oak", "pine", "beech") for row in groves):
        return "invalid hillside grove"
    named = [value.get("rooms"), list(value.get("ramps") or {}), value.get("over", [])]
    if not isinstance(value.get("ramps", {}), dict) or not named[0] or not all(isinstance(group, list) for group in named):
        return "rooms, ramps or over do not name rooms"
    said = [key for group in named for key in group]
    if not all(isinstance(key, str) and key for key in said) or len(said) != len(set(said)):
        return "a room named twice or not by its key"
    for key, points in value.get("ramps", {}).items():
        wrong = profile_fault(points)
        if wrong:
            return "the ramp of %s has %s" % (key, wrong)
    stairs = value.get("stairs", {})
    if not isinstance(stairs, dict):
        return "stairs do not name rooms"
    for key, stair in stairs.items():
        wrong = "no hillside room" if key not in value["rooms"] else stair_fault(stair, lines)
        if wrong:
            return "the stair of %s has %s" % (key, wrong)
    return ""


def materials():
    with open(MATERIALS, encoding="utf-8") as handle:
        return frozenset(json.load(handle)["materials"])


def level_at(lines, x, y):
    """The height at (x, y) of the ground the stated `lines` make."""
    return float(np.interp(x, [line["x"] for line in lines], [float(along(line["points"], y)) for line in lines]))


def stair_fault(stair, lines):
    """'' where `stair` is one a room's floor can carry over the stated `lines`, else its first fault."""
    if not isinstance(stair, dict) or set(stair) != set(STAIR_FIELDS):
        return "not exactly %s" % ", ".join(STAIR_FIELDS)
    if stair["material"] not in materials():
        return "a material the house kit has not"
    strips = [stair[name] for name in ("stair", "kerb", "road")]
    if not all(isinstance(strip, list) and len(strip) == 2 and all(number(y) for y in strip) and strip[0] < strip[1] for strip in strips):
        return "a strip that is not [south, north]"
    walk, kerb, road = strips
    if not (walk[1] == kerb[0] and kerb[1] == road[0]) and not (road[1] == kerb[0] and kerb[1] == walk[0]):
        return "a kerb that does not lie between the stair and the road"
    flights, landings = stair["flights"], stair["landings"]
    if not isinstance(flights, list) or not isinstance(landings, list) or not flights:
        return "no flights"
    for part, fields in [*((flight, {"from", "to", "treads"}) for flight in flights), *((rest, {"from", "to"}) for rest in landings)]:
        if not isinstance(part, dict) or set(part) != fields or not number(part["from"]) or not number(part["to"]) or part["from"] >= part["to"]:
            return "a part without its %s" % ", ".join(sorted(fields))
    parts = sorted([*flights, *landings], key=lambda part: part["from"])
    if any(a["to"] != b["from"] for a, b in itertools.pairwise(parts)):
        return "flights and landings that do not follow each other without a break"
    across = sorted({y for strip in strips for y in strip} | {point[0] for line in lines for point in line["points"]})
    across = [y for y in across if min(walk[0], road[0]) <= y <= max(walk[1], road[1])]
    stated = {float(line["x"]) for line in lines}
    falls = []
    for part in parts:
        flight = "treads" in part
        within = sorted(x for x in stated if part["from"] < x < part["to"])
        ends = [level_at(lines, part["from"], across[0]), level_at(lines, part["to"], across[0])]
        for x in [part["from"], *within, part["to"]]:
            if any(abs(level_at(lines, x, y) - level_at(lines, x, across[0])) > LEVEL for y in across):
                return "a floor that is not level across the way at x %s" % x
        if not flight:
            if any(abs(level_at(lines, x, across[0]) - ends[0]) > LEVEL for x in [*within, part["to"]]):
                return "a landing that is not level at x %s" % part["from"]
            continue
        if part["from"] not in stated or part["to"] not in stated or within:
            return "a flight at x %s that does not lie on one straight stretch between two stated lines" % part["from"]
        # the layer loader reads every number as a float, so 14.0 is fourteen treads
        if not number(part["treads"]) or part["treads"] != int(part["treads"]) or part["treads"] < 1:
            return "a flight without a whole number of treads"
        fall = ends[1] - ends[0]
        rise = abs(fall) / part["treads"]
        going = (part["to"] - part["from"]) * grid.CELL_UNITS / part["treads"]
        if not RISE[0] <= rise <= RISE[1]:
            return "a rise of %.3f at x %s, outside %s to %s" % (rise, part["from"], *RISE)
        if not GOING[0] <= going <= GOING[1]:
            return "a going of %.3f at x %s, outside %s to %s" % (going, part["from"], *GOING)
        falls.append(fall)
    if min(falls) < 0.0 < max(falls):
        return "flights that climb and fall"
    return ""


def along(points, y):
    return np.interp(y, [point[0] for point in points], [point[1] for point in points])


class Hillside:
    def __init__(self, stated, named=lambda key: key):
        self.storey = int(stated["storey"])
        self.area = tuple(float(edge) for edge in stated["area"])
        self.lines = [(float(line["x"]), line["points"]) for line in stated["lines"]]
        self.rooms = frozenset(named(key) for key in stated["rooms"])
        self.ramps = {named(key): points for key, points in stated.get("ramps", {}).items()}
        self.stairs = {named(key): stair for key, stair in stated.get("stairs", {}).items()}
        self.groves = stated.get("groves", [])
        self.over = frozenset(named(key) for key in stated.get("over", ()))

    def stated(self):
        """The statement as this hillside's own values, rooms by the names it was made with: what a key or a made land carries."""
        return {"storey": self.storey, "area": list(self.area), "lines": [{"x": x, "points": points} for x, points in self.lines],
                **({"groves": self.groves} if self.groves else {}), "rooms": sorted(self.rooms), "ramps": self.ramps, "over": sorted(self.over),
                **({"stairs": self.stairs} if self.stairs else {})}

    def holds(self, room):
        return room in self.rooms or room in self.ramps

    def height(self, x, y):
        """The ground's height at the points (x, y), numbers or arrays of one shape."""
        x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
        heights = [along(points, y) for _, points in self.lines]
        out = np.array(heights[0], float)
        for (west, _), (east, _), low, high in zip(self.lines, self.lines[1:], heights, heights[1:], strict=False):
            share = np.clip((x - west) / (east - west), 0.0, 1.0)
            out = np.where(x >= west, low + (high - low) * share, out)
        return out

    def floor(self, room, x, y):
        """The height of the floor of a room that stands on it, at the points (x, y)."""
        return along(self.ramps[room], np.asarray(y, float)) if room in self.ramps else self.height(x, y)

    def fallen(self, x, y):
        """The ground's height past the area: its edge's, falling one storey every half cell, the grade of a town's own land."""
        x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
        west, south, east, north = self.area
        nearest = np.clip(x, west, east), np.clip(y, south, north)
        return self.height(*nearest) - FALL * np.hypot(x - nearest[0], y - nearest[1])

    def inside(self, x, y):
        west, south, east, north = self.area
        return (x >= west) & (x <= east) & (y >= south) & (y <= north)


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its stated hillside} of the hand's layout, {} without the file."""
    path = os.path.join(overlays_dir, hand_layer_files.LAYERS["layout"][0])
    try:
        with open(path, encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces") or {}
    except FileNotFoundError:
        return {}
    return {str(space): entry["hillside"] for space, entry in spaces.items() if isinstance(entry, dict) and entry.get("hillside")}


def on_map(map_path, overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its Hillside} with every room by its id on the map; a room the map has not is refused (ValueError)."""
    stated = read(overlays_dir)
    if not stated:
        return {}
    id_of = keys.room_index({room.id: {"server": room.server} for room in mapxml.rooms_of(map_path)})
    lost = sorted("%s %s" % (space, key) for space, hill in stated.items()
                  for key in [*hill["rooms"], *hill.get("ramps", {}), *hill.get("over", ()), *hill.get("stairs", {})]
                  if key not in id_of)
    if lost:
        raise ValueError("a hillside names no room of the map: %s" % ", ".join(lost))
    return {space: Hillside(hill, id_of.__getitem__) for space, hill in stated.items()}
