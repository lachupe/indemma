"""A place as the cave shell reads it from the finished bake: its rooms, who owns their walls, and how they join.

The shell owns every room carved from living rock, however neatly: its finish (natural, rough, finished) sets how straight its walls
are. A room whose walls were really built keeps its kit (the user, strong origin), and the shell stops at its side. Exits alone decide what joins (the user,
2026-11-12); rooms that touch with no exit keep a rib of rock between them."""
from __future__ import annotations

import collections
import functools
import gzip
import json
import math
import re
from dataclasses import dataclass, field, replace

from bake.cave_shell import space, tone, ways
from bake.mapxml import default_map, read_map

from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)


@dataclass(frozen=True)
class Size:
    """A hollow's size for its folk, over the plain cave's: ceiling (mesh.HEIGHT), plan (field.room_shape()'s share), ways' radius, and the
    headroom what hangs keeps over the walk (formations.HEAD)."""
    height: float = 1.0
    plan: float = 1.0
    way: float = 1.0
    head: float = 1.0


# FEAT.453 B (the user, 2026-12-01: "Note, that warrens has to host huge almost 3m big trolls. It seems quite small at the moment."): a troll
# hold's hollows stand for trolls about 3 m tall (Trix, 3.75 m). One unit is one metre (docs/current/assets-and-models.md): passages about
# 4.6 m high and 4 m and more across, chambers near 6 m, a high hall 7.4.


def folk_size(folk):
    """The Size of a hollow dug for `folk` ("troll" or ""): data/folk_sizes.json's `cave` columns (bake/folk.py cave_of(), the one home)."""
    from bake import folk as folks
    return Size(**folks.cave_of(folk))
# A troll hold: its area's name or its own names trolls (the Troll Warrens; Troll Lair, Troll Burrow, Lair of the Hill Trolls...).
TROLL_WORDS = re.compile(r"\btrolls?\b|\btroll(?:-|'s\b)|\btrollish\b", re.I)


# A room its words call big (FEAT.453 B, the troll holds' halls: 6858 "a surprisingly large cavern", 6867 "This immense circular arena",
# 109504 "An enormous cavern opens up here"): a size word before what holds it, in its name or its first two sentences; not a neighbour
# seen from it ("a spacious cavern opens to the south", 109501), nor a cave-in ("A massive cave-in", 109748).
BIG_WORDS = re.compile(r"\b(?:large|immense|enormous|huge|vast|spacious|expansive|massive|great|giant|grand|cavernous)\b(?:[ ,]+\w+){0,2}?[ ,]+"
                       r"(?:cavern|chamber|hall|cave|arena|grotto|lair|den)s?\b(?!-)(?![^.;]{0,25}\bopens? (?:up )?(?:to|towards?) the\b)", re.I)
HALL_PLAN = 1.15      # a big room of a hold for big folk takes this much more of its cell, and a high hall's ceiling (mesh.HEIGHT "high")


def big_of(name, desc):
    """Whether a room's words call it big (BIG_WORDS)."""
    first = " ".join(re.split(r"(?<=[.!?])\s+", " ".join((desc or "").split()))[:2])
    return bool(BIG_WORDS.search(name or "") or BIG_WORDS.search(first))


def folk_of(name, area):
    """Who a room was dug for: "troll" where its area or its name names trolls, else ""."""
    return "troll" if TROLL_WORDS.search(area or "") or TROLL_WORDS.search(name or "") else ""
OWNED_KITS = {"": "natural", "cut_rock": "rough"}
FINISHES = ("natural", "rough", "finished")
CAVE_TERRAINS = ("TUNNEL", "CAVERN", "INDOORS")
WET_TERRAINS = ("WATER", "SHALLOW", "RAPIDS", "UNDERWATER")     # a room of water of any depth or speed: the shell lays a bed under its face
WORD_CHAMBER = re.compile(r"\b(hall|cavern|cavehall|chamber|grotto|den|lair|room|cave)\b", re.I)
WORD_PASSAGE = re.compile(r"\b(passage|tunnel|crevice|crack|corridor|shaft|stair|stairs|bend|junction|fork)\b", re.I)
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
TOUCH = 1e-3          # cells: two rectangles this close share a side
SHARED_LEAST = 0.2    # cells: the least length of a shared side


INDOOR_CAVE = re.compile(r"\b(caves?|caverns?|grotto|grot|tunnels?|burrows?|den|lair|hole|pits?|mines?|hollow|chasm|crevice|fissure|cleft|warrens?|delvings?|passages?|excavations?|shafts?|crawlway)\b", re.I)
CAVE_NAME = re.compile(r"\b(caves?|caverns?|grottos?|grottoes)\b", re.I)   # a name that says cave: the name wins over a people's kit (the user, 2026-11-26)
DUG_WORDS = re.compile(r"\b(hewn|carved|chiselled|chiseled|dug|delved|excavat\w*|mines?|mining|quarr(y|ies)|worked|cut)\b", re.I)
CAVE_WATER = re.compile(r"\bunderground (?:lake|pool|pond|mere)s?\b", re.I)   # standing water of the cave's own in a room's words (FIX.655)
ROAD_WORDS = re.compile(r"(\w's Way|^The \w+ Way)$")
# The words-first owner rule in a cave place (block B2, decided by Fable 2026-11-28, ADR 0136's name rule widened): a room under the rock whose
# NAME holds a cave word and whose name and words name no builder is the shell's, rough where hands cut it (cave_words_owner()).
CAVE_WORDS = re.compile(r"\b(caves?|caverns?|grottos?|grottoes|burrows?|tunnels?|passages?|passageways?|crevasses?|crevices?|dens?|lairs?"
                        r"|pits?|holes?|warrens?)\b", re.I)
