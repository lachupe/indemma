#!/usr/bin/env python3
"""What the rooms' TEXTS say about every side of every outdoor room of a block, against what the client draws there.

A study tool (docs/tasks/misty-block-texts/STUDY.md): it reads, joins and counts; it writes nothing into shipped data.

  python3 tools/block_texts_study.py --map=$(tools/store_paths.py map) [--area=misty-block]
      [--relief=FILE | --relief-ref=BRANCH]   the relief reading's output (data/world/relief.json of the dry run)
      [--faces=FILE.json]                      tools/face_report.gd --out: the faces and steps the client draws
      [--land=DIR]                             the dry-run land (height.bin, world.json) the faces were counted on
      [--out=DIR] [--sheets]                   sides.csv, tables.md, README.md, and with --sheets a PNG per place

Sources, per room side (north, east, south, west, and the ways up and down):
- the room reading (data/world/readings/*.jsonl.gz, docs/current/map-knowledge.md, "Room readings"): the `relief`, `position`, `hazard` and
  `water` rows that name a direction, and each exit's `rise`, `vertical`, `kind`, with their basis;
- the room's own description, read by rules here (a clause reader: which direction a clause speaks of and what it
  says stands there), which also covers the rooms no reading exists for and gives the whole sentence to quote;
- the room across the side, the same two ways, turned round.
Against: the face census (a face of which height and look, a ledge, a walked slope), and where the census is silent
the heights of the two rooms on the dry-run land.

The vocabulary (kind, with `_up` or `_down` where the text says which way): sheer_cliff, steep_slope, gentle_slope,
slope (a rise or fall whose grade the text does not say), scree, ledge, chasm, waterfall, water, high_ground (a
mountain, a peak, hills stand that way; no grade said), low_ground (a valley or plain lies that way), open_level,
wooded, blocked_other, silent.
"""
import argparse
import collections
import csv
import json
import os
import re
import struct
import subprocess
import sys
import zlib

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
from bake.inputs import room_reading as rr  # noqa: E402
import vocab_directions as ways  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = rr.ROOT
CAPTURES = os.path.join(store_paths.beside_checkout(), 'indemma-captures-pandora')
FACES = CAPTURES + '/relief/round9-cliffs/numbers/faces-s2pick.json'
LAND = CAPTURES + '/relief/round8/run/land-scarp'
RELIEF_REF = 'worktree-agent-ac40eb3ec6f117857'

OPP = ways.opposite(letters=True)
STEP = {'n': (0, 1), 'e': (1, 0), 's': (0, -1), 'w': (-1, 0)}
WORD = ways.names()
LETTER = {v: k for k, v in WORD.items()}
FACE_SIDE = {0: 'w', 1: 'n', 2: 'e', 3: 's'}        # Grid.SIDES of the client: west, north, east, south

# The client's thresholds (src/world/map_elevation.gd, map_room_view.gd on the dry-run branch).
ROW_LEAST = 2.56          # under it the census lists nothing; a face is a slab
CLIFF_LOOK = 9.2          # a face over it is a "cliff", under it a "crag" (CLIFF_BENCH_EVERY)
ROCK_FACE = 10.0          # rock country, no exit: a face from here
LAND_FACE = 16.0          # elsewhere, no exit: a face from here

# ------------------------------------------------------------------ the clause reader

D = r'(?:north|south|east|west)'
COMPOUND = re.compile(r'\b(north|south)[- ]?(east|west)(?:ern|erly|ward|wards)?\b', re.I)
AXIS = re.compile(r'\b(?:from )?(?:the )?(north|south|east|west)(?:-| to (?:the )?)(north|south|east|west)\b', re.I)
SINGLE = re.compile(r'\b(north|south|east|west)(ern|erly|ward|wards)?\b', re.I)
ALL = re.compile(r"\b(all sides|all around|all about|all directions|every side|every direction|any direction|"
                 r"any side|surround\w*|enclos\w*|encircl\w*|three sides|on all sides|flank you|around you)\b", re.I)
BOTH = re.compile(r'\b(both sides?|either side|each side|two sides|on the other side|banks)\b', re.I)
OTHERS = re.compile(r'\ball (?:the )?other directions\b', re.I)
SAVE = re.compile(r'\b(?:but|save|except)(?: for| to the| the)? (north|south|east|west)\b', re.I)
OF_NOUN = re.compile(r'\b(just |directly |immediately |having come |shortly )?(north|south|east|west) of '
                     r'(?:the|a|an|some|this|that|these|those|another) ', re.I)
FAR = re.compile(r'\b(far (?:to|in|off|away)|in the (?:far )?distance|horizon|miles|leagues|far[- ]off|afar|'
                 r'far (?:north|south|east|west)\w*|farther to|further to|far, far|glimpse\w*)\b', re.I)
LIST = re.compile(r'\b(%s)(?:ern)?,? (?:and |or )?(%s)(?:ern)?,? (?:and|or) (%s)(?:ern)?\b' % (D, D, D), re.I)
SPLIT = re.compile(r'\s*(?:;| -- |--|: |, (?:while|but|whereas|and|or|though|although|yet|so|where|until|with)\b|,|'
                   r' while | but | whereas | or you can | or continue )\s*', re.I)

WATERFALL = re.compile(r'\b(water-? ?falls?|cataracts?|cascad\w+)\b', re.I)
CHASM = re.compile(r'\b(chasm|ravine|gorge|crevasse|abyss|rift|fissure|canyon|gully|cleft|bottomless)\b', re.I)
SHEER = re.compile(
    r"\b(sheer(?! (?:size|terror|volume|number))|vertical\w*|precipi\w+|cliffs?|cliff-?(?:face|side|wall)s?|rock-? ?faces?|mountain faces?|escarpment|"
    r"overhang\w*|straight up|unclimbable|(?:rock|rocky|stone|mountain|mountainous|canyon|valley|ravine|granite) walls?|"
    r"walls? of (?:rock|stone|grey stone|granite|mountainous rock|the mountain\w*)|"
    r"(?:high|steep|sheer|smooth|blackened|big stone|huge stone|southern|northern|eastern|western|north|south) walls?|"
    r"crags?|bluffs?|barrier)\b", re.I)
RUIN = re.compile(r'\b(ruin\w*|remnant|ancient stones|fallen wall|broken and fallen|tower wall|hut|built|'
                  r"construction|vegetation|wall of pines|wall's|marble|plaque|thatched)\b", re.I)
DROP = re.compile(r'\b(drops? (?:off|away)|(?:sheer|vertical|steep|precipitous|immediate|long|complete) (?:drop|fall)|'
                  r'drop of|fall of (?:several|many|a) |land drops|edge drops|long fall|to (?:your|their|his|one\'s) '
                  r'death|hundreds? of (?:feet|yards|metres|meters) below|far,? far below|far below)\b', re.I)
STEEP = re.compile(r'\b(steep\w*|sharply|abrupt\w*|rapidly|precarious|sharp angle|severe|too (?:rough|high|dangerous) '
                   r'to|suddenly)\b', re.I)
GENTLE = re.compile(r'\b(gentl\w+|gradual\w*|slight\w*|slowly|steadily|easy|easily|a little|a bit|imperceptibly|'
                    r'pleasant|not (?:as |so |too |very )?(?:steep|great|high|hard)|isn\'t (?:as |so |too |very )?'
                    r'(?:steep|high)|more gently|shallow\w*)\b', re.I)
SLOPE = re.compile(r'\b(slop\w+|inclines?|climb\w*|ascend\w*|ascent|descend\w*|descent|uphill|'
                   r'downhill|upwards?|downwards?|leads? (?:back )?(?:up|down)|go(?:es)? (?:up|down)|mountain-? ?sides?|'
                   r'hillsides?|falls? away|dips?|tilts?|scramble\w*|heads? (?:up|down)|'
                   r'(?:trail|path|road|ground|land|terrain|track|way|valley|it) (?:\w+ )?(?:rise[sn]?|rising|falls?))\b', re.I)
SLOPE_WORD = re.compile(r'\b(slop\w+|inclines?|mountain-? ?sides?|hillsides?|climb\w*|ascent|descent)\b', re.I)
SCREE = re.compile(r'\b(scree|loose (?:rocks?|stones?|gravel|boulders)|gravel\w*|rubble\w*|rock-? ?slides?|rockfall|'
                   r'landslide|avalanche|debris|fallen (?:rocks?|stones)|talus|shale|unstable slope)\b', re.I)
LEDGE = re.compile(r'\b(ledges?|shelf|terrace)\b', re.I)
HIGH = re.compile(r'\b(mountains?|peaks?|hills?|ridges?|summits?|foothills?|mountain-? ?tops?|range|spur|hithaeglir|'
                  r'promontory|glacier)\b', re.I)
LOW = re.compile(r'\b(valleys?|vale|plains?|lowlands?|dell|flatlands?|depression|pit|basin|hollow)\b', re.I)
WATER = re.compile(r'\b(rivers?|streams?|lake|creek|brook|pool|rapids|shore|bruinen|tributary|spring|waters?|ford)\b',
                   re.I)
WOODED = re.compile(r'\b(forests?|woods?|trees|pines?|thicket|vegetation|undergrowth|bushes|brambles|thorn\w*)\b', re.I)
BLOCKED = re.compile(
    r"\b(block\w*|impassable|impossible|prevent\w*|no way|cannot|can't|unclimbable|inaccessible|impenetrable|seal\w*|"
    r"stops? you|dead-? ?end|too (?:steep|rough|high|dangerous|large)|folly|not be a wise|keeps? you from|"
    r"inconceivable|squelch|no hope|not (?:a )?good idea)\b", re.I)
