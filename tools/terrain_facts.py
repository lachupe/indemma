#!/usr/bin/env python3
"""The bake's knowledge layer: facts about the heights of rooms (docs/current/map-knowledge.md, "Terrain facts").
Not the TerrainFacts class of src/shared/map/height/terrain_facts.gd.

An AREA is a parameter: one entry of data/world/pandora_areas.json, matched by tools/pandora_match.py into
data/world/pandora_match.json (the mask only: Pandora seeds positions, it gives no fact; the user, 2026-11-01).
The tool turns what its sources know into
facts about MMapper's rooms and writes data/world/terrain_facts.json (generated, never edited by hand); the user's
file data/world/terrain_facts_hand.json is only read, never written.

  tools/terrain_facts.py --area=noc            one area; the other areas already in the output are kept
  tools/terrain_facts.py --all                 every area of pandora_areas.json that pandora_match.json holds
  tools/terrain_facts.py --area=noc --report   also print the counts, the sign conflicts and the validation
  tools/terrain_facts.py --selftest            a made-up map and match; needs no file
  tools/terrain_facts.py --readings-everywhere [--out=data/world/reading_facts.json]
                                               the readings' facts of every room of the map, area "*", for the
                                               bake's first map-wide solve (world_bake.py --readings; TODO Y.1
                                               option A); terrain_facts.json is not touched. Context facts and the
                                               long-range tier stay held, as in an area
  options: --map=adra.xml --match=... --areas=... --out=... --hand=... --bake=data/world/bake.json --dry
           --elevation=run|off|FILE   MapElevation's word records: run tools/terrain_facts.gd headless (default),
                                      skip them, or read a dump already made

Sources (sigma in units; the owner of each vertical fact is in docs/current/map-knowledge.md, "Terrain facts"):
  room_desc  (sigma 1.5) the bake's slope_cues() (tools/world_bake.py, imported) as `rise`; the word lists for `peak`, `valley` and `river`
             (plan 3.1); MapElevation's word records (tools/terrain_facts.gd) as `rise` and `storey`.
  reading    (TODO Y.1, docs/readings-proposals/heights.md; only in an area whose entry says "readings": "soft",
             none today) the room readings' `rises`, `elevation` and `height.drop_below` as `rise`, `peak`,
             `valley` and `storey`, sigma by the reader's basis: stated 0.8, implied 1.2, context 1.5. A context
             fact is written "held": true and the bake skips it (decision D, "soft"); lore and guess are not used.
Exit code 1 when a fact fails validation (no source or evidence, a key not in the map, an unknown kind, a room
outside the area), when an area that is not a draft is refused or missing, or when a test fails.
"""
import argparse
import collections
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]  # the project (the package bake), then tools/
from bake import pandora_match as pm  # noqa: E402  (the key rule, the map reader, the file hashes)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake import paths as store_paths  # noqa: E402  (the default map, S1)
from bake import vocab  # noqa: E402
from bake import landform_facts as lf  # noqa: E402  (relief rows and landform verdicts: the audit's C1 and F2)

ROOT = pm.ROOT
SCHEMA = 1
KINDS = ('rise', 'peak', 'valley', 'river', 'storey')
SOURCES = ('room_desc', 'reading')
HAND_SOURCE = 'hand'
FIELDS = ('id', 'kind', 'a', 'b', 'value', 'sigma', 'source', 'evidence', 'rev', 'area')
SIGMA = {'room_desc': 1.5}
CUE_VALUE = 2.0          # the bake's own target for one word cue (room_heights(): 2.0 * word)
PEAK_VALUE = 0.5         # plan 4.1: a peak is at least 0.5 above every non-tree neighbour
OPPOSITE = vocab.opposite(as_letters=True)
FULL = vocab.letters(4)
FULL_WORD = {letter: word for word, letter in FULL.items()}
ENCLOSED = set(vocab.terrain('enclosed'))
WATER = set(vocab.terrain('water_and_under')) | {'SHALLOWWATER'}
HIGH = {'MOUNTAINS', 'HILLS'}
# Section 3.1's word lists. A name that says one is enough; a description needs a gate, below.
WORDS = {
    'peak': re.compile(r'\b(?:peaks?|summit|top of|crest)\b', re.I),
    'valley': re.compile(r'\b(?:valley|ravine|gorge|gully|canyon)\b', re.I),
    'river': re.compile(r'\b(?:river|stream|waterfall|ford)\b', re.I),
}
EXIT_LETTER = vocab.names()


def world_bake():
    """tools/world_bake.py as a module: slope_cues() and SEEN are used, not copied."""
    import importlib
    return importlib.import_module('world_bake')


# --- Facts -----------------------------------------------------------------------------------------------

def fact(fid, kind, a, b, value, source, evidence, rev, area, sigma=None):
    return {'id': fid, 'kind': kind, 'a': a, 'b': b, 'value': round(value, 3),
            'sigma': SIGMA[source] if sigma is None else sigma,
            'source': source, 'evidence': evidence, 'rev': rev, 'area': area}


def exits_of(room):
    """(letter, target) of every exit that leads somewhere definite: no RANDOM, no NO_EXIT, one target."""
    for letter, targets in room['exs'].items():
        flags = room['xf'].get(letter, ())
        if letter not in OPPOSITE or 'RANDOM' in flags or 'NO_EXIT' in flags or len(targets) != 1:
            continue
        if targets[0] != -1:
            yield letter, targets[0]


def sentences_of(room):
    return re.split(r'(?<=[.!?])\s+', room['desc'].replace('\n', ' '))


def word_facts(area, mm, keys, rev, seen):
    """peak, valley and river from names and descriptions."""
    facts = {}
    mask = set(area['mask'])
    for i, room in sorted(mm.items()):
        key = keys[i]
        if key not in mask:
            continue
        why = collections.defaultdict(list)
        terrain = room['terrain']
        for kind, regex in WORDS.items():
            hit = regex.search(room['name'])
            if hit:
                why[kind].append('name "%s"' % room['name'])
                continue
            if terrain in ENCLOSED - WATER and kind != 'valley':
                continue
            gate = {'peak': terrain in HIGH, 'valley': terrain not in ENCLOSED, 'river': terrain in WATER}[kind]
            if not gate:
                continue
            for sentence in sentences_of(room):
                if regex.search(sentence) and not seen.search(sentence):
                    why[kind].append('description "%s"' % sentence.strip()[:120])
                    break
        for kind, texts in why.items():
            fid = 'rd:%s:%s' % (kind, key)
            facts[fid] = fact(fid, kind, key, None, PEAK_VALUE if kind == 'peak' else 0.0, 'room_desc',
                              '; '.join(texts), rev, area['name'])
    return list(facts.values())


def cue_facts(area, mm, keys, bake, rev):
    """slope_cues() of the bake: a sentence naming one direction and saying the ground rises or falls that way."""
    facts = {}
    mask = set(area['mask'])
    for i, room in sorted(mm.items()):
        if keys[i] not in mask:
            continue
        for word, rise in bake.slope_cues(room):
            letter = FULL[word]
            for letter_exit, target in exits_of(room):
                if letter_exit != letter or target not in mm:
                    continue
                a, b, value = keys[i], keys[target], CUE_VALUE * rise
                if a > b:
                    a, b, value = b, a, -value
                fid = 'rd:cue:%s>%s' % (a, b)
                text = 'slope_cues of %s: %s %s' % (keys[i], 'rises' if rise > 0 else 'falls', word)
                if fid in facts and facts[fid]['value'] != value:
                    facts[fid]['evidence'] += '; ' + text + ' (the other way: both kept as one fact, see report)'
                    continue
                if fid not in facts:
                    facts[fid] = fact(fid, 'rise', a, b, value, 'room_desc', text, rev, area['name'])
    return list(facts.values())


def elevation_facts(records, area, mm, keys, rev):
    """MapElevation's word records (tools/terrain_facts.gd): an up/down pair of rooms beside each other whose
    words give a step. terrain, cave and water pairs are land (`rise`, from the lower to the upper room); a ramp,
    a shaft or a tree is a storey the land does not own (`storey`)."""
    facts = {}
    mask = set(area['mask'])
    for rec in records:
        low, up = int(rec['lower']), int(rec['upper'])
        if low not in mm or up not in mm or (keys[low] not in mask and keys[up] not in mask):
            continue
        kind = 'rise' if rec['group_kind'] in ('terrain', 'cave', 'water') else 'storey'
        a, b = keys[low], keys[up]
        fid = 'me:%s>%s' % (a, b)
        text = 'MapElevation %s (%s) "%s" in %s' % (rec['word'], rec['group_kind'], rec['found'], rec['where'])
        facts[fid] = fact(fid, kind, a, b, float(rec['step']), 'room_desc', text, rev, area['name'])
    return list(facts.values())


