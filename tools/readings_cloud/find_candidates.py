#!/usr/bin/env python3
"""The work list of the cloud room heights (TASK.md in data/world/readings/cloud/): every roofed room whose text has a word about
how high or low it is inside, grouped into halls, with its surroundings, and where a run stands in the list.

    python3 tools/readings_cloud/find_candidates.py              writes candidates.tsv in data/world/readings/cloud/ (15 s)
    python3 tools/readings_cloud/find_candidates.py --bundle h42129   the hall's rooms and their neighbours, in full, as JSON
    python3 tools/readings_cloud/find_candidates.py --next[=5]   the first halls of candidates.tsv not read yet
    python3 tools/readings_cloud/find_candidates.py --state      how many halls of each tier are read
    python3 tools/readings_cloud/find_candidates.py --totals     the counts by class and by area, nothing written

The map is --map=, else store_paths.map_path(). No Godot. A room's key is the readings' (tools/room_reading.py by_key():
mume:<server id>, else fp:<fingerprint>); `room` is the map's own number, the one `mgoto` takes in the game.

What is searched is data: CLASSES below, one row a pattern, and GUARDS, the sentences that are about something else.
A room is searched only where it has something over it: its stored reading's sky is roofed, under rock or mixed
(data/world/readings/*.jsonl.gz), or the mapper's terrain is INDOORS, CAVERN or TUNNEL. The matches of the other
rooms are counted and dropped ("a high mountain" is not a ceiling).

A HALL is what a reader judges once: rooms joined by a way north, east, south or west with no door in it that have
the same name (less its "northern end of") or nearly the same description, and a room every level way of which leads
into one such group (the statue in the middle of the Blackened Hall). A group of more than MAX_HALL rooms (a long
tunnel of one name) is cut to the rooms within NEAR ways of a candidate.

The order (the `tier` column), and inside a tier the higher score first:
  1  a tall room (HIGH, MEASURED, VAST) in one of FIRST_AREAS: Moria and the dwarven halls, where statues wait
  2  a tall room anywhere else
  3  a low room (LOW)
  4  only a shaft, or a roofed room the text calls open to the sky: a matter for the sky rules
"""
import argparse
import collections
import csv
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, ROOT)
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

DATA = os.path.join(ROOT, 'data', 'world', 'readings', 'cloud', 'room-heights')
TSV = os.path.join(DATA, 'candidates.tsv')
READINGS = os.path.join(DATA, 'readings')
FOUND = os.path.join(ROOT, 'data', 'overlays', 'found.json')
CHARS_PER_TOKEN = 3.6       # as tools/place_reading.py: an estimate, no tokenizer is run
MAX_HALL = 24
NEAR = 2
SIMILAR = 0.7
FIRST_SLICE = 60

# --- What is searched: the table to extend ---------------------------------------------------------------------

OVER = r'(?:ceilings?|roofs?|vaults?|vaulting|domes?)'
NOT_JOIN = r'(?!but\b|and\b|the\b|while\b|or\b|yet\b|though\b)'      # "the walls are low but the ceiling rises" is no low ceiling
DARK = r'(?:dark\w*|shadow\w*|gloom\w*|black\w*|murk\w*|obscurity)'
PLACE = r'(?:halls?|caverns?|chambers?|caves?|domes?|grottos?|vaults?)'
NUM = (r'(?:\d+(?:[.,]\d+)?|an?|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|thirty|'
       r'forty|fifty|sixty|seventy|eighty|ninety|hundreds?|thousands?|dozens?|several|few|many|scores?|half)')
UNIT = r'(?:feet|foot|ft|yards?|fathoms?|ells?|stor(?:ey|ie|y)s?|floors|met(?:re|er)s?|paces|man[- ]heights?|men high)'
MEASURE = r'\b(?:%s)(?:[ -](?:%s|of|or|and|to|a))*[ -]%s\b' % (NUM, NUM, UNIT)