BUILDER_WORDS = re.compile(r"\b(marble|bricks?|brickwork|masonry|masons?|ashlar|built|cellars?|dwarven|dwarf|dwarves|dwarvish|halls?|pillars?"
                           r"|pillared|columns?|colonnade|stonework|flagstones?|paved|mosaic|statues?|throne|lined|walled)\b", re.I)   # "lined", "walled": 120321 Stone-lined Passage
HAND_CUT_WORDS = re.compile(r"\b(hewn|carved|chisell?ed|chisel|mines?|mining|delved|excavat\w*|quarr(?:y|ies))\b", re.I)
CAVE_PLACE_SHARE = 0.5      # share of a place's rooms the shell draws, at least, for it to be a cave place (cave_place())
ROCK_DOORS = ("boulder", "heap", "kit", "slab")   # a door of rock: rubble in the arch the shell carves, with no frame


GROWTH_WORDS = re.compile(r"\b(?:stalagmites?|stalactites?|dripstone|flowstone)\b", re.I)


def wall_art(path="data/props/murals.json"):
    """{room id: the sides its wall art is on}, from the reading of the rooms' words (data/props/murals.json `walls`, keyed by the game's stable key, each
    naming its room "<id> <name>"). "all" and "any" are every side: which one the game picks is its own."""
    try:
        with open(path) as handle:
            walls = json.load(handle).get("walls", {})
    except (OSError, ValueError):
        return {}
    out = {}
    for row in walls.values():
        if not isinstance(row, dict) or not str(row.get("room", "")).split(" ")[0].isdigit():
            continue
        sides = set()
        for piece in row.get("pieces", []):
            for side in piece.get("sides", []):
                sides |= {"north", "east", "south", "west"} if side in ("all", "any") else {side}
        if sides:
            out[str(row["room"]).split(" ")[0]] = tuple(sorted(sides & {"north", "east", "south", "west"}))
    return out

def cell_of(room):
    """A room's integer cell (x, y): its middle in cells, rounded as the game's grid does."""
    return (math.floor(room.west + room.width / 2 + 0.5), math.floor(room.south + room.height / 2 + 0.5))


def covers_cell(room, cell):
    """Whether `room`'s rectangle holds the middle of `cell` (x, y)."""
    return room.west <= cell[0] <= room.west + room.width and room.south <= cell[1] <= room.south + room.height


def stacked_over(near, far, direction):
    """RoomLayout.stacked(): `far` is right over `near` (direction "up") or right under it ("down"), one storey off, in one cell. The game's cell of a
    room a hand centred between cells (a sized room, 118902 Lofty Cavern) is not its rectangle's middle rounded, so such a room is in the cell of the
    other where its rectangle holds that cell's middle (way_placement_smoke, s1130k: 118904 Long Slope over it was not linked). Any room of the
    frame, shell or not (s1130k: a shell room's way down over a built cellar, 102618 over 102625, stood apart from the cellar's way up)."""
    if far is None or far.storey - near.storey != (1 if direction == "up" else -1):
        return False
    a, b = cell_of(near), cell_of(far)
    if a == b:
        return True
    if centred(near) and not centred(far):
        return covers_cell(far, a)
    if centred(far) and not centred(near):
        return covers_cell(near, b)
    return False


def centred(room):
    """Whether `room`'s middle is a cell's middle (the game's grid; a hand's centre between cells is not)."""
    return abs((room.west + room.width / 2) % 1.0) < 1e-6 and abs((room.south + room.height / 2) % 1.0) < 1e-6


