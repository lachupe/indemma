"""Fine CLOSED blockers, courses, enclosures and entrances (borders design §4-§6, slice P1.4, FEAT.67).

After the coarse pass (bake/coarse_plan/coarse_bodies.py) every closed edge with no `coarse` gets one composition here, and every OPENING and DRAWN edge
gets its enclosure and its one entrance. The output is the plan, data/world/sides.json: no mesh, no height, no piece (P1.5 places the pieces on
the final heights).

The pass, in the design's order, on the edge table (data/world/edges.json.gz, bake/steps/bake_edges.gd; `coarse` marks from coarse_bodies):
  1. choose   per closed edge a candidate table: the words first (the side's own sentences, then the description), the existing closure's kind
              (the stated reading), then the terrain pair, the drop across the side and the room for the kind (§4 "how a kind is chosen")
  2. course   closed edges are grouped into runs (a chain through corners, split at T-junctions as coarse_bodies does), walked in order; one main
              kind for the run (60-80% of its length), secondaries in stretches of 3-8 units, one wandering centreline (§5 table)
  3. fit      a kind whose closing element does not fit the room between the plates falls back to the next candidate, never to nothing
  4. enclose  an OPENING or DRAWN edge gets an enclosure kind (words, closure, the neighbouring courses, terrain) that runs the whole side to
              both corners, and joins the closed courses beside it; exactly one gap, the entrance
  5. enter    one entrance: plan point, width, type, profile, state (what hangs: closed, locked, secret, none), ornament, given from both faces
              (the same world point); and its look (FEAT.217): frame, leaf, material, opening, from the edge bake's door (side_frame.entrance_look())

Everything is a function of its inputs and the edge key; no room, count or id is named. Deterministic: crc32 of the key, never random.
A closed edge with no composition carries a reason code (REASONS); T5 of the design.

    python3 -m bake.side_pieces.side_compose --map MAP [--out sides.json]       the report (and the file) over data/world/edges.json.gz
"""
from __future__ import annotations

import gzip
import json
import math
import os
import re
import sys
import zlib
from collections import Counter, defaultdict

from bake.room_rules.room_facts import death_kind
from bake.inputs import side_words
from bake.shared import edge_way, hand_front, side_key, vocab
from bake.ways import way_records
from bake.land import landform_field, side_ground
from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_fallen, side_frame as fr, side_canopy as cn, side_city, side_marsh as sm, side_small as small, side_kits as sk, side_portals as portals
from bake.planes import front_rules as bf
from bake.shared import lexicon
from bake.side_plan.side_hand import FACE_KINDS, MOUND_KINDS, BANK_STEP, LANDFORM_DROP, HAND_KINDS, hand_sides, hand_of, hand_open, strip_unfounded, sea_cliffs
from bake.side_pieces import side_houses as sh, side_miniature
from bake.side_pieces.hold_proofs import OPEN_HELD
from bake.water import fall_cliff as fc
from bake.rooms import drawn_sides
from bake.room_rules.room_facts import words as word_lists
from bake.shared import words
from bake.side_pieces import battlements as bl
from bake.side_pieces.side_open import UNSTATED, plate_pair, plate_rooms, unstated

WATER_GROUND = vocab.terrain("water")

SIDES = pw.SIDES
SCHEMA = 2

DEPTH = (3.0, 6.0)
DEPTH_MOST_IN = 6.0
SECONDARY_SHARE = (0.2, 0.4)
STRETCH = (3.0, 8.0)
WANDER_SHARE = 0.35
WAVE = (8.0, 20.0)
SWELL = 40.0
ENTRANCE_RUN_LEAST = 3.0
JOIN_UNITS = 6.0
PLATE_TERRAINS = vocab.terrain("walled") + ("BUILDING",)
WATER = pw.WET_TERRAINS
SEED_NAMES = {"gate": 3.0, "gateway": 3.2}

REASONS = {
    "local_space": "a room of the edge is neither on the world's land nor a plate room of the map (a local space or miniature on open ground); its frame is P1.7's",
    "diagonal": "not a compass side (the land's sides are four)",
    "through_way": "a through-way (R2) is never CLOSED", "fall_air": "every face is a fall (bake/water/fall_cliff.py in_air()): air, no floor, nothing closes it",
}

CATALOGUE = {
    "cliff_face":     ("rock",  1.5, True,  "the face"),
    "earth_bank":     ("bank",  1.5, True,  "the hill's earthen face"),
    "crag":           ("rock",  4.0, True,  "the fin and its tors"),
    "scree":          ("rock",  2.0, True,  "the slope's depth of stones"),
    "boulder_field":  ("rock",  2.0, True,  "the clusters' depth and the hummocks"),
    "crevice":        ("rock",  4.0, True,  "the trench"),
    "ledge":          ("rock",  2.0, True,  "the shelf step"),
    "rockfall":       ("rock",  2.0, True,  "the rubble lobe"),
    "ridge":          ("bank",  5.0, True,  "the crest"),
    "steep_hillside": ("wood",  3.0, False, "the slope and the trees across it"),
    "bank":           ("bank",  2.0, True,  "the mound with its scrub"),
    "gully":          ("bank",  3.0, True,  "the V cut"),
    "ditch":          ("bank",  2.0, True,  "the dip"),
    "stream_bed":     ("water", 2.0, True,  "the wet bed"),
    "forest_edge":    ("wood",  3.0, True,  "the tree line and the undergrowth band"),
    "deadfall":       ("wood",  3.0, True,  "the crossed trunks and the root pits"),
    "bramble":        ("wood",  1.5, False, "the thorn core"),
    "lone_tree":      ("wood",  2.0, True,  "the giant tree with its scrub"),
    "reed_bed":       ("water", 2.0, True,  "the reeds' depth and the wet bed"),
    "marsh_pool":     ("water", 3.0, True,  "the pool"),
    "shore":          ("water", 1.5, True,  "the bank and the water"),
    "hedgerow":       ("hedge", 1.0, True,  "the hedge body"),
    "drystone_wall":  ("wall",  0.6, False, "the wall run"),
    "broken_wall":    ("wall",  0.6, False, "the broken wall run and its fallen stones (a ruined room's field wall, FEAT.318)"),
    "ruined_wall":    ("ruin",  1.0, True,  "the stubs and the rubble that closes their gaps"),
    "fence":          ("fence", 0.5, False, "the post-and-rail run"),
    "palisade":       ("fence", 0.8, False, "the row of upright logs (a hand line's: MAPEDIT.1399, Bree's west gate)"),
    "field_fence":    ("fence", 0.5, False, "the fence run (rail, hurdle, split-rail or stone-and-rail)"),
    "building_back":  ("front", 0.0, False, "the building's own back wall"),
    "snow":           ("bank",  2.0, True,  "the drift ridge"),
    "ice":            ("rock",  3.0, True,  "the crevasse and the blocks"),
    "dune":           ("bank",  3.0, True,  "the dune"),
    "canopy":         ("wood",  0.0, False, "the tree's leaves and limb at the platform (bake/side_pieces/side_canopy.py)"),
    "rapids":         ("water", 1.0, True,  "rocks across the river (a hand line's only, side_water.HAND_WET_KINDS)")}
LAND_FAMILIES, SLOPE = ("rock", "bank", "water"), "steep_hillside"
BUILT = ("hedgerow", "drystone_wall", "ruined_wall", "fence")
COURSES = BUILT + ("field_fence", "broken_wall")
JOIN_COURSES = COURSES + ("building_back",)
CORNER_CLOSERS = ("ridge", "steep_hillside")
FIELD_WALL = "drystone_wall"
FIELD_BUILT = ("drystone_wall", "ruined_wall")
FOREST_CONTACT = {"forest_edge": 6.0, "deadfall": 1.0}
HAND_BY, HAND_MOVED = "hand", "hand_moved"
HAND_UNLAID = "hand_unlaid"
NO_STEP = "no step yet"
UNFIT = "unfit"
FLAT_OF = {"cliff_face": "boulder_field", "earth_bank": "bramble", "ledge": "boulder_field"}
SECONDARY_ONLY = ("lone_tree",)
FAMILY_KIND = {"fence": "fence", "hedge": "hedgerow", "wall": "drystone_wall", "ruin": "ruined_wall", "rock": "cliff_face", "wood": "forest_edge",
               "front": "building_back", "water": "shore", "bank": "bank"}

# A "hollow" is ground where it is the thing named: in the plural, or with nothing after it for it to describe (the end of a clause, a function
# word or a direction, a verb of the ground, road/way/dale). Before a thing it describes it (a hollow tree, log, stem, sound, eye socket), and after "is"/"become"
# it says what something else is (the trunk is hollow). "a hollow, ebony log" is the comma's case.
HOLLOW_GROUND = (
    r"hollows|(?<!\bis )(?<!\bare )(?<!\bnow )(?<!\bbecome )(?<!\bquite )(?<!\bboth )(?<!\brotten and )hollow"
    r"(?=\s+(?:road|way|pathway|dales?|valley)\b|\s*(?:$|[.;:!?])"
    r"|(?<!\ba hollow)(?<!\bthe hollow),|,\s+(?:where|which|while|and|but|there|seemingly|tangling|a|it)\b"
    r"|\s+(?:of|in|on|to|at|for|from|by|with|within|between|amongst|among|under|underneath|beneath|near|behind|below|here|there|as|where|which"
    r"|that|while|and|or|but|a|is|are|was|has|have|itself|far|completely|make|contains|gives|seems?|lie|lies|lying|sits|offers|provides|suggests"
    r"|continues|stretches|covered|surrounded|hidden|close|affording|tangling|trickling|northwards|stands|opens|the|north|south|east|west)\b)")
NATURAL_GROUND = r"(?:rock(?:s|y)?|cliffs?(?:[- ]walls?)?|bluffs?|banks?|ledges?|limestone|sandstone|granite|shale|bedrock|earth|soil|dirt|ground|hills?|scarp)"
BUILT_THING = (r"(?:walls?|stonework|masonry|battlements?|buildings?|house|dwellings?|towers?|castles?|stairs?|stairway|staircase|steps|arch(?:es|way)?"
               r"|bridges?|ruins?|remains|remnants|columns?|pillars?|gates?|fences?|bricks?)")
CRUMBLING_GROUND = re.compile(r"\bcrumbl\w+(?=,?\s+(?:(?:dark|black|grey|gray|red-brown|brown|white|dry|steep|sheer|bare|exposed|solid|formerly|old|the|and)[\s,-]+){0,3}"
                              r"(?:%s|stone)\b(?![\s-]+%s\b))" % (NATURAL_GROUND, BUILT_THING))
GROUND_CRUMBLING = re.compile(r"\b(%s(?:\s+(?:edges?|faces?|sides?))?,?\s+(?:(?:is|are|was|were|has|have|been|seems?|appears?|looks?|mostly|partly|partially|to|be|also|now|which"
                              r"|broken|cracked|loose|dry|tan|and)\s+){0,4})crumbl\w+(?![\s,]+%s\b)" % (NATURAL_GROUND, BUILT_THING))
OWN_HOLLOW = re.compile(r"\b(?:cent(?:re|er)|middle|midst|heart)\s+of\s+(?:the|a|an|this)\s+(?:[\w-]+,?\s+){0,3}hollow\b")


def beside_only(text):
    return OWN_HOLLOW.sub(" ", text)


WORD_KINDS = [
    ("crevice", r"crevices?|chasms?|ravines?|fissures?|gorges?|canyons?|crevasses?"),
    ("cliff_face", r"cliffs?|precipices?|escarpments?|sheer"),
    ("rockfall", r"landslides?|rockfalls?|rock ?slides?|fallen rocks?|avalanche"),
    ("scree", r"scree|loose stones?|shingle"),
    ("ice", None),
    ("snow", r"snow\w*|snowdrifts?"),
    ("crag", r"crags?|tors?|outcrops?|pinnacles?"),
    ("boulder_field", r"boulders?"),
    ("ledge", r"ledges?"),
    ("deadfall", r"deadfall|fallen (?:trees?|trunks?|logs?)|windfall"),
    ("bramble", r"brambles?|thorns?|thorny|tangles?|tangled|thickets?|briars?"),
    ("reed_bed", r"reeds?|rushes"),
    ("marsh_pool", r"pools?|mire|bog|fen"),
    ("stream_bed", r"streams?|brooks?|rills?"),
    ("ditch", r"ditch(?:es)?|dykes?|dikes?"),
    ("hedgerow", r"hedges?|hedgerows?"),
    ("ruined_wall", r"ruins?|ruined|crumbl\w+(?!\s+wood\b)|tumbled|toppled"),
    ("fence", r"fences?|fenced|palisades?|stockades?|railings?"),
    ("drystone_wall", r"stone ?walls?|dry-?stone|low walls?"),
    ("dune", r"dunes?"),
    ("gully", r"gullys?|gullies|" + HOLLOW_GROUND),
]
WORD_RES = [(k, re.compile(r"\b(%s)\b" % rx) if rx else None) for k, rx in WORD_KINDS]
_WORD_ANY = re.compile("|".join(r"\b(?:%s)\b" % rx for _, rx in WORD_KINDS if rx))
_NONBUILT_RES = [(i, k, rx) for i, (k, rx) in enumerate(WORD_RES) if k not in BUILT]
_NONBUILT_ANY = re.compile("|".join(r"\b(?:%s)\b" % rx for k, rx in WORD_KINDS if rx and k not in BUILT))
_SENTENCE_END = (".", "!", "?")
_ICE = next(i for i, (k, _) in enumerate(WORD_KINDS) if k == "ice")
ORNAMENTS = [("keystone", r"keystones?"), ("sign", r"signs?|signboards?"), ("lantern", r"lanterns?|lamps?"), ("skulls", r"skulls?"),
             ("carving", r"carv\w+|carved")]
