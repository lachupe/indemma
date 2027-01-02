"""A place as the cave shell reads it from the finished bake: its rooms, who owns their walls, and how they join.

The shell owns every room carved from living rock, however neatly: its finish (natural, rough, finished) sets how straight its walls
are. A room whose walls were really built keeps its kit (the user, strong origin), and the shell stops at its side. Exits alone decide what joins (the user,
2026-11-12); rooms that touch with no exit keep a rib of rock between them."""
from __future__ import annotations

import collections
import copy
import gzip
import json
import math
import os
import re
from dataclasses import dataclass, field, replace
from itertools import pairwise

from bake.room_rules.room_facts import death_kind
from bake.shared import vocab
from bake.shared.cave_way_size import way_radius
from bake.cave_shell.frame_rule import WET_TERRAINS
from bake.cave_shell import chasms, isles, laid_floors, openings, pits, space, tight_ways, tone, trunk_hollow, ways, worked, worked_slabs
from bake.side_pieces import shell_rock
from bake.inputs import hillside_spec, room_materials
from bake.edges.edge_index import edges_by_room, edges_of_rows
from bake.shared.mapxml import default_map, read_map
from bake.shared.paths import ROOT
from bake.side_pieces.ruined_kits import RUINED_KITS

from bake.shared.grid import CELL_UNITS as CELL, LEVEL_HEIGHT as LEVEL
from bake.shared import call_cache, code_ran, hand_layer_files, keyed_table, meet, world_io


@dataclass(frozen=True)
class Size:
    """A hollow's size for its folk, over the plain cave's: ceiling (mesh.HEIGHT), plan (StoreyField.make_shape()'s share), ways' radius, and the
    headroom what hangs keeps over the walk (formations.HEAD)."""
    height: float = 1.0
    plan: float = 1.0
    way: float = 1.0
    head: float = 1.0


# FEAT.453 B (the user, 2026-12-01: "Note, that warrens has to host huge almost 3m big trolls. It seems quite small at the moment."): a troll
# hold's hollows stand for trolls about 3 m tall (Trix, 3.75 m). One unit is one metre (docs/current/assets-and-models.md): passages about
# 4.6 m high and 4 m and more across, chambers near 6 m, a high hall 7.4.


def folk_size(folk):
    """The Size of a hollow dug for `folk` ("troll" or ""): data/folk_sizes.json's `cave` columns (bake/inputs/folk.py cave_of(), the one home)."""
    from bake.inputs import folk as folks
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
FINISHES = ("natural", "rough", "finished", "worked")
CAVE_TERRAINS = vocab.terrain("indoor")
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
TOUCH = 1e-3
SHARED_LEAST = 0.2    # cells: the least length of a shared side


ROCK_DOORS = ("boulder", "heap", "kit", "slab")   # a door of rock: rubble in the arch the shell carves, with no frame


GROWTH_WORDS = re.compile(r"\b(stalagmite|stalactite|dripstone|flowstone)s?\b(?![- ]like\b)", re.I)
GROWTH_COMPARISON = re.compile(r"\b(?:like|resembling|without|no)(?:\s+an?)?\s+$", re.I)


def growth_of_text(text):
    return tuple(dict.fromkeys(m[1].lower() for m in GROWTH_WORDS.finditer(text)
                               if not GROWTH_COMPARISON.search(text, 0, m.start())))


PAIR_WORDS = re.compile(r"\b(?:a pair of|two|twin)\b(?:[ ,]+\w+){0,3}?[ ,]+stalactites\b", re.I)


def pair_of_text(text):
    return bool(PAIR_WORDS.search(" ".join(text.split())))


def wall_art():
    """{room id: the sides its wall art is on}, from the reading of the rooms' words (keyed_table.WALL_ART, keyed by the game's stable key, each
    naming its room "<id> <name>"). "all" and "any" are every side: which one the game picks is its own."""
    walls = keyed_table.load(os.path.join(ROOT, keyed_table.WALL_ART))["walls"]
    named = keyed_table.column(walls, "room")
    out = {}
    for key, pieces in keyed_table.column(walls, "pieces").items():
        room = str(named.get(key, "")).split(" ")[0]
        if not room.isdigit():
            continue
        sides = set()
        for piece in pieces:
            for side in piece.get("sides", []):
                sides |= {"north", "east", "south", "west"} if side in ("all", "any") else {side}
        if sides:
            out[room] = tuple(sorted(sides & {"north", "east", "south", "west"}))
    return out


@code_ran.memo()
def _records_at(source):
    from bake.ways import way_records as records
    if isinstance(source, tuple):
        return records.shell_input(*source)
    return records.read(source) if os.path.exists(source) else None


@code_ran.memo()
def _rows_at(source):
    from bake.ways import way_records as records
    doc = _records_at(source)
    return records.room_rows(doc) if doc is not None else None


def records_source(edges_path, ways=None):
    """Where a frame's way records come from: `ways` (the ways' store path), the records the stages before the shell leave in the world dir
    (bake/ways/way_records.py shell_input(), the shell's step); else the file beside the edge table `edges_path` (a finished folder's, for
    the tools that read one)."""
    if ways is not None:
        return (os.path.abspath(ways[0]) if ways[0] else None,)
    if isinstance(edges_path, world_io.EdgesPiece):
        raise ValueError("cave shell: the edge table is the store's (%s); the way records come from a ways store (--ways-store)" % (edges_path,))
    from bake.ways import way_records as records
    return os.path.join(os.path.dirname(os.path.abspath(edges_path)), records.NAME)


@code_ran.memo()
def _drawn_facts_at(source):
    if isinstance(source, tuple):
        if source[0] is None:
            return {}
        from bake.shared.store import Store
        store = Store(source[0], create=False)
        try:
            return {str(fact["id"]): (fact["look_sky"], fact["bridge"], fact.get("culture", "")) for fact in store.reader().all("room_fact").values() if not fact["undrawn"]}
        finally:
            store.close()
    if not os.path.exists(source):
        return {}
    with gzip.open(source, "rt", encoding="utf-8") as handle:
        return {k: (fact["look_sky"], fact["bridge"], fact.get("culture", "")) for k, fact in json.load(handle)["rooms"].items() if not fact["undrawn"]}


def drawn_facts(edges_path, ways_store=None):
    """{room id: (its look_sky, whether it is a bridge, its people)} of every drawn room: the baked room facts of the store the way records come from
    (records_source()), else of the rooms file beside the edge table; empty where there are none."""
    source = records_source(edges_path, ways_store)
    return _drawn_facts_at(source if isinstance(source, tuple) else os.path.join(os.path.dirname(source), "rooms.json.gz"))


def look_skies(edges_path, ways_store=None):
    """{room id: its look_sky} of every drawn room, the sky the game asks of a room (BakedRooms.look_sky())."""
    return {k: sky for k, (sky, _bridge, _people) in drawn_facts(edges_path, ways_store).items()}


def bridges(edges_path, ways_store=None):
    """The ids of the drawn rooms that are a bridge (fact room.bridge)."""
    return {k for k, (_sky, bridge, _people) in drawn_facts(edges_path, ways_store).items() if bridge}


def way_records(edges_path, ways=None):
    """The way records of records_source(), read once a run; None where there are none."""
    return _records_at(records_source(edges_path, ways))


def side_index(edges_path, ways=None):
    """The side rows of way_records() by room (bake/ways/way_records.py room_rows()), made once a run; None where there are no records."""
    return _rows_at(records_source(edges_path, ways))