# --- The room readings as soft facts (TODO Y.1, docs/readings-proposals/heights.md) ----------------------------
#
# The user's decision D (2026-10-03): "I want to use the height data based on descriptions, as a well used hint. If
# there is big mismatch, may be manual labor is needed or additional analysis." So the readings
# (data/world/readings, tools/room_reading.py) are a source of FACTS only, weighed by how the reader knew: a quote
# (`stated`, `implied`) is applied, a `context` row (a neighbour's name, an exit, a flag, the terrain) is written
# with "held": true and the bake skips it, `lore` and `guess` are not used.
# The bake ranks the source under the hand and the map's exits (world_bake.py SOURCE_RANK). An area takes the source only when its entry in pandora_areas.json
# says "readings": "soft"; no area does today.

READING_SIGMA = {'stated': 0.8, 'compared': 0.8, 'implied': 1.2, 'context': 1.5}
READING_HELD = {'context'}                       # decision D, "soft": written, held, not applied
READING_MODES = ('soft', 'soft+long')           # an area entry's "readings" values that switch the source on
# The user's correction (2026-10-03): "a relation the text states is NOT an exact value but a STRONG FACT". The ORDER
# (A above B) is near-hard and the solve must keep it; only the AMOUNT is soft. So beside each `rise` (the amount, a
# soft target) the source writes an `order` fact: b stands at least `value` (a small margin) over a. Its `order` is
# "hard" for a quote (stated, implied) and "soft" for context (held, as every context fact). Relations to farther
# named places (elevation `near:<name>`, `view` rows with a way, quotes like "below the ridge", "overlooks the
# valley") are `order` facts of the tier "long", measured apart; they are applied only in an area whose entry says
# "readings": "soft+long", held otherwise.
ORDER_KIND = 'order'
ORDER_MARGIN = {0.75: 0.25, 1.5: 0.5, 4.6: 1.0}  # by the grade's size: +~ / -~ 0.25, + / - 0.5, ++ / -- 1.0
LONG_MARGIN = 0.5
LONG_RADIUS = 12                                 # cells: how far a named place is looked for
GENERIC_RADIUS = 8                               # cells, for a place named by a common noun ("the valley")
# Landmark nouns only: a region's or a way's word (mountains, forest, trail, road, river) names half the rooms of an
# area ("Trail through the Mountains") and would resolve to any of them.
PLACE_NOUNS = ('valley', 'ridge', 'peak', 'summit', 'bridge', 'pass', 'cliff', 'cliffs', 'plateau', 'ravine', 'gorge',
               'lake', 'hill', 'ford', 'village', 'tower', 'gate', 'waterfall', 'canyon', 'gully', 'dell', 'glade',
               'meadow', 'spur', 'crest', 'ledge', 'falls', 'pool', 'pond', 'vale', 'hilltop', 'mountaintop')
SECTOR = {'north': (0, 1), 'northeast': (1, 1), 'east': (1, 0), 'southeast': (1, -1), 'south': (0, -1),
          'southwest': (-1, -1), 'west': (-1, 0), 'northwest': (-1, 1)}
BELOW_PLACE = re.compile(r"\b(?:below|beneath|under|at the (?:foot|bottom|base) of)\s+(?:the\s+|a\s+|an\s+)?"
                         r"([a-z][a-z' -]{2,40})", re.I)
ABOVE_PLACE = re.compile(r"\b(?:above|overlook(?:s|ing)?|atop|on top of|towers? over|looks? down (?:on|upon|into|at|over))"
                         r"\s+(?:the\s+|a\s+|an\s+)?([a-z][a-z' -]{2,40})", re.I)
PHRASE_END = re.compile(r"\s+(?:to|and|which|that|where|is|as|with|from|in|on|of|at|you|for)\b.*$", re.I)
GRADE_UNITS = {'++': 4.6, '+': 1.5, '+~': 0.75, '=': 0.0, '-~': -0.75, '-': -1.5, '--': -4.6}
STOREY_UNIT = 4.6                                # one storey, as a `++` way up
DROP_STOREYS = {'small': 1, 'high': 2, 'very_high': 3}
STOREY_STANCES = ('aloft_tree', 'aloft_built', 'upper_storey', 'rooftop', 'cellar')
ELEVATION_KIND = {'peak': 'peak', 'high': 'peak', 'low': 'valley', 'sunken': 'valley', 'pit': 'valley'}
SIDE_LETTER = vocab.letters()
COMPASS8 = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest')
# A `blocked` side that speaks of height, and which way when its quote does not say: high (the land rises there),
# low (it falls away), None (the quote decides, or nothing is said).
HEIGHT_BLOCKS = {
    'cliff': None, 'bank': None, 'steep': None, 'steep_slope': None, 'slope': None, 'scree': None, 'talus': None,
    'ledge': None, 'escarpment': None, 'edge': 'low', 'drop': 'low', 'chasm': 'low', 'ravine': 'low', 'gully': 'low',
    'ditch': 'low', 'trench': 'low', 'depression': 'low', 'sinkholes': 'low', 'fissure': 'low',
    'hill': 'high', 'hills': 'high', 'hillside': 'high', 'steep_hill': 'high', 'mountain': 'high',
    'mountains': 'high', 'ridge': 'high', 'incline': 'high', 'rise': 'high', 'rising': 'high', 'mound': 'high',
    'outcrop': 'high', 'valley_walls': 'high', 'downs': 'high'}
SAYS_LOW = re.compile(r'\b(drops?|dropping|falls?|falling|below|beneath|plunges?|depths?|overlooks?|abyss|down(?:wards?|hill)?|'
                      r'deep|descends?|sinks?|bottom)\b', re.I)
SAYS_HIGH = re.compile(r'\b(rises?|rising|towers?|towering|looms?|looming|above|up(?:wards?|hill)?|overhead|climbs?|tall|high|'
                       r'soars?|steeply up|walls? of rock|sheer walls?)\b', re.I)
FLOOR_WATER = WATER


# --- The derived rows: a sentence that compares the room's height with a NAMED way (2026-10-08, TODO MAPEDIT.19) ----
# "You have descended a bit in elevation from when you were east of here" (Grey Mountains, 7645): the reader (prompt
# rr-6) filed the sentence as the room's own `elevation` and gave the way east a context row only, so the one thing
# the text states about that way reached nothing. compared_rows() reads such sentences by rule, from the room's text,
# and with_compared() adds them to a COPY of the stored readings as `rises` rows of the basis `compared` (the
# sentence as evidence): the stored readings are not edited and no model reads again. A row is added only on a way
# the reader gave no quoted (stated, implied) row for; where the reader's quoted row says the other way, nothing is
# added and the pair is listed. The marks have no word for "a bit": the derived rows use `+~` / `-~` (0.75, half a
# `+`; the order's margin 0.25) where the sentence says a bit, slightly, a little, gently, gradually or slowly.
COMPARED_BASIS = 'compared'
SMALL_MARKS = ('+~', '-~')
_WAY = r'(?<![-\w])(north|south|east|west)(?![-\w]|\s?-\s?(?:east|west))'
_SMALL = re.compile(r"\b(?:a bit|slightly|a little|gentl[ey]|gradual\w*|slowly|almost imperceptibl\w*)\b", re.I)
_LARGE = re.compile(r"\b(?:steep\w*|sharp\w*|rapid\w*|substantial\w*|considerabl\w*|(?:far|much) (?:lower|higher))\b", re.I)
_DOWN = re.compile(r"\b(?:descend\w*|dropp\w*|drops?|c[ao]m(?:e|ing) down|climb\w* down|slop\w* down\w*|pitch\w* down)\b", re.I)
_GROUND = (r"(?:trail|path|road|track|ground|land|slopes?|hillside|valley|ridge(?:line)?|passage(?:way)?|tunnel|corridor|"
           r"cavern|stair\w*|plains|scrubland|grassland|fields|streambed|floor|hills?)")
_MOVE = r"(?:descend\w*|ascend\w*|climb\w*|slop(?:es?|ing) (?:down|up)\w*|pitch\w* down)"
# "from the foothills to the west": the place the way comes from, no way's word in it ("from southwest to the north")
_FROM = r"\bfrom\b(?:(?!\b(?:north|south|east|west)\w*)[^.;!?,]){0,30}?"
_NOT_A_COMPARISON = re.compile(r"\b(?:away from|from (?:here|this|above|below)|can(?:not|'t)? (?:descend|climb|ascend)|"
                               r"(?:impossible|too steep|unable) to (?:descend|climb|ascend))\b", re.I)