LEVEL = re.compile(r'\b(flat|level|plains?|steppes|continues?|leads?|runs?|stretch\w*|winds?|path|trail|road)\b', re.I)
UP = re.compile(r"\b(rise[sn]?|rising|rose|tower\w*|loom\w*|above|overhead|climb\w*(?! (?:back )?down)|ascend\w*|"
                r"ascent|up|upwards?|higher|uphill|skyward|overhang\w*|walls?|foot of|base of|under the|beneath the|"
                r"reaching towards|stands? over|scale|scramble up)\b", re.I)
DOWN = re.compile(r"\b(drop\w*|falls?|falling|fell|descend\w*|descent|down|downwards?|below|lower|plunge\w*|edge|brink|"
                  r"overlook\w*|dips?|sinks?|depths?|bottom|climb\w*(?: back)? down|death)\b", re.I)
TALL = re.compile(r'\b(tall|high|huge|immense|towering|mighty|daunting|sky-? ?high|dizzying\w*|massive|great|majestic|'
                  r'stately|enormous|vast)\b', re.I)
SMALL = re.compile(r'\b(small|low|short|shallow|little)\b', re.I)
MEASURE = re.compile(r'\b((?:about |at least |over |several |many )?(?:\w+ )?(?:hundreds?|thousands?|ten|fifteen|twenty|'
                     r'thirty|fifty|\d+) (?:of )?(?:feet|foot|yards|metres|meters))\b', re.I)
ROCK = re.compile(r'\b(granite|shale|slate|chalk\w*|limestone|ice|red-?brown|ruddy|russet|red-orange|grey stone|'
                  r'dark stone|darkly coloured stone|black\w* (?:rock|stone|walls)|smooth rock|snow and ice)\b', re.I)
ENDS = re.compile(r'\b(cliffs? (?:ends?|abruptly end)|cliffs? are no more|cliffs? isn\'t so high|cliffs give way)\b', re.I)
UPWAY = re.compile(r'\b(up|upwards?|above|ascend\w*|ascent|top|summit|peak|higher)\b', re.I)
DOWNWAY = re.compile(r'\b(down|downwards?|below|descend\w*|descent|bottom|beneath|lower)\b', re.I)
MOVE = re.compile(r'\b(climb\w*|scramble\w*|slop\w+|steep\w*|cliff\w*|ledge|path|trail|way|scale|descend\w*|ascend\w*|'
                  r'fall\w*|drop\w*|go|reach)\b', re.I)

RANK = ['waterfall', 'chasm', 'sheer_cliff', 'steep_slope', 'scree', 'gentle_slope', 'slope', 'ledge', 'high_ground',
        'low_ground', 'water', 'wooded', 'blocked_other', 'open_level']
FAMILY = {'waterfall': 'sheer', 'chasm': 'sheer', 'sheer_cliff': 'sheer', 'steep_slope': 'steep', 'scree': 'steep',
          'gentle_slope': 'gentle', 'slope': 'slope', 'ledge': 'ledge', 'high_ground': 'ground',
          'low_ground': 'ground', 'water': 'flat', 'wooded': 'flat', 'blocked_other': 'blocked', 'open_level': 'flat'}
SLOPES = ('steep_slope', 'gentle_slope', 'slope', 'scree')
SHEERS = ('sheer_cliff', 'chasm', 'waterfall')


def fold(text):
    text = re.sub(r'(\w)- (\w)', r'\1\2', ' '.join(text.split()))      # "dir- ection": the line's hyphen
    return text


def sentences(desc):
    return [s for s in re.split(r'(?<=[.!?])\s+', fold(desc)) if s]


def gentle_near(text):
    """A gentle word within four words of the slope it grades ("slopes gently upward", "a gentle climb")."""
    words = re.findall(r"[\w'-]+", text)
    gentle = [n for n, w in enumerate(words) if GENTLE.fullmatch(w) or w.lower() in ('little', 'bit')]
    slope = [n for n, w in enumerate(words) if SLOPE_WORD.fullmatch(w) or re.fullmatch(
        r'slop\w+|rise[sn]?|rising|climb\w*|ascend\w*|descend\w*|upwards?|downwards?|up|down|heads?|bends?|steep|great', w, re.I)]
    return any(abs(g - k) <= 4 for g in gentle for k in slope)


def classify(text):
    """What a piece of text says stands there: {kind, sense, grade, scree, blocked, height, rock, climbable}."""
    sheer = SHEER.search(text) and not RUIN.search(text) and not ENDS.search(text)
    drop = DROP.search(text)
    ups, downs = len(UP.findall(text)), len(DOWN.findall(text))
    sense = 'up' if ups > downs else 'down' if downs > ups else ''
    kind, grade = None, ''
    easy = re.search(r"not (?:as |so )steep|isn't so high|easy to scale|climbable|fairly easy|can climb up to its top",
                     text, re.I)
    if WATERFALL.search(text):
        kind = 'waterfall'
    elif CHASM.search(text) and not (sheer and ups > downs):
        kind = 'chasm'
    elif sheer and not easy:
        kind, grade = 'sheer_cliff', 'sheer'
    elif drop:
        kind, grade, sense = 'sheer_cliff', 'sheer', 'down'
    elif STEEP.search(text) and (SLOPE.search(text) or HIGH.search(text) or re.search(r'\b(bank|sides?|path|trail|way)\b', text, re.I)):
        kind, grade = 'steep_slope', 'steep'
    elif sheer and easy:
        kind, grade = 'steep_slope', 'steep'
    elif gentle_near(text):
        kind, grade = 'gentle_slope', 'gentle'
    elif SCREE.search(text):
        kind = 'scree'
    elif SLOPE.search(text):
        kind = 'slope'
    elif LEDGE.search(text):
        kind = 'ledge'
    elif HIGH.search(text):
        kind = 'high_ground'
        sense = sense or 'up'
    elif LOW.search(text):
        kind = 'low_ground'
    elif WATER.search(text):
        kind = 'water'
    elif WOODED.search(text):
        kind = 'wooded'
    elif BLOCKED.search(text):
        kind = 'blocked_other'
    elif LEVEL.search(text):
        kind = 'open_level'
    scree = bool(SCREE.search(text))
    if scree and kind in ('steep_slope', 'gentle_slope', 'slope'):
        kind = 'scree'
    if kind == 'chasm':
        sense = ''                     # a chasm lies between: neither room is the upper one
    if kind in ('open_level', 'water', 'wooded', 'blocked_other'):
        sense = ''
    measure = MEASURE.search(text)
    height = measure.group(1) if measure else 'high' if TALL.search(text) else 'low' if SMALL.search(text) else ''
    rock = ROCK.search(text)
    return {'kind': kind, 'sense': sense, 'grade': grade, 'scree': scree, 'blocked': bool(BLOCKED.search(text)),
            'height': height if kind in SHEERS + ('steep_slope',) else '', 'rock': rock.group(1).lower() if rock else '',
            'climbable': bool(easy)}


def directions(part, sentence_dirs):
    """The compass sides a clause speaks of: (set of letters, how: 'named' | 'all' | 'both' | 'flipped', diagonal)."""
    text = part
    found, how, diagonal = set(), 'named', False
    for m in OF_NOUN.finditer(text):
        lead = (m.group(1) or '').strip().lower()
        d = m.group(2)[0].lower()
        if lead in ('just', 'having come', 'directly', 'immediately') and m.start() > 0 or lead == 'having come':
            found.add(OPP[d])
            how = 'flipped'
        elif m.start() < 3:
            found.add(d)
    text = OF_NOUN.sub(' ', text)
    text = AXIS.sub(lambda m: ' ' if OPP[m.group(1)[0].lower()] == m.group(2)[0].lower() else m.group(0), text)
    for m in COMPOUND.finditer(text):
        found.update((m.group(1)[0].lower(), m.group(2)[0].lower()))
        diagonal = True
    text = COMPOUND.sub(' ', text)
    save = {m.group(1)[0].lower() for m in SAVE.finditer(text)}
    if OTHERS.search(text):
        return set('nesw') - sentence_dirs, 'all', False
    if ALL.search(text) or (save and re.search(r'\b(all|every|any)\b', text, re.I)):
        return set('nesw') - save, 'all', False
    for m in SINGLE.finditer(SAVE.sub(' ', text)):
        found.add(m.group(1)[0].lower())
    if not found and BOTH.search(text):
        return set('nesw'), 'both', False
    return found, how, diagonal


AND = re.compile(r' and (?!(?:to |in |on |from )?(?:the |your )?(?:%s)\b)' % D, re.I)


def and_split(part):
    """A clause cut at an "and" that joins two things on two sides ("a gorge to the north and a looming mountainside
    to the south"), never inside a list of directions ("north and west")."""
    for m in AND.finditer(part):
        left, right = part[:m.start()], part[m.end():]
        if SINGLE.search(left) and SINGLE.search(right) and len(right.split()) >= 3 \
                and not ALL.search(part) and SINGLE.search(left).group(1).lower() != SINGLE.search(right).group(1).lower():
            return [left] + and_split(right)
    return [part]


