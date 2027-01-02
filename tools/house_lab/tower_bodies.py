from __future__ import annotations

import gzip
import json
import math
import re
import struct
import sys
from collections import defaultdict
from dataclasses import dataclass, field, replace
from functools import partial
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from bake.shared.keys import room_key
from bake.side_pieces import frame_land_file
from tools.house_lab import havens_lookouts, watch_rooms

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
WORKS = r"(?:lighthouse|tower|watchtower|bell-tower|belfry|turret|castle|fort|fortress|keep|gatehouse|battlements?|rampart|citadel|stronghold)s?"
STRONG = r"(?:lighthouse|tower|watchtower|bell-tower|belfry|turret|fort|fortress|gatehouse|battlements?|rampart|citadel|stronghold)s?"
FILLER = r"(?:(?!(?:below|beneath|under|near|outside|behind|beside|from|to|towards?|shadow)\b)[\w'-]+ )"
NAMED = re.compile(rf"\b{WORKS}\b", re.I)
SPIRE = r"(?:lighthouse|tower|watchtower|bell-tower|belfry|turret)s?"
SPIRED = re.compile(rf"\b{SPIRE}\b", re.I)
WRECK = re.compile(r"\b(?:toppled|fallen|collapsed)\b", re.I)
AWAY = re.compile(rf"\b(?:near|below|beneath|under|before|outside|behind|beside|shadow of|to|towards?|of the way to)\b[\w' -]*?\b{WORKS}\b", re.I)
STANDS_IN = re.compile(rf"\b(?:in|inside|within|atop|on top of|at the top of|at the base of|on the roof of|a floor of|(?:main|ground|top|upper|lower) floor of|ruins of)\s+(?:the |a |an |this ){FILLER}{{0,3}}?{STRONG}\b", re.I)
IN_SPIRE = re.compile(rf"\b(?:in|inside|within|atop|on top of|at the top of|at the base of|on the roof of|a floor of|(?:main|ground|top|upper|lower) floor of|ruins of)\s+(?:the |a |an |this ){FILLER}{{0,3}}?{SPIRE}\b", re.I)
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
ENCLOSED_WORDS = re.compile(r"\b(?:ceiling|chamber|room|windows?|partial roof)\b", re.I)
WALL_WORDS = re.compile(r"\b(?:wall|walls|rampart|ramparts)\b", re.I)
TOP_WORDS = re.compile(r"\b(?:top of|roof|rooftop|battlements?|parapets?|crenel\w*)\b", re.I)
OUT_AREAS = re.compile(r"moria|rivendell", re.I)
UNIT = (-0.5, -0.5, 0.5, 0.5)
EDGE = {"north": 3, "east": 2, "south": 1, "west": 0}
INTO = 0.07
BELONGS = re.compile(r"\b(?:tower|watchtower|turret|gatehouse|fort|fortress|garrison|guards?|guard ?room|sentry|sentries|watchman|watchmen)\b", re.I)
GONE = re.compile(r"\b(?:missing|gone|collapsed|(?:huge|large|gaping) hole)\b", re.I)
ITS_WALL = re.compile(r"\b(north|south|east|west)(?:ern)? wall\b", re.I)
NO_SLITS = re.compile(r"\b(?:no (?:arrow[ -]?)?(?:slits|windows)|not a window)\b", re.I)
ONLY_SLITS = re.compile(r"\bonly\b[^.]*?\bslits (?:in|on) the (north|south|east|west)(?:ern)? wall\b", re.I)
ROOF_PLANS = ("elven_roofs.json", "shack_roofs.json")
MATERIALS_PATH = ROOT / "data" / "overlays" / "readings_materials.json"
HAND_PATH = ROOT / "data" / "overlays" / "layout_hand.json"
SHELLS = "res://data/house_kit/shells/"
NEAR = 2
KITS = (("bree_brick", ("red_brick", "f0dcd0")), ("bree_stone", ("ashlar", "c6bca8")), ("bree_board", ("timber", "b8a48c")), ("bree_blind", ("plaster", "d8ccb4")),
        ("fornost", ("ashlar", "dbd8ce")), ("old_stone", ("ashlar", "d6cfc2")), ("finish_log", ("log", "ffdfb5")), ("havens_timber", ("carved_wood", "e4dfd2")),
        ("rivendell", ("pale_ashlar", "e8e4da")), ("orc_logs", ("log", "8a7560")), ("orc_hides", ("plank", "8a6c56")), ("orc_watch", ("timber", "8a6c56")), ("orc_stone", ("rock", "8a847a")))
KITS_WITHOUT_TOLD_WALLS = (("havens", ("even_plaster", "c7cfcf")),)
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
CAPS = frozenset({"tower_roof", "tower_parapet", "tower_merlon", "tower_frame", "tower_pane"})
LEG = 0.5
SET_BACK = 0.04
OWN_WALLS = frozenset({"tower_wall", "tower_broken"})
TRIM = frozenset({"tower_course", "tower_corbel", "tower_roof"})
UNDER_FLOOR = 0.05
UNFORTIFIED = frozenset({"even_plaster"})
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
    rect: tuple[float, float, float, float] = UNIT
    flights: frozenset[str] = field(default_factory=frozenset)
    kit: str = ""
    tone: str = ""
    state: str = ""
    tint: tuple[float, ...] = (1.0, 1.0, 1.0)
    bed: float = 0.0
    roof: str = ""
    doors: tuple[tuple[int, float, float], ...] | None = None
    floors: tuple[tuple[float, float, float, float], ...] = ()
    hide: bool = False
    yard: bool = False
    crowned: bool = False
    glazed: bool = False
    lent: bool = False
    opened: bool = False
    rise: float = 0.0
    stairs: frozenset[str] = frozenset()
    stable: str = ""