_NOT_THE_GROUND = re.compile(r"\b(?:ceiling|roof|grass|trees|fortifications|proportion|silence|wind|scent|smell|fragrance)\b", re.I)
COMPARED_RULES = (
    # the traveller's own way: "You have descended a bit in elevation from when you were east of here"
    ('traveller', re.compile(r"\byou(?: have| had|'ve)? (?:just )?((?:descended|climbed|ascended|clambered|scrambled|dropped|come|came)"
                             r"(?: up| down)?)\b[^.;!?]{0,60}?" + _FROM + _WAY, re.I)),
    # the sentence opens with the way taken: "Descending from the isle in the east, the moss here sinks low"
    ('opening', re.compile(r"^(?:After |Having |Once )?((?:climb|descend|ascend|clamber|scrambl)(?:ing|ed)(?: up| down)?)\b"
                           r"[^.;!?,]{0,40}?" + _FROM + _WAY + r"(?:\s+to(?:wards?)?\s+(?:the\s+)?" + _WAY + r")?", re.I)),
    # the ground's own run: "The trail descends from the foothills to the west", "descends from west to east"
    ('run', re.compile(r"\b" + _GROUND + r"\b[^.;!?]{0,60}?\b(" + _MOVE + r")\b[^.;!?,]{0,40}?" + _FROM + _WAY
                       + r"(?:\s+to(?:wards?)?\s+(?:the\s+)?" + _WAY + r")?", re.I)),
)
# "The ground here is a bit lower than the grassy plains and meadows to the west and north"
COMPARED_THAN = re.compile(r"(?:\b(?:here|ground|land|hills?|bank|ridge(?:line)?|marsh|peaks?|mountain|area|place|plains)\b"
                           r"[^.;!?]{0,50}?|^(?:\w+ ){0,2})\b(higher|lower)(?: here)? than\b[^.;!?,]{0,60}?" + _WAY
                           + r"(?:\s+and\s+(?:the\s+)?" + _WAY + r")?", re.I)


def compared_rows(room):
    """What the room's text says by comparison of its height with a named way: [(way word, mark, sentence, rule)],
    at most one row a way (the first sentence that speaks of it). The way must be an exit of the room. A mark says how
    the room THAT way stands against this one: `+` higher, `-` lower; `+~`/`-~` a bit; `++`/`--` where the sentence
    says steeply, sharply, far or much."""
    ways = {FULL_WORD[letter] for letter, target in exits_of(room) if letter in FULL_WORD}
    found = {}

    def take(way, up, span, sentence, rule):
        way = way.lower()
        if way not in ways or way in found:
            return
        size = '~' if _SMALL.search(span) else None
        mark = ('+' if up else '-') + (size or ('+' if up else '-') * bool(_LARGE.search(span)))
        found[way] = (way, mark, sentence.strip(), rule)

    for sentence in sentences_of(room):
        if _NOT_A_COMPARISON.search(sentence) or _NOT_THE_GROUND.search(sentence):
            continue
        for rule, pattern in COMPARED_RULES:
            m = pattern.search(sentence)
            if not m:
                continue
            down = bool(_DOWN.search(m.group(1)))
            take(m.group(2), down, m.group(0), sentence, rule)          # come down from the east: the east is higher
            if m.lastindex and m.lastindex >= 3 and m.group(3):
                take(m.group(3), not down, m.group(0), sentence, rule)  # ... to the west: the west is lower
            break
        m = COMPARED_THAN.search(sentence)
        if m:
            for way in (m.group(2), m.group(3)):
                if way:
                    take(way, m.group(1).lower() == 'lower', m.group(0), sentence, 'than')
    return [found[way] for way in ('north', 'east', 'south', 'west') if way in found]


def with_compared(mm, readings):
    """(readings, info): the stored readings with the derived rows added, as copies (a room without one is the stored
    record itself). info: {'added': [{room, way, mark, rule, sentence, had}], 'agreed': n, 'against': [...]}; `had`
    is the reader's own row on that way (a context row, or none), `against` the derived rows left out because the
    reader's QUOTED row on the way says the other way."""
    out, info = dict(readings), {'added': [], 'agreed': 0, 'against': []}
    for i in sorted(readings):
        if i not in mm:
            continue
        rows = compared_rows(mm[i])
        if not rows:
            continue
        rises = [row for row in readings[i].get('rises') or [] if isinstance(row, list) and len(row) >= 3]
        more = []
        for way, mark, sentence, rule in rows:
            own = [row for row in rises if row[0] == way]
            quoted = [row for row in own if row[2] in ('stated', 'implied') and row[1] in GRADE_UNITS]
            record = {'room': i, 'way': way, 'mark': mark, 'rule': rule, 'sentence': sentence,
                      'had': ['%s %s' % (row[1], row[2]) for row in own]}
            if quoted:
                if all(sign(GRADE_UNITS[row[1]]) == sign(GRADE_UNITS[mark]) for row in quoted):
                    info['agreed'] += 1
                else:
                    info['against'].append(record)
                continue
            more.append([way, mark, COMPARED_BASIS, sentence])
            info['added'].append(record)
        if more:
            # the reader's context rows on the same way give place to the text's own statement
            kept = [row for row in readings[i].get('rises') or []
                    if not (isinstance(row, list) and len(row) >= 3 and row[0] in {r[0] for r in more})]
            out[i] = dict(readings[i], rises=kept + more)
    return out, info


from bake.readings import load_readings  # noqa: E402,F401  (moved to bake/)


def reading_verdict(reading, name):
    v = (reading or {}).get('verdicts', {}).get(name)
    return v if isinstance(v, list) and len(v) >= 2 and isinstance(v[1], str) else None


def reading_quote(row, start):
    return ([e for e in row[start:] if isinstance(e, str)] or [''])[0]


def resolve_reference(evidence, side, target, mm, writer):
    """A `context` row's reference against the map: (ok, text). `near:<name>` names the room it leans on, which has
    to be the room of the row's own exit (else the row is about another way and is not used); `near:all <terrain>`
    and `flag:`/`terrain:` lean on the room itself; `exit:<way>` has to be the row's own way."""
    if evidence.startswith('near:'):
        name = evidence[5:].strip()
        if name.lower().startswith('all '):
            return True, evidence
        if target is not None and name.lower() == mm[target]['name'].strip().lower():
            return True, '%s = the %s room' % (evidence, side)
        others = [t for d, ts in mm[writer]['exs'].items() for t in ts
                  if t in mm and t != target and mm[t]['name'].strip().lower() == name.lower()]
        if others:
            return False, '%s names the room of another way' % evidence
        return True, '%s (not a neighbour\'s name)' % evidence
    if evidence.startswith('exit:'):
        way = evidence[5:].strip().lower()
        return (way == side, evidence if way == side else '%s on the %s row' % (evidence, side))
    return True, evidence


