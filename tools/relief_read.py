#!/usr/bin/env python3
"""The relief reading: where each outdoor room of an area stands between the valley floor and the summit, read from
its name and description in the perspective of the zone and of the heightmap, and solved into heights
(docs/current/map-knowledge.md, "The relief reading").

  tools/relief_read.py --area=misty-block --arda=DIR --spaces=FILE --report
      --arda      the folder with arda-dem/ and me-gis/ (docs/current/bake-pipeline.md, "Inputs"); the heightmap is the
                  bake's own, through its warp and height curve. Left out: the cache written before (--cache).
      --spaces    the client's local spaces (tools/spaces.gd rooms, the list the bake takes); left out: the rooms
                  MMapper drew away from the map's body are told by the graph alone.
      --out       default data/world/relief.json (a draft: the game does not load it; the bake reads it for an area whose prior is "relief", world_bake --relief)
      --scale-layer=F   write a DRAFT overlay layer of `relief_scale`, how large the 3D view draws each read room
                  (scale_layer(): milder on steep ground); nothing loads it but a capture or a test that names it
      --queue=F   write the rooms the rules are unsure or silent about, with their text, for the reading pass
      --readings=F [F ...]  take readings made by a model (the same format as `readings` in the output)
      --set name=value      change a parameter of PARAMS for this run
      --dry       write nothing

Nothing here is read by the game and tools/world_bake.py is not changed: its functions are imported read-only.
The output file is the only thing written; deleting it reverts everything. The readings a model made are kept in
it (`readings`, with the sha1 of the text each was read from) and taken from there on every later run, so a run
needs no model. tools/relief_show.py draws the maps, the profiles and a scratch land from the output.

Needs numpy (the envelopes and the solve); Pillow only with --arda.
"""
import argparse
import collections
import hashlib
import heapq
import json
import math
import os
import re
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [os.path.dirname(HERE), HERE]  # the project (the package bake), then tools/
from bake.shared import exit_rule  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.common import log  # noqa: E402
from bake.land import knowledge
from bake.shared import mapxml, vocab  # noqa: E402
import vocab_directions as ways  # noqa: E402

# Every number of the design, by name (docs/current/map-knowledge.md, "The relief reading"); --set name=value changes one for a run.
PARAMS = {
    # Step limits, the bake's (data/world/bake.json, heights): a walked step, between two hill or mountain rooms, on
    # a CLIMB exit; and a way up or down drawn as a ledge: three storeys, two on the trunk.
    "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "ledge_max": 13.8, "trunk_ledge_max": 9.2,
    # FEAT.52 (A, the user 2026-10-16 "Fix the heights!"): a step only the texts' classes explain (SOFT_LEDGES: a valley
    # beside a height, the way onto a peak) is a steep slope of at most `soft_ledge_max`, not a ledge of ledge_max, which
    # stood the peaks on pillars 13.8 over their neighbours; a peak so cut lifts the targets of the rooms round it by
    # half its cut, at most `peak_lift`, halved again for every exit further out, to `peak_lift_reach` exits: the land
    # rises to the peak, and its summit beside it carries the rest (place_cues()).
    "soft_ledge_max": 6.9, "peak_lift": 3.5, "peak_lift_reach": 2,
    # The heightmap as scale: the local low and high envelopes (cells, percentiles) and how much of them enters the
    # floor and the summit level off the trunk, fading in over `share_fade` steps.
    "low_radius": 6, "low_pct": 10, "high_radius": 12, "high_pct": 90, "low_share": 0.5, "high_share": 0.3,
    "share_fade": 6,
    # The heightmap as hint: the rank of a cell within `hint_radius` cells (no opinion under `hint_range` units),
    # its weight for a room whose text is weak or silent, and the blurred difference along an exit that counts.
    "hint_radius": 4, "hint_range": 10.0, "dem_hint": 0.15, "exit_dem_min": 3.0,
    # The zone: the pass level (None: the heightmap at the named pass), how far a trunk room's own text moves it
    # off the tent, how far the water lies under the trail beside it, the summit level over the feet, the least
    # band between floor and summit, the grade of an exit whose text says the way climbs.
    "trail_p": 0.3, "floor_below": 12.0, "pass_level": None, "foot_radius": 3, "foot_pct": 10, "trunk_bump": 15.0, "river_depth": 1.5, "summit_foot": 20.0, "band_min": 12.0,
    "grade_climb": 2.5, "summit_max": None, "tent_power": 1.5, "pass_pct": 90,
    # A foot is pinned at the heightmap's valley level only where the heightmap is of one mind there: its 10th and
    # 90th percentiles within `foot_radius` cells less than `foot_range` apart. A river past its side's crest
    # rises `river_rise` an exit upstream. A room of a trunk path whose own text stands at `crest_p` or higher is
    # that path's crest, a stretch that runs on while the next such room is at most `crest_gap` rooms further.
    "foot_range": 25.0, "river_rise": 0.5, "crest_p": 0.8, "crest_gap": 4,
    # calibrate(): the rounds at most, and what a unit of pass level is taken to give the rooms' 95% level at first.
    "calibrate_rounds": 5, "calibrate_gain": 0.7,
    # The verdict: text at this confidence is explicit; an inferred room's confidence; the terrain's weight.
    "explicit_conf": 0.5, "reading_gap": 0.25, "inferred_conf": 0.15, "terrain_weight": 0.2, "smooth_rounds": 200,
    # A weak text holds its own position against its neighbours' with 0.5 + `weak_hold` x its confidence (a silent
    # room with 0.5); a room whose text says peak at `peak_p` or more is entered by a climb.
    "weak_hold": 6.0, "peak_p": 0.9,
    # The solve: the price of a unit of excess over an exit's limit (dear on the trail, cheap where a ledge or a
    # cliff may stand), the weights of the rises, the rounds.
    "price_road": 60.0, "price_plain": 200.0, "price_cheap": 1.5, "price_most": 200.0, "class_jump": 0.4, "cue_weight": 1.0,
    "plain_rise_weight": 0.15, "rounds": 40, "hinge_soft": 0.15,
    "flow_drop": 0.3, "water_below": 0.6, "up_above": 1.0, "headroom_share": 0.35,
    # The grid cues: how far to look, the heightmap's prominence that counts as agreement, the cue's height.
    "cue_reach": 3, "cue_prominence": 10.0, "cue_share": 0.6, "cue_min": 14.0, "cue_max": 46.0,
    # Flags: the gap in position that counts.
    "flag_gap": 0.4,
    # The seam: the rooms outside the area within so many exits of a room the reading moved take a share of the
    # move, fading to nothing: an exit for every `ring_grade` units of it, `ring_min` at least, `ring_max` at most;
    # a move under `ring_least` asks for no ring.
    "ring_grade": 2.4, "ring_min": 6, "ring_max": 16, "ring_least": 1.0,
    # The margin of cells round the area's rooms the heightmap is kept for.
    "margin": 30,
    # A bridge (is_bridge()) stands at its banks' level: within `bridge_step` of each room its deck's ends lead to,
    # and at least `bridge_clear` (a storey) over the water under it.
    "bridge_step": 1.0, "bridge_clear": 4.6,
    # The tent's climb is shared out among the exits by what each can be walked (1), or evenly as in round 2 (0).
    "grade_by_limit": 1,
}
# What an area needs said: the named pass the spine goes through, and feet beyond the rooms an exit leaves by.
AREA_PARAMS = {
    "misty-block": {
        "spine_via": "mume:7156812",                       # High Pass, the bake's named place
        "spine_from": "mume:8364319", "spine_to": "mume:2255528",   # Trail north of Path to the Mountains; Road to the Old Ford
        "feet_extra": ["mume:1400291", "mume:13645315"],   # Entrance to the Hillmen Village; Ford in the River Bruinen
        # "Not any flatter than now on the general scale": the 95% level and the maximum of the shipped land under
        # the area's rooms as the user saw it on 2026-10-01 (round 1's report), frozen here because the land that
        # ships changes with every bake and may one day be this reading's own. The pass level is lifted from the
        # heightmap's until the rooms' 95% level reaches this one (calibrate()).
        "not_flatter_than": {"p95": 135.0, "max": 158.6},
    },
}

# The hand's sides (relief_hand.json, areas.<name>.sides; hand_side_rows()): the weight of such a bound in the solve
# (over every other bound: a person read the text) and how far inside the bound the solve aims, so that a bound that
# is a term of the solve is met in full. Not in PARAMS: without sides the output is the same bytes.
HAND_SIDE_WEIGHT = 20000.0
HAND_SIDE_INSIDE = 0.1
# A GENERATED side (--sides: the room readings' stated rises, tools/relief_reading_sides.py; `generated` in its row) is
# an ORDER, not a measure: "the upper stands at least so much over the lower". The hand's weight makes a bound that
# is broken once an EQUALITY for good (the solve lets a bound go only when the rooms stand `release` past it, and at
# 20000 nothing pulls that far): right for a cliff a person measured, wrong for 460 orders of half a unit, which
# flattened every climb they lay along to 0.6 a step (2026-10-08: 108 rooms of the crest down by 14 to 48). So a
# generated side has a weight of 2000 (as Pandora's order had, which is gone), is let go as soon as the rooms stand past it, and never unhooks
# the main trail from where the reading without sides stood it.
READING_SIDE_WEIGHT = 2000.0
READING_SIDE_INSIDE = 0.05
READING_SIDE_RELEASE = 0.002
LADDER_LEAST = 2.3              # half a storey: a way up a side stands this far apart is listed as a climb (exit_table())
# The price of a unit of excess on an exit the hand's sides tore (walked without them, over its limit with them;
# read_area(), `hand_walked`; main() finds them): such an exit stays walked, the rooms move instead.
HAND_WALKED_PRICE = 5000.0

ENCLOSED = set(vocab.terrain("enclosed"))
WATERY = set(vocab.terrain("water"))
ROUGH = {"HILLS", "MOUNTAINS"}
LETTER = ways.letters()
STEP = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0), "ne": (1, 1), "nw": (-1, 1), "se": (1, -1), "sw": (-1, -1)}
OPPOSITE = ways.opposite(letters=True)