def read_text(room):
    """The room's own words, clause by clause: ({direction: [claim]}, [room-wide claims]). A claim is classify()'s
    dict with `quote` (the whole sentence), `how` and `far`. Directions: n e s w, and u d for the ways up and down."""
    exits = set(rr.exit_dirs(room))
    sides, selfs = collections.defaultdict(list), []
    name = classify(room['name'])
    if name['kind'] in SHEERS + SLOPES + ('ledge',):
        selfs.append(dict(name, quote='(the name) ' + room['name'], how='name', far=False))
    for sentence in sentences(room['desc']):
        text = LIST.sub(lambda m: '%s and %s and %s' % m.groups(), sentence)
        parts = [q for p in SPLIT.split(text) if p and p.strip() for q in and_split(p)]
        groups, seen = [], set()
        for part in parts:
            dirs, how, diagonal = directions(part, seen)
            seen |= dirs if how != 'all' else set()
            lone = re.fullmatch(r'(?:(?:and|or|both|in|on|to|the|your|side|you|of|here|far|just|due)\s*|%s(?:ern|ward|wards)?\s*)+' % D, part.strip(), re.I)
            if dirs and groups and groups[-1]['bare']:
                groups[-1]['dirs'] |= dirs                       # "To the south," + what stands there
                groups[-1]['text'] += ', ' + part
                groups[-1]['bare'] = bool(lone)
            elif dirs:
                groups.append({'dirs': set(dirs), 'how': how, 'diagonal': diagonal, 'text': part, 'bare': bool(lone)})
            elif groups:
                if part.lower().startswith('where') and re.search(r'\b(?:but|save|except)\b', groups[-1]['text'], re.I):
                    kept = {m.group(1)[0].lower() for m in SAVE.finditer(groups[-1]['text'])}
                    groups.append({'dirs': kept, 'how': 'named', 'diagonal': False, 'text': part, 'bare': False})
                else:
                    groups[-1]['text'] += ', ' + part
                    groups[-1]['bare'] = False
            else:
                groups.append({'dirs': set(), 'how': 'self', 'diagonal': False, 'text': part, 'bare': False})
        if groups and not groups[0]['dirs'] and len(groups) > 1 and len(groups[0]['text'].split()) < 5:
            groups[1]['text'] = groups[0]['text'] + ', ' + groups[1]['text']      # a short lead-in
            groups = groups[1:]
        for group in groups:
            claim = classify(group['text'])
            if not claim['kind']:
                continue
            claim.update(quote=sentence, how=group['how'], far=bool(FAR.search(group['text'])),
                         diagonal=group['diagonal'])
            if not group['dirs']:
                if claim['kind'] in SHEERS + ('steep_slope', 'gentle_slope', 'scree', 'ledge') \
                        or claim['kind'] == 'slope' and SLOPE_WORD.search(group['text']):
                    selfs.append(claim)
                    for d, way, word in (('u', UPWAY, 'up'), ('d', DOWNWAY, 'down')):
                        if d in exits and way.search(group['text']) and MOVE.search(group['text']):
                            sides[d].append(dict(claim, how='way', sense=claim['sense'] or word))
                continue
            for d in sorted(group['dirs']):
                if group['how'] in ('all', 'both') and d in exits:
                    continue                 # "walls on all sides": not across the ways out
                sides[d].append(dict(claim))
    return sides, selfs


# ------------------------------------------------------------------ the room reading's rows

VALUE_UP = re.compile(r'\b(above|rises?|rising|up|upward|loom\w*|tower\w*|overhead|ascend\w*|climb\w*)\b', re.I)
VALUE_DOWN = re.compile(r'\b(below|falls?|falling|descend\w*|down|drop\w*|sink\w*)\b', re.I)
ROW_KIND = {'cliff': 'sheer_cliff', 'drop': 'sheer_cliff', 'slope': 'slope', 'rises_toward': 'slope',
            'falls_toward': 'slope', 'ledge': 'ledge', 'blocked': 'blocked_other'}
RISE_KIND = {'cliff': 'sheer_cliff', 'steep': 'steep_slope', 'great': 'steep_slope', 'storey': 'steep_slope',
             'slight': 'gentle_slope', 'moderate': 'slope', 'step': 'slope', 'none': 'open_level'}


def quote_of(room, evidence):
    """The whole sentence of the room's text a reading's short quote comes from."""
    folded = [(s, ' '.join(s.lower().split())) for s in sentences(room['desc'])]
    whole = ' '.join(room['desc'].lower().split())
    for e in evidence:
        if not isinstance(e, str) or e.split(':')[0] in ('flag', 'terrain', 'exit', 'door', 'near', 'src'):
            continue
        want = ' '.join(fold(e).lower().split())
        for s, low in folded:
            if want in low:
                return s
        want = ' '.join(e.lower().split())
        at = whole.find(want)
        if at >= 0:                              # a quote across two sentences: the one it starts in
            run = 0
            for s, low in folded:
                run += len(low) + 1
                if at < run:
                    return s
        return e
    return ''


def quoted_dirs(quote):
    """The directions the quoted sentence itself names (a reading's direction that is not among them is the
    reader's own conclusion from the exits or the neighbours, whatever basis it wrote)."""
    dirs, how, _ = directions(quote, set())
    dirs = set(dirs)
    if how in ('all', 'both') or ALL.search(quote) or BOTH.search(quote):
        dirs |= set('nesw')
    if UPWAY.search(quote) or re.search(r'\bclimb\w*(?! (?:back )?down)', quote, re.I):
        dirs.add('u')
    if DOWNWAY.search(quote) or DROP.search(quote):
        dirs.add('d')
    return dirs


def value_dirs(value):
    words = []
    if isinstance(value, dict):
        words = [str(value.get(k) or '') for k in ('toward', 'bearing', 'where', 'side')]
    elif isinstance(value, list):
        words = [str(v) for v in value]
    else:
        words = [str(value)]
    text = ' '.join(words).replace('_', ' ')
    dirs = set()
    for m in COMPOUND.finditer(text):
        dirs.update((m.group(1)[0].lower(), m.group(2)[0].lower()))
    text = COMPOUND.sub(' ', text)
    for m in SINGLE.finditer(text):
        dirs.add(m.group(1)[0].lower())
    for m in re.finditer(r'\b(up|down)\b', text):
        dirs.add(m.group(1)[0])
    if re.search(r'\b(all sides|both sides|every side|all around|surround)', text, re.I):
        dirs.add('*')
    return dirs, text


def read_reading(room, reading):
    """The reading's rows that speak of a side: ({direction: [claim]}, [room-wide claims], facts). A claim as
    read_text()'s, with `basis` and `row` (the reading's field)."""
    sides, selfs = collections.defaultdict(list), []
    facts = {'cliff_height': '', 'cliff_material': '', 'climb_needed': '', 'landform': '', 'elevation': ''}
    exits = set(rr.exit_dirs(room))
    for name in ('landform', 'elevation'):
        f = (reading.get('verdicts') or {}).get(name)
        if rr.is_feature(f):
            facts[name] = '%s (%s)' % (f[0], f[1])
    rows = reading.get('features') if isinstance(reading.get('features'), list) else []
    for row in rows:
        if not rr.is_row(row):
            continue
        group, name, value, basis, evidence = row[0], row[1], row[2], row[3], row[4:]
        if group == 'relief' and name in ('cliff_height', 'cliff_material', 'climb_needed'):
            facts[name] = '%s (%s)' % (value if not isinstance(value, (dict, list)) else json.dumps(value), basis)
            continue
        keep = (group == 'relief' and name in ROW_KIND) or (group == 'position' and name == 'landmark') \
            or (group == 'hazard' and name == 'danger') or (group == 'water' and name == 'where')
        if not keep:
            continue
        dirs, text = value_dirs(value)
        said = text if not isinstance(value, dict) else ' '.join(str(v) for v in value.values() if isinstance(v, str))
        claim = classify(said)
        far = isinstance(value, dict) and bool(value.get('far'))
        if group == 'hazard':
            if 'fall' not in str(value.get('what') if isinstance(value, dict) else value).lower():
                continue
            told = classify(quote_of(room, evidence))
            claim.update(kind=told['kind'] if told['kind'] in SHEERS + ('scree',) else 'steep_slope', sense='down',
                         grade='sheer' if told['kind'] in SHEERS else 'steep')
            basis = basis if basis in ('context', 'guess') else 'implied'
        elif group == 'water':
            claim.update(kind='water', sense='')
        elif group == 'position':
            if claim['kind'] not in SHEERS + SLOPES + ('high_ground', 'low_ground', 'ledge'):
                continue
        else:
            default = ROW_KIND[name]
            if name == 'drop':
                claim.update(kind=claim['kind'] if claim['kind'] in ('chasm', 'waterfall') else 'sheer_cliff',
                             sense='down', grade='sheer')
            elif name == 'cliff':
                if claim['kind'] not in SHEERS + ('steep_slope', 'scree'):
                    claim.update(kind='sheer_cliff' if not HIGH.search(said) else 'high_ground', grade='sheer')
            elif name in ('rises_toward', 'falls_toward'):
                claim.update(kind='slope', sense='up' if name == 'rises_toward' else 'down')
            elif name == 'blocked':
                if not claim['kind'] or claim['kind'] in ('open_level',):
                    claim['kind'] = 'blocked_other'
                claim['blocked'] = True
            elif not claim['kind'] or FAMILY.get(claim['kind']) in ('flat', 'ground', 'blocked'):
                claim['kind'] = default
        if not claim['sense'] and claim['kind'] not in ('water', 'wooded', 'blocked_other', 'open_level'):
            claim['sense'] = 'up' if VALUE_UP.search(said) else 'down' if VALUE_DOWN.search(said) else ''
        quote = quote_of(room, evidence)
        claim.update(quote=quote, how='reading', far=far, basis=basis, row='%s.%s' % (group, name),
                     value=said[:60], diagonal=False, softened=False)
        if group == 'relief' and name in ('cliff', 'drop') and claim['kind'] == 'sheer_cliff' and quote:
            # The reader's `cliff` and `drop` rows also hold steep banks and slopes: the sentence decides.
            sentence = classify(quote)
            if sentence['kind'] in ('steep_slope', 'scree', 'gentle_slope', 'slope') and not SHEER.search(said):
                claim.update(kind=sentence['kind'], grade=sentence['grade'], softened=True)
        if (name in ('rises_toward', 'falls_toward') or (name == 'slope')) and quote:
            grade = classify(quote)                    # the row gives the way, the sentence the grade
            if name != 'slope' and grade['kind'] in ('steep_slope', 'gentle_slope', 'scree') and len(dirs - {'*'}) <= 1 \
                    and len(directions(quote, set())[0]) <= 1:
                claim.update(kind=grade['kind'], grade=grade['grade'])
        if dirs == {'*'} or not dirs:
            if claim['kind'] in SHEERS + SLOPES + ('ledge',):
                selfs.append(claim)
            continue
        in_quote = quoted_dirs(quote)
        for d in sorted(dirs - {'*'}):
            if d in 'ud' and d not in exits:
                selfs.append(claim)
                continue
            sides[d].append(dict(claim, inferred=d not in in_quote))
    for word, features in (reading.get('exits') or {}).items():
        d = LETTER.get(word)
        if d is None or not isinstance(features, dict):
            continue
        rise, vertical, kind = (features.get(k) for k in ('rise', 'vertical', 'kind'))
        if not rr.is_feature(rise) and not (rr.is_feature(vertical) and vertical[0] in ('up', 'down')) \
                and not (rr.is_feature(kind) and kind[0] in ('climb', 'scramble', 'drop')):
            continue
        claim = classify('')
        source = rise if rr.is_feature(rise) else vertical if rr.is_feature(vertical) else kind
        claim['kind'] = RISE_KIND.get(rise[0], 'slope') if rr.is_feature(rise) else 'slope'
        if rr.is_feature(kind) and kind[0] == 'drop':
            claim['kind'] = 'sheer_cliff'
        claim['grade'] = {'sheer_cliff': 'sheer', 'steep_slope': 'steep', 'gentle_slope': 'gentle'}.get(claim['kind'], '')
        claim['sense'] = vertical[0] if rr.is_feature(vertical) and vertical[0] in ('up', 'down') else \
            {'u': 'up', 'd': 'down'}.get(d, '')
        claim['climbable'] = rr.is_feature(kind) and kind[0] in ('climb', 'scramble')
        quote = quote_of(room, source[2:])
        if quote:
            more = classify(quote)
            claim['scree'] = more['scree']
        claim.update(quote=quote, how='reading-exit', far=False, basis=source[1], diagonal=False,
                     inferred=(d not in quoted_dirs(quote)) if d in STEP else not quote,
                     row='exits.%s' % word, value='%s %s %s' % (kind[0] if rr.is_feature(kind) else '',
                                                               vertical[0] if rr.is_feature(vertical) else '',
                                                               rise[0] if rr.is_feature(rise) else ''))
        sides[d].append(claim)
    return sides, selfs, facts


