#!/usr/bin/env python3
"""The walls and drops the rooms' words state on a side, for the land (the planes-and-faces stage, bake/planes/planes_faces.py).

  tools/side_facts.py [--map=MAP] [--readings=DIR] [--out=FILE] [--rooms=ID,ID,...]

A side fact says: on this side of this room the land goes UP (a wall, a cliff, mountains rising) or DOWN (a drop, a chasm, an
edge), by about this much, this steeply, and why (the quote). Until 2026-10-21 nothing made the land from such words: the bake's
cliff letters and the client's rock sides (tools/readings_sides.py) only marked a step the land already had, and the readings'
side cues (bake/facts/terrain_facts.py `cues`) were measured, never applied. The stage now holds the land beyond a free side to the
fact, and orders two rooms whose shared side carries one (bake/planes/planes_faces.py, SIDE_FACTS).

Where a fact comes from, strongest first:
  1. the hand (data/overlays/readings.json `side_kinds` cliff on a compass side, curated: the user's MAPEDIT entries);
  2. the stored readings (data/world/readings): a `blocked` feature row on a compass side, basis `stated`, of a height kind
     (cliff, chasm, ledge, mountains, outcrop, rock wall...), the way (up or down) from its quote, else the row's kind, else the
     reading's own `rises` row of that side;
  3. the reading's `rises` row of a side with `++` or `--` stated (a steep rise or fall, no wall named): a steep slope.
A side a walked compass exit crosses (no CLIMB) gets no fact: the walk wins (K7, no face across a walk); it is counted.
The height comes from the room's own sentence that holds the quote: a number of feet or yards first ("fifty feet": 15 units, the
user's 0.3 a foot), else the size words (small, high, towering, mountains...), else the kind's default. Diagonal sides are
counted, not used (the land's sides are four).

Without --out it prints the counts and, with --rooms, those rooms' facts. The stage calls facts_for_map() itself."""
from __future__ import annotations

import collections
import json
import os
import re
from bake.side_plan import side_hand
from bake.inputs import hand_layers
from bake.shared import hand_layer_files
from bake.room_rules.room_facts import death_kind
from bake.shared import words  # noqa: E402  (the hand's layers, BAKE.8)

from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402
ROOT = store_paths.ROOT

FOOT = 0.3                      # units a foot (planes_faces.FOOT: the user, "fifty feet" is 15)
LETTER = vocab.letters(4)
SIDE_NAME = {letter: name for name, letter in LETTER.items()}
DIAGONAL = ("northeast", "northwest", "southeast", "southwest")
# a blocked row's kind -> (way when the quote does not say: "up", "down" or None, the face's angle, the default height in units)
KINDS = {
    "cliff": (None, 84.0, 6.0), "cliffs": (None, 84.0, 6.0), "precipice": ("down", 84.0, 8.0), "escarpment": (None, 75.0, 5.0),
    "scarp": (None, 75.0, 5.0), "wall": (None, 84.0, 6.0), "rock_wall": ("up", 84.0, 8.0), "chasm": ("down", 84.0, 10.0),
    "drop": ("down", 75.0, 6.0), "edge": ("down", 75.0, 5.0), "ravine": ("down", 70.0, 6.0), "gorge": ("down", 80.0, 8.0),
    "ledge": (None, 70.0, 4.0), "outcrop": ("up", 70.0, 4.0), "rock": ("up", 70.0, 4.0), "rocks": ("up", 70.0, 4.0),
    "boulders": ("up", 65.0, 3.0), "mountain": ("up", 60.0, 14.0), "mountains": ("up", 60.0, 14.0), "ridge": ("up", 50.0, 5.0),
    "valley_walls": ("up", 70.0, 10.0), "steep": (None, 45.0, 4.0), "steep_slope": (None, 45.0, 4.0), "scree": (None, 40.0, 4.0),
}
# a wall counts only when its sentence speaks of natural rock (a town's or a garden's wall is the boundary layers' business)
NATURAL_WALL = words.NATURAL_WALL
BUILT_WALL = re.compile(r"\b(town|city|castle|fort\w*|garden|house|building|palisade|stockade|tower|brick|masonry|built|gate)\b", re.I)
SAYS_DOWN = re.compile(r"\b(drops?|dropping|dropped|falls? away|falling away|below|beneath|plunges?|plunging|depths?|overlooks?|abyss|"
                       r"down(?:wards?|hill)?|deep|descends?|bottom|edges?|brink|chasm|vertical drop)\b", re.I)
SAYS_UP = re.compile(r"\b(rises?|rising|towers?|towering|looms?|looming|above|up(?:wards?|hill)?|overhead|tall|high|soars?|soaring|"
                     r"majestic\w*|impassable|impenetrable|blocks?|bars?|walls? of rock|rock ?walls?|rocky walls?|walls?|mountains? rise\w*)\b", re.I)
