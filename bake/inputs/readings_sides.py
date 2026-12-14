#!/usr/bin/env python3
"""The readings' blocked sides as a generated overlay layer (TODO Y.2, docs/readings-proposals/sides.md step 1).

Writes data/overlays/readings_sides.json: a per-room `boundaries` override (MapPresentation.local_boundary()) for every
quoted `["blocked", side, by, basis, quote]` row of the stored readings (data/world/readings) on a compass side, mapped
onto the kinds the client draws today (OverlaySchema.BOUNDARY_KINDS):

  rock   cliffs, chasms, gorges, ravines, rock, rubble, boulders, scree, hills, ridges, mountains; a slope or bank of rock
  hedge  hedges, brush, bushes, undergrowth; thorns, brambles, thickets; forest, trees, woods; a fence; slopes and banks
         of earth (the bank kind, below)
  stone  only what is built: walls, ruins, buildings, a palisade

Natural sides never become stone: today's stone without a kit is a straight box on the cell's edge, and nothing natural
may stand on a straight line or a cell edge. Rock and hedge are drawn as bands across the edge that wander
(RoomBands.build_band(), RoomHedges.build_hedge_run()).

Left out, and counted in the report:
  - a side with a way through it: this room's own exit that way (MMapper's NO_EXIT flag closes it), or another room's
    exit the opposite way into this one. The words then describe the land beyond, not a side;
  - a side a shipped hand layer already sets, on this room or on the room across (the hand wins, as the layers stack);
  - a row whose basis is not quoted (`stated`, `implied`): guess, lore and context rows;
  - a row whose quote says far, distant or horizon: a view, not a side;
  - a diagonal or vertical side (the override has four);
  - water (river, lake, marsh...): the water bounds itself; sides.md's `none` would open a closed side, so not now;
  - a word off the list (ditch, ...);
Where several rows close one side the higher kind wins (stone over rock over hedge, MapPresentation.BOUNDARY_RANK).

Sea edges (TODO FIX.69(a)): a land room's side onto open water -- the sea, the gulf, a lake, a pond -- with no wall on it
gets `side_kinds` {side: {kind: "sea_edge", evidence}} (with `cliff` true where the room is a cliff top over it:
sea_cliff(), drawn as a face of rock down to the sea, SeaCliffs) and `boundaries` "none" there (open, the water drawn out from it:
MapPresentation.sea_edge(), InstanceSurround's sea). From any of:
  - the reading's quoted `["water", "where", "beside_<side>"]` with a quoted water kind of open water (OPEN_WATER);
  - the room's own words: a sentence naming the sea (SEA_WORDS: the sea, the gulf, the ocean, the bay, breakers, surf,
    waves crashing) and the side, not a view (VIEW: far, distant, seen, visible, a window...) nor a figure ("a sea of
    grass");
  - a room of the sea across: a room of water or shallows whose name or words speak of the sea, beside a room whose
    words do too (Tall Cliff 110681 over Roaring Surf, Rocky Shoreline 110593);
  - a waterfront's water sides (data/overlays/readings_place.json, FIX.73: a pier's, a dock's, a quay's);
  - the user's own (SEA_EDGES_BY_HAND: Small Beach 1770 onto the Sparkling Pond).
Never on a room of water, indoors or underground by terrain (INDOORS, TUNNEL, CAVERN), from a sentence about a river or
a likeness ("hills rise like a sea"), on a side with a
way through it (except a waterfront's own water side), on a side with a drawn land room across it, or where a hand
layer sets the side. A sea edge wins over a `blocked` row on the same side ("waves crash into the cliffs below you").

Finer kinds (TODO Y.10): beside the coarse kind, `side_kinds` {side: {kind, evidence, height?, along?}} names what the
side is, for RoomBands to draw its band: cliff (rock, where the words say cliff: the land
follows it, bake/land/landform_field.py), crag (rock: a low band of broken rock with scree at its foot, no drop; the user,
2026-10-04; written by no reading row since the veto went: a crag word is a cliff), scree (rock: rubble, boulders), ruin_wall (stone: a wall the
words call ruined or crumbling), thorns, wood_edge (forest, trees, fallen trunks, roots), brush (bushes, undergrowth,
weeds), fence (a fence, a palisade, stakes; hedge in the country, none in a town) and bank (hedge: a slope, bank, rise,
incline, mound, embankment, escarpment or earthen wall the words do not make rock -- a soft grassy or earthen rise whose
height the words give and which never makes a drop of its own, the land deciding any; written on level land too, which
rock is not; not in the mountains, a town, under rock or a roof, nor on a room of water with no land across; the user,
2026-10-04), the highest of FINE_RANK where one side has several;
`height` low or high and `along` (a part of the side: "west half", "east end") only where the words say so (height_of(),
along_of()). None under rock or a roof. Hedge-and-gate (the user, 2026-10-04): a door in open country (no town's room
round it) whose name or words of that side call it a gate, a wicket or a fence, not an iron, stone or named great gate,
gets {kind fence or hedge, gate: true, evidence} and `boundaries` hedge on both rooms of the door (gate_sides()), drawn
as a fence or hedge band with a wooden gate instead of a stone arch. Each entry's `note` is its provenance: the source (reading), the side, the reading's word, its basis and its
quote. The layer loads in MapOverlay.DEFAULTS over found.json and the regions and under readings.json, spaces.json and
everything else, so every hand side wins.

  python3 tools/readings_sides.py [--map=$MUME_MAP] [--out=data/overlays/readings_sides.json]
      [--report=<file.json>] [--dry-run]
"""
import argparse
import collections
import json
import os
import re
import sys