def strong(claim):
    """Whether a claim counts as what the TEXT says: the rule reader's directional clauses, the reading's stated and
    implied rows. Not: a far sight, a diagonal, the reading's context and guesses."""
    if claim.get('far'):
        return False
    if claim['how'] in ('reading', 'reading-exit'):
        return claim.get('basis') in ('stated', 'implied') and not claim.get('inferred')
    return True


def label(claim):
    if claim is None:
        return 'silent'
    return claim['kind'] + ('_' + claim['sense'] if claim['sense'] and claim['kind'] not in
                            ('water', 'wooded', 'blocked_other', 'open_level', 'chasm', 'waterfall', 'ledge') else '')


def best(claims):
    """The claim that stands for a side: strong before weak, then the vocabulary's order (the sharper statement),
    then one with a sense, then a named direction before "all sides"."""
    if not claims:
        return None

    def key(c):
        return (not strong(c), RANK.index(c['kind']), not c['sense'], c['how'] in ('all', 'both'), c.get('diagonal', False))
    return sorted(claims, key=key)[0]


def flipped(claim):
    turned = dict(claim)
    turned['sense'] = {'up': 'down', 'down': 'up'}.get(claim['sense'], '')
    if claim['kind'] == 'high_ground':
        turned['kind'] = 'low_ground'
    elif claim['kind'] == 'low_ground':
        turned['kind'] = 'high_ground'
    return turned


# ------------------------------------------------------------------ the land and what is drawn

class Land:
    def __init__(self, folder):
        with open(os.path.join(folder, 'world.json'), encoding='utf-8') as f:
            world = json.load(f)
        h = world['height']
        with open(os.path.join(folder, h['file']), 'rb') as f:
            raw = zlib.decompress(f.read())
        self.width, self.rows, self.per = h['width'], h['height'], h['texels_per_room']
        self.values = struct.unpack('<%de' % (self.width * self.rows), raw)
        self.west, self.north = world['box']['west'], world['box']['north']

    def at(self, x, y):
        i, j = (x - self.west) * self.per, (self.north - y) * self.per
        cells = [self.values[jj * self.width + ii] for jj in range(j, j + self.per) for ii in range(i, i + self.per)
                 if 0 <= jj < self.rows and 0 <= ii < self.width]
        return sum(cells) / len(cells) if cells else float('nan')


def face_kind(row):
    what, height = row['what'], row['height']
    if what == 'face between rooms':
        return 'cliff' if height > CLIFF_LOOK else 'crag'
    if what == 'face against the land':
        return 'land_cliff' if height > CLIFF_LOOK else 'land_crag'
    return {'step along a ground exit': 'walked_slope', 'face a ledge climbs': 'ledge',
            'face a way up or down climbs': 'climb_face', 'plinth': 'plinth'}[what]


FACES_DRAWN = ('cliff', 'crag', 'land_cliff', 'land_crag')

PLACES = [      # (name, west, east, south, north); the first box a cell lies in
    ('the lake row', 449, 455, -54, -51),
    ('the river row (On a River)', 431, 440, -54, -50),
    ('the High Pass trail', 441, 448, -53, -50),
    ('the slag pits above NOC', 455, 461, -58, -54),
    ('the trail through the mountains', 447, 466, -56, -52),
    ('the plateau', 431, 438, -49, -41),
    ('the Angmarian Trail and the valleys', 439, 453, -50, -44),
    ('the top of the Misty Mountains', 439, 464, -43, -33),
    ('the mountainsides', 440, 461, -69, -57),
    ('the eastern slopes and the vale edge', 454, 472, -69, -44),
    ('the trail to the Misty Mountains (the tributary)', 413, 431, -61, -51),
    ('the valleys and the Burned Hills', 420, 439, -73, -55),
    ('the cliffs west (the Ettenmoors)', 389, 412, -66, -53),
    ('the northern hills (the Ettenmoors)', 389, 430, -52, -33),
]
PANELS = {'04': 101262, '06': 8107, '56': 8107, '26': 8489, '62': 8489, '42': 8082, '57': 8082, '43': 8209,
          '46': 8462, '48': 8462, '63': 8259, '66': 8283, '67': 8283, '68': 8283}
PANEL_REACH = {'04': 6, '06': 8, '56': 6, '26': 3, '62': 2, '42': 4, '57': 5, '43': 4, '46': 3, '48': 3, '63': 2,
               '66': 2, '67': 2, '68': 3}


TYPE_NAMES = {
    'a1': '(a) a face is drawn; the texts name a slope or a climbing way on that side',
    'a0': '(a, close) a face is drawn; the texts name a slope too steep to climb',
    'a2': '(a, weak) a face is drawn; a room says of itself that it is a slope, the side unnamed',
    'b1': '(b) the texts name a sheer face, a drop or a chasm; nothing is drawn (under 2.56)',
    'b2': '(b) the texts name a sheer face, a drop or a chasm; a ramp or the land\'s own slope is drawn',
    'b3': '(b, not a side fact) a cliff is named the way an exit leads; level ground or a walked slope is drawn',
    'c': '(c) a face is drawn; no text names the side or the room as rock',
    'cs': '(c, backed) a face is drawn; the side unnamed, a room says it lies among, under or on cliffs',
    'd': '(d) the kind differs (chasm, waterfall, ledge, scree)',
    'e': '(e) the heights stand against the way the text says the side goes'}

# Read by hand (2026-10-02, every a1 and b1 side): the rule reader's and the reading's mistakes among them.
HAND = {
    (7775, 's'): 'wrong: a far view ("in the distance"), not this side',
    (22559, 'e'): 'wrong: the incline west of the room across is its way UP, not this side',
    (118551, 'e'): 'wrong: "southeasterly" is where the ridge leads',
    (7846, 'e'): 'wrong: "they rise high into the mist" is the mountains beyond; no grade is said',
    (116255, 'e'): 'wrong: the high ridge the trail turns to avoid IS the face; the climb is the trail\'s',
    (7538, 'n'): 'wrong: plains "interrupted by skyhigh cliffs" somewhere north and south',
    (7702, 's'): 'wrong: the cliffs the trail room names stand beyond the river',
    (8084, 's'): 'wrong kind: "a looming mountainside", no sheer face is said',
    (8085, 's'): 'wrong side: the sentence is about the ridge north and the canyon west',
    (8442, 'e'): 'wrong: the cliffs line the path north-west and south-east',
}


def place_of(at):
    for name, west, east, south, north in PLACES:
        if west <= at[0] <= east and south <= at[1] <= north:
            return name
    return 'elsewhere in the block'


# ------------------------------------------------------------------ the join

def load_relief(args):
    if args.relief:
        with open(args.relief, encoding='utf-8') as f:
            return json.load(f)
    shown = subprocess.run(['git', 'show', '%s:data/world/relief.json' % args.relief_ref], cwd=ROOT,
                           capture_output=True, text=True)
    if shown.returncode != 0:
        sys.exit('no relief.json: give --relief=FILE (git show %s failed)' % args.relief_ref)
    return json.loads(shown.stdout)