def sha1_text(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()


def sha1_file(path):
    digest = hashlib.sha1()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


# --- The map -----------------------------------------------------------------------------------------------------

def load_map(path):
    """MMapper's rooms by map id: what tools/pandora_survey.load_mmapper() reads (so the overlay keys of
    tools/pandora_match.py can be made from it), and the light and sun-death flags."""
    rooms = {}
    for r in mapxml.rooms_of(path):
        exits, targets, flags = {}, {}, {}
        for e in r.exits:
            d = LETTER.get(e.dir, "?")
            found = [int(v) for v in e.to if (v or "").strip().isdigit()]
            exits[d] = found[0] if found else None
            targets[d] = found
            flags[d] = {(f or "").strip() for f in e.flags}
        rooms[int(r.id)] = dict(
            name=r.name, desc=r.desc, area=r.area, server=r.server, terrain=r.terrain,
            x=r.x, y=r.y, z=r.z, ex=exits, exs=targets, xf=flags, light=r.light, sundeath=r.sundeath)
    return rooms


def exits_of(room):
    """(letter, target, flags) of every exit that leads to one definite room."""
    for letter, targets in room["exs"].items():
        flags = room["xf"].get(letter, ())
        if letter not in OPPOSITE or "RANDOM" in flags or not exit_rule.is_exit(flags) or len(targets) != 1:
            continue
        yield letter, targets[0], flags


def main_body(rooms, cut=10):
    """The bake's main body (world_bake.main_body()): the largest group joined by exits shorter than `cut` cells."""
    links = collections.defaultdict(set)
    for i, room in rooms.items():
        for letter, targets in room["exs"].items():
            if letter not in OPPOSITE:
                continue
            for j in targets:
                other = rooms.get(j)
                if other is None or j == i:
                    continue
                if abs(other["x"] - room["x"]) + abs(other["y"] - room["y"]) + abs(other["z"] - room["z"]) < cut:
                    links[i].add(j)
                    links[j].add(i)
    seen, best = set(), set()
    for start in rooms:
        if start in seen:
            continue
        group, queue = {start}, [start]
        seen.add(start)
        while queue:
            for j in links[queue.pop()]:
                if j not in seen:
                    seen.add(j)
                    group.add(j)
                    queue.append(j)
        if len(group) > len(best):
            best = group
    return best


def find_mazes(rooms, candidates):
    """Groups of rooms of one name, joined to each other, at least 4, in which a third or more of the compass exits
    are twisted: lead to the room itself or to a room that does not lie that way on the grid."""
    seen, mazes = set(), []
    for start in sorted(candidates):
        if start in seen:
            continue
        name = re.sub(r"[^a-z]", "", rooms[start]["name"].lower())
        group, queue = [start], [start]
        seen.add(start)
        while queue:
            i = queue.pop()
            for letter, targets in rooms[i]["exs"].items():
                for j in targets:
                    if j in candidates and j not in seen and re.sub(r"[^a-z]", "", rooms[j]["name"].lower()) == name:
                        seen.add(j)
                        group.append(j)
                        queue.append(j)
        if len(group) < 4:
            continue
        twisted = total = 0
        for i in group:
            for letter, targets in rooms[i]["exs"].items():
                if letter not in STEP:
                    continue
                for j in targets:
                    if j not in rooms:
                        continue
                    total += 1
                    dx, dy = rooms[j]["x"] - rooms[i]["x"], rooms[j]["y"] - rooms[i]["y"]
                    if j == i or dx * STEP[letter][0] + dy * STEP[letter][1] <= 0:
                        twisted += 1
        if total and twisted * 3 >= total:
            mazes.append(sorted(group))
    return mazes


def classify(rooms, mask, in_space=None, body=None):
    """Which rooms of the mask are read. Returns (main: set, excluded: {id: reason}, mazes: [[ids]]).
    `in_space`: the ids the client holds in a local space; `body`: the map's main body, used when no space list
    is given. The reasons, in order: enclosed, level, space, detached; a maze is main but one place."""
    excluded = {}
    for i in mask:
        room = rooms[i]
        if room["terrain"] in ENCLOSED:
            excluded[i] = "enclosed"
        elif room["z"] != 0:
            excluded[i] = "level"
        elif in_space is not None and i in in_space:
            excluded[i] = "space"
        elif in_space is None and body is not None and i not in body:
            excluded[i] = "detached"
    main = set(mask) - set(excluded)
    return main, excluded, find_mazes(rooms, main)


# --- The text reading ----------------------------------------------------------------------------------------------
#
# No cue is read alone: the name and every clause of the description are weighed together, each landform word in
# its frame (`self`: where the room is; `below`: something lies below it, so it is high; `above`: something stands
# over it, so it is low), and a clause that names a direction speaks of the land beside the room.

DIR_WORD = {"north": "n", "south": "s", "east": "e", "west": "w", "northeast": "ne", "northwest": "nw",
            "southeast": "se", "southwest": "sw"}
_D = r"(?:north|south)[- ]?(?:east|west)|north|south|east|west"
DIR_RE = re.compile(r"\b(%s)(?:ern|wards?|erly)?\b" % _D, re.I)
DIR_LIST = re.compile(r"\b((?:%s)(?:ern|wards?|erly)?)((?:\s*(?:,\s*and|,\s*or|,|/|-|and|or|to)\s*(?:the\s+)?(?:%s)(?:ern|wards?|erly)?)+)\b" % (_D, _D), re.I)
FAR = re.compile(r"\b(?:distance|distant|horizon|far away|far off|far to the|faraway|miles|leagues|beyond|far in the|further away)\b", re.I)
SPLIT = re.compile(r"\s*(?:[;:]|,\s*(?:while|but|and|or|whereas|where|which|though|although|yet|so)\b|,|\bwhile\b|\bbut\b|\bwhereas\b| -- | - )\s*", re.I)
HIGH_NOUN = (r"(?:peaks?(?! (?:out|through|over|at)\b)|summits?|mountain[- ]?tops?|mountains?(?:[- ]range|side)?|cliffs?(?:[- ]?(?:face|wall|tops?))?|rock ?(?:wall|face)"
             r"|walls? of (?:rock|stone)|ridges?|crests?|heights|hill(?:s|tops?)?|pillar|spur|range|wall)")
LOW_NOUN = (r"(?:valleys?|vale|dell|river(?:[- ]?(?:bed|bank|valley))?|stream|brook|lake|pool|pond|gorge|ravine|canyon|gully|gulch"
            r"|chasm|abyss|plains?|plateau|lowlands?|flatlands?|marsh(?:es)?|swamp|ford|pit|hollow|depression|basin)")
UP = (r"(?:climb\w*|ascend\w*|rises?|rising|uphill|upwards?|leads? (?:\w+ ){0,2}up|lead(?:s|ing) up|go(?:es|ing)? (?:\w+ )?up"
      r"|winds? (?:its way )?up|slop(?:es?|ing) (?:\w+ )?up\w*|higher|steepens)")
DOWN = (r"(?:descend\w*|downhill|downwards?|leads? (?:\w+ ){0,2}down|lead(?:s|ing) down|go(?:es|ing)? (?:\w+ )?down"
        r"|slop(?:es?|ing) (?:\w+ )?down\w*|drops?|dropping|falls? away|dip(?:s|ping)?|sinks?|lower)")
TOWER = (r"(?:tower\w*|loom\w*|rear\w*|soar\w*|ris(?:e|es|ing) (?:up|high|sharply|steeply|majestically|ominously|suddenly|rapidly)"
         r"|high above|far above|overhead|blocks?|sheer)")
RISE_RE = re.compile(r"\b%s\b" % UP, re.I)
FALL_RE = re.compile(r"\b%s\b" % DOWN, re.I)
HIGH_RE = re.compile(r"\b%s\b" % HIGH_NOUN, re.I)
LOW_RE = re.compile(r"\b%s\b" % LOW_NOUN, re.I)
TOWER_RE = re.compile(r"\b%s\b" % TOWER, re.I)
BELOW_RE = re.compile(r"\b(?:below|beneath|overlook\w*|down (?:to|into|in|on)|bottom|far down)\b", re.I)
NEG_RE = re.compile(r"\b(?:no|not|cannot|can't|impossible|never|unable|without|nor)\b", re.I)
# What goes up or down in a `rise` or `fall`: the way itself or the walker, never a landform ("green hills rise to
# the west" is something high standing there, not the way climbing).
WAY_RE = re.compile(r"\b(?:path|trail|road|track|way|ground|route|pass|stairs?|steps|you can|you could|you will have to|you must"
                    r"|climb\w*|scrambl\w*|ascent|descent|descend\w*)\b", re.I)
# A clause whose direction is not a look that way (round 2's sense check of the readings, docs/current/map-knowledge.md, "The relief reading"):
# "the western side of the mountain", "the northern branch of the river" name a part of the room's own landform;
# "north of a huge mountain" puts the mountain the other way; "from the east to the west" is a course.
OWN_PART_RE = re.compile(r"\b(?:%s)(?:ern|erly)? (?:and \w+ )?(?:side|end|edge|part|portion|face|flank|slopes?|bank|branch|shore|tip|half|rim)\b" % _D, re.I)
ELSEWHERE_RE = re.compile(r"(?<!to the )\b(?:%s) of (?:a|an|the|this|these|those)\b|\bfrom the (?:%s) to the\b" % (_D, _D), re.I)
# The room's own landform going on that way at its own level: "explore the ridge further to the east", "the valley
# continues north and south", "a plateau that heads further west".
GOES_ON_RE = re.compile(r"\b(?:continu\w*|further|stretch\w*|extends?|heads|turns|runs|bends?|bending|leads?|winds?)\b", re.I)
# The ground gives way: with a cliff or a wall in the clause the room is on top of it, and the land that way is low.
TRACK_RE = re.compile(r"\b(?:trail|path|road|track)\b", re.I)
DROP_RE = re.compile(r"\b(?:drops?|long fall|fall(?:s|ing)? (?:away|down)|down the|precipitous|eroded|ends abruptly|abyss|chasm)\b", re.I)
STEEP_RE = re.compile(r"\b(?:cliff\w*|steep\w*|scrambl\w*|sheer|precipice|ledge|vertical|climb\w*)\b", re.I)
SELF_RE = re.compile(r"\b(?:you are|you stand|you have|you find yourself|you walk|here|this)\b", re.I)

# (class, p, weight, regex) on the room's NAME; the first that matches is the name's cue.
NAME_RULES = [(c, p, w, re.compile(rx, re.I)) for c, p, w, rx in [
    ("ridge", 0.88, 3.0, r"near the top|almost at the top|close to the top|below the summit|beside a peak|under(?:neath)? the (?:ridge|summit|peak)"),
    ("foot", 0.2, 3.0, r"foot of|base of|bottom of (?:a|the) (?:cliff|mountain|hill)|under (?:the|a) cliffs?|beneath the|at the base|before a cliff|near the cliffs"),
    ("river", 0.0, 3.0, r"bottom of (?:a|the) waterfall|\b(?:river|tributary|stream|ford|rapids|cascades|brook)\b(?! valley)|branch of the|\blake\b|whitewater"),
    ("shoulder", 0.7, 3.0, r"above (?:a|the) (?:valley|waterfall|canyon|rapids|path|trail|burned)"),
    ("valley", 0.04, 3.0, r"valley floor|bottom of the valley|deep (?:valley|ravine|gully)|deepest"),
    ("valley", 0.1, 3.0, r"\b(?:valley|vale|dell|ravine|gully|gulch|canyon|gorge|depression|hollow|dip|pit|crevice|streambed|riverbed|cleft|niche)\b"),
    ("peak", 1.0, 3.0, r"\b(?:summit|peak|mountain top|eyrie|pinnacle)\b|top of (?:a|the)|on top of|\batop\b|at the top|\btop of\b"),
    ("ridge", 0.82, 3.0, r"\b(?:ridge|crest|spur)\b|on the edge|edge of the (?:plateau|cliff)|end of the cliff|on a cliff"),
    ("pass", 0.3, 2.5, r"\b(?:pass|gap|saddle|way-meet)\b"),
    ("shoulder", 0.7, 3.0, r"\b(?:plateau|heights|ledge|terrace|overlook|promontory|overhang|outcropping|perch|landing|watch)\b|\bhigh\b"),
    ("slope", 0.5, 2.5, r"mountainside|\bslope\b|side of (?:a|the) mountain|incline|climb|steep|up the mountain|part way|trail up|rising|leading upwards|rock face|cliff"),
    ("foot", 0.3, 2.5, r"foothills|entering the|edge of the misty|into the misty|path to the mountain"),
    ("foot", 0.33, 2.0, r"\b(?:hills?|hillock|knoll|mound)\b"),
    ("valley", 0.15, 2.0, r"\b(?:plains?|steppes|marches|flats|swamp|marsh|moor|battlefield|village)\b"),
]]

# (class, role, p, weight, regex) on a clause of the description; every rule that matches a clause is a cue.
CLAUSE_RULES = [(c, r, p, w, re.compile(rx, re.I)) for c, r, p, w, rx in [
    ("peak", "self", 1.0, 2.5, r"(?:on|atop|at|reached|upon) (?:the |this |a )?(?:very )?(?:top|summit|peak|crest|apex)\b|top of (?:this|the|a|one of) (?:\w+ )?(?:mountain|peak|hill|world)|standing atop|from this peak|this peak\b|on top of|atop one of"),
    ("ridge", "self", 0.82, 2.0, r"(?:on|along|following|reached) (?:a|the|this|one of the) (?:\w+ ){0,3}(?:ridges?|crest|spur)\b|this (?:\w+ )?ridge\b"),
    ("shoulder", "self", 0.72, 2.0, r"(?:on|upon|atop) (?:a|the|this) (?:\w+ ){0,2}(?:plateau|ledge|terrace|shelf|outcropping|promontory)|this (?:\w+ )?(?:plateau|ledge|terrace|rock shelf)\b|high (?:up )?(?:in|on|among|upon) (?:the|these|this|a) (?:\w+ )?mountain|at this height|these (?:terrible )?heights"),
    ("valley", "self", 0.04, 2.5, r"valley (?:floor|bottom)|(?:bottom|floor|deepest part|lowest point|middle|centre|center) of (?:the|this|a) (?:\w+ )?(?:valley|ravine|canyon|gully|gorge|vale)|lowest point"),
    ("valley", "self", 0.1, 2.0, r"(?:in|inside|into|through|entered?|within) (?:a|an|the|this) (?:\w+[ -]){0,3}(?:valley|vale|ravine|gully|gorge|canyon|dell|hollow|depression|gulch)\b|this (?:\w+[ -]){0,2}(?:valley|vale|ravine|gully|gorge|canyon|dell)\b|the (?:valley|canyon|ravine|gully|gorge) (?:is|here|continues|ends|bends|curves|starts|runs)"),
    ("valley", "self", 0.08, 1.5, r"(?:bank|edge|side|level|elevation) (?:of|as) (?:a|the) (?:river|stream|lake)|river'?s (?:bank|edge)|along(?:side)? (?:a|the) (?:river|stream)|beside the (?:river|stream|lake)|by the (?:river|stream)"),
    ("foot", "self", 0.2, 2.0, r"(?:at|near|along|reached|by) the (?:foot|base|feet) of|foot of (?:a|the|this)|base of (?:a|the|these|this)"),
    ("foot", "self", 0.3, 1.5, r"foothills|lower part|lower slopes|begin(?:s|ning)? to (?:climb|rise)|starts? to (?:climb|rise|slope up)"),
    ("shoulder", "below", 0.8, 2.0, r"(?:far|hundreds? of \w+|several hundreds? (?:of )?\w+|high|way|deep) (?:below|beneath)|dizzy\w*|fall to your death|sheer drop|precipice"),
    ("shoulder", "below", 0.68, 1.5, r"\b(?:below|beneath) (?:you|here|this)|(?:the|a) (?:\w+ ){0,3}below\b|overlook(?:s|ing)\b|commanding view|(?:excellent|magnificent|great|perfect|clear|good|better) (?:view|vantage)|look(?:ing)? down|see down|panorama"),
    ("foot", "above", 0.15, 2.0, r"(?:far|high|way) above(?: you| your head| here)?|tower\w* (?:high |far |up )?(?:above|over) (?:you|your)|on all sides|on (?:both|every|either) sides?|all around|encircl\w*|surround(?:ed|s|ing)? (?:you |it |this |the valley )?(?:completely )?(?:by |with )?(?:\w+ ){0,2}(?:mountains?|peaks?|cliffs?|walls?|hilltops)|in the shadow of|no matter which"),
    ("foot", "above", 0.3, 1.2, r"\babove you\b|loom\w*|tower\w*|rear\w* high|rise (?:up )?(?:high|sharply|steeply|majestically|ominously|suddenly)|cliff (?:wall )?(?:blocks|keeps|prevents)|walls? (?:of|rise)"),
    ("slope", "slope", 0.5, 1.0, r"mountain[- ]?side|side of (?:the|a|this) mountain|\bslopes?\b|steep|climb\w*|ascend\w*|scrambl\w*|part ?way|half ?way|uphill"),
]]
# Where a terrain usually stands between the floor and the summit: a weak prior, and the zone's expectation.
TERRAIN_P = {"WATER": 0.0, "SHALLOW": 0.02, "RAPIDS": 0.02, "FIELD": 0.2, "ROAD": 0.25, "BRUSH": 0.25, "FOREST": 0.3,
             "HILLS": 0.4, "MOUNTAINS": 0.55}
CLASS_BANDS = [(0.15, "valley"), (0.33, "foot"), (0.6, "slope"), (0.78, "shoulder"), (0.9, "ridge"), (2.0, "peak")]
CLASSES = ("river", "valley", "foot", "pass", "slope", "shoulder", "ridge", "peak")


# A room that IS a bridge, by its name: "A Sloping Bridge", "On a Creaking Bridge", "Bridge over the Bruinen"; not a
# room named after one beside it ("North of the Bridge", "Under the Bridge"), and not water (a river room drawn as a
# bridge is the client's deck over its own water, and stands as the river does).
BRIDGE_RE = re.compile(r"\b(?:foot|draw)?bridge\b", re.I)
NOT_THE_BRIDGE_RE = re.compile(r"\b(?:north|south|east|west|of|under|underneath|beneath|below|near|by|beside|before|behind|"
                               r"to|towards?|end|foot|view)\b", re.I)


def is_bridge(name, terrain):
    """Whether the room is a bridge's deck: it stands at its banks' level, and what its text says lies "below" is
    the water, not the room's place between the valley floor and the summit."""
    found = BRIDGE_RE.search(name)
    return bool(found) and terrain not in WATERY and terrain not in ENCLOSED and not NOT_THE_BRIDGE_RE.search(name[:found.start()])


def band(p):
    for limit, name in CLASS_BANDS:
        if p < limit:
            return name
    return "peak"


def sentences_of(text):
    return [s.strip() for s in re.split(r"(?<=[.!?])\s+", " ".join(text.split())) if s.strip()]


def dirs_in(text):
    found = []
    for m in DIR_RE.finditer(text):
        d = DIR_WORD[re.sub(r"[- ]", "", m.group(1).lower())]
        if d not in found:
            found.append(d)
    return found


def clauses_of(sentence):
    """A sentence cut into clauses, a list of directions kept whole ("west, north, and east")."""
    held = []

    def hold(m):
        held.append(m.group(0))
        return "\x00%d\x00" % (len(held) - 1)

    parts = [p for p in SPLIT.split(DIR_LIST.sub(hold, sentence)) if p and p.strip()]
    return [re.sub(r"\x00(\d+)\x00", lambda m: held[int(m.group(1))], p).strip() for p in parts]


def directional(clause, where, far, sentence, by="room_desc", own=""):
    """The cues a clause with directions `where` gives of the land that way: rise / fall (the way goes up or down),
    high (a peak, a cliff, mountains stand there), low (a valley, a river, a plain lies there). `own`: the room's
    name, by which a landform that merely goes on that way is told as the room's own."""
    if ELSEWHERE_RE.search(clause):
        return []
    up, down = bool(RISE_RE.search(clause)), bool(FALL_RE.search(clause))
    high, low = bool(HIGH_RE.search(clause)), bool(LOW_RE.search(clause))
    tower, below = bool(TOWER_RE.search(clause)), bool(BELOW_RE.search(clause))
    drop = bool(DROP_RE.search(clause))
    kinds = []
    if up != down and not NEG_RE.search(clause):
        # The way itself, or the walker, must be what rises: named before the verb ("green hills rise to the west
        # of the road" has the hills rising).
        verb = (RISE_RE if up else FALL_RE).search(clause)
        if WAY_RE.search(clause[:verb.end()]):
            kinds.append(("rise" if up else "fall", 1.0))
    goes_on = False
    if GOES_ON_RE.search(clause) and not tower and not below and not drop:
        named = own.lower()
        goes_on = bool(TRACK_RE.search(clause)) or any(m.group(0).lower()[:4] in named for rx in (HIGH_RE, LOW_RE) for m in rx.finditer(clause))
    if OWN_PART_RE.search(clause) or goes_on:
        pass                                    # the room's own landform, or the trail's course: nothing stands that way
    elif low and below:
        kinds.append(("low", 1.0))
    elif high and (drop or (below and not tower and not up)):
        kinds.append(("low", 0.6))              # on top of the cliff: "the road ends abruptly at a sheer cliff"
    elif high and (tower or up or not low):
        kinds.append(("high", 1.0 if tower else 0.6))
    elif low and not high:
        kinds.append(("low", 0.6))
    steep = bool(STEEP_RE.search(clause))
    return [{"dir": d, "kind": kind, "far": far, "strength": strength, "steep": steep, "by": by, "evidence": sentence}
            for kind, strength in kinds for d in where]


def read_room(name, desc, terrain):
    """One room's reading from its whole text: {p, class, conf, explicit, evidence, cues, dirs}; p None when
    nothing is said. `cues`: what was weighed for the position; `dirs`: the directional cues."""
    cues, dirs = [], []
    water = terrain in WATERY
    for cls, p, w, rx in NAME_RULES:
        if rx.search(name):
            if cls == "river" and not water:
                cls, p = "valley", 0.06         # "A Trail along a River": the bank, not the water
            cues.append({"src": "name", "role": "self", "class": cls, "p": p, "w": w, "evidence": name})
            break
    for sentence in sentences_of(desc):
        parts = clauses_of(sentence)
        for clause in parts:
            where = dirs_in(clause)
            far = bool(FAR.search(clause)) or (len(parts) == 1 and bool(FAR.search(sentence)))
            if where:
                dirs.extend(directional(clause, where, far, sentence, own=name))
            for cls, role, p, w, rx in CLAUSE_RULES:
                if not rx.search(clause):
                    continue
                if far and role != "self":
                    continue                    # a sight far off says nothing of where the room stands
                weight = w
                if where and role in ("above", "slope"):
                    weight *= 0.4               # a wall on one side does not make the room low
                if where and role == "self" and not SELF_RE.search(clause):
                    continue                    # "a valley opens to the south": not the room's own place
                if role == "slope" and NEG_RE.search(clause):
                    continue
                cues.append({"src": "desc", "role": role, "class": cls, "p": p, "w": weight, "evidence": sentence})
    said = sum(c["w"] for c in cues)
    prior = TERRAIN_P.get(terrain, 0.4)
    if water:
        best = cues[0] if cues and cues[0]["src"] == "name" else None
        return {"p": 0.0 if terrain == "WATER" else 0.02, "class": "river", "conf": 0.9, "explicit": True, "spread": 0.0,
                "evidence": best["evidence"] if best else terrain, "cues": cues, "dirs": dirs}
    if not cues:
        return {"p": None, "class": None, "conf": 0.0, "explicit": False, "spread": 0.0, "evidence": "", "cues": [], "dirs": dirs}
    total = said + 0.4
    p = (sum(c["w"] * c["p"] for c in cues) + 0.4 * prior) / total
    spread = (sum(c["w"] * (c["p"] - p) ** 2 for c in cues) / said) ** 0.5
    conf = min(1.0, said / 5.0) * max(0.25, 1.0 - 1.6 * spread)
    best = max(cues, key=lambda c: (c["w"], c["src"] == "name"))
    cls = best["class"] if abs(best["p"] - p) < 0.2 else band(p)
    explicit = any(c["src"] == "name" or (c["role"] == "self" and c["w"] >= 2.0) for c in cues)
    return {"p": round(p, 3), "class": cls, "conf": round(conf, 3), "explicit": explicit, "spread": round(spread, 3),
            "evidence": best["evidence"], "cues": cues, "dirs": dirs}


def read_exit_text(text, letter):
    """The cues of an exit's own description (data/world/exits.json, `look <dir>`), read with the direction given:
    the same clause reader, every cue on that exit, `by: "exit_desc"`. The slot later collections fill."""
    cues = []
    for sentence in sentences_of(text):
        for clause in clauses_of(sentence):
            cues.extend(directional(clause, [letter], bool(FAR.search(clause)), sentence, by="exit_desc"))
    return cues


# --- The heightmap -------------------------------------------------------------------------------------------------

class Heightmap:
    """Heights by cell over a box: `cells[row][col]`, row 0 the north row `north`, column 0 the west column `west`.
    `texels` (optional): the same at `per` texels a cell, for the land."""

    def __init__(self, cells, west, north, texels=None, per=2):
        self.cells = np.asarray(cells, dtype=np.float64)
        self.west, self.north = int(west), int(north)
        self.texels, self.per = texels, per
        self._cache = {}

    def inside(self, x, y):
        return 0 <= self.north - y < self.cells.shape[0] and 0 <= x - self.west < self.cells.shape[1]

    def at(self, x, y, grid=None):
        grid = self.cells if grid is None else grid
        row = min(max(self.north - y, 0), grid.shape[0] - 1)
        col = min(max(x - self.west, 0), grid.shape[1] - 1)
        return float(grid[row, col])

    def env(self, radius, pct):
        """A percentile of the heightmap within `radius` cells of every cell (a disc): the local low envelope for
        a low percentile (the valley floors' level), the high envelope for a high one (the ridges' and summits')."""
        key = ("env", radius, pct)
        if key not in self._cache:
            self._cache[key] = disc_percentile(self.cells, radius, pct)
        return self._cache[key]

    def blur(self, sigma=1.0):
        key = ("blur", sigma)
        if key not in self._cache:
            self._cache[key] = gaussian(self.cells, sigma)
        return self._cache[key]

    def hint(self, x, y, radius, least):
        """Where the cell stands in the heightmap's own local range: (rank 0..1 or None for no opinion, low, high)."""
        low, high = self.at(x, y, self.env(radius, 0)), self.at(x, y, self.env(radius, 100))
        if high - low < least:
            return None, low, high
        return (self.at(x, y) - low) / (high - low), low, high

    def aspect(self, x, y):
        """The way the blurred heightmap falls from the cell, one of eight, or "" where it is level."""
        grid = self.blur(1.0)
        gx = self.at(x + 1, y, grid) - self.at(x - 1, y, grid)
        gy = self.at(x, y + 1, grid) - self.at(x, y - 1, grid)
        if math.hypot(gx, gy) < 2.0:
            return ""
        angle = math.atan2(-gy, -gx)
        return ["e", "ne", "n", "nw", "w", "sw", "s", "se"][int(round(angle / (math.pi / 4))) % 8]


def disc_percentile(grid, radius, pct):
    """The `pct` percentile of `grid` within a disc of `radius` cells round each cell, the edges held."""
    radius = int(radius)
    if radius <= 0:
        return np.array(grid, dtype=np.float64)
    padded = np.pad(grid, radius, mode="edge")
    windows = np.lib.stride_tricks.sliding_window_view(padded, (2 * radius + 1, 2 * radius + 1))
    yy, xx = np.mgrid[-radius:radius + 1, -radius:radius + 1]
    disc = (xx * xx + yy * yy) <= radius * radius
    return np.percentile(windows[:, :, disc], pct, axis=2)


def gaussian(grid, sigma):
    if sigma <= 0:
        return np.array(grid, dtype=np.float64)
    radius = max(1, int(math.ceil(3 * sigma)))
    kernel = np.exp(-0.5 * (np.arange(-radius, radius + 1) / sigma) ** 2)
    kernel /= kernel.sum()
    padded = np.pad(grid, radius, mode="edge")
    rows = np.apply_along_axis(lambda v: np.convolve(v, kernel, mode="valid"), 1, padded)
    return np.apply_along_axis(lambda v: np.convolve(v, kernel, mode="valid"), 0, rows)


def bake_heightmap(map_path, arda, spaces_path, recipe_path, found_path=None, allow_stale=False):
    """The bake's heightmap over its whole box, in world units at its texels: the Arda stage the bake runs (arda_cache.prepared(), through
    the same spaces, found.json and positions as bake.land.read_stage()), its `level` through the height curve (arda.heights_of())."""
    import world_bake as wb
    from bake.land import arda_cache
    from bake.land.arda import heights_of
    with open(recipe_path) as handle:
        recipe = json.load(handle)
    rooms = wb.read_map(map_path)
    spaces, positions, rects = wb.client_spaces(map_path, spaces_path, rooms, found_path or wb.FOUND_PATH, allow_stale, {})
    wb.apply_positions(rooms, positions)
    wb.apply_rects(rooms, rects)
    # The bake's own warp: the coast family (bake.json `coast`) is fitted to the heightmap too.
    cells = wb.mmapper_cells(rooms)
    fitted = wb.with_stand_cells(wb.with_summit_cells(recipe, wb.read_hand_summits(), wb.horns.read_hand_horns()), cells, spaces)
    prepared, _ = arda_cache.prepared(cells, fitted, os.path.join(arda, recipe["sources"]["dem"]["path"]),
                                      os.path.join(arda, recipe["sources"]["gis"]["path"]), margin=24)
    return heights_of(prepared["level"], recipe).astype(np.float32), recipe["box"], recipe["heights"]["texels_per_room"]


def bake_channel(map_path, spaces_path, recipe_path):
    """The bake's channel over the whole map (world_bake.channel_flows(), imported read-only), as [(upstream room,
    downstream room)] by map id: MMapper's FLOW exits and the unflagged water the bake joins to them, between the
    rooms the bake stands on the land (level 0, the map's main body, no room of a client's space)."""
    import world_bake as wb
    with open(recipe_path) as handle:
        recipe = json.load(handle)
    rooms = wb.read_map(map_path)
    spaces, positions, rects = wb.client_spaces(map_path, spaces_path, rooms) if spaces_path else (None, {}, {})
    wb.apply_positions(rooms, positions)
    wb.apply_rects(rooms, rects)
    body, _ = wb.main_body(rooms, recipe["heights"]["displaced_cut"])
    left_out = set()
    for space in (spaces or {}).values():
        left_out |= space["rooms"]
    ids = [i for i, room in rooms.items() if room["z"] == 0 and i in body and i not in left_out]
    return [(int(up), int(lower)) for up, lower in wb.channel_flows(rooms, ids, recipe["heights"])]


def read_land(world_dir):
    """The shipped land (height.bin beside world.json) at its texels, and its box."""
    from bake.shared.world_io import read_coarse
    with open(os.path.join(world_dir, "world.json")) as handle:
        world = json.load(handle)
    grid = read_coarse(world_dir, world).astype(np.float32)
    return grid, world["box"], world["height"]["texels_per_room"]


def crop_cells(texel_grid, box, per, west, east, south, north):
    """A texel grid of the bake's box cut to cells west..east, south..north: (cells: the mean of each cell's
    texels, texels: the cut itself)."""
    i0, j0 = (west - box["west"]) * per, (box["north"] - north) * per
    cut = np.array(texel_grid[j0:j0 + (north - south + 1) * per, i0:i0 + (east - west + 1) * per], dtype=np.float64)
    cells = cut.reshape(north - south + 1, per, east - west + 1, per).mean(axis=(1, 3))
    return cells, cut


# --- The graph of the main rooms -------------------------------------------------------------------------------------

class Graph:
    """The main rooms as nodes (a maze is one node) and the exits between them as edges.
    edge: {a, b, dirs: {(from node, letter)}, flags, up (the node an up/down exit says is higher, or None),
    via (True when the two are joined only through excluded rooms)}."""

    def __init__(self, rooms, main, mazes, mask=None):
        self.rooms = rooms
        self.node_of = {i: i for i in main}
        self.members = {i: [i] for i in main}
        for group in mazes:
            head = group[0]
            self.members[head] = list(group)
            for i in group:
                self.node_of[i] = head
                if i != head:
                    self.members.pop(i, None)
        self.nodes = sorted(self.members)
        self.edges = {}
        self.is_rough = {}
        self.near = collections.defaultdict(list)
        for i in sorted(main):
            a = self.node_of[i]
            for letter, j, flags in exits_of(rooms[i]):
                if j not in self.node_of or self.node_of[j] == a:
                    continue
                b = self.node_of[j]
                key = (a, b) if a < b else (b, a)
                edge = self.edges.get(key)
                if edge is None:
                    edge = self.edges[key] = {"a": key[0], "b": key[1], "dirs": {}, "flags": set(), "up": None, "via": False,
                                              "flow": None}
                    self.near[a].append((b, edge))
                    self.near[b].append((a, edge))
                edge["dirs"][(a, letter)] = (i, j)
                edge["flags"] |= set(flags)
                if letter == "u":
                    edge["up"] = b
                elif letter == "d":
                    edge["up"] = a
                if "FLOW" in flags:
                    edge["flow"] = (a, b)       # the water runs from a to b
        if mask is not None:
            self.bridge(mask)
        self.decks = self.find_decks()

    def find_decks(self):
        """The bridges: {node: {"banks": the dry rooms its level exits lead to, "under": the water under it}}. The
        water under a bridge is what its ways down come to (within three of them: "a small ledge along the western
        cliff below the bridge") and the water in the cells round its own: the river it spans. The exits to its
        banks are marked `deck`: walked, level, never a ledge."""
        wet = {}
        for n in self.nodes:
            if self.water(n) and len(self.members[n]) == 1:
                wet[(self.rooms[n]["x"], self.rooms[n]["y"])] = n
        decks = {}
        for n in self.nodes:
            room = self.rooms[n]
            if len(self.members[n]) != 1 or not is_bridge(room["name"], room["terrain"]):
                continue
            banks = []
            for m, edge in self.near[n]:
                if edge["up"] is None and not edge["via"] and not self.water(m):
                    edge["deck"] = True
                    banks.append(m)
            under = {wet[(room["x"] + dx, room["y"] + dy)] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                     if (room["x"] + dx, room["y"] + dy) in wet}
            frontier, seen = [n], {n}
            for _ in range(3):
                reached = []
                for a in frontier:
                    for m, edge in self.near[a]:
                        if edge["up"] == a and m not in seen:
                            seen.add(m)
                            if self.water(m):
                                under.add(m)
                            else:
                                reached.append(m)
                frontier = reached
            decks[n] = {"banks": sorted(banks), "under": sorted(under)}
        return decks

    def bridge(self, mask):
        """Main rooms no walk through main rooms joins to the rest hang behind excluded rooms (a cave): each such
        group gets one edge to the nearest main room through them, marked `via`."""
        groups = self.components()
        if len(groups) < 2:
            return
        largest = max(groups, key=len)
        reached = set(largest)
        for group in sorted((g for g in groups if g is not largest), key=lambda g: g[0]):
            start = {i for n in group for i in self.members[n]}
            seen, queue, found = set(start), [(i, i) for i in sorted(start)], None
            head = 0
            while head < len(queue) and found is None:
                i, origin = queue[head]
                head += 1
                for letter, j, _ in exits_of(self.rooms[i]):
                    if j in seen or j not in mask:
                        continue
                    seen.add(j)
                    if j in self.node_of and self.node_of[j] in reached:
                        found = (self.node_of[origin], self.node_of[j])
                        break
                    if j not in self.node_of:
                        queue.append((j, origin))
            if found:
                a, b = found
                key = (a, b) if a < b else (b, a)
                edge = self.edges[key] = {"a": key[0], "b": key[1], "dirs": {}, "flags": set(), "up": None, "via": True, "flow": None}
                self.near[a].append((b, edge))
                self.near[b].append((a, edge))
                reached |= set(group)

    def components(self):
        seen, groups = set(), []
        for n in self.nodes:
            if n in seen:
                continue
            group, queue = [n], [n]
            seen.add(n)
            while queue:
                for m, _ in self.near[queue.pop()]:
                    if m not in seen:
                        seen.add(m)
                        group.append(m)
                        queue.append(m)
            groups.append(sorted(group))
        return groups

    def terrain(self, n):
        return self.rooms[n]["terrain"]

    def water(self, n):
        return self.rooms[n]["terrain"] in WATERY

    def vertical(self, edge):
        return edge["up"] is not None

    def rough(self, n):
        """Hill or mountain ground, where a walked step is steeper: the terrain says so, or the room is a ROAD
        through them -- every room beside it that is neither road nor water is hill or mountain ("Road through the
        Lower Pass": the terrain names the surface, not the slope)."""
        if n not in self.is_rough:
            terrain = self.terrain(n)
            found = terrain in ROUGH
            if terrain == "ROAD":
                beside = [self.terrain(m) for m, _ in self.near[n] if self.terrain(m) != "ROAD" and not self.water(m)]
                if not beside:      # a road between roads: as the roads it runs between, two rooms on at most
                    beside = [self.terrain(k) for m, _ in self.near[n] for k, _ in self.near[m] if self.terrain(k) != "ROAD" and not self.water(k)]
                found = bool(beside) and all(t in ROUGH for t in beside)
            self.is_rough[n] = found
        return self.is_rough[n]

    def limit(self, edge, params):
        """The most a step along the exit may rise or fall without being a climb: the bake's walking limits. (A way
        up or down may be a ledge of more, at a low price: read_area().)"""
        if edge.get("deck"):
            return params["bridge_step"]            # a bridge meets its banks level
        if "CLIMB" in edge["flags"]:
            return params["climb_max"]
        if self.rough(edge["a"]) and self.rough(edge["b"]):
            return params["rough_step_max"]
        if self.water(edge["a"]) and self.water(edge["b"]):
            return params["rough_step_max"]        # water falls faster than a walker climbs: rapids
        return params["step_max"]

    def dijkstra(self, sources, cost):
        """Least cost from the `sources` ({node: start cost}) over the edges, `cost(edge, from, to)`."""
        best = dict(sources)
        queue = [(c, n) for n, c in sources.items()]
        heapq.heapify(queue)
        previous = {}
        while queue:
            c, n = heapq.heappop(queue)
            if c > best.get(n, math.inf):
                continue
            for m, edge in self.near[n]:
                step = cost(edge, n, m)
                if step is None:
                    continue
                if c + step < best.get(m, math.inf):
                    best[m] = c + step
                    previous[m] = n
                    heapq.heappush(queue, (c + step, m))
        return best, previous


def walk(previous, start, goal):
    path = [goal]
    while path[-1] != start:
        if path[-1] not in previous:
            return []
        path.append(previous[path[-1]])
    return path[::-1]


# --- The zone model --------------------------------------------------------------------------------------------------

def road_cost(edge, a, b):
    return (1.0 if "ROAD" in edge["flags"] else 4.0) * (3.0 if "DOOR" in edge["flags"] else 1.0) * (6.0 if edge["via"] else 1.0)


def find_feet(graph, rooms, mask, extra=()):
    """The area's feet: the main rooms an exit leaves the area by into open country (not into a cave or a house),
    and the ones named; parted in two sides along the longer axis of the area: {"west": [...], "east": [...]}
    (or south / north). Also the rooms outside, by the foot they adjoin."""
    feet, outside = set(), {}
    for n in graph.nodes:
        for i in graph.members[n]:
            for letter, j, _ in exits_of(rooms[i]):
                # Open country beside it: a compass exit to a room next to it on the grid, not a way down into a
                # cave or a city MMapper drew elsewhere.
                if (j in rooms and j not in mask and rooms[j]["terrain"] not in ENCLOSED and rooms[j]["z"] == 0 and letter in STEP
                        and max(abs(rooms[j]["x"] - rooms[i]["x"]), abs(rooms[j]["y"] - rooms[i]["y"])) <= 2):
                    feet.add(n)
                    outside.setdefault(j, n)
    feet |= {graph.node_of[i] for i in extra if i in graph.node_of}
    xs = [rooms[n]["x"] for n in graph.nodes]
    ys = [rooms[n]["y"] for n in graph.nodes]
    along_x = (max(xs) - min(xs)) >= (max(ys) - min(ys))
    middle = (max(xs) + min(xs)) / 2 if along_x else (max(ys) + min(ys)) / 2
    names = ("west", "east") if along_x else ("south", "north")
    sides = {names[0]: [], names[1]: []}
    for n in sorted(feet):
        value = rooms[n]["x"] if along_x else rooms[n]["y"]
        sides[names[0] if value < middle else names[1]].append(n)
    return sides, outside


def find_flows(graph, floor, channel=None):
    """The water's way down, as (upstream node, downstream node) pairs: MMapper's FLOW exits, and in a stretch of
    water that has any, the unflagged water exits directed down the zone's floor `floor`. Water with no FLOW exit
    at all is a lake: its rooms are returned as groups to be laid level.
    `channel`: the bake's own channel (world_bake.channel_flows(): the FLOW exits and the unflagged water its
    river_joins() joins to them), as (upstream room, downstream room). Given, it IS the water's way -- one owner of
    the rivers' course, so the bake has nothing to let down in what the reading stood -- and the water it does not
    touch lies level, group by group."""
    water = [n for n in graph.nodes if graph.water(n)]
    seen, flows, lakes = set(), [], []
    if channel is not None:
        found = set()
        for up, lower in channel:
            a, b = graph.node_of.get(up), graph.node_of.get(lower)
            if a is not None and b is not None and a != b and (b, a) not in found:
                found.add((a, b))
        flows = sorted(found)
        wet = {n for pair in flows for n in pair}
        for start in water:
            if start in seen or start in wet:
                continue
            group, queue = [start], [start]
            seen.add(start)
            while queue:
                for m, _ in graph.near[queue.pop()]:
                    if graph.water(m) and m not in seen and m not in wet:
                        seen.add(m)
                        group.append(m)
                        queue.append(m)
            if len(group) > 1:
                lakes.append(sorted(group))
        return flows, lakes
    for start in water:
        if start in seen:
            continue
        group, queue, edges = [start], [start], []
        seen.add(start)
        while queue:
            n = queue.pop()
            for m, edge in graph.near[n]:
                if not graph.water(m):
                    continue
                if n < m:
                    edges.append(edge)
                if m not in seen:
                    seen.add(m)
                    group.append(m)
                    queue.append(m)
        if not any(edge["flow"] for edge in edges):
            if len(group) > 1:
                lakes.append(sorted(group))
            continue
        found = [edge["flow"] for edge in edges if edge["flow"]]
        loose = [(edge["a"], edge["b"]) for edge in edges if not edge["flow"]]
        # An unflagged stretch runs on the way its flagged neighbours do: water beside a room the stream leaves
        # feeds it (it lies upstream), water beside a room the stream ends in is fed by it.
        while loose:
            leaves = {u for u, _ in found}
            enters = {d for _, d in found}
            placed = None
            for a, b in loose:
                for x, y in ((a, b), (b, a)):
                    if x in leaves and y not in leaves:
                        placed = ((a, b), (y, x))
                    elif x in enters and x not in leaves and y not in enters and y not in leaves:
                        placed = ((a, b), (x, y))
                    if placed:
                        break
                if placed:
                    break
            if not placed:
                break
            loose.remove(placed[0])
            found.append(placed[1])
        for a, b in loose:                      # what is left runs down the zone's floor
            if abs(floor[a] - floor[b]) > 1e-6:
                found.append((a, b) if floor[a] > floor[b] else (b, a))
        flows.extend(found)
    return flows, lakes


def smoothstep(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low))) if high > low else float(value >= high)
    return t * t * (3 - 2 * t)


