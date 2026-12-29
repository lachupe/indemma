from __future__ import annotations

import gzip
import json
import math
import re
import struct
import sys
from collections import defaultdict
from dataclasses import dataclass, field, replace
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.side_pieces import frame_land_file

TABLE_PATH = ROOT / "data" / "house_kit" / "tower_bodies.json"
MAP_ROOF_PATH = ROOT / "src" / "runtime" / "rooms" / "map_roof.gd"
CANOPY_OVER_BODY = 'covering != "hide"'
HOUSE_KIT = ROOT / "data" / "house_kit"
SIDES = ("north", "east", "south", "west")
STEPS = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
OPPOSITE = {"north": "south", "east": "west", "south": "north", "west": "east"}
HALF = CELL_UNITS / 2
THICK = 0.9
OUTER = HALF + 0.2
MIDDLE = OUTER - THICK / 2
DEEP = 1.5
DOOR_WIDE, DOOR_TALL = 4.4, 3.7
SUNK = 0.5
RAGGED = (3.6, 1.6, 2.6, 0.6)
CAP = 0.3
WORKS = r"(?:tower|watchtower|bell-tower|belfry|turret|castle|fort|fortress|keep|gatehouse|battlements?|rampart|citadel|stronghold)s?"
STRONG = r"(?:tower|watchtower|bell-tower|belfry|turret|fort|fortress|gatehouse|battlements?|rampart|citadel|stronghold)s?"
FILLER = r"(?:(?!(?:below|beneath|under|near|outside|behind|beside|from|to|towards?|shadow)\b)[\w'-]+ )"
NAMED = re.compile(rf"\b{WORKS}\b", re.I)
WRECK = re.compile(r"\b(?:toppled|fallen|collapsed)\b", re.I)
AWAY = re.compile(rf"\b(?:near|below|beneath|under|before|outside|behind|beside|shadow of|to|towards?|of the way to)\b[\w' -]*?\b{WORKS}\b", re.I)
STANDS_IN = re.compile(rf"\b(?:in|inside|within|atop|on top of|at the top of|at the base of|on the roof of|a floor of|ruins of)\s+(?:the |a |an |this ){FILLER}{{0,3}}?{STRONG}\b", re.I)
WAYSIDE = re.compile(r"\b(?:path|trail|road|street|square|courtyard|yard|garden|plaza|clearing|forest|stair(?:s|way)? to)\b", re.I)
TREE = re.compile(r"\b(?:flet|talan|boughs?|treetop|tree-?house)\b", re.I)
POSTS = re.compile(r"\b(?:posts|stilts)\b|\bon [\w ]{0,24}?\b(?:poles|beams)\b", re.I)
BALCONY = re.compile(r"\bbalcony\b", re.I)
PLATFORM = re.compile(r"\bplatform\b", re.I)
STREET = re.compile(r"\b(?:street|road|path|trail)\b", re.I)
RUIN_NAME = re.compile(r"\b(?:ruined|crumbling|shattered|broken|collapsed|decaying)\b", re.I)
RUIN_TEXT = re.compile(r"crumbled away|half as high|roof (?:has |have )?fallen in|broken battlements|eroded battlements|roof has been decimated", re.I)
OPEN_NAME = re.compile(r"\b(?:atop|top of|roof|rooftop|battlements?)\b", re.I)
OPEN_TEXT = re.compile(r"\b(?:not enclosed|standing on (?:the|a) roof|embrasures|open to the sky)\b", re.I)
SKY_WORDS = re.compile(r"\b(?:roof of|on the roof|rooftop|not enclosed|open to the sky|embrasures|battlements|roof (?:has |have )?fallen in|crumbled away)\b", re.I)
ENCLOSED_WORDS = re.compile(r"\b(?:ceiling|chamber|room|windows?)\b", re.I)
WALL_WORDS = re.compile(r"\b(?:wall|walls|rampart|ramparts)\b", re.I)
TOP_WORDS = re.compile(r"\b(?:top of|roof|rooftop|battlements?|parapets?|crenel\w*)\b", re.I)
OUT_AREAS = re.compile(r"moria|rivendell", re.I)
OWN_HOUSE = "space:house-"
WHOLE_SITE = frozenset({"fortress"})
KITS = (("bree_brick", ("red_brick", "f0dcd0")), ("bree_stone", ("ashlar", "c6bca8")), ("bree_board", ("timber", "b8a48c")), ("bree_blind", ("plaster", "d8ccb4")),
        ("fornost", ("ashlar", "dbd8ce")), ("old_stone", ("ashlar", "d6cfc2")), ("finish_log", ("log", "ffdfb5")), ("havens_timber", ("carved_wood", "e4dfd2")),
        ("rivendell", ("pale_ashlar", "e8e4da")), ("orc_logs", ("log", "8a7560")), ("orc_hides", ("plank", "8a6c56")), ("orc_watch", ("timber", "8a6c56")), ("orc_stone", ("rock", "8a847a")))