def spot_ways(place, doc, hidden, index=None):
    """Set way_spots, passages, hidden_passages, hidden_landings, stepped, windows, plain and framed from the way records."""
    place.hidden_landings, place.stepped, place.lips = [], [], []
    if doc is None:
        place.way_spots, place.passages, place.hidden_passages, place.windows, place.plain, place.framed = {}, [], {}, [], [], []
        return
    from bake.ways import way_records as records
    shell = [k for k, r in place.rooms.items() if r.shell]
    place.way_spots = records.shell_spots(doc, shell, hidden)
    place.windows = records.framed_windows(doc, shell, index)
    place.framed = records.framed_faces(doc, shell, index)
    place.plain = records.plain_windows(doc, shell, index)
    def laid(k, far, foot, head):
        (cx, cy), floor = place.rooms[k].centre, place.rooms[k].floor
        return (k, far, (cx + foot[0], cy + foot[1], floor + foot[2]), (cx + head[0], cy + head[1], floor + head[2]))
    place.passages = [laid(*row) for row in records.shell_passages(doc, shell, hidden)]
    place.hidden_passages = {(k, d): laid(*row) for k, d in sorted(hidden) if k in shell and d in (doc["ends"].get(k) or {})
                             for row in records.shell_passages({"ends": {k: {d: doc["ends"][k][d]}}}, [k], ())}
    for k, d in sorted(hidden):
        end = (doc["ends"].get(k) or {}).get(d)
        if k not in shell or (k, d) in place.hidden_passages or not end or end.get("branch") != records.PASSAGE:
            continue
        back = (end.get("far"), "down" if d == "up" else "up")
        row = place.hidden_passages.get(back)
        if row and place.rooms[back[0]].storey == place.rooms[k].storey:
            place.hidden_passages[k, d] = (k, back[0], *row[2:])
    for k in shell:
        end = doc["ends"].get(k, {}).get("down")
        if not end or end.get("branch") != "ground" or end.get("far") not in place.open_land:
            continue
        ground = records.ground_way(end)
        if not ground or not ground.get("face"):
            continue
        room = place.rooms[k]
        lip = max((ground["profile"][i] for i in ground["face"]), key=lambda p: p[1])
        passage = (k, end["far"], (*room.centre, room.floor), (lip[0], -lip[2], room.floor))
        if (k, "down") in hidden:
            place.hidden_passages[k, "down"] = passage
            place.hidden_landings.append(passage)
            place.lips.append(passage)
        else:
            place.passages.append(passage)
    flights = hidden_flights(place, doc, hidden, records.flight_run)
    place.hidden_passages.update(flights)
    place.stepped = [row for (k, d), row in flights.items() if records.ground_way(doc["ends"][k][d])["piece"] == "steps"]


def hidden_flights(place, doc, hidden, run_of):
    out = {}
    for k, d in sorted(hidden):
        upper, end = place.rooms.get(k), (doc["ends"].get(k) or {}).get(d)
        lower = place.rooms.get(str(end.get("far", ""))) if end else None
        if d != "down" or upper is None or lower is None or not upper.shell or lower.shell or lower.storey != upper.storey \
                or shared_side(upper, lower) is None:
            continue
        run = run_of(end)
        if run is not None:
            foot, head, rise = run
            out[(k, d)] = (k, lower.id, (*foot, upper.floor - rise), (*head, upper.floor))
    return out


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
    dark: float = 0.0
    bore: float = 0.0
    bowl: float = 0.0
    passage: float = 0.0
    reach: dict = field(default_factory=dict)   # side letter -> units the hollow runs on past the room: seen, not walked
    hall: str = ""           # the vast place it is one with
    tone: str = ""           # what its text says of its rock (tone.TONES)
    stone: str = ""          # what its text makes its walls: "ice" or "" (tone.stone_of_text(); the frame's stone, tone.stone_of())
    named_growth: tuple = ()
    paired: bool = False
    big: bool = False              # its words call it big (big_of()): a hall in a hold for big folk
    tight: bool = False
    broad: bool = False
    small: bool = False
    wide: str = ""
    roofed: bool = False
    fall: bool = False
    folk: str = ""                 # who it was dug for, by the area's or its own name (folk_of(), folk_size()): "troll" or ""
    ground: tuple = ("", "")       # (walls, floor) its words dig through earth or mud (tone.ground_of_text(), FEAT.453 B)
    rock: str = ""
    laid: str = ""
    paving: tuple = ("", "")
    floor_read: tuple = None
    wear: str = ""
    trunk: tuple = ()
    tree: tuple = ("", "")         # (walls, floor) of a tree's hollow: wood inside a trunk, web walls on bark boughs (tone.trees_of_frame(), step 7)
    overlays: dict = field(default_factory=dict)   # {overlay: 0..1} its words lay over its rock (tone.overlays_of_text(), FEAT.453)
    tint: tuple = (1.0, 1.0, 1.0)  # its surface's colour over the frame's rock, in linear light (tone.tint_of(); set by step.py)
    art_sides: tuple = ()        # the sides its wall art is on (data/props/murals.json): the shell prepares a flat face there (field.py)
    sky: str = ""
    scale: float = 1.0           # its frame row's scale (MapLayout.scale_of()): what its contents, its ways' shapes, are drawn at
    crossings: dict = field(default_factory=dict)
    framed: set = field(default_factory=set)
    desc: str = ""
    bridge: bool = False
    work: str = ""

    @property
    def centre(self):
        return ((self.west + self.width / 2) * CELL, (self.south + self.height / 2) * CELL)

    @property
    def way_frame(self):
        """Its own frame as the game draws it (bake/ways/way_records.py RoomFrame): what a way record's spot and shape are read through (FIX.905)."""
        from bake.ways.way_records import RoomFrame
        return RoomFrame(self.centre, (self.width, self.height), self.scale)

    @property
    def half(self):
        return (self.width * CELL / 2, self.height * CELL / 2)

    @property
    def form(self):
        """The shape of its hollow (field.FINISHES): its finish, a tree's round tube where its walls are wood or web (FEAT.453 step 7), a
        burrow where earth or mud walls are dug rough or left natural (FEAT.453 B), fallen in where its words have it collapse and it is
        dug rough or left natural, worn by water where they have water wear it and it is left natural (tone.wear_of_text(), FEAT.453
        step 4), basalt's columns where its rock is basalt left natural or dug rough (FEAT.453 step 3)."""
        dug = self.owner in ("natural", "rough")
        if self.owner == "worked":
            return self.owner
        if self.tree[0] and self.owner != "finished":
            return "tree"
        if dug and self.ground[0]:
            return "burrow"
        if dug and self.wear == "collapsed":
            return "collapsed"
        if self.owner == "natural" and self.wear == "water-worn":
            return "water-worn"
        if dug and self.rock == "basalt":
            return "columnar"
        return self.owner

    @property
    def size(self):
        """How much bigger its hollow is drawn for who lives there (folk_size())."""
        size = folk_size(self.folk)
        return replace(size, plan=size.plan * HALL_PLAN) if self.big and self.folk else size

    @property
    def way(self):
        """The radius of its ways (cave_way_size.way_radius(), for who lives there): of its own hollow too where it is a tight passage."""
        if self.passage:
            return self.passage / 2
        return way_radius(self.tight) * self.size.way

    @property
    def wet(self):
        return self.terrain in WET_TERRAINS

    @property
    def shell(self):
        return self.owner != "built"

    @property
    def covered(self):
        from bake.inputs import sky
        return sky.covered(self.sky or sky.terrain_sky(self.terrain))