def spot_ways(place, sides, kinds, hidden):
    """place.way_spots: every vertical way of a shell room at the spot the rules give it (ways.shell_anchor()), the ways up first. A way down right
    over the room under it (stacked_over()) is that room's way up seen from the top (RoomWays.linked(): the game links them): linked where the
    bake placed that way up (a shell room's); where the room under is not a shell room the game places its way up by its own rules, so the bake
    writes no spot for the way down and cuts no shaft for it (the game links it and cuts its hole: CaveShellDraw.cut_holes())."""
    rooms = place.rooms
    # The ways up first: a way down right under one is that way seen from the top. Of a room's two ways one way (11713's two ways down, to 11613
    # and to 11681 under it, s1130k), the stacked one last: it is the one the game links, so its decision stands.
    order = sorted(place.vertical, key=lambda v: (v[1] != "up", stacked_over(rooms[v[0]], rooms.get(v[2]), v[1])))
    for k, d, other, way in order:
        near = rooms[k]
        far = rooms.get(other)
        stacked = stacked_over(near, far, d)
        if stacked and d == "down" and (other, "up") not in place.way_spots and not far.shell:
            place.way_spots.pop((k, d), None)
            continue
        depths = ways.shell_depths(sides.get(k, ()))
        if stacked and d == "up":
            depths = ways.stacked_depths(depths, ways.shell_depths(sides.get(other, ())))
        anchor = ways.shell_anchor(d, kinds[(k, d)], cell_of(near), cell_of(far) if far is not None else None, sides.get(k, ()), depths)
        joined_down = stacked and d == "down" and (other, "up") in place.way_spots
        if joined_down:
            anchor = ways.linked(place.way_spots[(other, "up")], ways.OWN_KIND.get(kinds[(k, d)], kinds[(k, d)]))
        place.way_spots[(k, d)] = dict(anchor, hidden=(k, d) in hidden, linked=joined_down)


@dataclass
class Room:
    id: str
    name: str
    terrain: str
    west: float
    south: float
    width: float
    height: float
    storey: int
    floor: float
    kit: str
    owner: str               # "natural", "rough", "finished" (the shell's) or "built" (its kit stays)
    chamber: bool
    shape: str = "rect"      # "rect" or "circle"
    ceiling: float = 0.0     # units over the floor; 0: by its kind (mesh.HEIGHT)
    unseen: bool = False     # the ceiling is lost in darkness
    reach: dict = field(default_factory=dict)   # side letter -> units the hollow runs on past the room: seen, not walked
    hall: str = ""           # the vast place it is one with
    tone: str = ""           # what its text says of its rock (tone.TONES)
    stone: str = ""          # what its text makes its walls: "ice" or "" (tone.stone_of_text(); the frame's stone, tone.stone_of())
    named_growth: bool = False   # its text names dripstone: it grows more (formations.py)
    big: bool = False              # its words call it big (big_of()): a hall in a hold for big folk
    folk: str = ""                 # who it was dug for, by the area's or its own name (folk_of(), folk_size()): "troll" or ""
    ground: tuple = ("", "")       # (walls, floor) its words dig through earth or mud (tone.ground_of_text(), FEAT.453 B)
    tree: tuple = ("", "")         # (walls, floor) of a tree's hollow: wood inside a trunk, web walls on bark boughs (tone.trees_of_frame(), step 7)
    overlays: dict = field(default_factory=dict)   # {overlay: 0..1} its words lay over its rock (tone.overlays_of_text(), FEAT.453)
    tint: tuple = (1.0, 1.0, 1.0)  # its surface's colour over the frame's rock, in linear light (tone.tint_of(); set by step.py)
    art_sides: tuple = ()        # the sides its wall art is on (data/props/murals.json): the shell prepares a flat face there (field.py)
    sides: str = ""              # its frame row's side letters (SIDES order): KIT_LETTER where the kit stage walls that side (kit_walls())

    @property
    def centre(self):
        return ((self.west + self.width / 2) * CELL, (self.south + self.height / 2) * CELL)

    @property
    def half(self):
        return (self.width * CELL / 2, self.height * CELL / 2)

    @property
    def form(self):
        """The shape of its hollow (field.FINISHES): its finish, a tree's round tube where its walls are wood or web (FEAT.453 step 7), a
        burrow where earth or mud walls are dug rough or left natural (FEAT.453 B)."""
        if self.tree[0] and self.owner != "finished":
            return "tree"
        if self.owner in ("natural", "rough") and self.ground[0]:
            return "burrow"
        return self.owner

    @property
    def size(self):
        """How much bigger its hollow is drawn for who lives there (folk_size())."""
        size = folk_size(self.folk)
        return replace(size, plan=size.plan * HALL_PLAN) if self.big and self.folk else size

    @property
    def wet(self):
        return self.terrain in WET_TERRAINS

    @property
    def shell(self):
        return self.owner != "built"


