#!/usr/bin/env python3
"""Every window the baked world and the planned houses draw, with what stands before it (FIX.1638).

    python3 tools/windows_census.py [--world=DIR] [--out=FILE.tsv] [--reach=UNITS]

A window is measured, not asked of the rule: a ray from its middle, away from the closed room it lights, against the baked side pieces, the closed
rooms of its frame, the planned houses, the lane fronts and the frame's own land. The table has one row a window: maker, place, room, side, storey,
kind of what stands before it and the distance in units."""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import math
import os
import sys
from pathlib import Path
from typing import NamedTuple

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.inputs import open_air, ring_course, town_ring
from bake.room_rules import wall_kits
from bake.shared import mapxml, paths, side_key
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.side_pieces import frame_land, side_city, side_pieces_file
from bake.side_plan import side_hand

KIT = ROOT / "data" / "house_kit"
REACH = 8.0
STEP = 0.1
START = 0.35
AIM = 1.9
STOREY_WALL = 4.15
WALL_DEEP = 0.7
ON_LINE = 1.0
SOFT = frozenset(("fence", "fence_fallen", "reed", "snow", "ice", "tree", "tuft", "cobble", "rubble", "scree", "limb", "crown", "lintel", "mouth", "step", "post", "thicket"))
OUT = {"north": (0.0, 1.0), "east": (1.0, 0.0), "south": (0.0, -1.0), "west": (-1.0, 0.0)}
CLOSED = ("roofed", "underground")
OPEN = "air"
LAND = "land"
FAR = 1e9


class Window(NamedTuple):
    maker: str
    place: str
    room: str
    side: str
    storey: int
    at: tuple
    up: float
    key: str


class Block(NamedTuple):
    kind: str
    name: str
    middle: tuple
    half: tuple
    turn: float
    low: float
    high: float


def side_of(east, north):
    return max(OUT, key=lambda side: OUT[side][0] * east + OUT[side][1] * north)


def floor_of(row):
    return float(row[4]) * LEVEL_HEIGHT + float(row[5])


def glazed(head):
    held = {wall_kits.kit_file(file) for file in wall_kits.windows()}
    return np.array([mesh.startswith("kit:") and mesh.split(":")[1] in held for mesh in head["meshes"]])