@dataclass
class Place:
    frame: str
    rooms: dict
    links: list = field(default_factory=list)     # (a, b, way, path): a level exit between two of the shell's rooms on one storey, its walking line
    stubs: list = field(default_factory=list)     # (room, (dx, dy), kind, across): a level exit from a shell room to anything else
    ribs: list = field(default_factory=list)      # (a, b, (x0, y0, x1, y1)): two shell rooms touching with no exit, their shared side
    vertical: list = field(default_factory=list)  # (room, way up or down, other room, kind): cut in step 3
    way_spots: dict = field(default_factory=dict) # (room, "up" | "down") -> the way as its record stands it (spot_ways()): where the shell cuts and seats it
    passages: list = field(default_factory=list)  # (room, far room, foot (x, y, h), head (x, y, h)): a side passage of the room's storey (spot_ways(), FIX.795 step 3)
    hidden_passages: dict = field(default_factory=dict)   # (room, direction) -> its row of `passages` once found: a hidden side passage, solid rock here
    secrets: list = field(default_factory=list)   # (room, (dx, dy), its direction, other room): an end of a hidden level exit, solid rock here (secrets.py)
    doors: dict = field(default_factory=dict)     # "room:side" -> {leaf, other, clear}: a door of the cave's own rock
    top: float = 2.6                              # how high the rock's top stands over the floor in the map view
    plain_walls: bool = False
    whole: object = None                          # the place seen_from() made this one of, None for itself
    uncarved: frozenset = frozenset()             # rooms whose rock is not carved though their words name none of its bounds (worn.share())
    voids: list = field(default_factory=list)     # the deathtraps nobody draws (a fall into a shaft): their cells stay open below them
    closings: list = field(default_factory=list)  # (built room, side, (x0, y0, x1, y1), (dx, dy)): rock the shell closes behind a ruined kit (closing_sides())
    outside: dict = field(default_factory=dict)
    open_land: frozenset = frozenset()            # the far rooms of its ways up and down that lie under the open sky (open_land())
    windows: list = field(default_factory=list)
    plain: list = field(default_factory=list)
    framed: list = field(default_factory=list)
    supports: dict = field(default_factory=dict)
    floor_models: list = field(default_factory=list)
    domes: list = field(default_factory=list)
    isles: list = field(default_factory=list)
    pits: list = field(default_factory=list)
    drawn: set = field(default_factory=set)
    shut: set = field(default_factory=set)
    hidden_landings: list = field(default_factory=list)
    open_faces: list = field(default_factory=list)
    open_ends: frozenset = frozenset()
    under_open: list = field(default_factory=list)
    stepped: list = field(default_factory=list)
    walled: frozenset = frozenset()
    lips: list = field(default_factory=list)       # the rows of passages that end open at the top of a face
    banks: tuple = ()
    caves: dict = field(default_factory=dict)   # the banks that are cave rooms of their own storey, as they are there (seen_from())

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

    def found(self, known):
        """This place with its hidden ways up and down `known` ((room, direction)) found: they stand in it as any way that shows."""
        shown = copy.copy(self)
        shown.way_spots = {key: dict(anchor, hidden=False) if key in known else anchor for key, anchor in self.way_spots.items()}
        rows = [row for way, row in self.hidden_passages.items() if way in known]
        shown.passages = self.passages + list({row[2:]: row for row in rows}.values())
        return shown

    def other_end(self, way):
        """The other end (room, direction) of the hidden side passage `way` between two rooms of one storey, or None."""
        row = self.hidden_passages.get(way)
        back = (row[1], "down" if way[1] == "up" else "up") if row else None
        theirs = self.hidden_passages.get(back)
        if not theirs or theirs[2:] != row[2:]:
            return None
        room, far = self.rooms[way[0]], self.rooms[back[0]]
        return back if room.storey == far.storey and shared_side(room, far) else None

    def storeys(self):
        return sorted({r.storey for r in self.rooms.values() if r.shell})

    def on(self, storey):
        return [r for r in self.rooms.values() if r.storey == storey and r.shell]

    def built_on(self, storey):
        return [r for r in self.rooms.values() if r.storey == storey and not r.shell and r not in self.voids and r.covered]

    def open_on(self, storey):
        return [r for r in self.rooms.values() if r.storey == storey and not r.shell and r not in self.voids and not r.covered] \
            + [r for r in self.outside.values() if r.storey == storey]


def over_base(room, storey):
    """The height of `room`'s floor over the base of `storey`."""
    return (room.storey - storey) * LEVEL + room.floor


def overlap(a, b):
    """The rectangle (x0, y0, x1, y1) in units two rooms' cells have in common, None where they have none."""
    x0, x1 = max(a.west, b.west), min(a.west + a.width, b.west + b.width)
    y0, y1 = max(a.south, b.south), min(a.south + a.height, b.south + b.height)
    return (x0 * CELL, y0 * CELL, x1 * CELL, y1 * CELL) if x1 - x0 > TOUCH and y1 - y0 > TOUCH else None


def deck_over_water(over, room):
    """Whether built room `over` is a bridge straight over the open water of shell room `room`, a storey up: nothing of the rock lies between
    them. A room filled with water to its roof (UNDERWATER) has no surface to look down on and keeps its roof."""
    return over.bridge and not over.shell and over.storey == room.storey + 1 and open_water(room) \
        and overlap(over, room) is not None


def spans_water(place, over, storey):
    return any(deck_over_water(over, r) for r in place.rooms.values() if r.storey == storey)


def water_past(place, storey):
    """[(bridge, step, (x0, y0, x1, y1), room)] the stretches of the sides of the bridges over the open water of `storey` past which that water
    goes on: `room` is open water no part of the bridge covers, joined to the water under the bridge by a way with no door across that side,
    `step` the way out of the bridge. The stretch is all of the side `room` lies along, over a dry cave beside that water too. None where the
    two share no side (shared_side()), or a room of the bridge's own storey stands beside it."""
    out = []
    decks = [o for o in place.rooms.values() if o.storey == storey + 1 and spans_water(place, o, storey)]
    for a, b, way, _path in place.links if decks else ():
        if way in SHUT_WAYS or place.rooms[a].storey != storey:
            continue
        for r, o in ((place.rooms[a], place.rooms[b]), (place.rooms[b], place.rooms[a])):
            side = shared_side(r, o)
            if side is None or not (open_water(r) and open_water(o)):
                continue
            step = step_to(r, side)
            for deck in decks:
                if overlap(deck, r) is None or overlap(deck, o) is not None or on_side(deck, step, side) is None:
                    continue
                part = shared_side(deck, o)
                if part is not None and not any(other is not deck and other.storey == deck.storey and other not in place.voids
                                                and on_side(other, (-step[0], -step[1]), part) for other in place.rooms.values()):
                    out.append((deck, step, part, o))
    return sorted(set((deck.id, step, part, o.id) for deck, step, part, o in out))


def on_side(room, step, side):
    """The stretch of `side` (x0, y0, x1, y1) that lies on the side `step` of `room`, None where none does."""
    axis = 0 if step[0] else 1
    low = (room.west * CELL, room.south * CELL)
    high = ((room.west + room.width) * CELL, (room.south + room.height) * CELL)
    if abs(side[axis] - (high if step[axis] > 0 else low)[axis]) > TOUCH:
        return None
    a, b = max(side[1 - axis], low[1 - axis]), min(side[3 - axis], high[1 - axis])
    if b - a <= TOUCH:
        return None
    return (side[0], a, side[2], b) if axis == 0 else (a, side[1], b, side[3])


def level_with(place, r, o):
    """Whether a way between shell room `r` and room `o` is walked on one level: the map gives them one storey, or `o`'s floor lies less
    than half a storey from `r`'s, whatever storey the map gives it. Of two cave rooms of different storeys one must be open water: over
    dry rock neither storey is drawn with the other (sights()). Asked of each way: a bank stood on `r`'s storey for another room's way
    (seen_from()) is no nearer to `r`. A bridge over the water of `r`'s storey is over it, never beside it."""
    if o.storey == r.storey and o.id not in place.banks:
        return True
    cave = place.caves.get(o.id, o)
    if cave.shell and not (open_water(r) or open_water(cave)):
        return False
    return abs(over_base(o, r.storey) - r.floor) < LEVEL / 2.0 and not spans_water(place, o, r.storey)


def seen_from(place, storey):
    """`place` as the rock of `storey` meets it: a room of another storey that a way of one of the storey's rooms leads into on one level
    (level_with()) stands on `storey`, its floor as high as it is, as a built room does: a cave room's own rock and ways are its own
    storey's. A way that ends on its own outside cell (place.outside) leads into none. The place itself where there is none."""
    level = [(k, step, other) for k, step, _way, other in place.stubs] + [(k, step, other) for k, step, _side, other in place.secrets]
    beside = {}
    for k, step, other in level:
        o = place.rooms.get(str(other))
        if place.rooms[k].storey != storey or o is None or o.storey == storey or (k, (int(step[0]), int(step[1]))) in place.outside:
            continue
        if end_of(place, k, other, step) != OUT_END:
            beside[o.id] = replace(o, storey=storey, floor=over_base(o, storey), owner="built")
    if not beside:
        return place
    seen = copy.copy(place)
    seen.rooms = {k: beside.get(k, room) for k, room in place.rooms.items()}
    seen.whole = place
    seen.banks = tuple(sorted(beside))
    seen.caves = {k: place.rooms[k] for k in seen.banks if place.rooms[k].shell}
    seen.stubs = [way for way in place.stubs if way[0] not in beside]
    seen.secrets = [way for way in place.secrets if way[0] not in beside]
    return seen


