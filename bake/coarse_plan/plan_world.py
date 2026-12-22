"""The coarse plan's world: the rooms on the cell grid (make_world, load_world), how their sides lie beside each other (stretch_of, corners_of, decks_of, the way and deck gaps), and the words that say what a side is. The side pieces stand on the same stretches."""
import gzip
import json
import math
import os
import re
from collections import defaultdict

from bake.surface import desolation
from bake.land import landform_field
from bake.rooms import drawn_sides
from bake.side_plan import side_stand as sstand
from bake.shared import dry_ground
from bake.shared import grid
from bake.shared import vocab


SIDES = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
DECK_APART = 4.15
WAY_APART = 2.0
STAND_HALF = 5.0
PLATE_HALF = {"CITY": 7.0, "BUILDING": 7.0, "TUNNEL": 6.0, "CAVERN": 6.0}
DROP_CLOSES = 3.0
WET_TERRAINS = ("WATER", "RAPIDS", "UNDERWATER")
WORD_LISTS = {
    "forest": ("forest", "woods?", "woodland", "trees?", "thicket", "undergrowth", "canopy"),
    "marsh": ("marsh", "marshes", "marshy", "swamp", "bog", "fen", "mire", "reeds?"),
    "ravine": ("ravine", "chasm", "gorge", "canyon", "crevasse", "gully"),
    "cliff": ("cliffs?", "escarpment", "precipice", "sheer", "crag", "crags", "drop"),
    "hills": ("hills?", "mountains?", "ridge", "slopes?", "heights?", "peaks?"),
    "wall": ("walls?", "palisade", "stockade", "rampart", "battlements?"),
    "hedge": ("hedges?", "hedgerows?"),
}
WORDS = {name: re.compile(r"\b(%s)\b" % "|".join(names)) for name, names in WORD_LISTS.items()}
DIRECTION_WORDS = {"north": ("north", "northern"), "south": ("south", "southern"), "east": ("east", "eastern"), "west": ("west", "western")}
ALL_SIDES = re.compile(r"\b(?:on (?:either|both|all|every) sides?|(?:either|both|all|every) sides? of|all (?:a)?round|on all hands)\b")
def make_world(rooms, filler=None, hand_rooms=(), landmarks=(), indoor=(), land_at=None, regions=None):
    """The inputs of the pass. `rooms`: id -> {"x","y","z","terrain", optional "region","floor","text"}; `filler`: region -> the regions.json `filler`
    block; `hand_rooms`: rooms a hand layer (land_hand ridges, summits, massifs) covers; `landmarks`: [{"id","rooms","kind"}]; `indoor`: rooms under
    a roof (no seeds); `land_at`: optional (x, y) -> the land's height at a cell, for the relief behind; `regions`: region -> biome."""
    at_cell = defaultdict(list)
    for rid, r in rooms.items():
        at_cell[(r["x"], r["y"])].append(rid)
    wet = defaultdict(list)
    for rid, r in rooms.items():
        if r.get("terrain") in WET_TERRAINS:
            wet[(r["x"], r["y"])].append(rid)
    decks_of(rooms)
    return {"rooms": rooms, "at_cell": at_cell, "wet": wet, "filler": filler or {}, "hand_rooms": set(hand_rooms), "landmarks": list(landmarks),
            "indoor": set(indoor), "land_at": land_at, "biomes": regions or {}}
def decks_of(rooms):
    """Marks each room's `deck`: rooms drawn in one cell and storey a storey apart (stacked(one_cell=True): 762 In a Tree-top over 619 Majestic Trees)
    are on decks of their own, 0 the lowest, each with its own sides; rooms nearer than a wall's height share one plan (FIX.411). A room drawn
    on another's rectangle stands on a deck of its own a wall's height OF THAT ROOM'S SCALE over it (FIX.793 r6, the coordinator's rule "two
    storeys keep their own walls": a miniature's storey, Grey Havens 101441 2.3 over 101440 at scale 0.5, Bree 120177 over 120174, Antti's
    cottage 113281 over 113225 at 0.25): each deck's walls stand on its own floor (side_frames.flat_ground()), never the upper room's course
    on the lower floor under it."""
    at = defaultdict(list)
    for rid, r in rooms.items():
        r["deck"] = 0
        if r.get("floor") is not None:
            at[(r["x"], r["y"], r["z"])].append(rid)
    for ids in at.values():
        if len(ids) < 2:
            continue
        deck, on = 0, []
        for rid in sorted(ids, key=lambda i: (float(rooms[i]["floor"]), i)):
            if any(stacked(rooms[q], rooms[rid], one_cell=True) for q in on):
                deck, on = deck + 1, []
            rooms[rid]["deck"] = deck
            on.append(rid)
    return rooms