def hidden_under(room: Room) -> bool:
    return room.hide or bool(HIDE_WORDS.search(room.text))


def canopy_kept() -> bool:
    return CANOPY_OVER_BODY in MAP_ROOF_PATH.read_text(encoding="utf-8")


def bare_without_cover(room: Room, canopy: bool) -> bool:
    return hidden_under(room) and not (canopy and room.hide)


def open_yard(room: Room, floor: str) -> bool:
    return room.cell[2] == 0 and floor in EARTHEN and not named(room) and bool(YARD_WORDS.search(f"{room.name} {room.text}"))


def said(rooms: list[Room], words: re.Pattern) -> bool:
    return any(words.search(f"{r.name} {r.text}") for r in rooms)


def fitting(stuff: tuple[str, str], rooms: list[Room], words: re.Pattern) -> bool:
    return stuff[0] not in WOODS | UNFORTIFIED or said(rooms, words)


def named(room: Room) -> bool:
    return bool(NAMED.search(room.name)) and not AWAY.search(room.name)


def tower_room(room: Room) -> bool:
    if WRECK.search(room.name) or BALCONY.search(room.name):
        return False
    if not room.roofed and WAYSIDE.search(room.name):
        return False
    return named(room) or bool(STANDS_IN.search(room.text))


def lone(room: Room) -> bool:
    spired = bool(SPIRED.search(room.name)) and not AWAY.search(room.name)
    return room.cell[2] == 0 and room.roofed and tower_room(room) and (spired or bool(IN_SPIRE.search(room.text)))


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
    if low.roofed and not low.key and not low.bodied and tower_room(high) and BELONGS.search(f"{low.name} {low.text}"):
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
    if top.cell[2] <= 0 and not lone(top):
        return "no storey above the ground"
    words = " ".join(f"{r.name} {r.text}" for r in rooms)
    below = [r for r in column if 0 <= r.cell[2] < top.cell[2] and not r.air]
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
    floored = any(r.roofed and 0 < r.cell[2] < top.cell[2] for r in rooms)
    if not floored and not top.roofed and top.ways & set(SIDES) and (WALL_WORDS.search(top.name) or re.search(r"\bbattlements?\b", top.name, re.I)):
        return "a wall top"
    if below:
        lowest = min(below, key=lambda r: r.cell[2])
        if not lowest.roofed and STREET.search(lowest.name) and len(lowest.ways & set(SIDES)) >= 2:
            return "over a street"
    return ""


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
        if rooms[-1].cell[2] <= 0 and (not lone(rooms[-1]) or any(z > 0 and not other.air for z, other in held[spot].items())):
            continue
        why = refusal(rooms, list(held[spot].values()))
        if why:
            refused[spot] = why
        else:
            taken[spot] = rooms
    return taken, refused


class Rows:
    def __init__(self) -> None:
        self.rows: list[dict] = []
        self.of = ""

    def box(self, part: str, origin: tuple[float, float, float], size: tuple[float, float, float], material: str, colour: str, layer: str = "wall") -> None:
        if min(size) <= 0.001:
            return
        self.rows.append({"key": f"tower/{len(self.rows)}", "part": part, "shape": "box", "role": "exterior", "layer": "roof" if part in CAPS else layer,
                          "origin": [round(v, 3) for v in origin], "size": [round(v, 3) for v in size], "yaw": 0.0, "pitch": 0.0,
                          "material": material, "colour": colour} | ({"of": self.of} if self.of else {}))


def ground_plan(room: Room) -> tuple[float, float, float, float]:
    west, south, east, north = room.rect
    return room.cell[0] + west, room.cell[1] + south, room.cell[0] + east, room.cell[1] + north


def storey_plan(teller: Room, below: Room | None, over: Room | None = None) -> tuple[float, float, float, float]:
    plan = ground_plan(teller)
    other = below if below is not None and below.rise >= LEVEL_HEIGHT else over if teller.rise >= LEVEL_HEIGHT else None
    if other is None:
        return plan
    under = ground_plan(other)
    both = min(plan[0], under[0]), min(plan[1], under[1]), max(plan[2], under[2]), max(plan[3], under[3])
    return both if abs(area(both) - area(plan) - area(under)) < 0.01 else plan


def area(plan: tuple) -> float:
    return (plan[2] - plan[0]) * (plan[3] - plan[1])


def middle_of(room: Room) -> tuple[float, float]:
    west, south, east, north = ground_plan(room)
    return (west + east) / 2, (south + north) / 2


def shift_to(plan: tuple, anchor: Room) -> tuple[float, float]:
    ax, ay = middle_of(anchor)
    return ((plan[0] + plan[2]) / 2 - ax) * CELL_UNITS, -((plan[1] + plan[3]) / 2 - ay) * CELL_UNITS


def shift_of(room: Room, anchor: Room) -> tuple[float, float]:
    return shift_to(ground_plan(room), anchor)