def study(args):
    mm = rr.load(args.map)
    keys, index = rr.by_key(mm)
    with open(os.path.join(ROOT, 'data', 'world', 'pandora_match.json'), encoding='utf-8') as f:
        mask = json.load(f)['areas'][args.area]['mask']
    block = [index[k] for k in mask if k in index]
    outdoor = [i for i in block if rr.outdoor(mm[i])]
    readings = {}
    for path, _, line in rr.read_lines([rr.READINGS]):
        if path.endswith('pilot.jsonl'):
            continue
        r = json.loads(line)
        if r['key'] in index and r.get('text_hash') == rr.text_hash(mm, index[r['key']]):
            readings[index[r['key']]] = r
    relief = load_relief(args)
    main = {index[k]: v for k, v in relief['rooms'].items() if k in index}
    climbs = {frozenset((index[c['upper']], index[c['lower']])): c for c in relief['climbs']
              if c['upper'] in index and c['lower'] in index}
    land = Land(args.land)
    with open(args.faces, encoding='utf-8') as f:
        faces = json.load(f)
    pair_rows, land_rows = {}, {}
    for row in faces['rows']:
        if row['other']:
            pair_rows[frozenset((int(row['room']), int(row['other'])))] = row
        else:
            land_rows[(int(row['room']), FACE_SIDE[row['side']])] = row
    cells = collections.defaultdict(list)
    for i, room in mm.items():
        if room['at'][2] == 0:
            cells[(room['at'][0], room['at'][1])].append(i)

    def height(i):
        return main[i]['height'] if i in main else land.at(mm[i]['at'][0], mm[i]['at'][1])

    # What each room says, both ways of reading.
    said = {}
    for i in set(outdoor) | {t for j in outdoor for d in rr.exit_dirs(mm[j]) for t in mm[j]['exs'][d] if t in mm} \
            | {j for i in outdoor for d in 'nesw' for j in cells.get((mm[i]['at'][0] + STEP[d][0], mm[i]['at'][1] + STEP[d][1]), [])}:
        if not rr.outdoor(mm[i]):
            continue
        t_sides, t_selfs = read_text(mm[i])
        r_sides, r_selfs, facts = read_reading(mm[i], readings[i]) if i in readings else ({}, [], {})
        said[i] = {'text': t_sides, 'text_self': t_selfs, 'reading': r_sides, 'reading_self': r_selfs, 'facts': facts}

    def claims_toward(i, dirs):
        got = []
        for d in dirs:
            got += said[i]['text'].get(d, []) + said[i]['reading'].get(d, [])
        return got

    rows = []
    for i in sorted(outdoor, key=lambda j: (mm[j]['at'][0], -mm[j]['at'][1], j)):
        room = mm[i]
        x, y, z = room['at']
        exits = rr.exit_dirs(room)
        on_land = i in main and z == 0
        for d in 'neswud':
            target = next((t for t in room['exs'].get(d, []) if t in mm and t != i), None) if d in exits else None
            beside = None
            if d in STEP:
                there = [j for j in cells.get((x + STEP[d][0], y + STEP[d][1]), []) if j != i]
                beside = next((j for j in there if j in main), there[0] if there else None)
            elif target is None:
                continue
            units = []
            if target is not None:
                units.append(('exit', target))
            if d in STEP and (beside != target or beside is None and target is None):
                if beside is not None or target is None:
                    units.append(('beside', beside))
            for via, other in units:
                row = {'room': i, 'dir': d, 'via': via, 'other': other, 'place': place_of(room['at']), 'on_land': on_land}
                side_by_side = other is not None and mm[other]['at'][2] == 0 and z == 0 and \
                    abs(mm[other]['at'][0] - x) + abs(mm[other]['at'][1] - y) == 1
                own = height(i)
                far = height(other) if other is not None else land.at(x + STEP[d][0], y + STEP[d][1])
                row['h_own'], row['h_other'], row['diff'] = own, far, far - own
                # What is drawn.
                face = pair_rows.get(frozenset((i, other))) if other is not None else land_rows.get((i, d))
                if not on_land:
                    drawn, drawn_h = 'in_a_space', 0.0
                elif face is not None:
                    drawn, drawn_h = face_kind(face), face['height']
                elif other is None:
                    drawn, drawn_h = 'land', abs(row['diff'])
                elif other not in main or not rr.outdoor(mm[other]):
                    drawn, drawn_h = 'other_room', 0.0
                elif not side_by_side:
                    drawn, drawn_h = ('climb_unplaced' if frozenset((i, other)) in climbs else 'way_elsewhere'), abs(row['diff'])
                elif via == 'exit' or i in [t for dd in rr.exit_dirs(mm[other]) for t in mm[other]['exs'][dd]]:
                    drawn, drawn_h = ('climb_unplaced' if d in 'ud' and frozenset((i, other)) in climbs else 'level'), abs(row['diff'])
                else:
                    drawn, drawn_h = ('ramp' if abs(row['diff']) > ROW_LEAST else 'level'), abs(row['diff'])
                row['drawn'], row['drawn_h'] = drawn, drawn_h
                row['joined'] = via == 'exit' or (other is not None and i in [t for dd in rr.exit_dirs(mm[other]) for t in mm[other]['exs'][dd]])
                row['side_by_side'] = side_by_side
                # What the texts say: this room toward the side, the other room back.
                mine = claims_toward(i, [d] + ([dd for dd in exits if other in room['exs'][dd] and dd != d] if other is not None else []))
                theirs = []
                if other is not None and other in said:
                    back = {dd for dd in rr.exit_dirs(mm[other]) if i in mm[other]['exs'][dd]}
                    if side_by_side:
                        back.add(next(dd for dd in STEP if (mm[other]['at'][0] + STEP[dd][0], mm[other]['at'][1] + STEP[dd][1]) == (x, y)))
                    theirs = [flipped(c) for c in claims_toward(other, sorted(back))]
                a, b = best(mine), best(theirs)
                row['a'], row['b'] = a, b
                row['mine'], row['theirs'] = mine, theirs
                both = [c for c in mine + theirs if strong(c)]
                side = best(mine + theirs)
                # A sheer face one room names stands, whatever the other calls the same side; a sense one gives
                # fills the other's.
                if side is not None and not side['sense']:
                    senses = collections.Counter(c['sense'] for c in both if c['sense'])
                    if senses:
                        side = dict(side, sense=senses.most_common(1)[0][0])
                row['side'] = side
                row['strength'] = 'silent' if side is None else 'text' if strong(side) else 'weak'
                row['self'] = best(said[i]['text_self'] + said[i]['reading_self'])
                row['other_self'] = best(said[other]['text_self'] + said[other]['reading_self']) if other in said else None
                state = ''
                hard = ('sheer', 'steep', 'gentle', 'slope')
                a_hard = best([c for c in mine if strong(c) and FAMILY[c['kind']] in hard])
                b_hard = best([c for c in theirs if strong(c) and FAMILY[c['kind']] in hard])
                if a_hard is not None and b_hard is not None:
                    fa, fb = FAMILY[a_hard['kind']], FAMILY[b_hard['kind']]
                    if a_hard['sense'] and b_hard['sense'] and a_hard['sense'] != b_hard['sense']:
                        state = 'sense_conflict'
                    elif {fa, fb} in ({'sheer', 'gentle'}, {'steep', 'gentle'}):
                        state = 'grade_conflict'
                    elif fa == fb:
                        state = 'agree'
                    else:
                        state = 'compatible'
                elif a_hard is not None or b_hard is not None:
                    state = 'one_speaks'
                row['state'] = state
                heights = [c['height'] for c in both if c['height'] and c['kind'] in SHEERS + ('steep_slope',)]
                measured = [h for h in heights if h not in ('high', 'low')]
                row['said_height'] = (measured or heights or [''])[0]
                row['said_rock'] = next((c['rock'] for c in both if c['rock']), '')
                facts = said[i]['facts']
                if facts.get('cliff_material') and side is not None and side['kind'] in SHEERS and not row['said_rock']:
                    row['said_rock'] = facts['cliff_material']
                row['unit'] = '|'.join(str(v) for v in sorted((i, other))) if other is not None else '%d|%s|land' % (i, d)
                rows.append(row)
    return {'mm': mm, 'keys': keys, 'index': index, 'block': block, 'outdoor': outdoor, 'readings': readings,
            'main': main, 'rows': rows, 'said': said, 'relief': relief, 'climbs': climbs, 'cells': cells, 'land': land,
            'faces': faces, 'height': height}