ORNAMENT_RES = [(k, re.compile(r"\b(%s)\b" % rx)) for k, rx in ORNAMENTS]

TERRAIN_KINDS = {
    "FIELD": {"drystone_wall": 4, "ruined_wall": 3, "field_fence": 1.5, "bramble": 0.7, "boulder_field": 0.15, "lone_tree": 1},
    "ROAD": {"field_fence": 2, "bramble": 1},
    "FOREST": {"forest_edge": 3, "deadfall": 2, "bramble": 2, "lone_tree": 1, "steep_hillside": 1},
    "BRUSH": {"bramble": 4, "forest_edge": 1, "deadfall": 1},
    "HILLS": {"ridge": 2, "ledge": 2, "boulder_field": 2, "crag": 2, "steep_hillside": 1, "lone_tree": 1},
    "MOUNTAINS": {"crag": 3, "boulder_field": 2, "scree": 2, "cliff_face": 2, "crevice": 1, "ledge": 1},
    "SHALLOW": {"reed_bed": 3, "shore": 2, "marsh_pool": 1},
    "WATER": {"shore": 4, "reed_bed": 1}, "RAPIDS": {"shore": 4}, "UNDERWATER": {"shore": 4},
    "CITY": {"building_back": 3}, "BUILDING": {"building_back": 4},
    "TUNNEL": {"cliff_face": 3}, "CAVERN": {"cliff_face": 2, "boulder_field": 1},
}
OTHER_TERRAIN = {"bramble": 2, "boulder_field": 2}
LANDFORM_KINDS = {"crown": {"ridge": 2, "steep_hillside": 1, "ledge": 1}, "flank": {"steep_hillside": 2, "ledge": 1},
                  "foot": {"steep_hillside": 2, "ledge": 1}, "hollow": {"steep_hillside": 2, "ledge": 1}}
FALLBACKS = ("bramble", "boulder_field", "field_fence")
GIVE_WAY = ("boulder_field", "bramble", "deadfall", "hedgerow", "field_fence", "fence", "scree", "crag", "drystone_wall", "broken_wall", "ruined_wall")
HILL_FALLBACKS = ("steep_hillside",) + FALLBACKS
LAND_BODIES = ("ridge", "escarpment")
NAMED_LEAST = 5.0
NAMED_GROWTH = ("bramble", "forest_edge", "deadfall", "ditch", "gully")
FOOT_KINDS = {"ridge": {"scree": 2.0, "rockfall": 1.0, "crag": 1.0}, "escarpment": {"rockfall": 2.0, "boulder_field": 1.0, "scree": 1.0}}
ROCK_WORDS = words.pattern(words.SHEER_ALT, r"rocks?|rocky|stones?|stony|crags?|boulders?|granite")
CLOSURE_HINT = {"hedge": "hedgerow", "fence": "fence", "rock": "crag", "stone": "drystone_wall"}
TOWN_EDGE_KINDS = {"hedge": ("hedge", "hedgerow"), "fence": ("hedge", "fence"), "low_wall": ("stone", "drystone_wall")}
TOWN_CLOSURE_KINDS = {"hedge": "hedgerow", "fence": "fence"}
ENTRANCES = {
    "door": ("doorway", "closed"), "gate": ("gate", "closed"), "gateway": ("gateway", "none"), "arch": ("archway", "none"),
    "portal": ("portal", "closed"), "hidden": ("secret", "secret"), "gap": ("gap", "none"), "cleft": ("cleft", "none"),
    "stile": ("stile", "none"), "ford": ("ford", "none"), "open": ("gap", "none"),
}
ENTRANCE_DEFAULT = ("gap", "none")


def is_land(kind):
    """Whether course kind `kind` is the shape of the land (a cliff, a bank, a shore), never something built or planted on it."""
    return kind == SLOPE or CATALOGUE[kind][0] in LAND_FAMILIES


class NoWindow(ValueError):
    """FIX.793 S3: a way the side plan opens has no window in the edge table's side rows (WaySides): the plan does not guess a width."""


def window_for(world, e, rid):
    """The window of way `e` on the face of room `rid` (bake/ways/way_records.py window_of() on the edge step's row: the table's key, `edge` for a
    one-face way); NoWindow where there is none."""
    key = e.get("edge") or e["key"]
    row = (world.get("way_sides") or {}).get(key)
    window = way_records.window_of(row, rid) if row else None
    if not window:
        raise NoWindow("FIX.793 S3: way %s has no window on the face of %s in the edge table's side rows (bake the edges again: WaySides)" % (key, rid))
    return window
FIELD_FAMILIES = ("hedge", "fence", "wood")
LOW_WALLS = ("wall", "ruin")
WALL_COURSE_FAMILIES = ("front", "wall")
GATE_FAMILIES = FIELD_FAMILIES + LOW_WALLS
GATE_HOMES = ("rock", "bank", "wood")
WAYS_THROUGH = ("gap", "gate", "doorway", "stile")
ARCH_TYPES = fr.ARCH_TYPES
ARCH_ENCLOSED = fr.ARCH_IN_COURSE
ARCH_NAMED_COURSE = ("hedge", "fence")
ARCH_FLANK = 2.5
GATE_SAID = re.compile(r"\b(?:gates?|wickets?)\b")
STILE_SAID = re.compile(r"\bstiles?\b")
HIGH_FENCE_SAID = re.compile(r"\b(?:high|tall)\s+(?:wooden|timber)\s+fence\b")
BARE_GATES = ("rock", "bank")
ARCH_SAID = re.compile(r"\b(?:arch\w*|gateways?)\b")
DOORWAY_SAID = re.compile(r"\b(?:door\w*|portals?)\b")
FREE_SAID = re.compile(r"\b(?:free-?\s?standing|stands? (?:alone|free|by itself|on its own)|alone|by itself|on its own)\b")
RUIN_SAID = re.compile(r"\b(?:ruin\w*|broken|crumbl\w*|collapsed|fallen|shattered|tumbled)\b")
WOOD_SAID = re.compile(r"\b(?:wooden|timber|wood|log|carved wood\w*)\s+(?:[a-z-]+\s+)?(?:arch|archway|gateway|gate)\b")
GROWN_SAID = re.compile(r"\b(?:arch\w*|gateway)\s+(?:formed|made|woven|grown)\s+(?:from|of|by|out of)\s+(?:[a-z-]+\s+){0,3}(?:trees?|branches|boughs|vines?|roots)\b")
ARCH_WALLS = (("ruined_wall", RUIN_SAID), ("palisade", WOOD_SAID), ("forest_edge", GROWN_SAID))
OPENING_TERRAIN_FAMILY = {"FIELD": "fence", "ROAD": "fence", "FOREST": "wood", "BRUSH": "hedge", "HILLS": "rock", "MOUNTAINS": "rock",
                          "CITY": "front", "BUILDING": "front", "INDOORS": "front", "TUNNEL": "rock", "CAVERN": "rock", "SHALLOW": "water", "WATER": "water",
                          "RAPIDS": "water", "UNDERWATER": "water"}
CLOSURE_FAMILY = {"hedge": "hedge", "stone": "wall", "rock": "rock", "fence": "fence"}


def seed_of(*parts):
    return zlib.crc32("|".join(str(p) for p in parts).encode("utf-8")) & 0xFFFFFFFF


def unit(*parts):
    """A deterministic number in [0, 1) of the parts."""
    return seed_of(*parts) / 4294967296.0


def pick(weights, *parts):
    """A weighted choice from {kind: weight}, by the seed of the parts; ties in a fixed order."""
    items = sorted((k, w) for k, w in weights.items() if w > 0)
    if not items:
        return None
    total = sum(w for _, w in items)
    t = unit(*parts) * total
    for k, w in items:
        t -= w
        if t < 0:
            return k
    return items[-1][0]


ENCLOSING = re.compile(r"\b(enclos\w*|surround\w*|encircl\w*|ringed|walled in|fenced in|hedged in|(?:within|amidst?)\s+(?:[a-z-]+,?\s+){0,3}?hedge(?:row)?s)\b")


BUILT_PLACE = re.compile(r"\b(?:in|inside|within|into)\s+(?:a|an|the|this)\s+(?:[a-z'-]+\s+){0,3}(?:court|courtyard|yard|farmyard|barnyard|stableyard|garden|"
                         r"orchard|paddock|enclosure|pen|fold|sheepfold|corral|compound)s?\b")
PLACE_KINDS = {"drystone_wall": 3.0, "hedgerow": 2.0, "fence": 2.0}


NATURAL_SURROUND = words.pattern(r"forests?|woods?|woodlands?|trees?|hills?|mountains?|peaks?|cliffs?|crags?|rocks?|ridges?|slopes?|heights?|"
                                 r"valleys?|vale|river|waters?|lakes?|sea", words.MARSH_ALT, r"reeds?|bushes|brush|thickets?|undergrowth|darkness|mists?|fog")
BUILT_SURROUND = re.compile(r"\b(walls?|walled|(?:stone)?fences?|fenced|hedges?|hedgerows?|hedged|palisades?|stockades?|ramparts?|railings?|dikes?|dykes?)\b")
OPEN_GROUND = words.pattern(r"fields?|plains?|grass\w*|meadows?|pastures?|lands?|landscape|countryside")
ROUND_ABOUT = ("surround", "encircl", "ringed")
LAND_ABOUT = "surrounding"


def built_enclosing(text):
    for sent in re.split(r"(?<=[.!?])\s+", text):
        hits = [hit.group(1) for hit in ENCLOSING.finditer(sent)]
        if not hits:
            continue
        if BUILT_SURROUND.search(sent):
            return True
        if NATURAL_SURROUND.search(sent):
            continue
        open_ground = OPEN_GROUND.search(sent)
        if any(not hit.startswith(LAND_ABOUT) and not (open_ground and hit.startswith(ROUND_ABOUT)) for hit in hits):
            return True
    return False


def built_said(text):
    return GROUND_CRUMBLING.sub(r"\1", CRUMBLING_GROUND.sub("", text))


def is_place(room):
    text = side_words.without_clauses(room.get("text"), words.ELSEWHERE)
    return bool(BUILT_PLACE.search(text) or (built_enclosing(text) and built_enclosing((room.get("text") or "").lower())))


def place_courses(rooms):
    """{room id: (kind, by)} for every room of a built place: neighbouring place rooms (a cell apart, one storey) are one place with one course,
    the built kind their words name of this place (by "words"; never words.ELSEWHERE), else one seeded pick for the place (by "place")."""
    at = {(r["x"], r["y"], r.get("z", 0)): rid for rid, r in rooms.items() if is_place(r) and not fc.fall_room(r)}
    out = {}
    for start in sorted(at.values()):
        if start in out:
            continue
        group, todo = [], [start]
        while todo:
            rid = todo.pop()
            if rid in group:
                continue
            group.append(rid)
            r = rooms[rid]
            todo.extend(at[c] for c in ((r["x"] + dx, r["y"] + dy, r.get("z", 0)) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))) if c in at)
        text = " ".join(side_words.without_clauses(rooms[r].get("text"), words.ELSEWHERE) for r in sorted(group))
        named = next((k for k, rx in WORD_RES if k in BUILT and rx.search(built_said(text))), "")
        course = (named, "words") if named else (pick(PLACE_KINDS, min(group), "place"), "place")
        out.update({rid: course for rid in group})
    return out


BENT = re.compile(r"\b(?:hedges?|hedgerows?|fences?|palisades?|walls?)\b(?:,?\s+[a-z-]+){0,2}?,?\s+(?:bends?|bending|turns?|turning|curves?|curving|corners?)\b"
                  r"[^.;]{0,40}?\bfrom\s+(?:the\s+)?(north|south|east|west)\b[^.;]{0,12}?\bto(?:wards?)?\s+(?:the\s+)?(north|south|east|west)\b")


def round_the_corner(text, side, without=None):
    """What the words say of a barrier that bends from one side to another, for the two sides it stands on: one that bends from west to south goes
    round the north-eastern corner ("curves around here from east to south, forming the northwestern corner", 109502)."""
    said = []
    for sentence in re.split(r"(?<=[.!?])\s+", " ".join((text or "").lower().split())):
        bend = BENT.search(sentence)
        if bend and side in opposite_corner(*bend.groups()) and not (without is not None and without.search(sentence)):
            said.append(sentence[:bend.end()] + ".")
    return " ".join(said)