def doors_of(room: Room, marks: dict | None = None, beyond: dict | None = None) -> tuple[tuple[int, float, float], ...]:
    plan = ground_plan(room)
    found = []
    for side in sorted(room.ways & set(SIDES)):
        far = (beyond or {}).get(side)
        if side in room.stairs and far is not None and far.cell[2] > room.cell[2]:
            continue
        along = SIDES.index(side) % 2
        line = plan[EDGE[side]]
        long = plan[along + 2] - plan[along]
        found.append((along, line, round((plan[along] + plan[along + 2]) / 2 + (marks or {}).get(side, (0.0, 0.0))[along] * long / CELL_UNITS, 3)))
        if far is None or far.frame != room.frame or far.cell[2] == room.cell[2]:
            continue
        other = ground_plan(far)
        low, high = max(plan[along], other[along]), min(plan[along + 2], other[along + 2])
        if high - low > INTO and abs(other[EDGE[OPPOSITE[side]]] - line) < INTO:
            found.append((along, line, round((low + high) / 2, 3)))
    return tuple(found)


def doorways(at: dict) -> dict[tuple[str, int, int], list[tuple[float, float]]]:
    held: dict[tuple[str, int, int], list[tuple[float, float]]] = defaultdict(list)
    for room in at.values():
        for along, line, pos in doors_of(room) if room.doors is None else room.doors:
            held[(room.frame, room.cell[2], along)].append((line, pos))
    return held


def floors_of(at: dict) -> dict[tuple[str, int], list[tuple]]:
    held: dict[tuple[str, int], list[tuple]] = defaultdict(list)
    for room in at.values():
        if not room.air:
            held[(room.frame, room.cell[2])].extend((ground_plan(room), *room.floors))
    return held


def minus(runs: list[tuple], cuts: list[tuple]) -> list[tuple]:
    for low, high in cuts:
        runs = [piece for a, b in runs for piece in ((a, min(b, low)), (max(a, high), b)) if piece[1] - piece[0] > 0.3]
    return runs


def gaps_on(doors: dict, frame: str, level: int, side: str, plan: tuple) -> list[tuple[float, float]]:
    along = SIDES.index(side) % 2
    middle = (plan[along] + plan[along + 2]) / 2
    made: list[tuple[float, float]] = []
    for pos in sorted(pos for line, pos in doors.get((frame, level, along), []) if abs(line - plan[EDGE[side]]) < INTO):
        low, high = (pos - middle) * CELL_UNITS - DOOR_WIDE / 2, (pos - middle) * CELL_UNITS + DOOR_WIDE / 2
        if made and low <= made[-1][1]:
            made[-1] = (made[-1][0], max(made[-1][1], high))
        else:
            made.append((low, high))
    return made


def crosses(side: str, plan: tuple, runs: list[tuple], floors: list[tuple]) -> list[tuple]:
    along = SIDES.index(side) % 2
    edge = plan[EDGE[side]]
    middle = (plan[along] + plan[along + 2]) / 2
    cuts = [((f[along] - middle) * CELL_UNITS, (f[along + 2] - middle) * CELL_UNITS) for f in floors if f[1 - along] + INTO < edge < f[3 - along] - INTO]
    return minus(runs, cuts)


def footing(side: str, plan: tuple, run: tuple, under: list[tuple], foot: float, ground: float) -> float:
    along = SIDES.index(side) % 2
    edge = plan[EDGE[side]]
    middle = (plan[along] + plan[along + 2]) / 2
    near, far = (middle + v / CELL_UNITS for v in run)
    for floor in under:
        if floor[1 - along] - INTO < edge < floor[3 - along] + INTO and min(far, floor[along + 2]) - max(near, floor[along]) > INTO:
            return max(foot, ground - DEEP)
    return foot


def missing_sides(room: Room) -> set[str]:
    return {side.lower() for sentence in re.split(r"(?<=[.!?]) ", room.text) if GONE.search(sentence) for side in ITS_WALL.findall(sentence)}


def slit_sides(room: Room) -> set[str]:
    if NO_SLITS.search(room.text):
        return set()
    only = ONLY_SLITS.findall(room.text)
    return {side.lower() for side in only} if only else set(SIDES)


def slit(rows: Rows, side: str, shift: tuple, span: tuple, floor: float, gaps: list, stuff: tuple) -> None:
    if not span[0] < 0.0 < span[1] or any(low < 0.55 and high > -0.55 for low, high in gaps):
        return
    along_side(rows, "tower_slit", side, shift, (-0.2, 0.2), floor + 1.5, floor + 2.9, OUTER + 0.04, 0.08, ("paint", SLIT))
    along_side(rows, "tower_lintel", side, shift, (-0.55, 0.55), floor + 2.9, floor + 3.2, OUTER + 0.08, 0.16, stuff)


def holds(plan: tuple, x: float, y: float) -> bool:
    return plan[0] < x < plan[2] and plan[1] < y < plan[3]


def run_of(side: str, plan: tuple, part: list[tuple]) -> tuple[float, float]:
    along = 0 if side in ("north", "south") else 1
    edge = plan[{"north": 3, "east": 2, "south": 1, "west": 0}[side]]
    inward = edge - (0.01 if side in ("north", "east") else -0.01)
    half = (plan[along + 2] - plan[along]) / 2 * CELL_UNITS
    ends = []
    for sign, end in ((-1, plan[along]), (1, plan[along + 2])):
        past = [end + sign * 0.01, inward]
        corner = not any(holds(other, *(past if along == 0 else past[::-1])) for other in part)
        reach = half + ((OUTER if along == 0 else OUTER - THICK) - HALF if corner else 0.0)
        ends.append(sign * reach)
    return ends[0], ends[1]