ROOM_END, OPEN_END, OUT_END = "room", "open", "out"


def end_of(place, k, other, step):
    """What the way out of shell room `k` across its side `step` (dx, dy) to room `other` ends in: ROOM_END a built room or a cave room of
    another storey across that side, OPEN_END a room under the open sky across it, of the frame or the outside cell of a way out of the
    frame (place.outside, shell_rock.frame_ways_out()), OUT_END where nothing lies across that side (a void, a room of the frame not across
    it, a way out whose outside cell a room of the frame holds): the way ends blind past the side."""
    r, o = place.rooms[k], place.rooms.get(str(other))
    if (k, (int(step[0]), int(step[1]))) in place.outside:
        return OPEN_END
    if o is None:
        return OUT_END
    if (o.shell and o.storey == r.storey) or not level_with(place, r, o) or o in place.voids:
        return OUT_END
    side = shared_side(r, o)
    if side is None or step_to(r, side) != (int(step[0]), int(step[1])):
        return OUT_END
    return ROOM_END if o.covered else OPEN_END


SHUT_WAYS = frozenset(("door", "gate", "portal", "hidden"))


def open_water(room):
    """Whether shell room `room` has a water surface to look at from above."""
    return room.shell and room.wet and room.terrain != "UNDERWATER"


def sights(place):
    """{room id: [room id]}: the rooms of other storeys each room sees where the rock is open between storeys. One sheet of water (open_water()
    rooms joined by ways with no door), the bridges over it (deck_over_water()) and the rooms an open level way joins to it (level_with()) see
    each other. Water with no such room on another storey has no row, and neither has a room behind a door or a way that is hidden."""
    rooms = place.rooms
    beside = {}
    for a, b, way, _path in place.links:
        if way not in SHUT_WAYS:
            beside.setdefault(a, set()).add(b)
            beside.setdefault(b, set()).add(a)
    for k, step, way, other in place.stubs:
        if way not in SHUT_WAYS and end_of(place, k, other, step) == ROOM_END:
            beside.setdefault(k, set()).add(str(other))
    waters = {k for k, r in rooms.items() if open_water(r)}
    built = [r for r in rooms.values() if r.bridge]
    found, left = {}, set(waters)
    while left:
        sheet, queue = set(), [left.pop()]
        while queue:
            k = queue.pop()
            sheet.add(k)
            near = (beside.get(k, set()) & waters) - sheet
            queue += near
            left -= near
        party = sheet.union(*(beside.get(k, ()) for k in sheet), (o.id for o in built if any(deck_over_water(o, rooms[k]) for k in sheet)))
        for k in party:
            others = {o for o in party if rooms[o].storey != rooms[k].storey}
            if others:
                found.setdefault(k, set()).update(others)
    return {k: sorted(others) for k, others in sorted(found.items())}


def natural_mouth(place, k, other, step):
    """Whether the way out of shell room `k` across its side `step` to `other` ends in a natural mouth (mouths.opened()): it opens onto land
    under the open sky (OPEN_END) from a room that is neither a tree nor a trunk, wood or earth underfoot, and does not stand under the open sky
    itself, and no edge drawn on the world grid carries it."""
    from bake.inputs import sky
    r = place.rooms[k]
    return (r.shell and end_of(place, k, other, step) == OPEN_END and r.form != "tree" and not r.trunk and (r.sky or sky.terrain_sky(r.terrain)) != sky.OPEN
            and (k, (int(step[0]), int(step[1]))) not in place.drawn)


def supports_of(place):
    """{row key: (face, room)} the face that carries the support of each framed row whose rock band the shell closes and nobody else frames,
    but those a moving slab shuts in a worked room (worked_slabs.standing())."""
    out = {}
    hung = {key for key, *_ in worked_slabs.standing(place)}
    for key, row, name, face in sorted(place.framed, key=lambda item: (item[0], item[2])):
        if key in out or key in hung or face.get("falls"):
            continue
        if str(row.get("drawer", "")) not in ("", "way_object"):
            continue
        if str((row.get("frame") or {}).get("kind") or "none") in ("posts", "gate_tower", "gate_towers"):
            continue
        room, direction = str(face.get("room", "")), str(face.get("dir", ""))
        if room not in place.rooms or direction not in STEP or place.rooms[room].passage:
            continue
        other = place.rooms.get(str(face.get("far", "")))
        if other is not None and end_of(place, room, other.id, STEP[direction]) == ROOM_END:
            continue
        out[key] = (name, room)
    return out


def across(place, k, other, step):
    """The room a way of shell room `k` across its side `step` to `other` meets: its way out's outside cell
    (place.outside), else `other` where the place holds it, else None."""
    return place.outside.get((k, (int(step[0]), int(step[1])))) or place.rooms.get(str(other))


def outside_of(room: Room, side) -> Room:
    """The outside cell past side `side` of shell room `room` (shell_rock.outside_box()): a cell deep, the side wide, on the room's storey
    and floor, under the open sky whatever the room beyond it, as the game's surround lays it (InstanceSurround.way_tiles())."""
    from bake.inputs import sky
    dx, dy = STEP[side]
    west = room.west + (room.width if dx > 0 else -1.0 if dx < 0 else 0.0)
    south = room.south + (room.height if dy > 0 else -1.0 if dy < 0 else 0.0)
    return Room("%s:%s" % (room.id, side), "", "", west, south, 1.0 if dx else room.width, 1.0 if dy else room.height, room.storey, room.floor,
                "", "built", False, sky=sky.OPEN)


def stand_outside(place, rows, edges) -> None:
    """place.outside: {(shell room, step): outside_of()} of every way out of the frame a shell room has (shell_rock.frame_ways_out(), the
    one rule): end_of() ends the way in a mouth onto it, as into a room of the frame under the open sky. Not one of place.rooms: it is
    no room of the map."""
    for k, side in shell_rock.frame_ways_out(rows, edges):
        if k in place.rooms and place.rooms[k].shell:
            place.outside[(k, STEP[side])] = outside_of(place.rooms[k], side)


def shared_side(a: Room, b: Room):
    """The side rooms `a` and `b` share as (x0, y0, x1, y1) in units, or None."""
    ax0, ay0, ax1, ay1 = a.west, a.south, a.west + a.width, a.south + a.height
    bx0, by0, bx1, by1 = b.west, b.south, b.west + b.width, b.south + b.height
    over_x, over_y = min(ax1, bx1) - max(ax0, bx0), min(ay1, by1) - max(ay0, by0)
    if meet.on_one_line(over_x, 0.0) and over_y > SHARED_LEAST:
        x = max(ax0, bx0)
        return (x * CELL, max(ay0, by0) * CELL, x * CELL, min(ay1, by1) * CELL)
    if meet.on_one_line(over_y, 0.0) and over_x > SHARED_LEAST:
        y = max(ay0, by0)
        return (max(ax0, bx0) * CELL, y * CELL, min(ax1, bx1) * CELL, y * CELL)
    return None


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


def walking_path(a: Room, b: Room):
    """The walking line between two rooms as points. Rooms that share a side (adjacent): from each room's middle (way_leg()) to where
    the way crosses the shared side (crossing_of(): the way record's window, the side's middle where there is none), the mouth where the line crosses it (FIX.729: an L with a leg along a room's middle line put the mouth off the middle's view,
    behind the room's own hollow edge, when the rooms lie offset). Rooms that share no side: the straight line."""
    side = shared_side(a, b)
    if not side:
        return [a.centre, b.centre]
    at = crossing_of(a, side)
    pts = way_leg(a, step_to(a, side), at) + way_leg(b, step_to(b, side), at)[-2::-1]
    out = [pts[0]]
    for q in pts[1:]:
        if abs(q[0] - out[-1][0]) + abs(q[1] - out[-1][1]) > 1e-6:
            out.append(q)
    return out


CROSS_IN = 1.5


