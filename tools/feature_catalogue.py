#!/usr/bin/env python3
"""The natural and ruined features each room's words, exits and zone call for: a data-only catalogue (data/world/features.json.gz).

  tools/feature_catalogue.py [--map=MAP] [--readings=DIR] [--out=FILE] [--rooms=ID,ID,...] [--sample=N --seed=S]

Nothing draws or bakes from this file yet. It feeds two later steps (docs/tasks/archive/height-field/features.md):
  - the bake's land-shaping features (layer "land": clefts, cliff walls, drops, ledges, passes), which need the height field;
  - a client dressing drawer (layer "dressing": overhangs, arches, spires, outcrops, boulders, scree, cave mouths, ruined
    walls, standing stones, doors, secret exits, thickets, lone trees), meshes laid on the land.

An entry: {"kind", "layer", "side" (north..northwest, "here", "up", "down"), "way" (up/down, for a wall or a drop), "size"
{"h", "w", "d"} in units (0.3 a foot), "size_why", "shape" [words], "source" (hand, exit, reading, description, zone), "also"
[other sources that said the same], "basis" (stated, implied, curated, flag), "confidence" (0..1), "quote" (the reading's quoted words, or up to 140 characters of the description's sentence round the
match; the sentence itself is the room's), "seed" (stable per
room, kind and side), optional "rims" (a cleft's two walled sides), "prop_drawn" (the props layer already draws a
matching prop here: dress around it, not twice), "side_fact" (tools/side_facts.py takes the same wall/drop for the land)}.
One entry per room, kind and side: the strongest source wins (hand, exit, reading, description, zone), the others are listed.

Where an entry comes from, strongest first:
  1. hand: data/overlays/readings.json `side_kinds` cliff (curated MAPEDIT entries), and data/world/features_hand.json (adds
     and suppressions, the hand's word over everything below);
  2. exit: the map's exit flags. A compass CLIMB exit crosses a face (a cliff on that side); an up/down CLIMB is a face here;
     FALL is a drop; a HIDDEN door is a secret exit; any other DOOR a door, its look from the reading's exit row;
  3. sides: the sides reading (sd-2, data/world/readings/sides; tools/room_reading.py prepare --sides): one careful reader a
     room, a side's kind, sense (up/down) and how near, and the room's features;
  4. reading: the stored room readings (rr-6): blocked, relief, height, hazard fall, vegetation, built, place and exit rows,
     and their props (boulders, rubble, ruins, standing stones, lone trees); their view rows mark what is far off;
  5. zone: the grid. An outdoor room's exit into a CAVERN/TUNNEL room is a cave mouth on that side when either room's
     words speak of a cave or an opening; a room between two MOUNTAINS rooms it has no exit to is a pass.
  The description's own sentences (regex) only CONFIRM an entry of the same kind; a hit no other source backs is kept in
  the room's `unconfirmed` list, a reason to read it (tools/reading_targets.py), never an entry (2026-10-20: alone they
  were about a quarter wrong).
Every entry has a `trust`: `sure` (hand, exit, sides, or two sources agree), `candidate` (one source), `doubted` (the
sides reader read the room and does not back it). docs/tasks/archive/height-field/features.md says how to use them.
Left out and counted: views (far, distant, on the horizon), negated words (no trees, not a single), built walls (a town's, a
garden's: the boundary layers' business), towers' spires, and city/indoor rooms for open-land kinds."""
from __future__ import annotations

import argparse
import collections
import hashlib
import gzip
import json
import os
import random
import re
import sys
sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/

from bake.shared import exit_rule  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import mapxml, vocab  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402
ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))

FOOT = 0.3
COMPASS = ("north", "east", "south", "west", "northeast", "northwest", "southeast", "southwest")
LETTER = vocab.names()
OPPOSITE = vocab.opposite(4)
SOURCE_RANK = {"hand": 6, "exit": 5, "sides": 4, "reading": 3, "description": 2, "zone": 1}
# the sides reading (sd-2, tools/room_reading.py prepare --sides; data/world/readings/sides): a side row's kind -> ours
SIDES_KIND = {"sheer_cliff": "cliff", "chasm": "cleft", "gorge": "cleft", "ledge": "ledge", "scree": "scree"}
SIDES_FEATURE = {"overhang": "overhang", "arch": "arch", "spire": "spire", "outcrop": "outcrop", "scree": "scree",
                 "cave_mouth": "cave_mouth", "cleft": "cleft", "ledge": "ledge", "ruined_wall": "ruined_wall",
                 "standing_stones": "standing_stones", "thicket": "thicket", "lone_tree": "lone_tree"}