# class, sub-class, score, pattern. The sub-class says which wording matched; the score orders the list.
CLASSES = [
    ('HIGH', 'high ceiling', 4, r'\b(?:high|lofty|vaulted|domed|soaring|towering|tall)(?:[ -]%s\w+){0,2}[ -]%s\b' % (NOT_JOIN, OVER)),
    ('HIGH', 'ceiling is high', 4, r'\b%s\b[^.;!?]{0,40}?\b(?:is|are|rises?|soars?|towers?|arch\w*|looms?|hangs?|lies|stands?)\b[^.;!?]{0,25}?(?<!not )(?<!no )\b(?:high|far|lofty|tall)\b(?! enough| from)' % OVER),
    ('HIGH', 'lost in the dark', 5, r'\b%s\b[^.;!?]{0,70}?\b(?:lost|disappear\w*|vanish\w*|fad\w+|hidden|shrouded|invisible|swallowed)\b[^.;!?]{0,30}?\b(?:%s|sight|above)' % (OVER, DARK)),
    ('HIGH', 'out of sight', 5, r'\b%s\b[^.;!?]{0,50}?\b(?:out of sight|too high|cannot be seen|can not be seen|can\'t be seen|not visible|beyond (?:the reach|your))' % OVER),
    ('HIGH', 'high above', 4, r'\b%s\b[^.;!?]{0,50}?\b(?:far above|high above|high overhead|far overhead)\b' % OVER),
    ('HIGH', 'far above', 4, r'\b(?:high|far|somewhere) (?:above|overhead|up)\b[^.;!?]{0,40}?\b%s\b' % OVER),
    ('HIGH', 'no ceiling seen', 5, r'\b(?:can(?:not|\'t| not)|unable to|impossible to|hard to|do not|don\'t) (?:\w+ )?(?:see|make out|discern|tell)\b[^.;!?]{0,25}?\b%s\b' % OVER),
    ('HIGH', 'up into the dark', 4, r'\b(?:rises?|rising|stretch\w*|soars?|soaring|reach\w*|climbs?|disappear\w*|vanish\w*|lost)\b (?:\w+ ){0,3}?(?:up(?:wards?)? )?(?:into|in|toward|towards) the (?:\w+ )?%s (?:above|overhead)' % DARK),
    ('HIGH', 'up into the dark', 4, r'\b(?:rises?|rising|stretch\w*|soars?|soaring|reach\w*|climbs?)\b (?:\w+ ){0,3}?up(?:wards?)? (?:into|toward|towards) (?:the )?(?:\w+ )?%s' % DARK),
    ('HIGH', 'held up', 2, r'\b(?:pillars?|columns?|statues?|arches|buttress\w*|colonnades?)\b[^.;!?]{0,60}?\b(?:support\w*|hold\w*|bear\w*|carr(?:y|ies|ying)|uphold\w*|prop\w*)\b[^.;!?]{0,40}?\b(?:%s|weight)\b' % OVER),
    ('LOW', 'low ceiling', 4, r'\blow(?:er)?(?:[ -]%s\w+){0,2}[ -]%s\b' % (NOT_JOIN, OVER)),
    ('LOW', 'ceiling is low', 4, r'\b%s\b[^.;!?]{0,40}?\b(?:is|are|gets?|becomes?|grows?|hangs?|dips?|drops?|slopes?|lowers?|presses|sags?)\b[^.;!?]{0,25}?\b(?:low|lower|down)\b' % OVER),
    ('LOW', 'stoop', 4, r'\b(?:stoop\w*|hunch\w*|bend(?:ing)? (?:down|low|over|double)|bent (?:double|over|low)|on (?:your|all) (?:hands and knees|fours|belly|stomach)|crawlway|crawlspace|crawl space)\b'),
    ('LOW', 'crawl', 4, r'\b(?:crawl|crawling|crawled)\b'),
    ('LOW', 'crouch', 3, r'\b(?:crouch\w*|duck(?:ing)? (?:your|their|his|under|down|low|to|beneath|through)|(?:bang|bump|hit|knock|scrape)\w* (?:your|their|his|its) head)\b'),
    ('LOW', 'barely high enough', 5, r'\b(?:barely|hardly|scarcely|just|not|only) (?:high|tall) enough\b|\b(?:cannot|can\'t|can not|impossible to|unable to|no room to|not room to) stand (?:up(?:right)?|erect|straight)\b|\bstand(?:ing)? (?:fully )?(?:upright|erect) is (?:im|not )possible'),
    ('LOW', 'cramped', 3, r'\bcramped\b|\bclaustrophobic\b'),
    ('LOW', 'squeeze', 2, r'\btight (?:squeeze|fit)\b|\b(?:must|have to|has to|need to|forced to|you|one can|only) squeez\w+\b'),
    ('LOW', 'narrow crack', 2, r'\bnarrow (?:crack|crevice|fissure|cleft|hole|slit|gap|opening)\b'),
    ('MEASURED', 'a height told', 6, r'%s\b[^.;!?]{0,25}?\b(?:high|tall|above|overhead|up|upwards?|in height)\b' % MEASURE),
    ('MEASURED', 'a height told', 6, r'\b(?:height of|high as|tall as)\b[^.;!?]{0,20}?%s' % MEASURE),
    ('VAST', 'a vast hall', 3, r'\b(?:vast|huge|enormous|immense|great|cavernous|grand|gigantic|giant|colossal|mighty|majestic|massive|tremendous)(?:,? [\w-]+){0,2}[ -]%s\b' % PLACE),
    ('VAST', 'a vast hall', 3, r'\b%s\b[^.;!?]{0,30}?\b(?:is|are|seems?|looks?|feels?)\b[^.;!?]{0,15}?\b(?:vast|huge|enormous|immense|cavernous|gigantic|colossal|tremendous)\b' % PLACE),
    ('VAST', 'the far side unseen', 4, r'\b(?:not possible|impossible|cannot|can\'t|can not|unable|hard) (?:to )?(?:see|make out|discern)\b[^.;!?]{0,25}?\b(?:other|far|opposite|farther|further) (?:side|end|walls?)\b|\b(?:walls?|far (?:side|end)|other (?:side|end))\b[^.;!?]{0,30}?\b(?:unable to be seen|cannot be seen|can not be seen|lost in the (?:dark\w*|gloom|shadows?)|beyond (?:your )?(?:sight|vision))'),
    ('VAST', 'echo', 1, r'\becho\w*\b'),
    ('VAST', 'light does not reach', 4, r'\b(?:your (?:\w+ )?(?:light|torch\w*|lantern|lamp)|light (?:of|from) your \w+)\b[^.;!?]{0,50}?\b(?:does|do|can|could|will)(?:n\'t| not|not)\b[^.;!?]{0,25}?\b(?:reach|penetrate|reveal|show|illuminate|light)\b'),
    ('SHAFT', 'a shaft', 2, r'\b(?:shafts?|chimneys?|chasms?|abyss|(?:the|a|an|deep|dark|old|stone|dry|black|bottomless) (?:well|pit|hole))\b[^.;!?]{0,60}?\b(?:above|below|overhead|upwards?|downwards?|beneath|ceiling|roof|leads? (?:up|down)|up|down)\b'),
    ('SHAFT', 'a shaft', 2, r'\b(?:above|overhead|below|beneath|ceiling|roof)\b[^.;!?]{0,60}?\b(?:shafts?|chimneys?|chasms?|abyss|(?:deep|dark|black|bottomless) (?:well|pit|hole))\b'),
    ('OPEN_SKY', 'open to the sky', 3, r'\bopen to the (?:sky|air|heavens|stars|elements|weather)\b|\broofless\b|\b(?:no|without (?:a|any)) (?:roof|ceiling)\b|\b(?:roof|ceiling) (?:has|is|was) (?:long (?:since )?|completely |partly |partially )?(?:gone|collapsed|fallen|caved|missing)\b'),
    ('OPEN_SKY', 'a hole to the sky', 2, r'\b(?:hole|gap|opening|crack|rent|breach)s? in the (?:roof|ceiling)\b[^.;!?]{0,60}?\b(?:sky|stars?|sun\w*|moon\w*|daylight|rain|clouds?)\b|\b(?:sky|stars?|sunlight|moonlight|daylight)\b[^.;!?]{0,40}?\bthrough (?:a |an |the )?(?:\w+ )?(?:hole|gap|opening|crack|rent|breach)s? in the (?:roof|ceiling)\b'),
]