def opposite_corner(start, end):
    return () if end in (start, opposite(start)) else (opposite(start), opposite(end))


def sentences_for(room, side, without=None, whole=ENCLOSING):
    """The room's words about `side`, lower case (cb.side_sentences(): of a sentence naming it, only the clauses that do), and the sentences that
    say what encloses the whole place ("A six feet high stone wall completes the enclosure", 110450's court): they name every side (a farm court
    is one walled place, not a side of each kind). `without` leaves out the clauses it matches, `whole` None the sentences about the whole place."""
    said = (side_words.side_sentences(room.get("text"), side, whole, without), round_the_corner(room.get("text"), side, without))
    return built_said(" ".join(s for s in said if s))


def opposite(side):
    return {"north": "south", "south": "north", "east": "west", "west": "east"}.get(side, "")


def faces_of(world, e):
    """[(room id, room, side)] of the edge's faces that stand in the world (or are plate rooms of the map), face a first. A one-faced
    closed side a drawn room touches (the edge table's `beside`, EdgeWay.beside: its own face across is another record's) has that
    room as its second face: the side is composed joined to it, never as "nothing across" (route A, 2026-11-29)."""
    out = []
    plates = world.get("plates") or {}
    for rk, dk in (("a", "dir_a"), ("b", "dir_b")):
        rid = drawn_sides.across(e) if rk == "b" else (e.get(rk) or "")
        room = world["rooms"].get(rid) or plates.get(rid)
        if rid and room:
            out.append((rid, room, (e.get(dk) or opposite(e.get("dir_a") or "")) if rk == "b" else e.get(dk)))
    return out


def ice_said(text, here=False):
    """Whether a sentence of `text` puts ice where it says: not denied, not seen from afar, not the past's; with `here`, on the room's own
    ground, rock or walls."""
    there, away, ground = (word_lists.rx("ice." + name) for name in ("THERE", "AWAY", "HERE"))
    for said in re.split(r"(?<=[.!?])\s+", " ".join(text.lower().split())):
        if away.search(said) or (here and not ground.search(said)):
            continue
        if any(not word_lists.denied(said, m.start(), m.end()) for m in there.finditer(said)):
            return True
    return False


def _whole_matches(cache, text):
    found = cache.get(text)
    if found is None:
        said = beside_only(text)
        found = {k: 2.0 - 0.01 * i for i, k, rx in _NONBUILT_RES if rx and rx.search(said)} if said and _NONBUILT_ANY.search(said) else {}
        if ice_said(text, here=True):
            found["ice"] = 2.0 - 0.01 * _ICE
        cache[text] = found
    return found


def enclosing_heard(world, e, rid):
    """The pattern of the sentences about the whole place that reach edge `e` from its face room `rid`: none from a room that only stands beside a
    water room's side. What encloses that room stands on its own sides, and the bank keeps its growth."""
    bank = rid == e.get("beside") and rid != e.get("b") and (world["rooms"].get(e.get("a")) or {}).get("terrain") in WATER
    return None if bank else ENCLOSING


def words_of(world, e):
    """({kind: weight} of the words, the sentences). Side sentences of either face count strong, the descriptions weak; built kinds only from
    the side sentences (D4), and never from a clause about something seen elsewhere (words.ELSEWHERE); ice from a description only where it is
    the room's own."""
    side_text, near, whole_parts = [], [], []
    sent_cache = world.setdefault("_side_sents", {})
    for rid, room, side in faces_of(world, e):
        text = room.get("text") or ""
        whole = enclosing_heard(world, e, rid)
        skey = (text, side, whole is None)
        sent = sent_cache.get(skey)
        if sent is None:
            sent = (sentences_for(room, side, None, whole), sentences_for(room, side, words.ELSEWHERE, whole))
            sent_cache[skey] = sent
        side_text.append(sent[0])
        near.append(sent[1])
        whole_parts.append(text.lower())
    side_text.append((e.get("portal") or {}).get("told") or "")
    near.append((e.get("portal") or {}).get("told") or "")
    side_text, near = beside_only(" ".join(side_text).strip()), " ".join(near)
    found = {}
    if side_text and _WORD_ANY.search(side_text):
        for i, (kind, rx) in enumerate(WORD_RES):
            if rx and rx.search(near if kind in BUILT else side_text):
                found[kind] = 8.0 - 0.1 * i
    said = world.setdefault("_side_ice", {})
    if side_text not in said:
        said[side_text] = ice_said(side_text)
    if said[side_text]:
        found["ice"] = 8.0 - 0.1 * _ICE
    apart = all(not p.strip() or p.rstrip().endswith(_SENTENCE_END) for p in whole_parts[:-1])
    cache = world.setdefault("_whole_words", {})
    for part in whole_parts if apart else [" ".join(whole_parts)]:
        for kind, weight in _whole_matches(cache, part).items():
            found.setdefault(kind, weight)
    return found, side_text


def terrain_pair(world, e):
    return [land_terrain(world, rid, room) for rid, room, _ in faces_of(world, e)]


NAMED_TERRAIN = (("FOREST", re.compile(r"\b(?:forest|woods?|wood|grove|trees?|branch(?:es)?|thicket|copse)\b", re.I)),
                 ("MOUNTAINS", re.compile(r"\b(?:mountains?|peaks?|crags?|cliffs?)\b", re.I)),
                 ("HILLS", re.compile(r"\b(?:hills?|slopes?|ridges?|rocks?|rocky)\b", re.I)),
                 ("BRUSH", re.compile(r"\b(?:brush|bushes|brambles?|undergrowth|marsh|swamp|bog)\b", re.I)),
                 ("FIELD", re.compile(r"\b(?:fields?|meadows?|plains?|prairie|grass\w*|clearing)\b", re.I)))


def land_terrain(world, rid, room):
    """Room `room`'s terrain for its sides' courses: the map's, but an INDOORS room of the open world (`open_world`) with no model over it
    (`over`, side_kits.model_inside()) takes the terrain its name says (NAMED_TERRAIN), else stays INDOORS."""
    terrain = room.get("terrain", "")
    if terrain != "INDOORS" or not world.get("open_world") or rid in (world.get("over") or {}):
        return terrain
    name = room.get("name") or ""
    return next((t for t, rx in NAMED_TERRAIN if rx.search(name)), terrain)


PLATE_COURSES = {"fence": "fence", "hedge": "hedgerow"}


def plate_course(world, e):
    """The course kind ("fence", "hedgerow") of plate edge `e` between town plates (every face a CITY or BUILDING room) where a face's closure is a
    fence or a hedge and none is stone (FIX.440: a Dunlending village's yards are fenced, MapPresentation.local_boundary()): that course is laid,
    open to the sky as a town's edge (no plate). A stone closure stays the kit's front (enclosure_family()); None for any other edge."""
    terr = terrain_pair(world, e)
    kinds = [(e.get(c) or {}).get("kind") for c in ("closure_a", "closure_b")]
    if not terr or not all(t in ("CITY", "BUILDING") for t in terr) or "stone" in kinds or not plate_rooms(world, e):
        return None
    return next((PLATE_COURSES[k] for k in kinds if k in PLATE_COURSES), None)


def drop_across(world, e):
    fl = [room.get("floor") for _, room, _ in faces_of(world, e)]
    if len(fl) < 2 or None in fl:
        return 0.0
    return abs(float(fl[0]) - float(fl[1]))


def room_for(world, e):
    """The depth available for the kind in units: the gap between two plates, else the most a band may be."""
    fs = faces_of(world, e)
    if len(fs) == 2:
        return max(0.0, CELL - pw.plate_half(fs[0][1]) - pw.plate_half(fs[1][1]))
    return DEPTH[1]


def band_depth(world, e, avail=None):
    """A fine course's band across the side (§5): {total, a, b, beyond} in units, `a` into face a, `b` into face b, `beyond` on the roomless land
    past a one-faced side. `avail` (room_for()) caps a two-faced band; a coarse body's side laid with its own fine course takes this band too (S4b B9)."""
    two = len(faces_of(world, e)) == 2
    total = DEPTH[0] + unit(e["key"], "depth") * (DEPTH[1] - DEPTH[0])
    if two:
        total = min(total, room_for(world, e) if avail is None else avail)
        into_a = min(DEPTH_MOST_IN, total * (0.35 + 0.3 * unit(e["key"], "share")))
        into_b = min(DEPTH_MOST_IN, total - into_a)
    else:
        into_a, into_b = min(DEPTH_MOST_IN, total * 0.5), 0.0
    return {"total": round(total, 2), "a": round(into_a, 2), "b": round(into_b, 2), "beyond": round(total - into_a - into_b, 2)}


def closure_hints(e):
    kinds = []
    for k in ("closure_a", "closure_b"):
        c = e.get(k) or {}
        if c.get("kind") in CLOSURE_HINT:
            kinds.append((c["kind"], bool(c.get("named"))))
    return kinds


def town_courses(world, edges):
    """{edge key: kind} of the closed sides on a town's outer edge (side_city.outer_faces()) the bake lays as the town's course (FEAT.67 S4c C5, the
    user 2026-11-09: "in general all sides are decided and drawn in bake"): where the CITY
    room's area states its edge (world["town_edge"], regions.json) a hedge, a fence or a low garden wall, that where the edge bake's closure is the
    one the statement restyles (TOWN_EDGE_KINDS, as MapPresentation.side_style(): Bree's hedge, the Shire's fences on a hedge, Rivendell's and
    Valinor's low walls on stone; a stone wall a hand or the words keep stays the kit's; an elven place's
    low wall is its own make's run, low_town_walls()), else, in an area that states none, the hedge or fence
    the edge bake closes the side with (TOWN_CLOSURE_KINDS); only a room under the
    open sky (a roofed room's side is its kit wall, side_kits, as the room drew it). A stated town wall is the town's ring (bake/side_pieces/city_ring.py);
    any other outer side is composed as anywhere, a balcony's balustrade too (side_kits.railed(): its words name the rail, the town's edge gives way)."""
    if not world.get("town_edge"):
        return {}
    rooms = side_city.city_rooms(world)
    area_of, stated = world["town_edge"]
    out = {}
    outer, roofed = side_city.outer_faces(world, edges), side_city.roofed_rooms(edges)
    for e in edges:
        if e["key"] not in outer or e.get("kind") not in ("closed", "void") or sk.railed(e.get("kit_a")) or sk.railed(e.get("kit_b")):
            continue
        for room, closure in ((e.get("a"), e.get("closure_a")), (e.get("b"), e.get("closure_b"))):
            if room not in rooms or room in roofed:
                continue
            said, closing = TOWN_EDGE_KINDS.get(stated.get(area_of.get(room), ""), ("", "")), (closure or {}).get("kind")
            kind = said[1] if said[0] == closing else TOWN_CLOSURE_KINDS.get(closing) if area_of.get(room) not in stated else None
            if kind:
                out[e["key"]] = kind
                break
    return out


def low_town_walls(world, edges):
    """`edges` with each stone side on a town's stated low edge in a place of elven people (a kit face's or a rest's `culture`) given the low wall of their own
    make, as its faces' `crest` and `low` (side_kits.CRESTS): the closed side is that run (side_kits.parapet()), no course and no ring stands on
    it (side_kits.railed()). These are the sides the town's course would close (town_courses()) and those of a room under a roof that would get
    the low field wall (side_kits.decide() "field"). Any other people's low wall stays the course."""
    if not world.get("town_edge"):
        return edges
    town = town_courses(world, edges)
    course, high = TOWN_EDGE_KINDS["low_wall"][1], sk.CRESTS[sk.ELVEN_LOW][1]
    area_of, stated = world["town_edge"]
    outer, out = side_city.outer_faces(world, edges), []
    for e in edges:
        given = [k for k in ("kit_a", "kit_b") if e.get(k)]
        bare = ["kit_" + s for s in "ab" if e.get("culture_" + s) == "elven" and not e.get("kit_" + s)]
        if (bare or any(e[k].get("culture") == "elven" for k in given)) and (town.get(e["key"]) == course or (e["key"] not in town and e["key"] in outer
                and e.get("kind") in ("closed", "void") and any(stated.get(area_of.get(e.get(s))) == "low_wall" for s in "ab")
                and not any(sk.railed(e[k]) for k in given) and not sh.town_side(world, e) and sk.decide(world, e) == "field")):
            e = dict(e, **{k: dict(e.get(k) or {"cause": "stone", "family": "worked", "culture": "elven"}, crest=sk.ELVEN_LOW, low=high) for k in given + bare})
        out.append(e)
    return out


def own_low_walls(world, edges, sides):
    """`edges` with each kitless side the composition closed with its town's stated low wall (`sides`) given low_town_walls()'s crest."""
    area_of, stated = world.get("town_edge") or ({}, {})
    course, high = TOWN_EDGE_KINDS["low_wall"][1], sk.CRESTS[sk.ELVEN_LOW][1]
    own, out = {"cause": "stone", "family": "worked", "culture": "elven", "crest": sk.ELVEN_LOW, "low": high}, []
    for e in edges:
        side = sides.get(e["key"]) or {}
        if side.get("blocker") == course and side.get("by") == "town_edge" and not (e.get("kit_a") or e.get("kit_b")) \
                and any(stated.get(area_of.get(e.get(s))) == "low_wall" for s in "ab") \
                and all(e.get("culture_" + s) in (None, "", "elven") for s in "ab"):
            e = dict(e, **{"kit_" + s: dict(own) for s in "ab" if e.get(s)})
        out.append(e)
    return out