STRONG_DOWN = re.compile(r"\b(drops?(?: off| away)?|falls? away|plunges?|brink|abyss|precipitous|edge of|"
                         r"(?:ends?|stops?|halts?|end) (?:abruptly )?at the top of|(?:you are|you stand|standing) (?:at|on) (?:the )?top of|"
                         r"on (?:the )?top of (?:this|the|some|a) (?:\w+ )?cliffs?|(?:sharply |steeply |suddenly )?falling (?:terrain|ground|land|away))\b", re.I)
SIDE_LIST_GAP = re.compile(r"(?:\s|,|\band\b|\bor\b|\bto\b|\bthe\b)*")
NUMBER = re.compile(r"\b([a-z]+(?:[- ][a-z]+)?|\d+)[- ](feet|foot|ft|yards?)\b", re.I)
NUM_WORDS = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
             "twelve": 12, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70,
             "eighty": 80, "ninety": 90, "hundred": 100, "a hundred": 100}
SMALL = re.compile(r"\b(small|low|little|short|knee|waist)\b", re.I)
BIG = re.compile(r"\b(high|tall|towering|towers|huge|great|giant|enormous|massive|impassable|impenetrable|sheer|majestic\w*|"
                 r"vertical|deep|very|immense|vast|lofty|steep)\b", re.I)
HUGE = re.compile(r"\b(mountains?|mountainside|range|chain|peaks?|summits?)\b", re.I)
H_SMALL, H_BIG, H_HUGE = 3.0, 10.0, 16.0           # units: about ten, thirty and fifty feet
# "the height of a very large horse": a body's or a thing's height, in units (about 0.3 a foot)
HEIGHT_OF = re.compile(r"\b(?:height|size|tall as|high as) (?:of )?(?:(a|an|two|three|four|five|ten) )?(?:(very|quite|rather) )?"
                       r"(?:(large|tall|big|great|small|grown) )?(man|men|person|people|horse|horses|tree|trees|house|houses|hobbit|"
                       r"hobbits|dwarf|dwarves|elf|elves|troll|trolls|giant|giants)\b", re.I)
THING_HEIGHT = {"man": 1.8, "person": 1.8, "horse": 2.4, "tree": 8.0, "house": 6.0, "hobbit": 1.1, "dwarf": 1.4, "elf": 2.0,
                "troll": 3.0, "giant": 5.0}
H_MAX = 30.0                                       # nothing from a size word over this (a number may say more, to 40)
WALL_KINDS = ("cliff", "cliffs", "wall", "rock_wall", "precipice", "escarpment", "scarp")
STEEP_RISE = 4.6                                   # a `++`/`--` side with no wall named: a storey's steep slope (GRADE_UNITS)
FACE_SHEER = words.SHEER
FACE_ROCK = re.compile(r"\b(rocks?|rocky|crags?|craggy|outcrops?|ledges?|boulders?|granite|stone)\b", re.I)
SOURCE_RANK = {"death": 4, "hand": 3, "reading": 2, "rises": 1, "terrain": 0}
# A sentence that gives the room's sides as one (FIX.568: 22650 On Top of the Huge Rock, "The sides of the rock are sheer except the western
# edge where descent seems possible", which its reading stored as one `rises` row on side `down`, so no side had a fact and the edge table
# laid the one open side as rock): whole_sides().
WHOLE_SIDES = re.compile(r"\b(?:(?:its|the) (?:steep |sheer )?sides\b|sides of (?:the|this|its) [a-z]+|on (?:all|every) sides?|every side|"
                         r"all (?:around|round)|surrounded)\b", re.I)
SENSE_THERE = ("here", "next")
SIDES_EXCEPT = re.compile(r"\b(?:except|save|but)\b", re.I)
COMPASS_WORD = re.compile(r"\b(north|south|east|west)(?:ern|ward|wards)?\b", re.I)
WHOLE_FACE = re.compile(r"\b(steep\w*|cliffs?|vertical|precipi\w+|falls? away|drops? away)\b", re.I)
DEATH_ANGLE = 84.0               # a step into a deathtrap: the land falls away sheer right past the room's edge (death_facts())


def sentences(text):
    return [s for s in re.split(r"(?<=[.!?])\s+", (text or "").replace("\n", " ")) if s.strip()]


def sentence_of(desc, quote):
    """The description's sentence holding the quote (the readings quote a few words), else the quote itself."""
    q = re.sub(r"\s+", " ", (quote or "").strip().strip('"')).lower()
    if q:
        for s in sentences(desc):
            if q[:40] in re.sub(r"\s+", " ", s).lower():
                return s.strip()
    return (quote or "").strip()