def open_runs(side: str, plan: tuple, span: tuple, near: list[tuple]) -> list[tuple[float, float]]:
    along = 0 if side in ("north", "south") else 1
    out = 1 if side in ("north", "east") else -1
    edge = plan[{"north": 3, "east": 2, "south": 1, "west": 0}[side]]
    middle = (plan[along] + plan[along + 2]) / 2
    runs = [span]
    for other in near:
        low, high = other[1 - along], other[3 - along]
        if not low <= edge + out * 0.01 <= high:
            continue
        cut = [(other[along] - middle) * CELL_UNITS, (other[along + 2] - middle) * CELL_UNITS]
        if cut[1] <= span[0] + 0.3 or cut[0] >= span[1] - 0.3:
            continue
        if other[along] <= plan[along] + 0.01:
            cut[0] = span[0]
        if other[along + 2] >= plan[along + 2] - 0.01:
            cut[1] = span[1]
        runs = [piece for a, b in runs for piece in ((a, min(b, cut[0])), (max(a, cut[1]), b)) if piece[1] - piece[0] > 0.3]
    return runs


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


def place_on(rows, side, shift, part, *args):
    along_side(rows, part, side, shift, *args)


def wall(rows: Rows, side: str, shift: tuple, span: tuple, low: float, high: float, floor: float, gaps: list, stuff: tuple) -> None:
    open_ = [(max(span[0], a), min(span[1], b)) for a, b in gaps if a < span[1] and b > span[0]]
    if not open_:
        along_side(rows, "tower_wall", side, shift, span, low, high, MIDDLE, THICK, stuff)
        return
    if floor - low > 0.001:
        along_side(rows, "tower_wall", side, shift, span, low, floor, MIDDLE, THICK, stuff)
    edges = [span[0], *(v for gap in open_ for v in gap), span[1]]
    for near, far in zip(edges[::2], edges[1::2], strict=True):
        along_side(rows, "tower_wall", side, shift, (near, far), floor, high, MIDDLE, THICK, stuff)
    for gap in open_:
        along_side(rows, "tower_wall", side, shift, gap, floor + DOOR_TALL, high, MIDDLE, THICK, stuff)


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


def ruined(room: Room) -> bool:
    return bool(RUIN_NAME.search(room.name) or RUIN_TEXT.search(room.text)) or room.kit.endswith("_ruined")


def open_top(room: Room) -> bool:
    return bool(OPEN_NAME.search(room.name) or OPEN_TEXT.search(room.text))


def open_sky(top: Room) -> bool:
    words = f"{top.name} {top.text}"
    return top.roof not in ("half", "holed") and (ruined(top) or open_top(top)) and bool(SKY_WORDS.search(words)) and not ENCLOSED_WORDS.search(words)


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
    wooden = any(WOODEN.search(f"{r.name} {r.text}") for r in rooms)
    built = STUFF["timber"] if wooden else STUFF.get(walls, PLAIN)
    told = wooden or any(r.walls in STUFF and not r.lent for r in rooms if r.cell[2] >= 0)
    material, colour = next((pair for name, pair in KITS + (() if told else KITS_WITHOUT_TOLD_WALLS) if kit.startswith(name)), built)
    if any(BRICKED.search(r.text) for r in rooms):
        material, colour = STUFF["brick"]
    said = next((m.group(1).lower() for r in rooms for m in [HUE_WORDS.search(r.text)] if m), "")
    hue = said or next((r.tone for r in rooms if r.tone in HUES), "")
    tint = next((r.tint for r in rooms if r.tint != (1.0, 1.0, 1.0)), (1.0, 1.0, 1.0))
    return material, shaded(HUES.get(hue, colour), WEAR.get(next((r.state for r in rooms if r.state in WEAR), ""), 1.0), tint)


def broken_edge(rows: Rows, side: str, shift: tuple, span: tuple, floor: float, gaps: list, turn: int, stuff: tuple) -> None:
    step = (span[1] - span[0]) / len(RAGGED)
    for i in range(len(RAGGED)):
        near = span[0] + step * i
        for piece in minus([(near, near + step)], gaps):
            along_side(rows, "tower_broken", side, shift, piece, floor, floor + RAGGED[(i + turn) % len(RAGGED)], MIDDLE, THICK, stuff)


def told_by(rooms: dict[int, Room], base: int, high: int, key: str) -> dict[int, Room]:
    told = {high: rooms[high]}
    for storey in range(high - 1, base - 1, -1):
        own = rooms.get(storey)
        told[storey] = own if own is not None and own.roofed and not own.bodied and (own.key in ("", key) or own.stable in watch_rooms.profiles()) else told[storey + 1]
    return told