# The classes that say how high the room is (searched only in rooms with something over them); the others are the sky's.
HEIGHT = ('HIGH', 'LOW', 'MEASURED', 'VAST')
TALL = ('HIGH', 'MEASURED', 'VAST')
# A wording that alone does not make a room a candidate: it is listed where another wording put the room on the list.
WEAK_ALONE = ('echo',)

# A match is dropped where its sentence matches one of these: class (or * for all), why, pattern.
GUARDS = [
    ('LOW', 'something else crawls', r'\b(?:insects?|spiders?|worms?|things?|vines?|ivy|creatures?|bugs|maggots|rats?|beetles|ants|lice|vermin|roaches|centipedes|snakes?|shapes?|moss|roots?|plants?|creepers?|shadows?|slugs|snails|lizards?|flies|grubs)\b[^.;!?]{0,25}\bcrawl|\bcrawl\w* (?:with|over|across|along|up|on|about|around|out|in and out)\b|\b(?:skin|flesh) crawl|\bcrawl\w* (?:down|up) your (?:spine|back|neck)|\bcrawl\w* (?:its|their) way\b|\b(?!you\b|one\b|must\b|to\b|and\b|or\b|can\b|could\b|then\b|only\b|may\b|might\b|should\b|will\b|would\b|not\b|even\b|always\b|sometimes\b|perhaps\b)[a-z]+s crawl\b'),
    ('LOW', 'someone else crouches', r'\b(?:he|she|it|they|orcs?|goblins?|trolls?|wolf|wolves|figure|beast|guards?|statue|creature) (?:\w+ ){0,2}(?:crouch|stoop|hunch)'),
    ('LOW', 'cramped, of things', r'\bcramped (?:handwriting|writing|letters|script|quarters of the)\b'),
    ('MEASURED', 'a length along the ground', r'\b(?:long|wide|across|away|ahead|distant|in diameter|in length|in width|broad|thick|from (?:here|the)|further|farther|deep|below|beneath|down)\b'),
    ('VAST', 'told of elsewhere', r'\b(?:leads?|leading|opens?|opening|way|door\w*|gate\w*|entrance|exit|passage|stairs?|tunnel)\b[^.;!?]{0,40}\b(?:to|into|toward|towards)\b (?:a|an|the) (?:\w+ ){0,3}%s\b' % PLACE),
    ('SHAFT', 'a hearth\'s chimney', r'\b(?:smoke|fire\w*|hearth|stove|oven|soot|forge|furnace|kitchen)\b'),
    ('*', 'said of what is not', r'\bas if\b|\bas though\b'),
]