from bake.shared import exit_rule, found_layer  # noqa: E402
from bake.inputs import drawn_rooms as rd, room_reading as rr  # noqa: E402
from bake.inputs import landform_facts as lf  # noqa: E402  (relief cliff rows as blocked sides)
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.shared import vocab  # noqa: E402
from bake.shared import words as word_lists  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_sides.json')
SIDES = vocab.letters(4)
OPPOSITE = vocab.opposite(4, as_letters=True)
SIDE_NAME = {v: k for k, v in SIDES.items()}
# MMapper's grid: north is +y, east is +x.
STEP = {'n': (0, 1), 's': (0, -1), 'e': (1, 0), 'w': (-1, 0)}
QUOTED = ('stated', 'implied')
RANK = {'none': 0, 'hedge': 1, 'rock': 2, 'stone': 3}
FAR = re.compile(r'\b(?:far|distant|distance|horizon)\b', re.I)
# The reading's `by` -> (the coarse kind written in `boundaries`, the finer kind written in `side_kinds` (Y.10), '' for
# none). Water maps to no kind: it is skipped and counted. Hills, ridges and mountains stay plain rock (the rock band), a
# hedge plain hedge; slopes and banks are the bank kind over hedge (bank_or_rock() makes one of rock plain rock again).
MAP = {
    'cliff': ('rock', 'cliff'), 'chasm': ('rock', 'cliff'), 'gorge': ('rock', 'cliff'), 'ravine': ('rock', 'cliff'),
    'precipice': ('rock', 'cliff'), 'crag': ('rock', 'cliff'), 'drop': ('rock', 'cliff'),
    'rock': ('rock', 'scree'), 'boulder': ('rock', 'scree'), 'rubble': ('rock', 'scree'), 'scree': ('rock', 'scree'),
    'stone': ('rock', 'scree'), 'mountain': ('rock', ''), 'hill': ('rock', ''), 'slope': ('hedge', 'bank'),
    'bank': ('hedge', 'bank'), 'riverbank': ('hedge', 'bank'), 'embankment': ('hedge', 'bank'), 'rise': ('hedge', 'bank'),
    'escarpment': ('hedge', 'bank'), 'incline': ('hedge', 'bank'), 'mound': ('hedge', 'bank'), 'dike': ('hedge', 'bank'),
    'dyke': ('hedge', 'bank'), 'levee': ('hedge', 'bank'), 'berm': ('hedge', 'bank'), 'earthwork': ('hedge', 'bank'),
    'ridge': ('rock', ''), 'rockface': ('rock', 'cliff'), 'face': ('rock', 'cliff'),
    'wall': ('stone', ''), 'ruin': ('stone', 'ruin_wall'), 'building': ('stone', ''), 'palisade': ('hedge', 'fence'),
    'fence': ('hedge', 'fence'), 'corral': ('hedge', 'fence'), 'paling': ('hedge', 'fence'),
    'hedge': ('hedge', ''), 'hedgerow': ('hedge', ''), 'brush': ('hedge', 'brush'), 'bush': ('hedge', 'brush'),
    'bushes': ('hedge', 'brush'), 'undergrowth': ('hedge', 'brush'), 'shrub': ('hedge', 'brush'),
    'foliage': ('hedge', 'brush'), 'plant': ('hedge', 'brush'), 'plant life': ('hedge', 'brush'),
    'thick plant life': ('hedge', 'brush'), 'weed': ('hedge', 'brush'),
    'thorn': ('hedge', 'thorns'), 'bramble': ('hedge', 'thorns'), 'thicket': ('hedge', 'thorns'),
    'briar': ('hedge', 'thorns'),
    'forest': ('hedge', 'wood_edge'), 'tree': ('hedge', 'wood_edge'), 'wood': ('hedge', 'wood_edge'),
    'woods': ('hedge', 'wood_edge'), 'trunk': ('hedge', 'wood_edge'), 'log': ('hedge', 'wood_edge'),
    'oak': ('hedge', 'wood_edge'), 'root': ('hedge', 'wood_edge'), 'branch': ('hedge', 'wood_edge'),
    'roots and branches': ('hedge', 'wood_edge'),
    'hillside': ('hedge', 'bank'), 'talus': ('rock', 'scree'), 'debris': ('rock', 'scree'), 'fissure': ('rock', 'cliff'),
    'outcrop': ('rock', 'scree'), 'outcropping': ('rock', 'scree'), 'slab': ('rock', 'scree'),
    'barricade': ('stone', ''), 'stake': ('hedge', 'fence'),
    'vegetation': ('hedge', 'brush'), 'vine': ('hedge', 'thorns'),
    'river': ('', 'water'), 'water': ('', 'water'), 'marsh': ('', 'water'), 'swamp': ('', 'water'),
    'lake': ('', 'water'), 'stream': ('', 'water'), 'sea': ('', 'water'), 'pool': ('', 'water'),
}
# The finer kinds (Y.10, OverlaySchema.SIDE_KINDS) and the coarse kind each is written with; where one side has rows of
# several, the highest here wins among those of the side's coarse kind.
FINE_RANK = ['bank', 'brush', 'thorns', 'wood_edge', 'fence', 'scree', 'crag', 'ruin_wall', 'cliff']
FINE_COARSE = {'cliff': 'rock', 'crag': 'rock', 'scree': 'rock', 'ruin_wall': 'stone', 'thorns': 'hedge',
               'wood_edge': 'hedge', 'brush': 'hedge', 'fence': 'hedge', 'bank': 'hedge', 'hedge': 'hedge'}
# A slope or bank the words make rock (a rock slope, scree slopes, debris-choked banks) is plain rock, not the soft bank;
# an earthen wall is a bank.
EARTHEN = re.compile(r'\bearth(?:en)?\b', re.I)
# Where a slope or bank stays plain rock: the mountains, a town, under rock or a roof.
NO_BANK_TERRAIN = ('MOUNTAINS', 'CITY', 'TUNNEL', 'CAVERN', 'INDOORS', 'UNDERWATER')
# A built wall the words call ruined is a ruin wall (low broken stone with gaps).
RUINED = re.compile(r'\b(?:ruin\w*|crumbl\w*|tumbl\w*|broken|collapsed|fallen|decay\w*|remains|half-buried|'
                    r'overgrown)\b', re.I)