def forest_contact(world, e, touch=()):
    """Whether a field's closed side meets a forest across it: the other face is FOREST, or a corner of the side is a corner of a coarse forest body
    (`touch`: {(corner, z)} of the edges under one)."""
    terr = terrain_pair(world, e)
    if "FIELD" not in terr:
        return False
    if "FOREST" in terr:
        return True
    fs = faces_of(world, e)
    if not touch or not fs:
        return False
    _, room, side = fs[0]
    z = room.get("z", 0)
    return any((c, z) in touch for c in pw.corners_of(room, side))


def landform_pair(world, e):
    """The landforms of the edge's faces (world["landforms"], room id -> crown / flank / foot / hollow), those it knows."""
    forms = world.get("landforms") or {}
    return [forms[rid] for rid, _, _ in faces_of(world, e) if forms.get(rid) in LANDFORM_KINDS]


def hill_edge(world, e):
    """Whether a closed edge stands in hill land: a face room of a hill object (world["hill"], bake/land/landform_field.py) or named for hills
    (the lexicon's hill forms)."""
    hill = world.get("hill") or ()
    return any(rid in hill or lexicon.hill_name().search(world["rooms"][rid].get("name") or "") for rid, _, _ in faces_of(world, e))


def candidates(world, e, touch=(), drop=None):
    """{kind: weight} for a closed edge, the design's order: words, the stated closure, then terrain pair (or the rooms' landforms), drop.
    `drop`: the drop across the side, when the final land says it (on_flat(): none), else the floors'. Returns (weights, why)."""
    drop = drop_across(world, e) if drop is None else drop
    if hand := hand_of(world.get("hand_sides"), faces_of(world, e)):
        if hand[0] not in FACE_KINDS or drop >= BANK_STEP or words_of(world, e)[0].get(hand[0], 0.0) > 0.0 or len(faces_of(world, e)) == 1:
            return defaultdict(float, {hand[0]: 20.0}), {hand[0]: "hand"}
        stand = stand_ins(hand[0])[0]
        return defaultdict(float, {stand: 20.0}), {stand: HAND_MOVED}
    words, _ = words_of(world, e)
    terr = terrain_pair(world, e)
    forms = landform_pair(world, e) if drop >= LANDFORM_DROP else []
    hilly = hill_edge(world, e) and not any(t in WATER for t in terr)
    sloped = hilly and drop >= LANDFORM_DROP
    if sloped and not forms:
        forms = ["flank"]
    w = defaultdict(float)
    why = {}
    for kind, weight in words.items():
        w[kind] += weight
        why[kind] = "words"
    if pw.both_say_hedge(world["rooms"], e.get("a"), e.get("b"), e.get("dir_a"),
                         tuple((e.get(c) or {}).get("kind", "") for c in ("closure_a", "closure_b"))):
        w["hedgerow"] += 12.0
        why["hedgerow"] = "words"
    for cl, named in closure_hints(e):
        if not named:
            continue
        kind = CLOSURE_HINT[cl]
        w[kind] += 5.0
        why.setdefault(kind, "closure")
    if any(t in WATER for t in terr):
        for kind, weight in (("shore", 4.0), ("reed_bed", 1.0)):
            w[kind] += weight
            why.setdefault(kind, "terrain")
    elif forms:
        for form in forms * (2 // len(forms)):
            for kind, weight in LANDFORM_KINDS[form].items():
                w[kind] += weight * 0.5
                why.setdefault(kind, "landform")
        if drop >= pw.DROP_CLOSES:
            face = "earth_bank" if hilly and "MOUNTAINS" not in terr and not ROCK_WORDS.search(" ".join(
                (world["rooms"][r].get("name") or "") + " " + (world["rooms"][r].get("text") or "") for r, _, _ in faces_of(world, e)).lower()) else "cliff_face"
            w[face] += 8.0
            why.setdefault(face, "drop")
        elif drop >= BANK_STEP:
            for kind, weight in (("steep_hillside", 3.0), ("bank", 2.0)):
                w[kind] += weight
                why.setdefault(kind, "drop")
    else:
        tables = [TERRAIN_KINDS.get(t, OTHER_TERRAIN) for t in terr] or [OTHER_TERRAIN]
        if len(tables) == 1:
            tables = tables * 2
        for table in tables:
            for kind, weight in table.items():
                w[kind] += weight * 0.5
                why.setdefault(kind, "terrain")
        if drop >= pw.DROP_CLOSES:
            w["cliff_face"] += 8.0
            why.setdefault("cliff_face", "drop")
        elif drop >= BANK_STEP:
            for kind, weight in (("ledge", 3.0), ("bank", 2.0), ("steep_hillside", 1.0)):
                w[kind] += weight
                why.setdefault(kind, "drop")
    if forest_contact(world, e, touch):
        for kind, weight in FOREST_CONTACT.items():
            w[kind] += weight
            why[kind] = "contact" if kind == "forest_edge" else why.get(kind, "terrain")
    for kind in list(w):
        if kind in BUILT and kind not in FIELD_BUILT and why.get(kind) == "terrain":
            del w[kind]
    strip_unfounded(w, why, drop)
    if hilly or landform_pair(world, e):
        for kind in [k for k in w if k in GIVE_WAY and why.get(k) not in ("words", "closure", "contact")]:
            if not (kind == "bramble" and "BRUSH" in terr):
                del w[kind]
    plate = plate_pair(world, e)
    if plate:
        w = defaultdict(float, {k: v for k, v in w.items() if k in ("building_back", "cliff_face", "boulder_field", "crag", "ruined_wall") or why.get(k) == "words"})
    return sm.adjust(world, faces_of(world, e), w, why, ROCK_WORDS), why


def closed_already(terrains, why, weights, named, drop):
    stated = named | {k for k, v in why.items() if v == "closure" and weights.get(k, 0) >= 5}
    land = any(CATALOGUE[k][0] in LAND_FAMILIES for k in stated)
    return bool(land or named & set(BUILT)) or drop >= pw.DROP_CLOSES or any(t in WATER for t in terrains)


def fits(kind, avail, drop, plate):
    if plate:
        return True
    least = CATALOGUE[kind][1]
    if kind in ("cliff_face", "earth_bank") and drop >= pw.DROP_CLOSES:
        return True
    return avail >= least


def stand_ins(kind):
    """The kinds that may stand for a hand line's `kind` (Fable's call C, 2026-12-03: "a stand-in is always the same family: rock for a cliff,
    earth for a bank"): `kind` itself unless it is a face kind (FACE_KINDS: its step is the land's), then its family's other kinds (CATALOGUE),
    the lowest first (the band's depth, then the catalogue's order); no tree canopy, building back or wet hand kind."""
    fam = CATALOGUE[kind][0]
    order = list(CATALOGUE)
    others = sorted((k for k, row in CATALOGUE.items() if row[0] == fam and k != kind and k not in FACE_KINDS + SECONDARY_ONLY + STAND_IN_NEVER),
                    key=lambda k: (CATALOGUE[k][1], order.index(k)))
    return ([] if kind in FACE_KINDS else [kind]) + others


STAND_IN_NEVER = ("canopy", "building_back", "rapids", "ice", "snow", "dune")


def choose_fit(weights, avail, drop, plate, *seed, fallbacks=FALLBACKS):
    """The kind by weight among those that fit; when none fits, the first of `fallbacks` that does (never nothing). Returns (kind, fell back)."""
    ok = {k: v for k, v in weights.items() if k in CATALOGUE and fits(k, avail, drop, plate)}
    kind = pick(ok, *seed)
    if kind:
        return kind, False
    for k in fallbacks:
        if fits(k, avail, drop, plate):
            return k, True
    return fallbacks[-1], True


def on_flat(world, e, rec, touch=()):
    """S4 B1: the record `rec` of closed edge `e` re-composed on the final land where it shows no face (closed_sides opened the side after the
    composition: the ground runs on across it, but no exit does). A kind whose closing element is the land's step (FACE_KINDS) cannot close it
    there: the main kind is chosen again with no drop and no face kind (the words, the closure, the terrain, the landforms, as compose());
    a face kind's secondary stretch goes (the main kind runs on), a ridge or cliff body's `fine` kind and an opening's enclosure kind take a kind
    with no face. The rest of the record (run, depth, entrance) stays."""
    rec = dict(rec)
    weights, why = candidates(world, e, touch, drop=0.0)
    flat = {k: v for k, v in weights.items() if k not in FACE_KINDS + SECONDARY_ONLY}
    avail = room_for(world, e)
    terr = terrain_pair(world, e)
    plate = plate_pair(world, e)
    hills = sm.fallbacks(world, faces_of(world, e), hill_edge(world, e), HILL_FALLBACKS, FALLBACKS)

    def kind_of(*seed):
        return choose_fit(flat, avail, 0.0, plate, e["key"], "flat", *seed, fallbacks=hills)

    if rec.get("blocker") in FACE_KINDS and rec.get("by") == HAND_BY:
        kind = next((k for k in stand_ins(rec["blocker"]) if fits(k, avail, 0.0, plate)), None)
        if kind is None:
            return {"reason": HAND_UNLAID}
        fam, _, land, closing = CATALOGUE[kind]
        rec.update(blocker=kind, family=fam, closing=closing, land=land and not plate, moved=NO_STEP, fallback=False, seed=seed_of(e["key"], kind))
    elif rec.get("blocker") in FACE_KINDS:
        kind, back = kind_of("main")
        fam, _, land, closing = CATALOGUE[kind]
        rec.update(blocker=kind, family=fam, closing=closing, land=land and not plate, by="flat" if not back else "fallback", fallback=bool(back),
                   seed=seed_of(e["key"], kind))
    if "secondary" in rec:
        rec["secondary"] = [st for st in rec["secondary"] if st["kind"] not in FACE_KINDS and st["kind"] != rec.get("blocker")]
    if rec.get("fine") in FACE_KINDS:
        own = {k: v for k, v in flat.items() if k not in BUILT + ("field_fence",) or why.get(k) == "words"} or {hills[0]: 1.0}
        rec["fine"] = choose_fit(own, avail, 0.0, plate, e["key"], "own", fallbacks=hills)[0]
    if (rec.get("enclosure") or {}).get("kind") in FACE_KINDS:
        rec["enclosure"] = dict(rec["enclosure"], kind=FLAT_OF[rec["enclosure"]["kind"]])
    return rec


def forest_touch(world, edges):
    """{(corner, z)} of the sides under a coarse forest body (forest_contact()'s `touch`)."""
    touch = set()
    for e in edges:
        if str(e.get("coarse") or "").startswith("forest"):
            fs = faces_of(world, e)
            if fs and fs[0][2] in SIDES:
                room = fs[0][1]
                touch.update((c, room.get("z", 0)) for c in pw.corners_of(room, fs[0][2]))
    return touch


def order_chain(chain):
    """The chain's sides in walking order: [(seg, entered at p?)], starting at an end (a corner with one side), else at the least corner (a ring)."""
    at = defaultdict(list)
    for i, s in enumerate(chain):
        at[s["p"]].append(i)
        at[s["q"]].append(i)
    ends = sorted(c for c, v in at.items() if len(v) == 1)
    start = ends[0] if ends else min(at)
    used, order, cur = set(), [], start
    while True:
        nxt = [i for i in at[cur] if i not in used]
        if not nxt:
            break
        i = min(nxt)
        used.add(i)
        s = chain[i]
        order.append((s, s["p"] == cur))
        cur = s["q"] if s["p"] == cur else s["p"]
    for i, s in enumerate(chain):
        if i not in used:
            order.append((s, True))
    return order, not ends


def run_id(order):
    s = order[0][0]
    return "run:%d,%d,%d,%s" % (s["p"][0], s["p"][1], s["z"], s["side"][0]) + (",d%d" % s["deck"] if s.get("deck") else "")


def run_course(rid, n, depth):
    """The centreline of a course, one curve per run: amplitude 0.35 of the band depth, a wavelength of 8-20 units, a 40-unit swell."""
    return {"amp": round(WANDER_SHARE * depth, 3), "wave": round(WAVE[0] + unit(rid, "wave") * (WAVE[1] - WAVE[0]), 2), "swell": SWELL,
            "phase": round(unit(rid, "phase") * 2 * math.pi, 3)}


def stretches_of(rid, length, main, pool):
    """Secondary stretches for a run: pieces of 3-8 units of one or two secondary kinds, 20-40% of the run, in disjoint slots."""
    if length < 2 * STRETCH[0] or not pool:
        return []
    share = SECONDARY_SHARE[0] + unit(rid, "share") * (SECONDARY_SHARE[1] - SECONDARY_SHARE[0])
    n = max(1, int(round(share * length / 5.5)))
    slot = length / n
    kinds = []
    pool = {k: v for k, v in pool.items() if k != main}
    for j in range(2):
        k = pick({k: v for k, v in pool.items() if k not in kinds}, rid, "secondary", j)
        if k:
            kinds.append(k)
    if not kinds:
        return []
    out, budget = [], SECONDARY_SHARE[1] * length
    for i in range(n):
        size = STRETCH[0] + unit(rid, "size", i) * (STRETCH[1] - STRETCH[0])
        size = min(size, slot - 0.5, budget)
        if size < STRETCH[0]:
            continue
        lo = i * slot + unit(rid, "at", i) * (slot - size)
        budget -= size
        out.append({"kind": kinds[i % len(kinds)], "from": round(lo, 2), "to": round(lo + size, 2)})
    return out


edge_cands = candidates


def canopy_twin(world, e, twin):
    """The canopy of a tree room's side that shares its line with another edge (`same_as`): the twin's course is not the leaves of the room up the tree
    (the one canopy rule, RoomFacts.canopy_of(): bake/side_pieces/side_canopy.py), so the side is laid as its own canopy over the twin's line, never its twin's pieces.
    A twin's kit wall too (FEAT.210: a tree house drawn on the rectangle of the room at the tree's foot, 9212 over 9211): the kit stands at the room
    below's floor, the leaves at the platform. None where no face of `e` is up a tree or the twin is no composed course (a reason)."""
    aloft = cn.platform_of(world, faces_of(world, e))
    if not aloft or "blocker" not in twin:
        return None
    keep = {k: twin[k] for k in ("run", "i", "at", "forward", "seed", "handed") if k in twin}
    return dict(keep, blocker=cn.CANOPY, family=CATALOGUE[cn.CANOPY][0], closing=CATALOGUE[cn.CANOPY][3], land=False, plate=False, by="aloft", fallback=False,
                depth={"total": 2.0, "a": 1.0, "b": 1.0, "beyond": 0.0}, secondary=[], platform=round(aloft[1], 3), into=-1.0 if aloft[0] == 0 else 1.0)


def canopy_way(world, e):
    """Whether a way out of a room up a tree (an open, opening or drawn edge on the land whose tree face has the exit) is the canopy's gap: the one canopy
    rule (RoomFacts.canopy_of(), bake/side_pieces/side_canopy.py) lays the tree room's leaves and limb at the platform, with a gap at the way."""
    faces = faces_of(world, e)
    aloft = cn.platform_of(world, faces) if faces and faces[0][2] in SIDES else None
    if not aloft or faces[0][0] not in world["rooms"] or faces[aloft[0]][0] not in world["rooms"]:
        return False
    return bool(e.get("exit_a" if aloft[0] == 0 else "exit_b")) and e.get("kind") in ("open", "opening", "drawn")


def canopy_gap(world, e, rec, secret):
    """The record of a way out of a tree room: its canopy (as compose_closed lays a closed side) with the gap where the way goes (a secret's whole)."""
    aloft = cn.platform_of(world, faces_of(world, e))
    out = dict(blocker=cn.CANOPY, family=CATALOGUE[cn.CANOPY][0], closing=CATALOGUE[cn.CANOPY][3], land=False, plate=False, by="aloft", fallback=False,
               run="", i=0, at=[0.0, CELL], forward=True, depth={"total": 2.0, "a": 1.0, "b": 1.0, "beyond": 0.0}, secondary=[], seed=seed_of(e["key"], cn.CANOPY),
               platform=round(aloft[1], 3), into=-1.0 if aloft[0] == 0 else 1.0, kind=e["kind"], frame=rec.get("frame", "land"), secret=secret)
    ent = rec["entrance"]
    ax, ay = (0.0, 1.0) if faces_of(world, e)[0][2] in ("east", "west") else (1.0, 0.0)
    mid = [round(ent["at"][0] - ax * ent["along"], 3), round(ent["at"][1] - ay * ent["along"], 3)]
    faces = {f: dict(v, local=[round(v["local"][0] + mid[0] - ent["at"][0], 3), round(v["local"][1] + mid[1] - ent["at"][1], 3)],
                     along=round(v.get("along", ent["along"]) - ent["along"], 3)) for f, v in ent["faces"].items()}
    out["entrance"] = dict(ent, type="gap", state="secret" if secret else "none", at=mid, along=0.0, width=round(cn.WAY_GAP * 1.3, 2), faces=faces)
    return out


def compose_closed(world, e, ctx):
    """The composition of one closed edge, before the course (kind alone). Returns (record, weights)."""
    terr = terrain_pair(world, e)
    plate = plate_pair(world, e)
    weights, why = ctx["cands"][e["key"]]
    avail, drop = room_for(world, e), drop_across(world, e)
    return weights, why, avail, drop, plate


KITS = {"INDOORS": ("building_wall", "front"), "CITY": ("building_wall", "front"), "BUILDING": ("building_wall", "front"),
        "TUNNEL": ("rock_wall", "rock"), "CAVERN": ("rock_wall", "rock")}


def kit_of(world, e):
    """A closed side on a plate (indoors, a town building, a tunnel or cave: heights are fixed): the bake places nothing, the record names the kit
    wall (design §1 "Who places what"). None when no face of the edge is a plate room of the map, or a face is unknown."""
    fs = faces_of(world, e)
    if not fs or len(fs) < sum(1 for k in ("a", "b") if e.get(k)):
        return None
    for _, room, _ in fs:
        if room.get("terrain") in KITS:
            name, fam = KITS[room["terrain"]]
            return {"plate": True, "kit": name, "family": fam, "seed": seed_of(e["key"], name)}
    return None


def hand_bordered(world, e):
    """Whether edge `e` is a side the layout hand switched off (EdgeWay kind open "hand layer: border off", no exit) that a sides_hand line
    names with a kind of the land (shore, reeds, a slope, rock: no built course): the line gets its record (Fable's call C, 2026-12-03: "a
    sides_hand line always gets its record"; border-off against a built kind is the one contradiction, side_hand.note_fates() answers it in the receipt book)."""
    if e.get("kind") != "open" or not str(e.get("kind_by") or "").startswith("hand") or e.get("exit_a") or e.get("exit_b"):
        return False
    hand = hand_of(world.get("hand_sides"), faces_of(world, e)) if e.get("a") in world["rooms"] else None
    return bool(hand) and hand[0] not in BUILT


def hand_shut(world, e):
    """The faces of way `e` a sides_hand line closes and whose room has no exit there, as [(room, side)]: its own faces a and b, and for a
    one-face way (side_portals.one_face(): a way between a local frame and the land, laid apart) the face across it too (FIX.843: 119686's
    one-way south from its frame into 12379, whose north the hand closes). Empty where no face of the way has an exit (no way crosses)."""
    hand = world.get("hand_sides") or {}
    faces = [(e.get("a"), e.get("dir_a"), e.get("exit_a")), (e.get("b"), e.get("dir_b"), e.get("exit_b"))]
    if e.get("across"):
        faces.append((e["across"], opposite(e.get("dir_a")), e.get("exit_across")))
    if not any(x for _, _, x in faces):
        return []
    return [(r, d) for r, d, x in faces if r and not x and (r, d) in hand]


def hand_walled(world, e):
    """Whether way `e` (an opening, a drawn or an open way, the exit on one face only: a one-way into the other room) crosses a face of its own
    room a sides_hand line closes and whose room has no exit there (Fable's call D, 2026-12-03, river-1199-steep-slopes 1199 N under 1197's
    one-way south; FIX.843 the same where the way comes from a local frame's room and is laid as two faces: 12379 N under 119686's way): the
    face stands closed as the hand says (call A: a closed face with no exit of its own stays whole), the way keeps its record (FIX.833) and is
    drawn as its marker (`over_wall`, side_pieces' header; hand_marked() for the face across)."""
    if e.get("kind") not in ("opening", "drawn", "open") or not (e.get("b") or e.get("across")) or e.get("a") not in world["rooms"]:
        return False
    return any(r in (e.get("a"), e.get("b")) for r, _ in hand_shut(world, e))


def hand_marked(world, e):
    """The key of the hand-closed face across one-face way `e` (FIX.843: 119686:south| in its frame, the hand's wall 12379:north| on the
    land), or None: that way is drawn as the wall's marker (call D), held OVER_WALL with its record kept."""
    if not e.get("across") or not e.get("exit_a"):
        return None
    shut = [(r, d) for r, d in hand_shut(world, e) if r == e["across"]]
    return portals.face_key(*shut[0]) if shut else None


def void_way(e):
    """Edge `e` as the side stage lays it: a void face with an exit there (an exit to no room of the map, `unmapped`: the edge table's one VOID
    with an exit, FIX.833) is a way of its one face, an opening at its window (WaySides' row; the drawer, WayObject, already draws it a way),
    its closure laid either side of it, never the face's closure run whole over the exit nor the face left bare (FIX.833 hole 2c: held open
    whole, 48 kit walls of frames and 122 land sides lost every piece). A kit face's doorway is the edge bake's (KitFace.annotate() decides a void
    way's as an opening's, its arch KitFace.way_piece()'s), as any kit way's: kit_edge() lays a way through a kit wall only with one (the
    catacombs' 95233 north, the Last Bridge fortress's 123186 north, the study of 2026-11-11). w7a: this made up a doorway with no `arch` of its
    own, and the way stayed a gap where its kit has an arch. The one rule: compose() and the side stage (side_pieces.stage(),
    side_frames.lay_storey()) both ask it."""
    if e.get("kind") != "void" or e.get("b") or not e.get("exit_a"):
        return e
    return dict(e, kind="opening")


def own_side(world, e, line, apart, lower):
    """The record of edge `e`'s own side on a line whose composition is `line` (its segment's, twin_of()), None where `e` is that line's twin:
    what e's room composes for itself first: its kit wall where e is laid by the kit and its rooms stand apart from the line's (`apart`:
    twin_of()'s, coarse_bodies.apart()) or the twin's wall stands lower (`lower`: side_small.below(), MAPEDIT.985), a tree room's canopy at
    its platform (canopy_twin(): never its twin's course), else, apart, the line's course laid as e's own (no `same_as`)."""
    if (apart or lower) and sk.decide(world, e) == "lay":
        return sk.record(world, e)
    return canopy_twin(world, e, line) or ({k: v for k, v in line.items() if k != "same_as"} if apart else None)


def twin_of(rooms, e, segs):
    """(key, own) of the segment of `segs` (coarse_bodies.segments()) on edge `e`'s stretch and storey that holds `e`'s side: its twin (own
    False), the first whose rooms are drawn together with e's; else, when every segment there stands apart from e's rooms (coarse_bodies.apart():
    a storey apart, or one over the other not at one floor), the first of them with own True: e lays the line's composition as its own side
    (two storeys keep their own walls; the deck is no stand-in for the floor, FIX.793 r8c: miniature 113193 beside 112956). (None, False) for
    none or a room the world does not hold."""
    if e["a"] not in rooms or (e.get("b") and e["b"] not in rooms):
        return None, False
    (p, q), z = pw.stretch_of(rooms, e), rooms[e["a"]]["z"]
    mine = small.rooms_of(e)
    here = [s for s in segs if (s["p"], s["q"], s["z"]) == (p, q, z) and s["key"] != e["key"]]
    for s in here:
        theirs = small.rooms_of(s) - mine
        if not (mine - small.rooms_of(s)) or not theirs or not all(pw.apart(rooms.get(m), rooms.get(t)) for m in mine - small.rooms_of(s) for t in theirs):
            return s["key"], False
    return (here[0]["key"], True) if here else (None, False)


def hand_segments(world, fine, segs):
    hands = {e["key"]: (hand_of(world.get("hand_sides"), faces_of(world, e)) or ("",))[0] for e in fine}
    on_line = {(s["p"], s["q"], s["z"], s["deck"]): s["key"] for s in segs}
    return [s for e in fine if hands[e["key"]] for s in pw.segments(world, [e])
            if hands[on_line[(s["p"], s["q"], s["z"], s["deck"])]] != hands[e["key"]]]


def compose(world, edges):
    """The whole pass. Returns {"sides": {edge key: record}, "runs": {run id: record}, "reasons": Counter, "counts": {...}}."""
    rooms = world["rooms"]
    sides, runs, reasons, kits = {}, {}, Counter(), Counter()
    edges = side_miniature.unbodied(world, [dict(e, kind="closed", void=True) if e.get("kind") == "void" else e for e in map(void_way, edges)])

    def reason(e, code):
        sides[e["key"]] = {"reason": code}
        reasons[code] += 1

    closed, fine, coarse = [], [], {}
    enclosures = set()
    for e in edges:
        if e["key"] in sides:
            continue
        if hand_bordered(world, e):
            e = dict(e, kind="closed")
        elif hand_walled(world, e):
            e = dict(e, kind="closed", through=False, over_wall=True)
        if e.get("kind") == "closed":
            if e.get("through") or fc.in_air(faces_of(world, e)):
                reason(e, "through_way" if e.get("through") else "fall_air")
                if not e.get("through"):
                    sides[e["key"]]["open_by"] = "fall"
            elif e.get("dir_a") not in SIDES:
                reason(e, "diagonal")
            elif any((rid, sd) in (world.get("sea_cliffs") or ()) for rid, _, sd in faces_of(world, e)): reason(e, "sea_cliff")
            elif _course_open_ground(world, e):
                hand = hand_of(world.get("hand_sides"), faces_of(world, e))
                if hand and hand[0] in BUILT:
                    enclosures.add(e["key"])
                    fine.append(e)
                else:
                    reason(e, sh.OPEN)
            elif e["a"] not in rooms or (e.get("b") and e["b"] not in rooms):
                kit = kit_of(world, e)
                if kit:
                    sides[e["key"]] = kit
                    kits[kit["kit"]] += 1
                elif sk.decide(world, e) == "client" and sk.lone_face(world, e):
                    sides[e["key"]] = {"reason": "kit_client"}
                else:
                    reason(e, "local_space")
            elif e.get("coarse") and sk.decide(world, e) in ("lay", "client"):
                sides[e["key"]] = sk.record(world, e) if sk.decide(world, e) == "lay" else {"reason": "kit_client"}
            elif e.get("coarse") and not cn.platform_of(world, faces_of(world, e)) and not hand_of(world.get("hand_sides"), faces_of(world, e)):
                sides[e["key"]] = {"coarse": e["coarse"]}
                coarse[e["key"]] = e["coarse"]
            else:
                fine.append(e)
    segs = pw.segments(world, fine)
    by_key = {e["key"]: e for e in fine}
    seg_of = {}
    for s in segs:
        seg_of[s["key"]] = s
    touch = forest_touch(world, edges); sh.index(world, fine)
    ctx = {"cands": {}}
    for e in fine:
        ctx["cands"][e["key"]] = edge_cands(world, e, touch)
    for e in edges:
        if str(sides.get(e["key"], {}).get("coarse") or "").split(":")[0] in ("ridge", "escarpment", "hand", "forest", "marsh"):
            ctx["cands"][e["key"]] = edge_cands(world, e, touch)
            weights, why, avail, drop, plate = compose_closed(world, e, ctx)
            body = str(sides[e["key"]]["coarse"]).split(":")[0]
            if body in LAND_BODIES:
                own = {k: v for k, v in weights.items() if k in NAMED_GROWTH and why.get(k) == "words" and v >= NAMED_LEAST} or {k: v for k, v in weights.items() if k in FOOT_KINDS[body]} or dict(FOOT_KINDS[body])
            else:
                own = {k: v for k, v in weights.items() if k not in SECONDARY_ONLY and (k not in BUILT + ("field_fence",) or why.get(k) == "words")} or {sm.fallbacks(world, faces_of(world, e), hill_edge(world, e), HILL_FALLBACKS, FALLBACKS)[0]: 1.0}
            sides[e["key"]]["fine"] = choose_fit(own, avail, drop, plate, e["key"], "own")[0]
            if body in LAND_BODIES and (said := {k: v for k, v in weights.items() if why.get(k) in ("words", "closure") and k in BUILT + ("field_fence", "broken_wall")}): sides[e["key"]]["fine_open"] = choose_fit(said, avail, drop, plate, e["key"], "open")[0]
    placed = {}
    places = place_courses(rooms)
    town = town_courses(world, edges)
    chains = [(c, "") for c in pw.chains_of(segs)] + [([s], ",hand:" + s["key"]) for s in hand_segments(world, fine, segs)]
    for chain, own_line in chains:
        order, ring = order_chain(chain)
        rid = run_id(order) + own_line
        keys = [s["key"] for s, _ in order]
        length = CELL * len(order)
        total = defaultdict(float)
        for k in keys:
            weights = ctx["cands"][k][0]
            norm = sum(weights.values()) or 1.0
            for kind, wt in weights.items():
                total[kind] += wt / norm
        main = pick({k: v for k, v in total.items() if k not in SECONDARY_ONLY}, rid, "main") or FALLBACKS[0]
        pool = small.course_pool(main, total, [ctx["cands"][k][1] for k in keys], COURSES)
        stretches = stretches_of(rid, length, main, pool)
        depth = DEPTH[0] + unit(rid, "depth") * (DEPTH[1] - DEPTH[0])
        runs[rid] = {"edges": keys, "length": length, "ring": ring, "main": main, "stretches": stretches, "course": run_course(rid, len(order), depth)}
        for i, (s, forward) in enumerate(order):
            e = by_key[s["key"]]
            weights, why, avail, drop, plate = compose_closed(world, e, ctx)
            named = {k for k, v in why.items() if v in ("words", HAND_BY, HAND_MOVED) and weights.get(k, 0) >= 5}
            aloft = cn.platform_of(world, faces_of(world, e))
            place = next((places[f] for f, _, _ in faces_of(world, e) if f in places and enclosing_heard(world, e, f)), None)
            if place and place[1] == "place" and (hill_edge(world, e) or any(lexicon.separator().search(r.get("name") or "") or
                                                                               lexicon.separator().search(sentences_for(r, sd)) for _, r, sd in faces_of(world, e))):
                place = None
            rock = sh.decide(world, e, named) if e["key"] not in town and not hand_of(world.get("hand_sides"), faces_of(world, e)) else None
            if rock in ("lay", "client", sh.ROW):
                sides[e["key"]] = sh.record(world, e, named) if rock == sh.ROW else sk.record(world, e) if rock == "lay" else {"reason": "kit_client"}
                kits[sk.KIT if rock == "lay" else rock if rock == sh.ROW else "kit_client"] += 1
                continue
            kits.update(["kit_field"] if rock == "field" else [])
            if rock == sh.OPEN or not aloft and e["key"] not in town and unstated(world, e, named):
                reason(e, rock if rock == sh.OPEN else UNSTATED)
                continue
            hand_kind = next((k for k in sorted(named) if why.get(k) in (HAND_BY, HAND_MOVED)), None)
            moved = None
            if aloft:
                kind, back, by, plate = cn.CANOPY, False, "aloft", False
            elif hand_kind:
                plate = plate and e["key"] not in enclosures and e["key"] not in town
                tries = [hand_kind] + [k for k in stand_ins(hand_kind) if k != hand_kind]
                kind = next((k for k in tries if fits(k, avail, drop, plate)), None)
                if kind is None:
                    reason(e, HAND_UNLAID)
                    continue
                back, by = False, HAND_BY
                moved = NO_STEP if why.get(hand_kind) == HAND_MOVED else UNFIT if kind != hand_kind else None
            elif e["key"] in town or rock in CATALOGUE:
                kind, back, by, plate = town.get(e["key"]) or rock, False, "town_edge" if e["key"] in town else "words", False
            elif plate_course(world, e):
                kind, back, by, plate = plate_course(world, e), False, "plate_course", False
            elif e.get("beside_front") and not closed_already(terrain_pair(world, e), why, weights, named, drop):
                kind, back, by = "fence", False, "beside_front"
            elif rock == "field" and fits(FIELD_WALL, avail, drop, plate):
                kind, back, by = FIELD_WALL, False, "stone_side"
            elif place and not (named - set(BUILT)) and fits(place[0], avail, drop, plate):
                (kind, by), back = place, False
            elif named:
                kind, back = choose_fit(small.barrier_first({k: weights[k] for k in named}), avail, drop, plate, e["key"], "named")
                by = "hand" if why.get(kind) == "hand" else "words"
            elif why.get("forest_edge") == "contact" and fits("forest_edge", avail, drop, plate) and not plate:
                kind, back = choose_fit({k: weights[k] for k in FOREST_CONTACT if k in weights}, avail, drop, plate, e["key"], "contact")
                by = "contact"
            elif main in weights and fits(main, avail, drop, plate) and not plate:
                kind, back, by = main, False, "continued"
            else:
                kind, back = choose_fit({k: v for k, v in weights.items() if k not in SECONDARY_ONLY}, avail, drop, plate, e["key"], "own",
                                        fallbacks=sm.fallbacks(world, faces_of(world, e), hill_edge(world, e), HILL_FALLBACKS, FALLBACKS))
                by = why.get(kind, "fallback") if not back else "fallback"
            bare = unbuilt_front(world, e)
            edging = bare if kind == "building_back" and by not in ("words", HAND_BY) else None
            if edging and fits(edging, avail, drop, plate):
                kind, back, by = edging, False, "town_edge"
            lo, hi = i * CELL, (i + 1) * CELL
            sec = []
            for st in stretches if not bare or building_behind(world, e) else [dict(st, kind=bare) if st["kind"] == "building_back" else st for st in stretches]:
                a0, a1 = max(st["from"], lo), min(st["to"], hi)
                if a1 - a0 > 1e-6 and st["kind"] != kind and st["kind"] in CATALOGUE and fits(st["kind"], avail, drop, plate) and not plate \
                        and by != "hand" and not (st["kind"] in MOUND_KINDS + COURSES and st["kind"] not in weights) and not (by in ("words", "place", "stone_side", "town_edge", "plate_course", "beside_front") and kind in BUILT) and by != "aloft" and not sm.skips(st["kind"], weights, world, faces_of(world, e)):
                    pair = (a0 - lo, a1 - lo) if forward else (hi - a1, hi - a0)
                    sec.append({"kind": st["kind"], "from": round(pair[0], 2), "to": round(pair[1], 2)})
            sec.sort(key=lambda d: d["from"])
            kind = side_fallen.ruined_kind(sys.modules[__name__], world, e, kind, avail, drop, plate)
            stated = named | {k for k, v in why.items() if v == "closure" and weights.get(k, 0) >= 5}
            if not aloft and e["key"] not in town and not any(CATALOGUE[k][0] == "rock" for k in stated):
                roof, said = bl.roof_edge(world, e)
                if roof and (said or kind not in BUILT or (by != "words" and (grassed(kind) or bl.on_tower(world, e)))):
                    sides[e["key"]] = sk.record(world, roof)
                    kits[sk.KIT] += 1
                    continue
                if roof:
                    sec = [st for st in sec if st["kind"] in BUILT]
            fam, least, land, closing = CATALOGUE[kind]
            rec = {"blocker": kind, "family": fam, "closing": closing, "land": land and not plate, "plate": plate, "by": by,
                   "fallback": bool(back), "run": rid, "i": i, "at": [lo, hi], "forward": bool(forward),
                   "depth": band_depth(world, e, avail),
                   "secondary": sec, "seed": seed_of(e["key"], kind)}
            if moved:
                rec["moved"] = moved
            if e.get("over_wall"):
                rec["over_wall"] = True
            if e.get("coarse_why"):
                rec["handed"] = e["coarse_why"]
            if e.get("void"):
                rec["void"] = True
            if aloft:
                rec["platform"], rec["into"] = round(aloft[1], 3), -1.0 if aloft[0] == 0 else 1.0
            sides[e["key"]] = rec
            placed[s["key"]] = (s, rec)
    for e in fine:
        if e["key"] not in sides:
            twin, own = twin_of(rooms, e, segs)
            if twin and twin in sides:
                sides[e["key"]] = own_side(world, e, sides[twin], own, small.below(rooms, e, by_key.get(twin) or {})) \
                    or dict(sides[twin], same_as=twin)
            else:
                reason(e, "local_space")
    ends = defaultdict(list)
    for key, (s, rec) in placed.items():
        ends[(s["p"], s["z"], s["deck"])].append(key)
        ends[(s["q"], s["z"], s["deck"])].append(key)
    plan_openings(world, edges, sides, placed, ends, reasons)
    counts = {"edges": len(sides), "closed_composed": len(placed), "coarse": len(coarse), "reasons": dict(reasons), "kits": dict(kits),
              "blockers": dict(Counter(r["blocker"] for r in sides.values() if "blocker" in r)),
              "secondaries": dict(Counter(st["kind"] for r in sides.values() for st in r.get("secondary", ()))),
              "void_composed": sum(1 for r in sides.values() if r.get("void") and "blocker" in r),
              "openings": sum(1 for r in sides.values() if "entrance" in r)}
    return {"sides": sides, "runs": runs, "reasons": reasons, "counts": counts}


def _course_open_ground(world, e):
    from bake.side_pieces import city_ring
    return city_ring.course_open_ground(world, e)


def grassed(kind):
    """Whether the course of `kind` is dressed with grass tufts: it stands in the ground, which an upper floor has not."""
    from bake.side_pieces import side_pieces
    return side_pieces.SPEC[kind][7] == "tuft"


def home_in_the_open(e):
    home = e.get("home") or {}
    return home.get("house") != "model" and edge_way.class_of(e, home.get("face")) in ("land", "water")


def house_ahead(e):
    if e.get("home") and not home_in_the_open(e):
        return True
    return (e.get("portal") or {}).get("look") == "model" and any((e.get(k) or {}).get("roofed") for k in ("kit_a", "kit_b", "kit_across"))


def building_behind(world, e):
    """Whether something built stands behind a side of edge `e`. Neither a portal (a seam between two frames) nor an INDOORS yard without a
    roof is; a world that lists no roofs goes by the terrain."""
    unmapped = e.get("door") and not (e.get("b") or e.get("across"))
    if sk.model_inside(world, e) or house_ahead(e) or e.get("way_kind") == "arch" or unmapped:
        return True
    indoors = ("BUILDING",) if "roofs" in world else ("BUILDING", "INDOORS")
    return any((e.get(k) or {}).get("roofed") for k in ("kit_a", "kit_b", "kit_across")) or \
        any(rid in world.get("roofs", ()) or room.get("terrain") in indoors for rid, room, _ in faces_of(world, e))


def bare_town_edge(world, e):
    area_of, stated = world.get("town_edge") or ({}, {})
    faces = faces_of(world, e)
    own = world.get("open_world") and faces and faces[0][0] in world["rooms"]
    if not faces or sk.model_inside(world, e) or house_ahead(e) or (not own and building_behind(world, e)):
        return None
    said = (stated.get(area_of.get(rid)) for rid, room, _ in faces if room.get("terrain") == "CITY")
    return next((TOWN_EDGE_KINDS[edge][1] for edge in said if edge in TOWN_EDGE_KINDS), None)


NAMED_FRONTS = (("hedgerow", re.compile(r"\bPark\b")), ("palisade", re.compile(r"\bPalisade\b")))


def named_front(room):
    """The course a room's own name puts on its unbuilt sides: a park's hedge, the logs of a palisade it stands at; "" for any other name."""
    return next((kind for kind, named in NAMED_FRONTS if named.search((room or {}).get("name") or "")), "")


def unbuilt_front(world, e):
    """The course of a street side no building stands behind: what its room's name puts there, its town's stated low edge, else a fence on a
    rest two rooms share and the low field wall elsewhere. None where a building or a door is the front."""
    named = next(filter(None, (named_front(room) for _, room, _ in faces_of(world, e))), None)
    if named and not building_behind(world, e) and not e.get("door"):
        return named
    if edge := bare_town_edge(world, e):
        return edge
    if building_behind(world, e) or e.get("door"):
        return None
    return "fence" if e.get("b") and side_key.is_rest(e["key"]) else FIELD_WALL


def front_family(world, e, by):
    kind = unbuilt_front(world, e)
    return (CATALOGUE[kind][0], "town_edge") if kind else ("front", by)


def enclosure_family(world, e, neighbours):
    """The enclosure family of an opening and what said it: a hand line on either face (above every word, MAPEDIT.1399), words of either room,
    the closure's kind, the neighbouring closed courses, terrain."""
    hand = hand_of(world.get("hand_sides"), faces_of(world, e))
    if hand and hand[0] in CATALOGUE:
        return CATALOGUE[hand[0]][0], HAND_BY
    words, _ = words_of(world, e)
    named = {k: v for k, v in words.items() if v >= 5 and k in CATALOGUE and (CATALOGUE[k][0] != "bank" or k in MOUND_KINDS)}
    if named:
        top = max(sorted(named), key=lambda k: named[k])
        return CATALOGUE[top][0], "words"
    if e.get("passage") == "water" or e.get("way_kind") == "ford":
        return "water", "ford"
    for cl in ("closure_a", "closure_b"):
        kind = (e.get(cl) or {}).get("kind")
        if kind in CLOSURE_FAMILY:
            terr = terrain_pair(world, e)
            if kind == "stone" and terr and all(t in ("CITY", "BUILDING") for t in terr):
                return front_family(world, e, "closure")
            return CLOSURE_FAMILY[kind], "closure"
    fams = Counter(CATALOGUE[r["blocker"]][0] for r in neighbours if CATALOGUE[r["blocker"]][0] != "bank")
    if fams:
        return sorted(fams.items(), key=lambda kv: (-kv[1], kv[0]))[0][0], "neighbours"
    for t in terrain_pair(world, e):
        if t in OPENING_TERRAIN_FAMILY:
            family = OPENING_TERRAIN_FAMILY[t]
            return front_family(world, e, "terrain") if family == "front" else (family, "terrain")
    return "wood", "terrain"


def entrance_rule(etype, state, family, said, words, closure_kinds=(), by=""):
    """The user's rules R1, R7 and R2 over an entrance side_compose typed: (type, state, family, flank). `said` the way's own words (the door's names
    and the side sentences of either face, lower case), `words` words_of()'s kinds, `closure_kinds` the closure kinds of the edge's two faces,
    `by` what said the family (enclosure_family()).
    `flank` is {"kind", "units"} of the wall run either side of an arch, None for none. A secret is never passed here (D4)."""
    if etype in WAYS_THROUGH:
        named = "stile" if STILE_SAID.search(said) else ("gate" if GATE_SAID.search(said) else "")
        if named:
            if family in GATE_HOMES:
                fence = "fence" in words or "field_fence" in words or ("fence" in closure_kinds and "hedgerow" not in words)
                family = "fence" if fence else "hedge"
            return (named, state, family, None) if family in GATE_FAMILIES else (etype, state, family, None)
        if family in FIELD_FAMILIES or etype == "gate" and family in GATE_HOMES:
            return "gap", state if etype == "doorway" else "none", family, None
        if family in LOW_WALLS and etype in ("doorway", "gate"):
            return "gap", state, family, None
        return etype, state, family, None
    enclosed = family in ARCH_ENCLOSED or family in ARCH_NAMED_COURSE and by in ("words", "closure")
    if etype in ARCH_TYPES and not enclosed and ARCH_SAID.search(said) and not FREE_SAID.search(said):
        kind = next((k for k, rx in ARCH_WALLS if rx.search(said)), FIELD_WALL)
        return etype, state, family, {"kind": kind, "units": ARCH_FLANK}
    return etype, state, family, None


def unnamed_arch(world, e, etype, family, said):
    """Whether way `e` was typed an archway that nothing names, in a course that grows or is fenced (FIELD_FAMILIES): no arch and no doorway in
    `said` (the way's own words and its door's names), nor in the words or the name of either room. A way a wall kit carries (`e["doorway"]`) is
    never one: its opening is cut in a built wall, whatever course the side has. A reading that only guessed a doorway from the room across is no
    name; such a way is a plain gap in its course (FIX.1600)."""
    if etype != "archway" or family not in FIELD_FAMILIES or e.get("doorway"):
        return False
    told = [said] + [("%s %s" % (room.get("name") or "", room.get("text") or "")).lower() for _, room, _ in faces_of(world, e)]
    return not any(ARCH_SAID.search(text) or DOORWAY_SAID.search(text) for text in told)


OPEN_COURSED = ("rock", "hedge", "stone", "fence")


def coursed(e):
    """Whether a face of way `e` has a closure that is a course (OPEN_COURSED): the way's gap stands in that course."""
    return any((e.get(c) or {}).get("kind") in OPEN_COURSED for c in ("closure_a", "closure_b"))


def door_leaf(e, etype, state, family, walled=None):
    """(type, state) of a Portal's way in with a door (the edge's `door`, not a secret) whose face is a course of a field family (side_frame.FIELD_GATE,
    no kit wall): a gap in the course carrying the door's state, so the bake sets field-gate posts for it to hang on (FEAT.144's answer, S4c C3);
    anything else as it is."""
    if etype == "portal" and e.get("door") and state in ("closed", "locked") and walled != "lay" and family in GATE_FAMILIES:
        return "gap", state
    return etype, state


def open_framed(e, walled=None):
    """Whether open way `e` (the edge bake's kind "open": nothing of its own on the line) is framed all the same, so a side the rooms drew is
    the bake's (S4c C2): through a kit wall (`walled` 'lay', side_kits.decide(): its doorway, gap or mouth, S3.3 C), through a stone side
    between open rooms ('field': the low field wall with the way's gap, as an opening through it), or a through-way (EdgeWays R2: a road, a
    trail, water) across a face whose closure is a course (rock, hedge, stone or fence): that course with the way's gap, the gap kept open; or a
    way the words put through a built wall (`through_wall`, side_wall_openings.mark(): MAPEDIT.1398)."""
    if e.get("kind") != "open":
        return False
    if walled in ("lay", "field") or e.get("through_wall"):
        return True
    return bool(e.get("through")) and coursed(e)


def dug_front(e):
    portal = e.get("portal") or {}
    return bool(portal.get("hole")) and portal.get("face") != portals.ACROSS


def along_of(room, side, at):
    """The entrance at plan point `at` from the middle of `room`'s side `side`, in units, east along a north or south side and north along a west or
    east one (the `entrances` row's `along`, SidePieces.entrance_of()): each face's own, as a room wider than a cell has its doorway on the stretch
    it shares with the room across, off its side's middle (FIX.417)."""
    p, q = pw.corners_of(room, side)
    k = 0 if side in ("north", "south") else 1
    return round(at[k] - (p[k] + q[k]) / 2.0 * CELL, 3)


def front_shift(world, e, middle, length, width):
    portal = e.get("portal") or {}
    face = portal.get("face")
    if face not in ("a", "b") or not hand_front.moves_way(portal, e.get("door")):
        return 0.0
    rid, side = e.get(face), e.get("dir_" + face)
    room = world["rooms"].get(rid) or (world.get("plates") or {}).get(rid)
    faces = ((world.get("way_sides") or {}).get(e.get("edge") or e["key"]) or {}).get("faces") or {}
    stood = next((f for f in faces.values() if str(f.get("room")) == str(rid)), {})
    entered = [f for f in faces.values() if str(f.get("room")) != str(rid)]
    if room is None or side not in SIDES or stood.get("frame") != "world" or not entered or any(f.get("frame") == "world" for f in entered):
        return 0.0
    k = 0 if side in ("north", "south") else 1
    p, q = pw.corners_of(room, side)
    at = (p[k] + q[k]) / 2.0 * CELL + stood["window"]["at"][k] * (q[k] - p[k])
    reach = max(0.0, (length - width) / 2.0)
    return round(max(-reach, min(reach, at - middle[k])), 3)


def model_bodies(rooms, edges):
    return {(pw.corners_of(rooms[f["room"]], f["dir"]), rooms[f["room"]].get("z", 0), f["space"]): f["room"]
            for f in bf.fronts_of(edges)
            if f.get("model_file") and f.get("space") and not (f.get("hand") or {}).get("drop")
            and rooms.get(f["room"], {}).get("terrain") in WATER_GROUND}


def closes_corner(kind):
    """True for a high rock side (the catalogue's rock family, a ridge, a steep hillside): the corner is shut by the land itself, so an opening's built course hung on it would stand in the air."""
    return CATALOGUE.get(kind, ("",))[0] == "rock" or kind in CORNER_CLOSERS


def plan_openings(world, edges, sides, placed, ends, reasons):
    rooms, drops = world["rooms"], fc.drop_sides(edges, lambda e: faces_of(world, e))
    bodies = model_bodies(rooms, edges)
    for e in edges:
        if e.get("across") and edge_way.unseen_face(e) == "a":
            sides[e["key"]] = {"reason": edge_way.UNSEEN_LOOK}
            reasons[edge_way.UNSEEN_LOOK] += 1
            continue
        walled = sk.decide(world, e) if e.get("doorway") else None
        lone = sk.lone_face(world, e, way=True) if walled == "client" and e["key"] not in sides else None
        if lone:
            e, walled = lone, "lay"
        said_wall = e.get("through_wall") if walled is None else None
        if e["key"] in sides or e.get("kind") not in ("opening", "drawn") and not open_framed(e, walled) and not canopy_way(world, e) and not said_wall:
            continue
        if walled == "client" or walled == "lay" and e["doorway"].get("piece") == "client":
            sides[e["key"]] = {"reason": "kit_client"}
            reasons["kit_client"] += 1
            continue
        faces = faces_of(world, e)
        if not faces or faces[0][2] not in SIDES:
            code = "diagonal" if faces and faces[0][2] not in SIDES else "local_space"
            sides[e["key"]] = {"reason": code}
            reasons[code] += 1
            continue
        rid, room, side = faces[0]
        if bodies.get((pw.corners_of(room, side), room.get("z", 0), (e.get("portal") or {}).get("space")), rid) != rid:
            sides[e["key"]] = {"reason": OPEN_HELD}
            reasons[OPEN_HELD] += 1
            continue
        frame = "land" if rid in rooms else "plate"
        p, q = pw.stretch_of({r: v for r, v, _ in faces}, e)
        length = math.hypot(q[0] - p[0], q[1] - p[1]) * CELL
        z = (room.get("z", 0), max(r.get("deck", 0) for _, r, _ in faces))
        neighbours = []
        for c in (p, q):
            for k in ends.get((c,) + z, ()):
                if k != e["key"] and k in sides and "blocker" in sides[k]:
                    neighbours.append(sides[k])
        family, by = sm.enclosure(world, faces_of(world, e), *enclosure_family(world, e, neighbours), ROCK_WORDS)
        hand = hand_of(world.get("hand_sides"), faces_of(world, e)) if by == HAND_BY else None
        drawn_here = (e.get("portal") or {}).get("piece") == side_miniature.SIDE
        if drawn_here and by not in ("words", HAND_BY) and not e.get("door"):
            sides[e["key"]] = {"reason": "open_way"}
            reasons["open_way"] += 1
            continue
        wk = "gap" if drawn_here else e.get("way_kind") or ""
        door = e.get("door") or {}
        flags = door.get("flags") or []
        secret = any(portals.covered_on(e, k) for k in "ab") if door.get("secret") else bool((e.get("discovery") or {}).get("secret"))
        if wk == "hidden" and not secret:
            wk = "door"
        etype, state = ENTRANCES.get(wk, ENTRANCE_DEFAULT)
        width = float(window_for(world, e, rid)["width"])
        if secret:
            state = "secret"
        elif "NEED_KEY" in flags:
            state = "locked"
        if wk == "door" and by in ("terrain", "neighbours"):
            etype = "doorway"
        flank, free, unnamed = None, False, False
        if not secret and walled != "lay":
            said = " ".join([words_of(world, e)[1], door.get("called") or "", door.get("named") or ""] + [n or "" for n in door.get("names") or ()]).lower()
            kinds = [(e.get(cl) or {}).get("kind") for cl in ("closure_a", "closure_b")]
            before = family
            unnamed = unnamed_arch(world, e, etype, family, said)
            etype = "gap" if unnamed else etype
            etype, state, family, flank = entrance_rule(etype, state, family, said, words_of(world, e)[0], kinds, by)
            if drawn_here and before in BARE_GATES:
                etype, family = "gap", before
            terr = terrain_pair(world, e)
            if etype in ARCH_TYPES and all(k == "none" for k in kinds) and len(terr) == 2 and all(t == "CITY" for t in terr):
                flank, free = None, True
            by = by if family == before else "gate"
            etype, state = door_leaf(e, etype, state, family, walled)
        if walled != "lay" and (bf.beyond(e, rid) or fc.between_drops(rid, side, drops)):
            flank, free = None, True
        if said_wall:
            etype, state, family, by, flank = said_wall[0], "none", CATALOGUE[said_wall[1]][0] if said_wall[1] in CATALOGUE else "wall", "words", None
        kind = hand[0] if hand else said_wall[1] if said_wall else sm.kind(world, faces_of(world, e), family, FAMILY_KIND)
        if drawn_here and family == "fence" and HIGH_FENCE_SAID.search(e["portal"].get("told") or ""):
            kind = fr.PALISADE
        holed = dug_front(e) and family in WALL_COURSE_FAMILIES and by != "words"
        bare = walled != "lay" and not said_wall and not hand and not secret and (holed or (not door and side_miniature.open_out(world, e) and not is_land(kind)))
        stated = walled != "lay" and not secret and not door and by in ("terrain", "neighbours") and any((r, d) in world.get("hand_open", ()) for r, _, d in faces)
        if bare or stated:
            flank, free = None, True
        width = small.front_width(world, e, width, length)
        mx, my = (p[0] + q[0]) / 2.0 * CELL, (p[1] + q[1]) / 2.0 * CELL
        jitter = 0.0 if secret or free else front_shift(world, e, (mx, my), length, width)
        ax, ay = (0.0, 1.0) if side in ("east", "west") else (1.0, 0.0)
        at = [round(mx + ax * jitter, 3), round(my + ay * jitter, 3)]

        def local(r):
            return [round(at[0] - (r["x"] + 0.5) * CELL, 3), round(at[1] - (r["y"] + 0.5) * CELL, 3)]
        face = {"a": {"room": rid, "side": side, "local": local(room), "along": along_of(room, side, at)}}
        if len(faces) > 1:
            face["b"] = {"room": faces[1][0], "side": faces[1][2], "local": local(faces[1][1]), "along": along_of(faces[1][1], faces[1][2], at)}
        drop = drop_across(world, e)
        profile = "lip" if drop < 1.0 else ("ramp" if drop <= 3.0 else "notch")
        sentence = words_of(world, e)[1]
        orn = [k for k, rx in ORNAMENT_RES if rx.search(sentence)]
        left = right = length / 2.0 - width / 2.0
        left, right = round(left + jitter * -1, 3), round(right + jitter, 3)
        if free:
            left = right = 0.0
        joins = []
        for c, name in ((p, "p"), (q, "q")) if walled != "lay" and not bare else ():
            for k in ends.get((c,) + z, ()):
                if k == e["key"] or k not in sides or "blocker" not in sides[k]:
                    continue
                n = sides[k]
                if n["family"] != family:
                    joined = {"edge": k, "end": name, "kind": sm.kind(world, faces_of(world, e), family, FAMILY_KIND), "units": JOIN_UNITS}
                    joins.append(joined)
                    taken = small.join_kind(n["blocker"], sm.kind(world, faces_of(world, e), family, FAMILY_KIND), JOIN_COURSES)
                    if taken == "building_back" or (taken in JOIN_COURSES and taken != "hedgerow" and closes_corner(n["blocker"])):
                        continue
                    n.setdefault("joins", []).append({"opening": e["key"], "corner": list(c), "kind": taken, "units": JOIN_UNITS})
                else:
                    joins.append({"edge": k, "end": name, "kind": n["blocker"], "units": 0.0})
        rec = {"kind": e["kind"], "enclosure": {"family": family, "kind": kind, "by": by, "gaps": 1,
                                              "run": {"left": left, "right": right, "to_corner": not free}, "joins": joins},
               "frame": frame, "entrance": {"type": etype, "width": width, "at": at, "along": round(jitter, 3), "profile": profile, "state": state,
                            "ornament": orn[0] if orn else "", "faces": face},
               "secret": secret, "plate": plate_pair(world, e)}
        if flank:
            rec["enclosure"]["flank"] = flank
        if unnamed and etype == "gap":
            rec["unnamed_arch"] = True
        if e.get("through"):
            rec["through"] = True
        rec = dict(sk.way_through(world, e, rec), lone=True) if lone else sk.way_through(world, e, rec) if walled == "lay" else rec
        rec = canopy_gap(world, e, rec, secret) if walled != "lay" and not lone and canopy_way(world, e) else rec
        sides[e["key"]] = with_look(e, rec)


def with_look(e, rec, opening=None):
    """`rec` with its entrance's look (FEAT.217): frame, leaf, material (and `opening`, a secret's found_leaf), from the edge bake's door
    of way `e` (DoorLook): side_kits.kit_look() for a way through a kit wall (`opening` a kept one), side_frame.entrance_look()
    for the land's; a tree room's canopy gap frames nothing."""
    ent = rec.get("entrance")
    if not ent:
        return rec
    if e.get("secret_faces"):
        ent["secret_faces"] = e["secret_faces"]
    if "doorway" in rec:
        ent.update(sk.kit_look(e, rec, opening))
    else:
        enc = rec.get("enclosure") or {}
        family = "wood" if rec.get("blocker") == cn.CANOPY else enc.get("family", rec.get("family", ""))
        ent.update(fr.entrance_look(e.get("door"), ent, family, enc.get("flank"), enc.get("kind", ""), bool(rec.get("secret"))))
    return rec


def report_text(result, edges):
    c = result["counts"]
    plates = sum(1 for r in result["sides"].values() if r.get("frame") == "plate")
    kinds = Counter(e.get("kind") for e in edges)
    lines = ["side compose (borders design §4-§6, P1.4)", "",
             "closed edges %d: composed fine %d, under a coarse body %d, kit walls %d, with a reason %d" % (kinds["closed"], c["closed_composed"], c["coarse"], sum(c["kits"].values()), sum(c["reasons"].values())),
             "openings and drawn edges with an entrance: %d of %d" % (c["openings"], kinds["opening"] + kinds["drawn"]), "", "plate sides (kit wall, nothing placed): %s; entrances on plates: %d" % (", ".join("%s %d" % kv for kv in sorted(c["kits"].items())) or "none", plates),
             "", "fine blockers:"]
    for k, v in sorted(c["blockers"].items(), key=lambda kv: (-kv[1], kv[0])):
        lines.append("  %-16s %6d" % (k, v))
    lines += ["", "reasons (no composition):"]
    for k, v in sorted(c["reasons"].items()):
        lines.append("  %-16s %6d  %s" % (k, v, REASONS.get(k, "")))
    sides = result["sides"]
    left = [e["key"] for e in edges if e.get("kind") == "closed" and e["key"] not in sides]
    lines += ["", "closed edges left with nothing: %d" % len(left)]
    fell = sum(1 for r in sides.values() if r.get("fallback"))
    lines.append("fell back to a kind that fits: %d" % fell)
    runs = result["runs"]
    lines.append("runs: %d (%d edges); entrances by enclosure: %s" % (len(runs), sum(len(r["edges"]) for r in runs.values()),
                 ", ".join("%s %d" % kv for kv in Counter(r["enclosure"]["family"] for r in sides.values() if "enclosure" in r).most_common())))
    return "\n".join(lines) + "\n"


def write_sides(result, path, off=()):
    """sides.json: the plan per edge key and `off`, the rooms its split left off the land; side_pieces.stage() splits by that `off`."""
    doc = {"schema": SCHEMA, "what": "the fine pass's plan per edge key (bake/side_pieces/side_compose.py); pieces on heights are P1.5's",
           "counts": result["counts"], "runs": result["runs"], "sides": result["sides"], "off": sorted(str(r) for r in off)}
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(json.dumps(doc, separators=(",", ":"), sort_keys=True))


def load_plates(map_path, world):
    """The map's rooms the world's land does not hold (indoors, tunnels, caves, town buildings, rooms of local spaces): id -> x, y, z, terrain, text."""
    from bake.shared import mapxml
    return {m.id: {"x": m.x, "y": m.y, "z": m.z, "terrain": m.terrain, "name": m.name, "text": m.desc, "deathtrap": "DEATHTRAP" in m.loadflags,
                   "undrawn": death_kind.undrawn("DEATHTRAP" in m.loadflags, m.name, m.desc)} for m in mapxml.rooms_of(map_path) if m.id not in world["rooms"]}


def land_world(map_path, ground, overlays_dir, table):
    from bake.inputs.spaces import land_floors
    floors, off = {rid: row["floor"] for rid, row in ground.items()}, off_of(ground)
    world = pw.load_world(map_path, land_floors(floors, table.get("frames"), off), overlays_dir, table.get("world"),
                          {rid for rid, row in ground.items() if row.get("hill")}, {rid: row["dry"] for rid, row in ground.items() if row.get("dry")})
    world["landforms"] = {rid: row["landform"] for rid, row in ground.items() if row.get("landform")}
    world["way_sides"] = way_records.sides(table)
    world["plates"], world["stands"] = load_plates(map_path, world), side_city.stands_of(table)
    world["town_edge"] = side_city.town_edges(map_path, overlays_dir)
    world["hand_open"] = hand_open(map_path, overlays_dir)
    world["hand_sides"], world["sea_cliffs"] = hand_sides(overlays_dir), sea_cliffs(map_path, overlays_dir); sh.prepare(world, map_path, overlays_dir, table)
    world["open_world"], world["over"], world["kit_ways"] = True, small.table_over(table), sk.named_ways()
    world["buildings"] = small.table_buildings(table)
    world["shells"] = table.get("shells") or {}
    side_miniature.load(world, table, overlays_dir)
    for rid, row in (table.get("world") or {}).items():
        if rid in world["plates"]:
            pw.drawn_at(world["plates"][rid], row)
    return world


def off_of(ground):
    return {rid for rid, row in ground.items() if row.get("off")}


def planned(map_path, table, ground, overlays_dir):
    """The side plan of the edge table `table` (with the coarse marks) on the rooms' `ground` (bake/land/side_ground.py ground_of())."""
    sk.use(table)
    world = land_world(map_path, ground, overlays_dir, table)
    return compose(world, portals.split(world, table, off=off_of(ground)))


def write_plan(map_path, table, ground, overlays_dir, out_dir):
    """Release step 7's plan, on the edges the land answered (bake/edge_land/answered_sides.py): sides.json into `out_dir`, the report text returned."""
    result = planned(map_path, table, ground, overlays_dir)
    write_sides(result, os.path.join(out_dir, "sides.json"), off_of(ground))
    return report_text(result, table["edges"])


def main(argv=None):
    import argparse
    argv = sys.argv[1:] if argv is None else argv
    here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    parser = argparse.ArgumentParser(description="the fine side composition over data/world/edges.json.gz: a report (and, with --out, sides.json)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--edges", required=True)
    parser.add_argument("--heights", required=True)
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--out", default=None, help="write sides.json here")
    args = parser.parse_args(argv)
    from bake.inputs.spaces import drawn_floors, off_land
    with open(args.heights, encoding="utf-8") as handle:
        heights = json.load(handle)
    rooms = heights["rooms"]
    table = pw.read_edges(args.edges)
    hill, dry = landform_field.hill_and_dry(os.path.dirname(os.path.abspath(args.edges)))
    ground = side_ground.ground_of(drawn_floors(rooms, fixed=heights.get("fixed")), {rid: r["landform"] for rid, r in rooms.items() if r.get("landform")},
                                   hill, off_land(rooms), dry)
    result = planned(args.map, table, ground, args.overlays)
    print(report_text(result, table["edges"]))
    if args.out:
        write_sides(result, args.out, off_of(ground))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