def word_number(w):
    w = w.lower().replace("-", " ").strip()
    if w.isdigit():
        return int(w)
    if w in NUM_WORDS:
        return NUM_WORDS[w]
    parts = w.split()
    if len(parts) == 2 and parts[0] in NUM_WORDS and parts[1] in NUM_WORDS:
        return NUM_WORDS[parts[0]] + NUM_WORDS[parts[1]]
    if len(parts) == 2 and parts[1] in NUM_WORDS:              # "almost thirty", "some fifty"
        return NUM_WORDS[parts[1]]
    return None


def height_of(sentence, default):
    """(units, why) of a wall or drop from its sentence."""
    m = HEIGHT_OF.search(sentence)
    if m:
        thing = m.group(4).lower()
        thing = {"men": "man", "people": "person", "horses": "horse", "trees": "tree", "houses": "house", "hobbits": "hobbit",
                 "dwarves": "dwarf", "elves": "elf", "trolls": "troll", "giants": "giant"}.get(thing, thing)
        n = word_number(m.group(1)) if m.group(1) and m.group(1).lower() not in ("a", "an") else 1
        v = THING_HEIGHT[thing] * (n or 1) * (1.2 if m.group(3) and m.group(3).lower() != "small" else 1.0) * (1.1 if m.group(2) else 1.0)
        return round(v, 1), "as high as: " + m.group(0)
    m = NUMBER.search(sentence)
    if m:
        n = word_number(m.group(1))
        if n:
            v = n * FOOT * (3 if m.group(2).lower().startswith("y") else 1)
            return min(round(v, 1), 40.0), "number: " + m.group(0)
    if SMALL.search(sentence) and not BIG.search(sentence):
        return H_SMALL, "small: " + SMALL.search(sentence).group(0)
    if HUGE.search(sentence) and BIG.search(sentence):
        return H_HUGE, "mountains: " + HUGE.search(sentence).group(0)
    if BIG.search(sentence):
        return max(H_BIG, default), "big: " + BIG.search(sentence).group(0)
    return min(default, H_MAX), "the kind's default"


def drop_said(text, side):
    for drop in STRONG_DOWN.finditer(text):
        before = list(COMPASS_WORD.finditer(text, 0, drop.start()))
        named = before[-1:]
        for word in reversed(before[:-1]):
            if not SIDE_LIST_GAP.fullmatch(text, word.end(), named[0].start()):
                break
            named.insert(0, word)
        if not side or not named or any(word.group(1).lower() in side for word in named):
            return True
    return False


def way_of(sentence, quote, kind_way, rise_row, side=None):
    """'up', 'down' or None: the quote's words, then the sentence's, then the kind's, then the reading's rises row of that side.
    A sentence that ends on every side but this one (words.excepts()) is not read."""
    if side and words.excepts(sentence or quote, side, ending=True):
        quote = sentence = ""
    if drop_said(sentence or quote or "", side):
        return "down"
    for text in (quote, sentence):
        down, up = bool(SAYS_DOWN.search(text or "")), bool(SAYS_UP.search(text or ""))
        if down != up:
            return "down" if down else "up"
    if kind_way:
        return kind_way
    if rise_row:
        return "up" if rise_row.startswith("+") else "down" if rise_row.startswith("-") else None
    return None


def sense_of(sides_reading, side):
    senses = {row.get("sense") for row in (sides_reading or {}).get("sides") or []
              if row.get("side") == side and row.get("where") in SENSE_THERE} & {"up", "down"}
    return senses.pop() if len(senses) == 1 else None


def way_at(sides_reading, side, sentence, quote, kind_way=None, rise_row=None):
    return sense_of(sides_reading, side) or way_of(sentence, quote, kind_way, rise_row, side)


def _undrawn(room):
    return death_kind.undrawn("DEATHTRAP" in (room.get("load") or ()), room.get("name"), room.get("desc"))


def side_kinds_of(room, mm=None):
    """{compass letter: bake/water/falls.py walk_kind()} of a room's exits: "walk", "climb" or "death" (into an undrawn deathtrap of
    `mm`, death_kind.undrawn(): never a walk, the fall's lip owns that side, a canyon body's, bake/planes/canyon_planes.py)."""
    from bake.shared.exit_rule import walk_kind
    out = {}
    exs, xf = room.get("exs") or {}, room.get("xf") or {}
    if isinstance(exs, str):
        exs, xf = eval(exs), eval(xf or "{}")                      # pandora_match keeps them as Python reprs
    deathtrap = (lambda t: _undrawn(mm.get(int(t)) or {})) if mm is not None else (lambda t: False)
    for letter, targets in exs.items():
        kind = walk_kind(xf.get(letter, ()) or (), targets, deathtrap) if letter in "nesw" else None
        if kind:
            out[letter] = kind
    return out


def walked_sides(room, mm=None):
    """The compass letters a walked exit leaves by (no CLIMB, no NO_EXIT, no death step, somewhere definite)."""
    return {letter for letter, kind in side_kinds_of(room, mm).items() if kind == "walk"}