# How high a side stands, from its words: knee- or waist-high is low; tall, sheer... high.
LOW_WORDS = re.compile(r'\b(?:knee|waist|ankle|hip)[- ]high\b|\b(?:low|short|small|stunted|squat)\b', re.I)
HIGH_WORDS = re.compile(r'\b(?:tall|high|towering|sheer|great|huge|massive|lofty|immense|enormous|soaring|giant|'
                        r'vertical)\b', re.I)
# A side the words limit to a part of it ("the western half", "the east end", "the north-west corner").
ALONG_WORDS = re.compile(r'\b(north|south|east|west)(?:ern)?(?:[- ](north|south|east|west)(?:ern)?)?\s+'
                         r'(half|end|part|corner|side of the (?:north|south|east|west))\b', re.I)
# Under rock or a roof (the room's sky, bake/inputs/sky.py) a side is the cave's or the building's wall: no finer kind there (no band is drawn indoors).
WATER_ENCLOSED = ('UNDERWATER',)   # under the water: no band either (the water question, room.water, its own row after FIX.800 step 5)
# Hedge-and-gate (the user, 2026-10-04): a door in open country its name or words call a gate, a wicket or a fence.
GATE_NAME = re.compile(r'gate|wicket|fence', re.I)
GATE_WORDS = re.compile(r'\b(?:gates?|gateway|wicket|fence[sd]?|fencegate)\b', re.I)
NOT_WOODEN_GATE = re.compile(r'iron|metal|steel|stone|marble|granite|rust\w*|portcullis|grat(?:e|ing)|grille|bars|'
                             r'wall|citadel|castle|city|town|fortress|watergate|massive|tower', re.I)
FENCE_GATE = re.compile(r'\b(?:fence\w*|palings?|corral|stakes?|posts?|rails?|paddock|pen)\b', re.I)
NAMED_GATE = re.compile(r'\bGates?\b|\bpaved\b')
HEDGE_GATE = re.compile(r'\bhedge\w*|\bbush\w*|\bthicket', re.I)
TOWN_TERRAIN = ('CITY', 'INDOORS')
NOT_OPEN = ('CITY', 'INDOORS', 'TUNNEL', 'CAVERN', 'WATER', 'SHALLOW', 'RAPIDS', 'UNDERWATER')


# A "wall" the words make natural (a rock wall, the walls of a cavern, walls of natural earth) is rock; one they
# make built (a dry stone wall, hewn, piled, crumbling) stays stone, and so does a wall they say nothing more of,
# except in the mountains, the hills and underground, where it is rock.
# Walls by the words, natural or built (review 2026-10-18 E14, 8077 On a River: "Huge stone walls border the river both
# north and south, imprisoning it" stood as masonry in the gorge): in a natural room (not CITY or INDOORS) whose words
# name nothing built (BUILT_WORDS), stone walls, walls of rock or stone, rock walls and a canyon's, a gorge's, a cliff's
# or a valley's walls (SIDES_NATURAL_PHRASE) are the land's cliff, rock, never a built wall, where the words name the land
# (LAND_WORDS). A single "stone wall" is built (Abandoned Ranch, A low stone wall, an artificial cliff). The client reads the same rule
# for its border accents (RoomBorders.natural_walls(), the same two lists).
BUILT_WALL = re.compile(r'\b(?:built|hewn|carved|dry stone|stone walls?|stonewall|piled|mortar|crumbling|repaired|'
                        r'ruined|decaying|bricks?|masonry|town|city)\b', re.I)
# The land the words must name for their walls to be its own: a river's, a gorge's, a mountain's.
LAND_WORDS = re.compile(r'\b(?:rivers?|gorges?|canyons?|cliffs?|valleys?|ravines?|chasms?|mountains?|mountainside|rocks|'
                        r'crags?|precipices?)\b', re.I)
BUILT_WORDS = re.compile(r'\b(?:built|mortar\w*|masonry|gates?|gateway|battlements?|dry[- ]?stone|fields?|gardens?|'
                         r'(?:old|ancient|low|short|mossy|crumbling|ruined|tumbled|broken|artificial) (?:stone )?walls?|'
                         r'bricks?|hewn|carved|piled|artificial|town|city|castles?|forts?|fortress\w*|halls?|chambers?|'
                         r'roadway|ranch|farm\w*|buildings?|towers?|pens?|walled|sheep|cattle|graz\w*|pastures?)\b', re.I)
WOODEN = re.compile(r'\b(?:fence|stakes|palisade)\b', re.I)
WILD_TERRAIN = ('MOUNTAINS', 'HILLS', 'TUNNEL', 'CAVERN')
# A quoted rock or cliff row closes its side whatever the land under it (FEAT.226: the 2026-10-03 flat-land veto, rock only where
# height.bin already stepped, is gone; the land follows the closed side: bake/land/landform_field.py).
# Sea edges (FIX.69(a)).
WATER_TERRAIN = ('WATER', 'SHALLOW', 'RAPIDS', 'UNDERWATER')
OPEN_WATER = {'sea', 'gulf', 'ocean', 'bay', 'lake', 'pond', 'lagoon', 'harbour', 'harbor', 'mere', 'tarn', 'cove'}
SEA_WORDS = re.compile(r'\b(?:sea|seas|gulf|ocean|breakers|surf|bay)\b'
                       r'|\bwaves?\b.{0,30}\b(?:crash|batter|break|lap|pound|roll)'
                       r'|\b(?:crash|batter|break|lap|pound)\w*\b.{0,20}\bwaves?\b', re.I)