def build_zone(graph, rooms, mask, readings, heightmap, params, area_params, key_of, today=None, channel=None):
    """The coarse model of the area: the feet and their heights, the spine and its other branch, the rivers, the
    crest and the pass level, the tent the trunk's floor follows, and for every node its flank."""
    by_key = {key_of[i]: i for i in mask}
    extra = [by_key[k] for k in area_params.get("feet_extra", []) if k in by_key]
    sides, outside = find_feet(graph, rooms, mask, extra)
    names = list(sides)
    # A foot stands at the heightmap's valley-floor level there (its low within a few cells), not at the one cell's
    # value: where the heightmap's misplaced crest runs through a seam, three cells in a row read 38, 48 and 104.
    foot_env = heightmap.env(params["foot_radius"], params["foot_pct"])
    foot_top = heightmap.env(params["foot_radius"], 100 - params["foot_pct"])
    named_feet = {graph.node_of[i] for i in extra if i in graph.node_of}
    foot_height, unpinned = {}, []
    for side in sides.values():
        for n in side:
            x, y = rooms[n]["x"], rooms[n]["y"]
            low = heightmap.at(x, y, foot_env)
            # Where the heightmap's misplaced crest runs through a seam its valley level is no anchor (three cells
            # in a row read 38, 48 and 104 at Eoghha's hills): such a room is a way out, not a foot, and stands by
            # its own reading.
            if heightmap.at(x, y, foot_top) - low >= params["foot_range"] and n not in named_feet:
                unpinned.append(n)
            else:
                foot_height[n] = min(heightmap.at(x, y), low)

    def named(name):
        key = area_params.get(name)
        return graph.node_of.get(by_key.get(key)) if key else None

    start, goal, via = named("spine_from"), named("spine_to"), named("spine_via")
    if start is None or goal is None:
        best = None
        for a in sides[names[0]]:
            cost, _ = graph.dijkstra({a: 0.0}, road_cost)
            for b in sides[names[1]]:
                if b in cost and (best is None or cost[b] < best[0]):
                    best = (cost[b], a, b)
        if best is None:
            raise SystemExit("the zone: no walk joins the two sides' feet")
        start, goal = best[1], best[2]

    for n in (start, goal):                 # the two ends of the main trail are the range's feet whatever lies there
        if n in unpinned:
            unpinned.remove(n)
            foot_height[n] = min(heightmap.at(rooms[n]["x"], rooms[n]["y"]), heightmap.at(rooms[n]["x"], rooms[n]["y"], foot_env))

    def road(a, b, avoid=()):
        _, previous = graph.dijkstra({a: 0.0}, lambda e, u, v: None if v in avoid else road_cost(e, u, v))
        return walk(previous, a, b)

    direct = road(start, goal)
    spine = direct
    if via is not None:
        first = road(start, via)
        second = road(via, goal, set(first) - {via}) or road(via, goal)     # on past the pass, not back the way it came
        spine = first + second[1:]
    branch = [n for n in direct if n not in set(spine)]

    def grade(edge, a, b):
        """An exit's share of the climb: as much as it can be walked (a step between two mountain rooms takes
        nearly twice a road's, a way up or down a ledge's), so that the tent is a trail that can be walked end to
        end; and more where a room's text says the way rises or falls along it."""
        if not params["grade_by_limit"]:
            for (node, letter), (i, j) in edge["dirs"].items():
                for cue in readings[i]["dirs"]:
                    if cue["dir"] == letter and cue["kind"] in ("rise", "fall") and not cue["far"]:
                        return params["grade_climb"]
            return 1.0
        most = params["trunk_ledge_max"] if graph.vertical(edge) else graph.limit(edge, params)
        if graph.water(a) and graph.water(b):
            most = params["step_max"]       # a river runs beside its trail: it takes a trail's share, not a rapid's
        for (node, letter), (i, j) in edge["dirs"].items():
            for cue in readings[i]["dirs"]:
                if cue["dir"] == letter and cue["kind"] in ("rise", "fall") and not cue["far"]:
                    return most / params["step_max"]
        return most / params["step_max"] / params["grade_climb"] ** 0.5       # an exit nothing says climbs takes less

    west, _ = graph.dijkstra({start: 0.0}, grade)
    east, _ = graph.dijkstra({goal: 0.0}, grade)
    if via is not None:
        crest = via
    else:
        scored = [(readings_p(readings, graph, n), -abs(i - len(spine) / 2), n) for i, n in enumerate(spine)]
        crest = max(scored)[2]
    pass_level = params["pass_level"]
    under = [heightmap.at(rooms[n]["x"], rooms[n]["y"]) for n in spine]
    if pass_level is None:
        # The heightmap's own height at the pass; and not lower than the heightmap where the trail crosses its crest
        # (the `pass_pct` percentile of the heightmap under the spine's rooms: its crest without its few highest
        # cells), so that the zone is no flatter than the heightmap along the trail. Nothing of today's land enters:
        # the land that ships may one day be this reading's own.
        pass_level = max(heightmap.at(rooms[crest]["x"], rooms[crest]["y"]), float(np.percentile(under, params["pass_pct"])))
    pass_level = float(pass_level)
    pass_by_heightmap = max(heightmap.at(rooms[crest]["x"], rooms[crest]["y"]), float(np.percentile(under, params["pass_pct"])))
    base_w, base_e = foot_height.get(start, 0.0), foot_height.get(goal, 0.0)
    # The tent: from each side's feet the floor rises at that side's slope, the lower of the two, the pass at most.
    # A side's slope is the steepest any of its feet needs to reach the pass level at the crest, so the crest stands
    # at the pass level and every foot at its own height.
    far_from = {}

    def rise_from(side, top=None, level=None):
        """The floor rising from a side's feet: from each foot's height towards `level` (the pass level) by how far
        the room is on that foot's way to `top` (the crest), to the power `tent_power` (the feet lie flat, the range
        steepens inwards); the lowest any foot of the side gives. Returns ({node: floor}, {node: how far past the
        top's distance it lies, in exits}): past it the floor stands at the level, by a hair more."""
        top = crest if top is None else top
        level = pass_level if level is None else level
        out, past = {}, {}
        for foot in sides[side]:
            if foot not in foot_height:
                continue
            if foot not in far_from:
                far_from[foot], _ = graph.dijkstra({foot: 0.0}, grade)
            far = far_from[foot]
            whole = far.get(top)
            if not whole:
                continue
            for n, d in far.items():
                value = foot_height[foot] + (level - foot_height[foot]) * min(1.0, d / whole) ** params["tent_power"]
                value += 1e-3 * max(0.0, d - whole)
                if value < out.get(n, math.inf):
                    out[n] = value
                    past[n] = max(0.0, d - whole)
        return out, past

    (rise_w, past_w), (rise_e, past_e) = rise_from(names[0]), rise_from(names[1])
    tent, flank, along = {}, {}, {}
    for n in graph.nodes:
        fw, fe = rise_w.get(n, math.inf), rise_e.get(n, math.inf)
        tent[n] = min(fw, fe, pass_level)
        flank[n] = "crest" if min(fw, fe) >= pass_level - 3.0 else (names[0] if fw < fe else names[1])
        dw, de = west.get(n, math.inf), east.get(n, math.inf)
        along[n] = dw / (dw + de) if dw + de > 0 and math.isfinite(dw + de) else 0.0
    if params["grade_by_limit"] and crest in spine:
        # The main trail's own floor: by its own walk from each foot to the crest, exit by exit, so that it goes up,
        # up, then down, down, and never by a shorter way round that the trail does not take.
        top = spine.index(crest)
        for part, base in ((spine[:top + 1], foot_height.get(start, base_w)), (spine[top:][::-1], foot_height.get(goal, base_e))):
            run = [0.0]
            for a, b in zip(part, part[1:]):
                edge = graph.edges.get((a, b) if a < b else (b, a))
                run.append(run[-1] + (grade(edge, a, b) if edge else 1.0))
            for n, d in zip(part, run):
                tent[n] = base + (pass_level - base) * (d / run[-1]) ** params["tent_power"] if run[-1] > 0 else pass_level
    flows, lakes = find_flows(graph, tent, channel)
    rivers = {n for pair in flows for n in pair}
    trunk = set(spine) | set(branch) | rivers
    # The drainage decides a river's flank: a river belongs to the side its water leaves the area by, wherever it
    # rises, so a tributary that springs east of the pass and flows west past it keeps rising eastwards (`river_rise`
    # an exit past the crest's distance) instead of falling with the eastern flank. And a trail on a river's bank
    # does not lie under its river.
    down = {}
    for up, lower in flows:
        down.setdefault(up, lower)
    drains = {}
    for n in sorted(rivers):
        at, seen = n, set()
        while at in down and at not in seen:
            seen.add(at)
            at = down[at]
        side = names[0] if rise_w.get(at, math.inf) <= rise_e.get(at, math.inf) else names[1]
        values, past = (rise_w, past_w) if side == names[0] else (rise_e, past_e)
        if n in values:
            drains[n] = side
            level = min(values[n], pass_level) + params["river_rise"] * past.get(n, 0.0)
            if level > tent[n] + 1e-9:
                tent[n] = level
                flank[n] = "crest" if level >= pass_level - 3.0 else side
    by_cell = {(rooms[n]["x"], rooms[n]["y"]): n for n in sorted(rivers)}
    banks = {}
    for n in sorted(trunk - rivers):
        x, y = rooms[n]["x"], rooms[n]["y"]
        beside = [by_cell[(x + dx, y + dy)] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx or dy) and (x + dx, y + dy) in by_cell]
        if beside:
            river = max(beside, key=lambda m: (tent[m], -m))
            banks[n] = river
            if tent[river] > tent[n] + 1e-9:
                tent[n] = tent[river]
                flank[n] = flank[river]
    summit_max = params["summit_max"]
    if summit_max is None:
        summit_max = max(heightmap.at(rooms[i]["x"], rooms[i]["y"]) for i in graph.node_of)
    return {"sides": sides, "names": names, "outside": outside, "foot_height": foot_height, "start": start, "goal": goal,
            "via": via, "spine": spine, "branch": branch, "direct": direct, "crest": crest, "pass_level": pass_level,
            "tent": tent, "flank": flank, "along": along, "flows": flows, "lakes": lakes, "rivers": rivers, "trunk": trunk,
            "base": {names[0]: base_w, names[1]: base_e, "crest": min(base_w, base_e)}, "summit_max": float(summit_max),
            "west": west, "east": east, "spine_top": float(max(under)), "pass_by_heightmap": pass_by_heightmap, "unpinned": unpinned, "drains": drains, "banks": banks, "rise_from": rise_from,
            "crests": [{"room": crest, "level": pass_level, "path": "spine", "why": "the named pass"}]}


def readings_p(readings, graph, n):
    """A node's text position: its room's, or for a maze the mean of what its rooms say (None when silent)."""
    said = [(readings[i]["p"], max(readings[i]["conf"], 0.05)) for i in graph.members[n] if readings[i]["p"] is not None]
    if not said:
        return None
    return sum(p * w for p, w in said) / sum(w for _, w in said)


def readings_conf(readings, graph, n):
    said = [readings[i]["conf"] for i in graph.members[n] if readings[i]["p"] is not None]
    if not said:
        return 0.0
    conf = sum(said) / len(graph.members[n])
    return min(conf, 0.4) if len(graph.members[n]) > 1 else conf


def summit_dome(floor, base, zone, params):
    """The summit level over a floor: low over the feet, the heightmap's maximum inside the range."""
    span = zone["pass_level"] - base
    g = (floor - base) / span if span > 1e-6 else 1.0
    low = base + params["summit_foot"]
    return low + (zone["summit_max"] - low) * smoothstep(0.15, 0.75, g)


# --- The solve -------------------------------------------------------------------------------------------------------

def solve(nodes, held, target, weight, edges, above, params, start=None):
    """Heights of `nodes` by least squares: sum w (h - T)^2 over the free nodes, sum rw (h_b - h_a - rise)^2 over
    the edges' rises, and the excess of each edge over its limit charged LINEARLY at its price (iteratively
    reweighted), so that the excess gathers on few edges. `held`: {node: height}, exact.
    edges: [{a, b, limit, price, rises: [(rise of b over a, weight)]}]; above: [(upper, lower, least, weight)]:
    the upper node at least `least` over the lower (the water's way, a way up, a bank), made an equality at
    `least` while it is broken (an active set, as the bake does). A row may give a fifth value, how far over
    `least` the upper may stand before the bound is let go (0.5 unless said: two of the hand's bounds on one room
    are both an equality until the looser one is let go, so theirs is small)."""
    free = [n for n in nodes if n not in held]
    index = {n: k for k, n in enumerate(free)}
    count = len(free)
    height = dict(held)
    if not count:
        return height, 0
    base_a = np.zeros((count, count))
    base_b = np.zeros(count)
    for n in free:
        k = index[n]
        base_a[k, k] += weight[n] + 1e-6
        base_b[k] += weight[n] * target[n]

    def add(matrix, vector, a, b, rise, w):
        """w (h_b - h_a - rise)^2"""
        ka, kb = index.get(a), index.get(b)
        if ka is not None:
            matrix[ka, ka] += w
            vector[ka] -= w * rise
        if kb is not None:
            matrix[kb, kb] += w
            vector[kb] += w * rise
        if ka is not None and kb is not None:
            matrix[ka, kb] -= w
            matrix[kb, ka] -= w
        elif ka is not None:
            vector[ka] += w * held[b]
        elif kb is not None:
            vector[kb] += w * held[a]

    for edge in edges:
        for rise, w in edge["rises"]:
            if w > 0:
                add(base_a, base_b, edge["a"], edge["b"], rise, w)
    current = dict(start) if start else {n: target[n] for n in free}
    current.update(held)
    active = set()
    # A row whose fifth value is READING_SIDE_RELEASE or less is an ORDER (a generated side): looked at every round,
    # let go as soon as the rooms stand past it, and the solve does not end in the round one was let go (the other
    # rows are looked at every fifth round, which a solve that settles in four never reaches).
    eager = [number for number, row in enumerate(above) if len(row) > 4 and row[4] <= READING_SIDE_RELEASE]
    for round_number in range(int(params["rounds"]) + 1):
        matrix, vector = base_a.copy(), base_b.copy()
        if round_number:
            for edge in edges:
                step = current[edge["b"]] - current[edge["a"]]
                excess = abs(step) - edge["limit"]
                if excess > -0.1 and edge["price"] > 0:
                    w = edge["price"] / (2.0 * (max(excess, 0.0) + params["hinge_soft"]))
                    add(matrix, vector, edge["a"], edge["b"], math.copysign(edge["limit"], step), w)
                most = abs(step) - edge.get("most", math.inf)
                if most > -0.1 and edge["price"] > 0:
                    w = params["price_most"] / (2.0 * (max(most, 0.0) + params["hinge_soft"]))
                    add(matrix, vector, edge["a"], edge["b"], math.copysign(edge["most"], step), w)
        for number, (upper, lower, least, w) in enumerate(row[:4] for row in above):
            if number in active or current[upper] - current[lower] < least - 1e-6:
                active.add(number)
                add(matrix, vector, lower, upper, least, w)
        solution = np.linalg.solve(matrix, vector)
        moved = max(abs(solution[index[n]] - current[n]) for n in free)
        for n in free:
            current[n] = float(solution[index[n]])
        # A bound that now pulls the wrong way (the upper would stand higher without it) is let go, once a round.
        if round_number and round_number % 5 == 0:
            for number in sorted(active):
                upper, lower, least, w = above[number][:4]
                if current[upper] - current[lower] > least + (above[number][4] if len(above[number]) > 4 else 0.5):
                    active.discard(number)
        let_go = False
        if round_number:
            for number in eager:
                if number in active and current[above[number][0]] - current[above[number][1]] > above[number][2] + above[number][4]:
                    active.discard(number)
                    let_go = True
        if round_number > 3 and moved < 0.01 and not let_go:
            break
    height.update({n: current[n] for n in free})
    return height, round_number