def step_to(room, side):
    """The unit step (dx, dy) out of `room` across `side` (x0, y0, x1, y1), a stretch of one of its sides."""
    x0, y0, x1, y1 = side
    if x0 == x1:
        return (1 if x0 > room.centre[0] else -1, 0)
    return (0, 1 if y0 > room.centre[1] else -1)


def side_point(room, step):
    """Where the way out of `room` across its side `step` (dx, dy) crosses that side, in plan units: the way record's window there
    (set_crossings()), the side's middle where the records hold none."""
    step = (int(step[0]), int(step[1]))
    at = room.crossings.get(step)
    if at is not None:
        return at
    (cx, cy), (hx, hy) = room.centre, room.half
    return (cx + step[0] * hx, cy + step[1] * hy)


def crossing_of(room, side):
    """Where the way out of `room` crosses `side` (x0, y0, x1, y1), a side it shares with another room: its crossing (set_crossings()) where
    it has one on the shared stretch, else the stretch's middle."""
    x0, y0, x1, y1 = side
    at = room.crossings.get(step_to(room, side))
    if at is not None and min(x0, x1) - TOUCH <= at[0] <= max(x0, x1) + TOUCH and min(y0, y1) - TOUCH <= at[1] <= max(y0, y1) + TOUCH:
        return at
    return ((x0 + x1) / 2, (y0 + y1) / 2)


APPROACH = 3.0


def way_leg(room, step, at=None):
    """The walking line from `room`'s middle to where its way across side `step` crosses it (`at`, side_point()): straight to it (FIX.729);
    where a frame or a leaf stands in the way's window (set_crossings(): `framed`) and the crossing lies off the room's middle line, it
    meets the side square on, from APPROACH inside the room (half the way to the middle at most), through the rock the shell closes round
    the window (field.necks())."""
    at = side_point(room, step) if at is None else at
    (cx, cy), (hx, hy) = room.centre, room.half
    step = (int(step[0]), int(step[1]))
    if step not in room.framed or abs((at[0] - cx) * step[1] - (at[1] - cy) * step[0]) < 1e-6:
        return [(cx, cy), at]
    back = min(APPROACH, (hx if step[0] else hy) / 2)
    return [(cx, cy), (at[0] - step[0] * back, at[1] - step[1] * back), at]


def held_in(value, lo, hi):
    keep = min(CROSS_IN, (hi - lo) / 2)
    return min(max(value, lo + keep), hi - keep)


def led_across(rooms, said, room, side):
    """The id of the built room or the cave room that `room`'s own exit `side` (`said`: its entry of the map) leads to, where it lies right across
    that side: a way only one of the two rooms has is an edge of one face, which names no room across. None for any other."""
    leads = {str(far) for way, far_rooms, *_rest in said.get("exits") or () if way == side for far in far_rooms}
    at = side_point(room, STEP[side])
    for k in sorted(leads & set(rooms)):
        line = shared_side(room, rooms[k]) if rooms[k].storey == room.storey else None
        if line and step_to(room, line) == STEP[side] and line[0] <= at[0] <= line[2] and line[1] <= at[1] <= line[3]:
            return k
    return None


def leads_elsewhere(said, side, room):
    """Whether a room (`said`: its entry of the map) has an exit `side` of its own that leads to another room than `room`, or to one the map does not know."""
    return any(way == side and {str(far) for far in far_rooms} != {room.id} for way, far_rooms, *_rest in said.get("exits") or ())


def set_crossings(rooms, doc, index=None):
    """Every room's `crossings` ({step: plan point}) from the way records' side rows (bake/ways/way_records.py side_rows()): ONE point a way,
    on the side it crosses, the same for the rooms either side of it, for every way that touches a shell room. A way out of the frame or to a room not beside it crosses at its own
    face's window. A way between two rooms that share a side crosses on the shared stretch: at the built room's window where one of them is
    built (its kit wall is cut there), else at the face's window nearer the stretch's middle (two faces of one row may stand apart: each
    is set on its own room's side). Always CROSS_IN off the ends of the stretch. `framed`: the steps of each room whose way stands a
    frame or a leaf in its window."""
    from bake.ways import way_records as records
    for _key, faces, framed in records.side_rows(doc, rooms, index):
        mine = []
        for face in faces:
            r = rooms.get(str(face.get("room")))
            window = face.get("window")
            if r is None or face.get("dir") not in STEP or not isinstance(window, dict) or not window.get("at"):
                continue
            step = STEP[face["dir"]]
            x, y = r.way_frame.in_plan(window["at"])
            mine.append((r, step, y if step[0] else x))
        if not any(r.shell for r, _step, _along in mine):
            continue
        if framed:
            for r, step, _along in mine:
                r.framed.add(step)
        side = shared_side(mine[0][0], mine[1][0]) if len(mine) == 2 and mine[0][0].storey == mine[1][0].storey else None
        if side is not None and all(step_to(r, side) == step for r, step, _along in mine):
            x0, y0, x1, y1 = side
            upright = x0 == x1
            lo, hi = (min(y0, y1), max(y0, y1)) if upright else (min(x0, x1), max(x0, x1))
            built = [along for r, _step, along in mine if not r.shell]
            along = built[0] if len(built) == 1 else min((a for _r, _s, a in mine), key=lambda a: abs(a - (lo + hi) / 2))
            along = held_in(along, lo, hi)
            for r, step, _along in mine:
                r.crossings.setdefault(step, (x0, along) if upright else (along, y0))
            continue
        for r, step, along in mine:
            (cx, cy), (hx, hy) = r.centre, r.half
            if step[0]:
                r.crossings.setdefault(step, (cx + step[0] * hx, held_in(along, cy - hy, cy + hy)))
            else:
                r.crossings.setdefault(step, (held_in(along, cx - hx, cx + hx), cy + step[1] * hy))


def set_untold_crossings(place):
    """The `crossings` of the two ends of a level way (Place.secrets) between two shell rooms beside each other that the way records
    told none of (set_crossings()): one point for both, the middle of the stretch they share, as a way that shows has (crossing_of())."""
    for room, step, _word, other in place.secrets:
        a, b = place.rooms[room], place.rooms.get(other)
        side = shared_side(a, b) if b is not None and a.shell and b.shell and a.storey == b.storey else None
        if side is not None and step_to(a, side) == (int(step[0]), int(step[1])):
            a.crossings.setdefault(step_to(a, side), crossing_of(b, side) if step_to(b, side) in b.crossings else crossing_of(a, side))


def leaves_by_their_side(a, b, edge):
    """Whether the exits of `edge` between rooms `a` and `b` leave each by the side the two share (or the rooms share none: a far way).
    An exit that leaves its room by another side than the one its far room lies beside (the map's bent way) is no tunnel between the
    two: each end is its own opening on the side its exit names, where the game shows it."""
    side = shared_side(a, b)
    if side is None:
        return True
    return all(not edge.get("exit_" + s) or STEP.get(edge.get("dir_" + s)) == step_to(r, side) for s, r in (("a", a), ("b", b)))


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


@code_ran.memo(2)
def sources(edges_path, map_path):
    """The edge table (world_io.edge_table(): a finished folder's file, or the bake's piece) and the map, read once for a run over many caves."""
    return world_io.edge_table(edges_path), read_map(map_path)


def owners(table: dict, names: dict, pilot: dict) -> dict:
    """{room id: (frame, Room)} of the first frame that owns each room (frame_rooms())."""
    from bake.cave_shell import masonry
    owned = {}
    forms, chambers = masonry.forms(table), masonry.chambers(table)
    for frame, body in table["frames"].items():
        for k, room in frame_rooms(table, body["rooms"], names, pilot, forms, chambers).items():
            owned.setdefault(k, (frame, room))
    return owned