def wall_of(room):
    """A room's wall height: DECK_APART at the room's drawn scale (a room drawn smaller than its cell lays its walls at its scale)."""
    return DECK_APART * min(float(room.get("scale") or 1.0), 1.0) - 1e-6
def drawn_rect(room):
    """A room's drawn rectangle (west, south, east, north) on the lattice: its `rect` (a frame row's, drawn_at()'s), else its cell; None for no
    room or a room with no cell."""
    if not room:
        return None
    if room.get("rect"):
        return tuple(room["rect"])
    if "x" not in room or "y" not in room:
        return None
    return (room["x"], room["y"], room["x"] + 1, room["y"] + 1)
def rects_share(p, q, touch=1e-6):
    """Whether two rectangles (west, south, east, north) share an area (bake/grid.rects_overlap(): more than `touch` along each axis); False
    for None."""
    return p is not None and q is not None and grid.rects_overlap((p[0], p[1], p[2] - p[0], p[3] - p[1]), (q[0], q[1], q[2] - q[0], q[3] - q[1]), touch)
def storey_apart(r, q, full=False):
    """Whether rooms `r` and `q` ({floor, scale}) stand a storey apart: the higher's floor a wall's height of the lower room (wall_of(), at its
    drawn scale; `full`: at full scale, DECK_APART) or more over the lower's, so their walls' height ranges do not meet. False where a floor is
    unknown."""
    fr, fq = (r or {}).get("floor"), (q or {}).get("floor")
    if fr is None or fq is None:
        return False
    low, high = (r, q) if float(fr) <= float(fq) else (q, r)
    return float(high["floor"]) - float(low["floor"]) >= wall_of({} if full else low)
def way_apart(r, q):
    """Whether a way of room `q` runs on another storey than a wall of room `r` (or the other way round): their floors stand WAY_APART or more
    apart, a way's own height (side_small.storey_apart() and same_place(): a closed face counts against a way only on the way's own storey,
    the coordinator's rule of 2026-12-03). Not storey_apart(): at a wall's height a thicket of Moria's storey -5 stands in the way of a room
    2-4 units off (T3, FIX.793 r8c). False where a floor is unknown."""
    fr, fq = (r or {}).get("floor"), (q or {}).get("floor")
    return fr is not None and fq is not None and abs(float(fr) - float(fq)) >= WAY_APART
def above(high, low):
    """Whether room `high`'s floor stands over room `low`'s by more than side_stand.FLOOR_AGREE: not at one floor, so a wall at `low`'s floor
    is no wall at `high`'s (side_stand's one rule). False where a floor is unknown."""
    fh, fl = (high or {}).get("floor"), (low or {}).get("floor")
    return fh is not None and fl is not None and float(fh) - float(fl) > sstand.FLOOR_AGREE
def stacked(r, q, one_cell=False):
    """Whether rooms `r` and `q` stand two storeys apart: a storey apart (storey_apart()) and drawn on one rectangle (their drawn rectangles
    share an area), or, `one_cell`, drawn in one cell of the map a full storey apart whether or not their rectangles overlap (decks_of(): two
    miniatures side by side in a cell with a cliff step between keep their own walls, as main laid them; Cities' decision, FIX.793 r8c; side
    by side nearer than a full-scale wall they keep one plan, FIX.411). Each is a deck of its own; rooms nearer share one deck."""
    return storey_apart(r, q) and rects_share(drawn_rect(r), drawn_rect(q)) or one_cell and storey_apart(r, q, full=True)
def apart(r, q):
    """Whether rooms `r` and `q` each keep their own walls on a line they share: a storey apart (storey_apart(): two rooms side by side in one
    cell with a cliff step between, a miniature over its full-cell neighbour) or one over the other on one rectangle not at one floor
    (drawn_apart()). Two sides of such rooms are never twins (side_compose.twin_of())."""
    return storey_apart(r, q) or drawn_apart(r, q)