def body(part: list[Room], stacks: dict[tuple, list[Room]], bases: dict[tuple, int], doors: dict, floors: dict) -> list[dict]:
    anchor = part[0]
    level = anchor.cell[2]
    around = [r for p in part for r in stacks[spot_of(p)]]
    stuff = stuff_of(around, part)
    stuff = next((tuple(watch_rooms.profiles()[r.stable]["finish"]) for r in around if r.stable in watch_rooms.profiles()), stuff)
    slitted, merloned = fitting(stuff, around, SLIT_WORDS), fitting(stuff, around, MERLON_WORDS)
    rows = Rows()
    told: dict[tuple, dict[int, Room]] = {}
    for room in part:
        here = spot_of(room)
        rooms = {r.cell[2]: r for r in stacks[here]}
        told[here] = told_by(rooms, bases.get(here, 0), max(rooms) if level == 0 else level, room.key)
    for room in part:
        spot = room.cell[:2]
        here = spot_of(room)
        rooms = {r.cell[2]: r for r in stacks[here]}
        base = bases.get(here, 0)
        top = max(rooms)
        high = top if level == 0 else level
        at_top = high == top
        broken = at_top and ruined(rooms[high])
        closed = rooms[high].roofed and not broken and not (at_top and open_top(rooms[high]))
        walled = closed or high == 0
        hide = at_top and hidden_under(rooms[high])
        foot = -level * LEVEL_HEIGHT + min(-DEEP, room.bed - SUNK)
        near = []
        for dx in range(-NEAR, NEAR + 1):
            for dy in range(-NEAR, NEAR + 1):
                other = (room.frame, spot[0] + dx, spot[1] + dy)
                if other != here and other not in told:
                    under = {r.cell[2]: r for r in stacks.get(other, [])}
                    if level in under:
                        near.append((stacks[other], under))
        for turn, side in enumerate(SIDES):
            laid: dict[int, tuple] = {}
            for storey in {*range(base, high + 1), high}:
                teller = told[here].get(storey, rooms[high])
                plan = storey_plan(teller, rooms.get(storey - 1), rooms.get(storey + 1))
                own = [storey_plan(c.get(storey, c[max(c)]), *(next((r for r in stacks[other] if r.cell[2] == z), None) for z in (storey - 1, storey + 1)))
                       for other, c in told.items() if other != here]
                wide = plan[2] - plan[0] if side in ("east", "west") else plan[3] - plan[1]
                grow = (wide - 1) / 2 * CELL_UNITS
                shift = shift_to(plan, anchor)
                at_side = (shift[0] + STEPS[side][0] * grow, shift[1] - STEPS[side][1] * grow)
                beside = [storey_plan(under.get(storey, under[level]), under.get(storey - 1), under.get(storey + 1)) for column, under in near if covered(column, level, storey)]
                runs = crosses(side, plan, open_runs(side, plan, run_of(side, plan, own + beside), own + beside), floors.get((room.frame, storey), []))
                laid[storey] = (teller, plan, at_side, runs, gaps_on(doors, room.frame, storey, side, plan))

            for storey in range(base, high + 1 if walled else high):
                teller, plan, at_side, runs, gaps = laid[storey]
                floor = (storey - level) * LEVEL_HEIGHT
                rows.of = f"{spot[0]},{spot[1]},{storey}"
                profile = watch_rooms.profiles().get(teller.stable)
                if side == "north" and profile and profile.get("furnishing") and storey == teller.cell[2]:
                    half_x, half_z = ((plan[i + 2] - plan[i]) * HALF + OUTER - HALF - THICK for i in (0, 1))
                    watch_rooms.furnish(rows, profile["furnishing"], shift_to(plan, anchor), half_x, half_z, floor)
                for run in runs:
                    low = footing(side, plan, run, floors.get((room.frame, -1), []), foot, floor) if storey == 0 else floor
                    if side in missing_sides(teller):
                        if floor - low > 0.001:
                            wall(rows, side, at_side, run, low, floor, floor, [], stuff)
                        broken_edge(rows, side, at_side, run, floor, gaps, turn + spot[0] + spot[1], stuff)
                    elif profile:
                        windows = profile.get("windows", {})
                        cuts = watch_rooms.openings(windows, side, run, gaps)
                        for solid in minus([run], cuts):
                            wall(rows, side, at_side, solid, low, floor + LEVEL_HEIGHT, floor, gaps, stuff)
                        for opening in cuts:
                            watch_rooms.reveal(partial(place_on, rows, side, at_side), opening, low, floor, floor + LEVEL_HEIGHT, windows, OUTER, THICK, stuff)
                    else:
                        wall(rows, side, at_side, run, low, floor + LEVEL_HEIGHT, floor, gaps, stuff)
                        if slitted and side in slit_sides(teller):
                            slit(rows, side, at_side, run, floor, gaps, stuff)
                    if storey:
                        along_side(rows, "tower_course", side, at_side, run, floor - 0.32, floor - 0.04, MIDDLE + 0.12, THICK, stuff)
            if not at_top or (walled and side in missing_sides(rooms[high])):
                continue
            _, plan, at_side, runs, _ = laid[high]
            rows.of = f"{spot[0]},{spot[1]},top"
            over = high + 1 if walled else high
            head = (over - level) * LEVEL_HEIGHT
            runs = crosses(side, plan, runs, floors.get((room.frame, over), []))
            gaps = gaps_on(doors, room.frame, over, side, plan)
            for run in runs:
                if broken:
                    if not open_sky(rooms[high]):
                        broken_edge(rows, side, at_side, run, head, gaps, turn + spot[0] + spot[1], stuff)
                    continue
                if hide:
                    continue
                if stuff[0] not in WOODS:
                    along_side(rows, "tower_corbel", side, at_side, run, head - 0.55, head - 0.05, MIDDLE + 0.3, THICK, stuff)
                if not walled and watch_rooms.profiles().get(rooms[high].stable, {}).get("battlements") == "twisted":
                    for piece in minus([run], gaps):
                        watch_rooms.battlements(partial(place_on, rows, side, at_side), piece, head, MIDDLE, THICK, stuff)
                elif closed:
                    for piece in minus([run], gaps):
                        if merloned:
                            merlons(rows, side, at_side, piece, head + CAP, stuff)
                        along_side(rows, "tower_parapet", side, at_side, piece, head, head + CAP, MIDDLE, THICK, stuff)
                elif (not open_sky(rooms[high]) and not rooms[high].parapet
                      and (open_top(rooms[high]) or TOP_WORDS.search(f"{rooms[high].name} {rooms[high].text}"))):
                    for piece in minus([run], gaps):
                        along_side(rows, "tower_parapet", side, at_side, piece, head, head + 0.9, MIDDLE, THICK, stuff)
                        if merloned:
                            merlons(rows, side, at_side, piece, head + 0.9, stuff)
        if at_top and closed and not hide:
            rows.of = f"{spot[0]},{spot[1]},top"
            plan = storey_plan(told[here][high], rooms.get(high - 1))
            shift = shift_to(plan, anchor)
            head = (high - level + 1) * LEVEL_HEIGHT
            wide, deep = (plan[2] - plan[0]) * CELL_UNITS, (plan[3] - plan[1]) * CELL_UNITS
            inner = wide - 2 * THICK + 0.4, deep - 2 * THICK + 0.4
            if rooms[high].glazed:
                glass_top(rows, shift, head, inner, stuff)
            else:
                rows.box("tower_roof", (shift[0], head + CAP / 2 - 0.05, shift[1]), (inner[0], CAP, inner[1]), *stuff)
    return recess(rows.rows)