NOT_SEA = re.compile(r'\bsea[- ]?breeze|\b(?:sea|ocean)s? of\b|\bsea[- ]?level|\bwaves? of\b|\b(?:like|as) an? (?:sea|ocean)\b|\bat bay\b|\b(?:scenes?|depict\w*|decorat\w*|paint\w*|tapestr\w*|mosaics?|images?|to mind)\b'
                     r'|\b(?:river|stream|brook|creek)\b', re.I)
VIEW = re.compile(r'\b(?:far|distant|distance|horizon|see|seen|sees|visible|view|glimpse|spot|imagine|eyes|window|'
                  r'towards?|facing|map|painting|carved)\b', re.I)
SIDE_WORD = {'n': r'north(?!\s*-?\s*(?:east|west))', 's': r'south(?!\s*-?\s*(?:east|west))',
             'e': r'(?<!north)(?<!south)(?<!north-)(?<!south-)east', 'w': r'(?<!north)(?<!south)(?<!north-)(?<!south-)west'}
# A sea edge from a cliff top (the user, 2026-10-04, FIX.69(a)'s question 2: "Yes, cliff face to the water"): the room's
# name says cliff, or a sentence of its words names a cliff or a sheer drop with the room above it (below, its base, a
# drop, the land vanishing or ending abruptly). Not a cliff seen from its foot ("waterfalls dance down the cliff walls").
CLIFF_NAME = re.compile(r'\bcliffs?\b', re.I)
CLIFF_TOP = re.compile(r'\b(?:below|beneath|base|drop\w*|vanish\w*|ends? abruptly|above)\b', re.I)
# Under a roof or rock (the room's sky, bake/inputs/sky.py) the water's edge is the cave's or the building's to draw: no sea edge from any source.
# The sea's hand list (the user, 2026-10-04): every room whose sides open on the sea, and how. data/overlays/
# sea_sides_hand.json, {"rooms": {"<map room id>": {"treatment": "open_sea"|"sea_cliff", "sides": [...] (default every
# side without a way), "through_way": bool, "evidence": "..."}}}. open_sea: open water, no rock, hedge or band;
# sea_cliff: a face of rock down to the sea with a rocky edge along its top (SeaCliffs). Extend it there.
TREATMENT_CLIFF = 'treatment: sea_cliff'


def load_sea_hand(path=None):
    """The sea's hand list by map room id (bake.inputs.hand_layers "sea_sides", data/overlays/sea_sides_hand.json), {} without the file."""
    from bake.inputs import hand_layers
    return {str(k): v for k, v in (hand_layers.read(path or "sea_sides").get('rooms') or {}).items()}


# FIX.302 (the user, 2026-10-26, at 15679 Narrow Field beside 15667's "A low, jagged wall running from the eastern cliff":
# "The description states - a wall of jagged rocks. Why is there still a city wall?"): a wall is also the land's rock
# where the room's words name nothing built (BUILT_WORDS, BUILT_WALL) and either its own sentence makes it so (jagged,
# rocky, a gorge's, a cavern's: WALL_SENTENCE_ROCK), or it bounds water (a river's or an underground lake's walls, not
# boarded up, WOODWORK, nor a basement's, BUILT_PLACE), or it stands in the mountains with no masonry named (MASONRY:
# "crumbling walls" of a basin a cataclysm made, 16357 On a Blasted Ridge).
WALL_SENTENCE_ROCK = re.compile(r'\b(?:jagged|rocky|rocks?|craggy|basalt|caverns?|caves?|gorges?|canyons?|ravines?|'
                                r'chasms?|natural)\b', re.I)
WOODWORK = re.compile(r'\b(?:boarded|planks?|wood\w*|timbers?)\b', re.I)
# Water a building holds (9203 Flooded Basement: "walls in every direction"): its walls are built.
BUILT_PLACE = re.compile(r'\b(?:basements?|cellars?|sewers?|cisterns?|vaults?|dungeons?|crypts?)\b', re.I)
MASONRY = re.compile(r'\b(?:built|hewn|carved|dry stone|stonewall|piled|mortar|bricks?|masonry|town|city|castles?|'
                     r'forts?|fortress\w*|battlements?|gates?|towers?)\b', re.I)


def wall_sentence(quote, words):
    """The sentence of `words` that holds `quote`, else the quote itself."""
    for sentence in re.split(r'(?<=[.!?])\s+', ' '.join((words or '').split())):
        if quote and quote in sentence:
            return sentence
    return quote


def land_wall(quote, terrain, words):
    """FIX.302: whether a wall the reading names is the land's rock by its sentence, its water or its mountains."""
    text = '%s %s' % (words or '', quote)
    if terrain in TOWN_TERRAIN or BUILT_WORDS.search(text) or BUILT_WALL.search(text):
        return terrain == 'MOUNTAINS' and not MASONRY.search(text)
    sentence = wall_sentence(quote, words)
    if terrain in WATER_TERRAIN and not WOODWORK.search(sentence):
        return not BUILT_PLACE.search(words or '')
    return terrain == 'MOUNTAINS' or bool(WALL_SENTENCE_ROCK.search(sentence))


def natural_walls(text, terrain):
    """Whether the walls `text` names are the land's cliff (SIDES_NATURAL_PHRASE in a natural room whose words name nothing
    built, BUILT_WORDS), never a built wall."""
    return terrain not in TOWN_TERRAIN and bool(word_lists.SIDES_NATURAL_PHRASE.search(text or '')) and not BUILT_WORDS.search(text or '')


def natural_room_walls(quote, by, terrain, words):
    """natural_walls() of a reading's quote, with the room's whole `words` naming the land (LAND_WORDS) and nothing built."""
    return natural_walls(quote + ' ' + by, terrain) and bool(LAND_WORDS.search(words or '')) \
        and not BUILT_WORDS.search(words or '')