STUFF = {"dressed_stone": ("ashlar", "b4ab9a"), "ashlar": ("ashlar", "b4ab9a"), "rough_stone": ("rubble", "c2bcae"), "rubble": ("rubble", "c2bcae"),
         "hewn_rock": ("rock", "a8a298"), "brick": ("red_brick", "f0dcd0"), "timber": ("timber", "8a6c56"), "plank": ("plank", "ac9c88"),
         "earth": ("rubble", "9a8466")}
PLAIN = ("stone", "c8c4bc")
BARE_SIDE = re.compile(r"\b(?:hand)?rails? on all sides (?:but|except|save)(?: for)? the (north|south|east|west)\b", re.I)
WOODEN = re.compile(r"\bwooden (?:[\w-]+ )?(?:watch)?tower\b", re.I)
UNDER_WALL = re.compile(r"\bunder the wall\b", re.I)
BRICKED = re.compile(r"\bbuilt of (?:\w+ )?bricks?\b", re.I)
HUES = {"black": "4c4a48", "white": "eae6dc", "red": "b0705a", "green": "8e9c80", "grey": "a4a29c", "gray": "a4a29c"}
HUE_WORDS = re.compile(r"\b(black|white|red|green|grey|gray)(?:[ -](?!and\b|or\b)\w+)?[ -](?:stone|stones|marble|brick|bricks|walls?|tower)\b", re.I)
WEAR = {"worn": 0.94, "neglected": 0.88, "abandoned": 0.84, "forgotten": 0.82, "ruined": 0.78}
SLIT = "14110e"
CAPS = frozenset({"tower_roof", "tower_parapet", "tower_merlon"})
LEG = 0.5
SET_BACK = 0.04
TRIM = frozenset({"tower_course", "tower_corbel", "tower_roof"})
ROOF_PLANS = ("elven_roofs.json", "shack_roofs.json")
SKIES_PATH = ROOT / "data" / "overlays" / "readings_skies.json"
HIDE_WORDS = re.compile(r"\b(?:leather|hides?) (?:canopy|roof)\b|\broof (?:of|made of)\b[^.]{0,40}\b(?:leather|hides)\b", re.I)
DARK_ROOF = re.compile(r"\broof in (?:\w+ )?darkness\b|\bdarkness (?:cloaks|covers|shrouds) the roof\b", re.I)
YARD_WORDS = re.compile(r"\b(?:palisade|yard|courtyard|stockade)\b", re.I)
EARTHEN = frozenset({"earth", "dirt", "grass", "mud"})
WOODS = frozenset({"timber", "log", "plank", "carved_wood"})
MERLON_WORDS = re.compile(r"\b(?:merlons?|battlements?|crenel\w*|embrasures?)\b", re.I)
SLIT_WORDS = re.compile(r"\b(?:(?:arrow[- ]?)?slits?|loop-?holes?|windows?|embrasures?|openings?)\b", re.I)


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
    kit: str = ""
    tone: str = ""
    state: str = ""
    tint: tuple[float, ...] = (1.0, 1.0, 1.0)
    bed: float = 0.0
    elsewhere: bool = False
    roof: str = ""
    hide: bool = False
    yard: bool = False
    crowned: bool = False
    opened: bool = False


def hidden_under(room: Room) -> bool:
    return room.hide or bool(HIDE_WORDS.search(room.text))


def canopy_kept() -> bool:
    return CANOPY_OVER_BODY in MAP_ROOF_PATH.read_text(encoding="utf-8")


def open_yard(room: Room, floor: str) -> bool:
    return room.cell[2] == 0 and floor in EARTHEN and not named(room) and bool(YARD_WORDS.search(f"{room.name} {room.text}"))


def said(rooms: list[Room], words: re.Pattern) -> bool:
    return any(words.search(f"{r.name} {r.text}") for r in rooms)


def fitting(stuff: tuple[str, str], rooms: list[Room], words: re.Pattern) -> bool:
    return stuff[0] not in WOODS or said(rooms, words)


def named(room: Room) -> bool:
    return bool(NAMED.search(room.name)) and not AWAY.search(room.name)


def tower_room(room: Room) -> bool:
    if WRECK.search(room.name) or BALCONY.search(room.name):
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


