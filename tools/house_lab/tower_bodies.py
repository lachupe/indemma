from __future__ import annotations

import gzip
import json
import re
import sys
from collections import defaultdict
from dataclasses import dataclass, field, replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT

TABLE_PATH = ROOT / "data" / "house_kit" / "tower_bodies.json"
HOUSE_KIT = ROOT / "data" / "house_kit"
SIDES = ("north", "east", "south", "west")
STEPS = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
HALF = CELL_UNITS / 2
THICK = 0.9
OUTER = HALF + 0.2
MIDDLE = OUTER - THICK / 2
DEEP = 1.5
DOOR_WIDE, DOOR_TALL = 4.4, 3.5
CAP = 0.3
WORKS = r"(?:tower|watchtower|bell-tower|turret|castle|fort|fortress|keep|gatehouse|battlements?|rampart|citadel|stronghold)s?"
STRONG = r"(?:tower|watchtower|bell-tower|turret|fort|fortress|gatehouse|battlements?|rampart|citadel|stronghold)s?"
FILLER = r"(?:(?!(?:below|beneath|under|near|outside|behind|beside|from|to|towards?|shadow)\b)[\w'-]+ )"
NAMED = re.compile(rf"\b{WORKS}\b", re.I)
WRECK = re.compile(r"\b(?:toppled|fallen|collapsed)\b", re.I)
AWAY = re.compile(rf"\b(?:near|below|beneath|under|before|outside|behind|beside|shadow of|to|towards?|of the way to)\b[\w' -]*?\b{WORKS}\b", re.I)
STANDS_IN = re.compile(rf"\b(?:in|inside|within|atop|on top of|at the top of|at the base of|on the roof of|a floor of|ruins of)\s+(?:the |a |an |this ){FILLER}{{0,3}}?{STRONG}\b", re.I)
WAYSIDE = re.compile(r"\b(?:path|trail|road|street|square|courtyard|yard|garden|plaza|clearing|forest|stair(?:s|way)? to)\b", re.I)
TREE = re.compile(r"\b(?:flet|talan|boughs?|treetop|tree-?house)\b", re.I)
POSTS = re.compile(r"\b(?:posts|stilts)\b", re.I)
WALL_WORDS = re.compile(r"\b(?:wall|walls|rampart|ramparts)\b", re.I)
TOP_WORDS = re.compile(r"\b(?:top of|roof|rooftop|battlements?|parapets?|crenel\w*)\b", re.I)
OUT_AREAS = re.compile(r"moria|rivendell", re.I)
OWN_OUTSIDE = frozenset({"12969", "12970"})
STUFF = {"dressed_stone": ("ashlar", "a89f8f"), "ashlar": ("ashlar", "a89f8f"), "rubble": ("rubble", "8f877a"), "timber": ("timber", "6e5945"), "plank": ("plank", "82755f")}
PLAIN = ("stone", "9a9284")
SLIT = "14110e"


@dataclass(frozen=True)
class Room:
    id: str
    name: str = ""
    text: str = ""
    area: str = ""
    cell: tuple[int, int, int] = (0, 0, 0)
    roofed: bool = False
    walls: str = ""
    ways: frozenset[str] = frozenset()
    parapet: bool = False
    tree: bool = False
    cave: bool = False
    bodied: bool = False
    key: str = ""
    frame: str = ""
    air: bool = False
    mates: tuple[str, ...] = ()
    straight: bool = True
    flights: frozenset[str] = field(default_factory=frozenset)


def named(room: Room) -> bool:
    return bool(NAMED.search(room.name)) and not AWAY.search(room.name)


def tower_room(room: Room) -> bool:
    if WRECK.search(room.name):
        return False
    if not room.roofed and WAYSIDE.search(room.name):
        return False
    return named(room) or bool(STANDS_IN.search(room.text))


def spot_of(room: Room) -> tuple[str, int, int]:
    return room.frame, room.cell[0], room.cell[1]


def columns(at: dict) -> dict[tuple[str, int, int], dict[int, Room]]:
    held: dict[tuple[str, int, int], dict[int, Room]] = defaultdict(dict)
    for room in at.values():
        held[spot_of(room)][room.cell[2]] = room
    return held


def joined(low: Room, high: Room) -> bool:
    if "up" in low.flights or "down" in high.flights:
        return True
    if low.key and low.key == high.key:
        return True
    return tower_room(low) and tower_room(high)