def settle_water(height, held, flows, lakes, params):
    """The water exactly: a lake level at its mean, and along each flow the downstream room no higher than the
    upstream one (let down, never raised), a held room staying where it is."""
    for group in lakes:
        level = sum(height[n] for n in group) / len(group)
        for n in group:
            if n not in held:
                height[n] = level
    for _ in range(len(flows) + 1):
        moved = False
        for upper, lower in flows:
            if height[lower] > height[upper] - 0.02:
                if lower not in held:
                    height[lower] = height[upper] - 0.02
                    moved = True
                elif upper not in held:
                    height[upper] = height[lower] + 0.02
                    moved = True
        if not moved:
            break
    return height


# FEAT.52 (A): the reasons for a ledge that only the texts' classes give; their step is held to soft_ledge_max.
SOFT_LEDGES = ("valley beside height", "the way onto a peak")


def ledge_most(why, params, most):
    """The most a step explained by `why` may climb: `most` (ledge_max), or soft_ledge_max for SOFT_LEDGES."""
    if why in SOFT_LEDGES:
        return max(min(most, float(params.get("soft_ledge_max", most))), 0.0)
    return most


def peak_lifts(graph, cut, p, params, held, explained):
    """FEAT.52 (A): {node: lift} for the rooms round a peak whose target the walk bounds cut down (`cut` > 0, the
    reading's class at peak_p or more) and that a soft ledge (SOFT_LEDGES) leads onto: half the cut at most peak_lift
    one exit out, halved for each exit further, to peak_lift_reach exits; the largest where two peaks reach one room.
    Only along exits walked or soft (a way up or down, a CLIMB, a steep text keep their ledge); held rooms not lifted."""
    near = collections.defaultdict(set)
    soft = set()
    for key in graph.edges:
        why = explained.get(key, "")
        if why and why not in SOFT_LEDGES:
            continue
        a, b = key
        near[a].add(b)
        near[b].add(a)
        if why:
            soft.update(key)
    lifts = {}
    for n, amount in cut.items():
        if amount <= 0.0 or p.get(n, 0.0) < params["peak_p"] or n not in soft:
            continue
        lift = min(float(params["peak_lift"]), 0.5 * amount)
        seen, ring = {n}, {n}
        for _ in range(int(params["peak_lift_reach"])):
            ring = {m for r in ring for m in near[r]} - seen
            seen |= ring
            for m in ring:
                if m not in held and m not in cut:
                    lifts[m] = max(lifts.get(m, 0.0), lift)
            lift *= 0.5
    return lifts


def walk_bounds(graph, held, cap):
    """The highest and the lowest each node can stand, walking from the held rooms with every exit within
    `cap(edge)`: ({node: lowest}, {node: highest})."""
    high, _ = graph.dijkstra(dict(held), lambda e, a, b: cap(e))
    low, _ = graph.dijkstra({n: -h for n, h in held.items()}, lambda e, a, b: cap(e))
    return {n: -v for n, v in low.items()}, high


# --- The whole reading of an area ------------------------------------------------------------------------------------

def read_area(rooms, mask, key_of, heightmap, params, area_params, in_space=None, body=None, stored=None,
              exit_texts=None, today=None, hand=None, channel=None, hand_sides=None, hand_walked=None):
    """Everything from the map to the heights, as a dict of plain data by room id (write_json() keys it).
    `stored`: readings a model made, {key: {sha1, p, class, conf, evidence, dirs}}; `exit_texts`: {key: {letter: text}} (data/world/exits.json); `today`: a Heightmap of the
    shipped land, for the rooms held outside and the comparison; `hand`: {key: reading}, the hand's corrections
    (data/world/relief_hand.json), which stand over the rules and over a model's reading and are never rewritten;
    `channel`: the bake's channel over the whole map, [(upstream room, downstream room)] (find_flows()).
    `hand_sides` (relief_hand.json, `areas.<name>.sides`; off when None or empty): [{upper, lower, least, most,
    keep}] by room id, what a person read of the side between two rooms: the upper stands at least `least` and at
    most `most` over the lower (either may be left out). Bounds of the solve over every other (hand_side_rows());
    `keep` ("upper" or "lower") names the room that stays where the reading stands it without the hand's sides, so
    that only the other moves (the main trail under a cliff's top, a river under its valley).
    `hand_walked`: exits as (a, b) node pairs, a < b, that are walked in the reading without the hand's sides and
    that the sides tore (main() finds them, torn_exits()): their excess is dear (HAND_WALKED_PRICE), so the rooms
    move and the exit stays walked. An exit a side itself stands further apart than it is walked is never one of
    them: it is a listed climb. A side such exits stand against comes out short and is reported not met."""
    stored = stored or {}
    hand = hand or {}
    main, excluded, mazes = classify(rooms, mask, in_space, body)
    maze_rooms = {i for group in mazes for i in group}
    # 1. The text, every main room by itself.
    readings, stale, valid = {}, [], {}
    for i in sorted(main):
        room = rooms[i]
        got = read_room(room["name"], room["desc"], room["terrain"])
        got["by"] = "rules" if got["p"] is not None else None
        got["rules"] = {"p": got["p"], "class": got["class"], "conf": got["conf"]}
        text_sha = sha1_text(room["name"] + "\n" + room["desc"])
        kept = stored.get(key_of[i])
        if kept and kept.get("sha1") != text_sha:
            stale.append(key_of[i])
            kept = None
        if kept:
            valid[key_of[i]] = kept
        got["read_p"] = kept.get("p") if kept else "none"
        # A reading stands in for the rules where they are unsure or silent, and corrects them where it differs by
        # `reading_gap` or more; where both agree the rules' own reading stays, confirmed.
        if kept and kept.get("p") is None:
            if kept.get("dirs") and got["p"] is None:
                got["dirs"] = [dict(d, by="read", strength=1.0, steep=bool(STEEP_RE.search(d["evidence"])), far=bool(d.get("far", False)))
                               for d in kept["dirs"]]
                got["read_silent"] = True
            kept = None
        if kept and got["p"] is not None and got["conf"] >= params["explicit_conf"] and abs(got["p"] - float(kept["p"])) < params["reading_gap"]:
            got["confirmed"] = True
            kept = None
        if kept and room["terrain"] not in WATERY:
            got.update({"p": float(kept["p"]), "class": kept["class"], "conf": float(kept["conf"]), "by": "read",
                        "explicit": float(kept["conf"]) >= params["explicit_conf"], "evidence": kept["evidence"]})
            got["dirs"] = [dict(d, by="read", strength=1.0, steep=bool(STEEP_RE.search(d["evidence"])),
                                far=bool(d.get("far", False))) for d in kept.get("dirs", [])]
        fixed = hand.get(key_of[i])
        if fixed is not None and room["terrain"] not in WATERY:
            if fixed.get("p") is None:
                got.update({"p": None, "class": None, "conf": 0.0, "by": None, "explicit": False, "evidence": ""})
            else:
                got.update({"p": float(fixed["p"]), "class": fixed.get("class") or band(float(fixed["p"])),
                            "conf": float(fixed.get("conf", 0.9)), "by": "hand", "explicit": True,
                            "evidence": fixed.get("evidence", "")})
            if "dirs" in fixed:
                got["dirs"] = [{"dir": d["dir"], "kind": d["kind"], "far": bool(d.get("far", False)), "strength": 1.0,
                                "steep": bool(d.get("steep", False)), "by": "hand", "evidence": d.get("evidence", fixed.get("evidence", ""))}
                               for d in fixed["dirs"]]
            got["hand"] = True
        for letter, text in (exit_texts or {}).get(key_of[i], {}).items():
            cues = read_exit_text(text, letter)
            if cues:
                got["dirs"] = [d for d in got["dirs"] if d["dir"] != letter] + cues
        got["sha1"] = text_sha
        readings[i] = got
    graph = Graph(rooms, main, mazes, mask)
    # A bridge stands at its banks' level. What its text says of the river "far below" speaks of the water under
    # it, so its own text gives no position (the hand's file still may): it stands between its banks, a storey or
    # more over the water (above_of()).
    for n in graph.decks:
        reading = readings[n]
        reading["bridge"] = {"p": reading["p"], "class": reading["class"], "conf": reading["conf"], "by": reading["by"]}
        if reading["by"] != "hand":
            reading.update({"p": None, "class": None, "conf": 0.0, "by": None, "explicit": False})
    # 2. The zone, and the trunk solved first.
    zone = build_zone(graph, rooms, mask, readings, heightmap, params, area_params, key_of, today, channel)
    names = zone["names"]
    held = {}
    for side in zone["sides"].values():
        for n in side:
            if n in zone["foot_height"]:
                held[n] = zone["foot_height"][n]
    text_p = {n: readings_p(readings, graph, n) for n in graph.nodes}
    text_conf = {n: readings_conf(readings, graph, n) for n in graph.nodes}
    low_env = heightmap.env(params["low_radius"], params["low_pct"])
    high_env = heightmap.env(params["high_radius"], params["high_pct"])

    def spot(n):
        return rooms[n]["x"], rooms[n]["y"]

    def base_of(n):
        return zone["base"][zone["flank"][n]]

    trunk = sorted(zone["trunk"])
    trunk_set = set(trunk)
    floor, summit, target, weight = {}, {}, {}, {}

    def on_the_floor(n, level):
        """A trunk room's target on the zone's floor `level`: water lies under it, and a room's own explicit text
        moves it by `trunk_bump` at most (a valley bottom on the trail is a basin, a lower peak a bump)."""
        floor[n] = level
        summit[n] = max(level + params["band_min"], summit_dome(level, base_of(n), zone, params))
        if graph.water(n):
            target[n] = level - params["river_depth"]
        elif text_p[n] is not None and text_conf[n] >= params["explicit_conf"]:
            bump = (text_p[n] - 0.3) * 0.5 * (summit[n] - level)
            # By no more than the trail can be walked there: "A Trail above the Rapids" is a rise in the trail, not
            # a ledge in it.
            walked = [graph.limit(edge, params) for m, edge in graph.near[n] if m in trunk_set and not graph.vertical(edge) and not graph.water(m)]
            most = min([params["trunk_bump"]] + ([min(walked)] if walked and params["grade_by_limit"] else []))
            target[n] = level + max(-most, min(most, bump))
        else:
            target[n] = level
        weight[n] = 1.0

    for n in trunk:
        on_the_floor(n, zone["tent"][n])
    flows = [pair for pair in zone["flows"]]
    banks = []
    for (a, b), edge in graph.edges.items():
        if graph.water(a) != graph.water(b) and not graph.vertical(edge) and not edge["via"]:
            wet, dry = (a, b) if graph.water(a) else (b, a)
            banks.append((dry, wet))

    # The hand's sides. Where the hand says a room stands over another, a way up that says the other way is left out; a hand's side whose two rooms are both of the trunk is solved in the trunk's first
    # stage, with the spine and the rivers (held apart, one of the two could not move).
    sides, sides_left = hand_side_rows(graph, hand_sides)
    hand_over = {(row["upper"], row["lower"]) for row in sides if row["least"] is not None and row["least"] >= 0}
    # (Not a generated side: it would take a branch path's rooms into the first stage and out of that path's own crest,
    # which is found among the rooms the first stage does not hold: the east crest's trail fell by 45.)
    hand_tied = {n for row in sides for n in (row["upper"], row["lower"])
                 if row["upper"] in trunk_set and row["lower"] in trunk_set and not row["generated"]}
    hand_steep = set()      # an exit the hand's file stands further apart than it can be walked: a listed climb
    for row in sides:
        key = (row["upper"], row["lower"]) if row["upper"] < row["lower"] else (row["lower"], row["upper"])
        if key in graph.edges and row["least"] is not None and row["least"] > graph.limit(graph.edges[key], params) + 1e-9:
            hand_steep.add(key)

    # A side that says the same as a way up, and asks at least as much, stands for them: the weaker
    # bound, once broken, is an equality at its own 1.0 and would hold the pair under the side's amount (a way up
    # of 1.5 came out 1.26).
    side_says = {(row["upper"], row["lower"]) for row in sides if row["least"] is not None and row["least"] >= params["up_above"]}

    def above_of(nodes, with_sides=True):
        chosen = set(nodes)
        said = side_says if with_sides else ()
        rows = [(u, d, params["flow_drop"], 5000.0) for u, d in flows if u in chosen and d in chosen]
        rows += [(dry, wet, params["water_below"], 500.0) for dry, wet in banks if dry in chosen and wet in chosen]
        for edge in graph.edges.values():
            if edge["up"] is not None and edge["a"] in chosen and edge["b"] in chosen and not (graph.water(edge["a"]) and graph.water(edge["b"])):
                lower = edge["a"] if edge["up"] == edge["b"] else edge["b"]
                if ((edge["up"], lower) not in flows and (lower, edge["up"]) not in flows and (lower, edge["up"]) not in hand_over
                        and (edge["up"], lower) not in said):
                    rows.append((edge["up"], lower, params["up_above"], 200.0))
        for group in zone["lakes"]:
            for a, b in zip(group, group[1:]):
                if a in chosen and b in chosen:
                    rows.append((a, b, 0.0, 2000.0))
                    rows.append((b, a, 0.0, 2000.0))
        for deck, found in sorted(graph.decks.items()):       # a bridge clears the water under it
            rows += [(deck, wet, params["bridge_clear"], 500.0) for wet in found["under"] if deck in chosen and wet in chosen]
        for row in sides if with_sides else []:
            if row["upper"] in chosen and row["lower"] in chosen:
                w, inside, release = ((READING_SIDE_WEIGHT, READING_SIDE_INSIDE, READING_SIDE_RELEASE) if row["generated"]
                                      else (HAND_SIDE_WEIGHT, HAND_SIDE_INSIDE, 0.01))
                if row["least"] is not None:
                    rows.append((row["upper"], row["lower"], row["least"] + inside, w, release))
                if row["most"] is not None:      # "at most": the lower at least -most over the upper
                    rows.append((row["lower"], row["upper"], -(row["most"] - inside), w, release))
        return rows

    def solve_sides(nodes, fixed, edges, hold_spine=False):
        """solve() with the hand's sides. Where a side names a room to keep, the stage is solved twice: without the
        hand's sides, as it was, and then with them and the kept rooms held where the first solve stood them.
        `hold_spine` (the trunk's first stage): the main trail's dry rooms that no side names are kept as well, so
        that a side moves the rooms it names and the water, never the main trail beside them (a river let down
        under a trail's room is a step into the water there, not a dip in the trail)."""
        chosen = set(nodes)
        mine = [row for row in sides if row["upper"] in chosen and row["lower"] in chosen]
        kept = {row[row["keep"]] for row in mine if row["keep"]}
        if hold_spine and mine:
            # (A generated side names no room out of the main trail: where the trail, held from foot to foot over the
            # pass, runs against a room's sentence, the trail stands and the side is reported not met.)
            named = {n for row in mine if not row["generated"] for n in (row["upper"], row["lower"])}
            kept |= {n for n in zone["spine"] if n in chosen and n not in named and not graph.water(n)}
        kept -= set(fixed)
        if kept:
            plain, _ = solve(nodes, fixed, target, weight, edges, above_of(nodes, False), params)
            fixed = dict(fixed)
            fixed.update({n: plain[n] for n in kept})
        return solve(nodes, fixed, target, weight, edges, above_of(nodes), params)

    def cue_rises(edge, target_of, floor_of, summit_of, limit):
        """What the text says of an exit, sized by the room's own reading; (rises, record)."""
        votes = []
        for (node, letter), (i, j) in edge["dirs"].items():
            sign_to_b = 1.0 if node == edge["a"] else -1.0
            for cue in readings[i]["dirs"]:
                if cue["far"] and cue["by"] != "exit_desc":
                    continue
                if letter not in cue["dir"] or (len(cue["dir"]) == 2 and cue["kind"] in ("rise", "fall")):
                    continue
                sign = 1.0 if cue["kind"] in ("rise", "high") else -1.0
                share = (1.0 if cue["kind"] in ("rise", "fall") else 0.5) * (0.5 if len(cue["dir"]) == 2 else 1.0)
                room = graph.node_of[i]
                if cue["kind"] in ("high", "low") and cue["by"] != "exit_desc":
                    # "Peaks rear up to the east" is a sight; the exit east may be the trail going on beside the
                    # river. A thing seen that way speaks of the exit only when the room it leads to stands on that
                    # side of this one by its own text; where that room is silent, at half.
                    other = edge["b"] if node == edge["a"] else edge["a"]
                    mine, theirs = text_p.get(room), text_p.get(other)
                    if mine is not None and theirs is not None:
                        if (theirs - mine) * sign < 0.05:
                            continue
                    else:
                        share *= 0.5
                if sign > 0:
                    size = params["headroom_share"] * (summit_of[room] - target_of[room])
                else:
                    size = params["headroom_share"] * (target_of[room] - floor_of[room])
                size = min(max(size, params["step_max"]), limit)
                votes.append({"sign": sign * sign_to_b, "size": size, "w": share * cue["strength"], "by": cue["by"],
                              "explicit": readings[i]["explicit"], "steep": cue["steep"], "evidence": cue["evidence"],
                              "room": i, "letter": letter, "kind": cue["kind"]})
        return votes

    def edges_for(nodes, target_of, floor_of, summit_of, is_trunk):
        chosen = set(nodes)
        rows = []
        for (a, b), edge in graph.edges.items():
            if a not in chosen or b not in chosen:
                continue
            limit = graph.limit(edge, params)
            votes = cue_rises(edge, target_of, floor_of, summit_of, limit)
            cheap = bool(explained.get((a, b))) if explained else (graph.vertical(edge) or edge["via"] or "CLIMB" in edge["flags"])
            if is_trunk:        # on the trunk only the ways up and down and the CLIMB exits may be ledges
                cheap = graph.vertical(edge) or "CLIMB" in edge["flags"]
            price = params["price_cheap"] if cheap else (
                params["price_road"] if "ROAD" in edge["flags"] or is_trunk else params["price_plain"])
            if edge.get("deck"):
                cheap, price = False, params["price_most"]      # a deck's end is no ledge, on the trail or off it
            if sides and hand_walked and (a, b) in hand_walked and (a, b) not in hand_steep:
                cheap, price = False, HAND_WALKED_PRICE         # walked without the hand's sides: it stays walked
            rises = [(target_of[b] - target_of[a], params["plain_rise_weight"])]
            said = sum(v["sign"] * v["w"] for v in votes)
            zone_step = floor_of[b] - floor_of[a]
            text_sign = (said > 1e-9) - (said < -1e-9)
            zone_sign = (zone_step > 0.5) - (zone_step < -0.5)
            if text_sign:
                size = sum(v["size"] * v["w"] for v in votes if v["sign"] * text_sign > 0) / sum(v["w"] for v in votes if v["sign"] * text_sign > 0)
                w = params["cue_weight"] * min(1.0, abs(said))
                if zone_sign and zone_sign != text_sign and not any(v["explicit"] or v["by"] == "exit_desc" for v in votes):
                    w *= 0.5
                rises.append((text_sign * size, w))
            most = params["trunk_ledge_max"] if is_trunk else params["ledge_max"]
            if explained and not is_trunk:
                most = ledge_most(explained.get((a, b), ""), params, most)
            rows.append({"a": a, "b": b, "limit": limit, "most": max(most, limit), "price": price, "rises": rises, "edge": edge, "votes": votes,
                         "text_sign": text_sign, "zone_sign": zone_sign, "cheap": cheap, "zone_step": zone_step, "said": said,
                         "why": explained.get((a, b), "") if explained else ""})
        return rows

    verdict_p, explained = {}, {}
    # The trunk in order (the feet, then the main trail and the rivers, then the other paths), each stage held for
    # the next: a path that is not the spine hangs from the spine and from the rivers it follows.
    first = sorted(set(zone["spine"]) | zone["rivers"] | hand_tied)
    first_set = set(first)
    first_height, _ = solve_sides(first, {n: h for n, h in held.items() if n in first_set}, edges_for(first, target, floor, summit, True), True)
    first_height = settle_water(first_height, held, [f for f in flows if f[0] in first_set and f[1] in first_set], [], params)
    stage_held = {n: h for n, h in held.items() if n in trunk_set}
    stage_held.update(first_height)

    def solve_paths():
        found, _ = solve_sides(trunk, stage_held, edges_for(trunk, target, floor, summit, True))
        return found

    trunk_height = solve_paths()
    # A path's own crest: the first stretch of its rooms, coming from the pass, whose explicit text stands at
    # `crest_p` or higher ("Trail over a Mountain Top", "atop one of the lower peaks"). It stands as high as the
    # rooms before it let it be climbed to (a way up a ledge, a plain exit a walked step), its summit level at most:
    # derived from the river and the trail below it, not set. Beyond it the path's floor falls to that side's feet
    # from this crest, by the path's own walk, instead of from the pass.
    path = [n for n in zone["branch"]]
    highs = [k for k, n in enumerate(path) if n not in first_set and text_p[n] is not None
             and text_conf[n] >= params["explicit_conf"] and text_p[n] >= params["crest_p"]]
    if highs and highs[0] > 0:
        start, end = highs[0], highs[0]
        for k in highs[1:]:
            if k - end > 2:
                break
            end = k
        last = end                                # the stretch runs on, level, to the next such rooms close by
        for k in highs:
            if k > last and k - last <= params["crest_gap"]:
                last = k
        ceiling = {path[start - 1]: trunk_height[path[start - 1]]}
        for k in range(start, end + 1):
            a, b = path[k - 1], path[k]
            edge = graph.edges.get((a, b) if a < b else (b, a))
            if edge is None:
                cap = params["rough_step_max"]
            elif graph.vertical(edge) or "CLIMB" in edge["flags"]:
                cap = params["trunk_ledge_max"]
            else:
                cap = graph.limit(edge, params)
            ceiling[b] = ceiling[a] + cap
        top = max((k for k in highs if start <= k <= end), key=lambda k: (text_p[path[k]], -k))
        level = min(ceiling[path[top]], summit[path[top]])
        if params["grade_by_limit"]:
            # And no higher than its way down can be walked: from the path's far end back up to the stretch, each
            # exit at its own allowance. (A top the trail could only leave by ledges is not a trail's top.) Never
            # under the rooms before it, which the river they follow holds.
            down = trunk_height[path[-1]]
            for k in range(len(path) - 1, last, -1):
                a, b = path[k - 1], path[k]
                edge = graph.edges.get((a, b) if a < b else (b, a))
                down += (params["rough_step_max"] if edge is None else params["trunk_ledge_max"]
                         if graph.vertical(edge) or "CLIMB" in edge["flags"] else graph.limit(edge, params))
            level = max(min(level, down), max(trunk_height[path[k]] for k in range(start)) + params["up_above"])
        if level > zone["tent"][path[top]] + 1e-6:
            for k in range(start, last + 1):
                n = path[k]
                if n in first_set:
                    continue
                zone["tent"][n] = min(ceiling[n], level) if k <= top else level
                zone["flank"][n] = "crest"
                floor[n] = zone["tent"][n]
                summit[n] = max(floor[n] + params["band_min"], summit_dome(floor[n], base_of(n), zone, params))
                target[n] = floor[n]
            side = names[0] if zone["west"].get(path[-1], math.inf) < zone["east"].get(path[-1], math.inf) else names[1]
            beyond, _ = zone["rise_from"](side, path[last], level)
            for n in path[last + 1:]:
                if n in first_set or n not in beyond:
                    continue
                zone["tent"][n] = min(beyond[n], level)
                zone["flank"][n] = "crest" if zone["tent"][n] >= level - 3.0 else side
                on_the_floor(n, zone["tent"][n])
            zone["crests"].append({"room": path[top], "level": level, "path": "branch",
                                   "why": "the path's own text; as high as the rooms before it let it be climbed to"})
            trunk_height = solve_paths()
    trunk_edges = edges_for(trunk, target, floor, summit, True)
    trunk_height = settle_water(trunk_height, held, [f for f in flows if f[0] in trunk_set and f[1] in trunk_set], [], params)
    trunk_target = dict(target)
    # 3. Off the trunk: the floor and the summit level of every node, then its position and its target.
    attach_cost, previous = graph.dijkstra({n: 0.0 for n in trunk}, lambda e, a, b: 1.0)
    attach = {}
    for n in graph.nodes:
        at = n
        while at not in trunk_set and at in previous:
            at = previous[at]
        attach[n] = at if at in trunk_set else None
    # The trunk's height under a room off it: not the nearest trunk room's alone (two rooms side by side that hang
    # from different trunk rooms would stand on different floors, a seam with no word for it) but the mean of its
    # neighbours', the trunk held: every trunk room round it, weighed by how near it is by walking.
    anchor = {n: trunk_height[n] for n in trunk}
    loose = [n for n in graph.nodes if n not in trunk_set]
    for n in loose:
        anchor[n] = trunk_height[attach[n]] if attach[n] is not None else zone["tent"][n]
    for _ in range(int(params["smooth_rounds"])):
        moved = 0.0
        for n in loose:
            around = [anchor[m] for m, _ in graph.near[n]]
            if around:
                value = sum(around) / len(around)
                moved = max(moved, abs(value - anchor[n]))
                anchor[n] = value
        if moved < 1e-3:
            break
    for n in graph.nodes:
        if n in trunk_set:
            floor[n] = trunk_height[n] if graph.water(n) else min(trunk_height[n], zone["tent"][n])
            summit[n] = max(floor[n] + params["band_min"], summit_dome(floor[n], base_of(n), zone, params))
            continue
        at = attach[n]
        off = attach_cost.get(n, 0.0)
        fade = smoothstep(0.0, params["share_fade"], off)
        if at is None:
            floor[n] = zone["tent"][n]
        else:
            x, y = spot(n)
            ax, ay = spot(at)
            difference = heightmap.at(x, y, low_env) - heightmap.at(ax, ay, low_env)
            reach = off * params["rough_step_max"]
            floor[n] = anchor[n] + params["low_share"] * fade * max(-reach, min(reach, difference))
        dome = summit_dome(anchor[n], base_of(n), zone, params)
        share = params["high_share"] * fade
        x, y = spot(n)
        # The heightmap's local high envelope may raise the summit level, never lower it: its crest lies cells away
        # from MUME's, so where the zone's summits are it often stands low.
        summit[n] = max(floor[n] + params["band_min"], dome, (1 - share) * dome + share * heightmap.at(x, y, high_env))
    # The verdict on the position: explicit text; weak text with the terrain and the heightmap's hint; nothing
    # said: those two, then smoothed over the exits.
    hint, by, confidence = {}, {}, {}
    for n in graph.nodes:
        x, y = spot(n)
        hint[n] = heightmap.hint(x, y, params["hint_radius"], params["hint_range"])
        prior = TERRAIN_P.get(graph.terrain(n), 0.4)
        said_by = ("hand" if any(readings[i]["by"] == "hand" for i in graph.members[n]) else
                   "read" if any(readings[i]["by"] == "read" for i in graph.members[n]) else "rules")
        if text_p[n] is not None and text_conf[n] >= params["explicit_conf"]:
            verdict_p[n], by[n], confidence[n] = text_p[n], said_by, text_conf[n]
        else:
            total = params["terrain_weight"] * prior
            mass = params["terrain_weight"]
            if hint[n][0] is not None:
                total += params["dem_hint"] * hint[n][0]
                mass += params["dem_hint"]
            if text_p[n] is not None:
                total += max(text_conf[n], 0.1) * 2.0 * text_p[n]
                mass += max(text_conf[n], 0.1) * 2.0
                by[n], confidence[n] = said_by, max(text_conf[n], 0.2)
            else:
                by[n], confidence[n] = "inferred", params["inferred_conf"]
            verdict_p[n] = total / mass
    # A position is a coarse word, not a measure: where the text is weak or silent it gives way to the rooms round
    # it (a silent room holds its own with 0.5, a weak text with `weak_hold` x its confidence more); what a text
    # says outright stands.
    silent = [n for n in graph.nodes if by[n] == "inferred" or text_conf[n] < params["explicit_conf"]]
    start_p = {n: verdict_p[n] for n in silent}
    hold = {n: 0.5 + (0.0 if by[n] == "inferred" else params["weak_hold"] * text_conf[n]) for n in silent}
    for _ in range(int(params["smooth_rounds"])):
        moved = 0.0
        for n in silent:
            around = [verdict_p[m] for m, _ in graph.near[n]]
            if not around:
                continue
            value = (hold[n] * start_p[n] + sum(around)) / (hold[n] + len(around))
            moved = max(moved, abs(value - verdict_p[n]))
            verdict_p[n] = value
        if moved < 1e-4:
            break
    rest = [n for n in graph.nodes if n not in trunk_set]
    # A room's target hangs from the trunk room it is attached to. That room is not at the bottom of the band: a
    # trail stands at its own position (`trail_p` unless its text says otherwise), water at 0. So a room of the
    # trail's own position stands level with the trail, a peak at the summit level, a valley BELOW the trail, by
    # at most `floor_below`.
    reference = {}
    lowest_foot = min(held.values()) if held else -math.inf
    for n in rest:
        at = attach[n]
        if at is None:
            ref = 0.0
        elif graph.water(at):
            ref = 0.0
        elif text_p[at] is not None and text_conf[at] >= params["explicit_conf"]:
            ref = min(0.5, max(0.1, text_p[at]))
        else:
            ref = params["trail_p"]
        reference[n] = ref
        base = floor[n]
        if verdict_p[n] >= ref:
            target[n] = base + (verdict_p[n] - ref) / (1.0 - ref) * (summit[n] - base)
        else:
            target[n] = base - (ref - verdict_p[n]) / ref * params["floor_below"]
        floor[n] = base - (params["floor_below"] if ref > 0 else 0.0)
        target[n] = max(target[n], lowest_foot)      # no valley lies under the feet of the mountains
        weight[n] = 0.15 + confidence[n]
    for n in trunk:
        target[n] = trunk_height[n]
    all_held = dict(held)
    all_held.update(trunk_height)

    # What can be walked or climbed from the held rooms, no exit a ledge of more than `ledge_max`; a target outside
    # it is cut to it (and a peak cut this way gets its summit beside it).
    # An exit may be a ledge only where something says so: a way up or down, a CLIMB exit, a way through a cave,
    # a text that says cliff or steep along it, two rooms whose texts stand `class_jump` apart, the way onto a room
    # that says it is a peak. Every other exit is walked, and a target is cut to what that allows from the trunk,
    # upwards and downwards; a peak cut this way has its summit beside it (place_cues()).
    entry = {}
    for n in rest:
        if (text_p[n] is not None and text_conf[n] >= params["explicit_conf"] and text_p[n] >= params["peak_p"]
                and previous.get(n) is not None and verdict_p[previous[n]] < params["peak_p"]):
            entry[(n, previous[n]) if n < previous[n] else (previous[n], n)] = n
    explained = {}
    for key, edge in graph.edges.items():
        a, b = key
        steep = any(v["steep"] for v in cue_rises(edge, target, floor, summit, graph.limit(edge, params)))
        jump = (text_p.get(a) is not None and text_p.get(b) is not None and abs(verdict_p[a] - verdict_p[b]) >= params["class_jump"])
        explained[key] = ("" if edge.get("deck") else "through a cave" if edge["via"] else "way up or down" if graph.vertical(edge) else
                          "CLIMB exit" if "CLIMB" in edge["flags"] else "the hand's file says so" if key in hand_steep else
                          "the text says steep" if steep else
                          "valley beside height" if jump else "the way onto a peak" if key in entry else "")

    def cap(edge):
        key = (edge["a"], edge["b"])
        if not explained[key]:
            return graph.limit(edge, params)
        return max(ledge_most(explained[key], params, params["ledge_max"]), graph.limit(edge, params))

    lowest, highest = walk_bounds(graph, all_held, cap)
    wanted = dict(target)
    cut = {}
    for n in rest:
        low, high = lowest.get(n, -math.inf), highest.get(n, math.inf)
        if target[n] > high or target[n] < low:
            cut[n] = target[n] - min(max(target[n], low), high)
            target[n] = min(max(target[n], low), high)
    # FEAT.52 (A): the rooms round a peak the soft ledges cut rise towards it (a target, never a bound: the solve
    # settles them), within what they may walk to.
    lifted = peak_lifts(graph, cut, verdict_p, params, set(all_held), explained)
    for n, lift in lifted.items():
        target[n] = min(target[n] + lift, highest.get(n, math.inf))
    all_edges = edges_for(graph.nodes, target, floor, summit, False)
    for row in all_edges:
        if row["a"] in trunk_set and row["b"] in trunk_set:
            row["price"] = 0.0          # both held: nothing to charge
    height, rounds = solve_sides(graph.nodes, all_held, all_edges)
    height = settle_water(height, all_held, flows, zone["lakes"], params)
    # Where the channel leaves the area, the room outside is held at today's height, and the water must not rise
    # into it: the last room inside is raised over it, and the rooms upstream of that as far as needed. (The one
    # place the seam is pinned to the outside: a river is one line across it.)
    outlets = []
    if channel is not None and today is not None:
        for up, lower in channel:
            n = graph.node_of.get(up)
            if n is not None and lower not in mask and lower in rooms and today.inside(rooms[lower]["x"], rooms[lower]["y"]):
                least = today.at(rooms[lower]["x"], rooms[lower]["y"]) + 0.02
                if height[n] < least:
                    outlets.append({"room": n, "outside": lower, "raised_by": least - height[n]})
                    height[n] = least
        for _ in range(len(flows) + 1):
            moved = False
            for upper, lower in flows:
                if height[upper] < height[lower] + 0.02:
                    height[upper] = height[lower] + 0.02
                    moved = True
            if not moved:
                break
    toward = {n: previous.get(n) for n in graph.nodes}
    return {"main": main, "excluded": excluded, "mazes": mazes, "maze_rooms": maze_rooms, "readings": readings, "stored": valid, "toward": toward,
            "stale": stale, "graph": graph, "zone": zone, "held": held, "trunk": trunk_set, "trunk_target": trunk_target,
            "attach": attach, "off": attach_cost, "floor": floor, "summit": summit, "p": verdict_p, "by": by, "anchor": anchor,
            "confidence": confidence, "text_p": text_p, "text_conf": text_conf, "hint": hint, "wanted": wanted,
            "target": target, "cut": cut, "walk": (lowest, highest), "height": height, "edges": all_edges,
            "trunk_edges": trunk_edges, "flows": flows, "banks": banks, "rounds": rounds, "outlets": outlets,
            "hand_sides": {"rows": sides, "left": sides_left, "steep": hand_steep} if hand_sides else None}