def hall(room: Room, at: dict) -> bool:
    if not room.roofed or not room.key or room.air or tower_room(room):
        return False
    frame, x, y = spot_of(room)
    for way in room.ways & set(SIDES):
        other = at.get((frame, x + STEPS[way][0], y + STEPS[way][1], room.cell[2]))
        if other is not None and other.roofed and not other.air and not tower_room(other):
            return True
    return False


def stack(by_level: dict[int, Room], room: Room, halls: set[str]) -> list[Room]:
    levels = sorted(z for z, other in by_level.items() if z >= 0 and not other.air and not other.yard and other.id not in halls)
    at = levels.index(room.cell[2])
    low = high = at
    while low > 0 and joined(by_level[levels[low - 1]], by_level[levels[low]]):
        low -= 1
    while high + 1 < len(levels) and joined(by_level[levels[high]], by_level[levels[high + 1]]):
        high += 1
    return [by_level[z] for z in levels[low:high + 1]]


def base_of(by_level: dict[int, Room], rooms: list[Room]) -> int:
    under = [z for z, other in by_level.items() if 0 <= z < rooms[0].cell[2] and other.roofed and not other.air]
    return max(under) + 1 if under else 0


def refusal(rooms: list[Room], column: list[Room]) -> str:
    top = rooms[-1]
    if top.cell[2] <= 0:
        return "no storey above the ground"
    words = " ".join(f"{r.name} {r.text}" for r in rooms)
    below = [r for r in column if 0 <= r.cell[2] < top.cell[2] and not r.air]
    if any(r.elsewhere for r in rooms):
        return "has its own closed outside"
    if any(r.bodied for r in rooms):
        return "already has a body"
    if any(OUT_AREAS.search(r.area) for r in rooms):
        return "Moria or Rivendell"
    buried = top.cave and not any(r.kit for r in rooms)
    if (rooms[0].cave and not tower_room(rooms[0])) or buried:
        return "cave or rock"
    if any(r.tree for r in rooms) or TREE.search(words) or (not top.roofed and PLATFORM.search(top.name)):
        return "tree or platform"
    if POSTS.search(" ".join(f"{r.name} {r.text}" for r in (*below, *rooms))) or any(not r.roofed and r.name.startswith("Under ") for r in below) or any(r.yard for r in below):
        return "stands on posts"
    if any(not r.straight for r in rooms):
        return "rooms off their cells"
    if not top.roofed and top.ways & set(SIDES) and (WALL_WORDS.search(top.name) or re.search(r"\bbattlements?\b", top.name, re.I)):
        return "a wall top"
    if below:
        lowest = min(below, key=lambda r: r.cell[2])
        if not lowest.roofed and STREET.search(lowest.name) and len(lowest.ways & set(SIDES)) >= 2:
            return "over a street"
    return ""


def beside(spot: tuple, other: tuple) -> bool:
    return spot[0] == other[0] and abs(spot[1] - other[1]) + abs(spot[2] - other[2]) <= 1