def drawn_apart(r, q):
    """Whether rooms `r` and `q` stand one over the other at all: drawn on one rectangle, not at one floor (above() either way: a tower's top
    over its inside, a gallery half a storey up). Their sides are two rooms' walls, each at its own floor (side_stretches.drawn_together()),
    though they share one deck while not stacked()."""
    return (above(r, q) or above(q, r)) and rects_share(drawn_rect(r), drawn_rect(q))
def level_of(rooms, e):
    """(storey, deck) of an edge's side: face a's storey, the higher deck of its two rooms (decks_of())."""
    a, b = rooms[e["a"]], rooms.get(e.get("b") or "")
    return a["z"], max(a.get("deck", 0), (b or {}).get("deck", 0))
def plate_half(room):
    return PLATE_HALF.get(room.get("terrain", ""), STAND_HALF)
def corners_of(room, side):
    """The lattice corners of a room's side: the cell (x, y) is [x, x+1] x [y, y+1]; a room of a local frame with a `rect` (bake/side_pieces/side_frames.py:
    [west, south, east, north] on the same lattice) has its own rectangle's sides."""
    if "rect" in room:
        x0, y0, x1, y1 = room["rect"]
        return {"north": ((x0, y1), (x1, y1)), "south": ((x0, y0), (x1, y0)), "east": ((x1, y0), (x1, y1)), "west": ((x0, y0), (x0, y1))}[side]
    x, y = room["x"], room["y"]
    return {"north": ((x, y + 1), (x + 1, y + 1)), "south": ((x, y), (x + 1, y)),
            "east": ((x + 1, y), (x + 1, y + 1)), "west": ((x, y), (x, y + 1))}[side]
OPPOSITE = vocab.opposite(4)
LINE_BODIES = ("forest", "marsh", "ridge", "escarpment", "hand")
def on_line(room, e):
    """Room `room` as edge `e` stands on it: a room drawn smaller than its cell (`scale`, FEAT.210) at its cell, not its own rectangle, where `e`
    is a land body's (LINE_BODIES: a forest, a marsh, a ridge, an escarpment, a hand ridge; the edge's `coarse` mark): the land's mass stays on
    the cell's line at full size, beside the small room's own ground (the user, 2026-11-11: the big trees by the Forsaken Inn 117057); a built
    course (a wall, a fence, a hedge, a kit) stands on the small room's own side. `room` itself for any other (None for None)."""
    if room is None or "scale" not in room or str(e.get("coarse") or "").split(":")[0] not in LINE_BODIES:
        return room
    return {k: v for k, v in room.items() if k not in ("rect", "scale")}
def stretch_of(rooms, e):
    """The lattice corners (p, q), p < q, of the stretch edge `e` stands on: the part of room a's side that room b's facing side shares (FIX.417: a
    room wider than a cell met by several rooms across has one edge per room across, each on its own stretch), a's whole side where b is not on
    that line (no b, a long way, b in another place), b's side where a is not in `rooms`; a stretch the edge names itself (`stretch`: a room's
    own wall past its ways, side_frames.rests()) as named. None where neither face has a side in `rooms`. Every bake step reads an edge's line
    here, never a room's whole side."""
    if e.get("stretch"):
        p, q = (tuple(c) for c in e["stretch"])
        return min(p, q), max(p, q)
    a, b = (on_line(rooms.get(e.get(f) or ""), e) for f in ("a", "b"))
    da = e.get("dir_a")
    db = e.get("dir_b") or OPPOSITE.get(da)
    if a is None or da not in SIDES:
        if b is None or db not in SIDES:
            return None
        p, q = corners_of(b, db)
        return min(p, q), max(p, q)
    p, q = corners_of(a, da)
    p, q = min(p, q), max(p, q)
    if b is None or db != OPPOSITE[da]:
        return p, q
    r, t = corners_of(b, db)
    r, t = min(r, t), max(r, t)
    k = 1 if da in ("north", "south") else 0
    if abs(p[k] - r[k]) > 1e-6:
        return (r, t) if b.get("scale", 1.0) < a.get("scale", 1.0) else (p, q)
    lo, hi = max(p[1 - k], r[1 - k]), min(q[1 - k], t[1 - k])
    if hi - lo <= 1e-6 or (lo <= p[1 - k] + 1e-6 and hi >= q[1 - k] - 1e-6):
        return p, q
    return ((lo, p[1]), (hi, p[1])) if k == 1 else ((p[0], lo), (p[0], hi))