def glass_top(rows: Rows, shift: tuple[float, float], head: float, inner: tuple[float, float], stuff: tuple[str, str]) -> None:
    plan = havens_lookouts.glass_roof({"size": [inner[0] / CELL_UNITS, inner[1] / CELL_UNITS], "wall_top": head - 0.1})
    for row in plan["placements"]:
        x, y, z = row["origin"]
        rows.box(row["part"].replace("glass_", "tower_"), (shift[0] + x, y, shift[1] + z), tuple(row["size"]), row["material"], row.get("colour", ""))
    rows.box("tower_roof", (shift[0], head - LEVEL_HEIGHT - CAP / 2 - UNDER_FLOOR, shift[1]), (inner[0], CAP, inner[1]), *stuff)


def floats(rows: list[dict], part: list[Room], held: dict) -> bool:
    under = [held[spot_of(r)].get(r.cell[2] - 1) for r in part]
    return not any(row["part"] in OWN_WALLS for row in rows) and not any(r is not None and r.bodied for r in under)


def stilts(room: Room, column: dict[int, Room]) -> list[dict]:
    level, stuff = room.cell[2], STUFF["timber"]
    roofed = room.roofed and room.cell[2] == max(z for z, other in column.items() if not other.air)
    rows = Rows()
    foot = -level * LEVEL_HEIGHT + min(-DEEP, room.bed - SUNK)
    head = LEVEL_HEIGHT if roofed else 1.1 + SET_BACK
    wide, deep = ((room.rect[i + 2] - room.rect[i]) * CELL_UNITS for i in (0, 1))
    inset_x, inset_z = wide / 2 - LEG, deep / 2 - LEG
    for x in (-inset_x, inset_x):
        for z in (-inset_z, inset_z):
            rows.box("tower_post", (x, (foot + head) / 2, z), (LEG, head - foot, LEG), *stuff)
    for storey in range(1, level + 1):
        floor = (storey - level) * LEVEL_HEIGHT
        rows.box("tower_deck", (0.0, floor - 0.18, 0.0), (wide - 0.4, 0.28, deep - 0.4), *stuff)
        held = column.get(storey)
        for side in SIDES:
            inset, out = (inset_x, inset_z) if side in ("north", "south") else (inset_z, inset_x)
            brace = inset if side in ("north", "south") else inset - 0.11
            along_side(rows, "tower_brace", side, (0.0, 0.0), (-brace, brace), floor - 0.8, floor - 0.55, out, 0.22, stuff)
            if held is not None and side not in held.ways and side not in BARE_SIDE.findall(held.text):
                rail = inset if side in ("north", "south") else inset - 0.09
                along_side(rows, "tower_rail", side, (0.0, 0.0), (-rail, rail), floor + 0.9, floor + 1.1, out, 0.18, stuff)
    if roofed and not hidden_under(room):
        rows.box("tower_roof", (0.0, LEVEL_HEIGHT + CAP / 2 - 0.05, 0.0), (wide - 0.2, CAP, deep - 0.2), *stuff)
    return rows.rows


def host_of(at: dict, room: Room, mates: dict) -> tuple[Room, set[str]] | None:
    frame, x, y = spot_of(room)
    near = {side: at.get((frame, x + step[0], y + step[1], 0)) for side, step in STEPS.items()}
    walled = {side for side, other in near.items() if other is not None and other.roofed}
    hosts = [other for side, other in near.items() if side in walled and other.key == other.id and other.rect == UNIT and mates[(other.key, 0)] == 1 + len(other.mates)]
    return (min(hosts, key=lambda r: int(r.id)), walled) if hosts else None