def reading_facts(mask, mm, keys, readings, rev, area_name):
    """The readings' height facts of an area (`mask`: its rooms' keys). Returns (facts, info): `facts` in this
    file's form with two more fields, `basis` and, when held, `held` and `held_why`; `info` the counts, the
    contradictions and the side cues (a height said toward a side with no way, which no exit fact holds and
    relief_read's `dirs` would take later), for the measurement and the hand-work queue.

    rise    one fact an exit pair from both rooms' `rises` rows (+ 1.5, ++ 4.6, = 0 units, the same downward),
            counted once; of two rows the better basis is kept, two of the same basis averaged; the two rooms
            saying opposite ways give no fact (a contradiction for the queue). A `*` row stands for every way the
            room lists no row for, when it says level; a `*` that rises or falls names no way and is not used.
    storey  a `++`/`--` on up or down, or a way to or from a room whose stance is aloft, a storey, a rooftop or a
            cellar: kept out of the terrain, as the zone pass halves it. Also `height.drop_below` (small 1 storey,
            high 2, very high 3) on a room with one way down.
            Also a relief cliff or drop row on that way, and where the way's rows are of a worse basis the rooms'
            landform ring, with an order of its size (bake/landform_facts.py).
    peak, valley   from `elevation`: peak and high a peak (0.5 over its neighbours), low, sunken and pit a valley
            (for the area solves; the first solve takes the elevation's ring above).
    """
    mask = set(mask)
    by_key = {keys[i]: i for i in mm}
    ids = {by_key[k] for k in mask if k in by_key}
    info = {'counts': collections.Counter(), 'contradictions': [], 'cues': []}
    counts = info['counts']
    order = ('stated', COMPARED_BASIS, 'implied', 'context')

    def stance(i):
        v = reading_verdict(readings.get(i), 'stance')
        return v[0] if v else ''

    def rows_for(i, letter, target):
        """The usable rows of room i about its way `letter` to `target`: [(grade, basis, evidence text)]."""
        r = readings.get(i)
        if r is None:
            return []
        word = EXIT_LETTER[letter]
        rises = [row for row in r.get('rises') or [] if isinstance(row, list) and len(row) >= 3]
        own = [row for row in rises if row[0] == word]
        if not own:
            own = [row for row in rises if row[0] == '*' and row[1] == '=']
            if own:
                counts['a level "*" row used for a way it does not name'] += 1
        out = []
        for row in own:
            grade, basis = row[1], row[2]
            if grade not in GRADE_UNITS:
                continue
            if basis not in READING_SIGMA:
                counts['rows of basis %s (not used)' % basis] += 1
                continue
            evidence = reading_quote(row, 3)
            if basis != 'context' and evidence.split(':')[0] in ('near', 'exit', 'flag', 'terrain'):
                counts['quoted rows whose evidence is a reference (taken as context)'] += 1
                basis = 'context'
            if basis == 'context' and row[0] == '*':
                evidence = 'the level of every way: %s' % evidence
            elif basis == 'context':
                ok, evidence = resolve_reference(evidence, word, target, mm, i)
                if not ok:
                    counts['context rows whose reference is another way (not used)'] += 1
                    continue
            out.append((grade, basis, '%s %s %s (%s) "%s"' % (keys[i], word, grade, basis, evidence)))
        return out

    pairs, outside = collections.defaultdict(set), set()

    def pair_of(i, t):
        return (keys[i], keys[t]) if keys[i] < keys[t] else (keys[t], keys[i])
    for i in sorted(ids):
        for letter, t in exits_of(mm[i]):
            if t in mm and t != i:
                pairs[pair_of(i, t)].add((i, letter, t))
                if t not in ids:
                    outside.add(t)
    for i in sorted(outside):
        for letter, t in exits_of(mm[i]):
            if t in ids:
                pairs[pair_of(i, t)].add((i, letter, t))
    hints = lf.Hints(readings, ids | outside, mm, lambda basis: basis in READING_SIGMA, counts, ENCLOSED, WATER,
                     lambda i: stance(i) in STOREY_STANCES)
    facts = {}
    for (a, b), ways in sorted(pairs.items()):
        rows, soft, letters = [], [], set()
        for i, letter, t in sorted(ways):
            sign_to_b = 1.0 if keys[t] == b else -1.0
            for grade, basis, text in rows_for(i, letter, t):
                rows.append((sign_to_b * GRADE_UNITS[grade], basis, text, i, 'rises'))
            way = '%s %s ' % (keys[i], EXIT_LETTER[letter])
            rows += [(sign_to_b * u, basis, way + text, i, 'relief') for u, basis, text in hints.relief(i, letter)]
            soft += [(sign_to_b * u, basis, way + text, i, 'landform') for u, basis, text in hints.ring(i, letter, t)]
            letters.add(letter if keys[t] == b else OPPOSITE[letter])
        rank = lambda got: min((order.index(r[1]) for r in got), default=len(order))
        rows, soft = lf.way_rows(rows, soft, rank, counts)
        if soft and rank(soft) < rank(rows):
            # The landform is quoted where the way's own rows are not (none, or context rows): the landform speaks.
            rows = soft
            counts['exit pairs from a landform (no better row of the way)'] += 1
        if not rows:
            continue
        counts['exit pairs with a row'] += 1
        ia, ib = by_key[a], by_key[b]
        if len({sign(r[0]) for r in rows} - {0}) > 1:
            counts['exit pairs the two rooms contradict (queue)'] += 1
            info['contradictions'].append({'a': a, 'b': b, 'way': ''.join(sorted(letters)),
                                           'rows': [[round(r[0], 2), r[1], r[2]] for r in rows]})
            continue
        best = min(order.index(r[1]) for r in rows)
        kept = [r for r in rows if order.index(r[1]) == best]
        basis = order[best]
        value = sum(r[0] for r in kept) / len(kept)
        if any(r[4] == 'relief' for r in kept):
            value = sign(value) * max(abs(r[0]) for r in kept)    # a cliff's height, not averaged with a slope's
        landform = all(r[4] == 'landform' for r in kept)
        vertical = bool(letters & {'u', 'd'})
        storey = (vertical and abs(value) > 4.0) or stance(ia) in STOREY_STANCES or stance(ib) in STOREY_STANCES
        kind = 'storey' if storey else 'rise'
        fid = 'rr:%s>%s' % (a, b)
        text = '; '.join(r[2] for r in kept + [r for r in rows if r not in kept])
        f = fact(fid, kind, a, b, value, 'reading', text, rev, area_name, sigma=READING_SIGMA[basis])
        f['basis'], sources = basis, {r[4] for r in kept}
        if basis in READING_HELD:
            f['held'], f['held_why'] = True, 'context (decision D: soft)'
        f.update({'from': '+'.join(sorted(sources))} if sources - {'rises'} else {})   # readings.py landform_* settings
        facts[fid] = f
        counts['%s %s' % (kind, 'held' if f.get('held') else 'soft')] += 1
        if sources - {'rises'}:
            counts['%s from %s' % (kind, '+'.join(sorted(sources)))] += 1
        if kind == 'rise' and abs(value) >= 0.05:
            lower, upper = (a, b) if value > 0 else (b, a)
            oid = 'ro:%s>%s' % (lower, upper)
            margin = ORDER_MARGIN[min(ORDER_MARGIN, key=lambda size: abs(size - abs(value)))]
            if landform:
                # A landform's ring is the whole of the statement: the order holds its size (a gentle grade half).
                margin = round(abs(value) * (0.5 if abs(value) <= lf.GENTLE else 1.0), 3)
            o = fact(oid, ORDER_KIND, lower, upper, margin, 'reading', f['evidence'], rev, area_name,
                     sigma=READING_SIGMA[basis])
            o.update({'basis': basis, 'order': 'soft' if basis in READING_HELD else 'hard', 'tier': 'exit',
                      'rise': fid, **({'from': f['from']} if 'from' in f else {})})
            if f.get('held'):
                o['held'], o['held_why'] = True, f['held_why']
            facts[oid] = o
            counts['order (exit) %s' % ('held' if o.get('held') else 'hard')] += 1
    for i in sorted(ids):
        r = readings.get(i)
        if r is None:
            counts['rooms of the area with no reading'] += 1
            continue
        v = reading_verdict(r, 'elevation')
        kind = ELEVATION_KIND.get(v[0]) if v else None
        if kind:
            basis = v[1]
            if basis not in READING_SIGMA:
                counts['elevation of basis %s (not used)' % basis] += 1
            else:
                fid = 'rr:%s:%s' % (kind, keys[i])
                f = fact(fid, kind, keys[i], None, PEAK_VALUE if kind == 'peak' else 0.0, 'reading',
                         'elevation %s (%s) "%s"' % (v[0], basis, reading_quote(v, 2)), rev, area_name,
                         sigma=READING_SIGMA[basis])
                f['basis'] = basis
                if mm[i]['terrain'] in FLOOR_WATER and kind == 'valley' and basis == 'context':
                    f['held'], f['held_why'] = True, 'a river read low by context (decision D2, open)'
                elif basis in READING_HELD:
                    f['held'], f['held_why'] = True, 'context (decision D: soft)'
                facts[fid] = f
                counts['%s %s' % (kind, 'held' if f.get('held') else 'soft')] += 1
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[:2] == ['height', 'drop_below']):
                continue
            storeys, basis = DROP_STOREYS.get(row[2]), row[3]
            down = [t for letter, t in exits_of(mm[i]) if letter == 'd' and t in mm]
            if not storeys or basis not in READING_SIGMA:
                counts['drop_below not used (value or basis)'] += 1
                continue
            if not down:
                counts['drop_below with no way down (no fact)'] += 1
                continue
            fid = 'rr:drop:%s>%s' % (keys[down[0]], keys[i])
            f = fact(fid, 'storey', keys[down[0]], keys[i], storeys * STOREY_UNIT, 'reading',
                     'drop_below %s (%s) "%s"' % (row[2], basis, reading_quote(row, 4)), rev, area_name,
                     sigma=READING_SIGMA[basis])
            f['basis'] = basis
            if basis in READING_HELD:
                f['held'], f['held_why'] = True, 'context (decision D: soft)'
            facts[fid] = f
            counts['storey (drop_below) %s' % ('held' if f.get('held') else 'soft')] += 1
        ways = {EXIT_LETTER[letter] for letter, _ in exits_of(mm[i])}
        for row in r.get('rises') or []:
            if (isinstance(row, list) and len(row) >= 3 and row[0] in COMPASS8 and row[0] not in ways
                    and row[1] in GRADE_UNITS and row[1] != '=' and row[2] in ('stated', 'implied')):
                info['cues'].append({'key': keys[i], 'side': row[0], 'sense': 'high' if row[1][0] == '+' else 'low',
                                     'steep': len(row[1]) == 2, 'basis': row[2], 'from': 'rises ' + row[1],
                                     'evidence': reading_quote(row, 3)})
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[0] == 'blocked' and row[1] in COMPASS8
                    and row[2] in HEIGHT_BLOCKS and row[3] in ('stated', 'implied')):
                continue
            quote = reading_quote(row, 4)
            low, high = bool(SAYS_LOW.search(quote)), bool(SAYS_HIGH.search(quote))
            sense = 'low' if low and not high else 'high' if high and not low else HEIGHT_BLOCKS[row[2]]
            if sense is None:
                counts['blocked sides of height with no way said'] += 1
                continue
            info['cues'].append({'key': keys[i], 'side': row[1], 'sense': sense,
                                 'steep': row[2] in ('cliff', 'chasm', 'drop', 'escarpment', 'steep', 'steep_slope'),
                                 'basis': row[3], 'from': 'blocked ' + row[2], 'evidence': quote})
    counts['side cues (no way that side)'] = len(info['cues'])
    for o in long_orders(ids, mm, keys, readings, rev, area_name, counts, info):
        if o['id'] in facts:
            continue
        facts[o['id']] = o
    return [facts[k] for k in sorted(facts)], info