def stack(by_level: dict[int, Room], room: Room) -> list[Room]:
    levels = sorted(z for z, other in by_level.items() if z >= 0 and not other.air)
    at = levels.index(room.cell[2])
    low = high = at
    while low > 0 and joined(by_level[levels[low - 1]], by_level[levels[low]]):
        low -= 1
    while high + 1 < len(levels) and joined(by_level[levels[high]], by_level[levels[high + 1]]):
        high += 1
    return [by_level[z] for z in levels[low:high + 1]]


def refusal(rooms: list[Room]) -> str:
    if rooms[-1].cell[2] <= 0:
        return "no storey above the ground"
    words = " ".join(f"{r.name} {r.text}" for r in rooms)
    if any(r.id in OWN_OUTSIDE for r in rooms):
        return "has its own closed outside"
    if any(r.bodied for r in rooms):
        return "already has a body"
    if any(OUT_AREAS.search(r.area) for r in rooms):
        return "Moria or Rivendell"
    if any(r.cave for r in rooms):
        return "cave or rock"
    if any(r.tree for r in rooms) or TREE.search(words):
        return "tree or platform"
    if POSTS.search(words):
        return "stands on posts"
    if any(not r.straight for r in rooms):
        return "rooms off their cells"
    top = rooms[-1]
    if not top.roofed and top.ways & set(SIDES) and WALL_WORDS.search(top.name):
        return "a wall top"
    return ""


def beside(spot: tuple, other: tuple) -> bool:
    return spot[0] == other[0] and abs(spot[1] - other[1]) + abs(spot[2] - other[2]) <= 1


def towers(at: dict) -> tuple[dict[tuple, list[Room]], dict[tuple, str]]:
    found: dict[tuple, dict[int, Room]] = defaultdict(dict)
    held = columns(at)
    for room in sorted(at.values(), key=lambda r: int(r.id)):
        if room.cell[2] >= 0 and not room.air and tower_room(room):
            spot = spot_of(room)
            found[spot].update({r.cell[2]: r for r in stack(held[spot], room)})
    taken: dict[tuple, list[Room]] = {}
    refused: dict[tuple, str] = {}
    for spot, by_level in found.items():
        rooms = [by_level[z] for z in sorted(by_level)]
        if rooms[-1].cell[2] <= 0:
            continue
        why = refusal(rooms)
        if why:
            refused[spot] = why
        else:
            taken[spot] = rooms
    crooked = [spot for spot, why in refused.items() if why == "rooms off their cells"]
    while crooked:
        near = crooked.pop()
        for spot in [s for s in taken if beside(near, s)]:
            del taken[spot]
            refused[spot] = "rooms off their cells"
            crooked.append(spot)
    return taken, refused


class Rows:
    def __init__(self) -> None:
        self.rows: list[dict] = []

    def box(self, part: str, origin: tuple[float, float, float], size: tuple[float, float, float], material: str, colour: str) -> None:
        if min(size) <= 0.001:
            return
        self.rows.append({"key": f"tower/{len(self.rows)}", "part": part, "shape": "box", "role": "exterior", "layer": "wall",
                          "origin": [round(v, 3) for v in origin], "size": [round(v, 3) for v in size], "yaw": 0.0, "pitch": 0.0,
                          "material": material, "colour": colour})


def run_of(side: str, spot: tuple[int, int], spots: set) -> tuple[float, float]:
    ends = []
    for sign in (-1, 1):
        along = (sign, 0) if side in ("north", "south") else (0, sign)
        corner = (spot[0] + along[0], spot[1] + along[1]) not in spots
        reach = (OUTER if side in ("north", "south") else OUTER - THICK) if corner else HALF
        ends.append(sign * reach)
    return ends[0], ends[1]


def along_side(rows: Rows, part: str, side: str, shift: tuple[float, float], span: tuple[float, float], low: float, high: float, out: float, thick: float, stuff: tuple[str, str]) -> None:
    step = STEPS[side]
    middle, long = (span[0] + span[1]) / 2, span[1] - span[0]
    if step[0] == 0:
        rows.box(part, (shift[0] + middle, (low + high) / 2, shift[1] - step[1] * out), (long, high - low, thick), *stuff)
    else:
        rows.box(part, (shift[0] + step[0] * out, (low + high) / 2, shift[1] - middle), (thick, high - low, long), *stuff)


