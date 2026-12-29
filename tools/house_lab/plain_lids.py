#!/usr/bin/env python3
from __future__ import annotations

import argparse
import gzip
import itertools
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT  # noqa: E402
from tools.house_lab import block_roof as B  # noqa: E402
from tools.house_lab.small_form import small_form  # noqa: E402

OUT = "data/house_kit/plain_lids.json"
FIRST = ("5615", "5087")
CODEX = ("bree", "fornost", "tharbad", "rivendell", "moria")
NOT_OURS = ("elven", "silvan")
NO_HOUSE = re.compile(r"\b(tent|pavilion|ship|boat|deck|corral|pen|yard|courtyard|balcony|basket|platform|dome)\b", re.I)
HEARTH = re.compile(r"\b(kitchen|hearth|fireplace|forge|oven)", re.I)
STONE = re.compile(r"stone|rock|brick")
WOOD = re.compile(r"wood|timber|log|plank|board")
CROWN_FILES = ("bree_crowns", "fornost_crowns", "beorn_crowns", "shack_crowns", "roof_crowns")
ROUND = 3
NEAR = 0.01
RISE = 0.8
TALLEST = 11.0
SHAPE = {"wall_top": 4.15, "sag": 0.3, "lift": 0.2, "eave": 1.3, "verge": 1.0, "thick": 0.12, "gable": 0.5, "foot": 0.2}
SIZES = {"eave_run": [2.0, 0.5, 1.56], "eave_corner": [1.56, 0.5, 1.56], "ridge_run": [2.0, 0.22, 0.4], "hip_run": [2.0, 0.22, 0.4],
         "valley_run": [2.0, 0.14, 0.56], "verge_run": [1.4, 0.36, 0.1], "spire": [0.5, 1.7, 0.5], "gable_light": [1.56, 0.35]}
SEAT = {"ridge_run": 0.0, "hip_run": 0.0, "valley_run": 0.0, "verge_run": -0.12, "spire": 0.8}
LIGHTS = [[0.0, 2.2, 1.7]]
CAPS = {"thatch": "thatch_comb", "shingle": "ridge", "slate": "slate"}


def read(path: Path) -> dict:
    with (gzip.open(path, "rt", encoding="utf-8") if path.suffix == ".gz" else open(path, encoding="utf-8")) as handle:
        return json.load(handle)


class World:
    def __init__(self, world: Path, root: Path = ROOT):
        from tools.house_drawers import dict_rows
        from bake.shared import game_file

        kit = root / "data" / "house_kit"
        self.rooms = read(world / "rooms.json.gz")["rooms"]
        self.frames = read(world / "edges.json.gz")["frames"]
        tables = game_file.read_file(str(world / "layout.var"))["tables"]
        kept = dict_rows(tables["fields"], {"layout/buildings"})
        self.clusters = next(iter(kept["layout/buildings"].values()))["clusters"]
        self.spaces = read(root / "data" / "overlays" / "layout_hand.json")["spaces"]
        self.towers = set(read(kit / "tower_bodies.json")["crowns"])
        self.own = set()
        for name in CROWN_FILES:
            for key, plan in read(kit / f"{name}.json")["crowns"].items():
                self.own |= {key, *plan.get("rooms", ())}
        for name in ("elven_roofs", "shack_roofs"):
            held = read(kit / f"{name}.json")
            self.own |= set(held["roofs"]) | set(held.get("homes", {}))
        self.row, self.frame = {}, {}
        for frame, held in self.frames.items():
            for room, row in held["rooms"].items():
                if frame != "world" or room not in self.frame:
                    self.row[room], self.frame[room] = row, frame

    def words(self, room: str) -> str:
        return self.rooms[room].get("text", "")

    def look(self, room: str) -> dict:
        return self.rooms[room].get("look") or {}


def rect(world: World, room: str) -> tuple[float, float, float, float]:
    x, y, wide, deep = world.row[room][:4]
    return float(x), float(y), float(x + wide), float(y + deep)


def level(world: World, room: str) -> int:
    return int(world.row[room][4])