def annex(room: Room, host: Room, walled: set[str], doors: dict, floors: dict) -> list[dict]:
    stuff = stuff_of([room])
    shift = shift_of(room, host)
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
            gaps = gaps_on(doors, room.frame, storey, side, ground_plan(room))
            low = footing(side, ground_plan(room), span, floors.get((room.frame, -1), []), min(-DEEP, room.bed - SUNK), floor) if storey == 0 else floor
            wall(rows, side, shift, span, low, floor + LEVEL_HEIGHT, floor, gaps, stuff)
            if slitted and side in slit_sides(room):
                slit(rows, side, shift, span, floor, gaps, stuff)
    if not hidden_under(room):
        rows.box("tower_roof", (shift[0], head - CAP / 2 - 0.05, shift[1]), (CELL_UNITS, CAP, CELL_UNITS), *stuff)
    return recess(rows.rows)


def curtain(at: dict, room: Room, doors: dict, floors: dict) -> list[dict]:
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
            x0, y0, x1, y1 = ground_plan(room)
            gaps = gaps_on(doors, frame, 0, edge, (x0 + away[0], y0 + away[1], x1 + away[0], y1 + away[1]))
            for piece in minus([span], gaps):
                low = footing(edge, (x0 + away[0], y0 + away[1], x1 + away[0], y1 + away[1]), piece, floors.get((frame, -1), []), foot, 0.0)
                along_side(rows, "tower_curtain", edge, shift, piece, low, LEVEL_HEIGHT, MIDDLE, THICK, stuff_of([room]))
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
    doors, floors = doorways(at), floors_of(at)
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
        bare = any(bare_without_cover(r, canopy) for r in part)
        rows = [] if part[0].crowned or bare else body(part, stacks, bases, doors, floors)
        if rows and not floats(rows, part, held):
            made[part[0].id] = {"rooms": every, "storey": level, "family": "castle", "placements": rows}
    for spot, (host, walled) in hosted.items():
        foot = stacks[spot][0]
        entry = made.setdefault(host.id, {"rooms": [host.id, *host.mates], "storey": 0, "family": "castle"})
        held_rows = entry.get("annex", [])
        over = shift_of(foot, host)
        stubs = annex(foot, host, walled, doors, floors) + [dict(row, origin=[row["origin"][0] + over[0], row["origin"][1], row["origin"][2] + over[1]]) for row in curtain(at, foot, doors, floors)]
        entry["annex"] = held_rows + [dict(row, key=f"tower/{len(held_rows) + i}") for i, row in enumerate(stubs)]
    for spot in [s for s, why in refused.items() if why == "stands on posts"]:
        column = held[spot]
        upper = [r for z, r in sorted(column.items()) if z > 0 and not r.air]
        del refused[spot]
        for room in (r for r in upper if not r.crowned and not bare_without_cover(r, canopy)):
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


def glazed_by_plan() -> set[str]:
    return {str(rid) for name in ROOF_PLANS for rid, plan in json.loads((HOUSE_KIT / name).read_text(encoding="utf-8")).get("roofs", {}).items() if plan.get("clear_ceiling")}


def shells() -> dict[str, float]:
    held: dict[str, float] = {}
    for space in json.loads(HAND_PATH.read_text(encoding="utf-8"))["spaces"].values():
        model = str(space.get("model", ""))
        if model.startswith(SHELLS):
            shell = json.loads((ROOT / model.removeprefix("res://")).read_text(encoding="utf-8"))
            for room in space["rooms"]:
                held[room] = shell["low"][1] + shell["size"][1]
    return held


def shelled(at: dict, tall: dict[str, float]) -> list[str]:
    inside: dict[tuple, tuple[int, float]] = {}
    for room in at.values():
        if room.stable in tall and room.cell[2] >= 0:
            foot = min(room.cell[2], inside.get(spot_of(room), (room.cell[2], 0.0))[0])
            inside[spot_of(room)] = foot, foot + tall[room.stable] / LEVEL_HEIGHT

    def covered(room: Room) -> bool:
        foot, top = inside.get(spot_of(room), (0, 0.0))
        return foot <= room.cell[2] < top

    return sorted((room.id for room in at.values() if covered(room)), key=int)