def wall(rows: Rows, side: str, shift: tuple, span: tuple, low: float, high: float, floor: float, door: bool, stuff: tuple) -> None:
    if not door:
        along_side(rows, "tower_wall", side, shift, span, low, high, MIDDLE, THICK, stuff)
        return
    if floor - low > 0.001:
        along_side(rows, "tower_wall", side, shift, span, low, floor, MIDDLE, THICK, stuff)
    for near, far in ((span[0], -DOOR_WIDE / 2), (DOOR_WIDE / 2, span[1])):
        along_side(rows, "tower_wall", side, shift, (near, far), floor, high, MIDDLE, THICK, stuff)
    along_side(rows, "tower_wall", side, shift, (-DOOR_WIDE / 2, DOOR_WIDE / 2), floor + DOOR_TALL, high, MIDDLE, THICK, stuff)


def merlons(rows: Rows, side: str, shift: tuple, span: tuple, floor: float, stuff: tuple) -> None:
    count = 4
    step = (span[1] - span[0]) / count
    for i in range(count):
        near = span[0] + step * i + step * 0.22
        along_side(rows, "tower_merlon", side, shift, (near, near + step * 0.56), floor, floor + 0.9, MIDDLE, THICK, stuff)


def covered(rooms: list[Room], level: int, storey: int) -> bool:
    by_level = {r.cell[2]: r for r in rooms}
    if level not in by_level or (level == 0 and not by_level[0].roofed):
        return False
    high = max(by_level) if level == 0 else level
    return storey < high or (storey == high and by_level[high].roofed)


def doored(column: dict[int, Room], storey: int, side: str) -> bool:
    room = column.get(storey)
    return room is not None and not room.air and side in room.ways


def body(part: list[Room], stacks: dict[tuple, list[Room]], held: dict) -> list[dict]:
    anchor = part[0]
    level = anchor.cell[2]
    spots = {r.cell[:2] for r in part}
    stuff = STUFF.get(next((r.walls for p in part for r in stacks[spot_of(p)] if r.walls in STUFF), ""), PLAIN)
    rows = Rows()
    for room in part:
        spot = room.cell[:2]
        rooms = {r.cell[2]: r for r in stacks[spot_of(room)]}
        top = max(rooms)
        high = top if level == 0 else level
        at_top = high == top
        closed = rooms[high].roofed
        shift = ((spot[0] - anchor.cell[0]) * CELL_UNITS, -(spot[1] - anchor.cell[1]) * CELL_UNITS)
        foot = -level * LEVEL_HEIGHT - DEEP
        for side in SIDES:
            near = (spot[0] + STEPS[side][0], spot[1] + STEPS[side][1])
            if near in spots:
                continue
            next_door = stacks.get((room.frame, *near), [])
            span = run_of(side, spot, spots)
            for storey in range(0, high + 1 if closed else high):
                if covered(next_door, level, storey):
                    continue
                floor = (storey - level) * LEVEL_HEIGHT
                low = foot if storey == 0 else floor
                door = doored(held[spot_of(room)], storey, side)
                wall(rows, side, shift, span, low, floor + LEVEL_HEIGHT, floor, door, stuff)
                if storey:
                    along_side(rows, "tower_course", side, shift, span, floor - 0.32, floor - 0.04, MIDDLE + 0.12, THICK, stuff)
                if not door:
                    along_side(rows, "tower_slit", side, shift, (-0.2, 0.2), floor + 1.5, floor + 2.9, OUTER + 0.04, 0.08, ("paint", SLIT))
                    along_side(rows, "tower_lintel", side, shift, (-0.55, 0.55), floor + 2.9, floor + 3.2, OUTER + 0.08, 0.16, stuff)
            if not at_top or covered(next_door, level, high):
                continue
            head = (high - level) * LEVEL_HEIGHT + (LEVEL_HEIGHT if closed else 0.0)
            along_side(rows, "tower_corbel", side, shift, span, head - 0.55, head - 0.05, MIDDLE + 0.3, THICK, stuff)
            if closed:
                merlons(rows, side, shift, span, head + CAP, stuff)
                along_side(rows, "tower_parapet", side, shift, span, head - 0.05, head + CAP, MIDDLE, THICK, stuff)
            elif TOP_WORDS.search(f"{rooms[high].name} {rooms[high].text}") and not rooms[high].parapet and side not in rooms[high].ways:
                along_side(rows, "tower_parapet", side, shift, span, head, head + 0.9, MIDDLE, THICK, stuff)
                merlons(rows, side, shift, span, head + 0.9, stuff)
        if at_top and closed:
            head = (high - level + 1) * LEVEL_HEIGHT
            rows.box("tower_roof", (shift[0], head + CAP / 2 - 0.05, shift[1]), (CELL_UNITS - 2 * THICK + 0.4, CAP, CELL_UNITS - 2 * THICK + 0.4), *stuff)
    return rows.rows