def judge(row):
    """The disagreement of a side, if any, as types joined by "+":
    a0 a face is drawn where the texts name a slope TOO STEEP TO CLIMB: close in kind (a wall for play), the look
       could be a rock slope rather than a plumb cliff;
    a1 a face is drawn where the texts name a slope or a climbing way on this side;
    a2 a face is drawn and a room says of ITSELF that it is a slope, the side unnamed (weak);
    b1 the texts name a sheer face, a drop or a chasm on a side no way crosses, and nothing is drawn (under 2.56);
    b2 ... and a ramp, or the land's own slope, is drawn;
    b3 the texts name a sheer face on a side a way crosses, drawn as a walked slope or level ground;
    c  a face is drawn and no text names the side or the room as rock;
    cs a face is drawn, no text names the SIDE, but a room says of itself that it lies among, under or on cliffs;
    d  the kind differs: a chasm, a waterfall, a ledge or scree where a plain cliff, a slope or nothing is drawn;
    e  the heights stand against the way the text says the side goes (over 2.56 apart, the direction named)."""
    drawn, side = row['drawn'], row['side']
    if drawn in ('in_a_space', 'other_room', 'way_elsewhere'):
        return ''
    kind = side['kind'] if side is not None and row['strength'] == 'text' else None
    sense = side['sense'] if kind else ''
    types = []
    face = drawn in FACES_DRAWN
    named = kind and side['how'] not in ('all', 'both') and not side.get('diagonal')
    if named and sense and abs(row['diff']) > ROW_LEAST and (sense == 'up') != (row['diff'] > 0) \
            and kind in ('sheer_cliff', 'steep_slope', 'gentle_slope', 'slope', 'scree'):
        types.append('e')
    if face:
        if kind is None or kind in ('high_ground', 'low_ground', 'water', 'wooded', 'blocked_other', 'open_level'):
            selfs = [c for c in (row['self'], row['other_self']) if c is not None and c['kind'] in SLOPES]
            sheer_self = [c for c in (row['self'], row['other_self']) if c is not None and c['kind'] in SHEERS]
            types.append('cs' if sheer_self else 'a2' if selfs else 'c')
        elif kind == 'steep_slope' and side.get('blocked'):
            types.append('a0')
        elif kind in SLOPES:
            types.append('a1')
            if kind == 'scree':
                types.append('d')
        elif kind in ('chasm', 'waterfall', 'ledge'):
            types.append('d')
    elif kind == 'sheer_cliff' or (kind == 'chasm' and not row['joined']):
        if row['joined']:
            if drawn in ('walked_slope', 'level'):
                types.append('b3')
        elif drawn == 'ramp' or (drawn == 'land' and row['drawn_h'] > ROW_LEAST):
            types.append('b2')
        elif drawn in ('level', 'land'):
            types.append('b1')
        if kind == 'chasm':
            types.append('d')
    elif kind == 'waterfall' and drawn in ('walked_slope', 'level', 'ramp', 'land'):
        types.append('d')
    elif kind == 'scree' and drawn in ('ledge', 'climb_face', 'ramp'):
        types.append('d')
    return '+'.join(types)


# ------------------------------------------------------------------ the tables

def pct(n, of):
    return '%d (%d%%)' % (n, round(100.0 * n / of)) if of else '0'


def table(head, lines):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    out += ['| ' + ' | '.join(str(c) for c in line) + ' |' for line in lines]
    return '\n'.join(out)


def coverage(data):
    mm, outdoor, readings, said = data['mm'], data['outdoor'], data['readings'], data['said']
    out = []
    by_area = collections.Counter()
    for i in outdoor:
        by_area[(rr.area_of(mm, i), readings[i]['reader']['prompt'] if i in readings else 'no reading')] += 1
    out.append(table(['MMapper area', 'prompt', 'outdoor rooms'], [(a, p, n) for (a, p), n in sorted(by_area.items())]))
    read = [i for i in outdoor if i in readings]
    # Per room: does the reading name a direction for the relief, and on what basis; does the rule reader.
    tally = collections.Counter()
    per_dir = collections.Counter()
    for i in outdoor:
        t = said[i]['text']
        text_dirs = {d for d, cs in t.items() if any(FAMILY[c['kind']] in ('sheer', 'steep', 'gentle', 'slope', 'ledge', 'ground') and not c['far'] for c in cs)}
        text_hard = {d for d, cs in t.items() if any(FAMILY[c['kind']] in ('sheer', 'steep', 'gentle', 'slope') and not c['far'] for c in cs)}
        tally['rooms'] += 1
        tally['rule: any side with relief'] += bool(text_dirs)
        tally['rule: a cliff, drop, slope or grade on a side'] += bool(text_hard)
        tally['rule: says of itself (slope, cliff, ledge)'] += bool(said[i]['text_self'])
        if i in readings:
            r = said[i]['reading']
            tally['read'] += 1
            row_claims = [(d, c) for d, cs in r.items() for c in cs if c['how'] == 'reading' and FAMILY[c['kind']] in ('sheer', 'steep', 'gentle', 'slope', 'ledge', 'ground') and not c['far']]
            exit_claims = [(d, c) for d, cs in r.items() for c in cs if c['how'] == 'reading-exit']
            tally['reading: a relief row naming a side, stated or implied'] += any(c['basis'] in ('stated', 'implied') for _, c in row_claims)
            tally['reading: a relief row naming a side, only context or guess'] += bool(row_claims) and not any(c['basis'] in ('stated', 'implied') for _, c in row_claims)
            tally['reading: an exit with a rise or a way up/down, stated or implied'] += any(c['basis'] in ('stated', 'implied') for _, c in exit_claims)
            tally['reading: an exit with a rise, only context or guess'] += bool(exit_claims) and not any(c['basis'] in ('stated', 'implied') for _, c in exit_claims)
            tally['reading: anything per direction, stated or implied'] += any(c['basis'] in ('stated', 'implied') for _, c in row_claims + exit_claims)
            tally['reading: nothing per direction'] += not (row_claims or exit_claims)
            tally['read and rule: any side with relief'] += bool(text_dirs)
            got = {d for d, c in row_claims + exit_claims if c['basis'] in ('stated', 'implied')}
            tally['rule finds a side the reading has not (rooms)'] += bool(text_hard - got)
            tally['reading has a side the rule has not (rooms)'] += bool(got - text_dirs)
            for d, c in row_claims + exit_claims:
                per_dir[(c['how'], c['basis'])] += 1
    lines = [(k, v, pct(v, tally['read'] if k.startswith('read') else tally['rooms'])) for k, v in tally.items()]
    out.append(table(['', 'rooms', 'share (of the read rooms for "reading:", else of all)'], lines))
    out.append(table(['the reading\'s claims per direction', 'stated', 'implied', 'context', 'guess'],
                     [(how, *[per_dir[(how, b)] for b in ('stated', 'implied', 'context', 'guess')]) for how in ('reading', 'reading-exit')]))
    # The fields, by basis, over the read rooms.
    fields = collections.defaultdict(collections.Counter)
    rooms_with = collections.defaultdict(set)
    for i in read:
        for path, value, basis, _ in rr.features_of(readings[i]):
            parts = path.split('.')
            name = 'exits.*.' + parts[2] if parts[0] == 'exits' else path
            if parts[0] == 'exits' and parts[2] not in ('rise', 'vertical', 'kind', 'seen', 'danger'):
                continue
            if parts[0] == 'features' and (parts[1] != 'relief' and name not in ('features.position.view', 'features.position.landmark', 'features.position.exposed', 'features.position.height_above_ground', 'features.hazard.danger', 'features.water.where')):
                continue
            if parts[0] == 'verdicts' and parts[1] not in ('elevation', 'landform', 'stance'):
                continue
            fields[name][basis] += 1
            rooms_with[name].add(i)
    lines = []
    for name in sorted(fields, key=lambda n: -len(rooms_with[n])):
        c = fields[name]
        total = sum(c.values())
        if len(rooms_with[name]) < 3:
            continue
        lines.append((name, len(rooms_with[name]), total, c['stated'], c['implied'], c['context'], c['guess'] + c['lore'],
                      '%d%%' % round(100.0 * (c['context'] + c['guess'] + c['lore']) / total)))
    out.append(table(['field (rr-4)', 'rooms', 'rows', 'stated', 'implied', 'context', 'guess', 'not from the text'], lines))
    return out


def unique_sides(rows):
    seen, out = set(), []
    for row in rows:
        if row['unit'] in seen:
            continue
        seen.add(row['unit'])
        out.append(row)
    return out


def bins(h):
    return 'under 2.56' if h <= ROW_LEAST else '2.56 to 9.2' if h <= CLIFF_LOOK else '9.2 to 16' if h <= 16 else \
        '16 to 30' if h <= 30 else 'over 30'