def place_index(mm):
    """Rooms by their name without its article, lower case; and by grid cell."""
    names = collections.defaultdict(list)
    for i, room in mm.items():
        names[re.sub(r'^(the|a|an) ', '', room['name'].strip().lower())].append(i)
    return names


def phrase_of(text):
    """The place a phrase names: its first words up to a joining word, without the article."""
    text = PHRASE_END.sub('', text.strip().lower())
    text = re.sub(r'^(the|a|an) ', '', re.sub(r"[^a-z' -]", '', text)).strip()
    return text


def resolve_place(text, origin, mm, names, sector=None):
    """(room id, how) of the room a reading's words name near `origin`: a room of that very name within
    LONG_RADIUS cells, else, for a common noun ("the valley", "a narrow ridge"), the nearest room whose name holds the
    noun within GENERIC_RADIUS cells. A compass `sector` keeps only rooms that way. Never the origin, never a room of
    the origin's own name (the same place). None when nothing fits."""
    o = mm[origin]
    own = re.sub(r'^(the|a|an) ', '', o['name'].strip().lower())

    def fits(i, radius):
        r = mm[i]
        dx, dy = r['x'] - o['x'], r['y'] - o['y']
        if i == origin or abs(r['z'] - o['z']) > 1 or max(abs(dx), abs(dy)) > radius or (dx, dy) == (0, 0):
            return False
        if sector is not None and dx * sector[0] + dy * sector[1] <= 0:
            return False
        return True

    def nearest(cands):
        return min(cands, key=lambda i: (abs(mm[i]['x'] - o['x']) + abs(mm[i]['y'] - o['y']), i)) if cands else None
    phrase = phrase_of(text)
    if not phrase or phrase == own:
        return None
    if ' ' not in phrase and phrase not in PLACE_NOUNS:
        return None                     # "the river", "mountains": a region's word, not one place
    exact = [i for i in names.get(phrase, []) if fits(i, LONG_RADIUS)]
    if exact:
        return nearest(exact), 'the name "%s"' % phrase
    words = phrase.split()
    noun = next((w for w in reversed(words) if w in PLACE_NOUNS), None)
    if noun is None:
        return None
    pattern = re.compile(r'\b%s\b' % re.escape(noun))
    cands = [i for name, rooms in names.items() if name != own and pattern.search(name)
             for i in rooms if fits(i, GENERIC_RADIUS)]
    found = nearest(cands)
    return (found, 'the word "%s" (%s)' % (noun, mm[found]['name'])) if found is not None else None


def long_orders(ids, mm, keys, readings, rev, area_name, counts, info):
    """The long-range tier: orders between a room and a farther place its reading names, each resolved to the
    nearest room of that name (or holding that word) in reach: `elevation` with `near:<name>` (high, peak or raised:
    the room over the place; low, sunken or pit: under it), `view` rows below, above or toward a side whose words say
    high or low, and quotes saying the room is below or above (overlooks) a place."""
    names = place_index(mm)
    found = {}

    def add(lower, upper, basis, how, origin):
        if lower == upper:
            return
        a, b = keys[lower], keys[upper]
        oid = 'rl:%s>%s' % (a, b)
        back = 'rl:%s>%s' % (b, a)
        if back in found:
            counts['long-range orders the readings give both ways (dropped)'] += 1
            found[back]['both_ways'] = True
            return
        dist = max(abs(mm[upper]['x'] - mm[lower]['x']), abs(mm[upper]['y'] - mm[lower]['y']))
        text = '%s: %s; %s over %s, %d cells' % (keys[origin], how, mm[upper]['name'], mm[lower]['name'], dist)
        old = found.get(oid)
        if old is not None:
            if ('stated', 'implied', 'context').index(basis) < ('stated', 'implied', 'context').index(old['basis']):
                old.update({'basis': basis, 'sigma': READING_SIGMA[basis]})
            old['evidence'] += '; ' + text
            return
        o = fact(oid, ORDER_KIND, a, b, LONG_MARGIN, 'reading', text, rev, area_name, sigma=READING_SIGMA[basis])
        o.update({'basis': basis, 'tier': 'long', 'dist': dist})
        found[oid] = o

    for i in sorted(ids):
        r = readings.get(i)
        if r is None:
            continue
        v = reading_verdict(r, 'elevation')
        if v and len(v) > 2 and isinstance(v[2], str) and v[2].startswith('near:') and v[1] in READING_SIGMA:
            way = {'high': 1, 'peak': 1, 'raised': 1, 'low': -1, 'sunken': -1, 'pit': -1}.get(v[0])
            hit = resolve_place(v[2][5:], i, mm, names) if way else None
            counts['long: elevation near:<name> %s' % ('resolved' if hit else 'level or not resolved')] += 1
            if hit:
                place, how = hit
                lower, upper = (place, i) if way > 0 else (i, place)
                add(lower, upper, v[1], 'elevation %s (%s) "%s" = %s' % (v[0], v[1], v[2], how), i)
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 5 and row[0] == 'view' and isinstance(row[2], str)
                    and row[3] in ('stated', 'implied')):
                continue
            side, what, quote = str(row[1]), row[2], reading_quote(row, 4)
            if side in ('below', 'down'):
                way, sector = -1, None
            elif side in ('above', 'up'):
                way, sector = 1, None
            elif BELOW_PLACE.search(quote) or ABOVE_PLACE.search(quote):
                # the quote says it outright: "below the ridge" (the place over the room), "overlooks the valley"
                way, sector = (1 if BELOW_PLACE.search(quote) else -1), SECTOR.get(side)
            elif side in SECTOR or side == 'far':
                words = what + ' ' + quote
                low, high = bool(SAYS_LOW.search(words)), bool(SAYS_HIGH.search(words) or
                                                              re.search(r'\b(peaks?|summit|mountains?)\b', words, re.I))
                way = 1 if high and not low else -1 if low and not high else 0
                sector = SECTOR.get(side)
            else:
                way = 0
            if not way:
                continue
            hit = resolve_place(what, i, mm, names, sector)
            counts['long: view rows %s' % ('resolved' if hit else 'not resolved')] += 1
            if hit:
                place, how = hit
                lower, upper = (i, place) if way > 0 else (place, i)
                add(lower, upper, row[3], 'view %s "%s" (%s) "%s" = %s' % (side, what, row[3], quote, how), i)
        quotes = []
        for name, f in (r.get('verdicts') or {}).items():
            if isinstance(f, list) and len(f) > 2 and f[1] in ('stated', 'implied') and isinstance(f[2], str):
                quotes.append((f[2], f[1]))
        for row in (r.get('rises') or []):
            if isinstance(row, list) and len(row) > 3 and row[2] in ('stated', 'implied') and isinstance(row[3], str):
                quotes.append((row[3], row[2]))
        for row in (r.get('features') or []):
            if isinstance(row, list) and len(row) > 4 and row[0] != 'view' and row[3] in ('stated', 'implied'):
                quotes.append((reading_quote(row, 4), row[3]))
        seen = set()
        for quote, basis in quotes:
            for regex, way in ((BELOW_PLACE, -1), (ABOVE_PLACE, 1)):
                for m in regex.finditer(quote):
                    if (m.group(1), way) in seen:
                        continue
                    seen.add((m.group(1), way))
                    hit = resolve_place(m.group(1), i, mm, names)
                    counts['long: quotes "below/above X" %s' % ('resolved' if hit else 'not resolved')] += 1
                    if hit:
                        place, how = hit
                        lower, upper = (place, i) if way > 0 else (i, place)
                        add(lower, upper, basis, 'quote (%s) "%s" = %s' % (basis, quote, how), i)
    out = []
    for oid, o in sorted(found.items()):
        if o.pop('both_ways', False):
            continue
        o['order'] = 'soft' if o['basis'] in READING_HELD else 'hard'
        o['held'] = True
        o['held_why'] = ('context (decision D: soft)' if o['basis'] in READING_HELD
                         else 'the long-range tier (an area takes it with "readings": "soft+long")')
        out.append(o)
        counts['order (long) %s' % o['basis']] += 1
    info['long'] = len(out)
    return out