def torn_exits(plain, found, params):
    """The exits the hand's sides tore: walked in `plain` (the reading without them: within the exit's limit, or
    no more than half a unit over it, as the list of climbs counts) and further over in `found` (the reading with
    them), an exit a side itself stands apart left out. As (a, b) node pairs, a < b."""
    graph, steep = found["graph"], found["hand_sides"]["steep"]
    torn = set()
    for key, edge in graph.edges.items():
        a, b = key
        if key in steep or a not in plain["height"] or b not in plain["height"]:
            continue
        limit = graph.limit(edge, params)
        was, now = abs(plain["height"][b] - plain["height"][a]), abs(found["height"][b] - found["height"][a])
        if was <= limit + 0.5 and now > limit + 0.5:
            torn.add(key)
    return torn


def hand_side_rows(graph, hand_sides):
    """The hand's sides as rows of the solve: ([{upper, lower, least, most, entry}] by node, [what was left out and
    why]). `hand_sides`: [{upper, lower, least, most}] by room id (relief_hand.json, `areas.<name>.sides`): a person
    read the two rooms' texts and says the upper stands at least `least` over the lower ("a daunting cliff looms to
    the north": 16), at most `most` ("rise up slightly": 2.4), or both ("a lush river valley": on its river's bank).
    The two rooms need no exit between them and need not stand side by side. `keep`: "upper" or "lower", the room
    that stays (read_area()). Left out: a room the reading does not read (enclosed, in a client space, on another
    level), two rooms of one maze (one place, one height)."""
    rows, left = [], []
    for number, entry in enumerate(hand_sides or []):
        upper, lower = graph.node_of.get(entry["upper"]), graph.node_of.get(entry["lower"])
        if upper is None or lower is None:
            left.append({"entry": number, "why": "a room the reading does not read"})
        elif upper == lower:
            left.append({"entry": number, "why": "the two rooms are one place (a maze)"})
        elif entry.get("generated") and graph.water(upper) and graph.water(lower):
            # the water's levels are the channel's and the lakes', settled exactly after the solve (settle_water())
            left.append({"entry": number, "why": "both rooms are water: the channel and the lakes have its levels"})
        else:
            rows.append({"upper": upper, "lower": lower, "entry": number, "keep": entry.get("keep") or None,
                         "generated": bool(entry.get("generated")),
                         "least": None if entry.get("least") is None else float(entry["least"]),
                         "most": None if entry.get("most") is None else float(entry["most"])})
    return rows, left


def hand_sides_report(result, hand_sides, rooms, key_of):
    """What the hand's sides came to (report.hand_sides): per side the rise of the upper over the lower and whether
    its bounds are met (a held pair, or water that must flow down, may stand against it)."""
    told = result.get("hand_sides")
    if told is None:
        return None
    height, rows = result["height"], []
    for row in told["rows"]:
        entry = hand_sides[row["entry"]]
        rise = height[row["upper"]] - height[row["lower"]]
        met = (row["least"] is None or rise >= row["least"] - 1e-6) and (row["most"] is None or rise <= row["most"] + 1e-6)
        rows.append({"upper": key_of[entry["upper"]], "lower": key_of[entry["lower"]],
                     "names": "%s over %s" % (rooms[entry["upper"]]["name"], rooms[entry["lower"]]["name"]),
                     "least": row["least"], "most": row["most"], "keep": row["keep"], "rise": round(rise, 2), "met": bool(met),
                     "heights": [round(height[row["upper"]], 2), round(height[row["lower"]], 2)]})
        if row["generated"]:
            rows[-1]["generated"] = True
        if not met:
            # What stands against it, as far as the reading knows: a room it holds, the main trail, the water.
            graph, spine, held = result["graph"], set(result["zone"]["spine"]), result["held"]
            ends = (row["upper"], row["lower"])
            rows[-1]["order_kept"] = bool(rise > 1e-6) if row["least"] is not None and rise < row["least"] else True
            rows[-1]["against"] = ("both rooms are held (the area's feet and edge, at the heightmap's level)" if all(n in held for n in ends) else
                                   "the main trail, held from foot to foot over the pass, stands so" if row["generated"] and all(n in spine for n in ends) else
                                   "one room is held (a foot or the edge) and the other is bound to it" if any(n in held for n in ends) else
                                   "the water's level is the channel's, settled after the solve" if any(graph.water(n) for n in ends) else
                                   "a room of the main trail stays where it stood" if row["generated"] and any(n in spine for n in ends) else "")
    return {"sides": len(hand_sides), "met": sum(1 for row in rows if row["met"]),
            "not_met": [row for row in rows if not row["met"]],
            "left_out": [dict(item, upper=key_of[hand_sides[item["entry"]]["upper"]], lower=key_of[hand_sides[item["entry"]]["lower"]])
                         for item in told["left"]],
            "rows": rows}


def calibrate(read, params, reference, log_to=None, only=None):
    """The reading made no flatter than the reference: `read(params)` is run with the pass level lifted, a round at
    a time, until the 95% level of the read rooms' heights reaches `reference["p95"]` -- one scalar, the zone's own
    (every band hangs from the trunk), so nothing is stretched after the solve and no river or trail is bent. The
    pass level is never lifted over the heightmap's highest point under the main trail. Returns (the result, the
    rounds as [{pass_level, p95}])."""
    result = read(params)
    rounds = []

    def level_of(found):
        graph = found["graph"]      # `only`: the area the reference speaks of, where others are read with it
        return float(np.percentile([found["height"][graph.node_of[i]] for i in sorted(found["main"]) if only is None or i in only], 95))

    rounds.append({"pass_level": round(result["zone"]["pass_level"], 2), "p95": round(level_of(result), 2)})
    if not reference or reference.get("p95") is None or params.get("pass_level") is not None:
        return result, rounds
    wanted = float(reference["p95"])
    most = result["zone"]["spine_top"]
    gain = float(params["calibrate_gain"])
    for _ in range(int(params["calibrate_rounds"])):
        last = rounds[-1]
        if last["p95"] >= wanted - 0.05 or last["pass_level"] >= most - 1e-6:
            break
        if len(rounds) > 1 and abs(rounds[-1]["pass_level"] - rounds[-2]["pass_level"]) > 1e-6:
            slope = (rounds[-1]["p95"] - rounds[-2]["p95"]) / (rounds[-1]["pass_level"] - rounds[-2]["pass_level"])
            gain = slope if slope > 0.1 else gain
        level = min(most, last["pass_level"] + (wanted - last["p95"]) / gain + 0.05)
        tried = dict(params)
        tried["pass_level"] = level
        result = read(tried)
        rounds.append({"pass_level": round(level, 2), "p95": round(level_of(result), 2)})
        if log_to:
            log_to("  the pass level lifted to %.1f: the rooms' 95%% level %.1f (wanted %.1f)" % (level, rounds[-1]["p95"], wanted))
    return result, rounds


def blend_ring(rooms, mask, result, today, params, in_space=None, channel=None):
    """The seam. The rooms outside the area keep today's height, and today's land beside the area may stand far
    from the reading's (the heightmap's misplaced crest lifted both sides of the seam; the reading lowers one).
    So the rooms outside within a few exits of the area take a share of the move the reading made at the seam,
    fading to nothing: an exit of depth for every `ring_grade` units of the move (`ring_min` at least, `ring_max`
    at most), the share falling evenly with every exit from the seam (so the seam's own step is one share of the
    move, as every step of the ring is), then evened out between the rooms of one depth where two seams' rings
    meet (not at the seam itself). A ring room keeps its own relief: today's height plus its share.
    Returns {room id: {"height", "today", "move", "depth"}} and the seam's report."""
    graph, height = result["graph"], result["height"]
    if today is None:
        return {}, {"rooms": 0}

    def on_the_land(j):
        room = rooms.get(j)
        return (room is not None and j not in mask and room["z"] == 0 and room["terrain"] not in ENCLOSED
                and (in_space is None or j not in in_space))

    def today_of(j):
        return today.at(rooms[j]["x"], rooms[j]["y"])

    links = collections.defaultdict(set)

    def beside(i, j, letter):
        return letter in STEP and max(abs(rooms[j]["x"] - rooms[i]["x"]), abs(rooms[j]["y"] - rooms[i]["y"])) <= 2

    moved = {i: height[graph.node_of[i]] - today_of(i) for i in result["main"]}
    seam = collections.defaultdict(list)
    for i in sorted(result["main"]):
        for letter, j, _ in exits_of(rooms[i]):
            if on_the_land(j) and beside(i, j, letter) and today.inside(rooms[j]["x"], rooms[j]["y"]):
                seam[j].append(i)
                links[j].add(i)
    # How far each room outside is from the seam, in exits, and the move it fades: the seam rooms' own moves,
    # blended by how near each lies on the grid (so two seams side by side that moved differently share out the
    # difference between them rather than meeting at a step).
    sources = {}
    for j in sorted(seam):
        move = sum(moved[i] for i in seam[j]) / len(seam[j])
        if abs(move) >= params["ring_least"]:
            sources[j] = move
    # Depth is counted on the grid, from the area's own rooms at the seam (a cliff's way down joins two rooms that
    # lie side by side; counted in exits the one would be at depth 2 and the other at 13, and the fade would put
    # a step between them that is nobody's): the rooms are found by walking the exits, any exit.
    inside = sorted({i for j in sources for i in seam[j]})

    def away(j):
        return min(math.hypot(rooms[j]["x"] - rooms[i]["x"], rooms[j]["y"] - rooms[i]["y"]) for i in inside)

    depth = {j: away(j) for j in sources}
    frontier = sorted(sources)
    while frontier:
        further = []
        for j in frontier:
            for letter, k, _ in exits_of(rooms[j]):
                if (not on_the_land(k) or not today.inside(rooms[k]["x"], rooms[k]["y"])
                        or max(abs(rooms[k]["x"] - rooms[j]["x"]), abs(rooms[k]["y"] - rooms[j]["y"])) > 2):
                    continue
                links[j].add(k)
                links[k].add(j)
                if k not in depth and away(k) <= params["ring_max"] + 1:
                    depth[k] = away(k)
                    further.append(k)
        frontier = further
    share = {}
    for j in sorted(depth):
        total = mass = 0.0
        for k, move in sources.items():
            away = (rooms[j]["x"] - rooms[k]["x"]) ** 2 + (rooms[j]["y"] - rooms[k]["y"]) ** 2
            w = 1.0 / (away * away + 0.01)
            total += w * move
            mass += w
        move = total / mass
        reach = min(params["ring_max"], max(params["ring_min"], math.ceil(abs(move) / params["ring_grade"])))
        value = move * max(0.0, 1.0 - depth[j] / (reach + 1.0))
        if abs(value) > 0.05:
            share[j] = value
    depth = {j: d for j, d in depth.items() if j in share}
    ring = {j: {"height": today_of(j) + share[j], "today": today_of(j), "move": share[j], "depth": round(depth[j], 1)} for j in sorted(depth)}
    # The channel's order in the ring (`channel`: the bake's): a ring room the water flows out of does not stand
    # under the room it flows into, which may be a room beyond the ring at today's height: it is raised to it.
    raised = set()
    if channel:
        def level(j):
            if j in ring:
                return ring[j]["height"]
            if j in graph.node_of:
                return height[graph.node_of[j]]
            return today_of(j) if j in rooms and today.inside(rooms[j]["x"], rooms[j]["y"]) else None

        pairs = [(up, lower) for up, lower in channel if up in ring]
        for _ in range(len(pairs) + 1):
            changed = False
            for up, lower in pairs:
                below = level(lower)
                if below is not None and ring[up]["height"] < below:
                    ring[up]["height"] = below
                    ring[up]["move"] = below - ring[up]["today"]
                    raised.add(up)
                    changed = True
            if not changed:
                break
        share = {j: ring[j]["move"] for j in ring}
    # A way up or down keeps its order (FIX.125 P3): the room an `u` exit leads to never stands under the room it
    # leaves, whatever the shares did (they fade by the grid, blind to the way: 7027 Bruinen River Bluff came out under
    # 7051 Edge of the Moors). A ring room is moved, never a room beyond it: an upper of the ring is raised to its lower,
    # else a lower of the ring let down to its upper. Only the order is kept; how far apart the client decides.
    def level_of(j):
        if j in ring:
            return ring[j]["height"]
        if j in graph.node_of:
            return height[graph.node_of[j]]
        return today_of(j) if j in rooms and today.inside(rooms[j]["x"], rooms[j]["y"]) else None

    ordered = []
    for j in sorted(ring):
        for letter, k, _ in exits_of(rooms[j]):
            if letter in ("u", "d") and k in rooms and max(abs(rooms[k]["x"] - rooms[j]["x"]), abs(rooms[k]["y"] - rooms[j]["y"])) <= 3:
                pair = (j, k) if letter == "u" else (k, j)
                if pair not in ordered:
                    ordered.append(pair)
    reordered = set()
    for _ in range(len(ordered) + 1):
        changed = False
        for lower, upper in ordered:
            low, high = level_of(lower), level_of(upper)
            if low is None or high is None or high >= low:
                continue
            if upper in ring:
                ring[upper]["height"] = low
                ring[upper]["move"] = low - ring[upper]["today"]
                reordered.add(upper)
            elif lower in ring:
                ring[lower]["height"] = high
                ring[lower]["move"] = high - ring[lower]["today"]
                reordered.add(lower)
            else:
                continue
            changed = True
        if not changed:
            break
    if reordered:
        share = {j: ring[j]["move"] for j in ring}

    def step_rows(height_of):
        rows = []
        for j in sorted(seam):
            for i in seam[j]:
                rows.append((abs(height_of(j) - height[graph.node_of[i]]), i, j))
        return rows

    before = step_rows(today_of)
    after = step_rows(lambda j: ring[j]["height"] if j in ring else today_of(j))
    inner = [abs(ring[j]["height"] - (ring[k]["height"] if k in ring else today_of(k))) for j in ring for k in links[j] if k not in moved]
    report = {"rooms": len(ring), "deepest": round(max(depth.values()), 1) if depth else 0,
              "water_raised_to_the_room_it_flows_into": len(raised),
              "ways_up_put_in_order": len(reordered),
              "seam_exits": len(before),
              "step_at_the_seam_before": {"max": round(max((v for v, _, _ in before), default=0.0), 1),
                                          "over_4.6": sum(1 for v, _, _ in before if v > 4.6)},
              "step_at_the_seam_after": {"max": round(max((v for v, _, _ in after), default=0.0), 1),
                                         "over_4.6": sum(1 for v, _, _ in after if v > 4.6)},
              "steepest_step_in_the_ring": round(max(inner, default=0.0), 1),
              # What the reading adds to today's own steps there: the difference of two neighbours' moves.
              "added_at_the_seam": round(max((abs(share[j] - moved[i]) for j in depth for i in seam.get(j, [])), default=0.0), 1),
              "added_in_the_ring": round(max((abs(share[j] - share.get(k, 0.0)) for j in depth for k in links[j] if k not in moved), default=0.0), 1),
              "largest_move": round(max((abs(v["move"]) for v in ring.values()), default=0.0), 1),
              "worst": [{"outside": rooms[j]["name"], "inside": rooms[i]["name"], "at": [rooms[j]["x"], rooms[j]["y"]],
                         "before": round(next(v for v, a, b in before if a == i and b == j), 1), "after": round(v, 1)}
                        for v, i, j in sorted(after, reverse=True)[:8]]}
    return ring, report


