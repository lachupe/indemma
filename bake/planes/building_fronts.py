"""The way into a building drawn as a model (FEAT.224, tower entrances, 2026-11-12): where its model stands, and the land under it.

The user (2026-11-12, at End of the Worn Trail 87, whose east exit IS the Dwarven Guard Tower): "the tower is exactly this room's east
exit, so its entrance must stand at the room's east side line, facing this room". It stood a thin tower 12 units past that line, past the
gorge, on a spike of rock 19 high raised just for it (the game's ModelFooting foot under a model seated at the room's floor over a gorge).

The class rule, decided here and only here (the game draws what it is given):
- every front way into a building drawn as a model (the edge's portal `piece` in PIECES: a tower, a dark tower, a house, a hut, a chapel, a
  gate) stands with the model's FRONT ON the side line of the room it is entered from, at the side's middle, facing that room; its
  footprint lies beyond the line, WIDTH x DEPTH units (SIZES; a tower is as deep as it is wide); a hand's size and place of the way
  (the edge's portal `hand_front`: HAND_KEYS) win over the kind's: its size (size_of()) and its offset along the side (along_of())
  (MAPEDIT.623, 2026-11-14: the user's smaller tower against the north side never showed, the front drawn at its kind's size at the
  side's middle);
- no pedestal or spike: the land under the footprint is set to the room's floor by the terrace (bake/planes/mouth_land.py terrace(), the general
  cut and fill), cut where it stood higher, filled where lower but never filled more than FILL_MOST anywhere, and its rim never
  steps more than a cave mouth's (mouth_land.rim_most(), E21 rule 1: no cliff of its own, no pad rim over a gorge, no cut face
  behind); where the land beyond falls away more than that the footprint shrinks (SHRINK) till it holds;
- a house stands OUTSIDE its doorway, never in the room it is entered from (the user, 2026-11-28, ADR 0163: "Outside, may overlap
  neighbour"; of the way station before: a building "can go into neighbours rooms for the depth of a side too"): its model box may lie on the
  next room's edge strip (the band between that room's side line and its walkable core, heights.json `core`) but never on another room's
  core or walk (`held`), nor on water, a mouth's land or another's door; where its doorway's spot is taken it slides along the side line,
  both ways, to the nearest spot where the box is clear (slides_of(): its door stays on the doorway's side line), the largest share first.
  Where no spot along the side holds, the bake's last resort (the user, 2026-11-28: "Inside, against the wall"; rim_seat()) stands it inside
  its front room along that side, its back BACK_IN (or a fine point more) short of the line, shrunk so its box never reaches the room's
  walkable core; where not even a house LEAST deep fits between the wall and the core, the row says why in `no_ground` and no model
  stands (reported, no spot invented). No hand stands a front inside: the hand `inside` is refused (the user, 2026-11-28: "Same rule as
  the rest"; HAND_KEYS, hand_of());
- one house, one model (the user, 2026-11-28: "One house, both doors"): the fronts of one space (a building entered by two doorways) stand
  one model, at the first of them that holds one (the space's main way first, lay_all()); the others' rows say `with` that front and the
  game stands nothing at them (BuildingFront.stand_front()). Where another door into the house opens from a room whose floor lies within
  STEP_MOST (bake.json heights `step_max`) of the front room's, the land under the house is levelled to the front room's floor over that
  door's threshold too, and that door takes the step (the row's `steps`, step_of(); the release's door check allows it, doors.faults():
  the user, 2026-11-28, of Green Street 1855 S and 1856 N 0.8 under it: "Full size, level to 1855"); further apart, its threshold is held;
- a hand's width of a cell or more is drawn at that size, over the cells beside the front room's side (`along` says which way); a narrower
  front stays within the side;
- the land is laid for the samples under the model, not only its fit: the footprint carries SIDE_PAD either side and BACK_PAD behind (the pads
  may lie on another's land, which is never moved); the game draws no model larger than its row (BuildingFront.stand() scales it down), so the
  row's size is the box;
- the land under the drawn box is level in every point the game reads: the 25 samples of ModelFooting.ground_under() on the box, each a
  triangle of the fine grid (box_air(): a seat that leaves the model more than AIR_KEEP in the air is not taken; 109989 N, FIX.659); the
  room's side line is the room's own rectangle's (mouth_land.middle(): the plate's recorded `middle`), never the plate's wandering point (15687 W);
- no model hangs over its land or stands on the water the game reads (FIX.708): AIR_KEEP is the game's FOOT_LEAST, and the water under a model of the size
  the game moves off water (CLASS_WET_LARGEST) is classes.bin's, the layer ModelFooting.wet_points() reads, as well as the water sheet's (class_wet());
  a deck room (water.json `decks`, the game's floor of the room: a pier a house stands beside) is stood at its deck, not at the water the plate's plane
  says (deck_plate(): 118302 N floated 0.9 over its pad);
- no model stands on no ground (FIX.659, ground_of()): no seat takes water under the model's box (water at the floor's height too); where
  none is left the row says why in `no_ground` and the game stands no model at that way (BuildingFront.no_ground(); decided by the worker,
  2026-11-26: a house the land cannot carry is not drawn rather than drawn in the water or the air);
- a way whose cells lie on a footprint with a ground room (space.ground_level) stands at that room's floor, land and model alike
  (standing_plate()): the row's `rise` is how far its threshold lies over the floor of the room it is entered from (negative: under it);
- no front's land lies on another portal's door threshold (lay_all(): the doors' whole thresholds are held for every front but the door's own);
- a tower's model is picked here too, by the culture and state the reading gave its site (sites.json; TOWER_LOOK), as
  bake/planes/mouth_frames.py picks a cave's frame; none where no installed model fits (the game's look then); a gate's by its culture
  (GATE_LOOK: a gate in a wall, never towers; FIX.522), where its way takes no look of its own.

- the ways the game drew a Meshy model at by its own pick (the portal's `entrance_model` look) stand here too (B3 step 2b-2,
  bake/planes/entrance_fronts.py): the bake picks the look's piece by the game's rule, sizes it by its own bounds and seats it as any front; the
  piece of every such way, seated here or not (a cave mouth's, a small room's), is in the file's `entrances`; the game picks nothing
  (EntranceModels.chosen() is deleted). A way with a hand's `model` is drawn by the game as it always was.

Written into the land stage's own file (mouth_land.SEATS, mouth_seats.json): `buildings` {"room:side": {along, width, depth, piece,
slid?, with?, steps?, rise?, inside?, back?, outside?, model?, tall?, laid, why?, no_ground?}} and each laid footprint in `laid` (held from then on, as a mouth's: mouth_land.Held; the side bake holds that
side). The game: BuildingFront (src/runtime/world/building_front.gd) stands the model there; ModelFooting raises no foot under it."""
from __future__ import annotations

import functools
import json
import math
import os
import re

import numpy as np

from bake.room_rules import model_doors, model_pool
from bake.inputs import folk
from bake.shared import vocab
from bake.shared.grid import STEP_MAX, east_cells, north_cells
from bake.edges.door_sites import PAD_IN, approach, level_of
from bake.layout_py import overlay_check
from bake.planes import building_size

PIECES = ("tower", "dark_tower", "house", "hut", "chapel", "gate")
TOWERS = ("tower", "dark_tower")
COURSE = "course"
COURSE_GAP = 5.0
SIZES = {"tower": (8.0, 8.0), "dark_tower": (10.0, 10.0), "house": (10.0, 8.0), "hut": (7.0, 6.0), "chapel": (9.0, 9.0), "gate": (12.0, 6.0)}
SHRINK = (1.0, 0.875, 0.75, 0.625)
STEP_MOST = STEP_MAX
LEAST = 4.0
FILL_MOST = 3.1
SIDE_PAD = 2.0
SLIDE_STEP = 0.5
DOOR_HALF = 1.0
WINDOW_IN = 0.8125
POINT = 2.0
AIR_KEEP = 0.5
CLASS_WET_LARGEST = 12.0
CLASS_WATER = 127
OUTER_PLANS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "house_kit", "outer", "forts.json")
WATER_UNDER = "water under the model"
NO_SPOT = "no spot outside its doorway along the side"
AT_ITS_SIDE = "stood at its side in its room's own frame, no land laid"
BACK_IN = 0.25
BACKS = (BACK_IN, BACK_IN + POINT)
FACE_KEEP = 1.0
CORE_CLEAR = 0.1
BACK_PAD = 2.0
MARGIN = 3.0
IN = PAD_IN
GAPS = (0.0, 2.0, 4.0, 6.0, 8.0)
CLASS_K = 4
TOWER_TALL = 10.0
TOWER_LOOK = {
    "dwarven": {"": "tower_dwarven"},
    "dunedain": {"ruined": "ruined_tower_dunedain", "": "tower_dunedain"},
    "elven": {"": "tower_elven"},
    "mannish": {"ruined": "ruined_tower_mannish", "worn": "ruined_tower_mannish", "abandoned": "ruined_tower_mannish", "": "tower_mannish"},
    "": {"ruined": "ruined_tower_mannish", "": ""},
}
HOUSES = ("house", "hut")
LEAN_UNDER = 11.0
WATER_HOUSE = re.compile(r"\bboat ?houses?\b|\bto house [^.]{0,40}\bboats\b|\b(?:water ?)?mills?\b|\bpier ?houses?\b", re.I)
HOUSE_TALL = 7.0
HOUSE_LOOK = {"mannish": {"ruined": "front_ruined_house", "": ""}, "dunland": {"ruined": "front_ruined_house", "": ""},
              "": {"ruined": "front_ruined_house", "": ""}}