def host_of(at: dict, room: Room, mates: dict) -> tuple[Room, set[str]] | None:
    frame, x, y = spot_of(room)
    near = {side: at.get((frame, x + step[0], y + step[1], 0)) for side, step in STEPS.items()}
    walled = {side for side, other in near.items() if other is not None and other.roofed}
    hosts = [other for side, other in near.items() if side in walled and other.key == other.id and mates[(other.key, 0)] == 1 + len(other.mates)]
    return (min(hosts, key=lambda r: int(r.id)), walled) if hosts else None


def annex(room: Room, host: Room, walled: set[str]) -> list[dict]:
    stuff = STUFF.get(room.walls, PLAIN)
    shift = ((room.cell[0] - host.cell[0]) * CELL_UNITS, -(room.cell[1] - host.cell[1]) * CELL_UNITS)
    head = room.cell[2] * LEVEL_HEIGHT
    rows = Rows()
    for side in SIDES:
        if side in walled:
            continue
        ends = ("west", "east") if side in ("north", "south") else ("south", "north")
        span = (-HALF if ends[0] in walled else -OUTER, HALF if ends[1] in walled else OUTER)
        if side in ("east", "west"):
            span = (max(span[0], -MIDDLE + THICK / 2), min(span[1], MIDDLE - THICK / 2))
        for storey in range(room.cell[2]):
            floor = storey * LEVEL_HEIGHT
            wall(rows, side, shift, span, floor - (DEEP if storey == 0 else 0.0), floor + LEVEL_HEIGHT, floor, False, stuff)
            along_side(rows, "tower_slit", side, shift, (-0.2, 0.2), floor + 1.5, floor + 2.9, OUTER + 0.04, 0.08, ("paint", SLIT))
            along_side(rows, "tower_lintel", side, shift, (-0.55, 0.55), floor + 2.9, floor + 3.2, OUTER + 0.08, 0.16, stuff)
    rows.box("tower_roof", (shift[0], head - CAP / 2 - 0.05, shift[1]), (CELL_UNITS, CAP, CELL_UNITS), *stuff)
    return rows.rows


def plans(at: dict) -> tuple[dict[str, dict], dict[tuple, str]]:
    stacks, refused = towers(at)
    parts: dict[tuple[str, int], list[Room]] = defaultdict(list)
    mates: dict[tuple[str, int], int] = defaultdict(int)
    for room in at.values():
        if room.key:
            mates[(room.key, room.cell[2])] += 1 + len(room.mates)
    for rooms in stacks.values():
        for room in rooms:
            if room.cell[2] == 0 and not room.roofed:
                continue
            parts[(room.key or room.id, room.cell[2])].append(room)
    made: dict[str, dict] = {}
    held = columns(at)
    for (key, level), part in sorted(parts.items()):
        part.sort(key=lambda r: (r.id != key, int(r.id)))
        every = [i for r in part for i in (r.id, *r.mates)]
        if mates.get((key, level), len(every)) != len(every):
            for room in part:
                refused.setdefault(spot_of(room), "part of a larger house")
            continue
        rows = body(part, stacks, held)
        made[part[0].id] = {"rooms": every, "storey": level, "placements": rows}
        if not any(row["part"] == "tower_roof" for row in rows):
            made[part[0].id]["clear_ceiling"] = True
    for spot, rooms in sorted(stacks.items()):
        foot = rooms[0]
        if foot.cell[2] <= 0 or any(0 <= z < foot.cell[2] for z in held[spot]):
            continue
        found = host_of(at, foot, mates)
        if found:
            host, walled = found
            entry = made.setdefault(host.id, {"rooms": [host.id, *host.mates], "storey": 0})
            entry["annex"] = entry.get("annex", []) + annex(foot, host, walled)
    return made, refused


def triangles(rows: list[dict]) -> int:
    return 12 * len(rows)


def planned_rooms() -> set[str]:
    held: set[str] = set()
    for path in sorted(HOUSE_KIT.rglob("*.json")):
        if path == TABLE_PATH:
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        crowns = data.get("crowns") if isinstance(data, dict) else None
        for anchor, plan in (crowns.items() if isinstance(crowns, dict) else ()):
            held.add(anchor)
            held.update(str(r) for r in plan.get("rooms", []))
    return held