def towers(at: dict) -> tuple[dict[tuple, list[Room]], dict[tuple, str]]:
    found: dict[tuple, dict[int, Room]] = defaultdict(dict)
    held = columns(at)
    halls = {r.id for r in at.values() if hall(r, at)}
    towered = {(spot_of(r), r.key) for r in at.values() if r.key and tower_room(r)}
    halls -= {r.id for r in at.values() if (spot_of(r), r.key) in towered}
    for room in sorted(at.values(), key=lambda r: int(r.id)):
        if (room.cell[2] > 0 or (room.cell[2] == 0 and room.roofed)) and not room.air and not room.yard and tower_room(room):
            spot = spot_of(room)
            found[spot].update({r.cell[2]: r for r in stack(held[spot], room, halls)})
    taken: dict[tuple, list[Room]] = {}
    refused: dict[tuple, str] = {}
    for spot, by_level in found.items():
        rooms = [by_level[z] for z in sorted(by_level)]
        if rooms[-1].cell[2] <= 0:
            continue
        why = refusal(rooms, list(held[spot].values()))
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

    def box(self, part: str, origin: tuple[float, float, float], size: tuple[float, float, float], material: str, colour: str, layer: str = "wall") -> None:
        if min(size) <= 0.001:
            return
        self.rows.append({"key": f"tower/{len(self.rows)}", "part": part, "shape": "box", "role": "exterior", "layer": "roof" if part in CAPS else layer,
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


def extent(row: dict) -> list[tuple[float, float]]:
    return [(o - s / 2, o + s / 2) for o, s in zip(row["origin"], row["size"], strict=True)]


def meets(a: list, b: list, axis: int) -> bool:
    return all(min(a[i][1], b[i][1]) - max(a[i][0], b[i][0]) > 0.002 for i in range(3) if i != axis)


def recess(rows: list[dict]) -> list[dict]:
    boxes = [(row["part"], extent(row)) for row in rows]
    for row, (part, box) in zip(rows, boxes, strict=True):
        if part not in TRIM:
            continue
        for axis in (0, 2):
            ends = list(box[axis])
            for end, inward in ((0, 1), (1, -1)):
                at = box[axis][end]
                flush = any(p == "tower_wall" and abs(b[axis][end] - at) < 0.002 and meets(box, b, axis) for p, b in boxes)
                if flush and not any(p == part and abs(b[axis][1 - end] - at) < 0.002 and meets(box, b, axis) for p, b in boxes):
                    ends[end] = at + inward * SET_BACK
            row["origin"][axis] = round((ends[0] + ends[1]) / 2, 3)
            row["size"][axis] = round(ends[1] - ends[0], 3)
    return rows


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


def ruined(room: Room) -> bool:
    return bool(RUIN_NAME.search(room.name) or RUIN_TEXT.search(room.text)) or room.kit.endswith("_ruined")


def open_top(room: Room) -> bool:
    return bool(OPEN_NAME.search(room.name) or OPEN_TEXT.search(room.text))


def open_sky(top: Room) -> bool:
    words = f"{top.name} {top.text}"
    return top.roofed and top.roof not in ("half", "holed") and (ruined(top) or open_top(top)) and bool(SKY_WORDS.search(words)) and not ENCLOSED_WORDS.search(words)


def unceiled(table: dict, at: dict) -> list[str]:
    found: set[str] = set()
    by_id = {r.id: r for r in at.values()}
    stacks: dict[tuple, list[Room]] = defaultdict(list)
    for spot, room in at.items():
        stacks[spot[:3]].append(room)
    for plan in table.values():
        if not any(row["part"] == "tower_wall" for row in plan.get("placements", [])):
            continue
        for rid in plan["rooms"]:
            room = by_id.get(rid)
            if room is None:
                continue
            top = max(stacks[(room.frame, *room.cell[:2])], key=lambda r: r.cell[2])
            if plan["storey"] in (0, top.cell[2]) and open_sky(top) and top.opened and not DARK_ROOF.search(top.text):
                found.update((top.id, *top.mates))
    return sorted(found, key=int)


def shaded(colour: str, by: float, tint: tuple[float, ...]) -> str:
    return "".join(f"{min(255, round(int(colour[i:i + 2], 16) * by * tint[i // 2])):02x}" for i in (0, 2, 4))


def known_kit(kit: str) -> bool:
    return any(kit.startswith(name) for name, _ in KITS)


def stuff_of(rooms: list[Room], own: list[Room] | None = None) -> tuple[str, str]:
    mine = next((r.kit for r in own or [] if known_kit(r.kit)), "")
    kit = mine or next((r.kit for r in rooms if r.kit), "")
    walls = next((r.walls for r in rooms if r.walls in STUFF), "")
    built = STUFF["timber"] if any(WOODEN.search(f"{r.name} {r.text}") for r in rooms) else STUFF.get(walls, PLAIN)
    material, colour = next((pair for name, pair in KITS if kit.startswith(name)), built)
    if any(BRICKED.search(r.text) for r in rooms):
        material, colour = STUFF["brick"]
    said = next((m.group(1).lower() for r in rooms for m in [HUE_WORDS.search(r.text)] if m), "")
    hue = said or next((r.tone for r in rooms if r.tone in HUES), "")
    tint = next((r.tint for r in rooms if r.tint != (1.0, 1.0, 1.0)), (1.0, 1.0, 1.0))
    return material, shaded(HUES.get(hue, colour), WEAR.get(next((r.state for r in rooms if r.state in WEAR), ""), 1.0), tint)


def broken_edge(rows: Rows, side: str, shift: tuple, span: tuple, floor: float, door: bool, turn: int, stuff: tuple) -> None:
    step = (span[1] - span[0]) / len(RAGGED)
    for i in range(len(RAGGED)):
        near = span[0] + step * i
        if door and abs(near + step / 2) < DOOR_WIDE / 2:
            continue
        along_side(rows, "tower_broken", side, shift, (near, near + step), floor, floor + RAGGED[(i + turn) % len(RAGGED)], MIDDLE, THICK, stuff)


def body(part: list[Room], stacks: dict[tuple, list[Room]], held: dict, bases: dict[tuple, int]) -> list[dict]:
    anchor = part[0]
    level = anchor.cell[2]
    spots = {r.cell[:2] for r in part}
    around = [r for p in part for r in stacks[spot_of(p)]]
    stuff = stuff_of(around, part)
    slitted, merloned = fitting(stuff, around, SLIT_WORDS), fitting(stuff, around, MERLON_WORDS)
    rows = Rows()
    for room in part:
        spot = room.cell[:2]
        rooms = {r.cell[2]: r for r in stacks[spot_of(room)]}
        base = bases.get(spot_of(room), 0)
        top = max(rooms)
        high = top if level == 0 else level
        at_top = high == top
        broken = at_top and ruined(rooms[high])
        closed = rooms[high].roofed and not broken and not (at_top and open_top(rooms[high]))
        hide = at_top and hidden_under(rooms[high])
        shift = ((spot[0] - anchor.cell[0]) * CELL_UNITS, -(spot[1] - anchor.cell[1]) * CELL_UNITS)
        foot = -level * LEVEL_HEIGHT + min(-DEEP, room.bed - SUNK)
        for turn, side in enumerate(SIDES):
            near = (spot[0] + STEPS[side][0], spot[1] + STEPS[side][1])
            if near in spots:
                continue
            next_door = stacks.get((room.frame, *near), [])
            span = run_of(side, spot, spots)
            for storey in range(base, high + 1 if closed else high):
                if covered(next_door, level, storey):
                    continue
                floor = (storey - level) * LEVEL_HEIGHT
                low = foot if storey == 0 else floor
                door = doored(held[spot_of(room)], storey, side)
                wall(rows, side, shift, span, low, floor + LEVEL_HEIGHT, floor, door, stuff)
                if storey:
                    along_side(rows, "tower_course", side, shift, span, floor - 0.32, floor - 0.04, MIDDLE + 0.12, THICK, stuff)
                if not door and slitted:
                    along_side(rows, "tower_slit", side, shift, (-0.2, 0.2), floor + 1.5, floor + 2.9, OUTER + 0.04, 0.08, ("paint", SLIT))
                    along_side(rows, "tower_lintel", side, shift, (-0.55, 0.55), floor + 2.9, floor + 3.2, OUTER + 0.08, 0.16, stuff)
            if not at_top or covered(next_door, level, high):
                continue
            head = (high - level) * LEVEL_HEIGHT + (LEVEL_HEIGHT if closed else 0.0)
            if broken:
                broken_edge(rows, side, shift, span, head, side in rooms[high].ways, turn + spot[0] + spot[1], stuff)
                continue
            if hide:
                continue
            if stuff[0] not in WOODS:
                along_side(rows, "tower_corbel", side, shift, span, head - 0.55, head - 0.05, MIDDLE + 0.3, THICK, stuff)
            if closed:
                if merloned:
                    merlons(rows, side, shift, span, head + CAP, stuff)
                along_side(rows, "tower_parapet", side, shift, span, head, head + CAP, MIDDLE, THICK, stuff)
            elif (open_top(rooms[high]) or TOP_WORDS.search(f"{rooms[high].name} {rooms[high].text}")) and not rooms[high].parapet and side not in rooms[high].ways:
                along_side(rows, "tower_parapet", side, shift, span, head, head + 0.9, MIDDLE, THICK, stuff)
                if merloned:
                    merlons(rows, side, shift, span, head + 0.9, stuff)
        if at_top and closed and not hide:
            head = (high - level + 1) * LEVEL_HEIGHT
            rows.box("tower_roof", (shift[0], head + CAP / 2 - 0.05, shift[1]), (CELL_UNITS - 2 * THICK + 0.4, CAP, CELL_UNITS - 2 * THICK + 0.4), *stuff)
    return recess(rows.rows)


def stilts(room: Room, column: dict[int, Room]) -> list[dict]:
    level, stuff = room.cell[2], STUFF["timber"]
    roofed = room.roofed and room.cell[2] == max(z for z, other in column.items() if not other.air)
    rows = Rows()
    foot = -level * LEVEL_HEIGHT + min(-DEEP, room.bed - SUNK)
    head = LEVEL_HEIGHT if roofed else 1.1 + SET_BACK
    inset = HALF - LEG
    for x in (-inset, inset):
        for z in (-inset, inset):
            rows.box("tower_post", (x, (foot + head) / 2, z), (LEG, head - foot, LEG), *stuff)
    for storey in range(1, level + 1):
        floor = (storey - level) * LEVEL_HEIGHT
        rows.box("tower_deck", (0.0, floor - 0.18, 0.0), (CELL_UNITS - 0.4, 0.28, CELL_UNITS - 0.4), *stuff)
        held = column.get(storey)
        for side in SIDES:
            brace = inset if side in ("north", "south") else inset - 0.11
            along_side(rows, "tower_brace", side, (0.0, 0.0), (-brace, brace), floor - 0.8, floor - 0.55, inset, 0.22, stuff)
            if held is not None and side not in held.ways and side not in BARE_SIDE.findall(held.text):
                rail = inset if side in ("north", "south") else inset - 0.09
                along_side(rows, "tower_rail", side, (0.0, 0.0), (-rail, rail), floor + 0.9, floor + 1.1, inset, 0.18, stuff)
    if roofed and not hidden_under(room):
        rows.box("tower_roof", (0.0, LEVEL_HEIGHT + CAP / 2 - 0.05, 0.0), (CELL_UNITS - 0.2, CAP, CELL_UNITS - 0.2), *stuff)
    return rows.rows


def host_of(at: dict, room: Room, mates: dict) -> tuple[Room, set[str]] | None:
    frame, x, y = spot_of(room)
    near = {side: at.get((frame, x + step[0], y + step[1], 0)) for side, step in STEPS.items()}
    walled = {side for side, other in near.items() if other is not None and other.roofed}
    hosts = [other for side, other in near.items() if side in walled and other.key == other.id and mates[(other.key, 0)] == 1 + len(other.mates)]
    return (min(hosts, key=lambda r: int(r.id)), walled) if hosts else None


def annex(room: Room, host: Room, walled: set[str]) -> list[dict]:
    stuff = stuff_of([room])
    shift = ((room.cell[0] - host.cell[0]) * CELL_UNITS, -(room.cell[1] - host.cell[1]) * CELL_UNITS)
    head = room.cell[2] * LEVEL_HEIGHT
    slitted = fitting(stuff, [room], SLIT_WORDS)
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
            wall(rows, side, shift, span, floor + (min(-DEEP, room.bed - SUNK) if storey == 0 else 0.0), floor + LEVEL_HEIGHT, floor, False, stuff)
            if slitted:
                along_side(rows, "tower_slit", side, shift, (-0.2, 0.2), floor + 1.5, floor + 2.9, OUTER + 0.04, 0.08, ("paint", SLIT))
                along_side(rows, "tower_lintel", side, shift, (-0.55, 0.55), floor + 2.9, floor + 3.2, OUTER + 0.08, 0.16, stuff)
    if not hidden_under(room):
        rows.box("tower_roof", (shift[0], head - CAP / 2 - 0.05, shift[1]), (CELL_UNITS, CAP, CELL_UNITS), *stuff)
    return recess(rows.rows)


def curtain(at: dict, room: Room) -> list[dict]:
    frame, x, y = spot_of(room)

    def ground(dx: int, dy: int) -> Room | None:
        return at.get((frame, x + dx, y + dy, 0))

    rows = Rows()
    for side, step in STEPS.items():
        under = ground(*step)
        away = (-step[0], -step[1])
        if under is None or not UNDER_WALL.search(under.name):
            continue
        if any((frame, x + away[0], y + away[1], z) in at for z in (0, 1)):
            continue
        for edge, over in STEPS.items():
            open_beside = [ground(*over), ground(away[0] + over[0], away[1] + over[1])]
            if edge in (side, OPPOSITE[side]) or not all(r is not None and not r.roofed for r in open_beside):
                continue
            span = (-HALF, HALF - 0.2) if away[0] + away[1] < 0 else (-HALF + 0.2, HALF)
            shift = (away[0] * CELL_UNITS, -away[1] * CELL_UNITS)
            foot = min(-DEEP, room.bed - SUNK)
            along_side(rows, "tower_curtain", edge, shift, span, foot, LEVEL_HEIGHT, MIDDLE, THICK, stuff_of([room]))
    return rows.rows


def plans(at: dict) -> tuple[dict[str, dict], dict[tuple, str]]:
    stacks, refused = towers(at)
    canopy = canopy_kept()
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
    bases = {spot: base_of(held[spot], rooms) for spot, rooms in stacks.items()}
    hosted: dict[tuple, tuple[Room, set[str]]] = {}
    for spot, rooms in sorted(stacks.items()):
        foot = rooms[0]
        if foot.cell[2] <= 0 or any(0 <= z < foot.cell[2] for z in held[spot]):
            continue
        found = host_of(at, foot, mates)
        if found:
            hosted[spot] = found
    for (key, level), part in sorted(parts.items(), key=lambda item: (item[0][1], item[0][0])):
        part.sort(key=lambda r: (r.id != key, int(r.id)))
        every = [i for r in part for i in (r.id, *r.mates)]
        if mates.get((key, level), len(every)) != len(every):
            for room in part:
                refused.setdefault(spot_of(room), "part of a larger house")
                bases[spot_of(room)] = level + 1
            continue
        bare = not canopy and any(hidden_under(r) for r in part)
        rows = [] if part[0].crowned or bare else body(part, stacks, held, bases)
        if rows:
            made[part[0].id] = {"rooms": every, "storey": level, "family": "castle", "placements": rows}
    for spot, (host, walled) in hosted.items():
        foot = stacks[spot][0]
        entry = made.setdefault(host.id, {"rooms": [host.id, *host.mates], "storey": 0, "family": "castle"})
        held_rows = entry.get("annex", [])
        stubs = annex(foot, host, walled) + [dict(row, origin=[row["origin"][0] + (foot.cell[0] - host.cell[0]) * CELL_UNITS, row["origin"][1],
                                                              row["origin"][2] - (foot.cell[1] - host.cell[1]) * CELL_UNITS]) for row in curtain(at, foot)]
        entry["annex"] = held_rows + [dict(row, key=f"tower/{len(held_rows) + i}") for i, row in enumerate(stubs)]
    for spot in [s for s, why in refused.items() if why == "stands on posts"]:
        column = held[spot]
        upper = [r for z, r in sorted(column.items()) if z > 0 and not r.air]
        if not all(r.straight for r in upper):
            continue
        del refused[spot]
        for room in (r for r in upper if not r.crowned and (canopy or not hidden_under(r))):
            made[room.id] = {"rooms": [room.id, *room.mates], "storey": room.cell[2], "family": "castle", "placements": stilts(room, column)}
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


def roofed_by_plan() -> set[str]:
    return {str(rid) for name in ROOF_PLANS for rid in json.loads((HOUSE_KIT / name).read_text(encoding="utf-8")).get("roofs", {})}


def land(world_data: Path):
    head, heights = frame_land_file.split((world_data / "frame_land.bin").read_bytes())
    per, reach = head["per"], OUTER / CELL_UNITS

    def lowest(frame: str, x: int, y: int) -> float:
        entry = head["frames"].get(frame)
        if not entry:
            return 0.0
        found = []
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                column = math.floor((x + i * reach + 0.5 - entry["west"]) * per)
                row = math.floor((entry["north"] + 0.5 - y - j * reach) * per)
                if 0 <= column < entry["wide"] * per and 0 <= row < entry["deep"] * per:
                    found.append(struct.unpack_from("<h", heights, entry["offset"] + 2 * (row * entry["wide"] * per + column))[0] / 100)
        return round(min(found, default=0.0), 2)

    return lowest


def laid_rooms(world_data: Path) -> dict[tuple[str, int, int, int], Room]:
    from bake.layout_py import map_buildings, map_layout
    from tools.house_lab import laid_town

    made, world = laid_town.laid()
    layout, catalogue = made.state.layout, world.catalogue
    records = map_buildings.records(world, layout, catalogue.rooms, {})
    baked = json.loads(gzip.decompress((world_data / "rooms.json.gz").read_bytes()))["rooms"]
    bodied = planned_rooms()
    bed = land(world_data)
    roofs = roofed_by_plan()
    skies = json.loads(SKIES_PATH.read_text(encoding="utf-8"))["rooms"]
    floors: dict[str, str] = {}
    keys: dict[str, object] = {}
    for cluster in records["clusters"].values():
        if cluster.get("roof", {}).get("model_over"):
            bodied.update(str(r) for r in cluster["rooms"])
    places = json.loads((HOUSE_KIT / "forts.json").read_text(encoding="utf-8"))["places"]
    at: dict[tuple[str, int, int, int], Room] = {}
    shared: dict[tuple[str, int, int, int], list[Room]] = defaultdict(list)
    for key in catalogue.rooms:
        rid = str(key)
        frame = map_layout.frame_of(layout, key)
        row = baked.get(rid, {})
        x, y, z = map_layout.cell_of(layout, key)
        cell = (x, y, z + int(layout.lifted.subs.get(key, 0)))
        centre = map_layout.centre_of(layout, key)
        look = row.get("look", {})
        materials = look.get("materials", {})
        kit = str(row.get("kit", ""))
        exits = row.get("exits", {})
        floors[rid] = str(materials.get("floor", ""))
        keys[rid] = key
        server = str(catalogue.rooms[key].get("server_id", ""))
        ways = open_ways(exits)
        styles = [json.dumps(row.get("edge_styles", [])), json.dumps(look.get("hand", []))]
        shared[(frame, *cell)].append(Room(
            id=rid, name=catalogue.name(key), text=" ".join(str(row.get("text", "")).split()), area=catalogue.field(key, "area", ""),
            cell=cell, roofed=row.get("sky") == "roofed", roof=str(row.get("roof_state", "")), walls=str(materials.get("walls", "")),
            kit=kit, tone=str(materials.get("tone", "")), state=str(materials.get("state", "")), tint=tuple(row.get("wall_tint", (1.0, 1.0, 1.0))[:3]), bed=bed(frame, x, y),
            ways=ways, parapet=any("parapet" in s or "battlement" in s for s in styles),
            tree=bool(row.get("tree_platform")), cave=bool(row.get("cave")) or bool(row.get("under_rock")),
            bodied=rid in bodied, key=str(records["keys"].get(key, "")), frame=frame,
            straight=abs(centre[0] - cell[0]) < 0.01 and abs(centre[1] - cell[1]) < 0.01,
            crowned=rid in roofs, opened=skies.get(f"mume:{server}", {}).get("sky") == "open",
            air=falls(row), flights=ways & {"up", "down"},
            elsewhere=built_elsewhere(frame, str(map_layout.space(layout, frame).get("icon", "")), places)))
    towered = {spot_of(r) for rooms in shared.values() for r in rooms if tower_room(r)}
    for spot, rooms in shared.items():
        if spot_of(rooms[0]) in towered:
            rooms = [with_own_facts(r, world.resolve(keys[r.id]), floors[r.id]) for r in rooms]
        at[spot] = merged(rooms)
    return at


def with_own_facts(room: Room, facts: dict, floor: str) -> Room:
    own = str(facts.get("wall_kit") or "")
    return replace(room, kit=own if known_kit(own) else room.kit, hide=(facts.get("materials") or {}).get("roof") == "hide", yard=open_yard(room, floor))


def open_ways(exits: dict) -> frozenset[str]:
    return frozenset(way for way, exit_ in exits.items() if exit_.get("visible", True) and "hidden" not in exit_.get("flag_words", []))


def built_elsewhere(frame: str, icon: str, places: dict) -> bool:
    if frame.startswith(OWN_HOUSE) and icon == "tower":
        return True
    return any(key.split("|")[0] == frame and any(shape.get("kind") in WHOLE_SITE for shape in place["shapes"]) for key, place in places.items())


def falls(row: dict) -> bool:
    exits = row.get("exits", {})
    if "down" not in open_ways(exits):
        return False
    down = exits["down"]
    flags = down.get("flag_words", [])
    return row.get("sky") != "roofed" and "fall" in flags and "climb" not in flags and bool(re.search(r"\b(?:falling|fall|plummet|plunge)\b", str(row.get("text", "")), re.I))


def merged(rooms: list[Room]) -> Room:
    rooms = sorted(rooms, key=lambda r: (r.air, not tower_room(r), int(r.id)))
    first = rooms[0]
    rest = [r for r in rooms[1:] if r.air == first.air]
    return replace(first, ways=frozenset().union(first.ways, *(r.ways for r in rest)), flights=frozenset().union(first.flights, *(r.flights for r in rest)),
                   tree=first.tree or any(r.tree for r in rest), cave=first.cave or any(r.cave for r in rest),
                   bodied=first.bodied or any(r.bodied for r in rest),
                   hide=first.hide or any(r.hide for r in rest), mates=tuple(r.id for r in rest if first.key and r.key == first.key))


def text_of(table: dict, unroofed: list[str]) -> str:
    lines = [f'{json.dumps(anchor)}: {json.dumps(plan, separators=(",", ":"))}' for anchor, plan in sorted(table.items(), key=lambda item: int(item[0]))]
    return '{"crowns": {\n' + ",\n".join(lines) + '\n},\n"unceiled": ' + json.dumps(unroofed, separators=(",", ":")) + "}\n"


def main(argv: list[str]) -> int:
    args = [a for a in argv[1:] if a != "--check"]
    world_data = Path(args[0]) if args else ROOT / "data" / "world"
    at = laid_rooms(world_data)
    table, refused = plans(at)
    if "--check" in argv:
        held = TABLE_PATH.read_text(encoding="utf-8") if TABLE_PATH.exists() else ""
        if held == text_of(table, unceiled(table, at)):
            return 0
        print(f"{TABLE_PATH.relative_to(ROOT)} has drifted: run python3 tools/house_lab/tower_bodies.py")
        return 1
    unroofed = unceiled(table, at)
    TABLE_PATH.write_text(text_of(table, unroofed), encoding="utf-8")
    by_id = {r.id: r for r in at.values()}
    for anchor, plan in sorted(table.items(), key=lambda item: int(item[0])):
        room = by_id[anchor]
        print("BODY", anchor, plan["storey"], ",".join(plan["rooms"]), triangles(plan.get("placements", [])), "annex", triangles(plan.get("annex", [])), room.area, "|", room.name, "|", room.text[:160])
    for spot, why in sorted(refused.items()):
        rooms = [r for c, r in sorted(at.items()) if c[:3] == spot]
        print("NOT", ",".join(r.id for r in rooms), why, "|", rooms[0].name)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