def floor_rooms(table, map_path, pilot_path=None) -> set:
    """The ids of the rooms whose floor the shell draws itself (a finish of FINISHES): the room floors leave them to it."""
    names = read_map(map_path)
    with open(pilot_path or os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
        pilot = json.load(handle)
    owned = owners(table, names, pilot)
    shell = {k: {"frame": frame} for k, (frame, room) in owned.items() if room.owner in FINISHES}
    return set(shell) | {k for held in isles.stood(shell, pilot).values() for k in held}


def open_shafts():
    """The spaces that show what lies below (the layout's space entry `below: shown`, Storeys.below_shown(): the chasm of Unqalome).
    Only there is a fall an open shaft one looks down; in any other cave the shell keeps a fall's cells rock, as nothing draws a wall
    round the hole (a platform over a pit stood in the air with loose slabs about it)."""
    spaces = keyed_table.load(hand_layer_files.path_of("layout"))["spaces"]
    return {name for name, below in keyed_table.column(spaces, "below").items() if str(below) == "shown"}


def side_leaf(table, edge, room, side) -> str:
    """The leaf the bake chose for room `room`'s face of a door (the edge table's `doors`, one a face): a way out of a cave whose outer face is
    a plank door or a thicket still has a leaf of rock on the cave's side. The edge's own door, which is one face's, where the table has none."""
    face = (table.get("doors") or {}).get("%s:%s" % (room, side))
    door = face if isinstance(face, dict) else edge.get("door") if isinstance(edge.get("door"), dict) else {}
    return str(door.get("leaf_said") or door.get("leaf") or "")


@code_ran.memo(1, key=lambda table: (id(table["edges"]), len(table["edges"])))
def _indexed(table):
    return edges_by_room(table)


def _edges_of(table, rows):
    """The edges that touch a room of `rows`, in the table's order: the same list as filtering every edge, from edges_by_room()'s index
    made once a table (602 frames over 100,000 edges filtered 90 million lookups: the shell's rooms step took 25 s of its 28)."""
    return edges_of_rows(table, _indexed(table), rows)


def frame_rooms(table, rows, names, pilot, forms=None, chambers=None, mine=None) -> dict:
    """{room: Room} of one frame's rows with their kit and owner (who draws them): the owner's form (MasonryRule's, bake/cave_shell/masonry.py: `forms`
    a callable room id -> "natural" | "rough" | "finished" | "built", the store map's record unless given; `chambers` a callable room id ->
    whether it is hollowed as a chamber, MasonryRule.chamber()'s record), over it the pilot's finishes (a hand's: "built" holds a room to its kit), and the shell's own geometry: a built room holding a cave room's spot, hold_with_the_hall(), a fall's bottom room. The one rule the
    shell (load()) and the frame's land (bake/side_pieces/frame_land.py shelled()) read. `mine`: the table's edges of `rows` in its order, when the
    caller has them (edges_of_rows())."""
    if forms is None or chambers is None:
        from bake.cave_shell import masonry
        forms = forms or masonry.forms(table)
        chambers = chambers or masonry.chambers(table)
    finish = {k: f for f in (*FINISHES, "built") for k in pilot.get("finish", {}).get(f, [])}
    shapes, work = pilot.get("shape", {}), {k: said for said, ids in pilot.get("work", {}).items() for k in ids}
    if mine is None:      # the table's edges of these rows, in the table's order (edges_of_rows() with the caller's index, else ours)
        mine = _edges_of(table, rows)
    kits = collections.defaultdict(collections.Counter)
    for e in mine:
        for s in "ab":
            facts = e.get("kit_" + s)
            if e.get(s) in rows and isinstance(facts, dict):
                kits[e[s]][facts.get("kit") or ""] += 1
    rooms = {}
    for k, r in rows.items():
        kit = kits[k].most_common(1)[0][0] if kits[k] else ""
        name = names[k]["name"] if k in names else ""
        owner = finish.get(k) or forms(k)
        rooms[k] = Room(k, name, r[9], r[0], r[1], r[2], r[3], r[4], r[5], kit, owner, chambers(k), shapes.get(k, "rect"),
                        sky=str(r[8]) if len(r) > 8 else "", scale=float(r[6]) if len(r) > 6 else 1.0, work=work.get(k, ""))
    for room in rooms.values():      # two rooms laid on one spot: a built one holds it, and the cave room is drawn with it
        if room.shell and any(o.owner == "built" and o.storey == room.storey and o.west < room.centre[0] / CELL < o.west + o.width
                              and o.south < room.centre[1] / CELL < o.south + o.height for o in rooms.values()):
            room.owner = "built"
    hold_with_the_hall(rooms, {k for k, r in rooms.items() if r.shell and k not in finish and r.kit.startswith("orc")})
    from bake.room_rules.room_facts.death_kind import is_fall
    for k, room in rooms.items():    # a fall's bottom room is undrawn (the user, 2026-11-25): no hollow; rock, or the open shaft where the place shows it (voids)
        said = names.get(k) or {}
        if "DEATHTRAP" in str(said.get("loadflags", "")) and is_fall(said.get("name", ""), said.get("desc", "")):
            room.owner, room.fall = "built", True
    return rooms


SIDES = ("west", "north", "east", "south")
KIT_LETTER = "k"           # a row's side letter for a side the kit stage walls (side_frames.COURSE)
ACROSS = 0.05              # cells past a side a room across is looked for
SURROUND_FACE = 0.25       # cells a face of the runtime surround's mesh spans (InstanceSurround.TILE 16 units, 4 faces a tile)
CLOSE_STEP = SURROUND_FACE   # cells between the points along a side where closing_sides() decides


def room_across(rooms, room, side, at):
    """"built" or "shell" for the room of the place on `room`'s storey covering the point just past `side` at plan position `at` (cells),
    None for none."""
    dx, dy = STEP[side]
    px, py = at[0] + dx * ACROSS, at[1] + dy * ACROSS
    for o in rooms.values():
        if o.id != room.id and o.storey == room.storey and o.west < px < o.west + o.width and o.south < py < o.south + o.height:
            return "shell" if o.shell else "built"
    return None


def surround_gives_way(rows, shell, storey):
    """`at` (cells, the row's own frame) -> whether the runtime surround draws no rock there on `storey`. The surround's mesh draws no face
    with a corner on the shell plane's rock of its storey (SurroundMesh, SurroundField.shell_at(); the plane is shell_rock.shell_rock() over
    the storey's rooms: points nearer a room the shell draws than any other room of that storey, on a surface storey or beside such a room only as far as the shell
    draws, frame_land.shell_plane()), its faces
    SURROUND_FACE cells across: so it gives way where a corner of the face round `at` is the shell's, and only the shell's own mesh can close
    it there. `shell`: the rooms the shell draws; a room of another storey neither owns nor keeps the rock here."""
    import numpy as np
    order = sorted((k for k in rows if int(rows[k][4]) == storey), key=str)
    mine = [k for k in order if k in shell]
    rects = {k: shell_rock.lattice_rect(rows[k]) for k in order}
    h = SURROUND_FACE / 2

    def gives_way(at):
        if not mine:
            return False
        px = np.array([at[0] - h, at[0] + h]) + 0.5     # the lattice's half-cell offset (lattice_rect())
        py = np.array([at[1] - h, at[1] + h]) + 0.5
        return bool(shell_rock.shell_rock(rows, rects, mine, order, px, py).any())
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
    decided by Fable 2026-11-28). A ruined kit (bake/side_pieces/ruined_kits.py) keeps its broken walls; where the shell owns the rock past a
    side of it, along the stretches beside a shell room or where the runtime surround gives way (surround_gives_way()), the shell stands a flat
    face of its rock there, facing the built room (mesh.jambs(), the face it stands beside a way into a built room: one face a side, never a
    second). Never on a side that carries a way (ways_by_side(): a sloped way, a stair, a hidden or a far exit keep their own openings), never
    over an open shaft (`open_over`: Place.open_over(), the chasm the place shows), never beside a built room (its kit closes it) or where the
    surround keeps its rock, and only on a storey the shell draws. A deathtrap
    fall's room, which nothing draws, closes on every such side beside a shell room, never by the surround's giving way."""
    ruined = frozenset(RUINED_KITS.values())
    drawn = {r.storey for r in rooms.values() if r.shell}
    shell = {k for k, r in rooms.items() if r.shell}
    gives_ways = {}
    ways = ways_by_side(edges, rows)
    out = []
    for k, room in sorted(rooms.items()):
        if room.shell or not (room.fall or room.kit in ruined) or room.storey not in drawn or not room.covered:
            continue
        letters = rows[k][7] if len(rows[k]) > 7 else ""
        shafts = open_over(room.storey) if open_over else []
        if room.storey not in gives_ways:
            gives_ways[room.storey] = surround_gives_way(rows, shell, room.storey)
        gives_way = gives_ways[room.storey]
        for i, side in enumerate(SIDES):
            if not (room.fall or (i < len(letters) and letters[i] == KIT_LETTER)) or side in ways.get(k, ()):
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
                    closed = (across == "shell" or (across is None and not room.fall and gives_way((at[0] + dx * SURROUND_FACE / 2, at[1] + dy * SURROUND_FACE / 2)))) \
                        and not any(a <= past[0] <= c and b <= past[1] <= d for a, b, c, d in shafts)
                if closed and run is None:
                    run = j
                elif not closed and run is not None:
                    a, b = run * along / n, j * along / n
                    out.append((k, side, ((x0 + ux * a) * CELL, (y0 + uy * a) * CELL, (x0 + ux * b) * CELL, (y0 + uy * b) * CELL), (dx, dy)))
                    run = None
    return out


def place_voids(frame, rooms, names, shown=None):
    """The deathtraps nobody draws whose shaft the place shows (open_shafts(), or `shown`: whether it is one of them): only there; elsewhere
    a fall stays closed rock (752's pit, FIX.639's check)."""
    if not (frame in open_shafts() if shown is None else shown):
        return []
    said = {k: names.get(k) or {} for k in rooms}
    return [r for k, r in rooms.items() if not r.shell
            and death_kind.undrawn("DEATHTRAP" in str(said[k].get("loadflags", "")), said[k].get("name", ""), said[k].get("desc", ""))]


def floor_rows(names):
    """The gems' floor rows over the whole map (socket_bed.floor_rows()): the same for every frame, made once a run."""
    from bake.inputs import hand_layers
    from bake.sockets import socket_bed
    from bake.shared import keys
    id_of = keys.room_index(names)
    return socket_bed.floor_rows(hand_layers.gems(), id_of, socket_bed.gem_pieces(), names)