def death_sides(room, mm):
    """The compass letters a step into an undrawn deathtrap leaves by: no word's face nor order there, the side is the death step's drop
    (death_facts())."""
    return {letter for letter, kind in side_kinds_of(room, mm).items() if kind == "death"}


def death_facts(room, mm):
    """{letter: fact} of a room's steps into an undrawn deathtrap (FIX.493, the user, 2026-11-13, at Upon the Peak of Zirakzigil 38005: "The
    death trap is just an EXIT, no need to draw stuff as a whole room behind it. If there is a DROP in height right after room edge in
    that direction - this is enough!"): the land beyond the side falls away sheer, as deep as the deathtrap's words' class
    (bake/water/falls.py drop_kind(): a crevice, a cliff, else a drop; the lexicon's fall_depths). The strongest fact of its side (source
    "death": the exit says it, no word overrides it). Such a deathtrap is no body and draws nothing (tools/land_trench.py)."""
    from bake.shared import lexicon
    out = {}
    exs = room.get("exs") or {}
    if isinstance(exs, str):
        exs = eval(exs)                                             # pandora_match keeps them as Python reprs
    for letter in sorted(death_sides(room, mm)):
        traps = [mm[int(t)] for t in exs.get(letter, ()) if int(t) in mm and _undrawn(mm[int(t)])]
        if not traps:
            continue
        text = " ".join("%s. %s" % (t.get("name") or "", t.get("desc") or "") for t in traps)
        kind = lexicon.drop_kind(text)
        out[letter] = {"way": "down", "height": float(lexicon.FALL_DEPTH[kind]), "angle": DEATH_ANGLE, "kind": "drop", "source": "death",
                       "basis": "exit", "quote": str(traps[0].get("name") or "")[:120], "sentence": (sentences(text) or [""])[0].strip()[:200],
                       "height_why": "a step into a deathtrap, its words a %s" % kind}
    return out


WALKED_MOST = 4.6                                  # units: a walked side's stated drop is an order of at most a storey
BELOW_THERE = re.compile(r"\b(below|beneath|down|under|bottom|stream|river|valley|water|drops?|falls? away)\b", re.I)


def whole_sides(sentence):
    """The letters of the sides a sentence gives as one face, or None: it speaks of the room's sides as a whole (WHOLE_SIDES: "the sides",
    "on all sides", "all around") and names the face (sheer, steep, cliffs, vertical, falls away) BEFORE any "except", "save" or "but", with no
    compass side in that part (a sentence that names its side is a side's, not the whole's); the compass sides named after the exception are
    left out ("except the western edge": not w). Room 105326's "smooth in its descent on all sides, except to the south, which gives way to a
    sheer cliff" names its face after the exception: None (the one side is the reading's own row)."""
    cut = SIDES_EXCEPT.search(sentence)
    head = sentence[:cut.start()] if cut else sentence
    if not WHOLE_SIDES.search(head) or not (FACE_SHEER.search(head) or WHOLE_FACE.search(head)) or COMPASS_WORD.search(head):
        return None
    left = {LETTER[m.group(1).lower()] for m in COMPASS_WORD.finditer(sentence[cut.end():])} if cut else set()
    return [letter for letter in ("n", "e", "s", "w") if letter not in left]


def walked_order(fact, counts, what):
    """A fact on a side a walked exit crosses: the walk wins over any face (K7), but a stated drop toward the room below it (the
    small cliff above the stream the trail goes down to) is an order between the two rooms, at most WALKED_MOST. A wall going up
    on a walked side is the land behind the way (the peak a trail bends round), not the room across: skipped."""
    if fact["way"] == "down" and BELOW_THERE.search(fact["sentence"]):
        fact.update(walked=True, height=min(fact["height"], WALKED_MOST))
        counts["%s on a walked side: an order down" % what] += 1
        return True
    counts["%s on a walked side (skipped)" % what] += 1
    return False


SET_IN_ANGLE = 84.0                                # a set-in room's sides are faces (the hillside cut back round it)


def set_in_facts(path):
    """The hand's `set_in` statements (heights_hand.json, SPEC section 5; tools/world_bake.py story_set_in() makes their orders): on each
    named side of each named room the land goes up by `by_at_least` as a face, a hand fact. [(room, letter, fact)]; a statement missing
    its rooms, sides, height or provenance gives none (the bake lists it refused). `path`: the bake's --statements (bake.inputs.hand_layers)."""
    out = []
    for raw in hand_layers.statements(path):
        if not isinstance(raw, dict) or raw.get("kind") != "set_in":
            continue
        by = raw.get("by_at_least")
        if not (isinstance(by, (int, float)) and by > 0 and hand_layers.provenance_ok(raw)):
            continue
        reason = str(raw["reason"])
        for room in raw.get("rooms") or []:
            for side in raw.get("sides") or []:
                if side not in LETTER:
                    continue
                out.append((str(room), LETTER[side], {"way": "up", "height": float(by), "angle": SET_IN_ANGLE, "kind": "cliff", "source": "hand",
                                                      "basis": "set_in " + str(raw.get("id", "")), "quote": reason[:120], "sentence": reason[:200],
                                                      "height_why": "hand set_in by_at_least"}))
    return out