# What a height in feet is the height OF: the nearest of these nouns in its sentence. A height tied to a thing of
# the second list is kept, with a low score: the reader must not give it to the room.
ROOM_NOUNS = r'(?:ceilings?|roofs?|rooms?|halls?|caverns?|caves?|chambers?|vaults?|domes?|grottos?|tunnels?|passages?|corridors?|gallery|galleries|walls?|space|place|shafts?|chimneys?)'
THING_NOUNS = (r'(?:doors?|gates?|doorways?|arch(?:es|way)?|portals?|trees?|trunks?|statues?|pillars?|columns?|towers?|cliffs?|'
               r'ledges?|shel(?:f|ves)|waterfalls?|falls|mounds?|piles?|heaps?|stalagmites?|stalactites?|thrones?|windows?|'
               r'hedges?|fences?|steps?|stairs?|platforms?|dais|mountains?|rocks?|boulders?|altars?|flames?|figures?|'
               r'pits?|holes?|openings?|cracks?|fissures?|stones?|slabs?|blocks?|mirrors?|paintings?|tapestr\w+|banners?|'
               r'obelisks?|monoliths?|menhirs?|crystals?|web|webs|balcon\w+|bridges?|ramparts?|battlements?|palisades?|banks?)')

ENCLOSED_SKY = ('roofed', 'under_rock', 'mixed')
# Where statues wait on the height: the first tier. Moria, and the dwarven halls of the Blue Mountains and the tomb
# on the Ancient Broken Road (the Stone Hall, "at least a hundred feet high").
# A room named for the dwarves anywhere else counts too.
FIRST_AREAS = ('Moria', 'the Ancient Broken Road', 'the Blue Mountains')
FIRST_NAMES = re.compile(r'\b(?:dwar\w+|durin\w*|khazad\w*|mazarbul|dwarrowdelf)\b', re.I)

# A name's words that say where in a place the room is, not which place.
POSITION = set('a an the of in at on to by near and north northern south southern east eastern west western northeast '
               'northwest southeast southwest northeastern northwestern southeastern southwestern end part corner side '
               'middle centre center central inner outer upper lower entrance edge half section wing inside within '
               'beside before behind along far end first second third fourth'.split())
LEVEL = 'nesw'
COLUMNS = ['order', 'tier', 'hall', 'hall_rooms', 'hall_tokens', 'score', 'key', 'room', 'name', 'area', 'space',
           'terrain', 'flags', 'sky', 'class', 'classes', 'noun', 'phrase', 'neighbours', 'seen_from']

_COMPILED = [(c, s, w, re.compile(p, re.I)) for c, s, w, p in CLASSES]
_GUARDS = [(c, why, re.compile(p, re.I)) for c, why, p in GUARDS]
_ROOM = re.compile(r'\b%s\b' % ROOM_NOUNS, re.I)
_THING = re.compile(r'\b%s\b' % THING_NOUNS, re.I)
_SENTENCE = re.compile(r'(?<=[.!?])\s+')
_SIDE = {'n': r'north\w*', 'e': r'east\w*', 's': r'south\w*', 'w': r'west\w*', 'u': r'above|overhead|upwards?',
         'd': r'below|beneath|downwards?'}
_SEEN = re.compile(r'\b(?:%s|%s|statues?|high|tall|tower\w*|huge|vast|enormous|immense|low|cramped|crawl\w*|shafts?|'
                   r'widens?|opens? (?:out|up|into)|narrows?)\b' % (OVER, PLACE), re.I)


def fold(text):
    return ' '.join((text or '').split())


def sentences(text):
    return [s for s in _SENTENCE.split(fold(text)) if s]


def clip(sentence, start, end, margin=70):
    """The match with a little of its sentence round it."""
    a, b = max(0, start - margin), min(len(sentence), end + margin)
    return ('...' if a else '') + sentence[a:b].strip() + ('...' if b < len(sentence) else '')