def release_long(facts, mode):
    """In an area whose entry says "readings": "soft+long", the long-range orders of a quote are applied."""
    if mode != 'soft+long':
        return facts
    for f in facts:
        if f.get('tier') == 'long' and f['basis'] not in READING_HELD:
            f.pop('held', None)
            f.pop('held_why', None)
    return facts


# --- Validation and conflicts ------------------------------------------------------------------------------

def sign(v):
    return (v > 0) - (v < 0)


def oriented(f):
    """(low key, high key, value) with the exit read from the lower key to the higher; None for a one-room fact."""
    if f['b'] is None:
        return None
    return (f['a'], f['b'], f['value']) if f['a'] < f['b'] else (f['b'], f['a'], -f['value'])


def sign_conflicts(facts, vetoed=()):
    """Exits on which two facts of kind `rise` disagree in sign: listed, never resolved here (P3's solver does)."""
    by_exit = collections.defaultdict(list)
    for f in facts:
        if f['kind'] != 'rise' or f['id'] in vetoed or f.get('held'):
            continue
        o = oriented(f)
        if o and sign(o[2]):
            by_exit[o[:2]].append((f, o[2]))
    out = []
    for (a, b), rows in sorted(by_exit.items()):
        up = [f for f, v in rows if v > 0]
        down = [f for f, v in rows if v < 0]
        if up and down:
            sources = sorted({f['source'] for f in up + down})
            out.append({'a': a, 'b': b, 'exit': '%s -> %s' % (a, b), 'rises': [f['id'] for f in up],
                        'falls': [f['id'] for f in down], 'sources': sources,
                        'same_source': len(sources) == 1,
                        'values': {f['id']: o for f, o in ((f, oriented(f)[2]) for f in up + down)}})
    return out


def validate(facts, keyset, masks):
    """The problems found: a missing field, an unknown kind or source, a key outside the map, a fact off its area."""
    bad = []
    for f in facts:
        why = []
        missing = [k for k in FIELDS if k not in f]
        if missing:
            why.append('missing fields %s' % missing)
        if f.get('kind') not in KINDS and not (f.get('kind') == ORDER_KIND and f.get('source') == 'reading'):
            why.append('unknown kind %r' % f.get('kind'))
        if f.get('source') not in SOURCES:
            why.append('no valid source %r' % f.get('source'))
        if not str(f.get('evidence') or '').strip():
            why.append('no evidence')
        for end in ('a', 'b'):
            if f.get(end) is not None and f[end] not in keyset:
                why.append('%s %s is not a room of the map' % (end, f[end]))
        if f.get('a') is None:
            why.append('no room a')
        if f.get('b') is None and f.get('kind') in ('rise', 'storey', ORDER_KIND):
            why.append('%s needs two rooms' % f.get('kind'))
        mask = masks.get(f.get('area'))
        if mask is not None and f.get('a') not in mask and f.get('b') not in mask:
            why.append('on no room of area %s' % f.get('area'))
        if why:
            bad.append('%s: %s' % (f.get('id'), '; '.join(why)))
    ids = collections.Counter(f.get('id') for f in facts)
    bad += ['%s: id used %d times' % (i, n) for i, n in ids.items() if n > 1]
    return bad


def check_hand(hand, ids, keyset):
    """Problems of the hand file's shape, and notes on vetoes that name no fact (they may be for a later area)."""
    bad, notes = [], []
    if not isinstance(hand, dict) or hand.get('schema') != SCHEMA:
        return ['hand file: schema must be %d' % SCHEMA], notes
    if not isinstance(hand.get('facts'), list) or not isinstance(hand.get('veto'), list) \
            or not isinstance(hand.get('height'), dict):
        bad.append('hand file: needs "facts" (list), "veto" (list) and "height" (object)')
        return bad, notes
    for v in hand['veto']:
        if v not in ids:
            notes.append('veto %s names no generated fact' % v)
    for key in hand['height']:
        if key not in keyset:
            bad.append('hand height %s is not a room of the map' % key)
    for f in hand['facts']:
        for end in ('a', 'b'):
            if f.get(end) is not None and f[end] not in keyset:
                bad.append('hand fact %s: %s is not a room of the map' % (f.get('id'), f[end]))
    return bad, notes


# --- The Godot dump ------------------------------------------------------------------------------------------

def run_elevation(map_path, mask_ids, label):
    """tools/terrain_facts.gd through the Godot slots; the records, or None with the reason printed."""
    with tempfile.TemporaryDirectory(prefix='terrain_facts_', dir=store_paths.scratch()) as tmp:
        rooms_file, out = os.path.join(tmp, 'rooms.json'), os.path.join(tmp, 'elevation.json')
        with open(rooms_file, 'w') as handle:
            json.dump(sorted(mask_ids), handle)
        command = ['tools/godot_slot.sh', './run.sh', '--headless', '--script', 'tools/terrain_facts.gd', '--',
                   '--map=' + map_path, '--area=' + label, '--rooms=' + rooms_file, '--out=' + out]
        done = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
        if done.returncode != 0 or not os.path.exists(out):
            print('terrain_facts.gd failed (%d):\n%s' % (done.returncode, (done.stdout + done.stderr)[-1500:]),
                  file=sys.stderr)
            return None
        with open(out, encoding='utf-8') as handle:
            return json.load(handle)['records']


# --- One run ---------------------------------------------------------------------------------------------------