# --- What came of it: classes, flags, exits, climbs, cues ------------------------------------------------------------

def class_of(result, n):
    graph, readings = result["graph"], result["readings"]
    if graph.water(n):
        return "river"
    if result["by"][n] == "inferred":
        return band(result["p"][n])
    said = [readings[i] for i in graph.members[n] if readings[i]["p"] is not None]
    if len(said) == 1 and said[0]["class"]:
        return said[0]["class"]
    return band(result["p"][n])


def room_flags(result, n, params):
    """Who is outvoted on a room: (flag or "", score). check-reading: the zone and the heightmap against a weak
    text; zone-wrong: the text and the heightmap against the zone; heightmap-off: the text and the zone against
    the heightmap."""
    graph = result["graph"]
    p_text, conf = result["text_p"][n], result["text_conf"][n]
    if p_text is None or graph.water(n):
        return "", 0.0
    p_dem = result["hint"][n][0]
    expected = TERRAIN_P.get(graph.terrain(n), 0.4)
    zone_gap = max(0.0, abs(p_text - expected) - 0.3)
    walked = abs(result["cut"].get(n, 0.0)) if p_text < 0.8 else 0.0     # a peak cut has its summit beside it
    band_height = max(result["summit"][n] - result["floor"][n], 1.0)
    zone_against = zone_gap >= params["flag_gap"] - 0.3 + 0.1 or walked / band_height >= params["flag_gap"]
    zone_score = max(zone_gap, walked / band_height)
    dem_gap = abs(p_text - p_dem) if p_dem is not None else 0.0
    dem_against = dem_gap >= params["flag_gap"]
    same_side = p_dem is not None and (p_text - expected) * (p_text - p_dem) > 0
    if zone_against and dem_against and same_side and conf < params["explicit_conf"]:
        return "check-reading", (1.0 - conf) * max(zone_score, dem_gap)
    if zone_against and not dem_against and conf >= params["explicit_conf"]:
        return "zone-wrong", conf * zone_score
    if dem_against and not zone_against:
        return "heightmap-off", conf * dem_gap
    if zone_against and dem_against:
        return "check-reading", (1.0 - 0.5 * conf) * max(zone_score, dem_gap)
    return "", 0.0


def exit_table(result, heightmap, params, key_of):
    """Every exit the text speaks of, with the three signs side by side and the verdict; and the climbs."""
    graph, rooms, height = result["graph"], result["graph"].rooms, result["height"]
    blurred = heightmap.blur(1.0)
    table, climbs = [], []
    # A way up or down that a side stands half a storey or more apart is a climb to draw, though it could be walked:
    # "the exits down should form a real ladder" (the user, 2026-10-08). The layer then places its ledge and the bake
    # puts the way into the land; without sides nothing is listed that was not.
    ladder = {frozenset((r["upper"], r["lower"])) for r in (result.get("hand_sides") or {}).get("rows", [])
              if r["least"] is not None and r["least"] >= LADDER_LEAST}
    for row in result["edges"]:
        a, b, edge = row["a"], row["b"], row["edge"]
        step = height[b] - height[a]
        dem_step = heightmap.at(rooms[b]["x"], rooms[b]["y"], blurred) - heightmap.at(rooms[a]["x"], rooms[a]["y"], blurred)
        dem_sign = (dem_step > params["exit_dem_min"]) - (dem_step < -params["exit_dem_min"])
        letter = next((l for (node, l) in edge["dirs"] if node == a), None) or next((OPPOSITE.get(l, "?") for (node, l) in edge["dirs"]), "?")
        if row["votes"]:
            text, zone = row["text_sign"], row["zone_sign"]
            flag = ""
            if text and zone and text != zone:
                flag = "zone-wrong" if dem_sign == text else ("check-reading" if dem_sign == zone else "text-zone")
            elif text and dem_sign and text != dem_sign:
                flag = "heightmap-off"
            best = max(row["votes"], key=lambda v: v["w"])
            table.append({"a": key_of[a], "b": key_of[b], "dir": letter, "text": text, "zone": zone, "dem": dem_sign,
                          "rise": round(step, 2), "by": best["by"], "evidence": best["evidence"],
                          "said_in": key_of[best["room"]], "said_name": rooms[best["room"]]["name"],
                          "to_name": rooms[b if graph.node_of[best["room"]] == a else a]["name"],
                          "exit": best["letter"], "kind": best["kind"], "zone_step": round(row["zone_step"], 1),
                          "dem_step": round(dem_step, 1), "flag": flag,
                          "score": round(min(1.0, abs(row["said"])) * (abs(row["zone_step"]) if flag in ("zone-wrong", "text-zone", "check-reading") else abs(dem_step)), 1) if flag else 0.0})
        rung = graph.vertical(edge) and frozenset((a, b)) in ladder and abs(step) >= LADDER_LEAST - 0.05
        if abs(step) > row["limit"] + 0.5 or rung:
            why = row.get("why") or ("way up or down" if graph.vertical(edge) else "CLIMB exit" if "CLIMB" in edge["flags"] else "")
            if not why:
                # Nothing says why: what forces it is named instead.
                on_trunk = (a in result["trunk"]) + (b in result["trunk"])
                maze = len(graph.members[a]) > 1 or len(graph.members[b]) > 1
                why = ("forced: on the trunk, between two held rooms" if on_trunk == 2 else "forced: a maze's one height" if maze else
                       "forced: a room beside the held trunk" if on_trunk == 1 else "forced: two readings apart")
            upper, lower = (b, a) if step > 0 else (a, b)
            climbs.append({"upper": key_of[upper], "lower": key_of[lower], "upper_name": rooms[upper]["name"],
                           "lower_name": rooms[lower]["name"], "at": [rooms[upper]["x"], rooms[upper]["y"]],
                           "dir": letter, "drop": round(abs(step), 1), "limit": row["limit"], "why": why,
                           "road": "ROAD" in edge["flags"]})
    climbs.sort(key=lambda c: -c["drop"])
    return table, climbs


def place_cues(result, heightmap, params, key_of, taken):
    """The directional cues placed on the grid beside their rooms: a high or a low point in the first cell without
    a room, at the heightmap's own high or low where it has one that way, else by the room's headroom; and the
    summit beside a peak that could not be walked up to its level. `taken`: every cell a room of the map stands in."""
    graph, rooms, height = result["graph"], result["graph"].rooms, result["height"]
    blurred = heightmap.blur(1.0)
    cues, relations = [], 0
    reach = int(params["cue_reach"])
    for i in sorted(result["main"]):
        n = graph.node_of[i]
        room = rooms[i]
        h, floor, summit = height[n], result["floor"][n], result["summit"][n]
        for cue in result["readings"][i]["dirs"]:
            if cue["kind"] not in ("high", "low") or cue["far"] or cue["dir"] not in STEP:
                continue
            dx, dy = STEP[cue["dir"]]
            free = next(((room["x"] + dx * k, room["y"] + dy * k) for k in range(1, reach + 1)
                         if (room["x"] + dx * k, room["y"] + dy * k) not in taken), None)
            if free is None or (room["x"] + dx, room["y"] + dy) in taken and any(
                    letter in cue["dir"] for letter in room["exs"]):
                relations += 1
                if free is None:
                    continue
            # The heightmap's own point that way: within reach, inside a cone of 45 degrees, prominent enough.
            here = heightmap.at(room["x"], room["y"], blurred)
            best = None
            for ox in range(-reach, reach + 1):
                for oy in range(-reach, reach + 1):
                    if not (ox or oy) or math.hypot(ox, oy) > reach + 0.5:
                        continue
                    cos = (ox * dx + oy * dy) / (math.hypot(ox, oy) * math.hypot(dx, dy))
                    cell = (room["x"] + ox, room["y"] + oy)
                    if cos < 0.7 or cell in taken or not heightmap.inside(*cell):
                        continue
                    value = heightmap.at(cell[0], cell[1], blurred)
                    if best is None or (value > best[0] if cue["kind"] == "high" else value < best[0]):
                        best = (value, cell)
            agrees = best is not None and ((best[0] - here) if cue["kind"] == "high" else (here - best[0])) >= params["cue_prominence"]
            if cue["kind"] == "high":
                by_text = h + min(max(params["cue_share"] * (summit - h), params["cue_min"]), params["cue_max"])
                at, value = (best[1], min(max(heightmap.at(*best[1]), h + params["cue_min"]), h + params["cue_max"])) if agrees else (free, by_text)
            else:
                by_text = min(h - 3.0, max(floor - 3.0, h - min(max(params["cue_share"] * (h - floor), params["cue_min"]), params["cue_max"])))
                at, value = (best[1], max(min(heightmap.at(*best[1]), h - 3.0), h - params["cue_max"])) if agrees else (free, by_text)
            cues.append({"room": key_of[i], "dir": cue["dir"], "kind": cue["kind"], "at": [at[0], at[1]],
                         "height": round(value, 1), "by": "heightmap" if agrees else "text", "agrees": bool(agrees),
                         "evidence": cue["evidence"]})
    for n, amount in sorted(result["cut"].items()):
        if amount < params["cue_min"] or result["p"][n] < 0.8:
            continue
        room = rooms[n]
        around = [(heightmap.at(room["x"] + ox, room["y"] + oy), (room["x"] + ox, room["y"] + oy))
                  for ox in (-1, 0, 1) for oy in (-1, 0, 1) if (ox or oy) and (room["x"] + ox, room["y"] + oy) not in taken]
        if not around:
            continue
        at = max(around)[1]
        cues.append({"room": key_of[n], "dir": "", "kind": "summit", "at": [at[0], at[1]],
                     "height": round(min(result["wanted"][n], height[n] + params["cue_max"]), 1), "by": "walk", "agrees": False,
                     "evidence": "the room stands %.0f under its summit level: the summit is beside it" % amount})
    # Cues of one kind within two cells are one: the highest high, the lowest low.
    merged = []
    for cue in sorted(cues, key=lambda c: (c["kind"] == "low", -c["height"] if c["kind"] != "low" else c["height"])):
        if any(m["kind"] == cue["kind"] and max(abs(m["at"][0] - cue["at"][0]), abs(m["at"][1] - cue["at"][1])) <= 2 for m in merged):
            continue
        merged.append(cue)
    cell_height = {(rooms[i]["x"], rooms[i]["y"]): height[graph.node_of[i]] for i in result["main"]}
    kept = []
    for cue in merged:
        around = [cell_height[(cue["at"][0] + ox, cue["at"][1] + oy)] for ox in (-1, 0, 1) for oy in (-1, 0, 1)
                  if (cue["at"][0] + ox, cue["at"][1] + oy) in cell_height]
        if cue["kind"] != "low" and around and cue["height"] < max(around) + 3.0:
            cue["height"] = round(max(around) + 3.0, 1)
        if cue["kind"] == "low" and around and cue["height"] > min(around) - 1.0:
            cue["height"] = round(min(around) - 1.0, 1)
        kept.append(cue)
    bottom = min(result["held"].values()) if result["held"] else -math.inf
    for cue in kept:
        if cue["kind"] == "low":
            cue["height"] = round(max(cue["height"], bottom), 1)     # no low point under the feet of the mountains
    kept.sort(key=lambda c: (c["at"][0], c["at"][1], c["kind"]))
    return kept, {"read": len(cues), "placed": len(kept), "beside_a_room": relations,
                  "at_the_heightmaps_point": sum(1 for c in kept if c["by"] == "heightmap")}


def quantiles(values):
    values = np.asarray(sorted(values), dtype=np.float64)
    if not len(values):
        return {}
    return {"min": round(float(values[0]), 1), "p5": round(float(np.percentile(values, 5)), 1),
            "median": round(float(np.percentile(values, 50)), 1), "p95": round(float(np.percentile(values, 95)), 1),
            "max": round(float(values[-1]), 1)}