def noun_of(sentence, start, end):
    """What a told height is the height of: ('room', noun), ('thing', noun) or ('', '') where the sentence names
    neither. The nearest noun before the number wins ("the ceiling is lifted to thirty feet by pillars" is the
    ceiling's), and only where none comes before it the nearest after ("a ten foot high door")."""
    best = None
    for kind, pattern in (('room', _ROOM), ('thing', _THING)):
        for m in pattern.finditer(sentence):
            if start <= m.start() < end:
                continue
            after = m.start() >= end
            rank = (1 if after else 0, m.start() - end if after else start - m.end(), 0 if kind == 'thing' else 1)
            if best is None or rank < best[0]:
                best = (rank, kind, m.group(0).lower())
    if best and best[0][0] and re.search(r'\b(?:above|up|over)$', sentence[start:end]):
        return 'thing', 'above the ' + best[2]      # "a few feet above the shoreline, a tunnel": a thing's place, not a height
    return (best[1], best[2]) if best else ('', '')


def matches_of(name, text):
    """Every match of CLASSES in a room's description: dicts with class, sub, score, phrase (the matched words),
    context (a little of the sentence), noun and tied (a told height: what it is the height of), and the matches the
    GUARDS dropped as (class, why). A match in the name alone is no evidence and is not searched for."""
    kept, dropped, seen = [], [], set()
    for sentence in sentences(text):
        for cls, sub, score, pattern in _COMPILED:
            for m in pattern.finditer(sentence):
                why = next((w for c, w, g in _GUARDS if c in (cls, '*') and g.search(sentence)), '')
                if cls == 'MEASURED' and why:
                    # A sentence may give a length and a height: only the height's own words are held against the guard.
                    why = why if next(g for c, w, g in _GUARDS if w == why).search(m.group(0)) else ''
                if why:
                    dropped.append((cls, why))
                    continue
                if (cls, sub, sentence) in seen:
                    continue
                seen.add((cls, sub, sentence))
                row = {'class': cls, 'sub': sub, 'score': score, 'phrase': m.group(0), 'noun': '', 'tied': '',
                       'context': clip(sentence, m.start(), m.end())}
                if cls == 'MEASURED':
                    row['tied'], row['noun'] = noun_of(sentence, m.start(), m.end())
                    if row['tied'] == 'thing':
                        row['score'] = 1
                        row['sub'] = 'a thing\'s height'
                    elif not row['tied']:
                        row['score'] = 3
                kept.append(row)
    return kept, dropped


def stem(name):
    """A name without the words that say where in a place the room is: "Northern End of the Great Hall" -> "great hall"."""
    words = [w for w in re.findall(r"[a-z']+", name.lower()) if w not in POSITION]
    return ' '.join(words)


def similar(a, b):
    """How alike two descriptions are, 0 to 1, by their words (Jaccard)."""
    wa, wb = set(re.findall(r'[a-z]+', a.lower())), set(re.findall(r'[a-z]+', b.lower()))
    return len(wa & wb) / float(len(wa | wb)) if wa and wb else 0.0


# --- The world ----------------------------------------------------------------------------------------------------

class World:
    def __init__(self, map_path, readings=rr.READINGS, found=FOUND):
        self.mm = room_sky.stamp(rr.load(map_path))
        self.keys, self.index = rr.by_key(self.mm)
        self.sky, self.space = {}, {}
        if readings and os.path.isdir(readings):
            for key, row in rr.stored_readings([readings]).items():
                sky = (row.get('verdicts') or {}).get('sky')
                self.sky[key] = str(sky[0]) if isinstance(sky, list) and sky else ''
        if found and os.path.isfile(found):
            with open(found, encoding='utf-8') as handle:
                spaces = json.load(handle).get('bake', {}).get('spaces', {})
            for space in sorted(spaces, key=lambda s: -len(spaces[s].get('rooms', []))):      # the smallest wins
                for room in spaces[space].get('rooms', []):
                    self.space[int(room)] = space
        self.level = collections.defaultdict(set)       # ways north, east, south, west with no door, either way
        self.near = collections.defaultdict(dict)       # every way: {room: {neighbour: the side it lies on}}
        for i, r in self.mm.items():
            for d in rr.exit_dirs(r):
                for t in r['exs'][d]:
                    if t not in self.mm or t == i:
                        continue
                    self.near[i].setdefault(t, d)
                    self.near[t].setdefault(i, '')
                    if d in LEVEL and 'DOOR' not in r['xf'].get(d, ()):
                        self.level[i].add(t)
                        self.level[t].add(i)

    def sky_of(self, i):
        return self.sky.get(self.keys[i], '')

    def enclosed(self, i):
        return room_sky.covered(room_sky.of_room(self.mm[i])) or self.sky_of(i) in ENCLOSED_SKY

    def area(self, i):
        return rr.area_of(self.mm, i) or '(none)'

    def text(self, i):
        r = self.mm[i]
        return '\n'.join(p for p in (r['name'], r['desc'], r['contents'], r['note']) if p)

    def flags(self, i):
        r = self.mm[i]
        out = [r['flags'][k] for k in ('light', 'sundeath') if r['flags'].get(k)]
        ways = ''.join(d for d in 'ud' if d in rr.exit_dirs(r))
        if ways:
            out.append('ways:' + ways)
        return ' '.join(out)