@dataclass
class Place:
    frame: str
    rooms: dict
    links: list = field(default_factory=list)     # (a, b, way, path): a level exit between two of the shell's rooms on one storey, its walking line
    stubs: list = field(default_factory=list)     # (room, (dx, dy), kind, across): a level exit from a shell room to anything else
    ribs: list = field(default_factory=list)      # (a, b, (x0, y0, x1, y1)): two shell rooms touching with no exit, their shared side
    vertical: list = field(default_factory=list)  # (room, way up or down, other room, kind): cut in step 3
    way_spots: dict = field(default_factory=dict) # (room, "up" | "down") -> the anchor ways.shell_anchor() gives the way: where the shell cuts its footprint (cut_ways())
    secrets: list = field(default_factory=list)   # (room, (dx, dy), its direction, other room): an end of a hidden level exit, solid rock here (secrets.py)
    doors: dict = field(default_factory=dict)     # "room:side" -> {leaf, other, clear}: a door of the cave's own rock
    top: float = 2.6                              # how high the rock's top stands over the floor in the map view
    voids: list = field(default_factory=list)     # the deathtraps nobody draws (a fall into a shaft): their cells stay open below them
    closings: list = field(default_factory=list)  # (built room, side, (x0, y0, x1, y1), (dx, dy)): rock the shell closes behind a ruined kit (closing_sides())

    def open_over(self, storey):
        """The rectangles (x0, y0, x1, y1, in units) where a void on `storey` or above it opens the column down through `storey`: down to the
        first room under it that is not a void (what one falls onto), whose storey and those below keep their rock."""
        def rect(r):
            return (r.centre[0] - r.half[0], r.centre[1] - r.half[1], r.centre[0] + r.half[0], r.centre[1] + r.half[1])

        def meets(a, b):
            return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]
        out = []
        for v in self.voids:
            if v.storey < storey:
                continue
            own = rect(v)
            caught = any(o not in self.voids and storey <= o.storey < v.storey and meets(own, rect(o)) for o in self.rooms.values())
            if not caught:
                out.append(own)
        return out

    def storeys(self):
        return sorted({r.storey for r in self.rooms.values() if r.shell})

    def on(self, storey):
        return [r for r in self.rooms.values() if r.storey == storey and r.shell]

    def built_on(self, storey):
        return [r for r in self.rooms.values() if r.storey == storey and not r.shell and r not in self.voids]


def shared_side(a: Room, b: Room):
    """The side rooms `a` and `b` share as (x0, y0, x1, y1) in units, or None."""
    ax0, ay0, ax1, ay1 = a.west, a.south, a.west + a.width, a.south + a.height
    bx0, by0, bx1, by1 = b.west, b.south, b.west + b.width, b.south + b.height
    over_x, over_y = min(ax1, bx1) - max(ax0, bx0), min(ay1, by1) - max(ay0, by0)
    if abs(over_x) < TOUCH and over_y > SHARED_LEAST:
        x = max(ax0, bx0)
        return (x * CELL, max(ay0, by0) * CELL, x * CELL, min(ay1, by1) * CELL)
    if abs(over_y) < TOUCH and over_x > SHARED_LEAST:
        y = max(ay0, by0)
        return (max(ax0, bx0) * CELL, y * CELL, min(ax1, bx1) * CELL, y * CELL)
    return None


def carved_finish(kit: str, facts: dict) -> str:
    """The shell's finish for a kit whose rock is cut, or a people's kit on a natural cave (the bake's kit facts: `hewn`, `family`), "" for a kit
    of real walls. The orcs' (orcish, orcish_hewn: "signs of crude toolwork", the Troll Caves 118903) are caves, rough; the dwarves' cut rock
    (dwarven_cut) runs clean and square, finished. Masonry, timber and houses (dwarven, mannish, elven_house, the ruined ones: family worked,
    not hewn) keep their kit (the user, 2026-11-25: "orc wall kit - that's also caves, isn't it?")."""
    if not kit or not (kit.startswith("orcish") or facts.get("hewn") or facts.get("family") == "natural"):
        return ""
    return "finished" if kit.startswith("dwarven") else "rough"


HALL_POCKET = 4   # rooms: an orc pocket this small inside a people's halls is the halls' own rooms the orcs hold


def hold_with_the_hall(rooms: dict, by_orcs: set) -> None:
    """Orcs living in another people's halls (Moria's Dingy Passage 37487 among dwarven rooms) keep the halls' walls: a group of rooms the
    shell took only for their orc kit, at most HALL_POCKET rooms, joined on its storey to built rooms and to no other cave room, is built.
    An orc lair of its own (the Troll Caves, Goblin-town) touches cave rooms or no hall at all and stays rock."""
    seen = set()
    for start in sorted(by_orcs):
        if start in seen:
            continue
        group, todo, hall, cave = set(), [start], False, False
        while todo:
            k = todo.pop()
            if k in group:
                continue
            group.add(k)
            for o in rooms.values():
                if o.id == k or o.storey != rooms[k].storey or not shared_side(rooms[k], o):
                    continue
                if o.id in by_orcs:
                    todo.append(o.id)
                elif o.shell:
                    cave = True
                elif o.owner == "built":
                    hall = True
        seen |= group
        if hall and not cave and len(group) <= HALL_POCKET:
            for k in group:
                rooms[k].owner = "built"


def cave_place(rooms) -> bool:
    """Whether a place is a cave with people's rooms in it rather than a people's halls with caves in them: CAVE_PLACE_SHARE of its rooms or more
    are the shell's (frame_rooms()'s answer without the cave-words rule): the Troll Caves, a smugglers' burrow; not Moria (18%). The share STANDS IN
    for a place-level builder sign (who built the place as a whole), which no reading gives yet (decided by Fable, 2026-11-28): a halls place keeps
    its "Passage" and "Tunnel" rooms' kits until that sign, or the user's word on Moria's plain tunnels, decides them."""
    return sum(r.shell for r in rooms.values()) >= CAVE_PLACE_SHARE * max(1, len(rooms))