LEDGE_HELD_MOST = 64.0                             # units: the most a ledge's open side holds its fall out from the side (four cells)


def ledge_facts(path):
    """The hand's `ledge` statements (heights_hand.json; FEAT.91 package 9, a trail cut on a ledge along a mountain side): on each room's
    `faces` sides the land goes up by `face_by_at_least` as a face, on its `opens` sides it falls away by `drop_by_at_least`, held for
    `reach` units out from the side (several cells: tools/word_cliffs.py holds a fact's `held` instead of its own depth), both hand
    cliffs. [(room, letter, fact)]; a statement missing its heights, its reach or its provenance gives none. `path`: as set_in_facts()."""
    out = []
    for raw in hand_layers.statements(path):
        if not isinstance(raw, dict) or raw.get("kind") != "ledge":
            continue
        up, down, reach = raw.get("face_by_at_least"), raw.get("drop_by_at_least"), raw.get("reach")
        if not (all(isinstance(v, (int, float)) and v > 0 for v in (up, down, reach)) and hand_layers.provenance_ok(raw)):
            continue
        reason = str(raw["reason"])
        base = {"angle": 84.0, "kind": "cliff", "source": "hand", "basis": "ledge " + str(raw.get("id", "")), "quote": reason[:120],
                "sentence": reason[:200]}
        for field, way, by in (("faces", "up", up), ("opens", "down", down)):
            for room, sides in sorted((raw.get(field) or {}).items()):
                for side in sides or []:
                    if side not in LETTER:
                        continue
                    fact = dict(base, way=way, height=float(by), height_why="hand ledge %s" % field)
                    if way == "down":
                        fact["held"] = min(float(reach), LEDGE_HELD_MOST)
                    out.append((str(room), LETTER[side], fact))
    return out