def mapped(by, quote='', terrain='', words=''):
    """The reading's `by` -> (coarse kind, finer kind), or ('', '') off the list: the whole value, then its last word,
    each also without a plural s or es; a wall by its words (SIDES_NATURAL_WALL, BUILT_WALL, RUINED, natural_walls() over the
    room's `words`) and the room's terrain."""
    by = (by or '').lower().strip().replace('_', ' ')
    found = mapped_word(by)
    if found[0] == 'stone' and found[1] == '' and by.split()[-1].rstrip('s') == 'wall':
        if WOODEN.search(quote):
            return mapped_word(WOODEN.search(quote).group(0).lower())
        if natural_room_walls(quote, by, terrain, words) or land_wall(quote, terrain, words):
            return ('rock', '')
        if BUILT_WALL.search(quote) or RUINED.search(by):
            return ('stone', 'ruin_wall') if RUINED.search(quote) or RUINED.search(by) else found
        if EARTHEN.search(by) or EARTHEN.search(quote):
            return bank_or_rock(by, quote, terrain)
        if word_lists.SIDES_NATURAL_WALL.search(by) or word_lists.SIDES_NATURAL_WALL.search(quote) or terrain in WILD_TERRAIN:
            return ('rock', '')
    if found[1] == 'bank':
        return bank_or_rock(by, quote, terrain)
    return found


def bank_or_rock(by, quote, terrain):
    """A slope, a bank or an earthen wall: the soft bank kind over hedge, or plain rock (as before Y.10's bank) where
    the words make it rock (SIDES_ROCKY) or the room is the mountains', a town's, a cave's or a building's (NO_BANK_TERRAIN)."""
    if word_lists.SIDES_ROCKY.search(by) or word_lists.SIDES_ROCKY.search(quote) or terrain in NO_BANK_TERRAIN:
        return ('rock', '')
    return ('hedge', 'bank')


def height_of(quote):
    """'low' or 'high' where the words say how high the side stands, '' where they do not."""
    if re.search(r'\b(?:knee|waist|ankle|hip)[- ]high\b', quote, re.I):
        return 'low'
    if HIGH_WORDS.search(quote):
        return 'high'
    if LOW_WORDS.search(quote):
        return 'low'
    return ''


def along_of(quote, side):
    """The part of side `side` (a compass name) the words limit it to ("west half", "east end"), '' where they do not:
    a part along the side, so for a north or south side only west or east, and the other way round."""
    across = ('west', 'east') if side in ('north', 'south') else ('north', 'south')
    for match in ALONG_WORDS.finditer(quote):
        first, second, what = match.group(1).lower(), (match.group(2) or '').lower(), match.group(3).lower()
        part = first if first in across else second if second in across else ''
        if not part:
            continue
        if what == 'half':
            return part + ' half'
        if what in ('end', 'corner'):
            return part + ' end'
    return ''


def mapped_word(by):
    words = by.split()
    for word in [by] + ([words[-1]] if words else []):
        for form in (word, word[:-1] if word.endswith('s') else word, word[:-2] if word.endswith('es') else word):
            if form in MAP:
                return MAP[form]
    return ('', '')


def closed_ways(mm):
    """(room, direction) -> True where a way leads through that side: the room's own exit (not NO_EXIT) that way, or
    another room's exit the opposite way into it."""
    ways = set()
    for i, room in mm.items():
        for d, targets in room['exs'].items():
            if d not in STEP or not exit_rule.is_exit(room['xf'].get(d, ())):
                continue
            ways.add((i, d))
            for t in targets:
                ways.add((t, OPPOSITE[d]))
    return ways


def across(mm, at_index, i, d):
    """The rooms beside room i across its side d: on the grid, and the ones an exit either way joins through it."""
    x, y, z = mm[i]['at']
    dx, dy = STEP[d]
    out = set(at_index.get((x + dx, y + dy, z), ()))
    out.update(t for t in mm[i]['exs'].get(d, ()) if t in mm)
    return out




def hand_sides(paths):
    """Overlay key -> {side name: (kind, layer file)} from the shipped hand layers' rooms."""
    out = {}
    for path in paths:
        if not os.path.exists(path) and not found_layer.is_found(path):
            continue
        rooms = (found_layer.load(path) if found_layer.is_found(path) else store_paths.read_json(path)).get('rooms', {})
        for key, entry in (rooms.items() if isinstance(rooms, dict) else ()):
            for side, kind in ((entry or {}).get('boundaries') or {}).items() if isinstance(entry, dict) else ():
                out.setdefault(key, {})[side] = (kind, os.path.basename(path))
    return out


def sentences(text):
    return [t for t in re.split(r'(?<=[.!?])\s+', ' '.join((text or '').split())) if t]


def sea_cliff(room):
    """The words that make a room a cliff top over its sea edges (CLIFF_NAME, SIDES_CLIFF_WORDS with CLIFF_TOP), '' for none."""
    if CLIFF_NAME.search(room.get('name', '')):
        return 'name "%s"' % room.get('name', '')
    for sentence in sentences(room.get('desc', '')):
        if word_lists.SIDES_CLIFF_WORDS.search(sentence) and CLIFF_TOP.search(sentence):
            return 'words: "%s"' % sentence[:140]
    return ''


def sea_said(room):
    """Whether a room's name or words speak of the sea (SEA_WORDS, not NOT_SEA), in any sentence."""
    return any(SEA_WORDS.search(t) and not NOT_SEA.search(t) for t in [room.get('name', '')] + sentences(room.get('desc', '')))