def summary(data):
    rows = [r for r in data['rows']]
    for r in rows:
        r['type'] = judge(r)
    sides = unique_sides(rows)
    out = []
    drawn_by_text = collections.defaultdict(collections.Counter)
    for r in sides:
        if r['drawn'] in ('in_a_space', 'other_room', 'way_elsewhere'):
            continue
        said = label(r['side']) if r['strength'] == 'text' else 'weak only' if r['strength'] == 'weak' else 'silent'
        drawn_by_text[said][r['drawn']] += 1
    kinds = ['cliff', 'crag', 'land_cliff', 'land_crag', 'ledge', 'climb_face', 'climb_unplaced', 'walked_slope', 'ramp', 'level', 'land', 'plinth']
    order = sorted(drawn_by_text, key=lambda k: -sum(drawn_by_text[k].values()))
    out.append(table(['the texts say \\ drawn'] + kinds + ['all'],
                     [[k] + [drawn_by_text[k][d] or '' for d in kinds] + [sum(drawn_by_text[k].values())] for k in order]
                     + [['ALL'] + [sum(drawn_by_text[k][d] for k in order) for d in kinds] + [sum(sum(c.values()) for c in drawn_by_text.values())]]))
    # The same, in short: the vocabulary in families, the drawn kinds in groups.
    groups = [('a face between rooms', ('cliff', 'crag', 'plinth')), ('a face against the land', ('land_cliff', 'land_crag')),
              ('a ledge or a climb', ('ledge', 'climb_face', 'climb_unplaced')), ('a walked slope (exit, over 2.56)', ('walked_slope',)),
              ('a ramp (no exit)', ('ramp',)), ('level (under 2.56)', ('level',)), ('the land, no face', ('land',))]
    families = [('a sheer face or drop', ('sheer_cliff',)), ('a chasm', ('chasm',)), ('a waterfall', ('waterfall',)),
                ('a steep slope', ('steep_slope',)), ('scree', ('scree',)), ('a gentle slope', ('gentle_slope',)),
                ('a slope, grade unsaid', ('slope',)), ('a ledge', ('ledge',)),
                ('high or low ground that way, no grade', ('high_ground', 'low_ground')),
                ('water, a wood, level ground, blocked', ('water', 'wooded', 'open_level', 'blocked_other'))]
    short = collections.defaultdict(collections.Counter)
    for r in sides:
        if r['drawn'] in ('in_a_space', 'other_room', 'way_elsewhere'):
            continue
        if r['strength'] == 'text':
            name = next(n for n, kinds in families if r['side']['kind'] in kinds)
        else:
            name = 'only the reading\'s context or guess, or a far sight' if r['strength'] == 'weak' else 'nothing'
        short[name][next(g for g, kinds in groups if r['drawn'] in kinds)] += 1
    names = [n for n, _ in families] + ['only the reading\'s context or guess, or a far sight', 'nothing']
    out.append(table(['the texts say of the side \\ drawn'] + [g for g, _ in groups] + ['all'],
                     [[n] + [short[n][g] or '' for g, _ in groups] + [sum(short[n].values())] for n in names]
                     + [['ALL'] + [sum(short[n][g] for n in names) for g, _ in groups] + [sum(sum(c.values()) for c in short.values())]]))
    types = collections.Counter()
    by_place = collections.defaultdict(collections.Counter)
    for r in sides:
        for t in r['type'].split('+'):
            if t:
                types[t] += 1
                by_place[r['place']][t] += 1
    names = TYPE_NAMES
    wrong = collections.Counter(t for r in sides for t in r['type'].split('+') if t and (r['room'], r['dir']) in HAND)
    out.append(table(['', 'disagreement', 'sides', 'of them marked wrong by hand'], [(t, names[t], types[t], wrong[t] or '') for t in names]))
    places = [p[0] for p in PLACES] + ['elsewhere in the block']
    out.append(table(['place'] + list(names), [[p] + [by_place[p][t] or '' for t in names] for p in places if by_place[p]]))
    # (c) by height.
    silent = collections.Counter()
    for r in sides:
        if r['drawn'] in FACES_DRAWN:
            t = r['type'].split('+')
            silent[(bins(r['drawn_h']), 'silent' if 'c' in t else 'rock, room-wide' if 'cs' in t else 'a slope' if 'a1' in t else 'too steep to climb' if 'a0' in t
                    else 'a slope, room-wide' if 'a2' in t else 'other kind' if 'd' in t else 'a cliff or drop')] += 1
    cols = ['a cliff or drop', 'too steep to climb', 'a slope', 'a slope, room-wide', 'rock, room-wide', 'other kind', 'silent']
    out.append(table(['faces drawn, by height'] + ['the texts: ' + c for c in cols] + ['all'],
                     [[b] + [silent[(b, c)] for c in cols] + [sum(silent[(b, c)] for c in cols)] for b in ('2.56 to 9.2', '9.2 to 16', '16 to 30', 'over 30')]))
    # Both rooms speak.
    states = collections.Counter(r['state'] for r in sides if r['other'] is not None)
    out.append(table(['both rooms of a side', 'sides'], sorted(states.items(), key=lambda kv: -kv[1])))
    return out, sides


def wanted_height(row):
    """How far apart a side the texts call sheer should stand at the least, from what they say of its height:
    a measure (10 metres = 15 units, a unit about two thirds of a metre: a storey is 4.6), "hundreds of feet" 30,
    tall words 16 (the land's face), small words 5, nothing said 10 (rock country's face)."""
    said = row['said_height']
    m = re.search(r'(\d+|ten|fifteen|twenty|thirty|fifty)\s+(feet|foot|yards|metres|meters)', said or '', re.I)
    if m:
        n = {'ten': 10, 'fifteen': 15, 'twenty': 20, 'thirty': 30, 'fifty': 50}.get(m.group(1).lower()) or int(m.group(1))
        metres = n * (0.3 if m.group(2).lower().startswith('f') else 0.9 if m.group(2).lower().startswith('y') else 1.0)
        return min(30.0, max(5.0, metres * 1.5))
    if re.search(r'hundred|thousand', said or '', re.I):
        return 30.0
    return {'high': LAND_FACE, 'low': 5.0}.get(said, ROCK_FACE)