def generate(mm, keys, match, configs, hand, bake_path, records, rev_map, previous=None, selected=None,
             readings=None):
    """The whole output for `configs` (a list of area entries) from the map, the match and the readers.
    Returns (data, report) where report carries counts, conflicts and the validation. `readings` ({MMapper id:
    reading}, load_readings()) is used only for an area whose entry says "readings": "soft" (TODO Y.1); every other
    area's output is what it was without the source."""
    bake = world_bake()
    facts, areas, report = [], {}, {'areas': {}, 'problems': [], 'notes': []}
    seen_ids = {}
    if previous:
        # An area kept from the output as it was keeps its facts: an exit across two areas' edge (a way into
        # Goblin-town from the block) is a fact of the area that held it, as in one run over both, where the area
        # listed first keeps it. Otherwise the area made again would take it and the kept area's count went stale.
        made_again = {cfg['name'] for cfg in configs}
        for f in previous.get('facts', []):
            if f['area'] not in made_again:
                seen_ids[f['id']] = f['area']
    for cfg in configs:
        name = cfg['name']
        area = match['areas'].get(name)
        if area is None or not area.get('ok'):
            report['problems' if not cfg.get('draft') else 'notes'].append(
                '%s: %s' % (name, 'not in the match file (run pandora_match.py --area=%s)' % name if area is None
                            else area.get('message', 'refused')))
            continue
        rev_m = 'map sha1:%s' % rev_map[:8]
        skipped = {}
        mine = cue_facts(area, mm, keys, bake, rev_m)
        mine += word_facts(area, mm, keys, rev_m, bake.SEEN)
        if records is not None:
            mine += elevation_facts(records, area, mm, keys, rev_m)
        reading_info = None
        if cfg.get('readings') in READING_MODES:
            if readings is None:
                report['problems'].append('%s: "readings": "%s" but no readings were loaded' % (name, cfg['readings']))
            else:
                more, reading_info = reading_facts(area['mask'], mm, keys, readings, rev_m, name)
                mine += release_long(more, cfg['readings'])
        kept = []
        for f in mine:
            if f['id'] in seen_ids:
                report['notes'].append('%s: %s already belongs to area %s' % (name, f['id'], seen_ids[f['id']]))
                continue
            seen_ids[f['id']] = name
            kept.append(f)
        facts += kept
        counts = collections.defaultdict(lambda: collections.Counter())
        for f in kept:
            counts[f['kind']][f['source']] += 1
        areas[name] = {'draft': bool(area.get('draft')), 'step': float(cfg.get('step', area.get('step', 2.3))),
                       'rooms': len(area['mask']), 'facts': len(kept),
                       'by_kind': {k: dict(sorted(v.items())) for k, v in sorted(counts.items())},
                       'elevation': 'read' if records is not None else 'off',
                       'skipped': dict(skipped)}
        if reading_info is not None:
            areas[name]['readings'] = {'mode': cfg['readings'],
                                       'held': sum(1 for f in kept if f['source'] == 'reading' and f.get('held')),
                                       'contradictions': len(reading_info['contradictions'])}
        report['areas'][name] = areas[name]
    if previous:
        for f in previous.get('facts', []):
            if f['area'] not in areas:
                facts.append(f)
        for name, info in previous.get('areas', {}).items():
            areas.setdefault(name, info)
    facts.sort(key=lambda f: f['id'])
    hand_veto = set(hand.get('veto', [])) if isinstance(hand, dict) else set()
    for name in areas:
        mask = set(match['areas'][name]['mask']) if name in match['areas'] else None
        if mask is not None:
            conflicts = sign_conflicts([f for f in facts if f['area'] == name], hand_veto)
            areas[name]['conflicts'] = len(conflicts)
            report.setdefault('conflicts', {})[name] = conflicts
    keyset = set(keys.values())
    masks = {n: set(match['areas'][n]['mask']) for n in areas if n in match['areas']}
    report['problems'] += validate(facts, keyset, masks)
    bad, notes = check_hand(hand, {f['id'] for f in facts}, keyset)
    report['problems'] += bad
    report['notes'] += notes
    data = {'schema': SCHEMA, 'generated_by': 'tools/terrain_facts.py', 'map': {'sha1': rev_map},
            'areas': {n: areas[n] for n in sorted(areas)}, 'facts': facts}
    return data, report


def write(data, path):
    """The output file: the header and the areas table, then one fact to a line (a diff shows a fact at a time)."""
    head = {k: v for k, v in data.items() if k != 'facts'}
    lines = [json.dumps(head, sort_keys=True)[:-1] + ', "facts": [']
    lines += [json.dumps(f) + (',' if n + 1 < len(data['facts']) else '') for n, f in enumerate(data['facts'])]
    lines.append(']}')
    with open(path, 'w', encoding='utf-8') as handle:
        handle.write('\n'.join(lines) + '\n')


def print_report(data, report):
    for name, info in sorted(data['areas'].items()):
        print('%s%s: %d rooms, %d facts, %d sign conflicts' % (name, ' [draft]' if info.get('draft') else '',
                                                              info.get('rooms', 0), info.get('facts', 0),
                                                              info.get('conflicts', 0)))
        for kind, by in info.get('by_kind', {}).items():
            print('  %-7s %s' % (kind, ', '.join('%s %d' % (s, n) for s, n in by.items())))
        for c in report.get('conflicts', {}).get(name, [])[:40]:
            print('  conflict %s: rises %s, falls %s%s' % (c['exit'], ' '.join(c['rises']), ' '.join(c['falls']),
                                                           ' (one source)' if c['same_source'] else ''))
    for line in report['notes']:
        print('note: ' + line)
    for line in report['problems']:
        print('PROBLEM: ' + line)


# --- Self-test -------------------------------------------------------------------------------------------------

def synthetic():
    def room(name, desc, terrain, x, y, z, exs, server):
        return dict(name=name, desc=desc, area='A', server=server, terrain=terrain, x=x, y=y, z=z,
                    ex={d: t[0] for d, t in exs.items()}, exs=exs, xf={d: set() for d in exs})
    mm = {
        1: room('Top of the Hill', 'The path climbs steeply to the north.', 'HILLS', 0, 0, 0, {'n': [2]}, '101'),
        2: room('A Trail', 'A bare trail.', 'FIELD', 0, 1, 0, {'s': [1], 'n': [3]}, '102'),
        3: room('The River Ford', 'The ground descends to the south.', 'SHALLOW', 0, 2, 0, {'s': [2]}, '103'),
        4: room('Cellar Door', 'A door.', 'INDOORS', 9, 0, 0, {'u': [5]}, '104'),
        5: room('Attic', 'Dusty.', 'INDOORS', 9, 0, 0, {'d': [4]}, '105'),
        6: room('Outside', 'Beyond the area.', 'FIELD', 0, -1, 0, {'n': [1]}, '106'),
    }
    keys = pm.overlay_keys(mm)
    k = {i: keys[i] for i in mm}
    rooms = {
        k[1]: {'pd': 11, 'conf': 'high', 'pd_at': [0, 0, 0], 'agree': 'n'},
        k[2]: {'pd': 12, 'conf': 'high', 'pd_at': [0, 2, 2], 'agree': 'sn'},
        k[3]: {'pd': 13, 'conf': 'high', 'pd_at': [0, 4, 0], 'agree': 's'},
        k[4]: {'pd': 14, 'conf': 'high', 'pd_at': [18, 0, 0], 'agree': 'u'},
        k[5]: {'pd': 15, 'conf': 'high', 'pd_at': [18, 0, 4], 'agree': 'd'},
        k[6]: {'pd': 16, 'conf': 'high', 'pd_at': [0, -2, 0], 'agree': 'n'},
    }
    match = {'areas': {'tiny': {'name': 'tiny', 'ok': True, 'draft': False, 'step': 2.0,
                                'mask': [k[i] for i in range(1, 6)], 'border': [k[6]]}},
             'rooms': rooms}
    return mm, k, match


def selftest():
    failures = []

    def check(ok, what):
        if not ok:
            failures.append(what)
    mm, k, match = synthetic()
    cfg = {'name': 'tiny', 'step': 2.0}
    bake = os.path.join(ROOT, 'data/world/bake.json')
    hand = {'schema': 1, 'facts': [], 'veto': [], 'height': {}}
    data, report = generate(mm, k, match, [cfg], hand, bake, None, 'a' * 40)
    by_id = {f['id']: f for f in data['facts']}
    check(not report['problems'], 'problems: %s' % report['problems'])
    check(not [f for f in data['facts'] if f['source'] not in SOURCES or f['id'].startswith('pd:')],
          'no fact of the Pandora map (it seeds positions only)')
    check(by_id.get('rd:cue:%s>%s' % (k[1], k[2]), {}).get('value') == 2.0, 'slope cue of room 1: north rises')
    cue23 = by_id.get('rd:cue:%s>%s' % tuple(sorted((k[2], k[3]))))
    check(cue23 is not None and cue23['source'] == 'room_desc' and cue23['sigma'] == 1.5, 'cue of room 3')
    check(by_id.get('rd:peak:' + k[1], {}).get('value') == 0.5, 'peak from the name "Top of the Hill"')
    check('rd:river:' + k[3] in by_id, 'river from "The River Ford"')
    check('rd:valley:' + k[3] not in by_id, 'no valley without a word')
    check(data['areas']['tiny']['conflicts'] == len(report['conflicts']['tiny']), 'area counts its conflicts')
    # validation
    one = by_id['rd:cue:%s>%s' % (k[1], k[2])]
    broken = dict(one, evidence='')
    check(any('no evidence' in p for p in validate([broken], set(k.values()), {})), 'no evidence is caught')
    outside = dict(one, b='mume:999999')
    check(any('not a room' in p for p in validate([outside], set(k.values()), {})), 'a key outside the map is caught')
    off = dict(one, area='tiny')
    check(any('on no room' in p for p in validate([off], set(k.values()), {'tiny': {'x'}})), 'a fact off its area is caught')
    check(any('source' in p for p in validate([dict(broken, source='guess')], set(k.values()), {})), 'a bad source is caught')
    # a veto silences a conflict, an unknown veto is only a note
    quiet = sign_conflicts(data['facts'], set(by_id))
    check(not quiet, 'a vetoed fact is not listed in a conflict')
    # the hand file's shape
    bad, notes = check_hand({'schema': 1, 'facts': [], 'veto': ['nope'], 'height': {}}, set(by_id), set(k.values()))
    check(not bad and notes, 'an unknown veto is a note')
    check(check_hand({'schema': 2}, set(), set())[0], 'wrong schema is a problem')
    # elevation records
    records = [{'upper': '2', 'lower': '1', 'group_kind': 'terrain', 'word': 'cliff', 'step': 3.0, 'found': 'cliff',
                'where': 'the names'}, {'upper': '5', 'lower': '4', 'group_kind': 'shaft', 'word': 'slope', 'step': 4.6,
                                         'found': 'hole', 'where': 'x'}]
    more, _ = generate(mm, k, match, [cfg], hand, bake, records, 'a' * 40)
    ids = {f['id']: f for f in more['facts']}
    check(ids.get('me:%s>%s' % (k[1], k[2]), {}).get('kind') == 'rise', 'MapElevation terrain pair is a rise')
    check(ids.get('me:%s>%s' % (k[4], k[5]), {}).get('kind') == 'storey', 'MapElevation shaft is a storey')
    # same inputs, same output
    again, _ = generate(mm, k, match, [cfg], hand, bake, None, 'a' * 40)
    check(json.dumps(again, sort_keys=True) == json.dumps(data, sort_keys=True), 'deterministic')
    # an area kept when another is regenerated
    kept, _ = generate(mm, k, match, [], hand, bake, None, 'a' * 40, previous=data)
    check(len(kept['facts']) == len(data['facts']), 'regenerating no area keeps the facts there are')
    for line in failures:
        print('FAIL ' + line)
    if not failures:
        print('selftest: passed')
    return failures