def build_output(result, rooms, mask, key_of, heightmap, today, params, area, inputs, taken, ring=None, seams=None,
                 calibration=None, reference=None, area_of=None):
    """The file's content (docs/current/map-knowledge.md, "The relief reading"). `ring`, `seams`: blend_ring()'s; `calibration`:
    calibrate()'s rounds; `reference`: the area's frozen "not flatter than"."""
    graph, zone, height = result["graph"], result["zone"], result["height"]
    lowest, highest = result["walk"]
    exits, climbs = exit_table(result, heightmap, params, key_of)
    cues, cue_report = place_cues(result, heightmap, params, key_of, taken)
    spine_index = {n: k for k, n in enumerate(zone["spine"])}
    out_rooms = {}
    flagged = []
    classes = collections.Counter()
    by_count = collections.Counter()
    for i in sorted(result["main"], key=lambda i: key_of[i]):
        n = graph.node_of[i]
        room, reading = rooms[i], result["readings"][i]
        x, y = room["x"], room["y"]
        rank, low, high = result["hint"][n]
        cls = class_of(result, n)
        flag, score = room_flags(result, n, params)
        src = ("anchor" if n in result["held"] else "hand" if result["by"][n] == "hand" else "maze" if len(graph.members[n]) > 1 else
               ("river" if n in zone["rivers"] else "spine") if n in result["trunk"] else
               "walk" if n in result["cut"] else "inferred" if result["by"][n] == "inferred" else "target")
        entry = {
            "name": room["name"], "at": [x, y], "terrain": room["terrain"],
            "text": {"p": reading["p"], "class": reading["class"], "conf": reading["conf"], "by": reading["by"],
                     "evidence": reading["evidence"]},
            "zone": {"flank": zone["flank"][n], "along": round(zone["along"][n], 3),
                     "attach": key_of[result["attach"][n]] if result["attach"][n] is not None else None,
                     "off": int(result["off"].get(n, 0)), "floor": round(result["floor"][n], 1),
                     "summit": round(result["summit"][n], 1),
                     "walk": [round(lowest.get(n, height[n]), 1), round(highest.get(n, height[n]), 1)]},
            "dem": {"height": round(heightmap.at(x, y), 1), "low": round(low, 1), "high": round(high, 1),
                    "p": None if rank is None else round(rank, 2), "aspect": heightmap.aspect(x, y)},
            "p": round(result["p"][n], 3), "class": cls, "confidence": round(result["confidence"][n], 2),
            "by": result["by"][n], "evidence": reading["evidence"], "flags": [flag] if flag else [],
            "target": round(result["wanted"][n], 1), "height": round(height[n], 1),
            "today": round(today.at(x, y), 1) if today is not None else None, "src": src}
        if reading["by"] == "read" and reading["rules"]["p"] is not None:
            entry["text"]["rules_p"] = reading["rules"]["p"]
        if n in spine_index:
            entry["spine"] = spine_index[n]
        if result["toward"].get(n) is not None:
            entry["toward"] = key_of[result["toward"][n]]
        if len(graph.members[n]) > 1:
            entry["maze"] = key_of[n]
        if reading["dirs"]:
            entry["dirs"] = [{"dir": d["dir"], "kind": d["kind"], "far": d["far"], "by": d["by"]} for d in reading["dirs"]]
        if area_of and i in area_of:
            entry["area"] = area_of[i]          # read with the area, a room of another's mask
        if n in graph.decks:
            # A bridge: where its banks and the water under it stand, and what its own text was read as.
            entry["bridge"] = {"banks": [key_of[m] for m in graph.decks[n]["banks"]],
                               "bank_heights": [round(height[m], 1) for m in graph.decks[n]["banks"]],
                               "water_under": [key_of[m] for m in graph.decks[n]["under"]],
                               "over_the_water": round(height[n] - max(height[m] for m in graph.decks[n]["under"]), 1) if graph.decks[n]["under"] else None,
                               "text_said": reading.get("bridge")}
        out_rooms[key_of[i]] = entry
        classes[cls if result["by"][n] != "inferred" else "inferred"] += 1
        by_count[result["by"][n]] += 1
        if flag:
            flagged.append((score, flag, key_of[i]))
    flagged.sort(reverse=True)
    main_ids = sorted(result["main"])
    by_room = {key_of[i]: i for i in main_ids}
    solved = [height[graph.node_of[i]] for i in main_ids]
    dem_under = [heightmap.at(rooms[i]["x"], rooms[i]["y"]) for i in main_ids]
    today_under = [today.at(rooms[i]["x"], rooms[i]["y"]) for i in main_ids] if today is not None else []
    uphill = sum(1 for u, d in result["flows"] if height[d] > height[u] + 1e-6)
    ups = [(height[e["up"]] - height[e["a"] if e["up"] == e["b"] else e["b"]]) for e in graph.edges.values() if e["up"] is not None]
    peaks = [n for n in graph.nodes if class_of(result, n) == "peak" and result["by"][n] != "inferred"]
    valleys = [n for n in graph.nodes if class_of(result, n) == "valley" and result["by"][n] != "inferred"]

    def over_neighbours(nodes, of):
        values = [of(n) - sum(of(m) for m, _ in graph.near[n]) / len(graph.near[n]) for n in nodes if graph.near[n]]
        return round(float(np.mean(values)), 1) if values else None

    def today_of(n):
        return today.at(rooms[n]["x"], rooms[n]["y"])

    reasons = collections.Counter(result["excluded"].values())
    both = [(result["readings"][i]["rules"]["p"], result["readings"][i]["read_p"], result["readings"][i]["rules"]["conf"]) for i in main_ids
            if result["readings"][i].get("read_p") not in ("none", None) and result["readings"][i]["rules"]["p"] is not None
            and rooms[i]["terrain"] not in WATERY]
    sure = [(a, b) for a, b, c in both if c >= params["explicit_conf"]]
    read_all = [i for i in main_ids if result["readings"][i].get("read_p") != "none" and rooms[i]["terrain"] not in WATERY]
    against = {
        "rooms_read_by_a_model": len(read_all),
        "the_model_found_nothing_said": sum(1 for i in read_all if result["readings"][i]["read_p"] is None),
        "of_those_the_rules_spoke_of": sum(1 for i in read_all if result["readings"][i]["read_p"] is None and result["readings"][i]["rules"]["p"] is not None),
        "both_spoke": len(both),
        "within_0.2": sum(1 for a, b, _ in both if abs(a - b) < 0.2),
        "mean_gap": round(float(np.mean([abs(a - b) for a, b, _ in both])), 3) if both else None,
        "rules_sure_and_both_spoke": len(sure),
        "rules_sure_within_0.2": sum(1 for a, b in sure if abs(a - b) < 0.2),
        "rules_sure_corrected_by_the_reading": sum(1 for a, b in sure if abs(a - b) >= params["reading_gap"])}
    report = {
        "rooms": {"mask": len(mask), "main": len(result["main"]), "excluded": dict(sorted(reasons.items())),
                  "mazes": [{"name": rooms[g[0]]["name"], "rooms": len(g)} for g in result["mazes"]],
                  "in_mazes": len(result["maze_rooms"]), "behind_excluded_rooms": sum(1 for e in graph.edges.values() if e["via"])},
        "read": {"by": dict(sorted(by_count.items())), "classes": dict(sorted(classes.items())),
                 "rules_spoke": sum(1 for i in main_ids if result["readings"][i]["rules"]["p"] is not None),
                 "rules_sure": sum(1 for i in main_ids if result["readings"][i]["rules"]["p"] is not None
                                   and result["readings"][i]["rules"]["conf"] >= params["explicit_conf"]),
                 "stale_readings_dropped": len(result["stale"]), "rules_against_readings": against},
        "ranges": {"today": quantiles(today_under), "heightmap": quantiles(dem_under), "relief": quantiles(solved),
                   "relief_with_cues": quantiles(solved + [c["height"] for c in cues])},
        "steps": {"mean_abs": round(float(np.mean([abs(height[e["b"]] - height[e["a"]]) for e in graph.edges.values()])), 2),
                  "today_mean_abs": round(float(np.mean([abs(today_of(e["b"]) - today_of(e["a"])) for e in graph.edges.values()])), 2) if today is not None else None},
        "text_agreement": {
            "flow_exits": len(result["flows"]), "flow_uphill": uphill,
            "flow_uphill_today": sum(1 for u, d in result["flows"] if today_of(d) > today_of(u) + 1e-6) if today is not None else None,
            "ways_up": len(ups), "ways_up_leading_down": sum(1 for v in ups if v < 0),
            "ways_up_leading_down_today": sum(1 for e in graph.edges.values() if e["up"] is not None and today_of(e["up"]) < today_of(e["a"] if e["up"] == e["b"] else e["b"])) if today is not None else None,
            "peaks": len(peaks), "peak_over_neighbours": over_neighbours(peaks, lambda n: height[n]),
            "peak_over_neighbours_today": over_neighbours(peaks, today_of) if today is not None else None,
            "peak_median": round(float(np.median([height[n] for n in peaks])), 1) if peaks else None,
            "peak_median_today": round(float(np.median([today_of(n) for n in peaks])), 1) if peaks and today is not None else None,
            "valleys": len(valleys), "valley_median": round(float(np.median([height[n] for n in valleys])), 1) if valleys else None,
            "valley_median_today": round(float(np.median([today_of(n) for n in valleys])), 1) if valleys and today is not None else None},
        "walk": {"targets_cut_to_what_can_be_walked": len(result["cut"]),
                 "cut_by_more_than_10": sum(1 for v in result["cut"].values() if abs(v) > 10)},
        "climbs": {"count": len(climbs), "on_the_trail": sum(1 for c in climbs if c["road"]),
                   "forced": sum(1 for c in climbs if c["why"].startswith("forced")),
                   "by_why": dict(sorted(collections.Counter(c["why"] for c in climbs).items()))},
        "seams": seams or {"rooms": 0},
        "not_flatter_than": {"reference": reference or {}, "calibration": calibration or [],
                             "pass_level_by_the_heightmap": round(zone["pass_by_heightmap"], 1),
                             # (the area's own rooms: a neighbour read with it has its own range)
                             "meets_p95": bool(reference and quantiles([height[graph.node_of[i]] for i in main_ids if not area_of or i not in area_of])["p95"]
                                               >= reference.get("p95", 0) - 0.1),
                             "meets_max": bool(reference and quantiles(solved + [c["height"] for c in cues])["max"] >= reference.get("max", 0) - 0.1)},
        "exits": {"between_main_rooms": len(graph.edges), "the_text_speaks_of": len(exits),
                  "flags": dict(collections.Counter(e["flag"] for e in exits if e["flag"]))},
        "cues": cue_report,
        "flags": {"rooms": dict(collections.Counter(f for _, f, _ in flagged)),
                  "strongest": [{"room": k, "name": out_rooms[k]["name"], "flag": f, "score": round(s, 2)} for s, f, k in flagged
                                if f != "heightmap-off"][:40]},
        "solve_rounds": result["rounds"],
    }
    # Faces: two rooms side by side on the grid that NO exit joins stand as far apart as their readings say (a
    # plateau over the river's trail); the client draws a face of rock between them from 16 units on (10 where one
    # is built). They are no climbs -- nobody walks them -- and no ledge can stand there: counted, for the look.
    at_cell = {}
    for i in main_ids:
        at_cell.setdefault((rooms[i]["x"], rooms[i]["y"]), graph.node_of[i])
    apart = []
    for (x, y), a in sorted(at_cell.items()):
        for cell in ((x + 1, y), (x, y + 1)):
            b = at_cell.get(cell)
            if b is not None and b != a and ((a, b) if a < b else (b, a)) not in graph.edges:
                apart.append(abs(height[a] - height[b]))
    report["faces"] = {"pairs_side_by_side_no_exit_joins": len(apart), "over_10": sum(1 for v in apart if v > 10.0),
                       "over_16": sum(1 for v in apart if v > 16.0), "over_30": sum(1 for v in apart if v > 30.0),
                       "largest": round(max(apart), 1) if apart else None}
    if today is not None:
        old = []
        for (x, y), a in sorted(at_cell.items()):
            for cell in ((x + 1, y), (x, y + 1)):
                b = at_cell.get(cell)
                if b is not None and b != a and ((a, b) if a < b else (b, a)) not in graph.edges:
                    old.append(abs(today.at(x, y) - today.at(cell[0], cell[1])))
        report["faces"]["today"] = {"over_10": sum(1 for v in old if v > 10.0), "over_16": sum(1 for v in old if v > 16.0),
                                    "over_30": sum(1 for v in old if v > 30.0), "largest": round(max(old), 1) if old else None}
    report["bridges"] = [{"room": key_of[n], "name": rooms[n]["name"], "at": [rooms[n]["x"], rooms[n]["y"]], "height": round(height[n], 1),
                          "banks": [{"name": rooms[m]["name"], "height": round(height[m], 1)} for m in found["banks"]],
                          "water_under": [{"name": rooms[m]["name"], "height": round(height[m], 1)} for m in found["under"]],
                          "text_said": result["readings"][n].get("bridge")} for n, found in sorted(graph.decks.items())]
    if area_of:
        # The areas read together, each by itself: its rooms, its heights against today's, and the steps along the
        # exits that join it to the area it was read with (the seam: a slope of the solve, no ring).
        report["areas"] = {}
        for name in [area] + sorted(set(area_of.values())):
            ids = [i for i in main_ids if area_of.get(i, area) == name]
            moves = [height[graph.node_of[i]] - today.at(rooms[i]["x"], rooms[i]["y"]) for i in ids] if today is not None else []
            row = {"rooms_read": len(ids), "in_the_mask": sum(1 for i in mask if area_of.get(i, area) == name),
                   "relief": quantiles([height[graph.node_of[i]] for i in ids]),
                   "today": quantiles([today.at(rooms[i]["x"], rooms[i]["y"]) for i in ids]) if today is not None else {},
                   "heightmap": quantiles([heightmap.at(rooms[i]["x"], rooms[i]["y"]) for i in ids]),
                   "moved": {"median": round(float(np.median(moves)), 1), "by_more_than_10": sum(1 for v in moves if abs(v) > 10),
                             "largest": round(max(moves, key=abs), 1)} if moves else {},
                   "by": dict(sorted(collections.Counter(result["by"][graph.node_of[i]] for i in ids).items())),
                   "climbs": sum(1 for c in climbs if area_of.get(by_room[c["upper"]], area) == name or area_of.get(by_room[c["lower"]], area) == name)}
            report["areas"][name] = row
        joins = [abs(height[e["b"]] - height[e["a"]]) for e in graph.edges.values()
                 if (area_of.get(e["a"], area) != area_of.get(e["b"], area))]
        report["areas"]["seam_between_them"] = {"exits": len(joins), "largest_step": round(max(joins), 1) if joins else None,
                                                "mean_step": round(float(np.mean(joins)), 2) if joins else None,
                                                "over_a_walked_step": sum(1 for v in joins if v > params["rough_step_max"] + 0.5)}
    # Every reading a model made that still fits its room's text is kept, used or not: the next run takes them
    # from here, so it needs no model and gives the same file.
    stored = {key: result["stored"][key] for key in sorted(result["stored"])}
    anchors = [{"room": key_of[n], "name": rooms[n]["name"], "at": [rooms[n]["x"], rooms[n]["y"]], "height": round(h, 1),
                "why": "%s foot, the heightmap's height" % next(s for s, ns in zone["sides"].items() if n in ns),
                "today": round(today.at(rooms[n]["x"], rooms[n]["y"]), 1) if today is not None else None}
               for n, h in sorted(result["held"].items())]
    outside = [{"room": key_of.get(j, str(j)), "name": rooms[j]["name"], "at": [rooms[j]["x"], rooms[j]["y"]],
                "foot": key_of[n], "today": round(today.at(rooms[j]["x"], rooms[j]["y"]), 1) if today is not None else None,
                "step_from_the_foot": round(today.at(rooms[j]["x"], rooms[j]["y"]) - height[n], 1) if today is not None else None,
                "with_the_ring": round((ring[j]["height"] if ring and j in ring else today.at(rooms[j]["x"], rooms[j]["y"])) - height[n], 1) if today is not None else None}
               for j, n in sorted(zone["outside"].items())]
    return {
        "schema": 2, "draft": True, "generated_by": "tools/relief_read.py", "area": area,
        **({"with": sorted(set(area_of.values()))} if area_of else {}),
        "about": "The relief reading (docs/relief-reading.md): a DRAFT, a dry run. Nothing in the game reads this file.",
        "inputs": inputs, "params": params,
        "zone": {"sides": {s: [key_of[n] for n in ns] for s, ns in zone["sides"].items()},
                 "spine": [key_of[n] for n in zone["spine"]], "branch": [key_of[n] for n in zone["branch"]],
                 "crest": key_of[zone["crest"]], "pass_level": round(zone["pass_level"], 1),
                 "summit_max": round(zone["summit_max"], 1), "trunk_rooms": len(result["trunk"]),
                 "crests": [{"room": key_of[c["room"]], "name": rooms[c["room"]]["name"], "level": round(c["level"], 1),
                             "path": c["path"], "why": c["why"]} for c in zone["crests"]],
                 "ways_out_not_pinned": [key_of[n] for n in zone["unpinned"]],
                 "drains": dict(sorted(collections.Counter(zone["drains"].values()).items())),
                 "flows": [[key_of[u], key_of[d]] for u, d in result["flows"]],
                 "lakes": [[key_of[n] for n in group] for group in zone["lakes"]]},
        "rooms": out_rooms,
        "excluded": {key_of[i]: reason for i, reason in sorted(result["excluded"].items(), key=lambda kv: key_of[kv[0]])},
        "excluded_at": [{"at": [rooms[i]["x"], rooms[i]["y"]], "why": reason} for i, reason in sorted(result["excluded"].items())
                        if rooms[i]["z"] == 0 and reason != "space"],
        "exits": exits, "cues": cues, "anchors": anchors, "outside": outside, "climbs": climbs,
        "ring": [{"room": key_of.get(j, str(j)), "name": rooms[j]["name"], "at": [rooms[j]["x"], rooms[j]["y"]],
                  "height": round(row["height"], 2), "today": round(row["today"], 2), "move": round(row["move"], 2),
                  "depth": row["depth"]} for j, row in sorted((ring or {}).items(), key=lambda kv: key_of.get(kv[0], str(kv[0])))],
        "readings": stored, "report": report}


# --- The climbs as ledges: a DRAFT overlay layer -------------------------------------------------------------------

CLIMB_RISE = (0.3, 13.8)        # OverlaySchema.CLIMB_RISE: what a `climb` may ask
SLOPE_STEEP = 6.9               # a step along the ground up to a storey and a half (23 degrees over a room) is steep, not a climb's wall


def climb_layer(data, rooms, by_key, special=None):
    """The reading's climbs as the overlay's `climb` lines (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"): one line on the LOWER
    room, {"rise": the step}, for every climb the ledge can draw today -- a way up from the lower room to the upper
    (the entry names no room: it is the room's own way up), the two side by side on the grid (one cell east, west,
    north or south, the same level), no exit along the ground joining them, and no ledge up from that room already.
    No `kind` is written: GroundWays.choose() derives it. Where the upper room is a dead end the client's
    rules stack over the room below as a space (`special`: {room id: its space's overlay key}), the space is turned
    down beside the climb, as the ledge's round 1 found it must be.
    Returns (the layer, the report: placed, and the rest by why they cannot be drawn yet)."""
    special = special or {}
    lines, spaces, placed, left = {}, {}, [], collections.defaultdict(list)
    for climb in sorted(data.get("climbs", []), key=lambda c: (-c["drop"], c["lower"], c["upper"])):
        lower, upper = by_key.get(climb["lower"]), by_key.get(climb["upper"])
        row = {"lower": climb["lower"], "upper": climb["upper"], "names": [climb["lower_name"], climb["upper_name"]],
               "drop": climb["drop"], "why": climb["why"]}
        if lower is None or upper is None:
            left["a room this map has not"].append(row)
            continue
        a, b = rooms[lower], rooms[upper]
        ground = any(upper in a["exs"].get(letter, []) or lower in b["exs"].get(letter, []) for letter in STEP)
        up, down = upper in a["exs"].get("u", []), lower in b["exs"].get("d", [])
        beside = a["z"] == b["z"] and abs(a["x"] - b["x"]) + abs(a["y"] - b["y"]) == 1
        if not up and not down:
            left["joined along the ground only: no way up or down between the two (a steep path or a cliff's face, not a ledge)"
                 if ground else "no exit joins the two (through a cave, or a maze's one height)"].append(row)
        elif not beside:
            left["a way up, but the two do not lie side by side on the grid"].append(row)
        elif ground:
            left["a way up, and an exit along the ground joins the two as well"].append(row)
        elif not up:
            left["a way down only: the lower room has no way up to it"].append(row)
        elif climb["lower"] in lines:
            left["a second ledge up from one room"].append(row)
        else:
            rise = round(min(CLIMB_RISE[1], max(CLIMB_RISE[0], float(climb["drop"]))), 2)
            lines[climb["lower"]] = {"climb": {"rise": rise, "origin": "relief",
                                               "evidence": "relief:%s: %s stands %.1f under %s (%s)" % (
                                                   data.get("area", ""), climb["lower_name"], climb["drop"], climb["upper_name"], climb["why"])}}
            if upper in special:
                spaces[special[upper]] = {"state": "rejected"}
            placed.append(row)
    report = {"climbs": len(data.get("climbs", [])), "placed": len(placed), "spaces_turned_down": len(spaces),
              "not_drawable_yet": {why: len(rows) for why, rows in sorted(left.items(), key=lambda kv: -len(kv[1]))},
              "rooms_with_a_ledge_up_and_a_ledge_down_to_them": sum(1 for row in placed if row["upper"] in lines),
              "placed_rises": quantiles([row["drop"] for row in placed]) if placed else {},
              "left": {why: rows for why, rows in left.items()}}
    # Round 4: what the client draws for each climb. A step along an exit of the ground is no ledge and no face:
    # the two rooms are joined (MapElevation.across()), so the ground of both runs on over the side they share as
    # one slope from middle to middle, a room's width (16) long, with the way painted on it.
    becomes = collections.Counter()
    becomes["a ledge"] = len(placed)
    slopes = []
    for why, rows in left.items():
        for row in rows:
            if why.startswith("joined along the ground only"):
                grade = math.degrees(math.atan2(row["drop"], 16.0))
                slopes.append(round(grade, 1))
                becomes["a slope of the ground, up to %s (%d degrees): steep, walked" % (SLOPE_STEEP, round(math.degrees(math.atan2(SLOPE_STEEP, 16.0))))
                        if row["drop"] <= SLOPE_STEEP else
                        "a slope of the ground, over %s: very steep" % SLOPE_STEEP] += 1
            elif why.startswith("a way up, and an exit along the ground"):
                becomes["a slope of the ground, with the way's own stair or ladder in the room"] += 1
            elif why.startswith("no exit joins"):
                becomes["nothing between them: no exit joins the two (a face of rock where they lie side by side)"] += 1
            else:
                becomes["the way's own stair or ladder in the room, no ledge: " + why] += 1
    report["what_each_becomes"] = dict(becomes)
    report["slopes_along_the_ground_degrees"] = quantiles(slopes) if slopes else {}
    layer = overlay_layer.layer(comment=[
        "A DRAFT, generated by tools/relief_read.py --climbs-layer from the relief reading of %s (docs/relief-reading.md, rounds 3 and 4). "
        "NOT a shipped layer: nothing loads it but a capture or a test that names it (--overlay=...). Never edit by hand." % data.get("area", ""),
        "Each line is a ledge (docs/ledge-design.md): on the lower room, the rise the reading left between the two rooms. "
        "`origin` is \"relief\" (OverlaySchema.LINE_ORIGINS); no `kind` is set, RoomWays.ledge_kind_for() derives it.",
        "%d of the reading's %d climbs are placed; the rest cannot be drawn as a ledge yet: %s." % (
            len(placed), len(data.get("climbs", [])), "; ".join("%d %s" % (len(rows), why) for why, rows in sorted(left.items(), key=lambda kv: -len(kv[1]))))],
        rooms={key: lines[key] for key in sorted(lines)}, spaces={key: spaces[key] for key in sorted(spaces)})
    return layer, report


def special_spaces(answer, key_of):
    """The rooms the client's rules stack over the room below as a space of their own (`rule: "special"` in the
    client's list): {room id: the space's overlay key}, for climb_layer()'s `special`."""
    special = {}
    for name, space in answer.get("spaces", {}).items():
        if space.get("rule") == "special" and space.get("rooms"):
            head = int(name.split(":", 1)[1]) if name.split(":", 1)[1].isdigit() else int(space["rooms"][0])
            for room_id in space["rooms"]:
                special[int(room_id)] = "special:%s" % key_of.get(head, str(head))
    return special


RELIEF_SCALE = (0.70, 1.0, 0.05)        # the least, the most (full size), the step the value is rounded to
SCALE_PEAK = 0.80                       # a peak, and a room at either end of a way up drawn as a climb, at the most
SCALE_LEVEL = ("river", "valley", "foot")   # classes that keep full size: there is level room on a floor


def scale_layer(data, rooms, by_key, area=None):
    """A DRAFT overlay layer for the 3D view's "mild miniature" (round 4; asked by the architecture session, its
    L4-B): `relief_scale` on every room the reading read in its own area, 1.0 (full size) down to 0.70. A room is
    drawn milder (smaller) where the reading stands it on steep ground with little level room:

    - the room's largest step to a room an exit joins it to (any exit, both rooms read) decides: up to a walked
      step between mountain rooms (`rough_step_max`, 4.6) it is full size; from there the scale falls evenly to
      0.70 at a step of `ledge_max` (13.8, the highest a way up is drawn);
    - a peak (the reading's class), and a room at either end of a listed climb along a way up or down, is
      SCALE_PEAK (0.80) at the most: a summit and a ledge's foot have little level room whatever their steps;
    - a river's own room, a valley's floor, a foot (SCALE_LEVEL), a bridge and a ford keep 1.0: a floor has room;
    - rounded to 0.05. A room the reading did not read has no line: missing is 1.0.

    The 2D maps never read it. Returns (the layer, {value: how many rooms})."""
    area = area or data.get("area", "")
    params = data.get("params", {})
    walked, most = float(params.get("rough_step_max", 4.6)), float(params.get("ledge_max", 13.8))
    read = data["rooms"]
    ends = set()
    for climb in data.get("climbs", []):
        if climb.get("dir") in ("u", "d") or climb.get("why") == "way up or down":
            ends.update((climb["upper"], climb["lower"]))
    key_of = {i: key for key, i in by_key.items()}
    least, full, step = RELIEF_SCALE
    lines, counts = {}, collections.Counter()
    for key, entry in read.items():
        if entry.get("area", area) != area or key not in by_key:
            continue
        room = rooms[by_key[key]]
        largest = 0.0
        for targets in room["exs"].values():
            for target in targets:
                other = read.get(key_of.get(target))
                if other is not None:
                    largest = max(largest, abs(other["height"] - entry["height"]))
        name = entry.get("name", "")
        if (entry.get("class") in SCALE_LEVEL or entry.get("terrain") in WATERY or is_bridge(name, entry.get("terrain", ""))
                or re.search(r"\bford\b", name, re.I)):
            value = full
        else:
            value = full - (full - least) * min(1.0, max(0.0, (largest - walked) / max(most - walked, 1e-9)))
            if entry.get("class") == "peak" or key in ends:
                value = min(value, SCALE_PEAK)
        value = round(min(full, max(least, round(value / step) * step)), 2)
        lines[key] = {"relief_scale": value}
        counts["%.2f" % value] += 1
    layer = overlay_layer.layer(comment=[
        "A DRAFT, generated by tools/relief_read.py --scale-layer from the relief reading of %s (docs/relief-reading.md, round 4). "
        "NOT a shipped layer: nothing loads it but a capture or a test that names it. Never edit by hand." % area,
        "`relief_scale`: how large the 3D view draws the room, 1.0 full size, 0.70 the mildest; a room without a line is 1.0. "
        "From the room's largest step to a joined room (full size up to %.1f, 0.70 at %.1f), a peak and a climb's two ends %.2f at the most, "
        "a river, a valley floor, a foot, a bridge and a ford 1.0; rounded to 0.05. The 2D maps never read it." % (walked, most, SCALE_PEAK),
        "Rooms per value: %s." % ", ".join("%s: %d" % (value, counts[value]) for value in sorted(counts))],
        rooms={key: lines[key] for key in sorted(lines)})
    return layer, dict(sorted(counts.items()))


SHIPPED_COMMENT = ("GENERATED by tools/relief_read.py %s from the relief reading of %s (docs/relief-reading.md, %s). A SHIPPED layer "
                   "(MapOverlay.DEFAULTS), a seed under every reading and hand layer. Never edit by hand: run the tool again.")


def shipped_place(target):
    """Whether a layer's path is a shipped layer's place: right under data/overlays. The user's own file is never
    a tool's to write."""
    if target == os.path.join(ROOT, "data", "world_overlay.json"):
        sys.exit("%s is the user's own overlay: no tool writes it" % target)
    return os.path.dirname(target) == os.path.join(ROOT, "data", "overlays")


def squash(text):
    return " ".join(text.split())


def take_readings(found, rooms, by_key):
    """Readings a model made, checked before they are kept: the room exists, p and conf are numbers in range, the
    class is one of CLASSES, and every evidence is a verbatim piece of the room's own text (its name or its
    description, white space aside). A reading that fails is refused whole; a directional cue that fails is
    dropped alone. Each kept reading carries the sha1 of the text it was read from. ({key: reading}, [refused])"""
    kept, refused = {}, []
    for key, entry in found.items():
        i = by_key.get(key)
        if i is None or not isinstance(entry, dict):
            refused.append(key)
            continue
        room = rooms[i]
        text = squash(room["desc"])
        sha = sha1_text(room["name"] + "\n" + room["desc"])
        if entry.get("sha1") not in (None, sha):
            refused.append(key)
            continue
        if entry.get("p") is None:
            kept[key] = {"sha1": sha, "p": None, "class": None, "conf": 0.0, "evidence": "", "dirs": []}
        else:
            evidence = squash(str(entry.get("evidence", "")))
            try:
                p, conf = float(entry["p"]), float(entry.get("conf", 0.0))
            except (TypeError, ValueError):
                refused.append(key)
                continue
            if not (0.0 <= p <= 1.0 and 0.0 <= conf <= 1.0) or entry.get("class") not in CLASSES or not evidence or (
                    evidence not in text and evidence != squash(room["name"])):
                refused.append(key)
                continue
            kept[key] = {"sha1": sha, "p": round(p, 3), "class": entry["class"], "conf": round(conf, 2), "evidence": evidence, "dirs": []}
        for cue in entry.get("dirs") or []:
            evidence = squash(str(cue.get("evidence", "")))
            if cue.get("dir") in list(STEP) + ["u", "d"] and cue.get("kind") in ("high", "low", "rise", "fall") and evidence and evidence in text:
                kept[key]["dirs"].append({"dir": cue["dir"], "kind": cue["kind"], "far": bool(cue.get("far")), "evidence": evidence})
    return kept, refused


def restamp(reading, recipe, file, sha, known, masks, store_file=None):
    """The reading at `reading` stamped with the map digest `sha` of `file` and put into the piece store as kind `relief` (keyed by its
    area, writer `relief`), where its area is one of the area masks `masks` (step 1m's pieces) and knowledge.relief_problem() finds nothing
    against `recipe`'s relief_with for it and this map's rooms `known`; None when put, else why not."""
    with open(reading, encoding="utf-8") as handle:
        data = json.load(handle)
    area = data.get("area")
    problem = (knowledge.relief_area_problem(data, reading, masks, "the area masks (release step 1m)")
               or ("" if masks[area].get("ok", True) else "%s: %s" % (area, masks[area].get("message", "faulty")))
               or knowledge.relief_problem(data, reading, area, known, knowledge.layer_settings(recipe, area)["relief_with"]))
    if problem:
        return problem
    data.setdefault("inputs", {})["map"] = {"file": file, "sha1": sha}
    from bake.shared import step_pieces
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path())
    try:
        with store.tx() as tx:
            changed = step_pieces.put_sections(tx, step_pieces.RELIEF, {area: data}, "relief")
    finally:
        store.close()
    log("relief %s: the map's digest %s, %d rooms and %d ring rooms of this map (%d changed)" % (
        area, sha[:12], len(data.get("rooms", {})), len(data.get("ring", [])), changed))
    return None