def changes(data, sides):
    """What taking the texts would change: faces that go, faces that come, the largest moves of height."""
    mm = data['mm']
    live = [r for r in sides if (r['room'], r['dir']) not in HAND]
    faces = [r for r in sides if r['drawn'] in FACES_DRAWN]
    out = []

    def has(r, t):
        return t in r['type'].split('+')
    come = [r for r in live if has(r, 'b1') or has(r, 'b2')]
    water = [r for r in come if mm[r['room']]['terrain'] == 'WATER' or (r['other'] is not None and mm[r['other']]['terrain'] == 'WATER')]
    lines = [
        ('faces drawn in the block today (between rooms / against the land)', '%d / %d' % (
            sum(1 for r in faces if r['other'] is not None), sum(1 for r in faces if r['other'] is None))),
        ('... the texts name as sheer (they stay, with the height and rock said)', sum(1 for r in faces if r['side'] is not None and r['strength'] == 'text' and r['side']['kind'] in SHEERS)),
        ('... become a slope (a1): the face goes, the kind changes', sum(1 for r in live if has(r, 'a1'))),
        ('... become a steep rock slope that blocks (a0): the look changes', sum(1 for r in live if has(r, 'a0'))),
        ('... a room says it is a slope, side unnamed (a2): a candidate, not a change', sum(1 for r in live if has(r, 'a2'))),
        ('... no text (c) / only room-wide rock (cs): stay as the heights make them', '%d / %d' % (
            sum(1 for r in live if has(r, 'c')), sum(1 for r in live if has(r, 'cs')))),
        ('sides the texts call sheer with nothing or a slope drawn (b1 + b2): faces that come', len(come)),
        ('... between two rooms / against the land', '%d / %d' % (sum(1 for r in come if r['other'] is not None), sum(1 for r in come if r['other'] is None))),
        ('... at a water room (the client draws no face against the land there)', len(water)),
        ('... a chasm between two rooms or beside one (both floors level, a gap between)', sum(1 for r in come if r['side']['kind'] == 'chasm')),
        ('sides whose kind is named otherwise (d): waterfall, chasm, ledge, scree', sum(1 for r in live if has(r, 'd'))),
        ('ways and sides the heights run against (e)', sum(1 for r in live if has(r, 'e'))),
        ('... of them along a way the map joins (the way runs the other way)', sum(1 for r in live if has(r, 'e') and r['joined'])),
    ]
    out.append(table(['what changes', 'sides'], lines))
    moves = []
    for r in come:
        if r['side']['kind'] == 'chasm':
            continue
        need = wanted_height(r) - abs(r['diff'])
        if need > 0:
            moves.append((need, r, 'a face of at least %.0f' % wanted_height(r)))
    for r in live:
        if has(r, 'e') and r['joined']:
            moves.append((abs(r['diff']) + 2.4, r, 'the way runs the other way'))
        if has(r, 'a1') and r['side']['kind'] == 'gentle_slope':
            moves.append((abs(r['diff']) - 4.6, r, 'a gentle slope: a storey at the most'))
    moves.sort(key=lambda m: -m[0])
    lines = []
    for need, r, why in moves[:14]:
        other = mm[r['other']]['name'] if r['other'] is not None else 'the land'
        lines.append(('%s (%d, %d) %s: %s' % (mm[r['room']]['name'], mm[r['room']]['at'][0], mm[r['room']]['at'][1], WORD[r['dir']], other),
                      '%+.1f' % r['diff'], why, '%.1f' % need, '"%s"' % (r['side']['quote'][:110] if r['side'] else '')))
    out.append(table(['side', 'apart today', 'the texts want', 'the move', 'the words'], lines))
    out.append('Moves of height the texts ask for: %d sides, median %.1f, %d over 10.' % (
        len(moves), sorted(m[0] for m in moves)[len(moves) // 2] if moves else 0.0, sum(1 for m in moves if m[0] > 10)))
    return out


def quote(c):
    return '' if c is None else c['quote']


def told(c):
    """A claim's evidence for a list: the sentence, or the reading's row where it quoted none."""
    if c['how'].startswith('reading'):
        row = 'the reading, %s "%s", %s%s' % (c.get('row', ''), c.get('value', '').strip(), c.get('basis', ''),
                                             ', the direction the reader\'s' if c.get('inferred') else '')
        return ('"%s" (%s)' % (c['quote'], row)) if c['quote'] else '(%s)' % row
    return '"%s"' % c['quote']


def write_csv(data, path):
    mm, keys = data['mm'], data['keys']
    with open(path, 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(['place', 'x', 'y', 'room', 'key', 'name', 'terrain', 'reading', 'dir', 'via', 'other', 'other_name',
                    'other_at', 'joined_by_exit', 'h_own', 'h_other', 'diff', 'drawn', 'drawn_height',
                    'this_room_says', 'this_basis', 'this_quote', 'other_room_says', 'other_basis', 'other_quote',
                    'side_says', 'strength', 'said_height', 'said_rock', 'both_rooms', 'room_says_of_itself',
                    'disagreement', 'panels', 'unit'])
        for r in data['rows']:
            room = mm[r['room']]
            other = mm[r['other']] if r['other'] is not None else None
            a, b = r['a'], r['b']

            def basis(c):
                return '' if c is None else (c.get('basis') or '') + ' ' + ('reading ' + c.get('row', '') if c['how'].startswith('reading') else 'rule (%s)' % c['how']) + (' far' if c.get('far') else '')
            w.writerow([r['place'], room['at'][0], room['at'][1], r['room'], keys[r['room']], room['name'], room['terrain'],
                        data['readings'][r['room']]['reader']['prompt'] if r['room'] in data['readings'] else '',
                        WORD[r['dir']], r['via'], r['other'] if other else 'land', other['name'] if other else '',
                        '%d,%d' % (other['at'][0], other['at'][1]) if other else '', 'yes' if r['joined'] else '',
                        '%.1f' % r['h_own'], '%.1f' % r['h_other'], '%+.1f' % r['diff'], r['drawn'], '%.1f' % r['drawn_h'],
                        label(a), basis(a).strip(), quote(a), label(b), basis(b).strip(), quote(b),
                        label(r['side']), r['strength'], r['said_height'], r['said_rock'], r['state'],
                        label(r['self']) if r['self'] else '', r['type'], ' '.join(panels_of(data, room['at'])), r['unit']])


def panels_of(data, at):
    mm = data['mm']
    out = []
    for panel, room in sorted(PANELS.items()):
        if room in mm and max(abs(mm[room]['at'][0] - at[0]), abs(mm[room]['at'][1] - at[1])) <= PANEL_REACH[panel]:
            out.append(panel)
    return out


def listing(data, sides, wanted, limit=None):
    """The sides of the wanted types, per place, as Markdown."""
    mm = data['mm']
    names = TYPE_NAMES
    out = []
    for place in [p[0] for p in PLACES] + ['elsewhere in the block']:
        here = [r for r in sides if r['place'] == place and any(t in r['type'].split('+') for t in wanted)]
        if not here:
            continue
        out.append('### %s' % place)
        for t in wanted:
            mine = sorted((r for r in here if t in r['type'].split('+')), key=lambda r: -r['drawn_h'])
            if not mine:
                continue
            out.append('\n**%s** (%d)\n' % (names[t], len(mine)))
            shown = mine if limit is None else mine[:limit]
            for r in shown:
                room = mm[r['room']]
                other = mm[r['other']] if r['other'] is not None else None
                panels = panels_of(data, room['at'])
                head = '- %s (%d, %d; %d) %s: %s; drawn **%s %.1f** (%s %.1f, %s %.1f)%s' % (
                    room['name'], room['at'][0], room['at'][1], r['room'], WORD[r['dir']],
                    ('%s (%d, %d; %d)' % (other['name'], other['at'][0], other['at'][1], r['other'])) if other else 'the land',
                    r['drawn'], r['drawn_h'], 'here', r['h_own'], 'there', r['h_other'],
                    '; panels ' + ', '.join(panels) if panels else '')
                if (r['room'], r['dir']) in HAND:
                    head += ' **[hand check: %s]**' % HAND[(r['room'], r['dir'])]
                out.append(head)
                for who, c in (('this room', r['a']), ('the room across, turned round', r['b'])):
                    if c is not None and (strong(c) or t in ('c', 'a2')):
                        out.append('  - %s, **%s**%s: %s' % (who, label(c), '' if strong(c) else ' (weak)', told(c)))
                if t in ('a2', 'cs'):
                    for who, c in (('this room', r['self']), ('the room across', r['other_self'])):
                        if c is not None and c['kind'] in (SLOPES if t == 'a2' else SHEERS):
                            out.append('  - %s of itself, **%s**: %s' % (who, label(c), told(c)))
            if limit is not None and len(mine) > limit:
                out.append('- ... and %d more (sides.csv)' % (len(mine) - limit))
        out.append('')
    return out


def sheets(data, sides, folder):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    from matplotlib import cm, colors
    mm, height = data['mm'], data['height']
    by_room = collections.defaultdict(dict)
    for r in data['rows']:
        if r['dir'] in STEP and (r['dir'] not in by_room[r['room']] or r['via'] == 'beside'):
            by_room[r['room']][r['dir']] = r
    code = {'sheer_cliff': 'C', 'steep_slope': 'S', 'gentle_slope': 'g', 'slope': 's', 'scree': 'sc', 'ledge': 'L',
            'chasm': 'CH', 'waterfall': 'WF', 'water': 'w', 'high_ground': 'h', 'low_ground': 'l', 'open_level': '-',
            'wooded': 't', 'blocked_other': 'x'}
    arrow = {'up': '↑', 'down': '↓', '': ''}
    made = []
    for name, west, east, south, north in PLACES:
        rooms = [i for i in data['outdoor'] if west <= mm[i]['at'][0] <= east and south <= mm[i]['at'][1] <= north
                 and place_of(mm[i]['at']) == name and i in data['main']]
        if not rooms:
            continue
        hs = [height(i) for i in rooms]
        norm = colors.Normalize(min(hs), max(hs))
        w, h = east - west + 1, north - south + 1
        scale = max(0.9, min(1.5, 22.0 / max(w, h)))
        fig, ax = plt.subplots(figsize=(w * scale + 1.5, h * scale + 1.2))
        for i in rooms:
            x, y = mm[i]['at'][0], mm[i]['at'][1]
            ax.add_patch(plt.Rectangle((x - 0.5, y - 0.5), 1, 1, color=cm.terrain(0.25 + 0.7 * norm(height(i))), ec='none'))
            ax.text(x, y + 0.02, '%.0f' % height(i), ha='center', va='center', fontsize=7, color='black')
            ax.text(x, y - 0.2, mm[i]['name'][:14], ha='center', va='center', fontsize=3.6, color='black')
            for d, r in by_room[i].items():
                dx, dy = STEP[d]
                ex, ey = x + dx * 0.5, y + dy * 0.5
                ends = ((ex - 0.5 * abs(dy), ey - 0.5 * abs(dx)), (ex + 0.5 * abs(dy), ey + 0.5 * abs(dx)))
                style = {'cliff': ('black', 3.2, '-'), 'land_cliff': ('black', 3.2, '-'), 'crag': ('dimgray', 1.8, '-'),
                         'land_crag': ('dimgray', 1.8, '-'), 'ledge': ('royalblue', 2.4, '-'),
                         'climb_face': ('royalblue', 2.4, '-'), 'ramp': ('saddlebrown', 1.6, '--'),
                         'walked_slope': ('green', 1.2, ':'), 'plinth': ('purple', 2.0, '-')}.get(r['drawn'])
                if style:
                    ax.plot([ends[0][0], ends[1][0]], [ends[0][1], ends[1][1]], color=style[0], lw=style[1], ls=style[2],
                            solid_capstyle='butt', zorder=3)
                if r['strength'] == 'text' and r['a'] is not None and strong(r['a']):
                    bad = bool(r['type'])
                    ax.text(x + dx * 0.34, y + dy * 0.34, code[r['a']['kind']] + arrow[r['a']['sense']], ha='center', va='center',
                            fontsize=5.5, color='red' if bad else 'navy', fontweight='bold' if bad else 'normal', zorder=5)
                elif r['type'] in ('c', 'a2') and r['drawn_h'] > CLIFF_LOOK:
                    ax.text(x + dx * 0.36, y + dy * 0.36, '?', ha='center', va='center', fontsize=6, color='red', zorder=5)
        ax.set_xlim(west - 1, east + 1)
        ax.set_ylim(south - 1, north + 1)
        ax.set_aspect('equal')
        ax.set_xticks(range(west, east + 1, 2))
        ax.set_yticks(range(south, north + 1, 2))
        ax.tick_params(labelsize=6)
        ax.set_title('%s: heights of the dry-run land; edges = drawn (black a cliff, grey a crag, blue a ledge, brown dashes a '
                     'ramp, green dots a walked slope);\nletters = what the room\'s text says of that side (C cliff, S steep, g gentle, '
                     's slope, sc scree, CH chasm, WF waterfall, L ledge, h/l high/low ground, w water, x blocked), red = a disagreement, ? = a tall face no text names'
                     % name, fontsize=6.5)
        slug = re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-')
        path = os.path.join(folder, 'sheet-%s.png' % slug)
        fig.savefig(path, dpi=170, bbox_inches='tight')
        plt.close(fig)
        made.append(path)
    return made


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--area', default='misty-block')
    ap.add_argument('--relief', default='')
    ap.add_argument('--relief-ref', default=RELIEF_REF)
    ap.add_argument('--faces', default=FACES)
    ap.add_argument('--land', default=LAND)
    ap.add_argument('--out', default='')
    ap.add_argument('--sheets', action='store_true')
    ap.add_argument('--list', default='', help='print the per-place lists of these types (a1,b1,...)')
    args = ap.parse_args(argv)
    data = study(args)
    tables, sides = summary(data)
    text = ['## Coverage'] + coverage(data) + ['## The join'] + tables + ['## What taking the texts would change'] + changes(data, sides)
    print('\n\n'.join(text))
    if args.list:
        print('\n'.join(listing(data, sides, args.list.split(','))))
    if args.out:
        if os.path.realpath(args.out).startswith(os.path.realpath(os.path.join(ROOT, 'data'))):
            sys.exit('a study writes nothing into data/')
        os.makedirs(args.out, exist_ok=True)
        write_csv(data, os.path.join(args.out, 'sides.csv'))
        with open(os.path.join(args.out, 'tables.md'), 'w', encoding='utf-8') as f:
            f.write('\n\n'.join(text) + '\n')
        with open(os.path.join(args.out, 'lists.md'), 'w', encoding='utf-8') as f:
            f.write('# The disagreements, per place\n\n' + '\n'.join(listing(data, sides, ['a1', 'a0', 'b1', 'b2', 'd', 'e', 'a2', 'cs', 'c', 'b3'])) + '\n')
        if args.sheets:
            for path in sheets(data, sides, args.out):
                print('wrote', path)
    return data, sides


if __name__ == '__main__':
    main()