def sea_edges(mm, keys, readings, waterfronts, hand, at_index, ways, census):
    """(key, side name) -> [provenance...] for the sides onto open water (see the module's "Sea edges")."""
    index = {k: i for i, k in keys.items()}
    found = collections.defaultdict(list)

    def land_across(i, d):
        x, y, z = mm[i]['at']
        dx, dy = STEP[d]
        return any(mm[j].get('terrain', '') not in WATER_TERRAIN for j in at_index.get((x + dx, y + dy, z), ()))

    def offer(i, d, why, through_way=False):
        key = keys[i]
        side = SIDE_NAME[d]
        if mm[i].get('terrain', '') in WATER_TERRAIN or room_sky.covered(room_sky.of_room(mm[i])):
            return
        if (i, d) in ways and not through_way:
            census['sea edge: a way through that side, not applied'] += 1
            return
        if land_across(i, d):
            census['sea edge: a land room across, not applied'] += 1
            return
        if side in hand.get(key, {}) or any(SIDE_NAME[OPPOSITE[d]] in hand.get(keys.get(j, ''), {})
                                            for j in across(mm, at_index, i, d)):
            census['sea edge: a hand layer sets the side, the hand wins'] += 1
            return
        if why not in found[(key, side)]:
            found[(key, side)].append(why)

    # Only the hand list (load_sea_hand(), data/overlays/sea_sides_hand.json) and the waterfronts' water sides: the user,
    # 2026-10-04, "Shoreline rule is a mistake and only exceptions should be treated differently". A side with no exit
    # keeps its usual wall or side kind otherwise.
    for rid, entry in sorted(load_sea_hand().items()):
        i = rid if rid in mm else (int(rid) if rid.isdigit() and int(rid) in mm else None)
        if i is None or i not in keys:
            census['sea hand list: room not on the map'] += 1
            continue
        key = keys[i]
        treatment = entry.get('treatment', 'open_sea')
        sides = entry.get('sides') or [SIDE_NAME[d] for d in STEP]
        why = 'hand (%s): %s' % (treatment, entry.get('evidence', ''))
        for side in sides:
            d = SIDES.get(side)
            if d is None:
                continue
            if (i, d) in ways and not entry.get('through_way', False):
                census['sea hand list: a way through that side, left as it is'] += 1
                continue
            if side in hand.get(key, {}):
                census['sea hand list: a hand layer sets the side, the hand wins'] += 1
                continue
            if why not in found[(key, side)]:
                found[(key, side)].append(why)
            if treatment == 'sea_cliff' and TREATMENT_CLIFF not in found[(key, side)]:
                found[(key, side)].append(TREATMENT_CLIFF)
    for key, entry in sorted(waterfronts.items()):
        i = index.get(key)
        front = (entry or {}).get('waterfront') or {}
        if i is None or not front:
            continue
        for side in front.get('water_sides', []):
            if side in SIDES:
                offer(i, SIDES[side], 'waterfront: %s water side (readings_place.json)' % front.get('kind', ''), True)
    return found


