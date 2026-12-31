"""The `hillside` a hand states on a space (data/overlays/layout_hand.json `spaces`): the bake's one reader of it, and the one height the
town's ground has at a point. Heights are metres over the floor of the storey it names, places are cells of the space's frame, x east and
y north, a cell's middle at its number: `lines` run south to north, each at its own x, straight between their points and straight from one
line to the next, the outermost lines and points holding past their ends; `area` [west, south, east, north] is where the town's land takes
it; `rooms` stand on it; `ramps` {room: [[y, height]] or lines as `lines` states them} hold a floor of
their own over it, one that falls south to north or one that also turns across; `over` are the rooms the ground runs on under."""
from __future__ import annotations

import itertools
import json
import math
import os

import numpy as np

from bake.shared import grid, hand_layer_files, keys, mapxml

FIELDS = ("storey", "area", "lines", "rooms", "ramps", "over", "groves", "evidence")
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


def sheet(ramp):
    return isinstance(ramp, list) and bool(ramp) and isinstance(ramp[0], dict)


def lines_fault(lines, highest):
    for line in lines:
        if not isinstance(line, dict) or set(line) != {"x", "points"} or not number(line["x"]):
            return "a line without its x and points"
        wrong = profile_fault(line["points"], highest)
        if wrong:
            return "the line at %s has %s" % (line["x"], wrong)
    if any(a["x"] >= b["x"] for a, b in itertools.pairwise(lines)):
        return "lines that do not run from west to east"
    return ""


def ramp_fault(ramp):
    if not sheet(ramp):
        return profile_fault(ramp)
    if len(ramp) < 2:
        return "fewer than two lines"
    return lines_fault(ramp, HIGHEST)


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
    wrong = lines_fault(lines, RIDGE_HIGHEST)
    if wrong:
        return wrong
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
    for key, ramp in value.get("ramps", {}).items():
        wrong = ramp_fault(ramp)
        if wrong:
            return "the ramp of %s has %s" % (key, wrong)
    return ""


def along(points, y):
    return np.interp(y, [point[0] for point in points], [point[1] for point in points])


def across(lines, x, y):
    x, y = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float))
    heights = [along(points, y) for _, points in lines]
    out = np.array(heights[0], float)
    for (west, _), (east, _), low, high in zip(lines, lines[1:], heights, heights[1:], strict=False):
        share = np.clip((x - west) / (east - west), 0.0, 1.0)
        out = np.where(x >= west, low + (high - low) * share, out)
    return out


class Hillside:
    def __init__(self, stated, named=lambda key: key):
        self.storey = int(stated["storey"])
        self.area = tuple(float(edge) for edge in stated["area"])
        self.lines = [(float(line["x"]), line["points"]) for line in stated["lines"]]
        self.rooms = frozenset(named(key) for key in stated["rooms"])
        self.ramps = {named(key): points for key, points in stated.get("ramps", {}).items()}
        self.groves = stated.get("groves", [])
        self.over = frozenset(named(key) for key in stated.get("over", ()))

    def stated(self):
        """The statement as this hillside's own values, rooms by the names it was made with: what a key or a made land carries."""
        return {"storey": self.storey, "area": list(self.area), "lines": [{"x": x, "points": points} for x, points in self.lines],
                **({"groves": self.groves} if self.groves else {}), "rooms": sorted(self.rooms), "ramps": self.ramps, "over": sorted(self.over)}

    def holds(self, room):
        return room in self.rooms or room in self.ramps

    def height(self, x, y):
        """The ground's height at the points (x, y), numbers or arrays of one shape."""
        return across(self.lines, x, y)

    def floor(self, room, x, y):
        """The height of the floor of a room that stands on it, at the points (x, y)."""
        if room not in self.ramps:
            return self.height(x, y)
        ramp = self.ramps[room]
        if sheet(ramp):
            return across([(float(line["x"]), line["points"]) for line in ramp], x, y)
        return along(ramp, np.asarray(y, float))

    def turns(self, room, west, south, east, north):
        """The places of the rectangle where the floor of a ramp can be highest or lowest: its edges and the stated points in it."""
        ramp = self.ramps[room]
        lines = ramp if sheet(ramp) else [{"x": west, "points": ramp}]
        xs = sorted({west, east, *(line["x"] for line in lines if west < line["x"] < east)})
        ys = sorted({south, north, *(y for line in lines for y, _ in line["points"] if south < y < north)})
        return np.meshgrid(xs, ys)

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
                  for key in [*hill["rooms"], *hill.get("ramps", {}), *hill.get("over", ())] if key not in id_of)
    if lost:
        raise ValueError("a hillside names no room of the map: %s" % ", ".join(lost))
    return {space: Hillside(hill, id_of.__getitem__) for space, hill in stated.items()}