def halls_of(world, candidates):
    """{room: hall id} for every room of a hall that holds a candidate, and {hall id: [rooms]}."""
    mm, parent = world.mm, {}

    def find(i):
        while parent.setdefault(i, i) != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    stems = {i: stem(mm[i]['name']) for i in mm}
    alike = collections.defaultdict(set)
    for i in mm:
        if not world.enclosed(i):
            continue
        for t in world.level[i]:
            if t > i and world.enclosed(t) and ((stems[i] and stems[i] == stems[t])
                                                or similar(mm[i]['desc'], mm[t]['desc']) >= SIMILAR):
                parent[find(i)] = find(t)
                alike[i].add(t)
                alike[t].add(i)
    # A room all of whose level ways lead into one group stands inside it: the statue in the hall's middle.
    for i in sorted(mm):
        if world.enclosed(i) and len(world.level[i]) >= 2 and not alike[i]:
            groups = {find(t) for t in world.level[i]}
            if len(groups) == 1 and all(alike[t] for t in world.level[i]):
                parent[find(i)] = groups.pop()
                for t in world.level[i]:
                    alike[i].add(t)
                    alike[t].add(i)
    groups = collections.defaultdict(list)
    for i in mm:
        if world.enclosed(i):
            groups[find(i)].append(i)
    halls = {}
    for rooms in groups.values():
        inside = [i for i in rooms if i in candidates]
        if not inside:
            continue
        if len(rooms) > MAX_HALL:       # a long tunnel of one name: the rooms near a candidate, in connected pieces
            keep, frontier = set(inside), set(inside)
            for _ in range(NEAR):
                frontier = {t for i in frontier for t in alike[i]} - keep
                keep |= frontier
            seen = set()
            for start in sorted(keep):
                if start in seen:
                    continue
                piece, queue = [], [start]
                seen.add(start)
                while queue:
                    i = queue.pop()
                    piece.append(i)
                    for t in alike[i] & keep:
                        if t not in seen:
                            seen.add(t)
                            queue.append(t)
                halls['h%d' % min(piece)] = sorted(piece)
        else:
            halls['h%d' % min(rooms)] = sorted(rooms)
    return {i: hall for hall, rooms in halls.items() for i in rooms}, halls


def seen_from(world, i):
    """What the rooms beside this one say of it: the sentences of a neighbour that name the side this room lies on
    and a word of height or size."""
    out = []
    for t in sorted(world.near[i]):
        side = world.near[t].get(i, '')
        if not side or t == i:
            continue
        way = re.compile(r'\b(?:%s)\b' % _SIDE[side], re.I)
        for sentence in sentences(world.mm[t]['desc']):
            if way.search(sentence) and _SEEN.search(sentence):
                out.append((t, sentence))
    return out