def cave_words_owner(kit: str, terrain: str, name: str, sky: str, desc: str) -> str:
    """The cave-words rule of a cave place: "rough" or "natural" for a kitted room under the rock (CAVE_TERRAINS) whose name holds a cave word
    (CAVE_WORDS) and whose name and words name no builder (BUILDER_WORDS), rough where they say it was cut by hand (HAND_CUT_WORDS); else ""."""
    text = "%s . %s" % (name or "", desc or "")
    if not kit or terrain not in CAVE_TERRAINS or sky != "underground" or not CAVE_WORDS.search(name or "") or BUILDER_WORDS.search(text):
        return ""
    return "rough" if HAND_CUT_WORDS.search(text) else "natural"


def owner_of(kit: str, terrain: str = "CAVERN", name: str = "", sky: str = "underground", carved: str = "", desc: str = "",
             in_cave_place: bool = False) -> str:
    """Who draws a room: the shell ("natural", "rough") or its builder ("built"). An indoor room with no kit is a cave only where its name
    says so: kitless rooms of an inn, a house or an office (the Prancing Pony, a hobbit's kitchen) are not rock. A room of water is the cave's
    where the bake lays it under the rock (its sky, the game's own RoomSky) or its name says cave: an underground lake, stream or rapids
    (12546, 9447, FIX.626) is a bed in the hollow; a swamp, a harbour or a channel between a dungeon's built walls under the sky keeps its look.
    A cavern or tunnel whose words (`desc`) hold the cave's own standing water is the cave's hollow too, whatever people's kit its place gives
    it (FIX.655, 110036 Landing: "a small underground lake", a wooden landing at its edge, under the rock): its hand-worked walls are a finish.
    `in_cave_place`: the room's place is a cave place (cave_place()), where cave words beat a kit (cave_words_owner())."""
    if terrain in WET_TERRAINS:
        if sky != "underground" and not INDOOR_CAVE.search(name):
            return "built"
    elif terrain not in CAVE_TERRAINS or (terrain == "INDOORS" and not kit and not INDOOR_CAVE.search(name)):
        return "built"
    owner = OWNED_KITS.get(kit) or carved or "built"
    if owner == "built" and in_cave_place and cave_words_owner(kit, terrain, name, sky, desc):
        return cave_words_owner(kit, terrain, name, sky, desc)     # in a cave place a cave by its words is the shell's (cave_place())
    if owner == "built" and terrain in ("CAVERN", "TUNNEL") and CAVE_NAME.search(name):
        owner = "natural"     # "Name wins: rock" (the user, 2026-11-26, at 116341 A Secret Cave in Men's walls): a cave by its name is the shell's
    if owner == "built" and terrain in ("CAVERN", "TUNNEL") and CAVE_WATER.search(desc):
        return "rough" if DUG_WORDS.search(desc) else "natural"     # the cave's own lake: rock round it, its builders' work a finish
    if owner == "natural" and ROAD_WORDS.search(name):
        return "finished"     # a people's named road through the rock (Durin's Way): hewn clean and square
    if owner == "natural" and DUG_WORDS.search(name):
        return "rough"        # dug by hands: runs nearly straight
    return owner


def walking_path(a: Room, b: Room):
    """The walking line between two rooms as points. Rooms that share a side (adjacent): straight from each room's middle to the middle of the
    shared side, the mouth where the line crosses it (FIX.729: an L with a leg along a room's middle line put the mouth off the middle's view,
    behind the room's own hollow edge, when the rooms lie offset). Rooms that share no side: the straight line."""
    side = shared_side(a, b)
    if not side:
        return [a.centre, b.centre]
    x0, y0, x1, y1 = side
    pts = [a.centre, ((x0 + x1) / 2, (y0 + y1) / 2), b.centre]
    out = [pts[0]]
    for q in pts[1:]:
        if abs(q[0] - out[-1][0]) + abs(q[1] - out[-1][1]) > 1e-6:
            out.append(q)
    return out


def runs_through(a, b, others):
    """Whether the straight way between two rooms crosses a third room: a map's far exit. Each end is then its own opening in the rock,
    and no tunnel is cut through the rooms between them."""
    if shared_side(a, b):
        return False
    (ax, ay), (bx, by) = a.centre, b.centre
    n = max(2, int(math.hypot(bx - ax, by - ay) / 1.0) + 1)
    for o in others:
        if o is a or o is b or o.storey != a.storey:
            continue
        (cx, cy), (hx, hy) = o.centre, o.half
        for i in range(n):
            t = i / (n - 1)
            if abs(ax + (bx - ax) * t - cx) < hx and abs(ay + (by - ay) * t - cy) < hy:
                return True
    return False


def is_chamber(name: str, terrain: str) -> bool:
    if WORD_PASSAGE.search(name) and not WORD_CHAMBER.search(name):
        return False
    return terrain == "CAVERN" or bool(WORD_CHAMBER.search(name))


@functools.lru_cache(maxsize=2)
def sources(edges_path, map_path):
    """The edge table and the map, read once for a run over many caves."""
    with gzip.open(edges_path, "rt") as handle:
        return json.load(handle), read_map(map_path)