def facts_for_map(map_path, readings_dir=None, hand_path=None, statements=None):
    """{room id (str): {letter: fact}} and the counts. `statements`: the hand's height statements (the bake's --statements; None: the
    shipped layer). A fact: {"way": "up"|"down", "height", "angle", "kind", "source", "basis",
    "quote", "sentence", "height_why"}; one per side, the strongest source winning, then the higher height."""
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    from bake.inputs import reading_store
    from bake.inputs import side_readings
    readings_dir = readings_dir or os.path.join(ROOT, "data", "world", "readings")
    hand_path = hand_path or os.path.join(ROOT, "data", "overlays", "readings.json")
    mm = pandora_survey.load_mmapper(map_path)
    readings = reading_store.load_readings(mm, readings_dir)
    sides_readings = side_readings.load_sides(mm, os.path.join(readings_dir, "sides"), map_path)
    keys = room_keys.overlay_keys(mm)
    by_key = {k: i for i, k in keys.items()}
    hand = json.load(open(hand_path)).get("rooms", {}) if os.path.exists(hand_path) else {}
    from bake.inputs import sky as room_sky
    skies = room_sky.Skies(keys, {i: r.get("terrain", "") for i, r in mm.items()}, room_sky.recorded())   # room.sky's record (found.json)
    counts = collections.Counter()
    facts = collections.defaultdict(dict)

    def offer(i, letter, fact):
        old = facts[str(i)].get(letter)
        if old is None or (SOURCE_RANK[fact["source"]], fact["height"]) > (SOURCE_RANK[old["source"]], old["height"]):
            facts[str(i)][letter] = fact

    walked = {i: walked_sides(r, mm) for i, r in mm.items()}
    deaths = {i: death_sides(r, mm) for i, r in mm.items()}
    for i, r in mm.items():
        for letter, fact in death_facts(r, mm).items():
            offer(i, letter, fact)
            counts["death step: a drop"] += 1
    for key, entry in hand.items():
        i = by_key.get(key)
        if i is None:
            continue
        for side, sk in (entry.get("side_kinds") or {}).items():
            if side not in LETTER or not isinstance(sk, dict) or sk.get("kind") != "cliff":
                continue
            letter = LETTER[side]
            ev = str(sk.get("evidence", ""))
            quote = (re.findall(r'"([^"]+)"', ev) or [ev])[-1]
            sentence = sentence_of(mm[i].get("desc", ""), quote)
            way = way_at(sides_readings.get(i), side, sentence, quote) or "up"
            h, why = height_of(sentence, 6.0)
            fact = {"way": way, "height": h, "angle": 84.0, "kind": "cliff", "source": "hand", "basis": "curated",
                    "quote": quote, "sentence": sentence[:200], "height_why": why}
            if letter in deaths[i]:
                counts["hand cliff on a death step (the drop owns it)"] += 1
                continue
            if letter in walked[i] and not walked_order(fact, counts, "hand cliff"):
                continue
            offer(i, letter, fact)
            counts["hand cliff"] += 1
    statements = statements or hand_layer_files.path_of("heights")
    for room, letter, fact in set_in_facts(statements):
        i = next((k for k in (room, int(room) if room.isdigit() else None) if k is not None and k in mm), None)
        if i is None:
            continue
        if letter in walked[i]:
            counts["hand set_in on a walked side (skipped)"] += 1
            continue
        offer(i, letter, fact)
        counts["hand set_in"] += 1
    # FIX.798 call C: a hand face line (sides_hand.json beside `hand_path`, bake/side_plan/side_hand.py face_lines()) is a hand cliff of its way and
    # height: the planes' strips and tools/word_cliffs.py make the land beyond real, a room across or none (no room across: the only place)
    lines, refused = side_hand.face_lines(os.path.dirname(hand_path))
    counts["hand face line refused (no way or height)"] += len(refused)
    for room, side, way, by, name in lines:
        i = next((k for k in (room, int(room) if room.isdigit() else None) if k is not None and k in mm), None)
        if i is None or side not in LETTER:
            counts["hand face line: no such room"] += 1
            continue
        letter = LETTER[side]
        if letter in walked[i] or letter in deaths[i]:
            counts["hand face line on a walked or death side (skipped)"] += 1
            continue
        offer(i, letter, {"way": way, "height": by, "angle": SET_IN_ANGLE, "kind": "cliff", "source": "hand", "basis": "sides_hand " + name,
                          "quote": name, "sentence": name, "height_why": "hand face line by_at_least"})
        counts["hand face line"] += 1
    for room, letter, fact in ledge_facts(statements):
        i = next((k for k in (room, int(room) if room.isdigit() else None) if k is not None and k in mm), None)
        if i is None:
            counts["hand ledge: no such room"] += 1
            continue
        if letter in walked[i] or letter in deaths[i]:
            counts["hand ledge on a walked side or a death step (skipped)"] += 1
            continue
        offer(i, letter, fact)
        counts["hand ledge %s" % fact["way"]] += 1
    for i, r in readings.items():
        desc = mm[i].get("desc", "") if i in mm else ""
        rises = {row[0]: row[1] for row in (r.get("rises") or []) if isinstance(row, list) and len(row) >= 3 and row[0] in LETTER}
        for row in r.get("features") or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[0] == "blocked"):
                continue
            side, kind, basis = row[1], str(row[2]), row[3]
            if kind not in KINDS:
                continue
            if side in DIAGONAL:
                counts["blocked %s on a diagonal (not used)" % kind] += 1
                continue
            if side not in LETTER or basis != "stated":
                continue
            letter = LETTER[side]
            quote = ([e for e in row[4:] if isinstance(e, str)] or [""])[0]
            sentence = sentence_of(desc, quote)
            if kind == "wall" and (not NATURAL_WALL.search(sentence) or BUILT_WALL.search(sentence) or words.built_wall(sentence)):
                counts["blocked wall, not natural rock (not used)"] += 1
                continue
            kind_way, angle, default = KINDS[kind]
            way = way_at(sides_readings.get(i), side, sentence, quote, kind_way, rises.get(side))
            if way is None:
                counts["blocked %s with no way said (not used)" % kind] += 1
                continue
            h, why = height_of(sentence, default)
            fact = {"way": way, "height": h, "angle": angle, "kind": kind, "source": "reading", "basis": basis,
                    "quote": quote, "sentence": sentence[:200], "height_why": why}
            if letter in deaths.get(i, ()):
                counts["blocked %s on a death step (the drop owns it)" % kind] += 1
                continue
            if letter in walked.get(i, ()) and not walked_order(fact, counts, "blocked " + kind):
                continue
            offer(i, letter, fact)
            counts["reading %s %s" % (kind, way)] += 1
        for side, grade in rises.items():
            row = next(x for x in r["rises"] if isinstance(x, list) and x and x[0] == side)
            if grade not in ("++", "--") or row[2] != "stated" or LETTER[side] in walked.get(i, ()):
                continue
            if LETTER[side] in facts.get(str(i), {}):
                continue
            quote = ([e for e in row[3:] if isinstance(e, str)] or [""])[0]
            sentence = sentence_of(desc, quote)
            # the sentence may name the face ("a steep cliff rises high to the north"): its angle and size, else a steep slope
            sheer = FACE_SHEER.search(sentence)
            angle, kind = (84.0, "cliff") if sheer else (60.0, "rock") if FACE_ROCK.search(sentence) else (45.0, "steep")
            h, why = height_of(sentence, 6.0 if sheer else STEEP_RISE) if (sheer or kind == "rock") else (STEEP_RISE, "rises " + grade)
            if kind == "steep" and NUMBER.search(sentence):
                h, why = height_of(sentence, STEEP_RISE)
            way = way_at(sides_readings.get(i), side, "", "", None, grade)
            if why == "rises " + grade and (way == "up") != (grade == "++"):
                why = "a steep side the sides reading turns " + way
            offer(i, LETTER[side], {"way": way, "height": h, "angle": angle, "kind": kind,
                                    "source": "rises", "basis": "stated", "quote": quote, "sentence": sentence[:200],
                                    "height_why": why})
            counts["rises %s" % grade] += 1
        # A rise the reading put on no compass side (up or down) whose sentence gives the room's sides as one face (whole_sides()): every
        # closed side of it that has no fact yet, less those the sentence excepts.
        for row in r.get("rises") or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[0] in ("up", "down") and row[1] in ("++", "--") and row[2] == "stated"):
                continue
            if room_sky.covered(skies.of(i)):
                continue                    # a room under rock or a roof: its sides are its walls, not the land's faces (112629 A Smoothly-walled Chute)
            quote = ([e for e in row[3:] if isinstance(e, str)] or [""])[0]
            sentence = sentence_of(desc, quote)
            letters = whole_sides(sentence)
            if not letters:
                continue
            sheer = FACE_SHEER.search(sentence)
            angle, kind = (84.0, "cliff") if sheer else (60.0, "rock") if FACE_ROCK.search(sentence) else (45.0, "steep")
            h, why = height_of(sentence, 6.0 if sheer else STEEP_RISE)
            for letter in letters:
                if letter in walked.get(i, ()) or letter in deaths.get(i, ()) or letter in facts.get(str(i), {}):
                    continue
                offer(i, letter, {"way": way_at(sides_readings.get(i), SIDE_NAME[letter], "", "", None, row[1]), "height": h, "angle": angle, "kind": kind, "source": "rises",
                                  "basis": "stated", "quote": quote, "sentence": sentence[:200], "height_why": why, "whole": True})
                counts["rises on the whole room's sides %s" % row[1]] += 1
    for room, sides in side_hand.slopes(side_hand.hand_sides(os.path.dirname(hand_path))).items():
        for letter in sides:
            fact = facts.get(room, {}).get(letter)
            if fact and fact["source"] in ("reading", "rises") and fact["kind"] in WALL_KINDS:
                del facts[room][letter]
                counts["a hand slope over the words' %s" % fact["kind"]] += 1
    n_sides = sum(len(v) for v in facts.values())
    counts["sides with a fact"] = n_sides
    counts["rooms with a fact"] = len(facts)
    return dict(facts), counts