def plan(mm, keys, readings, hand, waterfronts=None):
    """The layer's rooms and the report. `readings`: overlay key -> stored reading; `hand`: hand_sides(); `waterfronts`: readings_place.json's rooms (FIX.73), or None."""
    index = {k: i for i, k in keys.items()}
    at_index = collections.defaultdict(list)
    for i, room in mm.items():
        at_index[tuple(room['at'])].append(i)
    ways = closed_ways(mm)
    census, kinds_wanted, off_list = collections.Counter(), collections.Counter(), collections.Counter()
    chosen = {}   # (key, side) -> [kind, [provenance...], wanted set]
    for key in sorted(readings):
        i = index.get(key)
        if i is None:
            census['room not on the map'] += 1
            continue
        census['relief cliff/drop rows with no compass side (wait for a sides reading)'] += lf.no_side(readings[key])
        relief = lf.blocked_rows(readings[key])
        census['relief cliff/drop sides read as a blocked cliff row'] += len(relief)
        for row in (readings[key].get('features') or []) + relief:
            if not rr.is_row(row) or row[0] != 'blocked':
                continue
            side, by, basis = str(row[1]).lower(), str(row[2]), str(row[3])
            quote = ([e for e in row[4:] if isinstance(e, str)] or [''])[0]
            d = SIDES.get(side)
            if basis not in QUOTED:
                census['not quoted (guess, lore, context): dropped'] += 1
                continue
            if not d:
                census['diagonal or vertical side: counted only'] += 1
                continue
            if FAR.search(quote):
                census['a view (far, distant, horizon): dropped'] += 1
                continue
            terrain = mm[i].get('terrain', '')
            kind, want = mapped(by, quote, terrain, '%s. %s' % (mm[i].get('name') or '', mm[i].get('desc') or ''))
            # A bank under the surface, or on a room of water with no land across that side (the band lies on the land),
            # is plain rock as before.
            if want == 'bank' and (mm[i]['at'][2] < 0 or terrain in WATER_TERRAIN and not any(
                    mm[j].get('terrain', '') not in WATER_TERRAIN for j in across(mm, at_index, i, d))):
                census['a bank under the surface or in water with no land across: plain rock'] += 1
                kind, want = 'rock', ''
            if (i, d) in ways:
                census['a way through that side: not applied'] += 1
                continue
            if side in hand.get(key, {}) or any(SIDE_NAME[OPPOSITE[d]] in hand.get(keys.get(j, ''), {})
                                                for j in across(mm, at_index, i, d)):
                census['a hand layer sets the side: the hand wins'] += 1
                continue
            if want:
                kinds_wanted[want] += 1
            if not kind:
                if want == 'water':
                    census['water: the water bounds itself, not written'] += 1
                else:
                    census['word off the list: not written'] += 1
                    off_list[by.lower().strip()] += 1
                continue
            # The finer kind (Y.10) only where a band is drawn: not under rock or a roof; a palisade or a fence in a town
            # stays the town's (FIX.57).
            fine = want if want in FINE_COARSE else ''
            if fine and (room_sky.covered(room_sky.of_room(mm[i])) or terrain in WATER_ENCLOSED or mm[i]['at'][2] < 0):
                census['finer kind under rock or a roof: coarse kind only'] += 1
                fine = ''
            if fine == 'fence' and terrain in TOWN_TERRAIN:
                census['a fence in a town: the town\'s, coarse kind only'] += 1
                fine = ''
            census['written'] += 1
            entry = chosen.setdefault((key, side), [kind, [], set(), []])
            if RANK[kind] > RANK[entry[0]]:
                entry[0] = kind
            entry[1].append('%s %s (%s) "%s"' % (side, by, basis, quote))
            if want:
                entry[2].add(want)
            if fine:
                entry[3].append((fine, by, basis, quote))
    seas = sea_edges(mm, keys, readings, waterfronts or {}, hand, at_index, ways, census)
    rooms = {}
    by_kind, wanted_sides = collections.Counter(), collections.Counter()
    fine_kinds, fine_parts, fine_rooms = collections.Counter(), collections.Counter(), collections.defaultdict(list)
    for (key, side), why in sorted(seas.items()):
        if (key, side) in chosen:
            census['sea edge over a blocked row on the same side'] += 1
            del chosen[(key, side)]
        room = rooms.setdefault(key, {'boundaries': {}, 'note': []})
        room['boundaries'][side] = 'none'
        cliff = TREATMENT_CLIFF in why
        entry = {'kind': 'sea_edge', 'evidence': ' | '.join(w for w in why if w != TREATMENT_CLIFF)}
        if cliff:
            entry['cliff'] = True
            fine_rooms['sea cliff'].append('%s %s %s' % (index[key], side, mm[index[key]].get('name', '')))
            census['sea edge from a cliff top (a face down to the sea)'] += 1
        room.setdefault('side_kinds', {})[side] = entry
        room['note'].append('%s sea edge%s' % (side, ' from a cliff top' if cliff else ''))
        by_kind['sea_edge'] += 1
    for (key, side), (kind, prov, wanted, fines) in sorted(chosen.items()):
        room = rooms.setdefault(key, {'boundaries': {}, 'note': []})
        room['boundaries'][side] = kind
        room['note'].append('%s %s from %s' % (side, kind, '; '.join(prov)))
        by_kind[kind] += 1
        for w in wanted:
            wanted_sides[w] += 1
        fines = [f for f in fines if FINE_COARSE[f[0]] == kind]
        if fines:
            best = max(FINE_RANK.index(f[0]) for f in fines)
            picked = [f for f in fines if FINE_RANK.index(f[0]) == best]
            fine = picked[0][0]
            entry = {'kind': fine, 'evidence': ' | '.join('%s (%s) "%s"' % (by, basis, quote) for _, by, basis, quote in picked)}
            quotes = ' '.join(quote for _, _, _, quote in picked)
            height = height_of(quotes)
            if height:
                entry['height'] = height
                fine_parts['height ' + height] += 1
            along = along_of(quotes, side)
            if along:
                entry['along'] = along
                fine_parts['along'] += 1
            room.setdefault('side_kinds', {})[side] = entry
            fine_kinds[fine] += 1
            fine_rooms[fine].append("%s %s %s" % (index.get(key), side, mm[index[key]].get("name", "") if key in index else ""))
    gates = gate_sides(mm, keys, at_index, hand, rooms, census)
    for (key, side), entry in sorted(gates.items()):
        room = rooms.setdefault(key, {'boundaries': {}, 'note': []})
        room['boundaries'][side] = 'hedge'
        room.setdefault('side_kinds', {})[side] = entry
        room['note'].append('%s %s gate from %s' % (side, entry['kind'], entry['evidence']))
        by_kind['hedge'] += 1
        fine_kinds['%s with a gate' % entry['kind']] += 1
        fine_rooms["gate"].append("%s %s %s" % (index.get(key), side, mm[index[key]].get("name", "") if key in index else ""))
    for key, room in rooms.items():
        room['note'] = 'reading (tools/readings_sides.py, Y.2, Y.10): ' + ' | '.join(room['note'])
    report = {
        'rooms written': len(rooms), 'sides written': sum(by_kind.values()),
        'sides by kind': dict(sorted(by_kind.items())),
        'side_kinds by kind (Y.10, sea edges apart)': dict(fine_kinds.most_common()),
        'side_kinds parts': dict(sorted(fine_parts.items())),
        "rooms per side kind (first 12)": {k: v[:12] for k, v in sorted(fine_rooms.items())},
        'rows': dict(census.most_common()),
        'written sides whose words want a finer kind': dict(wanted_sides.most_common()),
        'rows that want a finer kind, all outcomes': dict(kinds_wanted.most_common()),
        'words off the list (top)': dict(off_list.most_common(25)),
    }
    return rooms, report


def side_sentences(text, side):
    """(sentence, clause) for each sentence of `text` with a clause naming compass side `side` (a name) and a gate, a
    wicket or a fence: clauses split at ';', ', and', ', but' and 'while', so "Tall weeds lie far to the south, and a
    fenced paddock to the east" names no fence to the south."""
    out = []
    for sentence in sentences(text):
        for clause in re.split(r';|,\s*(?:and|but|while)\b|\swhile\s', sentence):
            if re.search(r'(?<!-)\b' + side + r'(?:ern|wards?)?\b(?![- ]?(?:east|west))', clause, re.I) \
                    and GATE_WORDS.search(clause) and not FAR.search(clause):
                out.append((sentence, clause))
                break
    return out


def open_country(mm, at_index, i):
    """Whether room i is open country for a hedge-and-gate: on the surface, not a town's, a building's, a cave's or
    water, and no town's room (CITY) on the grid round it, so a town's gate stays stone."""
    room = mm[i]
    if room.get('terrain', '') in NOT_OPEN or room['at'][2] < 0:
        return False
    x, y, z = room['at']
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if any(mm[j].get('terrain', '') in TOWN_TERRAIN for j in at_index.get((x + dx, y + dy, z), ())):
                return False
    return True