def write_json(data, path):
    """Compact but readable: one line per room, exit, cue and climb."""
    def line(value):
        return json.dumps(value, ensure_ascii=False, sort_keys=False)

    parts = ["{"]
    keys = list(data)
    for number, key in enumerate(keys):
        value = data[key]
        tail = "," if number < len(keys) - 1 else ""
        if key in ("rooms", "readings", "excluded") and isinstance(value, dict):
            rows = [" %s: %s" % (json.dumps(k), line(v)) for k, v in value.items()]
            parts.append('"%s": {\n%s\n}%s' % (key, ",\n".join(rows), tail))
        elif key in ("exits", "cues", "climbs", "anchors", "outside", "excluded_at", "ring") and isinstance(value, list):
            parts.append('"%s": [\n%s\n]%s' % (key, ",\n".join(" " + line(v) for v in value), tail))
        elif key in ("report", "params", "inputs", "zone"):
            parts.append('"%s": %s%s' % (key, json.dumps(value, ensure_ascii=False, indent=1), tail))
        else:
            parts.append('"%s": %s%s' % (key, line(value), tail))
    parts.append("}")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(parts) + "\n")


def print_report(data):
    report, zone = data["report"], data["zone"]
    rooms = data["rooms"]
    log("%s: %d rooms of the mask, %d read, excluded %s; %d rooms in %d mazes" % (
        data["area"], report["rooms"]["mask"], report["rooms"]["main"], report["rooms"]["excluded"],
        report["rooms"]["in_mazes"], len(report["rooms"]["mazes"])))
    log("  read by: %s; the rules spoke of %d (sure of %d)" % (report["read"]["by"], report["read"]["rules_spoke"], report["read"]["rules_sure"]))
    log("  classes: %s" % report["read"]["classes"])
    log("  the spine: %d rooms, the other branch %d, the trunk %d; the pass level %.1f, the summit level at most %.1f" % (
        len(zone["spine"]), len(zone["branch"]), zone["trunk_rooms"], zone["pass_level"], zone["summit_max"]))
    for name in ("today", "heightmap", "relief", "relief_with_cues"):
        log("  %-17s %s" % (name, report["ranges"][name]))
    log("  text agreement: %s" % report["text_agreement"])
    log("  steps: %s; walk: %s" % (report["steps"], report["walk"]))
    log("  climbs: %s" % report["climbs"])
    log("  seams: %s" % {k: v for k, v in report["seams"].items() if k != "worst"})
    log("  not flatter than: %s" % report["not_flatter_than"])
    log("  exits: %s; cues: %s" % (report["exits"], report["cues"]))
    log("  flags: %s" % report["flags"]["rooms"])
    for row in report["flags"]["strongest"][:20]:
        entry = rooms[row["room"]]
        log("    %-13s %.2f %-34s text %s (%s) | zone floor %.0f summit %.0f | heightmap p %s | height %.0f" % (
            row["flag"], row["score"], entry["name"][:34], entry["text"]["p"], entry["text"]["class"], entry["zone"]["floor"],
            entry["zone"]["summit"], entry["dem"]["p"], entry["height"]))


def world_refusal(world, names):
    """Why the land in `world` cannot be the reading's "today", or "": the ring (the rooms outside the area the reading
    stands, with how far each moves from today's land) is measured against it, so it must be the land WITHOUT the
    area. On a land baked with the area the ring comes out empty, and a bake of that output puts the ring's rooms
    back on the heightmap's own heights (2026-10-08: 190 rooms of the Ettenmoors up by as much as 39)."""
    try:
        with open(os.path.join(world, "world.json"), encoding="utf-8") as handle:
            applied = json.load(handle).get("heights", {}).get("layer", {}).get("applied", [])
    except (OSError, ValueError):
        return ""
    there = [name for name in names if name in applied]
    if not there:
        return ""
    return ("%s was baked WITH %s: the reading's ring would come out empty. Give --world a land without it, a scratch "
            "bake outside the tree:\n  python3 tools/world_bake.py --map <map> --arda <arda> --areas=%s --out <scratch>\n"
            "(--world-with-area reads anyway, for a look; never bake that output)" % (
                world, " and ".join(there), ",".join(name for name in applied if name not in names) or "none"))


def generated_sides(generated, names, by_key, hand_sides):
    """The sides of a generated file (areas.<name>.sides, the hand file's form) as read_area() takes them, less the
    pairs the hand has a side for and the rows that name a room the map lacks or give no bound. Returns (sides, the
    counts of what was left out)."""
    taken = {frozenset((row["upper"], row["lower"])) for row in hand_sides}
    out, left = [], collections.Counter()
    for name in names:
        for entry in generated.get(name, {}).get("sides", []):
            if entry.get("upper") not in by_key or entry.get("lower") not in by_key:
                left["a room that is not in the map"] += 1
                continue
            if entry.get("least") is None and entry.get("most") is None or not str(entry.get("why", "")).strip():
                left["no bound or no evidence"] += 1
                continue
            pair = frozenset((by_key[entry["upper"]], by_key[entry["lower"]]))
            if pair in taken:
                left["the hand's side, or an earlier one, has the pair"] += 1
                continue
            taken.add(pair)
            out.append(dict(entry, upper=by_key[entry["upper"]], lower=by_key[entry["lower"]], generated=True))
    return out, dict(left)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--area", default=None, help="the area to read (required but with --restamp, which takes the reading's own)")
    parser.add_argument("--with", dest="also", default=None,
                        help="areas read and solved TOGETHER with --area (comma-separated): one zone over the masks' union, "
                             "so that the seam between them is a slope of the solve and not a ring; default: bake.json's relief_with")
    parser.add_argument("--map", default=None)
    parser.add_argument("--arda", default=None)
    parser.add_argument("--spaces", default=None)
    parser.add_argument("--found", default=None, help="the found layer whose `bake` section gives the spaces where --spaces is left out, as the bake reads it (default: data/overlays/found.json)")
    parser.add_argument("--allow-stale-bake", action="store_true", help="only warn where found.json's `bake` is stamped for other layers than its header's")
    parser.add_argument("--recipe", default=os.path.join(ROOT, "data", "world", "bake.json"))
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder of the shipped land (world.json, height.bin)")
    parser.add_argument("--exits", default=os.path.join(ROOT, "data", "world", "exits.json"))
    parser.add_argument("--out", default=None, help="the reading written (default data/world/relief.json)")
    parser.add_argument("--store", default=None, help="the piece store for --restamp (default store_path())")
    parser.add_argument("--sides", nargs="*", default=[], metavar="FILE",
                        help="more sides, generated (tools/relief_reading_sides.py: the room readings' stated rises), in the hand file's form under areas.<area>.sides; the hand's own side on the same two rooms wins")
    parser.add_argument("--restamp", action="store_true",
                        help="the map's digest only: --reading, checked to be read with bake.json's relief_with for its area and to name only rooms of this map, "
                             "put into the piece store as kind `relief` with this map's digest; nothing is read again (release step 1r)")
    parser.add_argument("--reading", default=os.path.join(ROOT, "data", "world", "relief.json"), help="the reading --restamp stamps")
    parser.add_argument("--world-with-area", action="store_true",
                        help="read although --world's land was baked WITH this area (its ring then comes out empty: a look only, never an output to bake)")
    parser.add_argument("--hand", default=os.path.join(ROOT, "data", "world", "relief_hand.json"),
                        help="the hand's corrections of single rooms' readings: read, never written")
    parser.add_argument("--cache", default=None, help="where the heightmap cut to the area is kept (default: /tmp/indemma-relief-<area>.npz)")
    parser.add_argument("--queue", default=None)
    parser.add_argument("--readings", nargs="*", default=[])
    parser.add_argument("--set", action="append", default=[])
    parser.add_argument("--report", action="store_true")
    parser.add_argument("--dry", action="store_true")
    parser.add_argument("--scale-layer", default=None, metavar="FILE",
                        help="write the DRAFT overlay layer of `relief_scale` (scale_layer()): how large the 3D view draws each read room")
    parser.add_argument("--climbs-layer", default=None, metavar="FILE",
                        help="write the climbs the ledge can draw as an overlay layer: a DRAFT under data/overlays/drafts/ for a draft area; data/overlays/relief_climbs.json, a shipped layer, for an area that is none")
    parser.add_argument("--climbs-report", default=None, metavar="FILE", help="write what was placed and what was not, and why (JSON)")
    args = parser.parse_args(argv)
    if args.area is None and not args.restamp:
        parser.error("--area is required")
    if args.restamp and args.out:
        parser.error("--restamp puts into the piece store, never --out (release step 1r)")
    args.out = args.out or os.path.join(ROOT, "data", "world", "relief.json")
    from bake.inputs import area_masks
    from bake.shared import keys as room_keys
    params = dict(PARAMS)
    for item in args.set:
        name, _, value = item.partition("=")
        if name not in params:
            sys.exit("--set: no parameter %s" % name)
        params[name] = None if value in ("none", "None") else float(value)
    map_path = args.map
    if map_path is None:
        import world_bake
        map_path = world_bake.default_map()
    rooms = load_map(map_path)
    key_of = room_keys.overlay_keys(rooms)
    masks, problem = area_masks.load_for_map(rooms, key_of)
    if problem:
        sys.exit(problem)
    from bake.shared import map_seed
    map_sha = map_seed.file_digest(map_path, "sha1")
    by_key = {k: i for i, k in key_of.items()}
    if args.restamp:
        with open(args.recipe, encoding="utf-8") as handle:
            recipe = json.load(handle)
        sys.exit(restamp(args.reading, recipe, map_seed.file_name(map_path), map_sha, by_key, masks, args.store))
    if args.area not in masks or not masks[args.area].get("ok", True):
        sys.exit("no area mask %s (release step 1m)" % args.area if args.area not in masks else "%s: %s" % (args.area, masks[args.area].get("message", "faulty")))
    draft = bool(masks[args.area].get("draft", True))
    mask = {by_key[k] for k in masks[args.area]["mask"]}
    own = set(mask)
    area_of = {}
    also = [name for name in args.also.split(",") if name] if args.also is not None else list(knowledge.layer_settings(json.load(open(args.recipe)), args.area)["relief_with"])  # load_relief() checks it
    for name in also:
        if name not in masks or not masks[name].get("ok", True):
            sys.exit("no area mask %s (release step 1m)" % name if name not in masks else "%s: %s" % (name, masks[name].get("message", "faulty")))
        for key in masks[name]["mask"]:
            if by_key[key] not in mask:
                area_of[by_key[key]] = name
                mask.add(by_key[key])
    from bake.shared import map_seed
    inputs = {"map": {"file": map_seed.file_name(map_path), "sha1": map_sha}}
    in_space, body = None, None
    if args.spaces:
        with open(args.spaces) as handle:
            answer = json.load(handle)
        in_space = {int(r) for space in answer.get("spaces", {}).values() for r in space.get("rooms", [])}
        for room_id, cell in answer.get("positions", {}).items():
            if int(room_id) in rooms:        # where the client stands the room (as the bake does)
                room = rooms[int(room_id)]
                room["x"], room["y"], room["z"] = (int(math.floor(float(v) + 0.5)) for v in cell)
        inputs["spaces"] = {"sha1": sha1_file(args.spaces)}
    else:
        body = main_body(rooms)
    xs = [rooms[i]["x"] for i in mask]
    ys = [rooms[i]["y"] for i in mask]
    margin = int(params["margin"])
    west, east, south, north = min(xs) - margin, max(xs) + margin, min(ys) - margin, max(ys) + margin
    cache = args.cache or os.path.join(store_paths.scratch(), "indemma-relief-%s.npz" % "+".join([args.area] + also))
    if args.arda:
        log("the heightmap, through the bake's warp")
        grid, box, per = bake_heightmap(map_path, args.arda, args.spaces, args.recipe, args.found, args.allow_stale_bake)
        cells, texels = crop_cells(grid, box, per, west, east, south, north)
        dem_sha = sha1_file(os.path.join(args.arda, json.load(open(args.recipe))["sources"]["dem"]["path"]))
        np.savez_compressed(cache, cells=cells, texels=texels, west=west, north=north, per=per, map_sha=map_sha, dem_sha=dem_sha)
    elif not os.path.exists(cache):
        sys.exit("no heightmap: give --arda=DIR once (docs/current/bake-pipeline.md, 'Inputs' says how to fetch the data)")
    kept = np.load(cache)
    if str(kept["map_sha"]) != map_sha or int(kept["west"]) != west or int(kept["north"]) != north:
        sys.exit("%s was cut for another map or area; give --arda again" % cache)
    heightmap = Heightmap(kept["cells"], west, north, kept["texels"], int(kept["per"]))
    inputs["heightmap"] = {"dem_sha1": str(kept["dem_sha"]), "cells_sha1": hashlib.sha1(np.round(kept["cells"], 2).tobytes()).hexdigest()}
    today = None
    if os.path.exists(os.path.join(args.world, "world.json")):
        refusal = world_refusal(args.world, [args.area] + also)
        if refusal and not args.world_with_area:
            sys.exit(refusal)
        grid, box, per = read_land(args.world)
        cells, _ = crop_cells(grid, box, per, west, east, south, north)
        today = Heightmap(cells, west, north)
        inputs["today"] = {"sha1": sha1_file(os.path.join(args.world, "height.bin"))}
    exit_texts = {}
    if os.path.exists(args.exits):
        with open(args.exits) as handle:
            for key, entry in json.load(handle).get("exits", {}).items():
                texts = {LETTER.get(d, d): (v.get("description") if isinstance(v, dict) else v) for d, v in entry.items()}
                exit_texts[key] = {d: t for d, t in texts.items() if isinstance(t, str) and t}
        inputs["exits"] = {"sha1": sha1_file(args.exits), "rooms": len(exit_texts)}
    stored = {}
    if os.path.exists(args.out):
        with open(args.out) as handle:
            previous = json.load(handle)
        if previous.get("area") == args.area:
            stored.update(previous.get("readings", {}))
    for path in args.readings:
        with open(path) as handle:
            taken_in, refused = take_readings(json.load(handle), rooms, by_key)
        stored.update(taken_in)
        log("%s: %d readings taken, %d refused%s" % (path, len(taken_in), len(refused), (": " + ", ".join(refused[:6])) if refused else ""))
    hand, hand_sides = {}, []
    if args.hand and os.path.exists(args.hand):
        with open(args.hand, encoding="utf-8") as handle:
            by_area = json.load(handle).get("areas", {})
        for name in [args.area] + also:              # an area read WITH this one has its own corrections (round 4)
            hand.update(by_area.get(name, {}).get("readings", {}))
        unknown = sorted(k for k in hand if k not in by_key)
        if unknown:
            sys.exit("%s names rooms that are not in the map: %s" % (args.hand, ", ".join(unknown[:6])))
        inputs["hand"] = {"sha1": sha1_file(args.hand), "readings": len(hand)}
        for name in [args.area] + also:
            for entry in by_area.get(name, {}).get("sides", []):
                missing = [entry.get(end) for end in ("upper", "lower") if entry.get(end) not in by_key]
                if missing:
                    sys.exit("%s: a side names rooms that are not in the map: %s" % (args.hand, missing))
                if entry.get("least") is None and entry.get("most") is None:
                    sys.exit("%s: the side %s over %s gives neither `least` nor `most`" % (args.hand, entry["upper"], entry["lower"]))
                if entry.get("least") is not None and entry.get("most") is not None and entry["most"] < entry["least"]:
                    sys.exit("%s: the side %s over %s has `most` under `least`" % (args.hand, entry["upper"], entry["lower"]))
                if entry.get("keep") not in (None, "upper", "lower"):
                    sys.exit("%s: the side %s over %s: `keep` is \"upper\" or \"lower\"" % (args.hand, entry["upper"], entry["lower"]))
                if not str(entry.get("why", "")).strip():
                    sys.exit("%s: the side %s over %s has no `why` (the quote, the room, the date)" % (args.hand, entry["upper"], entry["lower"]))
                hand_sides.append(dict(entry, upper=by_key[entry["upper"]], lower=by_key[entry["lower"]]))
        if hand_sides:
            inputs["hand"]["sides"] = len(hand_sides)
    for path in args.sides:
        with open(path, encoding="utf-8") as handle:
            generated = json.load(handle).get("areas", {})
        more, why_not = generated_sides(generated, [args.area] + also, by_key, hand_sides)
        hand_sides += more
        inputs.setdefault("sides", []).append({"file": os.path.basename(path), "sha1": sha1_file(path), "taken": len(more), "left_out": why_not})
        log("%s: %d sides taken%s" % (path, len(more), ("; left out: %s" % why_not) if why_not else ""))
    area_params = AREA_PARAMS.get(args.area, {})

    # The rivers' course is the bake's (one owner): its channel, where the client's spaces are given as the bake
    # takes them; without them the tool finds the water's way itself (find_flows()).
    channel = bake_channel(map_path, args.spaces, args.recipe) if args.spaces else None

    def read(with_params, sides=None, ref=None):
        return read_area(rooms, mask, key_of, heightmap, with_params, area_params, in_space, body, stored,
                         exit_texts, today, hand, channel, sides, ref)

    result, calibration = calibrate(read, params, area_params.get("not_flatter_than"), log, own if also else None)
    if hand_sides:
        # The pass level is calibrated on the reading WITHOUT the hand's sides, and they are applied once at that
        # level: a side changes its own neighbourhood. (Calibrated with them, a valley brought down to its river
        # lowers the rooms' 95% level and the whole trunk is lifted to make up for it.)
        at_level = dict(params, pass_level=result["zone"]["pass_level"])
        plain, walked = result, set()
        result = read(at_level, hand_sides)
        # An exit that was walked stays walked: the exits the sides tore are made dear and the reading is made
        # again, until none is torn (a side they stand against then comes out short, and says so).
        for _ in range(8):
            torn = torn_exits(plain, result, params) - walked
            if not torn:
                break
            walked |= torn
            log("  the hand's sides tore %d walked exits: read again with them kept walked (%d so far)" % (len(torn), len(walked)))
            result = read(at_level, hand_sides, walked)
        still_torn = torn_exits(plain, result, params)
    ring, seams = blend_ring(rooms, mask, result, today, params, in_space, channel)
    seams["outlets_raised_over_the_room_outside"] = [
        {"room": key_of[o["room"]], "name": rooms[o["room"]]["name"], "by": round(o["raised_by"], 2)} for o in result["outlets"]]
    taken = {(r["x"], r["y"]) for r in rooms.values() if r["z"] == 0}
    data = build_output(result, rooms, mask, key_of, heightmap, today, params, args.area, inputs, taken, ring, seams,
                        calibration, area_params.get("not_flatter_than"), area_of)
    if hand_sides:
        data["report"]["hand_sides"] = hand_sides_report(result, hand_sides, rooms, key_of)
        data["report"]["hand_sides"]["walked_exits"] = {
            "kept_walked": len(walked), "still_torn": [
                {"a": key_of[a], "b": key_of[b], "names": "%s / %s" % (rooms[a]["name"], rooms[b]["name"]),
                 "step": round(abs(result["height"][b] - result["height"][a]), 2)} for a, b in sorted(still_torn)]}
        data["report"]["hand_sides"]["calibrated_without_them"] = {"pass_level": round(result["zone"]["pass_level"], 2), "p95": calibration[-1]["p95"]}
        log("  the hand's sides: %d, %d met; not met: %s; left out: %s" % (
            len(hand_sides), data["report"]["hand_sides"]["met"],
            [(row["names"], row["rise"]) for row in data["report"]["hand_sides"]["not_met"]], data["report"]["hand_sides"]["left_out"]))
        log("  walked exits kept walked: %s" % data["report"]["hand_sides"]["walked_exits"])
    if args.queue:
        queue = []
        for i in sorted(result["main"]):
            reading = result["readings"][i]
            if rooms[i]["terrain"] in WATERY or reading["by"] in ("read", "hand"):
                continue
            if reading["rules"]["p"] is None or reading["rules"]["conf"] < params["explicit_conf"]:
                queue.append({"key": key_of[i], "name": rooms[i]["name"], "terrain": rooms[i]["terrain"],
                              "exits": "".join(sorted(rooms[i]["exs"])), "desc": " ".join(rooms[i]["desc"].split()),
                              "sha1": reading["sha1"]})
        with open(args.queue, "w") as handle:
            json.dump(queue, handle, indent=0, ensure_ascii=False)
        log("%d rooms to read: %s" % (len(queue), args.queue))
    data["draft"] = draft
    if not draft:
        data["about"] = ("The relief reading (docs/relief-reading.md) of an area that is no draft: the bake stands the area's rooms by it "
                         "where bake.json says so (facts.areas.<area>.prior = \"relief\"). Made by the tool, never edited by hand.")
    if args.climbs_layer:
        target = os.path.abspath(args.climbs_layer)
        if shipped_place(target) and draft:
            sys.exit("--climbs-layer: %s is a shipped layer's place and %s is a draft; a draft goes under data/overlays/drafts/ or a scratch folder" % (args.climbs_layer, args.area))
        layer, layer_report = climb_layer(data, rooms, by_key, special_spaces(answer, key_of) if args.spaces else {})
        if shipped_place(target):
            layer["_comment"][0] = SHIPPED_COMMENT % ("--climbs-layer", args.area, "rounds 3 and 4")
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "w", encoding="utf-8") as handle:
            json.dump(layer, handle, indent=1, ensure_ascii=False, sort_keys=True)
            handle.write("\n")
        data["report"]["ledges"] = {k: v for k, v in layer_report.items() if k != "left"}
        log("%s: %d of %d climbs placed as ledges; not drawable yet: %s" % (
            args.climbs_layer, layer_report["placed"], layer_report["climbs"], layer_report["not_drawable_yet"]))
        if args.climbs_report:
            with open(args.climbs_report, "w", encoding="utf-8") as handle:
                json.dump(layer_report, handle, indent=1, ensure_ascii=False)
    if args.scale_layer:
        target = os.path.abspath(args.scale_layer)
        if shipped_place(target) and draft:
            sys.exit("--scale-layer: %s is a shipped layer's place and %s is a draft; a draft goes under data/overlays/drafts/ or a scratch folder" % (args.scale_layer, args.area))
        layer, counts = scale_layer(data, rooms, by_key, args.area)
        if shipped_place(target):
            layer["_comment"][0] = SHIPPED_COMMENT % ("--scale-layer", args.area, "round 4")
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "w", encoding="utf-8") as handle:
            json.dump(layer, handle, indent=1, ensure_ascii=False, sort_keys=True)
            handle.write("\n")
        data["report"]["relief_scale"] = counts
        log("%s: relief_scale on %d rooms: %s" % (args.scale_layer, len(layer["rooms"]), counts))
    if args.report:
        print_report(data)
    if not args.dry:
        write_json(data, args.out)
        log("wrote %s: %d rooms, %d readings kept" % (args.out, len(data["rooms"]), len(data["readings"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