def open_shafts():
    """The spaces that show what lies below (the layout's space entry `below: shown`, Storeys.below_shown(): the chasm of Unqalome).
    Only there is a fall an open shaft one looks down; in any other cave the shell keeps a fall's cells rock, as nothing draws a wall
    round the hole (a platform over a pit stood in the air with loose slabs about it)."""
    from bake import hand_layers
    spaces = hand_layers.read("layout").get("spaces") or {}
    return {k for k, v in spaces.items() if isinstance(v, dict) and str(v.get("below", "")) == "shown"}


def side_leaf(table, edge, room, side) -> str:
    """The leaf the bake chose for room `room`'s face of a door (the edge table's `doors`, one a face): a way out of a cave whose outer face is
    a plank door or a thicket still has a leaf of rock on the cave's side. The edge's own door, which is one face's, where the table has none."""
    face = (table.get("doors") or {}).get("%s:%s" % (room, side))
    door = face if isinstance(face, dict) else edge.get("door") if isinstance(edge.get("door"), dict) else {}
    return str(door.get("leaf_said") or door.get("leaf") or "")


def frame_rooms(table, rows, names, pilot, cave_words=True) -> dict:
    """{room: Room} of one frame's rows with their kit and owner (who draws them: owner_of(), the pilot's finishes, a built room holding
    a cave room's spot, hold_with_the_hall()): the one rule the shell (load()) and the frame's land (bake/frame_land.py shelled()) read.
    In a cave place (cave_place() of that answer) the rooms are owned again with the cave-words rule (owner_of() `in_cave_place`);
    `cave_words` False leaves that out (the cave owner census's before)."""
    rooms = owned_rooms(table, rows, names, pilot, False)
    if cave_words and cave_place(rooms):
        rooms = owned_rooms(table, rows, names, pilot, True)
    return rooms


def owned_rooms(table, rows, names, pilot, in_cave_place) -> dict:
    """frame_rooms() with owner_of()'s `in_cave_place` given."""
    finish = {k: f for f in FINISHES for k in pilot.get("finish", {}).get(f, [])}
    shapes = pilot.get("shape", {})
    mine = [e for e in table["edges"] if e.get("a") in rows or e.get("b") in rows]
    kits = collections.defaultdict(collections.Counter)
    kit_facts = {}
    for e in mine:
        for s in "ab":
            facts = e.get("kit_" + s)
            if e.get(s) in rows and isinstance(facts, dict):
                kits[e[s]][facts.get("kit") or ""] += 1
                kit_facts.setdefault((e[s], facts.get("kit") or ""), facts)
    rooms = {}
    for k, r in rows.items():
        kit = kits[k].most_common(1)[0][0] if kits[k] else ""
        name = names[k]["name"] if k in names else ""
        desc = names[k].get("desc", "") if k in names else ""
        owner = finish.get(k) or owner_of(kit, r[9], name, r[8], carved_finish(kit, kit_facts.get((k, kit), {})), desc, in_cave_place)
        rooms[k] = Room(k, name, r[9], r[0], r[1], r[2], r[3], r[4], r[5], kit, owner, is_chamber(name, r[9]), shapes.get(k, "rect"),
                        sides=str(r[7]) if len(r) > 7 else "")
    for room in rooms.values():      # two rooms laid on one spot: a built one holds it, and the cave room is drawn with it
        if room.shell and any(o.owner == "built" and o.storey == room.storey and o.west < room.centre[0] / CELL < o.west + o.width
                              and o.south < room.centre[1] / CELL < o.south + o.height for o in rooms.values()):
            room.owner = "built"
    hold_with_the_hall(rooms, {k for k, r in rooms.items() if r.shell and k not in finish and r.kit.startswith("orcish")})
    from bake import falls
    for k, room in rooms.items():    # a fall's bottom room is undrawn (the user, 2026-11-25): no hollow; rock, or the open shaft where the place shows it (voids)
        said = names.get(k) or {}
        if "DEATHTRAP" in str(said.get("loadflags", "")) and falls.is_fall(said.get("name", ""), said.get("desc", "")):
            room.owner = "built"
    return rooms


SIDES = ("west", "north", "east", "south")     # Grid.SIDES: the order of a frame row's wall letters (frame_geometry.gd)
KIT_LETTER = "k"           # a row's side letter for a side the kit stage walls (side_frames.COURSE)
ACROSS = 0.05              # cells past a side a room across is looked for
SURROUND_FACE = 0.25       # cells a face of the runtime surround's mesh spans (InstanceSurround.TILE 16 units, 4 faces a tile)
CLOSE_STEP = SURROUND_FACE   # cells between the points along a side where closing_sides() decides


def kit_walls(room, side) -> bool:
    """Whether built room `room`'s kit stands a whole wall along its `side` ("west", ...): its frame row's letter there is KIT_LETTER and its kit
    is not a ruined one (bake/side_kits.py RUINED_KITS: a ruined kit's wall has gaps the shell closes behind, closing_sides()). Where it does, the
    kit's own wall (and its door) stands on the line and the shell stands no face of its own there (block B1: no double wall); anywhere else
    along a side the shell's rock meets, the shell closes it (field.closing_rows()). One test for the bake and the census."""
    from bake import side_kits
    i = SIDES.index(side)
    return len(room.sides) > i and room.sides[i] == KIT_LETTER and room.kit not in frozenset(side_kits.RUINED_KITS.values())