def touches(a: tuple, b: tuple) -> set[str]:
    out = set()
    across_x = min(a[2], b[2]) - max(a[0], b[0]) > NEAR
    across_y = min(a[3], b[3]) - max(a[1], b[1]) > NEAR
    if across_y and abs(a[2] - b[0]) < NEAR:
        out.add("east")
    if across_y and abs(a[0] - b[2]) < NEAR:
        out.add("west")
    if across_x and abs(a[3] - b[1]) < NEAR:
        out.add("north")
    if across_x and abs(a[1] - b[3]) < NEAR:
        out.add("south")
    return out


def statements(world: World) -> list[list[str]]:
    by_server = {f"mume:{world.look(room).get('server_id')}": room for room in world.rooms if world.look(room).get("server_id")}
    out = []
    for space, entry in sorted(world.spaces.items()):
        said = entry.get("one_roof")
        if said is True:
            frame = space if space in world.frames else f"space:{space}"
            out.append(sorted(world.frames.get(frame, {}).get("rooms", {})))
        elif isinstance(said, list):
            out.extend([by_server[key] for key in group if key in by_server] for group in said)
    return out


def groups(world: World) -> list[list[str]]:
    held = {key: list(dict.fromkeys(cluster["rooms"])) for key, cluster in world.clusters.items()}
    of = {room: key for key, rooms in held.items() for room in rooms}
    for group in statements(world):
        for one, other in itertools.combinations([room for room in group if room in of and room in world.row], 2):
            a, b = of[one], of[other]
            if a != b and world.frame[one] == world.frame[other] and level(world, one) == level(world, other) and touches(rect(world, one), rect(world, other)):
                for room in held.pop(b):
                    of[room] = a
                    held[a].append(room)
    return [sorted(rooms, key=int) for rooms in held.values()]


def roofable(world: World, room: str) -> bool:
    row, held = world.row[room], world.rooms[room]
    return (row[8] == "roofed" and held.get("sky") == "roofed" and bool(held.get("built")) and not held.get("cave")
            and held.get("roof_state") == "whole" and held.get("culture") not in NOT_OURS and not NO_HOUSE.search(world.words(room).split(" . ")[0])
            and not held.get("house_model") and not held.get("tree_model") and not held.get("smial"))


def capped_rooms(world: World, rooms: list[str]) -> set[str]:
    out = set()
    for cluster in world.clusters.values():
        for room, capped in zip(cluster["rooms"], cluster.get("capped") or [], strict=False):
            if capped and room in rooms:
                out.add(room)
    return out


def rectangle(world: World, rooms: list[str]) -> bool:
    spots = {}
    for room in rooms:
        x0, y0, x1, y1 = rect(world, room)
        spots[room] = (x0, y0, x1, y1)
    area = sum((x1 - x0) * (y1 - y0) for x0, y0, x1, y1 in set(spots.values()))
    xs, ys = [s[0] for s in spots.values()] + [s[2] for s in spots.values()], [s[1] for s in spots.values()] + [s[3] for s in spots.values()]
    return abs(area - (max(xs) - min(xs)) * (max(ys) - min(ys))) < NEAR


def chosen(world: World, rooms: list[str]) -> tuple[list[str], list[str]] | str:
    if any(room not in world.row or room not in world.rooms for room in rooms):
        return "no row"
    if len({world.frame[room] for room in rooms}) != 1:
        return "two frames"
    frame = world.frame[rooms[0]]
    if any(name in frame for name in CODEX):
        return "city of another session"
    if any(room in world.own for room in rooms):
        return "drawn by its own plan"
    clusters = [c for c in world.clusters.values() if set(c["rooms"]) & set(rooms)]
    if any(c["roof"].get("model_over") or c["roof"].get("smial") or c["roof"].get("elven_roof") or (c["roof"].get("house") or {}).get("model") for c in clusters):
        return "model or own roof"
    capped = capped_rooms(world, rooms)
    open_to_lid = [room for room in rooms if room not in capped and room not in world.towers and roofable(world, room)]
    if not open_to_lid:
        return "nothing to roof"
    ground = min(level(world, room) for room in open_to_lid)
    lidded = [room for room in open_to_lid if level(world, room) == ground]
    first = any(key in rooms for key in FIRST)
    if len(lidded) < 2:
        return "one room"
    if not first:
        if len({level(world, room) for room in open_to_lid}) > 1:
            return "several storeys"
        if not rectangle(world, lidded):
            return "other outline"
    return lidded, [room for room in rooms if room not in lidded]