# --- the rock barrier masses (FEAT.91 package 10, ADVICE-GEOMETRY.md 2.5 / G5; the user, 2026-10-23: "Rocks between rooms bigger and
# bulky, reaching into the exterior behind where there is space") ------------------------------------------------------------------
# A closed side of a room of the hills or the mountains with NO room across, whose kind in package 17's table (the bake's own side_kinds.json)
# is rock, gets a fact of its own, below every word (source "terrain"): the land beyond goes up as a rock mass. The side strips
# (bake/planes/planes_region.py side_strips_step()) build it on the free land only, wandering, with knolls and crags and a broken back, 8 to
# 24 units in; a side another room shares never gets one here (its fin is the border relief's, bake/surface/surface_borders.py).
SIDES_TABLE_NAME = "side_kinds.json"   # in the bake's folder (tools/side_kinds.py stage(), BAKE.12)
# the table's kind -> (least height, spread, the face's angle, the fact's kind): mountains 6-10, a cliff 5-9 sheer, rock 4-7, a boulder
# slope (15161 south, MAPEDIT.9) a slope of rock and stones 3.5-5 at 50 degrees; a hill room's mass TERRAIN_HILLS of that
TERRAIN_MASS = {"mountain": (6.0, 4.0, 70.0, "mountains"), "cliff": (5.0, 4.0, 82.0, "cliff"), "rock": (4.0, 3.0, 65.0, "rock"),
                "rock_slope": (3.5, 1.5, 50.0, "rock_slope")}