def build(world):
    """The rows of candidates.tsv, the halls and the counts."""
    mm = world.mm
    found, stats = {}, {'dropped_outdoor': collections.Counter(), 'guarded': collections.Counter(), 'rooms': len(mm), 'weak_alone': 0}
    for i in sorted(mm):
        r = mm[i]
        if rr.blank(r):
            continue
        kept, dropped = matches_of(r['name'], r['desc'])
        if not world.enclosed(i):
            for cls in {m['class'] for m in kept if m['class'] != 'OPEN_SKY'}:
                stats['dropped_outdoor'][cls] += 1
            continue
        for cls, why in dropped:
            stats['guarded']['%s: %s' % (cls, why)] += 1
        if any(m['sub'] not in WEAK_ALONE for m in kept):
            found[i] = kept
        elif kept:
            stats['weak_alone'] += 1
    of_room, halls = halls_of(world, found)
    for i in found:
        if i not in of_room:
            of_room[i] = 'h%d' % i
            halls['h%d' % i] = [i]
    rows = []
    hall_rank = {}
    for hall, rooms in halls.items():
        inside = [i for i in rooms if i in found]
        classes = {m['class'] for i in inside for m in found[i] if m['score'] > 1 or m['class'] != 'MEASURED'}
        best = max(sum(max(m['score'] for m in found[i] if m['class'] == c) for c in {m['class'] for m in found[i]})
                   for i in inside)
        score = best + min(len(inside) - 1, 5) * 0.5
        area = hall_area(world, rooms)
        first = area in FIRST_AREAS or any(FIRST_NAMES.search(mm[i]['name']) for i in rooms)
        if classes & set(TALL):
            tier = 1 if first else 2
        elif 'LOW' in classes:
            tier = 3
        else:
            tier = 4
        chars = len(json.dumps(bundle(world, hall, rooms, found), ensure_ascii=False, indent=1))
        hall_rank[hall] = (tier, -score, min(rooms), area, int(chars / CHARS_PER_TOKEN) + 1)
    order = {hall: n for n, hall in enumerate(sorted(hall_rank, key=lambda h: hall_rank[h][:3]), 1)}
    for hall in sorted(order, key=order.get):
        tier, score, _, area, tokens = hall_rank[hall]
        for i in sorted(halls[hall], key=lambda i: (-sum(m['score'] for m in found.get(i, [])), i)):
            if i not in found:
                continue
            ms = sorted(found[i], key=lambda m: -m['score'])
            near = []
            for t in sorted(world.near[i]):
                marks = [x for x, yes in (('hall', of_room.get(t) == hall), ('space', world.space.get(t) is not None and world.space.get(t) == world.space.get(i)),
                                          ('name', stem(mm[t]['name']) == stem(mm[i]['name'])), ('terrain', mm[t]['terrain'] == mm[i]['terrain'])) if yes]
                own = sorted({m['class'] for m in found.get(t, [])})
                near.append('%s%d %s (%s)%s' % (world.near[i][t] or '<', t, mm[t]['name'], ' '.join(marks) or '-', ' [%s]' % ' '.join(own) if own else ''))
            rows.append({
                'order': order[hall], 'tier': tier, 'hall': hall, 'hall_rooms': len(halls[hall]), 'hall_tokens': tokens,
                'score': '%.1f' % -score, 'key': world.keys[i], 'room': i, 'name': mm[i]['name'], 'area': world.area(i),
                'space': world.space.get(i, ''), 'terrain': mm[i]['terrain'], 'flags': world.flags(i), 'sky': world.sky_of(i),
                'class': ms[0]['class'], 'classes': ' '.join(sorted({m['class'] for m in ms})),
                'noun': '; '.join('%s:%s' % (m['tied'] or 'none', m['noun'] or '-') for m in ms if m['class'] == 'MEASURED'),
                'phrase': ' | '.join('%s (%s): %s' % (m['class'], m['sub'], m['context']) for m in ms),
                'neighbours': '; '.join(near),
                'seen_from': ' | '.join('%d %s: %s' % (t, mm[t]['name'], s) for t, s in seen_from(world, i))})
    stats['halls'] = halls
    stats['found'] = found
    stats['order'] = order
    return rows, stats


def room_card(world, i, found, full=True):
    r = world.mm[i]
    card = {'key': world.keys[i], 'room': i, 'name': r['name'], 'area': world.area(i), 'terrain': r['terrain'],
            'flags': world.flags(i), 'sky': world.sky_of(i), 'description': r['desc'].rstrip('\n')}
    for field in ('contents', 'note'):
        if r[field].strip():
            card[field] = r[field].rstrip('\n')
    card['exits'] = {rr.WORD[d]: ['%d %s' % (t, world.mm[t]['name']) for t in r['exs'][d] if t in world.mm]
                     + (['door'] if 'DOOR' in r['xf'].get(d, ()) else []) for d in rr.exit_dirs(r)}
    if i in found:
        card['matches'] = ['%s (%s%s): %s' % (m['class'], m['sub'], ', tied to %s "%s"' % (m['tied'], m['noun']) if m['noun'] else '',
                                              m['context']) for m in found[i]]
    return card


def hall_area(world, rooms):
    """The area most of a hall's rooms lie in: its readings go to readings/<that area's slug>.jsonl."""
    return collections.Counter(world.area(i) for i in rooms).most_common(1)[0][0]


def bundle(world, hall, rooms, found):
    """What a reader opens for one hall: its rooms in full, the rooms one way off in full, and what they say of it."""
    inside = set(rooms)
    around = sorted({t for i in rooms for t in world.near[i]} - inside)
    said = [{'from': '%d %s' % (t, world.mm[t]['name']), 'of': world.keys[i], 'sentence': s}
            for i in rooms for t, s in seen_from(world, i)]
    area = hall_area(world, rooms)
    return {'hall': hall, 'area': area, 'file': 'readings/%s.jsonl' % rr.slug(area),
            'rooms': [room_card(world, i, found) for i in rooms],
            'neighbours': [room_card(world, t, found) for t in around],
            'said_of_it_from_outside': said}