def merged(rects: list[tuple]) -> list[tuple]:
    held = sorted(set(rects))
    for axis in (0, 1):
        other = 1 - axis
        again = True
        while again:
            again = False
            for a, b in itertools.permutations(held, 2):
                if abs(a[axis + 2] - b[axis]) < NEAR and abs(a[other] - b[other]) < NEAR and abs(a[other + 2] - b[other + 2]) < NEAR:
                    held.remove(a)
                    held.remove(b)
                    joined = list(a)
                    joined[axis + 2] = b[axis + 2]
                    held.append(tuple(joined))
                    held.sort()
                    again = True
                    break
    return held


def covering(world: World, rooms: list[str]) -> str:
    frame = world.frame[rooms[0]]
    if any(key in rooms for key in FIRST) or "castle" in frame or "fortress" in frame or "keep" in frame:
        return "slate"
    said = [world.look(room).get("materials") or {} for room in rooms]
    roofs = " ".join(str(m.get("roof", "")) for m in said)
    for words, finish in ((r"stone|slate", "slate"), (r"thatch|straw", "thatch"), (r"wood|shingle|timber", "shingle")):
        if re.search(words, roofs):
            return finish
    walls = walls_of(world, rooms)
    return "slate" if walls == "stone" else "shingle" if walls == "plank" else "thatch"


def walls_of(world: World, rooms: list[str]) -> str:
    said = " ".join(str((world.look(room).get("materials") or {}).get("walls", "")) for room in rooms)
    if not said.strip():
        said = " ".join(f"{world.rooms[room].get('kit', '')} {world.look(room).get('wall_kit', '')}" for room in rooms)
    return "stone" if STONE.search(said) else "plank" if WOOD.search(said) else "plaster"


def look_of(cover: str, walls: str) -> dict:
    gable = {"stone": {"material": "stone"}, "plank": {"material": "plank"}, "plaster": {"material": "plaster"}}[walls]
    return {"covering": {"material": cover}, "trim": {"material": "timber"}, "cap": {"material": CAPS[cover]}, "gable": gable,
            "made_of": {"hip_run": "cap"}, "ridge": "hip_run", "sizes": SIZES, "seat": SEAT, "root": 0.2, "lights": LIGHTS}


def profile_for(half: float) -> B.Profile:
    return B.Profile(rise=round(min(RISE, TALLEST / (half + SHAPE["eave"])), 4), **SHAPE)


def moved(row: dict, step: tuple[float, float, float]) -> dict:
    return {**row, "origin": [round(v + s, ROUND) for v, s in zip(row["origin"], step, strict=True)]}


def boards(rows: list[dict]) -> list[dict]:
    out = []
    for row in rows:
        if row["part"] != "gable_light":
            continue
        turn = math.radians(row["yaw"])
        step = (math.sin(turn) * 0.1, 0.0, math.cos(turn) * 0.1)
        wide, high, deep = row["size"]
        out.append({**moved(row, step), "key": "board/" + row["key"], "part": "boarding", "material": "plank",
                    "size": [round(wide + 0.3, ROUND), round(high + 0.3, ROUND), deep]})
    return out


def chimney(world: World, rooms: list[str], rects: list[tuple], spot: tuple[float, float]) -> list[dict]:
    warm = [room for room in rooms if HEARTH.search(world.words(room))]
    if not warm:
        return []
    x0, y0, x1, y1 = rect(world, warm[0])
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    x0, y0, x1, y1 = next(r for r in rects if r[0] - NEAR < cx < r[2] + NEAR and r[1] - NEAR < cy < r[3] + NEAR)
    wide, deep = x1 - x0, y1 - y0
    half = min(wide, deep) * CELL_UNITS / 2
    top = profile_for(half).height(0.0, half) + 1.2
    at = [(x0 + x1) / 2, (y0 + y1) / 2]
    axis = 0 if wide >= deep else 1
    at[axis] += max(wide, deep) * (0.25 if (cx, cy)[axis] >= at[axis] else -0.25)
    size = [1.2, round(top - SHAPE["wall_top"], ROUND), 1.2]
    return [{"key": "chimney/0", "part": "chimney", "shape": "box", "role": "cutaway", "layer": "roof", "material": "rubble",
             "origin": [round((at[0] - spot[0]) * CELL_UNITS, ROUND), round((top + SHAPE["wall_top"]) / 2, ROUND), round((spot[1] - at[1]) * CELL_UNITS, ROUND)],
             "size": size, "yaw": 0.0, "pitch": 0.0}]