def floor_room(row):
    return next(iter(row["rooms"]), None)


def floor_models(rooms, names, rows=None):
    """[(room, box)] of the floor models on the shell rooms of `rooms`: of `rows` (floor_rows(), or a frame's share of them) or of floor_rows(names)."""
    from bake.sockets import socket_bed
    out = []
    for row in floor_rows(names) if rows is None else rows:
        k = floor_room(row)
        twice = [rid for rid in row.get("floor_of", ()) if row.get("drawn") and rid in rooms and rooms[rid].shell]
        if twice:
            raise ValueError("gems_hand.json %s: floor_of names %s, whose floor the cave's rock draws: the floor would stand there twice" % (row["id"], ", ".join(twice)))
        if not row.get("drawn") or k not in rooms or not rooms[k].shell:
            continue
        grown = float(row["scale"])
        _half, (hx, hy) = socket_bed.bed_half((float(row["size"][0]) * grown, float(row["size"][1]) * grown), row["turn"])
        x, y = rooms[k].centre[0] + float(row["at"][0]), rooms[k].centre[1] + float(row["at"][1])
        out.append((k, (x - hx, y - hy, x + hx, y + hy)))
    return out


LOAD_FILES = ("bake/shared/found_facts.json", "data/folk_sizes.json", "data/vocab/directions.json", "data/vocab/landform_words.json",
              "data/vocab/room_words.json", *laid_floors.FILES)


@code_ran.memo(2)
def run_sources(edges_path, map_path, pilot_path, ways):
    """What every frame's inputs are cut from, read once a run: the edge table and the map (sources()), the pilot, the wall art, the masonry's
    forms and chambers, the open shafts, the ceilings and envelopes, the gems' floor rows, the way records and their index by room, and the
    sums of LOAD_FILES: the files the load's own readers open (the words, the folk sizes; tests/test_cave_shell_per_room.py holds it to them)."""
    from bake.cave_shell import masonry
    table, names = sources(edges_path, map_path)
    with open(pilot_path) as handle:
        pilot = json.load(handle)
    return {"table": table, "names": names, "pilot": pilot, "art": wall_art(), "forms": masonry.forms(table), "chambers": masonry.chambers(table), "tight": tight_ways.tight_rooms(map_path), "spans": tight_ways.spans(map_path),
            "shafts": open_shafts(), "hills": hillside_spec.read(), "ceilings": space.read_ceilings(), "envelopes": space.read_envelopes(), "halls": space.read_halls(),
            "floor_rows": floor_rows(names), "records": way_records(edges_path, ways), "index": side_index(edges_path, ways),
            "looks": look_skies(edges_path, ways), "bridges": bridges(edges_path, ways),
            "people": {k: people for k, (_sky, _bridge, people) in drawn_facts(edges_path, ways).items() if people},
            "variants": {key: row["floor_look"] for key, row in room_materials.whole().items() if row.get("floor_look")},
            "laid": {key: row["floor"] for key, row in room_materials.resolve().items() if row.get("floor")},
            "files": {name: call_cache.file_sha(os.path.join(ROOT, name)) for name in LOAD_FILES}}


def open_land(edges, names, looks) -> list:
    """The rooms at an end of a way up or down of `edges` that lie under the open sky (`looks`: look_skies()), none under water: what a way up
    out of the rock shows, by the game's own rule (OutdoorWays.open_land())."""
    from bake.inputs import sky
    ends = {str(e.get(key)) for e in edges if e.get("passage") == "vertical" for key in ("a", "b", "far") if e.get(key)}
    return sorted(k for k in ends if k in names and names[k].get("terrain") != "UNDERWATER" and looks.get(k) == sky.OPEN)


def frame_inputs(frame: str, edges_path, map_path=None, pilot_path="data/cave_shell_pilot.json", ways=None) -> dict:
    """All load_from() reads of frame `frame`: its rows and the edges that touch them, its rooms' entries of the run's tables (frame_slice.Strict:
    a lookup past them raises), the pilot whole, whether its shaft shows. The cave shell's task store keys the frame's prep by these."""
    from bake.cave_shell.frame_slice import Strict
    from bake.ways import way_records as records
    run = run_sources(edges_path, map_path or default_map(), pilot_path, ways)
    table, names = run["table"], run["names"]
    rows = table["frames"][frame]["rooms"]
    keys = list(rows)
    from bake.shared.keys import room_key
    servers = [room_key(k, names.get(k, {}).get("server")) for k in keys]
    out = {"frame": frame, "rows": rows, "mine": _edges_of(table, rows), "pilot": run["pilot"],
           "doors": Strict("doors", table.get("doors") or {}, ["%s:%s" % (k, d) for k in keys for d in STEP]),
           "names": Strict("names", names, keys), "art": Strict("wall art", run["art"], keys),
           "forms": Strict("forms", {k: run["forms"](k) for k in keys}, keys), "chambers": Strict("chambers", {k: run["chambers"](k) for k in keys}, keys),
           "trunks": table["frames"][frame].get("trunks") or {},
           "tight": {k: run["tight"][k] for k in keys if k in run["tight"]}, "spans": {k: run["spans"][k] for k in keys if k in run["spans"]},
           "shown": frame in run["shafts"], "hill": run["hills"].get(frame), "ceilings": Strict("ceilings", run["ceilings"], servers),
           "envelopes": Strict("envelopes", run["envelopes"], servers), "halls": {s: run["halls"][s] for s in servers if s in run["halls"]},
           "floor_rows": [row for row in run["floor_rows"] if floor_room(row) in rows or not rows.keys().isdisjoint(row.get("floor_of", ()))], "records": None, "index": None,
           "files": run["files"], "laid": {k: run["laid"][s] for k, s in zip(keys, servers, strict=True) if s in run["laid"]},
           "paving": {k: (run["people"].get(k, ""), run["variants"].get(s, "")) for k, s in zip(keys, servers, strict=True) if s in run["laid"]}}
    out["open_land"] = open_land(out["mine"], names, run["looks"])
    out["bridges"] = sorted(k for k in keys if k in run["bridges"])
    doc, index = run["records"], run["index"]
    if doc is not None:
        sides = {key for k in keys for key in index.get(str(k), ())}
        over = [str(e["far"]) for k in keys for d, e in (doc["ends"].get(k) or {}).items() if d == "up" and e.get("far")]
        out["records"] = {"ends": Strict("way ends", doc["ends"], keys + over), "sides": {"rows": Strict("way sides", records.sides(doc), sides)}}
        out["index"] = Strict("way index", index, [str(k) for k in keys])
    return out