# --- Main ------------------------------------------------------------------------------------------------------

EVERYWHERE = '*'


READING_FACTS_BY = 'tools/terrain_facts.py reading_facts(), every room the mask, area "*"'
READING_FACTS_WHAT = ('The room readings\' height facts of every room of the map (TODO Y.1 option A): read by '
                      'tools/world_bake.py --readings into its first map-wide solve, only where bake.json\'s '
                      'heights.readings.mode is not "off". Generated, never edited by hand.')


def everywhere_counts(facts):
    """reading_facts.json's `counts`: facts by kind, basis and held."""
    counts = collections.Counter()
    for f in facts:
        counts['%s %s%s' % (f['kind'], f.get('basis', ''), ' held' if f.get('held') else '')] += 1
    return dict(sorted(counts.items()))


def unstamped(facts):
    """The facts without `rev` (a result carries no input stamp: the user, 2026-12-05, "We should never reference the map hash")."""
    return [{k: v for k, v in f.items() if k != 'rev'} for f in facts]


def readings_everywhere(mm, keys, readings):
    """The readings' height facts of the whole map, for the bake's first map-wide solve (TODO Y.1 option A,
    world_bake.py --readings): reading_facts() once with every room of the map as the mask and the area `*`. The
    context facts and the long-range tier are written held, as in an area (release_long() is not called); the
    bake reads the unheld rises and exit orders. Returns (the file's data, info): no map stamp, no `rev`."""
    facts, info = reading_facts(set(keys.values()), mm, keys, readings, '', EVERYWHERE)
    facts = unstamped(facts)
    return {'schema': SCHEMA, 'generated_by': READING_FACTS_BY, 'area': EVERYWHERE,
            'what': READING_FACTS_WHAT, 'counts': everywhere_counts(facts), 'facts': facts}, info


def write_reading_facts(data, path):
    """reading_facts.json: the header, then one fact to a line, every object's keys sorted (a fact read back from the piece
    store has lost its key order; terrain_facts.json keeps write())."""
    head = {k: v for k, v in data.items() if k != 'facts'}
    lines = [json.dumps(head, sort_keys=True)[:-1] + ', "facts": [']
    lines += [json.dumps(f, sort_keys=True) + (',' if n + 1 < len(data['facts']) else '') for n, f in enumerate(data['facts'])]
    lines.append(']}')
    with open(path, 'w', encoding='utf-8') as handle:
        handle.write('\n'.join(lines) + '\n')


def readings_everywhere_main(a):
    if not os.path.exists(a.map):
        print('missing map %s' % a.map, file=sys.stderr)
        return 2
    mm = pm.load_mmapper(a.map)
    keys = pm.overlay_keys(mm)
    data, info = readings_everywhere(mm, keys, load_readings(mm, a.readings))
    out = a.out or os.path.join(ROOT, 'data/world/reading_facts.json')
    if not a.dry:
        write_reading_facts(data, out)
    for line, n in data['counts'].items():
        print('%-28s %d' % (line, n))
    for line, n in sorted(info['counts'].items()):
        print('reading: %-40s %d' % (line, n))
    print('%d contradictions (queue)' % len(info['contradictions']))
    print('%d facts%s' % (len(data['facts']), '' if a.dry else ' -> ' + out))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--out', default=None, help='default data/world/terrain_facts.json, or with '
                    '--readings-everywhere data/world/reading_facts.json')
    ap.add_argument('--hand', default=None, help='the hand facts (default data/world/terrain_facts_hand.json, bake.hand_layers)')
    ap.add_argument('--bake', default=os.path.join(ROOT, 'data/world/bake.json'))
    ap.add_argument('--elevation', default='run')
    ap.add_argument('--readings', default=os.path.join(ROOT, 'data/world/readings'),
                    help='the stored room readings, read only for an area whose entry says "readings": "soft"')
    ap.add_argument('--area')
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--report', action='store_true')
    ap.add_argument('--selftest', action='store_true')
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('--readings-everywhere', action='store_true',
                    help='write the readings\' facts of every room of the map (area "*") and nothing else')
    a = ap.parse_args(argv)
    if a.selftest:
        return 1 if selftest() else 0
    if a.readings_everywhere:
        return readings_everywhere_main(a)
    if a.out is None:
        a.out = os.path.join(ROOT, 'data/world/terrain_facts.json')
    if not a.area and not a.all:
        ap.error('name an area with --area=<name>, or --all')
    if not os.path.exists(a.map):
        print('missing map %s' % a.map, file=sys.stderr)
        return 2
    with open(a.areas, encoding='utf-8') as handle:
        configs = json.load(handle)['areas']
    if a.area:
        configs = [c for c in configs if c['name'] == a.area]
        if not configs:
            print('no area %r in %s' % (a.area, a.areas), file=sys.stderr)
            return 2
    with open(a.match, encoding='utf-8') as handle:
        match = json.load(handle)
    from bake import hand_layers
    hand = hand_layers.read(a.hand or "facts")
    mm = pm.load_mmapper(a.map)
    rev_map = pm.file_hash(a.map, 'sha1')
    keys = pm.overlay_keys(mm)
    if match['map']['sha1'] != rev_map:
        print('the match file was made from another map (%s...), not %s: run pandora_match.py again' % (
            match['map']['sha1'][:8], a.map), file=sys.stderr)
        return 2
    ids_of = {keys[i]: i for i in mm}
    records = None
    if a.elevation != 'off':
        if a.elevation == 'run':
            wanted = sorted({ids_of[key] for c in configs if c['name'] in match['areas']
                             for key in match['areas'][c['name']].get('mask', []) if key in ids_of})
            records = run_elevation(a.map, wanted, a.area or 'all')
            if records is None:
                return 2
        else:
            with open(a.elevation, encoding='utf-8') as handle:
                records = json.load(handle)['records']
    previous = None
    if os.path.exists(a.out):
        with open(a.out, encoding='utf-8') as handle:
            previous = json.load(handle)
    if a.all:
        previous = None
    readings = None
    if any(c.get('readings') in READING_MODES for c in configs):
        readings = load_readings(mm, a.readings)
    data, report = generate(mm, keys, match, configs, hand, a.bake, records, rev_map, previous,
                            readings=readings)
    if not a.dry:
        write(data, a.out)
    if a.report or report['problems']:
        print_report(data, report)
    else:
        for name, info in sorted(report['areas'].items()):
            print('%s%s: %d facts, %d sign conflicts' % (name, ' [draft]' if info['draft'] else '', info['facts'],
                                                         data['areas'][name].get('conflicts', 0)))
    return 1 if report['problems'] else 0


if __name__ == '__main__':
    sys.exit(main())