def room_across(rooms, room, side, at):
    """"built" or "shell" for the room of the place on `room`'s storey covering the point just past `side` at plan position `at` (cells),
    None for none."""
    dx, dy = STEP[side]
    px, py = at[0] + dx * ACROSS, at[1] + dy * ACROSS
    for o in rooms.values():
        if o.id != room.id and o.storey == room.storey and o.west < px < o.west + o.width and o.south < py < o.south + o.height:
            return "shell" if o.shell else "built"
    return None


def surround_gives_way(rows, shell):
    """`at` (cells, the row's own frame) -> whether the runtime surround draws no rock there. The surround's mesh draws no face with a corner on
    the shell plane's rock (SurroundMesh, SurroundField.shell_at(); the plane is frame_land.shell_rock(): points nearer a room the shell draws
    than any other room), its faces SURROUND_FACE cells across: so it gives way where a corner of the face round `at` is the shell's, and only
    the shell's own mesh can close it there. `shell`: the rooms the shell draws."""
    import numpy as np
    from bake import frame_land
    order = sorted(rows, key=str)
    mine = [k for k in order if k in shell]
    rects = {k: frame_land.lattice_rect(rows[k]) for k in order}
    h = SURROUND_FACE / 2

    def gives_way(at):
        if not mine:
            return False
        px = np.array([at[0] - h, at[0] + h]) + 0.5     # the lattice's half-cell offset (lattice_rect())
        py = np.array([at[1] - h, at[1] + h]) + 0.5
        return bool(frame_land.shell_rock(rects, mine, order, px, py).any())
    return gives_way


def ways_by_side(edges, rows):
    """{room: {side}} of the sides of the frame's rooms that carry any way: an exit either way (level, sloped, a stair's foot, hidden, far) or
    an edge that is not a closed wall."""
    out = collections.defaultdict(set)
    for e in edges:
        way = e.get("exit_a") or e.get("exit_b") or e.get("kind") not in ("closed", "void")
        for s in "ab":
            if way and e.get(s) in rows and e.get("dir_" + s) in STEP:
                out[e[s]].add(e["dir_" + s])
    return out


def closing_sides(rooms, rows, edges, open_over=None) -> list:
    """[(built room, side, (x0, y0, x1, y1) units, (dx, dy) out of it)]: the rock the shell closes behind a RUINED kit's gaps (block B2 rule 2,
    decided by Fable 2026-11-28). A ruined kit (bake/side_kits.py RUINED_KITS) keeps its broken walls; where the shell owns the rock past a
    side of it, along the stretches beside a shell room or where the runtime surround gives way (surround_gives_way()), the shell stands a flat
    face of its rock there, facing the built room (mesh.jambs(), the face it stands beside a way into a built room: one face a side, never a
    second). Never on a side that carries a way (ways_by_side(): a sloped way, a stair, a hidden or a far exit keep their own openings), never
    over an open shaft (`open_over`: Place.open_over(), the chasm the place shows), never beside a built room (its kit closes it) or where the
    surround keeps its rock, and only on a storey the shell draws."""
    from bake import side_kits
    ruined = frozenset(side_kits.RUINED_KITS.values())
    drawn = {r.storey for r in rooms.values() if r.shell}
    shell = {k for k, r in rooms.items() if r.shell}
    gives_way = surround_gives_way(rows, shell)
    ways = ways_by_side(edges, rows)
    out = []
    for k, room in sorted(rooms.items()):
        if room.shell or room.kit not in ruined or room.storey not in drawn:
            continue
        letters = rows[k][7] if len(rows[k]) > 7 else ""
        shafts = open_over(room.storey) if open_over else []
        for i, side in enumerate(SIDES):
            if i >= len(letters) or letters[i] != KIT_LETTER or side in ways.get(k, ()):
                continue
            dx, dy = STEP[side]
            along = room.height if side in ("west", "east") else room.width
            n = max(1, int(round(along / CLOSE_STEP)))
            x0 = room.west + (room.width if side == "east" else 0.0)
            y0 = room.south + (room.height if side == "north" else 0.0)
            ux, uy = (0.0, 1.0) if side in ("west", "east") else (1.0, 0.0)
            run = None
            for j in range(n + 1):
                closed = False
                if j < n:
                    s = (j + 0.5) * along / n
                    at = (x0 + ux * s, y0 + uy * s)
                    across = room_across(rooms, room, side, at)
                    past = ((at[0] + dx * ACROSS) * CELL, (at[1] + dy * ACROSS) * CELL)
                    closed = (across == "shell" or across is None and gives_way((at[0] + dx * SURROUND_FACE / 2, at[1] + dy * SURROUND_FACE / 2))) \
                        and not any(a <= past[0] <= c and b <= past[1] <= d for a, b, c, d in shafts)
                if closed and run is None:
                    run = j
                elif not closed and run is not None:
                    a, b = run * along / n, j * along / n
                    out.append((k, side, ((x0 + ux * a) * CELL, (y0 + uy * a) * CELL, (x0 + ux * b) * CELL, (y0 + uy * b) * CELL), (dx, dy)))
                    run = None
    return out