def plan_for(world: World, lidded: list[str], bare: list[str]) -> dict:
    base = lidded[0]
    x0, y0, x1, y1 = rect(world, base)
    spot = (x0 + x1) / 2, (y0 + y1) / 2
    rects = merged([rect(world, room) for room in lidded])
    beside = [rect(world, room) for room in bare if world.frame[room] == world.frame[base] and level(world, room) >= level(world, base)]
    cover, walls = covering(world, lidded), walls_of(world, lidded)
    look = look_of(cover, walls)
    rows = []
    for n, own in enumerate(rects):
        wide, deep = own[2] - own[0], own[3] - own[1]
        stopped = {("roof", side) for other in [*rects, *beside] if other != own for side in touches(own, other)}
        cell = B.Cell("roof", 0.0, 0.0, wide, deep)
        held = B.covers([cell], stopped)[0]
        step = ((own[0] + own[2]) / 2 - spot[0]) * CELL_UNITS, 0.0, (spot[1] - (own[1] + own[3]) / 2) * CELL_UNITS
        built = B.Rows(held, profile_for(min(wide, deep) * CELL_UNITS / 2), look, frozenset()).build()
        rows.extend(moved({**row, "key": f"{n}/{row['key']}"}, step) for row in built if row["shape"] != "anchor")
    rows.extend(chimney(world, lidded, rects, spot))
    at = {}
    for room in lidded:
        a, b, c, d = rect(world, room)
        at[room] = [round((a + c) / 2 - spot[0], 4), round((b + d) / 2 - spot[1], 4), round(c - a, 4), round(d - b, 4)]
    return {"family": "plain_lid", "block": base, "frame": world.frame[base], "size": [1.0, 1.0], "true_size": True, "at": at,
            "bare": sorted(bare, key=int), "wall_top": SHAPE["wall_top"], "wall_head": {**look["gable"], "deep": SHAPE["gable"]},
            "placements": rows, "board": boards(rows), "small": small_form(rows)}


def build(world: World) -> tuple[dict, dict[str, int]]:
    roofs, left = {}, {}
    for rooms in groups(world):
        if len(rooms) < 2:
            continue
        held = chosen(world, rooms)
        if isinstance(held, str):
            left[held] = left.get(held, 0) + 1
            continue
        plan = plan_for(world, *held)
        roofs[plan["block"]] = plan
    return dict(sorted(roofs.items(), key=lambda item: int(item[0]))), left


def document(roofs: dict) -> str:
    of = {room: key for key, plan in roofs.items() for room in plan["at"]}
    body = ",\n".join(f"{json.dumps(key)}:{json.dumps(plan, separators=(',', ':'))}" for key, plan in roofs.items())
    return '{"schema":"house-plain-lids-1",\n"of":%s,\n"roofs":{\n%s\n}}\n' % (json.dumps(dict(sorted(of.items(), key=lambda item: int(item[0]))), separators=(",", ":")), body)


def triangles(plan: dict) -> int:
    return sum(sum(len(face) - 2 for face in row["faces"]) if "faces" in row else 12 for row in plan["placements"])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--world", default=str(ROOT / "data" / "world"))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    roofs, left = build(World(Path(args.world)))
    text = document(roofs)
    target = ROOT / OUT
    if args.check:
        sys.exit(0 if target.is_file() and target.read_text(encoding="utf-8") == text else "plain lids differ from the generator")
    target.write_text(text, encoding="utf-8")
    counts = sorted(triangles(plan) for plan in roofs.values())
    batches = sorted(len({row["material"] + row.get("colour", "") for row in plan["placements"]}) for plan in roofs.values())
    print(f"{len(roofs)} lids over {sum(len(p['at']) for p in roofs.values())} rooms; left {left}")
    print(f"triangles median {counts[len(counts) // 2]} max {counts[-1]}; finishes median {batches[len(batches) // 2]} max {batches[-1]}; {len(text)} bytes")


if __name__ == "__main__":
    main()