def gate_sides(mm, keys, at_index, hand, rooms, census):
    """(key, side) -> side_kinds entry {kind fence or hedge, gate true, evidence} for every door in open country whose
    name, or the words of either room about that side, call it a gate, a wicket or a fence (the user, 2026-10-04: drawn
    as a hedge or fence side with a wooden gate, not a stone arch). Written on both rooms where the room the door leads
    to stands across the side, so both build the same side. Never an iron, stone or town's gate (NOT_WOODEN_GATE), nor
    where a hand layer or a sea edge has the side."""
    out = {}
    for i in sorted(mm):
        room = mm[i]
        if i not in keys or not open_country(mm, at_index, i):
            continue
        for d, targets in sorted(room['exs'].items()):
            if d not in STEP or 'DOOR' not in room['xf'].get(d, ()) or not exit_rule.is_exit(room['xf'].get(d, ())):
                continue
            side = SIDE_NAME[d]
            x, y, z = room['at']
            there = [j for j in targets if j in mm and tuple(mm[j]['at']) == (x + STEP[d][0], y + STEP[d][1], z)]
            back = SIDE_NAME[OPPOSITE[d]]
            evidence, hedge, fence, refused = [], False, False, False
            for j, j_side, j_dir in [(i, side, d)] + [(t, back, OPPOSITE[d]) for t in there]:
                name = str(mm[j].get('door', {}).get(j_dir, '') or '')
                if name and GATE_NAME.search(name):
                    if NOT_WOODEN_GATE.search(name):
                        refused = True
                    else:
                        evidence.append('door name "%s" (%s)' % (name, mm[j].get('name', '')))
                for sentence, clause in side_sentences(mm[j].get('desc', ''), j_side):
                    # A gate the words name with a capital (the Gates of Isengard, the North Gate) is a great one.
                    if NOT_WOODEN_GATE.search(clause) or NAMED_GATE.search(clause[1:]):
                        refused = True
                    else:
                        evidence.append('words of %s: "%s"' % (mm[j].get('name', ''), sentence[:160]))
                        fence = fence or bool(FENCE_GATE.search(clause))
                        hedge = hedge or bool(HEDGE_GATE.search(clause))
            if refused and evidence:
                census['gate: an iron, stone or town\'s gate, left as it is'] += 1
            if refused or not evidence:
                continue
            if there and not all(open_country(mm, at_index, j) for j in there):
                census['gate: the room across is not open country'] += 1
                continue
            pairs = [(keys[i], side)] + [(keys[j], back) for j in there if j in keys]
            if any(s in hand.get(k, {}) for k, s in pairs):
                census['gate: a hand layer sets the side, the hand wins'] += 1
                continue
            if any(s in rooms.get(k, {}).get('side_kinds', {}) for k, s in pairs):
                census['gate: a sea edge on the side'] += 1
                continue
            entry = {'kind': 'hedge' if hedge and not fence else 'fence', 'gate': True, 'evidence': ' | '.join(evidence)}
            for k, s in pairs:
                if (k, s) not in out:
                    out[(k, s)] = dict(entry)
    census['gate: written (sides, both rooms)'] = len(out)
    return out


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_sides.py (TODO Y.2, docs/readings-proposals/sides.md step 1) from the stored '
            "room readings' quoted `blocked` rows. A SHIPPED layer (MapOverlay.DEFAULTS) over found.json and the regions, "
            'under readings.json, spaces.json and every other layer, so every hand side wins. Never edit by hand: run '
            'the tool again; put a correction in readings.json.',
            'Only the kinds the client draws today: rock (cliffs, rock, slopes), hedge (hedges, thorns, woods, fences), '
            'stone (built walls only). No side with a way through it. A quoted rock or cliff closes its side wherever it is; '
            'the land follows the closed side (bake/land/landform_field.py). Each room\'s `note` is its provenance.',
            'Sea edges (FIX.69(a)): `side_kinds` sea_edge with `boundaries` none, a land room\'s side onto open water '
            'from the reading\'s water beside it, the room\'s words of the sea on that side, or a waterfront\'s water side.',
            'Finer kinds (Y.10): `side_kinds` cliff, crag, scree, ruin_wall, thorns, wood_edge, brush, fence, bank beside '
            'the coarse `boundaries` kind of the same side (cliff/crag/scree rock, ruin_wall stone, the rest hedge), with '
            '`height` low or high and `along` (a part of the side) only where the words say so; a cliff where the words '
            'say cliff, a crag word a cliff too; a bank (a soft earthen rise, no rock, no drop) where they say slope or bank. A door in open country its name or words call a gate, wicket or fence: `side_kinds` fence or hedge '
            'with `gate` true and `boundaries` hedge, on both rooms of the door.',
            'Sides per kind: %s.' % ', '.join('%s %d' % kv for kv in report['sides by kind'].items()),
            'Finer kinds: %s.' % ', '.join('%s %d' % kv for kv in report['side_kinds by kind (Y.10, sea edges apart)'].items()),
        ],
        rooms=rooms,
    )


def build(map_path, readings_path=rr.READINGS):
    """The layer's rooms and the report for the map, from clean inputs alone: the stored readings, every shipped overlay but this
    layer (the hand sides), the waterfronts and the found layer's skies; no baked land. Every layout reads the layer, so it is built
    before the bake (bake/release.sh step 1, or by hand on a branch) and tests/test_readings_sides.py holds it fresh."""
    mm = room_sky.stamp(rd.load_drawn(map_path))
    keys, _ = rr.by_key(mm)
    readings = rr.stored_readings([readings_path])
    overlays = os.path.join(rr.ROOT, 'data', 'overlays')
    hand = hand_sides([os.path.join(overlays, n) for n in sorted(os.listdir(overlays))
                       if n.endswith('.json') and os.path.abspath(os.path.join(overlays, n)) != os.path.abspath(LAYER)])
    place = os.path.join(overlays, 'readings_place.json')
    waterfronts = json.load(open(place, encoding='utf-8')).get('rooms', {}) if os.path.exists(place) else {}
    return plan(mm, keys, readings, hand, waterfronts)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    rooms, report = build(a.map, a.readings)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