def segments(world, edges):
    """The closed edges that stand on the world's land, one per lattice segment, storey and deck (decks_of()): {key, a, b, side, p, q, z, deck}. A
    closed edge whose rooms are not both in the world (a local space) is left out."""
    rooms = world["rooms"]
    out = {}
    for e in edges:
        if e.get("kind") != "closed" or e.get("dir_a") not in SIDES:
            continue
        a, b = e["a"], drawn_sides.across(e)
        if a not in rooms or (b and b not in rooms):
            continue
        p, q = stretch_of(rooms, e)
        z, deck = level_of(rooms, e)
        key = (p, q, z, deck)
        out.setdefault(key, {"key": e["key"], "a": a, "b": b, "side": e["dir_a"], "p": p, "q": q, "z": z, "deck": deck,
                                         "closures": tuple((e.get(c) or {}).get("kind", "") for c in ("closure_a", "closure_b"))})
    return list(out.values())
def chains_of(segs):
    """Connected closed sides: two share a corner on one storey and deck, and the corner is not a T or a crossing (three or more closed sides meet)."""
    at = defaultdict(list)
    for i, s in enumerate(segs):
        at[(s["p"], s["z"], s.get("deck", 0))].append(i)
        at[(s["q"], s["z"], s.get("deck", 0))].append(i)
    parent = list(range(len(segs)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for members in at.values():
        if len(members) == 2:
            parent[find(members[0])] = find(members[1])
    groups = defaultdict(list)
    for i in range(len(segs)):
        groups[find(i)].append(segs[i])
    return sorted(groups.values(), key=lambda g: (g[0]["z"], g[0].get("deck", 0), g[0]["p"], g[0]["q"]))
CLAUSE_SPLIT = re.compile(r";|,\s*(?:and|but|while)\b|\swhile\s")
def side_sentences(text, side, whole=None):
    """The words of `text` (lower case) about compass side `side`: of each sentence that names it, only the clauses that do, so that "A sturdy
    wooden fence stands to the south, while dense thorny bushes grow in abundance to the north" (Grazing Land 110579) gives its south the fence
    and not the thorns; a sentence `whole` (a compiled pattern) matches is kept whole, and so is one about every side at once (ALL_SIDES: "huge
    cliff walls on either side of you", Nan Duin 297)."""
    names = DIRECTION_WORDS.get(side, ())
    named = [re.compile(r"\b%s\b" % n) for n in names]
    out = []
    for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()):
        if (whole is not None and whole.search(sent)) or ALL_SIDES.search(sent):
            out.append(sent)
        elif any(rx.search(sent) for rx in named):
            out.extend(c.strip() for c in CLAUSE_SPLIT.split(sent) if any(rx.search(c) for rx in named))
    return " ".join(out)
def both_say_hedge(rooms, a, b, side, kinds=("", "")):
    """Whether BOTH faces (rooms `a` and `b`, `a` on compass `side`) of a side say hedge: each by the words about its own side of it or by its
    closure kind (`kinds`, the edge bake's reading of the face), and at least one in words (those sentences or its room's name), because a closure
    kind alone is the terrain's default look and many sides have it. Then the side is a hedge, whatever body a chain's other rooms (a town's) give
    it and whatever the terrain suggests (the user, 2026-11-11, Tharbad 11214 west). One face saying it changes nothing. The one place the rule lives."""
    opp = OPPOSITE.get(side)
    if not (b and opp and a in rooms and b in rooms):
        return False
    said = [bool(WORDS["hedge"].search(side_sentences(rooms[r].get("text"), d) + " " + (rooms[r].get("name") or "").lower()))
            for r, d in ((a, side), (b, opp))]
    return any(said) and all(said[i] or kinds[i] == "hedge" for i in (0, 1))
def load_world(map_path, floors, overlays_dir, drawn, land_dir):
    """The world of the pass from the bake's own files: the MMapper map (cells, terrain, text), `floors` (room id -> floor, and so which rooms
    stand on the world's land: bake/inputs/spaces.py land_floors()), regions.json (region by area, filler, biome), the hand's rooms (land_hand ridges,
    massifs) and the landmarks. `drawn`: the edge bake's `world` (FrameGeometry.world_moved(): the world's rooms the game draws off their MMapper
    cell); such a room stands where it is drawn (drawn_at())."""
    from bake.shared import mapxml
    from bake.inputs import room_reading as rr
    from bake.inputs import sky as room_sky
    skies = room_sky.stamp(rr.load(map_path))
    floors = {str(rid): float(f) for rid, f in floors.items()}
    with open(os.path.join(overlays_dir, "regions.json"), encoding="utf-8") as handle:
        regions = json.load(handle)
    area_region = {name: v.get("region", "") for name, v in regions.get("areas", {}).items()}
    filler = {name: v["filler"] for name, v in regions.get("regions", {}).items() if isinstance(v.get("filler"), dict)}
    biomes = {name: v.get("biome", "") for name, v in regions.get("regions", {}).items()}
    rooms = {}
    for m in mapxml.rooms_of(map_path):
        if m.id in floors:
            rooms[m.id] = {"x": m.x, "y": m.y, "z": m.z, "terrain": m.terrain, "name": m.name, "area": m.area, "region": area_region.get(m.area, ""),
                           "floor": floors[m.id], "text": m.desc, "sky": room_sky.of_room(skies.get(int(m.id), {})),
                           "deathtrap": "DEATHTRAP" in m.loadflags}
    for rid, row in (drawn or {}).items():
        if rid in rooms:
            drawn_at(rooms[rid], row)

    land = landform_field.load(land_dir)
    rooms = dry_ground.laid(rooms, land.dry)

    from bake.inputs import hand_layers
    hand = set()
    for ridge in hand_layers.read("land").get("ridges") or []:
        hand.update(str(r) for r in ridge.get("rooms", ()))
    for massif in massif_rooms(overlays_dir):
        hand.add(massif)
    landmarks = [{"id": lm["id"], "rooms": [str(r) for r in lm.get("rooms", ())], "kind": lm.get("kind", ""),
                  "agrees": {"ridge": ("ridge", "escarpment"), "settlement": ("town_wall",)}.get(lm.get("kind", ""), ())}
                 for lm in hand_layers.read("landmarks").get("landmarks") or []]
    world = make_world(rooms, filler=filler, hand_rooms=hand, landmarks=landmarks, regions=biomes)
    world["desolation"] = desolation.states(desolation.record(map_path)[0])
    world["hill"] = landform_field.hill_rooms(land) & set(rooms)
    from bake.water import marsh
    world["marsh"] = marsh.marsh_rooms({rid: {"terrain": r["terrain"], "name": r["name"], "desc": r.get("text") or "", "x": r["x"], "y": r["y"],
                                              "z": r["z"], "dry_ground": r.get("dry_ground")} for rid, r in rooms.items()}) & set(rooms)
    return world
FULL = 0.999
def drawn_at(room, row):
    """Stands `room` where the game draws it in the world's frame (FIX.411): `row` [west, south, width, height, storey(, scale)] in cells, a cell c
    spanning [c - 0.5, c + 0.5), as FrameGeometry writes it; its cell (x, y) the lattice cell under its rectangle's middle, `rect` on side_compose's
    lattice (corners_of()), `z` its storey. A room drawn smaller than its cell (FEAT.210) has its own rectangle too, and `scale`, what its contents
    are drawn at (MapLayout.scale_of(); a table before FEAT.210 lacks it: the square root of its area): its sides are laid on its rectangle, at it
    (bake/side_pieces/side_small.py)."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    rect = (w, s, w + float(row[2]), s + float(row[3]))
    room.update(x=int(math.floor((rect[0] + rect[2]) / 2.0)), y=int(math.floor((rect[1] + rect[3]) / 2.0)), z=int(row[4]), rect=rect)
    scale = float(row[5]) if len(row) > 5 else min(1.0, math.sqrt(float(row[2]) * float(row[3])))
    if float(row[2]) < FULL or float(row[3]) < FULL or scale < FULL:
        room["scale"] = min(scale, 1.0)
    return room
def massif_rooms(overlays_dir):
    """The rooms of data/overlays/massifs.json (the massifs tool's overlay, not a hand layer of hand_layers)."""
    path = os.path.join(overlays_dir, "massifs.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return [str(r) for m in json.load(handle).get("massifs") or [] for r in m.get("rooms", ())]
def read_edges(path):
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)