BURNED_LOOK = "front_burned_house"
BURNED_TALL = 3.73
STATE_OF = {"razed": "ruined"}
CITY = "town"
CITY_SIZE = (8.0, 3.0)
CITY_LAND = "a city stands on its own land, its gate in its own wall"
GATE_TALL = 8.0
GATE_LOOK = {"elven": "city_gate_elven", "dunedain": "city_gate_dunedain", "mannish": "city_gate_mannish", "": "city_gate_mannish"}
LETTER = vocab.letters(4)
NORMAL = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}
HAND_KEYS = ("along", "width", "depth", "over_line", "drop")
OLD_KEYS = ("inside",)
CLIFF_SET = ("cliff",)
ROCK_DOOR = "rockdoor"
ROCK_LOOKS = ("inlay", "rockdoor")
ROCK_FACE = (9.0, 4.0)
ROCK_LIP = 1.0


def fronts_of(edges):
    """The front ways into buildings of an edge table: [{key, room, side (letter), dir (name), piece}], one per (room, side). A hand's
    gate (a great gate a hand sized: Moria's, the Last Bridge's fort) keeps its hand's place."""
    out, seen = [], set()
    for e in edges:
        p = e.get("portal") or {}
        face = p.get("face")
        city = p.get("piece") == CITY and bool(p.get("model"))
        course = p.get("piece") == COURSE
        if e.get("way_kind") != "portal" or p.get("look") != "model" or (p.get("piece") not in PIECES and not city and not course) or face not in ("a", "b"):
            continue
        if p.get("by") not in ("front", "hand") or (p.get("by") == "hand" and p.get("piece") == "gate"):
            continue
        name = str(e.get("dir_" + face, "")).lower()
        room = str(e.get(face, ""))
        if name not in LETTER or not room or (room, name) in seen:
            continue
        seen.add((room, name))
        front = {"key": e.get("key", ""), "room": room, "side": LETTER[name], "dir": name, "piece": "hut" if course else p["piece"],
                 "look": str(p.get("entrance_model") or ""), "into": str(e.get("b" if face == "a" else "a") or "")}
        if course:
            front["course"] = True
        elif hand_model_of(p):
            front["model_file"] = hand_model_of(p)
        if p.get("gated", False):
            front["gated"] = True
        hand = hand_of(e, p.get("hand_front"))
        space = str(p.get("space") or "")
        if space:
            front["space"], front["by"] = space, p.get("by")
        if hand:
            front["hand"] = hand
        out.append(front)
    for e in edges:
        d = e.get("door") or {}
        face = d.get("face")
        if e.get("way_kind") != "door" or d.get("look") not in ROCK_LOOKS or face not in ("a", "b"):
            continue
        name = str(e.get("dir_" + face, "")).lower()
        room = str(e.get(face, ""))
        if name not in LETTER or not room or (room, name) in seen:
            continue
        seen.add((room, name))
        size = float(d.get("size") or 1.0)
        out.append({"key": e.get("key", ""), "room": room, "side": LETTER[name], "dir": name, "piece": ROCK_DOOR, "look": "",
                    "set_into": CLIFF_SET[0], "hand": {"width": round(ROCK_FACE[0] * size, 2), "depth": ROCK_FACE[1]}})
    return out


def hand_of(e, said):
    """What a hand stated of the front of way `e` (its portal's `hand_front`): its HAND_KEYS. A hand that still stands the front inside its
    room (`inside` true: the old seat, deleted with ADR 0163) is refused: ValueError naming the way. Pure."""
    said = said or {}
    if any(said.get(k) for k in OLD_KEYS):
        raise ValueError("building front %s: a hand's `inside` front is no longer a seat (ADR 0163: every house stands outside its doorway); "
                         "take its place off the hand line (tools/place_by_hand.py)" % e.get("key", ""))
    return {k: v for k, v in said.items() if k in HAND_KEYS}


def beyond(e, room):
    """The front (fronts_of()) of way `e` from `room` when its building is drawn as a model whose footprint lies beyond the side (every
    building's, ADR 0163), else None: that model is the side (side_compose: no wall either side of its way; city_ring.front_of(): the
    town's ring goes round it; the user, 2026-11-16, at the Dunland camp's hide hut 12858: "cut off the village like twice")."""
    fronts = fronts_of([e])
    if not fronts or fronts[0]["room"] != room or fronts[0].get("course") or fronts[0].get("gated"):
        return None
    return fronts[0]


def rock_laid(e, laid):
    """True when way `e` is a door in the rock whose face the planes step laid (`laid`: side_small.building_laid_of()), from either of its rooms."""
    fronts = fronts_of([e])
    return bool(fronts) and fronts[0]["piece"] == ROCK_DOOR and (fronts[0]["room"], fronts[0]["side"]) in (laid or {})


def size_of(m):
    """(width, depth) units of a front `m` before the land has its say: the hand's (fronts_of() `hand`, both or neither), else its kind's
    (SIZES). A hand's size always wins over the kind's (MAPEDIT.623: the user's smaller tower never showed)."""
    hand = m.get("hand") or {}
    if "width" in hand and "depth" in hand:
        return float(hand["width"]), float(hand["depth"])
    if m.get("size"):
        return float(m["size"][0]), float(m["size"][1])
    piece = m["piece"]
    return SIZES[piece]


def hand_model_of(portal):
    """The model file a portal way (an edge row's `portal`) is given by its place or a hand, stood by the game at that way (PortalIcon.build()),
    "" for none: a course gate, a city's own model and side_small's built shape are no model of the way's own. A front with one stands it,
    never a door of another front's house (one_house(), ADR 0216: "We should never drop hand crafted models, unless hand-dropped"; FIX.707,
    the stables model at Jasper's Tavern 11964 W stood nowhere, a `with` door of the tavern at 11969 E). Pure."""
    model = str(portal.get("model") or "")
    if not model or portal.get("piece") in (CITY, COURSE) or model == overlay_check.MODEL_BUILT:
        return ""
    return model


def house_of(space, model_file="", main_model=""):
    """The house a front stands for, by its space and its own model (hand_model_of()): the fronts of one space with no model of their own are
    one house ("One house, both doors", ADR 0163); a front with its own model is a building of its own. `main_model`: the own model of its
    space's main front (main_models()): a front with none of its own is a door of that house (FIX.870: a modelled main front and a plain
    second door are one building, never two). One key for one_house(), lay_all() and house_faults' `double` (house_key()). Pure."""
    own = model_file or main_model
    return "%s %s" % (space, own) if own else space


def main_models(fronts):
    """{space: the own model of its main front} (the portal's `by` "front" with a `model_file`; the first where several differ) of `fronts`
    (dicts with `space`, `by`, `model_file`). Pure."""
    out = {}
    for m in fronts:
        if m.get("space") and m.get("by") == "front" and m.get("model_file"):
            out.setdefault(m["space"], m["model_file"])
    return out


def house_key(m, mains):
    """The house key (house_of()) of front `m` (fronts_of()), None for a front that is no house's (no space, or a piece not in PIECES);
    `mains` main_models() of all fronts. Pure."""
    if not m.get("space") or m["piece"] not in PIECES:
        return None
    return house_of(m["space"], m.get("model_file", ""), mains.get(m["space"], ""))


def model_fit(width, depth, size, tallest=math.inf):
    """(width, depth) units of a model of `size` (x, y, z: building_size.model_size()) as the game draws it in a box `width` across and `depth`
    deep: scaled alike every way to the largest that fits the box and stands no taller than `tallest` (PortalIcon.place_model()), floored to
    the centimetre so the game's own fit of it is the same model at the same size. Pure."""
    sx, sy, sz = (max(float(v), 0.001) for v in size)
    fit = min(float(width) / sx, float(depth) / sz, float(tallest) / sy)
    return math.floor(sx * fit * 100.0) / 100.0, math.floor(sz * fit * 100.0) / 100.0