# --- Where a run stands -------------------------------------------------------------------------------------------

def listed():
    with open(TSV, encoding='utf-8', newline='') as handle:
        return list(csv.DictReader(handle, delimiter='\t'))


def read_halls(folder=READINGS):
    done = set()
    if os.path.isdir(folder):
        for name in sorted(os.listdir(folder)):
            if name.endswith('.jsonl'):
                with open(os.path.join(folder, name), encoding='utf-8') as handle:
                    for line in handle:
                        if line.strip():
                            done.add(json.loads(line).get('hall'))
    return done


def hall_rows(rows):
    """One row a hall, in the list's order: (hall, tier, rooms, tokens, area, name, classes)."""
    out, seen = [], {}
    for r in rows:
        if r['hall'] not in seen:
            seen[r['hall']] = len(out)
            out.append([r['hall'], str(r['tier']), int(r['hall_rooms']), int(r['hall_tokens']), r['area'], r['name'], set()])
        out[seen[r['hall']]][6] |= set(str(r['classes']).split())
    return out


def print_totals(rows, stats):
    halls = hall_rows(rows)
    by_class, by_area = collections.Counter(), collections.Counter()
    for r in rows:
        for c in str(r['classes']).split():
            by_class[c] += 1
        by_area[r['area']] += 1
    print('%d rooms of the map; %d candidate rooms in %d halls (%d of them several rooms)' % (
        stats['rooms'], len(rows), len(halls), sum(1 for h in halls if h[2] > 1)))
    print('by class (a room may be in several): ' + ', '.join('%s %d' % kv for kv in by_class.most_common()))
    measured = collections.Counter(n.split(':')[0] for r in rows for n in str(r['noun']).split('; ') if n)
    print('told heights by what they are tied to: ' + ', '.join('%s %d' % kv for kv in measured.most_common()))
    print('dropped, the room has the sky over it: ' + ', '.join('%s %d' % kv for kv in stats['dropped_outdoor'].most_common()))
    print('dropped, an echo and nothing else: %d rooms' % stats['weak_alone'])
    print('dropped by a guard: ' + ', '.join('%s %d' % kv for kv in stats['guarded'].most_common()))
    print('by area: ' + ', '.join('%s %d' % kv for kv in by_area.most_common(12)) + ' ... %d areas' % len(by_area))
    for tier in '1234':
        of = [h for h in halls if h[1] == tier]
        print('tier %s: %d halls, %d rooms in them, about %d tokens in' % (tier, len(of), sum(h[2] for h in of), sum(h[3] for h in of)))
    print('the first %d halls: about %d tokens in; the whole list: about %d' % (
        FIRST_SLICE, sum(h[3] for h in halls[:FIRST_SLICE]), sum(h[3] for h in halls)))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--bundle', default='')
    ap.add_argument('--next', nargs='?', const=1, type=int)
    ap.add_argument('--state', action='store_true')
    ap.add_argument('--totals', action='store_true')
    ap.add_argument('--out', default=TSV)
    a = ap.parse_args(argv)
    if a.next or a.state:
        done, halls = read_halls(), hall_rows(listed())
        if a.state:
            for tier in '1234':
                of = [h for h in halls if h[1] == tier]
                left = [h for h in of if h[0] not in done]
                print('tier %s: %d of %d halls read; %d left, about %d tokens in' % (
                    tier, len(of) - len(left), len(of), len(left), sum(h[3] for h in left)))
            return 0
        left = [h for h in halls if h[0] not in done][:a.next]
        for h in left:
            print('\t'.join([h[0], 'tier ' + h[1], '%d rooms' % h[2], '%d tokens' % h[3], h[4], h[5], ' '.join(sorted(h[6]))]))
        if not left:
            print('nothing left: every hall of the list is read')
        return 0
    if not a.map:
        ap.error('--map, or a map in the store')
    world = World(a.map)
    rows, stats = build(world)
    if a.bundle:
        if a.bundle not in stats['halls']:
            raise SystemExit('%s: no such hall (the `hall` column of candidates.tsv)' % a.bundle)
        text = json.dumps(bundle(world, a.bundle, stats['halls'][a.bundle], stats['found']), ensure_ascii=False, indent=1)
        sys.stdout.write(text + '\n')
        return 0
    if not a.totals:
        with open(a.out, 'w', encoding='utf-8', newline='') as handle:
            out = csv.DictWriter(handle, COLUMNS, delimiter='\t', extrasaction='ignore', lineterminator='\n')
            out.writeheader()
            out.writerows(rows)
    print_totals(rows, stats)
    return 0


if __name__ == '__main__':
    sys.exit(main())