def word_surfaces(rooms, names, trunks=None):
    """Sets what a frame's surfaces are chosen by (tone.surface_of(), floor_surface_of()) on its rooms: each room's stone and ground from its
    words, its tree from the frame's words and `trunks` (the frame's trunk rows)."""
    for k, room in rooms.items():
        said = names.get(k) or {}
        room.stone = tone.stone_of_text(said.get("desc", ""))
        room.ground = tone.ground_of_text(said.get("name", ""), said.get("desc", ""))
    trees = tone.trees_of_frame({k: (names[k].get("name", ""), names[k].get("desc", "")) for k, r in rooms.items() if r.shell and k in names})
    for k, tree in trees.items():
        rooms[k].tree = tree
    for k, said in (trunks or {}).items():
        if rooms[k].shell:
            rooms[k].trunk = (said["lying"], tuple(said["axis"]))
            if not rooms[k].ground[0]:
                rooms[k].tree = ("wood", "wood")


def ice_floor_rooms(rooms, names, trunks=None) -> set:
    """The ids of a frame's rooms whose floor the shell draws as ice."""
    word_surfaces(rooms, names, trunks)
    return {k for k, room in rooms.items() if room.shell and tone.floor_surface_of(room) == "ice"}


def load(frame: str, edges_path, map_path=None, pilot_path="data/cave_shell_pilot.json", ways=None) -> Place:
    return load_from(frame_inputs(frame, edges_path, map_path, pilot_path, ways))


def lines_by_room(place):
    """{room: the straight pieces ((x, y), (x, y)) of the walking lines through it}: its level ways, as the shell walks them."""
    out = collections.defaultdict(list)
    for a, b, _way, path in place.links:
        for k in (a, b):
            out[k] += pairwise(path)
    for k, step in [(k, step) for k, step, _way, _far in place.stubs] + [(k, step) for k, step, _side, _far in place.secrets]:
        path = way_leg(place.rooms[k], step)
        out[k] += pairwise(path)
    return out


def load_from(inputs) -> Place:
    """The frame as the shell draws it, from frame_inputs() alone."""
    frame, rows, mine, names, pilot = inputs["frame"], inputs["rows"], inputs["mine"], inputs["names"], inputs["pilot"]
    table = {"doors": inputs["doors"]}
    rooms = isles.withheld(frame, frame_rooms(table, rows, names, pilot, inputs["forms"].__getitem__, inputs["chambers"].__getitem__, mine), pilot)
    art = inputs["art"]
    for k, room in rooms.items():
        room.tone = pilot.get("tone", {}).get(k, tone.of_text(names[k].get("desc", "") if k in names else ""))
        room.desc = names[k].get("desc", "") if k in names else ""
        room.named_growth = growth_of_text(names.get(k, {}).get("desc", ""))
        room.paired = pair_of_text(names.get(k, {}).get("desc", ""))
        room.overlays = tone.overlays_of_text(names[k].get("desc", "") if k in names else "", names[k].get("name", "") if k in names else "")
        room.big = big_of(names[k].get("name", ""), names[k].get("desc", "")) if k in names else False
        room.folk = folk_of(names[k].get("name", ""), names[k].get("area", "")) if k in names else ""
        room.rock = tone.hollow_of_text(names[k].get("name", "") if k in names else "", names[k].get("desc", "") if k in names else "")
        room.wear = tone.wear_of_text(names[k].get("name", "") if k in names else "", names[k].get("desc", "") if k in names else "")
        room.art_sides = art.get(k, ())
        room.laid = inputs.get("laid", {}).get(k, "")
        room.paving = tuple(inputs.get("paving", {}).get(k, ("", "")))
        room.bridge = k in inputs["bridges"]
        said = inputs["spans"].get(k)
        room.tight, room.small = k in inputs["tight"], inputs["tight"].get(k, False) or (room.chamber and said == tight_ways.SMALL)
        room.broad = said == tight_ways.BROAD and not (room.tight or room.chamber)
    word_surfaces(rooms, names, inputs["trunks"])
    for room in rooms.values():
        if room.owner == worked.FORM:
            room.floor_read = laid_floors.read_floor(room)
    for k, rock in tone.rocks_of_frame(rooms, mine).items():
        rooms[k].rock = rock
    place = Place(frame, rooms, top=float(pilot.get("top", 2.6)), plain_walls=frame in pilot.get("plain_walls", {}),
                  uncarved=frozenset(pilot.get("uncarved", {})) & frozenset(rooms))
    place.open_land = frozenset(inputs["open_land"])
    place.voids = place_voids(frame, rooms, names, inputs["shown"])
    place.closings = closing_sides(rooms, rows, mine, place.open_over if place.voids else None)
    place.walled = frozenset(frozenset((str(e["a"]), str(e["b"]))) for e in mine if e.get("rock_face"))
    space.fill(place, names, pilot, inputs["ceilings"], inputs["envelopes"], inputs["halls"])
    records, index = inputs["records"], inputs["index"]
    if records is not None:
        set_crossings(rooms, records, index)
    joined = set()
    hidden = set()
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
                and not runs_through(rooms[a], rooms[b], rooms.values()) and leaves_by_their_side(rooms[a], rooms[b], e):
            place.links.append((a, b, way, walking_path(rooms[a], rooms[b])))
            continue
        for s, d in (("a", e.get("dir_a")), ("b", e.get("dir_b"))):
            k = e.get(s)
            if k in rooms and rooms[k].shell and d in STEP:
                other = (b if s == "a" else a)
                if other is None:
                    other = led_across(rooms, names.get(k) or {}, rooms[k], d)
                    if other is not None and rooms[other].shell:
                        if not leads_elsewhere(names.get(other) or {}, openings.FACING[d], rooms[k]):
                            if not any({k, other} == {p, q} for p, q, *_rest in place.links):
                                place.links.append((k, other, way, walking_path(rooms[k], rooms[other])))
                            joined.add(frozenset((k, other)))
                            continue
                        place.shut.add((k, STEP[d]))
                place.stubs.append((k, STEP[d], way, other))
                if e.get("kind") == "drawn":
                    place.drawn.add((k, STEP[d]))
    trunk_hollow.dig(place)
    place.domes = space.domes_of(rooms, place.links, pilot.get("domes", {}))
    hill = hillside_spec.Hillside(inputs["hill"]) if inputs.get("hill") else None
    place.isles = isles.isles_of(rooms, names, place.links, pilot.get("isles", {}), hill)
    place.open_faces = isles.opened(rooms, pilot)
    place.open_ends = frozenset((k, STEP[side]) for k, row in pilot.get("open_ends", {}).items() if k in rooms for side in row["sides"])
    place.under_open = isles.under_open(rooms, pilot)
    isles.stand_in(place)
    spot_ways(place, records, hidden, index)
    isles.unframed(place)
    lines = lines_by_room(place)
    place.pits = pits.pits_of(rooms, lines, {k for k, *_ in place.vertical}, pilot.get("pits", {})) \
        + chasms.chasms_of(rooms, lines, pilot.get("chasms", []))
    joined.update(frozenset((k, far)) for k, far, _foot, _head in place.passages)
    place.floor_models = floor_models(rooms, names, inputs["floor_rows"])
    shell = [r for r in rooms.values() if r.shell]
    for i, a in enumerate(shell):
        for b in shell[i + 1:]:
            if a.storey == b.storey and frozenset((a.id, b.id)) not in joined:
                side = shared_side(a, b)
                if side:
                    place.ribs.append((a.id, b.id, side))
    stand_outside(place, rows, mine)
    worked_slabs.throats(place)
    place.supports = supports_of(place)
    return place