def laid_rooms(world_data: Path) -> dict[tuple[str, int, int, int], Room]:
    from bake.layout_py import map_buildings, map_layout
    from tools.house_lab import laid_town

    made, world = laid_town.laid()
    layout, catalogue = made.state.layout, world.catalogue
    records = map_buildings.records(world, layout, catalogue.rooms, {})
    baked = json.loads(gzip.decompress((world_data / "rooms.json.gz").read_bytes()))["rooms"]
    bodied = planned_rooms()
    for cluster in records["clusters"].values():
        if cluster.get("roof", {}).get("model_over"):
            bodied.update(str(r) for r in cluster["rooms"])
    at: dict[tuple[str, int, int, int], Room] = {}
    shared: dict[tuple[str, int, int, int], list[Room]] = defaultdict(list)
    for key in catalogue.rooms:
        rid = str(key)
        frame = map_layout.frame_of(layout, key)
        row = baked.get(rid, {})
        cell = tuple(map_layout.cell_of(layout, key))
        centre = map_layout.centre_of(layout, key)
        look = row.get("look", {})
        exits = row.get("exits", {})
        open_ways = {way for way, exit_ in exits.items() if exit_.get("visible", True) and "hidden" not in exit_.get("flag_words", [])}
        styles = [json.dumps(row.get("edge_styles", [])), json.dumps(look.get("hand", []))]
        shared[(frame, *cell)].append(Room(
            id=rid, name=catalogue.name(key), text=" ".join(str(row.get("text", "")).split()), area=catalogue.field(key, "area", ""),
            cell=cell, roofed=row.get("sky") == "roofed", walls=str(look.get("materials", {}).get("walls", "")),
            ways=frozenset(open_ways), parapet=any("parapet" in s or "battlement" in s for s in styles),
            tree=bool(row.get("tree_platform")), cave=bool(row.get("cave")) or bool(row.get("under_rock")),
            bodied=rid in bodied, key=str(records["keys"].get(key, "")), frame=frame,
            straight=abs(centre[0] - cell[0]) < 0.01 and abs(centre[1] - cell[1]) < 0.01,
            air=falls(row), flights=frozenset(way for way in ("up", "down") if way in open_ways)))
    for spot, rooms in shared.items():
        at[spot] = merged(rooms)
    return at


def falls(row: dict) -> bool:
    down = row.get("exits", {}).get("down", {})
    flags = down.get("flag_words", [])
    return row.get("sky") != "roofed" and "fall" in flags and "climb" not in flags and bool(re.search(r"\b(?:falling|fall|plummet|plunge)\b", str(row.get("text", "")), re.I))


def merged(rooms: list[Room]) -> Room:
    rooms = sorted(rooms, key=lambda r: (r.air, not tower_room(r), int(r.id)))
    first = rooms[0]
    rest = [r for r in rooms[1:] if r.air == first.air]
    return replace(first, ways=frozenset().union(first.ways, *(r.ways for r in rest)), flights=frozenset().union(first.flights, *(r.flights for r in rest)),
                   tree=first.tree or any(r.tree for r in rest), cave=first.cave or any(r.cave for r in rest),
                   bodied=first.bodied or any(r.bodied for r in rest), mates=tuple(r.id for r in rest if first.key and r.key == first.key))


def text_of(table: dict) -> str:
    lines = [f'{json.dumps(anchor)}: {json.dumps(plan, separators=(",", ":"))}' for anchor, plan in sorted(table.items(), key=lambda item: int(item[0]))]
    return '{"crowns": {\n' + ",\n".join(lines) + "\n}}\n"


def main(argv: list[str]) -> None:
    world_data = Path(argv[1]) if len(argv) > 1 else ROOT / "data" / "world"
    at = laid_rooms(world_data)
    table, refused = plans(at)
    TABLE_PATH.write_text(text_of(table), encoding="utf-8")
    by_id = {r.id: r for r in at.values()}
    for anchor, plan in sorted(table.items(), key=lambda item: int(item[0])):
        room = by_id[anchor]
        print("BODY", anchor, plan["storey"], ",".join(plan["rooms"]), triangles(plan.get("placements", [])), "annex", triangles(plan.get("annex", [])), room.area, "|", room.name, "|", room.text[:160])
    for spot, why in sorted(refused.items()):
        rooms = [r for c, r in sorted(at.items()) if c[:3] == spot]
        print("NOT", ",".join(r.id for r in rooms), why, "|", rooms[0].name)


if __name__ == "__main__":
    main(sys.argv)