class World:
    def __init__(self, folder):
        with gzip.open(os.path.join(folder, "edges.json.gz"), "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        self.frames = {name: frame["rooms"] for name, frame in table["frames"].items()}
        self.home = {room: name for name, rooms in self.frames.items() for room in rooms}
        self.plots, self.houses = table["plots"], table["houses"]
        self.kinds = {name: frame.get("kind", "") for name, frame in table["frames"].items()}
        self.head, self.rows = side_pieces_file.read(os.path.join(folder, "side_pieces.bin"))
        self.at = side_pieces_file.placed(self.head, self.rows)
        self.ring = self.head["ring"]
        self.blocks = collections.defaultdict(lambda: collections.defaultdict(list))
        self.tops = {}
        path = os.path.join(folder, "frame_land.bin")
        self.land = frame_land.decode(Path(path).read_bytes())[1] if os.path.exists(path) else {}
        self.edges_of = collections.defaultdict(set)
        for key in self.head["edges"]:
            for room, _side in side_key.sides_of(key):
                self.edges_of[room].add(key)

    def add(self, frame, block):
        reach = max(block.half) + 1.0
        for cx in range(math.floor((block.middle[0] - reach) / CELL_UNITS), math.floor((block.middle[0] + reach) / CELL_UNITS) + 1):
            for cy in range(math.floor((block.middle[1] - reach) / CELL_UNITS), math.floor((block.middle[1] + reach) / CELL_UNITS) + 1):
                self.blocks[frame][(cx, cy)].append(block)

    def fill(self):
        for frame, rooms in self.frames.items():
            for room, row in rooms.items():
                if row[8] in CLOSED:
                    low = floor_of(row)
                    self.add(frame, Block("rock" if row[8] == "underground" else "room", room, ((row[0] + row[2] / 2) * CELL_UNITS, (row[1] + row[3] / 2) * CELL_UNITS),
                                          (row[2] * CELL_UNITS / 2, row[3] * CELL_UNITS / 2), 0.0, low, low + self.tops.get(room, STOREY_WALL)))
        roles, meshes, keys, names = self.head["roles"], self.head["meshes"], self.head["edges"], self.head["frames"]
        for i, row in enumerate(self.rows):
            mesh = meshes[row["mesh"]]
            if mesh in SOFT or not row["role"] & 0x80 and roles[row["role"] & 0x7f] not in ("kit_wall", "kit_door", "kit_mouth", "enclosure"):
                continue
            key = keys[row["edge"]]
            frame, low = names[self.at["frame"][i]], row["z"] / 100.0
            kind = "town wall" if key.startswith("ring:") or key in self.ring else "wall"
            wide = row["w"] / 200.0
            self.add(frame, Block(kind, key, (self.at["x"][i], self.at["y"][i]), (wide, min(wide, WALL_DEEP / 2)), row["yaw"] / 65536.0 * math.tau, low, low + row["h"] / 100.0))

    def before(self, frame, at, away, up, skip, own):
        found = (OPEN, "", FAR)
        near = self.blocks[frame]
        for step in range(int((REACH - START) / STEP)):
            gap = START + step * STEP
            x, y = at[0] + away[0] * gap, at[1] + away[1] * gap
            hit = next((b for b in near.get((math.floor(x / CELL_UNITS), math.floor(y / CELL_UNITS)), ())
                        if b.low <= up <= b.high and b.name not in own and b.name != skip and inside(b, x, y) and not on_the_line(b, at, away)), None)
            if hit:
                found = (hit.kind, hit.name, gap)
                break
        ground = self.ground(frame, at, away, up)
        return ground if ground[2] < found[2] else found

    def ground(self, frame, at, away, up):
        land = self.land.get(frame)
        if land is None:
            return (OPEN, "", FAR)
        for step in range(int((REACH - START) / STEP)):
            gap = START + step * STEP
            kind, height = ground_at(land, (at[0] + away[0] * gap) / CELL_UNITS, (at[1] + away[1] * gap) / CELL_UNITS)
            if kind or height > up:
                return (kind or LAND, "", gap)
        return (OPEN, "", FAR)


def on_the_line(block, at, away):
    return block.kind.endswith("wall") and abs((block.middle[0] - at[0]) * away[0] + (block.middle[1] - at[1]) * away[1]) < ON_LINE


def ground_at(land, x, y):
    row, column = math.floor((land.north + 0.5 - y) * frame_land.PER), math.floor((x + 0.5 - land.west) * frame_land.PER)
    if not (0 <= row < land.height.shape[0] and 0 <= column < land.height.shape[1]):
        return "", -FAR
    return ("rock" if land.kind[row, column] in (frame_land.ROCK, frame_land.SHELL) else ""), float(land.height[row, column])


def inside(block, x, y):
    dx, dy = x - block.middle[0], y - block.middle[1]
    along = abs(dx * math.cos(block.turn) + dy * math.sin(block.turn))
    across = abs(-dx * math.sin(block.turn) + dy * math.cos(block.turn))
    return along <= block.half[0] and across <= block.half[1]


def closed_at(rooms, x, y, level):
    for room, row in rooms.items():
        if row[8] in CLOSED and abs(floor_of(row) - level) < 2.0 and row[0] < x / CELL_UNITS < row[0] + row[2] and row[1] < y / CELL_UNITS < row[1] + row[3]:
            return room
    return ""


def kit_windows(world):
    panes, names, keys = glazed(world.head), world.head["frames"], world.head["edges"]
    seen = set()
    for i in np.flatnonzero(panes[world.rows["mesh"]]):
        row = world.rows[i]
        frame, key = names[world.at["frame"][i]], keys[row["edge"]]
        x, y, z = float(world.at["x"][i]), float(world.at["y"][i]), row["z"] / 100.0
        slot = (key, round(x, 1), round(y, 1), round(z, 1))
        if slot in seen:
            continue
        seen.add(slot)
        yaw = row["yaw"] / 65536.0 * math.tau
        away = (round(math.sin(yaw)), round(-math.cos(yaw)))
        rooms = world.frames.get(frame, {})
        sides = {way: closed_at(rooms, x + way[0], y + way[1], z) for way in (away, (-away[0], -away[1]))}
        lit = [(sides[way], (-way[0], -way[1])) for way in sides if sides[way]] or [("", away)]
        for room, out in lit[:1]:
            storey = int(rooms[room][4]) if room else int(world.at["storey"][i])
            yield Window("kit wall", frame or "the land", room or key, side_of(*out), storey, (x, y), z + AIM, key), out


def house_windows(world, maker, frame, rooms, doc):
    row = world.frames[frame][rooms[0]]
    middle = ((row[0] + row[2] / 2) * CELL_UNITS, (row[1] + row[3] / 2) * CELL_UNITS)
    seen = set()
    for p in [*doc["placements"], *[q for q in doc.get("miniature_ground", ()) if q.get("ground")]]:
        if p["part"] not in ("window", "dormer_window") or p["shape"] != "anchor" or p["layer"] == "roof" or p["key"] in seen:
            continue
        seen.add(p["key"])
        turn = math.radians(p["yaw"])
        out = (round(math.sin(turn), 6), round(-math.cos(turn), 6))
        at = (middle[0] + p["origin"][0], middle[1] - p["origin"][2])
        up = floor_of(row) + p["origin"][1]
        yield Window(maker, frame, rooms[0], side_of(*out), max(0, round((p["origin"][1]) / LEVEL_HEIGHT)), at, up + AIM, p["key"]), out


def wall_height(doc):
    walls = [p["origin"][1] + p["size"][1] / 2 for p in [*doc["placements"], *doc.get("miniature_ground", ())] if p["layer"] in ("walls", "wall") and p["shape"] != "anchor"]
    return max(walls, default=STOREY_WALL)


def planned(world):
    for name in ("bree_crowns", "fornost_crowns"):
        path = KIT / (name + ".json")
        for doc in json.loads(path.read_text(encoding="utf-8"))["crowns"].values():
            if doc["rooms"] and doc["rooms"][0] in world.home:
                yield name, doc["rooms"], raised(doc) if name == "fornost_crowns" else doc
    for plot in world.plots:
        path = KIT / "plots" / (plot["design"] + ".json")
        if path.exists() and plot["rooms"][0] in world.home:
            yield "plot house", plot["rooms"], json.loads(path.read_text(encoding="utf-8"))


def raised(doc):
    return {**doc, "placements": [{**p, "origin": [p["origin"][0], p["origin"][1] + LEVEL_HEIGHT, p["origin"][2]]} for p in doc["placements"]]}


def lane_fronts(world):
    lanes = json.loads((KIT / "street_widths.json").read_text(encoding="utf-8"))
    houses = json.loads((KIT / "ring_houses.json").read_text(encoding="utf-8"))
    for room, lane in lanes.items():
        for side, design in lane.get("fronts", {}).items():
            frame = world.home.get(room)
            if not frame:
                continue
            row = world.frames[frame][room]
            ends = ("west", "east") if lane["axis"] == "ew" else ("north", "south")
            centre = lane["centre"]
            edge = max(centre + (lane[end] - centre) * 0.6 if end in lane else centre + (max(centre, 12.42) - centre) * 0.648 for end in ends) / 2
            near = max(edge, centre / 2) + 0.43
            if 8.0 - near < 4.0:
                continue
            out = OUT[side]
            mid = (near + 8.0) / 2
            half = ((8.0 - near) / 2 if out[0] else 4.8, (8.0 - near) / 2 if out[1] else 4.8)
            low = floor_of(row)
            yield frame, Block("lane front", "%s:%s" % (room, side), ((row[0] + row[2] / 2) * CELL_UNITS + out[0] * mid, (row[1] + row[3] / 2) * CELL_UNITS + out[1] * mid),
                               half, 0.0, low, low + 0.68 * wall_height(houses[design]))


def rule_of(folder, frames, tops):
    table = paths.read_json(os.path.join(folder, "edges.json.gz"))
    overlays = str(ROOT / "data" / "overlays")
    facts = {str(m.id): {"x": m.x, "y": m.y, "terrain": m.terrain, "name": m.name, "text": m.desc} for m in mapxml.rooms_of(paths.map_path())}
    facts = {rid: fact for rid, fact in facts.items() if any(rid in rooms for rooms in frames.values())}
    walls = open_air.walls_of(town_ring.towns(table, facts, side_city.town_edges(paths.map_path(), overlays)), table, facts, ring_course.read(overlays), side_hand.hand_sides(overlays))

    def shut(window, members):
        rows = frames.get(window.place, {})
        if window.room not in rows:
            return False
        at = window.at[0 if window.side in ("north", "south") else 1]
        rooms = [room for room in members or [window.room] if room in rows]
        return any(open_air.shut(open_air.before(rows, room, window.side, facts, walls, members, tops), at, window.up) for room in rooms)
    return shut


def rows_of(folder):
    world = World(folder)
    houses = list(planned(world))
    for _maker, rooms, doc in houses:
        for room in rooms:
            if room in world.home:
                world.tops[room] = max(STOREY_WALL, wall_height(doc))
    world.fill()
    for frame, block in lane_fronts(world):
        world.add(frame, block)
    own = {room: set(rooms) for _maker, rooms, _doc in houses for room in rooms}
    windows = [(window, out, set()) for window, out in kit_windows(world)]
    for maker, rooms, doc in houses:
        windows += [(window, out, own[rooms[0]]) for window, out in house_windows(world, maker, world.home[rooms[0]], rooms, doc)]
    shut = rule_of(folder, world.frames, world.tops)
    for window, out, members in windows:
        frame = "" if window.place == "the land" else window.place
        skip = window.key if window.maker == "kit wall" else ""
        yield window, shut(window, members), world.before(frame, window.at, out, window.up, skip, members.union(*(world.edges_of[room] for room in members)) | {window.room})


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("--world", default=str(ROOT / "data" / "world"))
    ask.add_argument("--out", default="")
    ask.add_argument("--reach", type=float, default=3.0)
    given = ask.parse_args()
    found = list(rows_of(given.world))
    lines = ["\t".join(("maker", "place", "room", "side", "storey", "before", "what", "gap", "key", "rule"))]
    lines += ["\t".join((w.maker, w.place, w.room, w.side, str(w.storey), kind, what, "%.1f" % gap if gap < FAR else "-", w.key, "shut" if shut else "")) for w, shut, (kind, what, gap) in found]
    if given.out:
        Path(given.out).write_text("\n".join(lines) + "\n", encoding="utf-8")
    counts = collections.Counter((w.maker, kind, "near" if gap <= given.reach else "far" if gap < FAR else "open", "shut by the rule" if shut else "") for w, shut, (kind, _what, gap) in found)
    for key, count in sorted(counts.items()):
        print("%5d  %s" % (count, "  ".join(key)))
    steps = collections.Counter((w.maker, math.floor(gap)) for w, _shut, (_kind, _what, gap) in found if gap < FAR)
    for maker in sorted({w.maker for w, _shut, _before in found}):
        print(maker, " ".join("%d-%d:%d" % (at, at + 1, steps[(maker, at)]) for at in range(int(REACH))))


if __name__ == "__main__":
    main()