LAND_KINDS = {"cliff", "drop", "cleft", "ledge"}
OPEN_LAND = {"FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "SHALLOW", "WATER", "RAPIDS"}
UNDER = {"CAVERN", "TUNNEL"}

# kind -> (layer, default size {h, w, d} in units)
KINDS = {
    "cleft": ("land", {"w": 3.0, "d": 6.0}), "cliff": ("land", {"h": 6.0}), "drop": ("land", {"d": 6.0}),
    "ledge": ("land", {"w": 2.0, "h": 3.0}), "pass": ("land", {"w": 6.0, "h": 10.0}),
    "overhang": ("dressing", {"h": 4.0, "w": 4.0, "d": 2.0}), "arch": ("dressing", {"h": 5.0, "w": 4.0}),
    "spire": ("dressing", {"h": 8.0, "w": 2.0}), "outcrop": ("dressing", {"h": 3.0, "w": 4.0}),
    "boulder_field": ("dressing", {"h": 1.5, "w": 10.0}), "boulder": ("dressing", {"h": 1.5, "w": 2.0}),
    "scree": ("dressing", {"w": 8.0}), "cave_mouth": ("dressing", {"h": 2.5, "w": 2.5}),
    "ruined_wall": ("dressing", {"h": 1.5, "w": 8.0}), "standing_stones": ("dressing", {"h": 2.0, "w": 1.0}),
    "door": ("dressing", {"h": 2.2, "w": 1.2}), "secret_exit": ("dressing", {"h": 2.0, "w": 1.0}),
    "thicket": ("dressing", {"h": 2.0, "w": 6.0}), "lone_tree": ("dressing", {"h": 8.0}),
}
# kinds a dressing mesh hangs on a face (the drawer needs the bake's cliff there, or the room's cave wall)
NEEDS_FACE = {"overhang", "cave_mouth", "arch", "ledge"}
# the props layer's kinds that already draw (part of) a feature kind
PROP_KINDS = {"boulder": {"boulder"}, "boulder_field": {"boulder"}, "scree": {"rubble"}, "ruined_wall": {"ruins", "stone_blocks"},
              "standing_stones": {"standing_stone", "cairn"}, "lone_tree": {"tree"}, "thicket": {"bush"},
              "spire": {"column"}, "arch": {"archway"}}

# the description's words, per kind: (kind, pattern, way when the kind has one)
WORDS = [
    ("cleft", r"\b(clefts?|chasms?|gull(?:y|ies)|ditch(?:es)?|ravines?|gorges?|crevasses?|fissures?|rifts?|gulch|defiles?|"
              r"narrow (?:canyon|valley between)|canyons?)\b", "down"),
    ("cliff", r"\b(cliffs?|cliff-?face|cliffside|precipices?|escarpments?|sheer (?:rock|wall|face|side)s?|rock ?faces?|"
              r"walls? of (?:solid )?(?:rock|stone|granite)|rocky walls?|rock ?walls?|stone walls? of the (?:mountain|valley)|crags?)\b", None),
    ("drop", r"\b(sheer drop|(?:steep |sudden |vertical |long |deadly |dangerous )?drops? (?:off|away|sharply|steeply|down)|"
             r"falls? (?:sharply |steeply )?away|precipitous|edge of (?:a|the) (?:cliff|precipice|chasm|ravine|ridge|gorge)|"
             r"brink|plunges? (?:down|into))\b", "down"),
    ("ledge", r"\b(ledges?|shelf of rock|rocky shelf|narrow shelf|stone shelf)\b", None),
    ("overhang", r"\b(overhang\w*|jut(?:s|ting)? (?:out )?over|beetling|lip of rock|rock (?:hangs|leans) over)\b", None),
    ("arch", r"\b(natural arch(?:way)?|arch(?:way)? of (?:natural )?(?:rock|stone)|rock arch|stone arch(?:way)?|great arch)\b", None),
    ("spire", r"\b(spires?|pinnacles?|needles? of (?:rock|stone)|rock needles?|tors?|stacks? of rock|"
              r"(?:columns?|pillars?|towers?|fingers?) of (?:rock|stone)|rock (?:pillars?|columns?|towers?))\b(?!-)", None),
    ("outcrop", r"\b(outcrop\w*|rocky knolls?|knobs? of rock|rocky hillocks?|jutting rocks?|tor)\b(?!-)", None),
    ("boulder_field", r"\b(boulders|(?:huge|great|large|giant|enormous|massive) (?:rocks|stones)|"
                      r"(?<!few )(?<!small )(?<!some )(?:rocks|boulders) (?:are |lie |lay )?(?:strewn|scattered|littered)|strewn with (?:rocks|stones|boulders))\b", None),
    ("boulder", r"\b(an? (?:huge |great |large |giant |enormous |massive |lone |single )?boulder|"
                r"an? (?:huge|great|large|giant|enormous|massive) (?:rock|stone)(?=\s*[,.;]|\s+(?:lies|lay|sits|stands|rests|is|has|blocks|juts|marks|that|which|with|in|on|at|by|here|nearby)\b))", None),
    ("scree", r"\b(scree|talus|loose (?:stones|rocks|gravel|shale|scree)|shale|rock-?slides?|land-?slides?|rock-?falls?|"
              r"avalanche of (?:rock|stone)s?)\b", None),
    ("cave_mouth", r"\b(cave (?:mouth|entrance|opening)s?|mouth of (?:a|the|an?) (?:\w+ )?cave|opening in the (?:rock|cliff|mountainside|"
                   r"hillside|mountain|hill|rock face|cliff face)|entrance (?:to|of) (?:a|the) (?:\w+ )?cave(?:rn)?|cavern entrance|"
                   r"dark (?:opening|hole) in the (?:rock|cliff|hillside|mountainside)|leads? into (?:a|the) (?:\w+ )?cave)\b", None),
    ("ruined_wall", r"\b((?:ruined|crumbl\w+|broken|tumbled|fallen|toppled|collapsed|half-buried|ancient|old) (?:stone )?walls?|"
                    r"(?:remains|remnants|ruins|traces) of (?:an? |the )?(?:old |ancient |stone )*walls?|walls? (?:lie|lies|lay) in ruins?|"
                    r"walls? (?:has|have) (?:long )?(?:since )?(?:crumbled|collapsed|fallen))\b", None),
    ("standing_stones", r"\b(standing stones?|menhirs?|monoliths?|stone circle|circle of (?:standing )?stones|ring of (?:standing )?stones|"
                        r"dolmens?|cairns?)\b", None),
    ("thicket", r"\b(thickets?|brambles?|briars?|(?:dense|thick|tangled|impenetrable) (?:thorny )?(?:undergrowth|brush|bushes|"
                r"scrub|shrubs|thorns)|tangles? of (?:bushes|brambles|thorns|undergrowth)|copses?|brakes? of)\b", None),
    ("lone_tree", r"\b(an? (?:lone|solitary|single|lonely|isolated|great|huge|giant|mighty|massive|ancient|enormous|immense) "
                  r"(?:old |gnarled |twisted |dead |great )?(?:oak|ash|elm|willow|beech|pine|fir|yew|birch|chestnut|maple|tree)(?: tree)?)\b", None),
]
WORDS = [(k, re.compile(p, re.I), w) for k, p, w in WORDS]
LONE = re.compile(r"\b(lone|solitary|single|lonely|isolated|stands? alone|alone)\b", re.I)

VIEW = re.compile(r"\b(distance|distant|far (?:away|off|to|in|beyond)|far-?off|afar|horizon|miles|leagues|beyond the|loom\w*|"
                  r"silhouett\w*|on a clear day|(?:a |the )?view of|vista|panorama|vantage|barely (?:make|see)|make (?:it )?out|landmarks?|spied|glimpsed?|catch sight)\b", re.I)
NEGATED = re.compile(r"\b(no|not|nor|never|without|lack\w*|devoid of|free of|absence of|nothing)\b(?:\W+\w+){0,4}\W*$", re.I)
BUILT = re.compile(r"\b(town|city|castle|fort\w*|keep|garden|house|building|palisade|stockade|tower|brick|masonry|built|gate\w*|"
                   r"temple|church|hall|chamber|room|mansion|courtyard|tavern|inn|shop|street)\b", re.I)
NATURAL = re.compile(r"\b(rock|rocky|stone|cliffs?|mountains?|mountainside|granite|sheer|crags?|natural|cave|cliffside|valley|"
                     r"gorge|ravine|hill|hillside|slope)\b", re.I)
SAYS_DOWN = re.compile(r"\b(drops?|dropping|falls? away|below|beneath|plunges?|depths?|overlooks?|abyss|down(?:wards?|hill)?|deep|"
                       r"descends?|bottom|edge|brink|chasm)\b", re.I)
SAYS_UP = re.compile(r"\b(rises?|rising|towers?|towering|looms?|above|up(?:wards?|hill)?|overhead|upper|tall|high|soars?|soaring|"
                     r"impassable|impenetrable|blocks?|bars?)\b", re.I)
SIDE_WORD = re.compile(r"\b(north|south|east|west)(?:[- ]?(east|west))?(?:ern|erly|wards?)?\b", re.I)
NUMBER = re.compile(r"\b((?:a|one|two|three|four|five|six|seven|eight|nine|ten|twelve|fifteen|twenty|thirty|forty|fifty|sixty|"
                    r"seventy|eighty|ninety|hundred|a hundred|a few|several|some|\d+)(?:[- ](?:one|two|three|four|five|hundred))?)"
                    r"[- ](feet|foot|ft|yards?|paces?|fathoms?)(?:\W+(\w+))?(?:\W+(\w+))?", re.I)
NUM_WORDS = {"a": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
             "twelve": 12, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70,
             "eighty": 80, "ninety": 90, "hundred": 100, "a hundred": 100, "a few": 3, "several": 5, "some": 5}
UNIT_FEET = {"feet": 1, "foot": 1, "ft": 1, "yard": 3, "yards": 3, "pace": 2.5, "paces": 2.5, "fathom": 6, "fathoms": 6}
DIM_WORD = {"high": "h", "tall": "h", "up": "h", "above": "h", "height": "h", "deep": "d", "down": "d", "below": "d", "drop": "d",
            "depth": "d", "wide": "w", "across": "w", "broad": "w", "long": "w", "width": "w", "in": "w"}
HEIGHT_OF = re.compile(r"\b(?:height|size|tall as|high as) (?:of )?(?:(a|an|two|three|four|five|ten) )?(?:(?:very|quite|rather) )?"
                       r"(?:(large|tall|big|great|small|grown) )?(man|men|person|horse|horses|tree|trees|house|houses|hobbit|"
                       r"hobbits|dwarf|dwarves|elf|elves|troll|trolls|giant|giants)\b", re.I)
THING_HEIGHT = {"man": 1.8, "men": 1.8, "person": 1.8, "horse": 2.4, "horses": 2.4, "tree": 8.0, "trees": 8.0, "house": 6.0,
                "houses": 6.0, "hobbit": 1.1, "hobbits": 1.1, "dwarf": 1.4, "dwarves": 1.4, "elf": 2.0, "elves": 2.0,
                "troll": 3.0, "trolls": 3.0, "giant": 5.0, "giants": 5.0}
SMALL = re.compile(r"\b(small|low|little|short|shallow|narrow|knee|waist|tiny)\b", re.I)
BIG = re.compile(r"\b(high|tall|towering|huge|great|giant|enormous|massive|sheer|vertical|deep|immense|vast|lofty|steep|"
                 r"wide|gaping|yawning|mighty|colossal)\b", re.I)
HUGE = re.compile(r"\b(mountains?|mountainside|bottomless|abyss|immense|colossal)\b", re.I)
SHAPE = re.compile(r"\b(narrow|wide|deep|shallow|sheer|steep|jagged|sharp|smooth|rough|crumbling|mossy|moss-covered|grey|gray|"
                   r"black|red|white|dark|granite|limestone|sandstone|slate|basalt|flint|icy|frozen|wet|slick|twisted|gnarled|"
                   r"weathered|worn|ancient|cracked|broken|tumbled|overgrown|thorny|tangled|dense|lone|tall|towering|huge|"
                   r"vertical|winding|dry|rocky|loose|leaning|split|hollow|round|carved|moss|lichen|vines?|ivy)\b", re.I)
H_MAX = 40.0
AT_BOTTOM = re.compile(r"(?<!down )\b(?:at|along|on|near) the (?:very )?(?:bottom|floor|foot|base) of (?:the|a|an|this|some) (?:\w+ )?"
                       r"(?:cliffs?|valley|canyon|ravine|gorge|gully|crevice|chasm|gulch|cleft|rock ?face|wall|precipice|escarpment)\b|"
                       r"\bpile at the bottom of the cliff|\b(?:valley|canyon|ravine|gorge|gully|crevice) floor\b", re.I)


def sentences(text):
    return [s.strip() for s in re.split(r"(?<=[.!?])\s+", re.sub(r"\s+", " ", text or "")) if s.strip()]


def sentence_of(desc, quote):
    q = re.sub(r"\s+", " ", (quote or "").strip().strip('"')).lower()
    if q:
        for s in sentences(desc):
            if q[:40] in s.lower():
                return s
    return (quote or "").strip()


def number_of(word):
    w = word.lower().replace("-", " ").strip()
    if w.isdigit():
        return int(w)
    if w in NUM_WORDS:
        return NUM_WORDS[w]
    parts = w.split()
    if len(parts) == 2 and parts[0] in NUM_WORDS and parts[1] in NUM_WORDS:
        return NUM_WORDS[parts[0]] * (100 if parts[1] == "hundred" else 1) + (0 if parts[1] == "hundred" else NUM_WORDS[parts[1]])
    return None


def size_of(kind, sentence, way=None):
    """({h, w, d} in units, why) from the sentence: numbers with a dimension word, "the height of a horse", else size words
    scaling the kind's default."""
    size = dict(KINDS[kind][1])
    whys = []
    for m in NUMBER.finditer(sentence):
        n = number_of(m.group(1))
        if not n:
            continue
        v = min(round(n * UNIT_FEET[m.group(2).lower()] * FOOT, 1), H_MAX)
        dim = next((DIM_WORD[w.lower()] for w in (m.group(3), m.group(4)) if w and w.lower() in DIM_WORD), None)
        if dim is None:                            # "a fifty-foot drop", "twenty feet" with no word after: the kind's main axis
            dim = "d" if kind in ("cleft", "drop") or way == "down" else "h" if "h" in size else "w"
        size[dim] = v
        whys.append("number: " + m.group(0).strip())
    m = HEIGHT_OF.search(sentence)
    if m and not any(w.startswith("number") for w in whys):
        n = number_of(m.group(1)) if m.group(1) and m.group(1).lower() not in ("a", "an") else 1
        v = THING_HEIGHT[m.group(3).lower()] * (n or 1) * (1.2 if m.group(2) and m.group(2).lower() != "small" else 1.0)
        size["d" if way == "down" else "h"] = round(v, 1)
        whys.append("as high as: " + m.group(0))
    if whys:
        return size, "; ".join(whys)
    scale, why = 1.0, "the kind's default"
    if HUGE.search(sentence) and BIG.search(sentence):
        scale, why = 2.5, "huge: " + HUGE.search(sentence).group(0)
    elif SMALL.search(sentence) and not BIG.search(sentence):
        scale, why = 0.5, "small: " + SMALL.search(sentence).group(0)
    elif BIG.search(sentence):
        scale, why = 1.6, "big: " + BIG.search(sentence).group(0)
    return {k: round(min(v * scale, H_MAX), 1) for k, v in size.items()}, why


CLAUSE_CUT = re.compile(r"(?:[,;:]| while | whereas | but | though | although )", re.I)
EDGE_OF = re.compile(r"^(?:ern)? (?:edge|rim|brink|lip|end|side) of\b", re.I)


def side_in(sentence, start, end):
    """The compass word of the match's own clause, else the nearest within the sentence (a diagonal kept whole), else None.
    At "the northern edge of a canyon" the canyon lies the other way."""
    lo = max([0] + [m.end() for m in CLAUSE_CUT.finditer(sentence, 0, start)])
    cut = CLAUSE_CUT.search(sentence, end)
    hi = cut.start() if cut else len(sentence)
    lead = CLAUSE_CUT.search(sentence)                 # "Northwards, however, ...": a leading direction names the rest
    windows = [(lo, hi, 999)]
    if lead and lead.start() <= 25 and lo > 0:
        windows.append((0, lead.start(), 999))
    windows.append((0, len(sentence), 90))
    for n, window in enumerate(windows):
        best = _nearest(sentence, start, end, *window)
        if best:
            side_in.guessed = n == len(windows) - 1    # only the nearest word in the sentence, not the match's clause
            return best
    side_in.guessed = False
    return None


side_in.guessed = False


def _nearest(sentence, start, end, lo, hi, reach):
    best = None
    for m in SIDE_WORD.finditer(sentence, lo, hi):
        word = (m.group(1) + (m.group(2) or "")).lower()
        if word not in COMPASS:
            word = m.group(1).lower()
        if EDGE_OF.match(sentence[m.end(1) + len(m.group(2) or ""):]) and word in OPPOSITE:
            word = OPPOSITE[word]
        dist = min(abs(m.start() - end), abs(start - m.end()))
        if best is None or dist < best[0]:
            best = (dist, word)
    return best[1] if best and best[0] <= reach else None


STRONG_DOWN = re.compile(r"\b(drops?(?: off| away)?|falls? away|plunges?|brink|abyss|precipitous|edge of|"
                         r"(?:ends?|stops?|halts?|end) (?:abruptly )?at the top of|(?:you are|you stand|standing) (?:at|on) (?:the )?top of|"
                         r"on (?:the )?top of (?:this|the|some|a) (?:\w+ )?cliffs?|(?:sharply |steeply |suddenly )?falling (?:terrain|ground|land|away))\b", re.I)


def way_in(text):
    if STRONG_DOWN.search(text or ""):                 # "a steep drop off from the high ground": the drop, not the height
        return "down"
    down, up = bool(SAYS_DOWN.search(text or "")), bool(SAYS_UP.search(text or ""))
    return "down" if down and not up else "up" if up and not down else None


def shapes(sentence, extra=()):
    out = []
    for w in list(extra) + [m.group(0).lower() for m in SHAPE.finditer(sentence)]:
        if w and w not in out:
            out.append(w)
    return out[:6]


def seed_of(key, kind, side):
    return int(hashlib.sha1(("%s|%s|%s" % (key, kind, side)).encode()).hexdigest()[:8], 16)


def load_door_flags(path):
    """{room id: {letter: set(door flags)}}: the map's door flags (HIDDEN...), which pandora_survey.load_mmapper leaves out."""
    dirs = {"north": "n", "south": "s", "east": "e", "west": "w", "up": "u", "down": "d"}
    out = {}
    for r in mapxml.rooms_of(path):
        flags = {}
        for e in r.exits:
            df = {(f or "").strip() for f in e.doorflags}
            if df:
                flags[dirs.get(e.dir, "?")] = df
        if flags:
            out[int(r.id)] = flags
    return out


def _aloft(rd):
    v = (rd or {}).get("verdicts") or {}
    return (isinstance(v.get("up_a_tree"), list) and v["up_a_tree"][0] is True) or \
        (isinstance(v.get("stance"), list) and v["stance"][0] in ("aloft_built", "aloft_tree", "aloft", "up_a_tree", "upper_storey"))


def load_sides(mm, sides_dir, map_path):
    """{room id: stored sides reading} for the rooms whose reading matches the room's current text."""
    import gzip
    from bake.shared import keys as room_keys
    out = {}
    if not os.path.isdir(sides_dir):
        return out
    from bake.inputs import room_reading as rr
    rmm = rr.load(map_path)
    index = {k: i for i, k in room_keys.overlay_keys(mm).items()}
    for name in sorted(os.listdir(sides_dir)):
        if name.endswith(".jsonl.gz"):
            for line in gzip.open(os.path.join(sides_dir, name), "rt"):
                r = json.loads(line)
                i = index.get(r.get("key"))
                if i is not None and i in rmm and r.get("text_hash") == rr.text_hash(rmm, i):
                    out[i] = r
    return out


def side_list(text):
    """The compass sides a relief row's value names ("west and south banks, steep" -> [west, south])."""
    out = []
    for m in SIDE_WORD.finditer(text or ""):
        w = (m.group(1) + (m.group(2) or "")).lower()
        w = w if w in COMPASS else m.group(1).lower()
        if w not in out:
            out.append(w)
    return out


def _names_side(side, text):
    parts = [side] + [p for p in ("north", "south", "east", "west") if p in side and p != side]
    return any(re.search(r"\b%s" % p, text, re.I) for p in parts)


class Catalogue:
    def __init__(self):
        self.rooms = collections.defaultdict(dict)        # key -> {(kind, side): entry}
        self.counts = collections.Counter()
        self.terrain_of = {}
        self.confirm_only = False
        self.sides_read = set()
        self.unconfirmed = collections.defaultdict(list)    # key -> description hits no other source backs

    def offer(self, key, kind, side, source, basis, confidence, quote, sentence="", way=None, size=None, size_why=None,
              shape=(), **extra):
        if kind not in KINDS:
            self.counts["unknown kind " + kind] += 1
            return
        if side in COMPASS and re.search(r"\b(?:but|except|save|apart from)(?: to(?: the)?| for(?: the)?)? %s\b" % side,
                                         (sentence or "") + " " + (quote or ""), re.I):
            self.counts["%s side the words exclude (all but %s): left out" % (kind, side)] += 1
            return
        if side in COMPASS and re.search(r"\bonly (?:way|exit|path|passage|direction|opening)\b[^.]{0,50}\b%s" % side,
                                         (sentence or "") + " " + (quote or ""), re.I):
            if kind not in ("thicket", "boulder_field", "scree", "boulder"):
                self.counts["%s on the only way out (left out)" % kind] += 1
                return
            side = "here"                              # brambles all round, the way out east: the brambles are here
        if source == "reading" and side in COMPASS and not _names_side(side, (sentence or "") + " " + (quote or "")):
            confidence -= 0.15                         # the reading gives a side its words do not name
            extra["side_basis"] = "the reading only"
            self.counts["reading side not in the words (confidence -0.15)"] += 1
        if kind in ("drop", "cleft"):
            way = "down"
        if kind == "drop" and source in ("reading", "description") and re.search(
                r"\b(slightly|gently|gentle|mild\w*|gradual\w*|a little) (?:\w+ )?(?:lower|down|descend\w*|slop\w*)|\bslightly lower\b",
                (quote or "") + " " + (sentence or ""), re.I) and not STRONG_DOWN.search(quote or ""):
            self.counts["drop that is a gentle descent (left out)"] += 1
            return
        if kind in ("drop", "cliff") and source == "reading" and self.terrain_of.get(key) in ("INDOORS", "CITY"):
            self.counts["reading %s in a building (left out)" % kind] += 1
            return
        if size is None and kind in ("door", "secret_exit"):
            size, size_why = dict(KINDS[kind][1]), "the kind's default"
        if size is None:
            size, size_why = size_of(kind, sentence or quote or "", way)
        entry = {"kind": kind, "layer": KINDS[kind][0], "side": side, "size": size, "size_why": size_why,
                 "shape": list(shape) or shapes(sentence or quote or ""), "source": source, "basis": basis,
                 "confidence": round(confidence, 2), "quote": (quote or "")[:160]}
        if way:
            entry["way"] = way
        if kind in NEEDS_FACE:
            entry["needs_face"] = True
        entry.update(extra)
        self.counts["offered %s/%s" % (source, kind)] += 1
        if source == "description" and self.confirm_only:
            same = [ks for ks in self.rooms[key] if ks[0] == kind and (ks[1] == side or "here" in (ks[1], side))]
            if not same:
                self.unconfirmed[key].append(entry)
                self.counts["description %s alone (unconfirmed: a reason to read)" % kind] += 1
                return
            for ks in same:
                e = self.rooms[key][ks]
                if "description" not in e.get("also", []) and e["source"] != "description":
                    e["also"] = sorted(set(e.get("also", [])) | {"description"})
                    e["confidence"] = round(min(1.0, e["confidence"] + 0.1), 2)
                if e["size_why"] == "the kind's default" and entry["size_why"] != "the kind's default":
                    e["size"], e["size_why"] = entry["size"], entry["size_why"]
            return
        old = self.rooms[key].get((kind, side))
        if old is None:
            self.rooms[key][(kind, side)] = entry
            return
        rank = lambda e: (SOURCE_RANK[e["source"]], e["confidence"])
        keep, other = (entry, old) if rank(entry) > rank(old) else (old, entry)
        also = sorted(set(keep.get("also", [])) | set(other.get("also", [])) | {other["source"]} - {keep["source"]})
        if keep["size_why"] == "the kind's default" and other["size_why"] != "the kind's default":
            keep["size"], keep["size_why"] = other["size"], other["size_why"]
        if not keep.get("way") and other.get("way"):
            keep["way"] = other["way"]
        if also:
            keep["also"] = also
            keep["confidence"] = round(min(1.0, keep["confidence"] + 0.1 * len(also)), 2)
        self.rooms[key][(kind, side)] = keep


def load_props_layer(path):
    """The props layer's rooms (data/overlays/props.json.gz, gzipped or plain JSON), {} where there is none."""
    if not os.path.exists(path):
        return {}
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as handle:
        return json.load(handle).get("rooms", {})


def build(map_path, readings_dir=None, hand_path=None, features_hand=None, props_path=None):
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    from bake.facts import terrain_facts as tf
    readings_dir = readings_dir or os.path.join(ROOT, "data", "world", "readings")
    hand_path = hand_path or os.path.join(ROOT, "data", "overlays", "readings.json")
    features_hand = features_hand or os.path.join(ROOT, "data", "world", "features_hand.json")
    props_path = props_path or os.path.join(ROOT, "data", "overlays", "props.json.gz")
    mm = pandora_survey.load_mmapper(map_path)
    doors = load_door_flags(map_path)
    readings = tf.load_readings(mm, readings_dir)
    keys = room_keys.overlay_keys(mm)
    by_key = {k: i for i, k in keys.items()}
    cat = Catalogue()
    c = cat.counts
    cat.terrain_of = {keys[i]: r["terrain"] for i, r in mm.items()}

    def underground(i):
        v = (readings.get(i) or {}).get("verdicts") or {}
        return mm[i]["terrain"] in UNDER or (isinstance(v.get("sky"), list) and v["sky"][0] == "under_rock") or \
            (isinstance(v.get("stance"), list) and v["stance"][0] in ("underground", "cellar"))

    at = {(r["x"], r["y"], r["z"]): i for i, r in mm.items()}
    step = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}

    # 1. the hand
    hand = json.load(open(hand_path)).get("rooms", {}) if os.path.exists(hand_path) else {}
    for key, entry in hand.items():
        if key not in by_key:
            continue
        desc = mm[by_key[key]]["desc"]
        for side, sk in (entry.get("side_kinds") or {}).items():
            if not isinstance(sk, dict) or sk.get("kind") != "cliff" or side not in COMPASS:
                continue
            ev = str(sk.get("evidence", ""))
            quote = (re.findall(r'"([^"]+)"', ev) or [ev])[-1]
            sentence = sentence_of(desc, quote)
            cat.offer(key, "cliff", side, "hand", "curated", 1.0, quote, sentence, way=way_in(sentence) or "up", side_fact=True)
    fh = json.load(open(features_hand)) if os.path.exists(features_hand) else {}
    suppress = collections.defaultdict(set)
    for key, entry in (fh.get("rooms") or {}).items():
        for add in entry.get("add") or []:
            add = dict(add)
            kind, side = add.pop("kind"), add.pop("side", "here")
            quote, why = add.pop("quote", ""), add.pop("why", "hand")
            cat.offer(key, kind, side, "hand", "curated", 1.0, quote, why=why, **add)
        for s in entry.get("suppress") or []:
            suppress[key].add((s.get("kind"), s.get("side", "*")))

    # 2. the exits' flags, 5. the zone's grid (both per room)
    for i, r in mm.items():
        key, terrain = keys[i], r["terrain"]
        reading_exits = (readings.get(i) or {}).get("exits") or {}
        for letter, targets in r["exs"].items():
            side = LETTER.get(letter)
            if side is None or not targets:
                continue
            flags = r["xf"].get(letter, set())
            df = doors.get(i, {}).get(letter, set())
            rex = reading_exits.get(side) or {}
            rkind = rex.get("kind") if isinstance(rex.get("kind"), list) else None
            rquote = rkind[2] if rkind and len(rkind) > 2 and isinstance(rkind[2], str) else ""
            if not exit_rule.is_exit(flags):
                continue
            treeish = lambda j: j in mm and (mm[j]["terrain"] in ("INDOORS", "CITY") or re.search(r"\btree|branch|ladder|rope|roof|tower|platform|flet|web|nest",
                                                                         mm[j]["name"], re.I) or _aloft(readings.get(j)))
            if "CLIMB" in flags and (treeish(i) or treeish(targets[0])):
                c["exit CLIMB in a tree or a building (left out)"] += 1
            elif "CLIMB" in flags:
                way = side if side in ("up", "down") else None
                if way is None and targets[0] in mm:
                    dz = mm[targets[0]]["z"] - r["z"]
                    way = "up" if dz > 0 else "down" if dz < 0 else None
                if way is None:
                    way = way_in(rquote) or way_in(sentence_of(r["desc"], rquote) if rquote else "")
                if way is None and side in step:           # the sentence naming that side ("the land rises sharply to the south")
                    way = next((w for w in (way_in(t) for t in sentences(r["desc"]) if re.search(r"\b%s" % side, t, re.I)) if w), None)
                cat.offer(key, "cliff", side if side in step else "here", "exit", "flag", 0.85, rquote or "exit flag CLIMB " + side,
                          sentence_of(r["desc"], rquote) if rquote else "", way=way, climb=side, size={"h": 4.0},
                          size_why="a climbed face: about a storey")
                c["exit CLIMB"] += 1
            if "FALL" in flags:
                cat.offer(key, "drop", side if side in step else "here", "exit", "flag", 0.85, rquote or "exit flag FALL " + side,
                          way="down", fall=side)
            if "DOOR" in flags:
                door = rex.get("door") if isinstance(rex.get("door"), list) else None
                look = door[0] if door and isinstance(door[0], dict) else {}
                dquote = door[2] if door and len(door) > 2 and isinstance(door[2], str) else rquote
                shape = [w for w in (look.get("look"), look.get("material"), rkind[0] if rkind else None) if isinstance(w, str)]
                if "HIDDEN" in df:
                    cat.offer(key, "secret_exit", side, "exit", "flag", 0.95, dquote or "door flag HIDDEN " + side,
                              sentence_of(r["desc"], dquote) if dquote else "", shape=shape, door_flags=sorted(df))
                else:
                    cat.offer(key, "door", side, "exit", "flag", 0.95, dquote or "exit flag DOOR " + side,
                              sentence_of(r["desc"], dquote) if dquote else "", shape=shape,
                              **({"door_flags": sorted(df)} if df else {}))
            # zone: out of the open land into a cave or tunnel room
            t = targets[0]
            NOT_CAVE = r"\b(tomb|grave|barrow|crypt|cache|cellar|vault|cistern|sewer|mound|burrow|warren|dungeon|well)s?\b"
            CAVE = r"\b(caves?|cavern|grotto|hollow|opening|hole|mouth|crack|cleft|tunnel|den|lair|mine|shaft|passage)\b"
            if terrain in OPEN_LAND and t in mm and mm[t]["terrain"] in UNDER and \
                    re.search(NOT_CAVE, mm[t]["name"] + " " + mm[t]["desc"][:200], re.I) and not re.search(r"\bcaves?\b|\bcavern", mm[t]["name"], re.I):
                c["zone cave mouth into a tomb, cache or cellar (left out)"] += 1
            elif terrain in OPEN_LAND and t in mm and mm[t]["terrain"] in UNDER and treeish(t):
                c["zone cave mouth into a tree or a building (left out)"] += 1
            elif terrain in OPEN_LAND and t in mm and mm[t]["terrain"] in UNDER and underground(i):
                c["zone cave mouth from a room already underground (left out)"] += 1
            elif terrain in OPEN_LAND and t in mm and mm[t]["terrain"] in UNDER:
                said = re.search(CAVE, mm[t]["name"] + " " + r["desc"], re.I)
                if not said:
                    cat.unconfirmed[key].append({"kind": "cave_mouth", "side": side, "quote": "exit %s into %s %s" % (side, mm[t]["terrain"], mm[t]["name"]),
                                                 "confidence": 0.45})
                    c["zone cave mouth with no cave words (unconfirmed)"] += 1
                    continue
                cat.offer(key, "cave_mouth", side, "zone", "implied", 0.6, "exit %s into %s %s" % (side, mm[t]["terrain"], mm[t]["name"]),
                          shape=[w for w in ([rkind[0]] if rkind else []) if isinstance(w, str)], into=t)
        # zone: a pass between two mountain rooms it does not reach
        if terrain in ("MOUNTAINS", "HILLS", "ROAD", "FIELD", "BRUSH", "FOREST"):
            for a, b in (("north", "south"), ("east", "west")):
                walls = []
                for s in (a, b):
                    dx, dy = step[s]
                    j = at.get((r["x"] + dx, r["y"] + dy, r["z"]))
                    linked = j is not None and (j in r["exs"].get(s[0], []) or i in mm[j]["exs"].get(OPPOSITE[s][0], []))
                    if j is not None and mm[j]["terrain"] == "MOUNTAINS" and not linked:
                        walls.append(s)
                axis = [s for s in (("east", "west") if a == "north" else ("north", "south")) if r["exs"].get(s[0])]
                if len(walls) == 2 and axis:
                    sentence = next((s for s in sentences(r["desc"]) if re.search(r"\b(pass|mountains?|valley|between)\b", s, re.I)), "")
                    cat.offer(key, "pass", "here", "zone", "implied", 0.5 + (0.2 if sentence else 0.0),
                              "MOUNTAINS rooms %s and %s, no way to them; the way runs %s" % (a, b, "-".join(axis)), sentence,
                              rims=walls, axis=axis)
                    c["zone pass"] += 1

    # 2b. the sides reading (sd-2): one careful reader per room, a side's kind, its sense (up/down) and how near
    sides_read = load_sides(mm, os.path.join(readings_dir, "sides"), map_path)
    for i, sr in sides_read.items():
        key = keys[i]
        for row in sr.get("sides") or []:
            kind = SIDES_KIND.get(row.get("kind"))
            if kind is None or row.get("where") != "here":
                c["sides row not a feature here (%s, %s)" % (row.get("kind"), row.get("where"))] += 1
                continue
            sense = row.get("sense")
            if kind == "cliff" and sense == "down":
                kind = "drop"
            text = " ".join(x for x in (row.get("height"), row.get("quote")) if x)
            size, why = size_of(kind, text, sense)
            cat.offer(key, kind, row["side"] if row["side"] in COMPASS else "here", "sides", row.get("basis", "stated"),
                      0.9 if row.get("basis") == "stated" else 0.75, row.get("quote", ""), way=sense, size=size,
                      size_why=why, shape=[w for w in (row.get("rock"),) if w], sides_way=row.get("way"))
        for f in sr.get("features") or []:
            kind = SIDES_FEATURE.get(f.get("kind"))
            if f.get("kind") == "boulders":
                kind = "boulder" if f.get("count") == "one" else "boulder_field"
            if kind is None or f.get("where") == "far":
                c["sides feature far or off the list (%s, %s)" % (f.get("kind"), f.get("where"))] += 1
                continue
            text = " ".join(x for x in (f.get("size"), f.get("quote")) if x)
            size, why = size_of(kind, text)
            side = f["side"] if f.get("side") in COMPASS or f.get("side") in ("up", "down") else "here"
            cat.offer(key, kind, side, "sides", f.get("basis", "stated"), 0.9 if f.get("basis") == "stated" else 0.75,
                      f.get("quote", ""), size=size, size_why=why, shape=[w for w in (f.get("look"),) if w],
                      count=f.get("count"), near=f.get("where"))
        on = (sr.get("self") or {}).get("on")
        if on in ("gully", "ledge") and (sr["self"].get("basis") in ("stated", "implied")):
            cat.offer(key, "cleft" if on == "gully" else "ledge", "here", "sides", sr["self"]["basis"], 0.85,
                      sr["self"].get("quote") or "", self_on=on)
    cat.sides_read = {keys[i] for i in sides_read}

    # 3. the readings
    blocked_kind = {"cliff": "cliff", "cliffs": "cliff", "precipice": "cliff", "escarpment": "cliff", "scarp": "cliff",
                    "rock_wall": "cliff", "wall": "cliff", "chasm": "cleft", "ravine": "cleft", "gorge": "cleft",
                    "crevasse": "cleft", "ditch": "cleft", "gully": "cleft", "fissure": "cleft", "drop": "drop", "edge": "drop",
                    "ledge": "ledge", "outcrop": "outcrop", "rock": "outcrop", "rocks": "outcrop", "boulders": "boulder_field",
                    "boulder": "boulder", "rubble": "scree", "scree": "scree", "rockfall": "scree", "landslide": "scree",
                    "thorns": "thicket", "brambles": "thicket", "thicket": "thicket", "briars": "thicket", "brush": "thicket"}
    side_fact_kinds = {"cliff", "cliffs", "precipice", "escarpment", "scarp", "wall", "rock_wall", "chasm", "drop", "edge", "ravine",
                       "gorge", "ledge", "outcrop", "rock", "rocks", "boulders", "scree"}
    relief_kind = {"cliff": "cliff", "drop": "drop", "ledge": "ledge", "boulders": "boulder_field", "crack": "cleft",
                   "ridge": "outcrop", "rock": "outcrop", "hollow": None}
    for i, rd in readings.items():
        key, desc, terrain = keys[i], mm[i]["desc"], mm[i]["terrain"]
        rows = [row for row in rd.get("features") or [] if isinstance(row, list) and len(row) >= 4]
        quote_of = lambda row, at_=4: ([e for e in row[at_:] if isinstance(e, str)] or [""])[0]
        v = rd.get("verdicts") or {}
        aloft = (isinstance(v.get("up_a_tree"), list) and v["up_a_tree"][0] is True) or terrain in ("INDOORS", "CITY") or \
            (isinstance(v.get("stance"), list) and v["stance"][0] in ("aloft_built", "aloft_tree", "aloft", "up_a_tree", "upper_storey"))
        cliff_h = next((row for row in rows if row[0] == "relief" and row[1] == "cliff_height"), None)
        cliff_m = next((row[2] for row in rows if row[0] == "relief" and row[1] == "cliff_material" and isinstance(row[2], str)), None)
        for row in rows:
            cat_, sub, val, basis = row[0], row[1], row[2], row[3]
            if basis not in ("stated", "implied"):
                continue
            conf = 0.8 if basis == "stated" else 0.6
            quote = quote_of(row)
            sentence = sentence_of(desc, quote)
            if quote and VIEW.search(quote):
                c["reading row a view (left out)"] += 1
                continue
            if cat_ == "vegetation" and underground(i):
                c["reading vegetation underground (left out)"] += 1
                continue
            if cat_ in ("blocked", "relief") and re.search(r"\b(muddy|mud|earthen|earth|dirt|grassy|sandy) (?:\w+ )?banks?\b|\bbanks? (?:is|are) (?:too )?(?:muddy|slippery|soft)",
                                                    quote + " " + sentence, re.I) and not re.search(r"\b(rock\w*|stone|cliffs?|granite|sheer)\b", sentence, re.I):
                c["reading cliff that is a muddy bank (left out)"] += 1
                continue
            if cat_ == "blocked":
                kind = blocked_kind.get(str(val))
                if kind is None:
                    continue
                if str(val) == "wall" and (not NATURAL.search(sentence) or BUILT.search(sentence)):
                    c["reading blocked wall, built (left out)"] += 1
                    continue
                side = sub if sub in COMPASS or sub in ("up", "down") else "here"
                way = ("down" if STRONG_DOWN.search(sentence) else None) or way_in(quote) or way_in(sentence) or \
                    ("down" if kind in ("cleft", "drop") else "up" if kind == "cliff" else None)
                extra = {"side_fact": True} if str(val) in side_fact_kinds and basis == "stated" and sub in OPPOSITE else {}
                shape = [str(val)] + ([cliff_m] if kind == "cliff" and cliff_m else [])
                cat.offer(key, kind, side, "reading", basis, conf, quote, sentence, way=way, shape=shapes(sentence, shape), **extra)
            elif cat_ == "relief" and sub in relief_kind and relief_kind[sub]:
                kind = relief_kind[sub]
                sides = side_list(val if isinstance(val, str) else "") or [s for s in [side_in(sentence, 0, len(sentence))] if s] or ["here"]
                sz = None
                if kind == "cliff" and cliff_h:
                    sz, why = size_of(kind, sentence_of(desc, quote_of(cliff_h)) + " " + str(cliff_h[2]))
                for side in sides:
                    way = ("down" if STRONG_DOWN.search(sentence) else None) or way_in(quote) or way_in(sentence) or \
                        ("down" if kind in ("drop", "cleft") else None)
                    cat.offer(key, kind, side, "reading", basis, conf - 0.05, quote, sentence, way=way, size=sz,
                              size_why=why if sz else None,
                              shape=shapes(sentence, [cliff_m] if kind == "cliff" and cliff_m else []))
            elif cat_ == "relief" and sub == "steps_cut":
                c["reading steps cut (shape only)"] += 1
            elif cat_ == "height" and sub == "drop_below" and aloft:
                c["reading drop below from a tree or a building (left out)"] += 1
            elif cat_ == "height" and sub == "drop_below":
                d = {"small": 2.0, "medium": 5.0, "high": 10.0, "very_high": 20.0}.get(str(val), 6.0)
                sz, why = size_of("drop", sentence, "down")
                if why == "the kind's default" or not why.startswith("number"):
                    sz, why = {"d": d}, "the reading's drop: " + str(val)
                cat.offer(key, "drop", side_in(sentence, 0, len(sentence)) or "here", "reading", basis, conf - 0.1, quote, sentence,
                          way="down", size=sz, size_why=why)
            elif cat_ == "hazard" and sub == "danger" and isinstance(val, dict) and val.get("what") == "fall" and not \
                    re.search(r"\b(drops?|cliffs?|edge|brink|precipi\w+|plung\w+|chasm|abyss|ravine|gorge|falls? away|sheer|ledge)\b", sentence + " " + quote, re.I):
                c["reading fall hazard with no drop words: a slope (left out)"] += 1
            elif cat_ == "hazard" and sub == "danger" and isinstance(val, dict) and val.get("what") == "fall":
                side = val.get("toward") if val.get("toward") in COMPASS else "here"
                cat.offer(key, "drop", side, "reading", basis, conf - 0.1, quote, sentence, way="down", danger=val.get("severity"))
            elif cat_ == "vegetation" and isinstance(val, str):
                thick = re.search(r"\b(thicket|bramble|briar|impenetrable|tangle|dense|copse)\w*", val, re.I) and \
                    not re.search(r"\b(a few|a single|a large|one|lone|an?) (?:\w+ )?(?:bush|shrub|tree)\b", val + " " + quote, re.I)
                bushy = re.search(r"\b(thicket|bramble|briar|thorn|undergrowth|brush|bush|shrub|scrub|copse|bracken|vines?)\w*", val, re.I)
                hedge = re.search(r"\bhedges?\b|\bplanted\b", val + " " + sentence, re.I)
                if hedge and sub in ("undergrowth", "density", "hedges", "bushes", "shrubs"):
                    c["reading thicket, a hedge (left out)"] += 1
                elif sub in ("undergrowth", "density", "bushes", "shrubs") and thick and (sub != "density" or bushy) \
                        and not re.search(r"\bno\b|none", val):
                    cat.offer(key, "thicket", side_in(sentence, 0, len(sentence)) or "here", "reading", basis, conf - 0.1, quote,
                              sentence, shape=shapes(val + " " + sentence))
                elif sub == "trees" and LONE.search(val):
                    cat.offer(key, "lone_tree", side_in(sentence, 0, len(sentence)) or "here", "reading", basis, conf, quote, sentence,
                              shape=shapes(val))
        for side, ex in (rd.get("exits") or {}).items():
            k = ex.get("kind") if isinstance(ex, dict) else None
            if not (isinstance(k, list) and len(k) >= 2 and k[1] in ("stated", "implied")):
                continue
            q = k[2] if len(k) > 2 and isinstance(k[2], str) else ""
            sd = side if side in COMPASS or side in ("up", "down") else "here"
            if k[0] == "secret_door":
                cat.offer(key, "secret_exit", sd, "reading", k[1], 0.75, q, sentence_of(desc, q))
            elif k[0] in ("crack", "crawl") and terrain in OPEN_LAND:
                cat.offer(key, "cave_mouth", sd, "reading", k[1], 0.65, q, sentence_of(desc, q), shape=[k[0]])
            elif k[0] == "ledge":
                cat.offer(key, "ledge", sd, "reading", k[1], 0.7, q, sentence_of(desc, q))

        # the readings' props and free-text rows: what the room reading saw without a row of the catalogue's kind
        open_land = terrain in OPEN_LAND and not underground(i)
        for pr in rd.get("props") or []:
            if not isinstance(pr, dict):
                continue
            pk, what, q = str(pr.get("kind")), str(pr.get("what") or ""), str(pr.get("e") or "")
            sentence = sentence_of(desc, q)
            if q and VIEW.search(q + " " + what):
                c["reading prop in a view (left out)"] += 1
                continue
            where = str(pr.get("where") or "")
            sd = side_list(where)[0] if side_list(where) else "here"
            kind = None
            if pk == "boulder":
                kind = "boulder_field" if re.search(r"\b(boulders|many|scattered|strewn|field|littered|piles?)\b", what, re.I) else "boulder"
            elif pk == "rubble" and open_land and not re.search(r"\b(weapons?|bricks?|gates?|wood\w*|planks?|pottery|bones?|furniture|debris of)\b", what + " " + q, re.I):
                kind = "scree"
            elif pk in ("ruins", "stone_blocks", "wall") and open_land and re.search(r"\bwalls?\b", what + " " + q, re.I) and re.search(r"\b(ruin\w*|crumbl\w*|broken|tumbled|fallen|remains|old)\b", what + " " + q, re.I):
                kind = "ruined_wall"
            elif pk in ("standing_stone", "cairn"):
                kind = "standing_stones"
            elif pk == "tree" and open_land and LONE.search(what + " " + q):
                kind = "lone_tree"
            elif pk == "archway" and re.search(r"\b(natural|rock|stone arch of|of rock)\b", what + " " + q, re.I) and not BUILT.search(what):
                kind = "arch"
            if kind:
                cat.offer(key, kind, sd, "reading", "stated", 0.75, q, sentence, shape=shapes(what), prop=pk)
        for row in rows:
            cat_, sub, val, basis = row[0], row[1], row[2], row[3]
            if basis not in ("stated", "implied"):
                continue
            quote = quote_of(row)
            text = (val if isinstance(val, str) else json.dumps(val)) + " " + quote
            sentence = sentence_of(desc, quote)
            if cat_ == "view":
                continue
            if cat_ == "built" and sub == "structures" and open_land and re.search(
                    r"\b(ruin\w*|crumbl\w*|broken|tumbled|fallen|remains|remnants)\b[^,.;]{0,30}\bwalls?\b|\bwalls?\b[^,.;]{0,30}\b(ruin\w*|crumbl\w*|collapsed)", text, re.I):
                cat.offer(key, "ruined_wall", side_in(sentence, 0, len(sentence)) or "here", "reading", basis, 0.7, quote, sentence)
            elif re.search(r"\boverhang\w*", text, re.I) and re.search(r"\b(rock|stone|cliff|crag|ledge|granite)\w*", text + " " + sentence, re.I) \
                    and cat_ in ("relief", "position", "blocked", "built"):
                cat.offer(key, "overhang", side_in(sentence, 0, len(sentence)) or "here", "reading", basis, 0.7, quote, sentence)
            elif cat_ == "place" and sub == "kind" and str(val) == "ledge":
                cat.offer(key, "ledge", "here", "reading", basis, 0.7, quote, sentence)
            elif cat_ == "place" and sub == "kind" and str(val) in ("ravine", "gorge", "chasm", "gully", "canyon", "cleft") :
                cat.offer(key, "cleft", "here", "reading", basis, 0.7, quote, sentence)

    # the readings' view rows: what the room reading put far off (a description hit on the same words is a view)
    views = collections.defaultdict(list)
    for i, rd in readings.items():
        for row in rd.get("features") or []:
            if isinstance(row, list) and len(row) >= 3 and row[0] == "view":
                views[i].append((str(row[2]) + " " + " ".join(e for e in row[3:] if isinstance(e, str))).lower())

    # 4. the description's own sentences: they confirm what another source says; alone they are only a reason to read
    cat.confirm_only = True
    for i, r in mm.items():
        key, terrain = keys[i], r["terrain"]
        under = underground(i)
        for s in sentences(r["desc"]):
            for kind, pat, kway in WORDS:
                for m in pat.finditer(s):
                    before = s[:m.start()]
                    if NEGATED.search(before):
                        c["description %s negated (left out)" % kind] += 1
                        continue
                    if VIEW.search(s) and kind not in ("door", "secret_exit"):
                        c["description %s in a view (left out)" % kind] += 1
                        continue
                    if terrain in ("CITY", "INDOORS") and kind not in ("secret_exit",):
                        c["description %s in a city/indoor room (left out)" % kind] += 1
                        continue
                    if kind == "cliff" and (under or terrain == "INDOORS") and not re.search(r"\b(cliffs?|precipices?|chasm|abyss)\b", m.group(0), re.I):
                        c["description cliff, a tunnel's or cave's own walls (left out)"] += 1
                        continue
                    if kind == "cleft" and re.search(r"\b(mud|ice|crust|mosaic|tiny|thin|hairline|bark|wood|plaster)\b", s, re.I) \
                            and re.match(r"(fissure|crevice|crack)", m.group(1), re.I):
                        c["description cleft, small cracks (left out)"] += 1
                        continue
                    if kind == "overhang" and re.search(r"\b(branch\w*|bough\w*|trees?|canopy|roof|eaves|leaves|vines?|balcon\w*)\b", s, re.I) \
                            and not re.search(r"\b(rock|stone|cliff|crag|granite|ledge)\w*", s, re.I):
                        c["description overhang of branches or a roof (left out)"] += 1
                        continue
                    if kind in ("thicket", "lone_tree") and re.search(r"\b(burnt|burned|scorched|charred|coaled|once|used to|felled|cut down|stumps?)\b", s, re.I):
                        c["description %s burnt or gone (left out)" % kind] += 1
                        continue
                    if kind == "boulder_field" and re.search(r"\b(on|over|among|between|around) (?:the )?boulders\b", s, re.I) and \
                            not re.search(r"\b(strewn|scattered|littered|covered|full of|field|many|countless|numerous)\b", s, re.I):
                        kind = "boulder"                   # "fungi grows on boulders": some boulders, not a field
                    if kind == "cleft" and re.search(r"\b(cliff wall|rock wall|escarpment|sheer cliff)\b", s + " " + r["desc"], re.I) and \
                            m.group(1).lower() in ("rift", "rifts"):
                        c["description rift that is the cliff (left out)"] += 1
                        continue
                    if kind == "thicket" and re.search(r"\bhedges?\b|\bplanted\b", s, re.I):
                        c["description thicket, a hedge (left out)"] += 1
                        continue
                    if kind == "spire" and BUILT.search(s):
                        c["description spire of a building (left out)"] += 1
                        continue
                    if kind == "cliff" and m.group(0).lower().startswith(("stone wall", "wall")) and BUILT.search(s):
                        c["description cliff, a built wall (left out)"] += 1
                        continue
                    if kind == "ruined_wall" and re.search(r"\b(cave|tunnel|cavern|chamber|room|passage)\b", s, re.I) and terrain in UNDER:
                        c["description ruined wall underground (left out)"] += 1
                        continue
                    if kind == "lone_tree" and terrain == "FOREST" and not LONE.search(s):
                        c["description great tree inside a forest (left out)"] += 1
                        continue
                    if kind == "thicket" and under:
                        c["description thicket underground: roots (left out)"] += 1
                        continue
                    if kind == "cave_mouth" and under and not re.search(r"\b(daylight|light|outside|sky)\b", s, re.I):
                        c["description cave mouth from inside, no daylight (left out)"] += 1
                        continue
                    if kind == "boulder_field" and re.search(r"\b(small|smaller|little|tiny|loose)\s+(?:rocks|stones)\b", s, re.I) \
                            and not re.search(r"\bboulders\b", s, re.I):
                        kind = "scree"                     # "a multitude of smaller rocks lie scattered": loose stones
                    if kind == "boulder_field" and re.search(r"\b(a few|a couple of|two|three|some|several|occasional) (?:[\w,]+ ){0,3}boulders\b", s, re.I):
                        kind = "boulder"                   # "a few boulders on the side": boulders, not a field of them
                    hit = m.group(0).lower()
                    if any(hit in v or (m.group(1) or "").lower() in v.split() for v in views.get(i, ())):
                        c["description %s, the reading's view row (left out)" % kind] += 1
                        continue
                    side = side_in(s, m.start(), m.end()) or "here"
                    guessed = side_in.guessed
                    way = kway or (way_in(s) if kind in ("cliff", "ledge") else None)
                    if kind == "cliff" and re.search(r"\b(bottom|floor|foot|base) of\b", s, re.I):
                        way = "up"
                    stated = side != "here" or kind not in ("cliff", "drop", "cleft")
                    lo = max(0, min(m.start() - 50, len(s) - 140))
                    conf = (0.6 if stated else 0.45) - (0.15 if guessed else 0.0)
                    if guessed:
                        extra_d = {"side_guessed": True}
                    else:
                        extra_d = {}
                    cat.offer(keys[i], kind, side, "description", "stated" if stated else "implied", conf,
                              s[lo:lo + 140].strip(), s, way=way, shape=shapes(s, [m.group(1).lower()] if m.lastindex else []), **extra_d)
                    break                                  # one hit per kind and sentence

    # merge, clefts' rims, the props drawn, suppressions
    props = load_props_layer(props_path)
    out = {}
    id_of = by_key
    for key, entries in cat.rooms.items():
        i = id_of.get(key)
        drawn = {a.get("prop") for a in (props.get(key) or {}).get("baked_props") or [] if isinstance(a, dict)}
        cliffs = {s for (k, s) in entries if k == "cliff" and s in OPPOSITE}
        at_bottom = i in mm and AT_BOTTOM.search(re.sub(r"\s+", " ", mm[i]["desc"]))
        rows = []
        for (kind, side), e in sorted(entries.items(), key=lambda kv: (kv[0][0], kv[0][1])):
            if (kind, side) in suppress.get(key, ()) or (kind, "*") in suppress.get(key, ()):
                c["suppressed by the hand"] += 1
                continue
            if e.pop("side_guessed", False) and any(k2 == kind and s2 != side and s2 != "here" for (k2, s2) in entries):
                c["description side guessed, the same kind stated elsewhere (left out)"] += 1
                continue
            if kind == "cleft" and "rims" not in e:
                for a, b in (("north", "south"), ("east", "west")):
                    if a in cliffs and b in cliffs:
                        e["rims"] = [a, b]
            if kind == "cliff" and at_bottom and e["source"] != "exit" and e.get("way") != "up":
                e["way"] = "up"
                e["way_why"] = "the room is at the bottom: " + at_bottom.group(0)
                c["cliff way up: the room at the bottom"] += 1
            hit = PROP_KINDS.get(kind, set()) & drawn
            if hit:
                e["prop_drawn"] = sorted(hit)
            e["trust"] = "sure" if e["source"] in ("hand", "exit", "sides") or e.get("also") else "candidate"
            if key in cat.sides_read and e["source"] in ("reading", "description") and "sides" not in e.get("also", []):
                e["trust"] = "doubted"                 # the sides reader read the room and did not find it
                c["entry the sides reading does not back (doubted)"] += 1
            e["seed"] = seed_of(key, kind, side)
            rows.append(e)
        if rows:
            out[key] = {"id": i, "name": mm[i]["name"] if i in mm else "", "terrain": mm[i]["terrain"] if i in mm else "",
                        "area": mm[i]["area"] if i in mm else "", "features": rows}
    totals = collections.Counter()
    for room in out.values():
        for e in room["features"]:
            totals["kind " + e["kind"]] += 1
            totals["source " + e["source"]] += 1
            totals["layer " + e["layer"]] += 1
            totals["trust %s" % e["trust"]] += 1
            if e["source"] not in ("hand", "exit"):
                totals["word-read trust %s" % e["trust"]] += 1
            totals["terrain %s" % room["terrain"]] += 1
            for a in e.get("also", []):
                totals["also " + a] += 1
    for key, hits in cat.unconfirmed.items():
        i = id_of.get(key)
        room = out.setdefault(key, {"id": i, "name": mm[i]["name"] if i in mm else "", "terrain": mm[i]["terrain"] if i in mm else "",
                                    "area": mm[i]["area"] if i in mm else "", "features": []})
        room["unconfirmed"] = [{k: h[k] for k in ("kind", "side", "quote", "confidence") if k in h} for h in hits]
        totals["unconfirmed description hits"] += len(hits)
    totals["rooms"] = len(out)
    totals["entries"] = sum(len(r["features"]) for r in out.values())
    return out, totals, c, mm


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--readings", default=None)
    ap.add_argument("--out", default=None, help="write the layer here (data/world/features.json.gz; .gz is gzipped, a room a line)")
    ap.add_argument("--rooms", default="", help="MMapper ids to print")
    ap.add_argument("--sample", type=int, default=0, help="print N random entries with their room's description")
    ap.add_argument("--seed", type=int, default=20261020)
    ap.add_argument("--sample-trust", default="", help="sample only sure or candidate entries")
    ap.add_argument("--sample-sources", default="", help="sample only these sources (reading,description,zone)")
    a = ap.parse_args(argv)
    out, totals, counts, mm = build(a.map, a.readings)
    for k, v in sorted(totals.items()):
        print("%-40s %d" % (k, v))
    print("-- left out / offered")
    for k, v in sorted(counts.items()):
        print("%-60s %d" % (k, v))
    by_id = {r["id"]: (k, r) for k, r in out.items()}
    for rid in [int(x) for x in a.rooms.split(",") if x]:
        k, r = by_id.get(rid, (None, None))
        print("\n%s %s" % (rid, k), json.dumps(r, indent=1) if r else "no features")
    if a.sample:
        only = set(x for x in a.sample_sources.split(",") if x)
        flat = [(k, e) for k, r in sorted(out.items()) for e in r["features"] if (not only or e["source"] in only)
                and (not a.sample_trust or e["trust"] == a.sample_trust)]
        for n, (k, e) in enumerate(random.Random(a.seed).sample(flat, a.sample), 1):
            r = out[k]
            print("\n#%d %s %s (%s, %s) %s/%s side=%s way=%s size=%s [%s] conf=%.2f also=%s\n  quote: %s\n  desc: %s" % (
                n, r["id"], r["name"], r["terrain"], r["area"], e["source"], e["kind"], e["side"], e.get("way"), e["size"],
                e["size_why"], e["confidence"], e.get("also", []), e["quote"], re.sub(r"\s+", " ", mm[r["id"]]["desc"])))
    if a.out:
        stream = gzip_writer(a.out, "wt") if a.out.endswith(".gz") else open(a.out, "wt", encoding="utf-8")
        with stream as fh:
            fh.write('{"schema": 1,\n"generated_by": "tools/feature_catalogue.py",\n')
            fh.write('"_comment": "GENERATED; never edit by hand: put corrections in data/world/features_hand.json and run the tool. '
                     'See docs/tasks/archive/height-field/features.md. Sizes in units (0.3 a foot).",\n')
            fh.write('"counts": %s,\n"rooms": {\n' % json.dumps(dict(sorted(totals.items())), sort_keys=True))
            items = sorted(out.items())
            for n, (k, r) in enumerate(items):
                fh.write("%s: %s%s\n" % (json.dumps(k), json.dumps(r, sort_keys=True, separators=(",", ":")), "," if n + 1 < len(items) else ""))
            fh.write("}}\n")
        print("-> %s (%d rooms)" % (a.out, len(out)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