TERRAIN_HILLS = 0.8
TERRAIN_ROOMS = ("HILLS", "MOUNTAINS")
# the cells (out, along) the mass reaches into or eases out beside: the room's own neighbours along the side, the cell beyond and its
# two along it, the one further out
NEAR_BEYOND = ((0, -1), (0, 1), (1, -1), (1, 0), (1, 1), (2, 0))
# rooms the side strips' clearance cone does not see (no stand area of their own: a house, a cave, a town) and rooms of a way up or
# down (the stage holds the land between such a pair under the upper floor, planes_faces.UPDOWN_REACH): no mass beside them
NO_MASS_BESIDE = vocab.terrain("walled")
# ... and a room whose name says it is a cave's mouth or a way under the rock (119109 Mouth of a Cavernous Passage beside the Cavernous
# Maw): its mouth is the cave's, never under a mass
CAVE_MOUTH = re.compile(r"\b(caves?|cavern\w*|grottos?|mouth|maw|tunnels?|mines?|mineshafts?|passages?)\b", re.I)


def terrain_facts(map_path, have, table_path, mm=None, by_key=None):
    """{room id (str): {letter: fact}} of the rock barrier masses for the sides `have` (the stage's SIDE_FACTS) has no fact on, and
    the counts. Read from the side table (`table_path`: the bake folder's side_kinds.json); a side with a room across (any room in the cell beyond, same level) or a way through it
    gets none. `mm` and `by_key` (overlay key -> room) the map's where given (a test's made-up map)."""
    import zlib
    from bake.inputs import readings_sides as rs
    from bake.inputs import room_reading as rr
    from bake.inputs import drawn_rooms as rd
    counts = collections.Counter()
    if not os.path.exists(table_path):
        counts["no side table"] += 1
        return {}, counts
    mm = mm if mm is not None else rd.load_drawn(map_path)    # the side table's own reading of the map (tools/side_kinds.py build())
    if by_key is None:
        _, by_key = rr.by_key(mm)
    at = collections.defaultdict(list)
    cells = set()                        # the cells of rooms the land holds no stand area for (a house's, a cave's), at any level
    for i, r in mm.items():
        at[tuple(r["at"])].append(i)
        if r.get("terrain") in NO_MASS_BESIDE or vertical(r) or CAVE_MOUTH.search(r.get("name") or ""):
            cells.add(tuple(r["at"][:2]))
    ways = rs.closed_ways(mm)
    table = json.load(open(table_path)).get("rooms", {})
    out = collections.defaultdict(dict)
    for key, sides in sorted(table.items()):
        i = by_key.get(key)
        if i is None or mm[i].get("terrain") not in TERRAIN_ROOMS or vertical(mm[i]) or CAVE_MOUTH.search(mm[i].get("name") or ""):
            continue
        x, y, z = mm[i]["at"]
        for side, entry in sorted(sides.items()):
            kind = entry.get("kind")
            letter = LETTER.get(side)
            if kind not in TERRAIN_MASS or letter is None:
                continue
            if (i, letter) in ways:
                counts["terrain mass: a way through the side (skipped)"] += 1
                continue
            dx, dy = rs.STEP[letter]
            if at.get((x + dx, y + dy, z)):
                counts["terrain mass: a room across (the fin's)"] += 1
                continue
            # the mass reaches into NEAR_BEYOND: those cells hold no NO_MASS_BESIDE room nor one of a way up or down (2026-10-25 trials:
            # masses ran under Gware's Retreat 17531, into the mineshaft 111816, and moved the stand by 7829's stair)
            if any((x + dx * k + dy * a, y + dy * k + dx * a) in cells for k, a in NEAR_BEYOND):
                counts["terrain mass: a room near the land beyond (skipped)"] += 1
                continue
            if letter in have.get(str(i), {}):
                counts["terrain mass: a fact of words there"] += 1
                continue
            least, spread, angle, fkind = TERRAIN_MASS[kind]
            u = (zlib.crc32(("%s:%s:mass" % (key, letter)).encode()) % 1000) / 999.0
            h = (least + spread * u) * (TERRAIN_HILLS if mm[i]["terrain"] == "HILLS" and kind != "rock_slope" else 1.0)
            out[str(i)][letter] = {"way": "up", "height": round(h, 1), "angle": angle, "kind": fkind, "source": "terrain",
                                   "basis": "side table " + kind, "quote": "", "sentence": "",
                                   "height_why": "terrain %s %s" % (mm[i]["terrain"].lower(), kind)}
            counts["terrain mass %s %s" % (mm[i]["terrain"].lower(), kind)] += 1
    counts["terrain mass sides"] = sum(len(v) for v in out.values())
    return dict(out), counts


def vertical(room):
    """Whether a room has a way up or down (its stair, an up/down pair the stage holds the land for)."""
    exs = room.get("exs") or {}
    return bool(exs.get("u") or exs.get("d"))


def merge_terrain(side_facts, facts):
    """The rock barrier masses into the stage's SIDE_FACTS, never over a side it has (they are the weakest source)."""
    for rid, by in facts.items():
        have = side_facts.setdefault(rid, {})
        for letter, f in by.items():
            have.setdefault(letter, f)