def hand_caps(path=None):
    """{space id: its hand's `model_height`, or None where the hand grows the model (`model_scale`)} of the hand layer's spaces
    (data/overlays/layout_hand.json): the cap the game stands a hand's model under (PortalIcon.build()); a grown model is drawn past its box."""
    import os
    from bake.shared.common import PROJECT
    try:
        with open(path or os.path.join(PROJECT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces") or {}
    except OSError:
        return {}
    out = {}
    for sid, sp in spaces.items():
        if float(sp.get("model_scale", 1.0)) != 1.0:
            out[sid] = None
        elif "model_height" in sp:
            out[sid] = float(sp["model_height"])
    return out


def smial_paths(path=None):
    """The model files the game stands as a hobbit's house of its own size (data/props/hobbit_holes.json `models` with no `pool_only`:
    SmialModel.name_of(), PortalIcon.build_smial_model() / build_home()), never fitted into a row."""
    import os
    from bake.shared.common import PROJECT
    try:
        with open(path or os.path.join(PROJECT, "data", "props", "hobbit_holes.json"), encoding="utf-8") as handle:
            models = json.load(handle).get("models") or {}
    except OSError:
        return frozenset()
    return frozenset(str(m.get("path", "")) for m in models.values() if m.get("path") and "pool_only" not in m)


def plan_boxes(path=OUTER_PLANS):
    with open(path, encoding="utf-8") as handle:
        spaces = json.load(handle)["spaces"]
    return {space: (row["size"][0], row["size"][2]) for space, row in spaces.items() if row.get("door_foot")}


def fit_models(fronts, caps=None, measure=None, smials=None, plates=None, culture_of=None, plans=None):
    """`fronts` (fronts_of()) with the box of each front a hand's model stands at (`model_file`) cut to that model's own fit (model_fit()) inside
    the box it stood in (size_of()): the one place the drawn box of a front's model is decided. The land is levelled under it (seat()), the side
    pass's spans are its (side_takers.boxes_of(): the row), and the game's fit of the model into the row draws it at the row
    (PortalIcon.place_model(), BuildingFront.placed_of()). 30 of 141 rows stood wider or deeper than their model by over half a unit
    (the watermill at 9686 E by six), the side pass counting open land beside it closed (FEAT.271 plot). Written to the hand's width and depth,
    as entrance_fronts.fit_fronts() writes a piece's fit. A course gate's hut (no model), a hand that grows its model, a hobbit's house
    (smial_paths(): stood at its own size), a house kit plan (model_doors.SHELLS: the same) and a model with no geometry keep their box. A place built
    outside as a house kit plan (`plans`, plan_boxes()) takes that plan's own box. Pure but for reading the files (`measure`: building_size.model_size)."""
    from bake.planes import entrance_fronts
    caps = hand_caps() if caps is None else caps
    measure = building_size.model_size if measure is None else measure
    smials = smial_paths() if smials is None else smials
    plans = plan_boxes() if plans is None else plans
    out = []
    for f in fronts:
        if f.get("space") in plans:
            w, d = plans[f["space"]]
            out.append(dict(f, hand=dict(f.get("hand") or {}, width=w, depth=d)))
            continue
        path, space = f.get("model_file"), f.get("space") or ""
        fitted = path and path not in smials and not path.startswith(model_doors.SHELLS) and not f.get("course") and caps.get(space, math.inf) is not None
        size = measure(path) if fitted else None
        if size:
            facts = None if entrance_fronts.said_box(f) else building_size.facts_of(model_path=path)
            if facts:
                near = building_size.near_of(facts, culture_of(f) if culture_of else "", building_size.plot_of(f, plates), size)
                w, d = model_fit(near[0], near[1], size, caps.get(space, math.inf))
            else:
                w, d = model_fit(*size_of(f), size, caps.get(space, math.inf))
            f = dict(f, hand=dict(f.get("hand") or {}, width=w, depth=d))
        out.append(f)
    return out


def along_of(m, run, width):
    """Units along the side a front `m` stands off its middle: the hand's `along` (fronts_of() `hand`), kept within the side's half
    length `run` for a footprint `width` across, a footprint wider than the side kept over the whole of it; where no hand said, a model narrower than LEAN_UNDER against the end its plot is closed at
    (`lean`, lean_of(): -1 the lower end, 1 the higher, 0 the middle); a wider one stays in the middle, its walls within ACROSS of both
    flanks already (Fable's houses review, 2026-12-02). Pure."""
    room = abs(run - width / 2.0)
    hand = m.get("hand") or {}
    lean = float(m.get("lean", 0)) if width < LEAN_UNDER else 0.0
    said = float(hand["along"]) if "along" in hand else lean * room
    return float(min(max(said, -room), room))


def lean_of(m, plate, rooms_at, exits):
    """Which end of its side line a house front `m` (fronts_of()) stands against: -1 the lower along (west or south), 1 the higher, 0 the
    middle. Its plot is the cell beyond the side (its footprint, ADR 0163); the plot's two flanks along the line are the sides of the rooms
    in the cells either side of it (`rooms_at` {(x, y) cell: room}). A flank is closed where a room stands there with no exit (`exits`, a
    set of (room, direction name)) into the plot: the game says no way passes, so the house's own wall should stand on it (the user,
    2026-12-02: "may be place houses better"). One closed flank: the house leans to it; both or neither: it stays in the middle (the plot's
    course closes what the model leaves, FEAT.271 plot). `plate`: the room's land plate (mouth_land.middle()). Pure."""
    if m.get("piece") not in HOUSES or m.get("course"):
        return 0
    from bake.planes import mouth_land as ml
    cx, cy = ml.middle(plate)
    pw, ph = (plate.get("part") or [ml.CELL, ml.CELL])[:2]
    nx, ny = NORMAL[m["side"]]
    half = (pw if nx else ph) / 2.0
    bx, by = cx + nx * (half + ml.CELL / 2.0) / ml.CELL, cy + ny * (half + ml.CELL / 2.0) / ml.CELL
    tx, ty = (0, 1) if nx else (1, 0)
    toward = {(1, 0): "west", (-1, 0): "east", (0, 1): "south", (0, -1): "north"}
    closed = []
    for sign in (-1, 1):
        room = rooms_at.get((int(round(bx + sign * tx)), int(round(by + sign * ty))))
        closed.append(room is not None and (room, toward[(sign * tx, sign * ty)]) not in exits)
    return 0 if closed[0] == closed[1] else (-1 if closed[0] else 1)


def slides_of(at0, run):
    """The spots along the side (units off its middle) a front is tried at, its doorway's own `at0` first, then nearest first both ways
    (SLIDE_STEP apart, the nearer side first at a tie: the lower), its door (the model's middle) DOOR_HALF within the side's half length
    `run`: the user's "the others slide along the side to the nearest free spot" (2026-11-28, ADR 0163). Pure."""
    reach = max(run - DOOR_HALF, abs(at0))
    out, k = [at0], 1
    while True:
        step = [at0 + sign * k * SLIDE_STEP for sign in (-1.0, 1.0)]
        step = [round(v, 4) for v in step if abs(v) <= reach + 1e-9]
        if not step:
            return tuple(out)
        out += step
        k += 1


def state_of(sites, key):
    """The state of the site whose entrance is the way `key` (sites.json), "" for none."""
    for rows in ((sites or {}).get("sites") or {}).values():
        for site in rows or ():
            for entrance in site.get("entrances") or ():
                if entrance.get("way") == key:
                    return str(site.get("state") or "")
    return ""


def people_of_front(people, m):
    """The people of front `m`'s building (its `into` room, else its own room): `people` {room id: people} (bake/inputs/folk.py ids_of()). Pure."""
    return str((people or {}).get(str(m.get("into") or ""), "") or (people or {}).get(str(m.get("room") or ""), ""))


def set_into_of(sites, key):
    """What the reading set the way `key`'s entrance into (sites.json entrance `set_into`), "" for none."""
    for rows in ((sites or {}).get("sites") or {}).values():
        for site in rows or ():
            for entrance in site.get("entrances") or ():
                if entrance.get("way") == key:
                    return str(entrance.get("set_into") or "")
    return ""


def rim_of(set_into, face=0.0):
    """(up, down): the most a front's footprint may stand over the land beside it, and that land over the footprint (E21 rule 1, an
    outcrop's: mouth_land.rim_most()); a front set into a cliff (CLIFF_SET) may be cut into a rock face's height, and a door in the rock
    into the face its row's `face` says the land already stood over the floor within the terrace's reach (face_of(): not a cliff of its
    own, MAPEDIT.1142). The bake's and --verify's: one rule. Pure."""
    from bake.planes import mouth_land as ml
    up, down = ml.rim_most("outcrop")
    if set_into not in CLIFF_SET:
        return up, down
    return up, max(ml.rim_most("rock_face")[1], float(face or 0.0) + ml.TOLERANCE if face else 0.0)


def face_of(hd, out, along, at, width, depth, floor):
    """How high the land stands over the door's floor `floor` within the terrace's reach of a door in the rock (`width` x `depth` round `at`
    on the side line, its pads and MARGIN), before it is cut: the face it is set into, which is the land's (rim_of()). Pure."""
    box = (out >= 0.0) & (out <= depth + BACK_PAD + MARGIN) & (np.abs(along - at) <= width / 2.0 + SIDE_PAD + MARGIN)
    return max(float(hd[box].max()) - floor, 0.0) if box.any() else 0.0


def pick_house(piece, culture, state, key="", storeys=0):
    """The installed ruined model of a house or a hut (HOUSE_LOOK's look, model_pool.pick()) by its culture and state, of the pieces that fit
    its place's `storeys` (model_pool.fitting(); 0: not known), "" for none."""
    culture = folk.people_word(culture)
    if piece not in HOUSES or culture not in HOUSE_LOOK:
        return ""
    return model_pool.pick(HOUSE_LOOK[culture].get(STATE_OF.get(state, state), ""), key, storeys=storeys)


def look_of(piece, culture, state, look=""):
    """The look a tower (TOWER_LOOK, by its site's culture and state) or a gate (GATE_LOOK, by its culture: a gate in a wall, never
    towers; FIX.522) is drawn as, where its way takes no look of its own (`look`, the portal's `entrance_model`: a skull gate, a ruin, a guard
    post keep theirs); "" for none (and for any other building). Pure."""
    culture = folk.people_word(culture)
    if piece == "gate":
        return "" if look else GATE_LOOK.get(culture, GATE_LOOK[""])
    if piece not in TOWERS:
        return ""
    row = TOWER_LOOK[""] if piece == "dark_tower" or not culture else \
        TOWER_LOOK.get(culture) or TOWER_LOOK.get(folk.size_as(culture)) or TOWER_LOOK["mannish"]
    return row.get(state, row.get("", ""))


def pick(piece, culture, state, look="", key="", storeys=0):
    """The installed model of a tower or a gate: model_pool.pick() of look_of() by the front's `key`, of the pieces that fit its
    place's `storeys` (model_pool.fitting(), the rule DoorLook.portal_of() picks a way in's piece by; 0: not known), "" for none."""
    return model_pool.pick(look_of(piece, culture, state, look), key, storeys=storeys)


def deck_texels(out, jj, ii):
    """Bool on the window: the points in a classes.bin texel (CLASS_K square, on the fine grid's own rows `jj` and columns `ii`) that holds
    a point of the room's own side of the line (`out` < 0): a bridge deck's water reaches its whole texel. Pure."""
    inner = out < 0.0
    tj, ti = jj // CLASS_K, ii // CLASS_K
    marked = set(zip(tj[inner].tolist(), ti[inner].tolist()))
    if not marked:
        return np.zeros(out.shape, bool)
    keys = tj.astype(np.int64) * 1000003 + ti.astype(np.int64)
    return np.isin(keys, np.array([a * 1000003 + b for a, b in marked], np.int64))


def rect(out, along, at, width, depth):
    """Bool: the footprint, `depth` past the side line and `width` across round `at` along it (units). Pure."""
    return (out >= 0.0) & (out <= depth) & (np.abs(along - at) <= width / 2.0)


def least_of(depth):
    """The least a front's model is shrunk to deep (FIX.785): LEAST, or its own depth where the model is already shallower (a hand's 3.85 x
    2.1 house at 18265 W was refused as "no footprint" for being under LEAST at full size), as a narrow model keeps its own width."""
    return min(LEAST, depth)


def seat(before, out, along, floor, held, width, depth, at=0.0, shares=SHRINK, pad=(0.0, 0.0), free=None):
    """The largest share of the model's (width, depth) (`shares`, SHRINK), `pad` (across, behind) of land at the floor added to it, whose
    model box touches nothing `held` (another room's core or walk, water, a mouth's land, another's door: the pads may lie on it, never moved)
    and whose land needs no more than FILL_MOST of fill: the padded (width, depth) or (None, why). Only the model shrinks, never its pad: a
    share of the padded box less the pad left a house 1 unit wide (117736 S, FIX.614). No share narrows the model under LEAST (one already
    narrower keeps its own size), nor leaves the padded box under LEAST deep. `free`: held land the model box may stand on all the same (the
    thresholds of the other doors into its house: lay()). Pure."""
    worst = None
    blocked = held if free is None else held & ~free
    for share in shares:
        if width * share < min(LEAST, width) or depth * share + pad[1] < LEAST and depth * share < least_of(depth) - 1e-9:
            break
        w, d = width * share + pad[0], depth * share + pad[1]
        box = rect(out, along, at, w, d)
        if not box.any():
            continue
        if (rect(out, along, at, width * share, depth * share) & blocked).any():
            worst = worst or "another's land under it (a walk, water or a stand area)"
            continue
        free = box & ~held
        need = float((floor - before[free]).max()) if free.any() else 0.0
        if need > FILL_MOST:
            worst = "the land beyond falls away %.1f under the floor" % need
            continue
        return (w, d), None
    return None, worst or "no footprint"


def window(plate, m, box):
    """The window (mouth_land.window_of()) front `m` is laid on; for a hand's box of a cell or more, grown to hold it at any spot along the side."""
    from bake.planes import mouth_land as ml
    foot = (0.0, 0.0)
    hand = m.get("hand") or {}
    if max(float(hand.get("width", 0.0)), float(hand.get("depth", 0.0))) >= ml.CELL:
        width, depth = size_of(m)
        half = (plate.get("part") or [ml.CELL, ml.CELL])[0 if m["side"] in "ns" else 1] / 2.0
        foot = (max(half, abs(float(hand.get("along", 0.0)))) + width / 2.0 + SIDE_PAD + MARGIN, depth + GAPS[-1] + MARGIN)
    return ml.window_of(plate, m["side"], box, WINDOW_IN, foot)


def lay(m, plate, h, win, box, held, key, wet=None, house_doors=None, core=None, houses=(), class_water=None, rise=0.0):
    """One front `m` on its window of the land `h` (float32): (new land or None, row, footprint mask or None). The footprint at the side's
    middle, on the line, sized by seat(); the terrace (mouth_land.terrace()) at the door's floor over it and MARGIN round it, no face
    behind; its fill capped at FILL_MOST over the land as it was outside the footprint (so its outline never stands a cliff of its own).
    A door off a bridge (the plate's kind "bridge"): the water the planes stage later lets in under the deck (bake/water/dock_wet.py) reaches the
    whole classes.bin texel (CLASS_K fine points square) of the deck's edge, and the game sees it (ModelFooting.wet_at(); it moves no
    stood front off water): the footprint keeps off every texel the bridge's own cell touches, the front standing GAPS past the line.
    Where the doorway's spot holds no seat the front slides along the side (slides_of(), ADR 0163); where none holds anywhere along it, the
    last resort stands it inside against the wall, clear of the room's walkable core `core` (bool on the window, rim_seat()). `wet`: the
    window's water (bool, or None): no seat takes a point of it under the model's box (it is `held`); a seat whose box the game would
    read hanging more than AIR_KEEP over the land laid is not taken either. Where no seat is left on dry, laid land anywhere along the side,
    the model is never dropped (ADR 0216): it is MOVED to its doorway at the least share (SHRINK) of its size, no land laid, the row's
    `moved` saying why (NO_SPOT); only a hand's `drop` stands no model. `house_doors`: the
    window's held land the model box may stand on all the same (bool, or None): the thresholds of the other doors into its house (lay_all()),
    never moved. `rise`: how far the plate's floor lies over the room's own (standing_plate()): inside the room the land climbs to it
    (door_sites.approach()). `houses`: house_faults.house_rects() and the boxes of the fronts laid before: no seat (at any spot, share or gap, inside too) puts
    the model's box over one (house_faults.clash(), the verify's `double`); the next spot is tried, else the front is unlaid."""
    from bake.planes import mouth_land as ml
    from bake.planes import house_faults
    j0, j1, i0, i1 = win
    jj, ii = np.mgrid[j0:j1, i0:i1]
    ex, ny = east_cells(box, ii), north_cells(box, jj)
    out, along, run = ml.frame(plate, m["side"], ex, ny)
    floor = ml.door_floor(plate)
    hd = h.astype(np.float64)
    width, depth = size_of(m)
    ground = approach(floor - rise, floor, out, (plate.get("part") or [ml.CELL, ml.CELL])[0 if m["side"] in "ew" else 1] / 2.0)
    if width < ml.CELL:
        width = min(width, max(run * 2.0, LEAST))

    def grounded(new, row, laid):
        """The result, the row's `no_ground` said where its model would stand on none (ground_of())."""
        said = ground_of(hd if new is None else new, wet, out, along, floor, row)
        if said:
            row["no_ground"] = said
        return (None if new is None else new.astype(np.float32)), row, laid
    row = {"key": m["key"], "room": m["room"], "side": m["side"], "piece": m["piece"], "along": 0.0}
    hand = m.get("hand") or {}
    if hand:
        row["hand"] = dict(hand)
    at0 = along_of(m, run, width)

    def over(trial):
        """What another house the front's box `trial` (a row's width, depth, along, gap or inside, back) lies over, or None (a rock door has no box)."""
        if not houses or not house_faults.drawn({"piece": m["piece"]}):
            return None
        return house_faults.clash(house_faults.box_cells(trial, m["side"], plate), str(m["room"]), houses)
    if "over_line" in hand:
        return from_water(m, row, hd, out, along, floor, held, width, depth, at0)
    sx, sy = NORMAL[m["side"]]
    tx, ty = (0, 1) if m["side"] in "ew" else (1, 0)
    cx, cy = ml.middle(plate)
    half = (plate.get("part") or [ml.CELL, ml.CELL])[0 if m["side"] in "ew" else 1] / 2.0
    face = 0.0
    if m.get("set_into") in CLIFF_SET:
        row["set_into"] = m["set_into"]
    seen = deck_texels(out, jj, ii) if plate.get("kind") == "bridge" else None
    why = None
    rock_door = m["piece"] == ROCK_DOOR
    if rock_door and not rock_at(hd, out, along, floor, at0, width):
        return None, None, None
    up_most, down_most = rim_of(m.get("set_into"), 0.0)
    gaps = (COURSE_GAP,) if m.get("course") else (COURSE_GAP,) + GAPS[3:] if m.get("gated") else GAPS[1:] if seen is not None else GAPS[:1]
    if m.get("course"):
        row["course"] = True
    spots = (at0,) if m.get("course") else slides_of(at0, run)
    tries = [(g, k, at) for g in gaps for at in spots for k in range(len(SHRINK))]
    for gap, k, at in tries:
        if rock_door:
            if not rock_at(hd, out, along, floor, at, width):
                why = why or "no rock to cut into at the floor along the side"
                continue
            face = round(face_of(hd, out, along, at, width, depth, floor), 2)
            up_most, down_most = rim_of(m.get("set_into"), face)
        size, said = seat(hd, out - gap, along, floor, held | (seen if seen is not None else False), width, depth,
                          at=at, shares=SHRINK[k:k + 1], pad=(2.0 * SIDE_PAD, BACK_PAD), free=house_doors)
        if size is None:
            why = why if why and said == "no footprint" else said
            continue
        w, d = size
        taken = over({"width": w - 2.0 * SIDE_PAD, "depth": d - BACK_PAD, "along": at, "gap": gap})
        if taken:
            why = "its box would stand over %s" % taken
            continue
        back = (cx + (sx * (half + gap + d) + tx * at) / ml.CELL, cy + (sy * (half + gap + d) + ty * at) / ml.CELL)
        new, psi = ml.terrace(hd, ex, ny, back, (-sx, -sy), ground, w + 2.0 * MARGIN, d + IN + gap, key, held, face_least=0.0)
        footprint = rect(out - gap, along, at, w, d)
        new = np.where(footprint | (new <= hd), new, np.minimum(new, hd + FILL_MOST))
        new = np.where(footprint & ~held, floor, new)
        moved = new - hd
        laid = (((psi > 0.0) & (np.abs(moved) > 1e-6)) | footprint) & ~held
        up, down = ml.rim_steps(new, laid)
        edge = np.zeros(laid.shape, bool)
        edge[[0, -1], :] = True
        edge[:, [0, -1]] = True
        if (laid & edge).any():
            up = max(up, float(np.abs(moved)[laid & edge].max()))
        if up > up_most or down > down_most:
            why = "would make a cliff of its own (%.1f up, %.1f down)" % (up, down)
            continue
        air = box_air(new, out - gap, along - at, floor, d - BACK_PAD, w - 2.0 * SIDE_PAD)
        if air > AIR_KEEP:
            why = "the land laid leaves the model %.1f in the air" % air
            continue
        if box_wet(class_water, out - gap, along - at, d - BACK_PAD, w - 2.0 * SIDE_PAD, (j0, i0)):
            why = why or WATER_UNDER
            continue
        row.update(width=round(w - 2.0 * SIDE_PAD, 2), depth=round(d - BACK_PAD, 2))
        if rock_door:
            row["face"] = face
        if at:
            row["along"] = round(at, 2)
        if abs(at - at0) > 1e-9:
            row["slid"] = round(at - at0, 2)
        if gap:
            row["gap"] = gap
        row.update(fill_most=round(float(max(moved.max(), 0.0)), 2) + 0.0, cut_most=round(float(max(-moved.min(), 0.0)), 2) + 0.0)
        return grounded(new, row, laid)
    outside = why or "no footprint"
    if not rock_door and not m.get("course"):
        got = rim_seat(hd, out, along, floor, held, width, depth, run, slides_of(at0, run), core, wet, over)
        if got[0] is not None:
            new, laid, w, d, at, back = got
            row.update(width=round(w, 2), depth=round(d, 2), inside=True, back=back, outside=outside)
            if at:
                row["along"] = round(at, 2)
            if abs(at - at0) > 1e-9:
                row["slid"] = round(at - at0, 2)
            moved = new - hd
            row.update(fill_most=round(float(max(moved.max(), 0.0)), 2) + 0.0, cut_most=round(float(max(-moved.min(), 0.0)), 2) + 0.0)
            return grounded(new, row, laid)
        outside = "%s; nor inside against the wall: %s" % (outside, got[1])
    if rock_door:
        outside = "no free spot at the room's floor along the side (%s); the land draws the way" % outside
        row["by_land"] = True
    if m.get("on_water") and wet is not None and wet.any():
        row.update(width=round(width, 2), depth=round(depth, 2), on_water=True, outside=outside)
        if at0:
            row["along"] = round(at0, 2)
        return None, row, None
    if not rock_door and not m.get("course"):
        w, d = width * SHRINK[-1], depth * SHRINK[-1]
        row.update(width=round(w, 2), depth=round(d, 2), moved="%s: %s" % (NO_SPOT, outside), outside=outside, unlaid=outside)
        if at0:
            row["along"] = round(at0, 2)
        back = before_face(hd, out, along, floor, w, d, at0, core, over)
        if back is not None:
            row.update(inside=True, back=back, moved="%s: %s; inside before the face beyond the line" % (NO_SPOT, outside))
        if ground_of(hd, wet, out, along, floor, row):
            row["on_water"] = True
        return None, row, None
    row.update(width=round(width, 2), depth=round(depth, 2), unlaid=outside)
    return None, row, None


def from_water(m, row, hd, out, along, floor, held, width, depth, at):
    from bake.planes import mouth_land as ml
    past = float(m["hand"]["over_line"])
    if not m.get("on_water") or not 0.0 < past < depth:
        why = "`over_line` %.2f is for a house standing from the water, less than its depth %.2f" % (past, depth)
        raise ValueError("building front %s: %s" % (m["key"], why))
    row.update(width=round(width, 2), depth=round(depth, 2), gap=-past, on_water=True)
    if at:
        row["along"] = round(at, 2)
    high = (out >= -past) & (out <= depth - past + POINT / 2.0) & (np.abs(along - at) <= width / 2.0) & (hd > floor) & ~held
    if not high.any():
        return None, row, None
    new = np.where(high, floor, hd)
    up, down = ml.rim_steps(new, high)
    up_most, down_most = ml.rim_most("outcrop")
    if up > up_most or down > down_most:
        row["outside"] = "the land under it is not cut: it would make a cliff of its own (%.1f up, %.1f down)" % (up, down)
        return None, row, None
    row["cut_most"] = round(float((hd - new).max()), 2)
    return new.astype(np.float32), row, high


def face_rise(hd, out, along, floor, width, depth):
    box = (out >= 0.0) & (out <= depth) & (np.abs(along) <= width / 2.0)
    _, high = box_heights(hd, out, along, depth, width, np.linspace(0.1, 0.9, 5))
    if box.any():
        high = max(high, float(hd[box].max()))
    return max(high - floor, 0.0)


def before_face(hd, out, along, floor, width, depth, at, core, over=None):
    """Where a MOVED front (no seat laid anywhere, lay()) stands where its doorway faces a face: None where the land beyond the line under its
    box rises no more than FACE_KEEP over the floor (it stands on the line, as moved), else the `back` (units short of the side line, its
    row `inside`) of the nearest spot inside its room, BACK_IN first in steps of POINT / 2, whose box the land rises least over -- the first
    at FACE_KEEP or under -- its box clear of the room's walkable core and of another house (`over`); None where no such spot is. Pure."""
    across = np.abs(along - at) <= width / 2.0
    if face_rise(hd, out, along - at, floor, width, depth) <= FACE_KEEP:
        return None
    reach = float(max(-out[core].max(), 0.0)) if core is not None and core.any() else -float(out.min())
    best, least = None, np.inf
    back = BACK_IN
    while back + depth + CORE_CLEAR <= reach + 1e-9:
        box = (out >= -depth - back) & (out <= -back) & across
        if not (core is not None and (box & core).any()) and not (over and over({"width": width, "depth": depth, "along": at, "inside": True, "back": back})):
            rise = face_rise(hd, -out - back, along - at, floor, width, depth)
            if rise < least:
                best, least = round(back, 2), rise
            if rise <= FACE_KEEP:
                break
        back += POINT / 2.0
    return best


def rock_at(hd, out, along, floor, at, width):
    """Whether rock stands over the floor on the side line at `at` across `width` (a door in the rock has something to be cut into). Pure."""
    line = (np.abs(out) <= POINT) & (np.abs(along - at) <= width / 2.0)
    return bool(line.any() and float(hd[line].max()) > floor + ROCK_LIP)


def rim_seat(hd, out, along, floor, held, width, depth, run, spots, core, wet=None, over=None):
    """The bake's last resort for a front no spot beyond its side line holds (ADR 0163: "Inside, against the wall"): (new land, laid mask,
    width, depth, along) of the model standing inside its room, its back BACK_IN short of the side line, its box between the line and the
    room's walkable core (`core`, bool on the window: heights.json `core`, house_faults' core) and clear of it, or (None, why). The largest
    share of (width, depth) first (SHRINK), the box shrunk evenly where it would reach the core, never under LEAST deep nor min(LEAST,
    width) wide; at each share the spots along the side (`spots`, slides_of()) nearest first; nothing `held` (another's core or walk, a
    door, a mouth's land, the room's floor point, water) under the box; the strip under it levelled to the door's floor (inside_strip()); a
    seat that leaves the model more than AIR_KEEP in the air is not taken, nor one whose box `over` (lay()) says lies over another house. Pure."""
    reach = float(max(-out[core].max(), 0.0)) if core is not None and core.any() else -float(out.min())
    if reach - BACK_IN - CORE_CLEAR < least_of(depth):
        return None, "the room's core lies %.1f from its side: no house %.1f deep fits between" % (reach, least_of(depth))
    why = None
    for back in BACKS:
        room_for = reach - back - CORE_CLEAR
        for share in SHRINK:
            w, d = width * share, depth * share
            if d > room_for:
                f = room_for / d
                w, d = w * f, d * f
            w = max(w, min(LEAST, width))
            if d < least_of(depth) - 1e-9:
                break
            for at in spots:
                if abs(at) + w / 2.0 > run + 1e-6:
                    continue
                box = (out >= -d - back) & (out <= -back) & (np.abs(along - at) <= w / 2.0)
                if core is not None and (box & core).any():
                    why = why or "the room's core under it"
                    continue
                taken = over({"width": w, "depth": d, "along": at, "inside": True, "back": back}) if over else None
                if taken:
                    why = why or "its box would stand over %s" % taken
                    continue
                new, laid, said = inside_strip(hd, out, along - at, floor, held, w, d, run - abs(at), wet, back)
                if said:
                    why = why or said
                    continue
                land = hd if new is None else new
                air = box_air(land, -out - back, along - at, floor, d, w)
                if air > AIR_KEEP:
                    why = why or "the land laid leaves the model %.1f in the air" % air
                    continue
                if new is None:
                    new, laid = hd.copy(), np.zeros(hd.shape, bool)
                return new, laid, w, d, at, back
    return None, why or "no footprint"


def inside_strip(hd, out, along, floor, held, width, depth, run=np.inf, wet=None, back=None):
    """(new land or None, laid mask or None, why): the strip of the room's own floor under a front standing inside its room (rim_seat()),
    `back` short of the side line (BACK_IN), `depth` deep, `width` across, set to the door's floor, and POINT more all round (a sample on the box's
    edge reads the points either side). Never past the line, nor past the room's own side (`run`, half its length). The caps of a seat beyond
    the line: fill at most FILL_MOST, the rim within mouth_land.rim_most("outcrop"). Anything `held` under the model's own box, or water,
    refuses it; in the POINT round it held land is left as it is. (None, None, "") where the floor is level there already. Pure."""
    back = BACK_IN if back is None else back
    from bake.planes import mouth_land as ml
    up_most, down_most = ml.rim_most("outcrop")
    strip = (out >= -depth - back - POINT) & (out <= min(0.0, POINT - back)) & (np.abs(along) <= min(width / 2.0 + POINT, run))
    if not strip.any() or float(out.min()) > -depth - back - POINT + 1e-6:
        return None, None, "the strip leaves the window"
    box = (out >= -depth - back) & (out <= -back) & (np.abs(along) <= width / 2.0)
    if wet is not None and (box & wet).any():
        return None, None, WATER_UNDER
    if (box & held).any():
        return None, None, "another's land under it (a walk, a door or a stand area)"
    strip &= ~held
    need = float((floor - hd[strip]).max()) if strip.any() else 0.0
    if need > FILL_MOST:
        return None, None, "the room's floor lies %.1f under the door's" % need
    new = np.where(strip, floor, hd)
    moved = new - hd
    laid = strip & (np.abs(moved) > 1e-6)
    if not laid.any():
        return None, None, ""
    up, down = ml.rim_steps(new, laid)
    edge = np.zeros(laid.shape, bool)
    edge[[0, -1], :] = True
    edge[:, [0, -1]] = True
    if (laid & edge).any():
        up = max(up, float(np.abs(moved)[laid & edge].max()))
    if up > up_most or down > down_most:
        return None, None, "it would make a cliff of its own (%.1f up, %.1f down)" % (up, down)
    return new, laid, None


def ground_of(land, wet, out, along, floor, row):
    """Why the model of the front `row` (lay()'s) would stand on no ground (FIX.659), "" where it stands on its land: its box (beyond the line
    from its `gap`, `depth` out, `width` across at its `along`) over a point of `wet` (Shelter 1152 off the lake at 1151 E, A Small Hut 973 at
    972 W: the water at the floor's height). The one rule of a building front with no ground: written into the row, the game stands no model
    there and rules_build_smoke holds every such row to it (BuildingFront.no_ground()). Pure."""
    width, depth, at = float(row["width"]), float(row["depth"]), float(row.get("along", 0.0))
    gap, back = float(row.get("gap", 0.0)), float(row.get("back", BACK_IN))
    box = ((out >= -depth - back) & (out <= -back) if row.get("inside") else (out - gap >= 0.0) & (out - gap <= depth)) & (np.abs(along - at) <= width / 2.0)
    if wet is not None and (box & wet).any():
        return WATER_UNDER
    return ""


def box_air(land, out, along, floor, depth, width):
    """How far under `floor` the lowest of the 5 x 5 samples of a front's box lies (units, 0 where none does): the box from the side line
    `depth` out (the one seat there is, ADR 0163), `width` across its middle, `land` read
    at each sample on the triangles of the fine points round it, the worse of the two ways a quad may be cut (the checkerboard's parity is the
    window's, not known here). The window's axes lie on the grid: `out` and `along` are linear in the points' rows and columns. Pure."""
    low, _ = box_heights(land, out, along, depth, width, np.linspace(0.0, 1.0, 5))
    return max(floor - low, 0.0)


def box_heights(land, out, along, depth, width, shares):
    a = np.array([[out[0, 0], out[0, 1] - out[0, 0], out[1, 0] - out[0, 0]], [along[0, 0], along[0, 1] - along[0, 0], along[1, 0] - along[0, 0]]], np.float64)
    ux = np.array([[a[0, 1], a[0, 2]], [a[1, 1], a[1, 2]]])
    inv = np.linalg.inv(ux)
    low, high = np.inf, -np.inf
    for o in shares * depth:
        for al in (shares - 0.5) * width:
            col, row = inv @ np.array([o - a[0, 0], al - a[1, 0]])
            i0, j0 = int(np.floor(col + 1e-9)), int(np.floor(row + 1e-9))
            if i0 < 0 or j0 < 0 or i0 + 1 >= land.shape[1] or j0 + 1 >= land.shape[0]:
                return -np.inf, np.inf
            x, y = col - i0, row - j0
            h00, h10, h01, h11 = land[j0, i0], land[j0, i0 + 1], land[j0 + 1, i0], land[j0 + 1, i0 + 1]
            even = h00 + x * (h10 - h00) + y * (h11 - h10) if x >= y else h00 + y * (h01 - h00) + x * (h11 - h01)
            odd = h00 + x * (h10 - h00) + y * (h01 - h00) if x + y <= 1.0 else h11 + (1.0 - x) * (h01 - h11) + (1.0 - y) * (h10 - h11)
            low = min(low, float(even), float(odd))
            high = max(high, float(even), float(odd))
    return low, high


def box_wet(water, out, along, depth, width, origin):
    """Whether any of the 5 x 5 samples of a front's box the game reads (ModelFooting.wet_points(): the box from the side line `depth` out,
    `width` across its middle) lies in a classes.bin texel the game reads as water: `water` the window's class_wet() points, `origin` the
    window's (row, column) on the fine grid. A sample at fine coordinate c lies in texel floor((c + 0.5) / CLASS_K) (WorldSurface.uv_of() on
    grid.east_cells()), so the box's edge reads the texel past its last point (17751 E's hut, FIX.968 item 4). Pure."""
    if water is None or not water.any():
        return False
    a = np.array([[out[0, 0], out[0, 1] - out[0, 0], out[1, 0] - out[0, 0]], [along[0, 0], along[0, 1] - along[0, 0], along[1, 0] - along[0, 0]]], np.float64)
    inv = np.linalg.inv(np.array([[a[0, 1], a[0, 2]], [a[1, 1], a[1, 2]]]))
    j0, i0 = origin
    rows, cols = water.shape
    for o in np.linspace(0.0, depth, 5):
        for al in np.linspace(-width / 2.0, width / 2.0, 5):
            col, row = inv @ np.array([o - a[0, 0], al - a[1, 0]])
            tc = int(np.floor((col + i0 + 0.5) / CLASS_K)) * CLASS_K - i0
            tr = int(np.floor((row + j0 + 0.5) / CLASS_K)) * CLASS_K - j0
            if water[max(tr, 0):min(max(tr + CLASS_K, 0), rows), max(tc, 0):min(max(tc + CLASS_K, 0), cols)].any():
                return True
    return False


def reads_class_water(row):
    """Whether the game reads classes.bin's water under the model of `row` (a laid seats row): the model it draws, at the row's width and depth,
    is no wider than CLASS_WET_LARGEST (ModelFooting.OFF_WATER_LARGEST). The one test of the rule, by the size laid, never the hand's asked size
    (lay_all(); bake1204: 1151 E's Shelter, its hand 12.48 drawn at 7.8). Pure."""
    return max(float(row.get("width", 0.0)), float(row.get("depth", 0.0))) <= CLASS_WET_LARGEST


def class_wet(classes, shape):
    """Bool on the fine grid (`shape`): the points in a classes.bin texel (CLASS_K square) the game reads as water (blue over CLASS_WATER; `classes`
    (rows, cols, 4) uint8, or None: none). ModelFooting.wet_points() reads this layer under a model, the water sheet's `wet` is another (a river
    course of the hand's, a lake's texel): 1151 E's Shelter stood on 25 of 25 water points the sheet did not have (FIX.708). Pure."""
    if classes is None:
        return np.zeros(shape, bool)
    texels = np.repeat(np.repeat(np.asarray(classes)[:, :, 2] > CLASS_WATER, CLASS_K, 0), CLASS_K, 1)
    out = np.zeros(shape, bool)
    j, i = min(shape[0], texels.shape[0]), min(shape[1], texels.shape[1])
    out[:j, :i] = texels[:j, :i]
    return out


def deck_plate(plate, decks, room):
    """`plate` with its floor at the game's floor of `room` where water.json `decks` says one (a dock's or a pier's planks stand over the water; the
    plate's plane is the water's: 118302 N's house hung 0.5 over the land levelled to the water, FIX.708), else `plate`. Pure."""
    deck = (decks or {}).get(str(room))
    if deck is None:
        return plate
    return plate_at(plate, float(deck))


def plate_at(plate, level):
    from bake.planes import mouth_land as ml
    return dict(plate, f=float(plate["f"]) + level - ml.door_floor(plate))


def standing_plate(m, plates, decks):
    from bake.planes import mouth_land as ml

    def seen(room):
        plate = plates.get(room)
        return deck_plate(plate, decks, room) if plate is not None and "c" in plate and "f" in plate else None

    def floor_of(room):
        plate = seen(room)
        return None if plate is None else ml.door_floor(plate)
    own = seen(str(m["room"]))
    level = level_of(m, floor_of)
    rise = level - ml.door_floor(own)
    return (plate_at(own, level), round(rise, 4)) if rise else (own, 0.0)


def aside(row):
    """`row` of a front the bake lays no land for: a hand's model (`model_file`) is moved to its side and says so (`moved`, AT_ITS_SIDE), never
    left unlaid with no word of where it went (ADR 0216: "We should never drop hand crafted models, unless hand-dropped"). Pure."""
    if row.get("model_file") and not row.get("moved"):
        row["moved"] = "%s: %s" % (row.get("unlaid", ""), AT_ITS_SIDE)
    return row


def lay_all(fronts, plates, fine, box, wet, cores, corridors, held, sites=None, front_doors=(), states=None, classes_wet=None, decks=None, houses=(),
            people=None, aloft=None):
    """Every front on the land `fine` (in place): rows. `held`: bool over the grid of land no front moves (the mouths' laid land, kept
    growing with each front laid); `wet`, `cores`, `corridors` as mouth_land.lay_all(). Each row: key, room, side, piece, along, width,
    depth, and `footprint` (fine-grid runs) where laid, else `unlaid` (why); a tower's `model` and `tall` where TOWER_LOOK gives one.
    `states`: {room id: (state, marks)} of the desolation record (bake/surface/desolation.py), a house's or hut's ruined model and its burned mark by it.
    `front_doors`: [((room, side), (j0, j1, i0, i1), mask[, space])], each front's own door's whole threshold and every door into a front's
    house (bake/edges/door_sites.py whole_masks(); `space` the door's): held for every other front but those into the same house, so no terrace moves land
    a neighbour's door stands on (verify's doors check, 116167 S beside 14379 N), and one house stands over both its doorways (ADR 0163).
    `classes_wet`: class_wet() of the world's classes.bin (None: none), the water the game reads under a model no wider than CLASS_WET_LARGEST;
    `decks`: water.json `decks`, the floor of a dock's or a pier's room (deck_plate()); `houses`: house_faults.house_rects() (the laid house pads, the miniatures' built plates);
    each front's laid box joins it, so no front is laid over another house or an earlier front (lay()).
    `aloft`: aloft_fronts.frames() of the rooms up a tree: their fronts stand by aloft_fronts.stand(), no land laid."""
    from bake.planes import aloft_fronts, house_faults, mouth_land as ml
    houses, aloft, rows, drawn_at = list(houses), aloft or {}, [], {}
    plates, names = {**plates, **aloft}, vocab.names(4)
    mains = main_models(fronts)
    boxes = ml.corridor_boxes(corridors)
    for m in one_house(fronts):
        space = house_key(m, mains)
        if space and space in drawn_at:
            w, d = size_of(m)
            rows.append(dict(m, along=0.0, width=w, depth=d, unlaid="one house: its model stands at " + drawn_at[space], **{"with": drawn_at[space]}))
            continue
        if m["piece"] == CITY:
            rows.append(dict(m, along=0.0, width=CITY_SIZE[0], depth=CITY_SIZE[1], culture=people_of_front(people, m), state=state_of(sites, m["key"]),
                             unlaid=CITY_LAND))
            continue
        said_drop = (m.get("hand") or {}).get("drop")
        if said_drop:
            w, d = size_of(m)
            rows.append(dict(m, along=0.0, width=w, depth=d, unlaid="dropped by hand: %s" % said_drop, dropped=str(said_drop),
                             no_ground="dropped by hand: %s" % said_drop))
            continue
        plate = plates.get(m["room"])
        if plate is None or "c" not in plate or "f" not in plate:
            w, d = size_of(m)
            rows.append(aside(dict(m, along=float((m.get("hand") or {}).get("along", 0.0)), width=w, depth=d, unlaid=ml.UNLAID["land"])))
            continue
        plate, rise = standing_plate(m, plates, decks)
        win = window(plate, m, box)
        j0, j1, i0, i1 = win
        if j0 < 0 or i0 < 0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            w, d = size_of(m)
            rows.append(aside(dict(m, along=float((m.get("hand") or {}).get("along", 0.0)), width=w, depth=d, unlaid="the window leaves the map")))
            continue
        wet_here = wet[j0:j1, i0:i1]
        texels = None if "over_line" in (m.get("hand") or {}) else classes_wet
        class_here = None
        if texels is not None and reads_class_water(dict(zip(("width", "depth"), size_of(m)))):
            class_here = texels[j0:j1, i0:i1]
            wet_here = wet_here | class_here
        keep = held[j0:j1, i0:i1] | wet_here | ml.corridor_lines(
            [r for r in ml.near_rows(corridors, boxes, win, box) if {str(r[0]), str(r[1])} != {str(m["room"]), ml.across_of({"key": m["key"], "room": m["room"]})}], win, box)
        for oid, (c0, c1, d0, d1) in cores:
            if str(oid) != str(m["room"]) and c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1:
                keep[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
        keep |= ml.floor_points(plate, box, win)
        own_core = np.zeros(keep.shape, bool)
        for oid, (c0, c1, d0, d1) in cores:
            if str(oid) == str(m["room"]) and c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1:
                own_core[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
        house_doors = np.zeros(keep.shape, bool)
        steps = {}
        for door, (d0, d1, c0, c1), mask, *into in front_doors:
            if door != (m["room"], m["side"]) and d1 > j0 and d0 < j1 and c1 > i0 and c0 < i1:
                y0, y1, x0, x1 = max(d0, j0), min(d1, j1), max(c0, i0), min(c1, i1)
                part = mask[y0 - d0:y1 - d0, x0 - c0:x1 - c0]
                if into and into[0] and into[0] == m.get("space") and m["piece"] in PIECES:
                    step = step_of(plate, plates.get(door[0]))
                    if step is not None:
                        at = np.zeros(keep.shape, bool)
                        at[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = part
                        steps["%s:%s" % (door[0], names[door[1]])] = (step, at)
                        continue
                    house_doors[y0 - j0:y1 - j0, x0 - i0:x1 - i0] |= part
                keep[y0 - j0:y1 - j0, x0 - i0:x1 - i0] |= part
        asked, land = dict(m, set_into=m.get("set_into") or set_into_of(sites, m["key"])), fine[j0:j1, i0:i1]
        if m["room"] in aloft:
            new, row, laid = aloft_fronts.stand(asked, plate, land, win, box, keep, wet_here, house_doors, held[j0:j1, i0:i1], houses, class_here)
        else:
            new, row, laid = lay(asked, plate, land, win, box, keep, m["key"], wet_here, house_doors, own_core, houses, class_here, rise)
        if row is not None and m["room"] not in aloft and texels is not None and max(size_of(m)) > CLASS_WET_LARGEST and reads_class_water(row):
            drawn_wet = texels[j0:j1, i0:i1]
            new, row, laid = lay(asked, plate, land, win, box, keep | drawn_wet, m["key"], wet_here | drawn_wet, house_doors, own_core, houses, drawn_wet, rise)
        if row is None:
            continue
        if rise:
            row["rise"] = rise
        stepped = {n: st for n, (st, at) in steps.items() if laid is not None and (at & laid).any()}
        if stepped:
            row["steps"] = dict(sorted(stepped.items()))
        if m.get("near_tall") and "tall" not in row:
            wide = float(size_of(m)[0]) or 1.0
            row["tall"] = round(float(m["near_tall"]) * min(1.0, float(row.get("width", wide)) / wide), 2)
        culture, state = people_of_front(people, m), state_of(sites, m["key"])
        model = "" if m.get("only") else pick(m["piece"], culture, state, m.get("look", ""), m["key"], m.get("storeys", 0))
        if model:
            row.update(model=model, tall=GATE_TALL if m["piece"] == "gate" else TOWER_TALL)
        said, marks = (states or {}).get(str(m["room"]), ("kept", ()))
        if m["piece"] in HOUSES and not m.get("look") and not m.get("only") and not (m.get("hand") or {}).get("model"):
            model = pick_house(m["piece"], culture, state or said, m["key"], m.get("storeys", 0))
            burned = model_pool.pick(BURNED_LOOK, m["key"], storeys=m.get("storeys", 0)) if model and "burned" in marks else ""
            if burned:
                row.update(model=burned, tall=BURNED_TALL)
            elif model:
                row.update(model=model, tall=HOUSE_TALL)
        row.update(culture=culture, state=state)
        if m.get("only"):
            row["only"] = True
        if new is not None:
            fine[j0:j1, i0:i1] = new
            held[j0:j1, i0:i1] |= ml.ring(laid)
            row["footprint"] = ml.runs_of(laid, j0, i0)
        if space and not row.get("no_ground"):
            drawn_at[space] = "%s:%s" % (m["room"], names[m["side"]])
        if (new is not None or m["room"] in aloft) and house_faults.drawn(row) and not row.get("no_ground"):
            houses.append((None, "%s:%s's box" % (m["room"], names[m["side"]]), house_faults.box_cells(row, m["side"], plate)))
        rows.append(row)
    return rows


def step_of(plate, other):
    """The step (units, up from the other room's floor into the house: negative a step down) a second door of one house takes when the house
    stands at the front room's floor, `plate` the front room's, `other` the other door's room's; None where its room has no plate or the two
    floors lie more than STEP_MOST apart (the house is then not levelled over that door: its threshold is held). Pure."""
    from bake.planes import mouth_land as ml
    if not other or "c" not in other or "f" not in other:
        return None
    step = ml.door_floor(plate) - ml.door_floor(other)
    return round(step, 2) if abs(step) <= STEP_MOST else None


def one_house(fronts):
    """`fronts` (fronts_of()) in the order lay_all() stands them: as they come, but the fronts of a space that has several (a building entered
    by two doorways: 107213 N and E) each where its space's first comes, its main way (the portal's `by` "front") first: the first that holds
    a model stands the one model, the others are its doors (the user, 2026-11-28, ADR 0163: "One house, both doors"). A front with a model of
    its own (house_of(): Jasper's stables at 11964 W beside the tavern's 11969 E) is a house of its own (ADR 0216); a plain door of a space
    whose main front holds a model is that house's door (FIX.870). Pure."""
    groups = {}
    mains = main_models(fronts)
    key = lambda m: house_key(m, mains)
    for m in fronts:
        if key(m):
            groups.setdefault(key(m), []).append(m)
    out, done = [], set()
    for m in fronts:
        group = groups.get(key(m)) if key(m) else None
        if not group or len(group) < 2:
            out.append(m)
            continue
        if key(m) in done:
            continue
        done.add(key(m))
        out += sorted(group, key=lambda f: (f.get("by") != "front", f["room"], f["side"]))
    return out


INTERNAL = frozenset(("key", "room", "side", "dir", "look", "into", "space", "by", "lean", "only", "size", "model_file", "footprint",
                      "unlaid", "by_land", "near_tall", "storeys", "ground_room"))


def written(row):
    """The record of front row `row` as the SEATS file holds it: every key but INTERNAL, `laid` (whether land was laid) and `why` (the
    reason it was not). Pure."""
    entry = {k: v for k, v in row.items() if k not in INTERNAL}
    entry["laid"] = "footprint" in row
    if "unlaid" in row:
        entry["why"] = row["unlaid"]
    return entry


def write(doc, rows):
    """The fronts into the SEATS document `doc` (in place): `buildings` by "room:side name" (written()), and each laid footprint into `laid`."""
    names = vocab.names(4)
    out = {}
    for r in rows:
        name = "%s:%s" % (r["room"], names[r["side"]])
        entry = written(r)
        out[name] = entry
        if r.get("footprint"):
            doc.setdefault("laid", {})[name] = " ".join("%d:%d-%d" % tuple(t) for t in r["footprint"])
    doc["buildings"] = dict(sorted(out.items()))
    doc["laid"] = dict(sorted((doc.get("laid") or {}).items()))
    return doc


def hand_ignored(row, hand):
    """Whether a front's row drops what its hand said (`hand`, fronts_of() HAND_KEYS): a size that is no share of the hand's (SHRINK: the land
    may only shrink it; a front up a tree, `rise` under 0: any size up to the hand's), or a place along the side off the hand's by more than the
    row says it slid (`slid`, slides_of()). The census counts these: 0 (MAPEDIT.623: 23 fronts with a hand's size or place, every one drawn at
    its kind's size). A door of one house (`with`) keeps nothing of its own. Pure."""
    if not hand or row.get("with"):
        return False
    if (row.get("inside") or float(row.get("rise", 0.0)) < 0.0) and "width" in hand and "depth" in hand:
        if float(row.get("width", 0.0)) > float(hand["width"]) + 0.02 or float(row.get("depth", 0.0)) > float(hand["depth"]) + 0.02:
            return True
    elif "width" in hand and "depth" in hand:
        width, depth, hw, hd = float(row.get("width", 0.0)), float(row.get("depth", 0.0)), float(hand["width"]), float(hand["depth"])
        sizes = [((hw + 2.0 * SIDE_PAD) * s - 2.0 * SIDE_PAD, (hd + BACK_PAD) * s - BACK_PAD) for s in SHRINK]
        if not any(abs(width - w) <= 0.02 and abs(depth - d) <= 0.02 for w, d in sizes):
            return True
    return abs(float(row.get("along", 0.0)) - float(row.get("slid", 0.0)) - float(hand.get("along", 0.0))) > 0.02


def census(rows):
    """{fronts, laid, unlaid, by_piece, hand, hand_ignored, no_ground, moved, leaned, shrunk, storeys_fallback}: the census line. `moved`:
    every front no seat held, stood at its doorway at its least share and named with the reason (ADR 0216). `leaned`: the houses stood against
    their plot's closed flank (lean_of()); `shrunk`: the laid houses the land made smaller than their hand's size (seat()'s SHRINK on a
    slope: the steep plots the 0.8 houses of FEAT.271's plot step do not fit, the user, 2026-12-02). `storeys_fallback`: the fronts whose look
    has no piece as low as their place, the lowest taken (model_pool.fitting(): counted, never silent, as DoorLook's `entrance_fallback`)."""
    by = {}
    for r in rows:
        by[r["piece"]] = by.get(r["piece"], 0) + 1
    return {"fronts": len(rows), "laid": sum(1 for r in rows if r.get("footprint")), "unlaid": sum(1 for r in rows if "unlaid" in r),
            "by_piece": dict(sorted(by.items())), "hand": sum(1 for r in rows if r.get("hand")),
            "hand_ignored": sum(1 for r in rows if hand_ignored(r, r.get("hand"))),
            "no_ground": sorted("%s:%s" % (r["room"], r["side"]) for r in rows if r.get("no_ground")),
            "moved": sorted("%s:%s (%s)" % (r["room"], r["side"], r["moved"]) for r in rows if r.get("moved")),
            "leaned": sum(1 for r in rows if r.get("lean")),
            "shrunk": sorted("%s:%s" % (r["room"], r["side"]) for r in rows if r.get("piece") in HOUSES and r.get("footprint")
                             and "width" in (r.get("hand") or {}) and float(r["width"]) < float(r["hand"]["width"]) - 0.01),
            "storeys_fallback": sorted("%s:%s %s" % (r["room"], r["side"], r["model"]) for r in rows
                                       if int(r.get("storeys") or 0) > 0 and r.get("model")
                                       and model_pool.piece_storeys(r["model"]) > int(r["storeys"]))}


def on_water_words(text):
    """Whether a house's words (its rooms' names and descriptions) name a house that stands over the water (WATER_HOUSE). Pure."""
    return bool(WATER_HOUSE.search(text or ""))


def mark_on_water(fronts, texts=None):
    """Marks `on_water` the house fronts whose house room's words (`texts` {room: name and description}, else the map's) say it stands over the
    water (on_water_words()): lay_all() stands such a front's model at its doorway over the water, no land laid (FIX.785 slice 2)."""
    houses = [f for f in fronts if f.get("piece") in HOUSES and f.get("into")]
    if not houses:
        return
    if texts is None:
        from bake.shared import mapxml
        wanted = {f["into"] for f in houses}
        texts = {m.id: "%s. %s" % (m.name or "", m.desc or "") for m in mapxml.rooms_of(mapxml.default_map()) if m.id in wanted}
    for f in houses:
        if on_water_words(texts.get(f["into"], "")):
            f["on_water"] = True


def apply(world, edges, mouths_rows, mouths, plates, fine, box, wet, cores, corridors, doors, heights, sites, people, say=print):
    """The land stage's pass (bake/planes/mouth_land.py apply(), after the cave mouths): every front on `fine` (in place), held off the mouths'
    laid land, the other portals' door thresholds (`doors`, bake/edges/door_sites.py) and every point the verify's open-water check reads (bake/side_plan/open_sides.py
    checked_mask(): no pad raises land over a room's water along its open side or over the sea's apron past the rooms' ground), written into the
    SEATS file. `people`: {MMapper id: people} of the people step's file (bake/inputs/folk.py ids_of()). Returns the rows."""
    if people is None:
        raise ValueError("building fronts: no people (the people step's file, the bake's --people)")
    from bake.planes import mouth_land as ml
    from bake.planes import entrance_fronts, small_seats
    culture = functools.partial(people_of_front, people)
    frames = world.parsed("edges.json.gz").get("frames") if world.exists("edges.json.gz") else {}
    storeys = entrance_fronts.levels(frames)
    fronts = fit_models(entrance_fronts.fit_fronts(fronts_of(edges), entrance_fronts.table(edges), size_of, plates=plates, culture_of=culture),
                        plates=plates, culture_of=culture)
    rooms_at = {(int(round(x)), int(round(y))): str(rid) for rid, plate in plates.items() if "c" in plate and plate.get("kind") != "bridge"
                for x, y in (ml.middle(plate),)}
    exits = {(str(e[f]), str(e.get("dir_" + f, "")).lower()) for e in edges for f in ("a", "b") if e.get("exit_" + f) and e.get(f)}
    for m in fronts:
        if m.get("space") in storeys:
            m["storeys"] = storeys[m["space"]]
        if m["room"] in plates and "c" in plates[m["room"]]:
            m["lean"] = lean_of(m, plates[m["room"]], rooms_at, exits)
    mark_on_water(fronts)
    mouth_keys = {(m["room"], m["side"]) for m in mouths}
    fronts += entrance_fronts.extra_fronts(edges, {(f["room"], f["side"]) for f in fronts} | mouth_keys
                                           | {(str(r.get("room")), str(r.get("side"))) for r in mouths_rows},
                                           storeys=storeys,
                                           plates=plates, culture_of=culture)
    grounds = {(str(d["room"]), ml.SIDES.get(d["side"], d["side"])): d["ground_room"] for d in doors or () if d.get("ground_room")}
    for m in fronts:
        if (m["room"], m["side"]) in grounds:
            m["ground_room"] = grounds[(m["room"], m["side"])]
    held = np.zeros(fine.shape, bool)
    for r in mouths_rows:
        for j, a, b in r.get("footprint") or ():
            held[j, a:b] = True
    held = ml.ring(held)
    from bake.side_plan import open_sides
    from bake.shared.grid import FINE
    sides = (world.load(world.load("world.json")["surface"]["document"]).get("features") or {}).get("open_water") or []
    held |= open_sides.checked_mask(fine.shape, box, plates, sides, FINE, vacated=heights.get("vacated") or ())
    front_doors = []
    if doors:
        from bake.edges import door_sites as doors_
        mouth_own = {(m["room"], m["side"]) for m in mouths}
        own = {(f["room"], f["side"]) for f in fronts}
        houses = {f["space"] for f in fronts if f.get("space") and f["piece"] in PIECES}
        for d, win, mask in doors_.whole_masks(fine.shape, box, [d for d in doors if (str(d["room"]), ml.SIDES.get(d["side"], d["side"])) not in mouth_own],
                                               heights["rooms"]):
            key = (str(d["room"]), ml.SIDES.get(d["side"], d["side"]))
            if key in own or d.get("space") in houses:
                front_doors.append((key, win, mask, str(d.get("space") or "")))
            else:
                held[win[0]:win[1], win[2]:win[3]] |= mask
    from bake.surface import desolation
    from bake.shared.world_io import read_raster
    from bake.planes import aloft_fronts, house_faults
    spec = world.load("world.json").get("classes")
    classes = read_raster(world, spec, depth=4) if spec and world.exists(spec["file"]) else None
    water = world.load("water.json") if world.exists("water.json") else {}
    surface = world.load(world.load("world.json")["surface"]["document"])
    built = house_faults.built_houses(world.parsed("edges.json.gz").get("models") or {}, plates)
    houses = house_faults.house_rects((surface.get("house_pads") or {}).get("list") or (), built)
    rows = lay_all(fronts, plates, fine, box, wet, cores, corridors, held, sites, front_doors, desolation.states(desolation.record()[0]),
                   class_wet(classes, fine.shape), water.get("decks") or {}, houses, people, aloft_fronts.frames(heights.get("fixed")))
    for r in rows:
        for j, a, b in r.get("footprint") or ():
            held[j, a:b] = True
    markers = small_seats.lay(edges, plates, fine, box, wet, cores, corridors, held)
    rows, unseated = entrance_fronts.split_unseated(rows)
    doc = write(world.load(ml.SEATS), rows)
    doc["markers"] = markers
    doc["laid"] = dict(sorted({**doc["laid"], **{k: r.pop("laid") for k, r in markers.items() if r.get("laid")}}.items()))
    doc["entrances"] = entrance_fronts.table(edges)
    doc["entrance_unseated"] = unseated
    world.dump(ml.SEATS, doc, end="\n", indent="\t", ensure_ascii=False)
    say("building fronts: %s" % json.dumps(census(rows), sort_keys=True))
    say("building fronts: %d look ways unseated (no row; the game's old stand path draws them): %s" % (len(unseated), json.dumps(unseated, sort_keys=True)))
    found = house_faults.faults(doc["buildings"], plates, dict(cores), box, house_faults.front_spaces(edges),
                                (surface.get("house_pads") or {}).get("list") or (), built)
    say("building fronts: house faults %s %s" % (json.dumps(house_faults.counts(found), sort_keys=True),
                                                 [n for k in house_faults.KINDS for n, _d in found[k]][:12]))
    return rows