def in_shells(at: dict, tall: dict[str, float]) -> dict:
    held = set(shelled(at, tall))
    return {spot: replace(room, bodied=True) if room.id in held else room for spot, room in at.items()}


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
    records = map_buildings.records(world, layout, catalogue.rooms, {}, grouped=False)
    baked = json.loads(gzip.decompress((world_data / "rooms.json.gz").read_bytes()))["rooms"]
    bodied, crowned, glazed = planned_rooms(), roofed_by_plan(), glazed_by_plan()
    bed = land(world_data)
    readings = json.loads(MATERIALS_PATH.read_text(encoding="utf-8"))["rooms"]
    skies = json.loads(SKIES_PATH.read_text(encoding="utf-8"))["rooms"]
    floors: dict[str, str] = {}
    keys: dict[str, object] = {}
    for cluster in records["clusters"].values():
        if cluster.get("roof", {}).get("model_over"):
            bodied.update(str(r) for r in cluster["rooms"])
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
            id=rid, stable=room_key(key, server), name=catalogue.name(key), text=" ".join(str(row.get("text", "")).split()), area=catalogue.field(key, "area", ""),
            cell=cell, roofed=row.get("sky") == "roofed", roof=str(row.get("roof_state", "")), walls=str(materials.get("walls", "")),
            kit=kit, tone=str(materials.get("tone", "")), state=str(materials.get("state", "")), tint=tuple(row.get("wall_tint", (1.0, 1.0, 1.0))[:3]), bed=bed(frame, x, y),
            ways=ways, parapet=any("parapet" in s or "battlement" in s for s in styles),
            tree=bool(row.get("tree_platform")), cave=bool(row.get("cave")) or bool(row.get("under_rock")),
            bodied=rid in bodied, key=str(records["keys"].get(key, "")), frame=frame,
            rect=drawn(centre, map_layout.dims_of(layout, key), cell),
            opened=skies.get(room_key(None, server), {}).get("sky") == "open",
            air=falls(row), flights=ways & {"up", "down"}, crowned=rid in crowned, glazed=rid in glazed,
            lent=readings.get(room_key(key, server), {}).get("materials", {}).get("how", {}).get("walls") == "building"))
    every = {r.id: r for rooms in shared.values() for r in rooms}
    frames = tuple(sorted({r.frame for r in every.values() if tower_room(r)}))
    marks, beyond = defaultdict(dict), defaultdict(dict)
    for side_row in laid_town.laid_out(frames)[1].values():
        for face in side_row["faces"].values():
            marks[face["room"]][face["dir"]] = face["window"]["at"]
            if str(face.get("far", "")) in every:
                beyond[face["room"]][face["dir"]] = every[str(face["far"])]
    stood: dict[tuple, set[int]] = defaultdict(set)
    for room in every.values():
        if room.key:
            stood[(*spot_of(room), room.key)].add(room.cell[2])
    towered = {spot_of(r) for r in every.values() if tower_room(r)}
    for spot, rooms in shared.items():
        if spot_of(rooms[0]) in towered:
            rooms = [with_own_facts(r, world.resolve(keys[r.id]), floors[r.id]) for r in rooms]
        at[spot] = merged([replace(r, doors=doors_of(r, marks.get(r.id), beyond.get(r.id))) for r in rooms], {key for key, levels in stood.items() if len(levels) > 1})
    return in_shells(at, shells())


def with_own_facts(room: Room, facts: dict, floor: str) -> Room:
    own = str(facts.get("wall_kit") or "")
    return replace(room, kit=own if known_kit(own) else room.kit, hide=(facts.get("materials") or {}).get("roof") == "hide", yard=open_yard(room, floor),
                   rise=float(facts.get("ceiling_rise") or 0.0), stairs=frozenset(way for way, form in (facts.get("ways") or {}).items() if form == "stairs"))


def open_ways(exits: dict) -> frozenset[str]:
    return frozenset(way for way, exit_ in exits.items() if exit_.get("visible", True) and "hidden" not in exit_.get("flag_words", []))


def drawn(centre, size, cell: tuple[int, int, int]) -> tuple[float, float, float, float]:
    west, south = (round(float(centre[i]) - cell[i] - float(size[i]) / 2, 3) for i in (0, 1))
    return west, south, round(west + float(size[0]), 3), round(south + float(size[1]), 3)


def falls(row: dict) -> bool:
    exits = row.get("exits", {})
    if "down" not in open_ways(exits):
        return False
    down = exits["down"]
    flags = down.get("flag_words", [])
    return row.get("sky") != "roofed" and "fall" in flags and "climb" not in flags and bool(re.search(r"\b(?:falling|fall|plummet|plunge)\b", str(row.get("text", "")), re.I))


def merged(rooms: list[Room], towering: set[tuple] = frozenset()) -> Room:
    rooms = sorted(rooms, key=lambda r: (r.air, not tower_room(r), (*spot_of(r), r.key) not in towering, int(r.id)))
    first = rooms[0]
    rest = [r for r in rooms[1:] if r.air == first.air]
    kin = [r for r in rest if first.key and r.key == first.key]
    doors = None if all(r.doors is None for r in rooms) else tuple(sorted({d for r in rooms for d in r.doors or ()}))
    return replace(first, ways=frozenset().union(first.ways, *(r.ways for r in kin)), flights=frozenset().union(first.flights, *(r.flights for r in kin)),
                   tree=first.tree or any(r.tree for r in rest), cave=first.cave or any(r.cave for r in rest),
                   bodied=first.bodied or any(r.bodied for r in rest), mates=tuple(r.id for r in kin), doors=doors,
                   hide=first.hide or any(r.hide for r in rest), floors=tuple(ground_plan(r) for r in rest))


def text_of(table: dict, unroofed: list[str], roofed: list[str]) -> str:
    lines = [f'{json.dumps(anchor)}: {json.dumps(plan, separators=(",", ":"))}' for anchor, plan in sorted(table.items(), key=lambda item: int(item[0]))]
    return '{"crowns": {\n' + ",\n".join(lines) + '\n},\n"unceiled": ' + json.dumps(unroofed, separators=(",", ":")) + ',\n"shelled": ' + json.dumps(roofed, separators=(",", ":")) + "}\n"


def main(argv: list[str]) -> int:
    args = [a for a in argv[1:] if a != "--check"]
    world_data = Path(args[0]) if args else ROOT / "data" / "world"
    at = laid_rooms(world_data)
    table, refused = plans(at)
    if "--check" in argv:
        held = TABLE_PATH.read_text(encoding="utf-8") if TABLE_PATH.exists() else ""
        if held == text_of(table, unceiled(table, at), shelled(at, shells())):
            return 0
        print(f"{TABLE_PATH.relative_to(ROOT)} has drifted: run python3 tools/house_lab/tower_bodies.py")
        return 1
    unroofed = unceiled(table, at)
    TABLE_PATH.write_text(text_of(table, unroofed, shelled(at, shells())), encoding="utf-8")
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