def place_voids(frame, rooms, names):
    """The deathtraps nobody draws whose shaft the place shows (open_shafts()): only there; elsewhere a fall stays closed rock (752's pit,
    FIX.639's check)."""
    if frame not in open_shafts():
        return []
    return [r for k, r in rooms.items() if not r.shell and "DEATHTRAP" in str((names.get(k) or {}).get("loadflags", ""))]


def load(frame: str, edges_path="data/world/edges.json.gz", map_path=None, pilot_path="data/cave_shell_pilot.json") -> Place:
    table, names = sources(edges_path, map_path or default_map())
    rows = table["frames"][frame]["rooms"]
    with open(pilot_path) as handle:
        pilot = json.load(handle)
    rooms = frame_rooms(table, rows, names, pilot)
    mine = [e for e in table["edges"] if e.get("a") in rows or e.get("b") in rows]
    art = wall_art()
    for k, room in rooms.items():
        room.tone = pilot.get("tone", {}).get(k, tone.of_text(names[k].get("desc", "") if k in names else ""))
        room.named_growth = bool(GROWTH_WORDS.search(names[k].get("desc", "") if k in names else ""))
        room.stone = tone.stone_of_text(names[k].get("desc", "") if k in names else "")
        room.overlays = tone.overlays_of_text(names[k].get("desc", "") if k in names else "")
        room.big = big_of(names[k].get("name", ""), names[k].get("desc", "")) if k in names else False
        room.folk = folk_of(names[k].get("name", ""), names[k].get("area", "")) if k in names else ""
        room.ground = tone.ground_of_text(names[k].get("name", "") if k in names else "", names[k].get("desc", "") if k in names else "")
        room.art_sides = art.get(k, ())
    trees = tone.trees_of_frame({k: (names[k].get("name", ""), names[k].get("desc", "")) for k, r in rooms.items() if r.shell and k in names})
    for k, tree in trees.items():
        rooms[k].tree = tree
    place = Place(frame, rooms, top=float(pilot.get("top", 2.6)))
    place.voids = place_voids(frame, rooms, names)
    place.closings = closing_sides(rooms, rows, mine, place.open_over if place.voids else None)
    space.fill(place, names, pilot)
    joined = set()
    kinds, hidden = {}, set()
    for e in mine:
        a, b = e.get("a"), e.get("b")
        if not (e.get("exit_a") or e.get("exit_b")) or e.get("kind") == "closed":
            continue
        way = e.get("way_kind") or e.get("kind")
        if e.get("door") and e.get("passage") != "vertical":
            for s, other, d in (("a", b, e.get("dir_a")), ("b", a, e.get("dir_b"))):
                if e.get(s) in rooms and rooms[e[s]].shell and d in STEP and side_leaf(table, e, e[s], d) in ROCK_DOORS:
                    place.doors["%s:%s" % (e[s], d)] = {"leaf": "plug", "other": other}
        if e.get("passage") == "vertical":
            for s, other, d in (("a", b, e.get("dir_a")), ("b", a, e.get("dir_b"))):
                if e.get(s) in rooms and rooms[e[s]].shell:
                    place.vertical.append((e[s], d, other, way))
                    kinds[(e[s], d)] = e.get("way_kind") or "stairs"
                    if (e.get("discovery") or {}).get("secret") or (e.get("discovery") or {}).get("hidden"):
                        hidden.add((e[s], d))
            continue
        if (e.get("discovery") or {}).get("secret") or (e.get("discovery") or {}).get("hidden"):
            for s, other, d in (("a", b, e.get("dir_a")), ("b", a, e.get("dir_b"))):
                if e.get(s) in rooms and rooms[e[s]].shell and d in STEP:
                    place.secrets.append((e[s], STEP[d], d, other))
            continue
        if a in rooms and b in rooms:
            joined.add(frozenset((a, b)))
        if a in rooms and b in rooms and rooms[a].shell and rooms[b].shell and rooms[a].storey == rooms[b].storey \
                and not runs_through(rooms[a], rooms[b], rooms.values()):
            place.links.append((a, b, way, walking_path(rooms[a], rooms[b])))
            continue
        for s, d in (("a", e.get("dir_a")), ("b", e.get("dir_b"))):
            k = e.get(s)
            if k in rooms and rooms[k].shell and d in STEP:
                other = b if s == "a" else a
                place.stubs.append((k, STEP[d], way, other))
    spot_ways(place, ways.open_sides(mine), kinds, hidden)
    shell = [r for r in rooms.values() if r.shell]
    for i, a in enumerate(shell):
        for b in shell[i + 1:]:
            if a.storey == b.storey and frozenset((a.id, b.id)) not in joined:
                side = shared_side(a, b)
                if side:
                    place.ribs.append((a.id, b.id, side))
    return place
