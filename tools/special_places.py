#!/usr/bin/env python3
"""The special-places census (FEAT.29 phase 1; the user, 2026-10-14: "first of all, we need a job to find all such
places: rooms with special nature hints, special extraordinary things etc., and smob rooms").

A rule pass over every room of the map: its name and description, its saved contents (the mobs MUME showed when the
mapper was there), its stored reading (data/world/readings/*.jsonl.gz, tools/room_reading.py) and the super mobs
(data/mobs/mobs.json `wiki:super mobs`, data/mobs/notables.json). Each room gets a score per class, with the words
that gave it:

  vast        a space much bigger than a room: vast, gigantic, immense, a cavern beyond the light, a ceiling lost in
              darkness, echoes, a chasm, a great hall. Rooms of one name joined by exits are one GROUP ("Vast
              Cavern" is ten rooms), scored together.
  height      a ceiling far above (tall) or too low to stand (low).
  landmark    a tower, statue, throne, bridge, gate, fountain, ruin... whose name is unique or rare on the map.
  smob        the room of a super mob, as the map's saved contents show it (a corpse of the smob counts lower).
  walls       described walls: carvings, murals, runes, banners, windows, alcoves, water running down.
  atmosphere  light, glow, mist, sound, smell, heat.

A hand reading (data/world/special_places_read.jsonl: per room key the classes confirmed or rejected and one line
"what should be seen", with the text hash it read) confirms the top of the list; the census keeps a reading only
while the room's text hash is current.

    tools/special_places.py [--map=<map.xml>] [--json=data/special_places.json]
        [--md=<storage>/reports/special-places/special-places.md] [--batch=N --batch-out=FILE]   # FILE: the top N unread rooms to read
        [--bundles=FILE]   # the indoor vast places, each with its rooms and those round it, to reread
        [--briefs-md=<storage>/reports/special-places/special-places-briefs.md]   # the briefs of that reread, as a doc

Nothing in the shipped layers is written; data/special_places.json and the special-places.md report in <storage>/reports/special-places are the census.
"""

from __future__ import annotations

import argparse
import collections
import glob
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
DEFAULT_MAP = store_paths.map_path()
READ_FILE = os.path.join(ROOT, 'data', 'world', 'special_places_read.jsonl')
BRIEFS_FILE = os.path.join(ROOT, 'data', 'world', 'special_places_briefs.jsonl')
SCALES = {'vast': 'Vast', 'large': 'Large but bounded', 'edge': 'Beside a vast space', 'tall': 'Tall, not wide'}
CLASSES = ('vast', 'height', 'landmark', 'smob', 'walls', 'atmosphere')
TITLES = {'vast': 'Vast spaces', 'height': 'Tall and low spaces', 'landmark': 'Landmark structures',
          'smob': 'Super-mob lairs', 'walls': 'Described walls', 'atmosphere': 'Atmosphere'}
# A class's score from which a room is on the long list.
THRESHOLD = {'vast': 3.0, 'height': 2.0, 'landmark': 3.0, 'smob': 2.0, 'walls': 3.0, 'atmosphere': 4.0}
ENCLOSED = rr.ENCLOSED

SPACE = r'(?:cavern|cave|hall|chamber|room|space|vault|dome|hollow|grotto|gallery|pit|chasm|abyss|gulf|cavity|' \
        r'tunnel|passage|corridor|delving|mansion|hollow|lair|hoard)s?'
SIZE = r'(?:vast|gigantic|enormous|immense|huge|colossal|cavernous|tremendous|giant|mighty|great|massive|endless|' \
       r'boundless|wide|broad|monstrous)'
# Each rule: (class, weight, regex, label). The label is the evidence word when the match itself is long.
RULES = [
    # vast
    ('vast', 3.0, r'\b(?:vast|gigantic|enormous|immense|colossal|cavernous|tremendous)\b(?:[\s,]+\w+){0,3}?[\s,]+' + SPACE + r'\b', None),
    ('vast', 1.5, r'\b(?:huge|great|giant|mighty|massive|monstrous)\b(?:[\s,]+\w+){0,2}?[\s,]+' + SPACE + r'\b', None),
    ('vast', 1.0, r'\b(?:vast|gigantic|enormous|immense|colossal|cavernous)\b', None),
    ('vast', 2.5, r'\b(?:beyond|past|outside)(?: the)? (?:reach|range|glow|edge|circle)?(?: of)?(?: (?:your|the|any))? ?(?:light|torch|lantern)', None),
    ('vast', 2.5, r'\b(?:lost|vanish\w*|disappear\w*|swallowed|fades?|fading)\b[^.]{0,30}\b(?:darkness|dark|gloom|shadows?|blackness)\b', None),
    ('vast', 2.5, r"\b(?:can(?:not|'t)|could(?:n't| not)|unable to|impossible to) (?:\w+ )?(?:see|make out|discern|perceive)\b[^.]{0,25}\b(?:ceiling|roof|walls?|far side|other side|end|bottom|top)\b", None),
    ('vast', 1.5, r'\b(?:echo(?:es|ing|ed)?|reverberat\w+)\b', None),
    ('vast', 2.5, r'\b(?:chasm|abyss|gulf|bottomless|void)\b', None),
    ('vast', 2.0, r'\bgreat hall\b', None),
    ('vast', 1.5, r'\bstretch\w*\b[^.]{0,20}\b(?:into|away into|off into|out of sight|beyond sight|as far as)\b', None),
    ('vast', 1.0, r'\b(?:far|high) above\b', None),
    # height: tall
    ('height', 3.0, r'\b(?:ceiling|roof|vault)\b[^.]{0,40}\b(?:far|high|lofty|towering|soaring|lost|invisible|unseen|dizzying)\b', 'ceiling high'),
    ('height', 3.0, r'\b(?:high|lofty|vaulted|soaring|towering|arched|domed|cathedral-like)\b(?:[\s,]+\w+){0,2}?[\s,]+(?:ceiling|roof|vault|dome)s?\b', None),
    ('height', 2.0, r'\brises?\b[^.]{0,20}\b(?:out of sight|into (?:the )?(?:darkness|gloom|shadows?))', None),
    ('height', 1.5, r'\b(?:lofty|vaulted|towering)\b', None),
    # height: low
    ('height', 3.0, r'\b(?:low|cramped|sagging)\b(?:[\s,]+\w+){0,2}?[\s,]+(?:ceiling|roof)s?\b', 'low ceiling'),
    ('height', 3.0, r'\b(?:ceiling|roof)\b[^.]{0,30}\b(?:low|so low|too low|scrapes?|brushes?|touches your head|presses)\b', 'ceiling low'),
    ('height', 2.5, r'\b(?:stoop\w*|crouch\w*|crawl\w*|hands and knees|duck(?:ing)? your head|bend(?:ing)? (?:low|over|double)|cannot stand|can\'t stand|unable to stand|on your belly)\b', None),
    ('height', 1.0, r'\b(?:squeeze|wriggle)\w*\b', None),
    # landmark (scored from the name's and the text's structure words; see landmark())
    # walls
    ('walls', 2.5, r'\b(?:carv(?:ed|ings?)|engrav(?:ed|ings?)|etched|sculpt(?:ed|ures?)|reliefs|bas-reliefs?|friezes?)\b', None),
    ('walls', 3.0, r'\b(?:murals?|frescoe?s?|mosaics?|tapestr(?:y|ies)|paintings?|painted)\b', None),
    ('walls', 2.5, r'\b(?:runes?|runic|inscri(?:bed|ptions?)|glyphs?|letters? of|writing)\b', None),
    ('walls', 2.0, r'\b(?:banners?|pennants?|standards?|shields? (?:hang|hung|line|adorn))\b', None),
    ('walls', 1.5, r'\b(?:windows?|arrow-?slits?|loopholes?|embrasures?)\b', None),
    ('walls', 2.0, r'\b(?:alcoves?|niches?|recess(?:es)?)\b', None),
    ('walls', 1.5, r'\b(?:columns?|pillars?|pilasters?|buttress\w*)\b', None),
    ('walls', 2.5, r'\bwater\b[^.]{0,30}\b(?:runs?|running|trickl\w+|drip\w*|seep\w*|stream\w*|flows?|cascad\w+)\b[^.]{0,15}\bdown\b', 'water running down'),
    ('walls', 2.0, r'\b(?:walls?|rock|stone)\b[^.]{0,20}\b(?:glisten\w*|wet|slick|damp|weep\w*|sweat\w*)\b', 'wet walls'),
    ('walls', 1.5, r'\b(?:sconces?|torches? (?:in|on|line|hang)|brackets?)\b', None),
    ('walls', 1.0, r'\b(?:adorn\w*|decorat\w+|ornate|ornament\w*|gilded|inlaid)\b', None),
    ('walls', 1.5, r'\b(?:skulls?|bones|antlers|trophies|heads)\b[^.]{0,20}\b(?:hang|hung|line|adorn|mounted|nailed)\w*', 'trophies on the walls'),
    # atmosphere (the sense is the label's first word; see atmosphere())
    ('atmosphere', 2.5, r'\b(?:glow\w*|luminous|luminescen\w+|phosphoresc\w+|shimmer\w*|gleam\w*|glitter\w*|sparkl\w+|radian\w+|eerie light|pale light|faint light)\b', 'light'),
    ('atmosphere', 2.0, r'\b(?:mist\w*|fog\w*|haze|hazy|steam\w*|vapou?rs?|smoke|smoky|smoulder\w*|fumes?)\b', 'mist'),
    ('atmosphere', 2.0, r'\b(?:echo\w*|roar\w*|rumbl\w+|thunder\w*|hum(?:s|ming)?|whisper\w*|moan\w*|howl\w*|wail\w*|drip\w*|gurgl\w+|silent(?!ly)|hiss\w*|chant\w*|music|singing|silence)\b', 'sound'),
    ('atmosphere', 2.0, r'\b(?:stench|stink\w*|smell\w*|reek\w*|odou?rs?|scents?|scented|fragran\w+|aroma|sulph?ur\w*|rot(?:ting|ten)?|putrid|musty|incense)\b', 'smell'),
    ('atmosphere', 2.0, r'\b(?:heat|hot|warm(?:th)?|sweltering|scorch\w*|burning|blaz\w+|lava|magma|molten|chill\w*|icy|frozen|freezing|frost\w*|cold)\b', 'heat'),
]
RULES = [(c, w, re.compile(rx, re.I), label) for c, w, rx, label in RULES]
STRUCTURES = ('tower', 'statue', 'throne', 'bridge', 'gate', 'fountain', 'ruin', 'monument', 'obelisk', 'altar',
              'shrine', 'temple', 'arch', 'idol', 'tomb', 'stone circle', 'beacon', 'citadel', 'keep', 'colossus',
              'pillar', 'spire', 'well', 'dam', 'stair', 'pyramid', 'barrow', 'menhir', 'monolith', 'cairn',
              'pavilion', 'sanctuary', 'sepulchre', 'mausoleum', 'chimney', 'lighthouse', 'fortress', 'castle',
              'hall', 'gallery')
STRUCTURE_RX = re.compile(r'\b(%s)(?:s|es)?\b' % '|'.join(re.escape(s) for s in STRUCTURES), re.I)
# Words that make a structure a landmark rather than a fitting of the room.
GRAND = re.compile(r'\b(?:great|grand|huge|giant|enormous|massive|immense|colossal|towering|tall|ancient|mighty|'
                   r'magnificent|majestic|imposing|ruined|crumbling|broken|carved|stone|marble|black|white|silver|'
                   r'golden)\b', re.I)
# A structure in the name is a landmark only when the name is no common road or room.
COMMON_STRUCTURE_NAMES = re.compile(r'^(?:the |a |an )?(?:small |narrow |wooden |old |stone |rope )?'
                                    r'(?:bridge|gate|hall|gallery|stair\w*|well|tower|ruins?|keep)$', re.I)
SENSES = ('light', 'mist', 'sound', 'smell', 'heat')
# Outdoors, size words are the plains' and the forests' (Vast Plains, Vast Grasslands): weighed down.
OUTDOOR_VAST = 0.3


# The 35 super mobs of the wiki (mobs.json `wiki:super mobs`; `git show docs-archive-2026-10-21:docs/model-coverage.md`
# section 3) and the other bosses met on purpose, by the phrases of their own room line in the map's saved contents.
# A corpse of the boss counts lower: it fell there, its lair is most likely there or next door. `smob` is the mobs.json key, or the notable.
SMOBS = [
    ('broghha', 'Broghha', [r'broghha']),
    ('chief of tharbad', 'The Chief of Tharbad', [r'chief of (?:tharbad|thieves)']),
    ('dead knight', 'The Dead Knight', [r'dead knight']),
    ('dunland orc caves / orkish chieftain', 'An orkish chieftain', [r'orkish chieftain']),
    ('dwarven statue', 'A dwarven statue', [r'dwarven statue']),
    ('east evil priest', 'An evil priest', [r'evil priest is here chanting']),
    ('eblees', 'Eblees', [r'eblees']),
    ('ebon wraith', 'An ebon wraith', [r'ebon wraith']),
    ('fangorn trees', 'The named trees of Fangorn', [r'black alder', r'haughty elm', r'giant yew', r'imposing beech',
                                                     r'ancient oak', r'mature linden']),
    ('ghostly captain', 'The ghostly captain', [r'ghostly captain']),
    ('kraken', 'The kraken', [r'kraken']),
    ('light shields', 'Malardil', [r'malardil']),
    ('master assassin', 'The assassin master', [r'assassin master', r'master assassin']),
    ('mirkwood', 'A darkly gnarled tree', [r'darkly gnarled tree']),
    ('mithnaur the dragon', 'Mithnaur the Dragon', [r'mithnaur']),
    ('mormaeg the spider', 'Mormaeg', [r'mormaeg']),
    ('morthan blacksoul', 'Morthan Blacksoul', [r'morthan blacksoul']),
    ('nagash the dark', 'Nagash the Dark', [r'nagash']),
    ('nagrorh the abomination', 'Nagrorh', [r'nagrorh']),
    ('necromancer', 'The Necromancer', [r'the necromancer']),
    ('noc area vellum place', 'A mountain troll guarding a prisoner', [r'mountain troll[^.]*(?:guard|prisoner)']),
    ('old man willow', 'Old-Man Willow', [r'old-? ?man willow', r'old and hoary willow']),
    ('overseer', 'A dwarven overseer', [r'dwarven overseer']),
    ('scaly beast', 'The scaly beast', [r'scaly, lizard-like beast', r'scaly beast']),
    ('spirit knight', 'The Spirit Knight', [r'spirit knight']),
    ("theddin's mines", 'A great, dark spider', [r'great, dark spider']),
    ('unqalome the great dark', 'Unqalome the Great Dark', [r'unqal[oó]m[eë]']),
    ('wight captain', 'The wight captain', [r'wight captain']),
    ('wight lord', 'The wight-lord', [r'wight-? ?lord']),
    ('willow soul', "The Willow's Soul", [r"willow's soul"]),
    ('wuda', 'Wuda', [r'\bwuda\b']),
    ('crusher', 'Crusher, a huge cave-troll', [r'crusher, a huge cave-troll']),
    ('muranog', "Muranog, the High Lieutenant of Durin's Bane", [r'muranog']),
    ('balrog', "Durin's Bane", [r'\bbalrog\b', r"^(?:(?!lieutenant).)*durin's bane"]),
]
SMOBS = [(k, boss, re.compile(r'\b(?:%s)' % '|'.join(p), re.I)) for k, boss, p in SMOBS]
# The wiki's zone pages: their trees stand or wander over a whole zone, so one room of them is no lair.
ZONE_SMOBS = ('fangorn trees', 'mirkwood')
# The user (2026-10-14) on the smobs the saved contents did not place: where each lives, in the user's words. `rooms`
# are (room name, area) pairs the census takes as the lair; `contents` takes every room whose saved contents show the
# boss (its line wanders a small area); none: the words are kept for a later visit or the wiki's directions.
USER_LAIRS = [
    ('ghostly captain', 'west of the Dark Tower, in a place after a maze and windswept rooms', [], False),
    ('light shields', 'Malardil lives in a castle north-west of Tharbad', [], False),
    ('mirkwood', 'the gnarled trees are many', [], False),
    ('noc area vellum place', 'the mountain troll lives in the vellum place west of the NOC', [], False),
    ('scaly beast', 'lives in the randoms area under the east priest', [], True),
    ('wight captain', 'in the brush west of the Last Bridge: a place with several ups, the upper room', [], False),
    ('wight lord', 'in the lord area near the Pillar Rooms', [("The Wightlord's Chamber", 'the Barrow-downs')], False),
    ('willow soul', 'in a special soul room', [], False),
    ('balrog', "Durin's Bane is the Balrog, in the Graven Throne", [('The Graven Throne', 'Moria')], False),
]
# Not special, the user (2026-10-14): not matched as smobs.
NOT_SPECIAL = {'tall orc': 'A tall orc of the White Hand', 'wyrdda': 'Wyrdda (lives in a village in Dunland)'}
# Legend homes (the user, 2026-10-14: "rooms written by players for players renting ... usually in the cities") are
# skipped. A room is one when the user named it, or when it has no MUME server id and its name is a personal name in
# the possessive ("Diane's Room") that is no role, animal or lore name.
LEGEND_HOMES = {"Risneth's Chamber", 'Small but Elegant Home', "Fantasy's Xanadu"}
POSSESSIVE = re.compile(r"\b([A-Z][a-z]+)'s\b")
NOT_PERSONAL = set("""Guard Commander Miner Craftsmen Locksmith Bear Cliff Tunnel Trapper Hunter Woodman Smuggler Giant
Farmer Shepherd Fisher Brewer Captain Owl Spider Apple Night Day Mayor Emissary Warmaster Priest Wizard Garden Station
Underhill Weasel Alligator Inn Maiden Riding God Friday Magi""".split())
LORE_NAMES = set("""Cirdan Beorn Gamgee Twofoot Theddin Elrond Arwen Durin Thrain Oropher Orodreth Vig Nain Galadriel Tom
Goldberry Bombadil""".split())
# Room lines that only mention the boss as an opponent ("X is here, fighting Unqalome") place the player, not it.
# Special places another ticket treats by hand (the user, 2026-10-16: coordinate FEAT.29 with the hand tickets that
# treated special places in parallel). FEAT.29 owns this list of special places; a place below keeps its ticket, and
# FEAT.29 never treats it twice: the census marks its rooms "treated elsewhere: TICKET" (`elsewhere` in the JSON, the
# tables' *now* column), and tools/place_envelopes.py refuses to write an envelope for them. A room matches by its map
# id (`ids`, adra.xml's), its key (`keys`), or its area and a name pattern (`area`, `name`).
CHIMNEY_IDS = {34314, 34315, 34316, 37216, 37217, 37452, 37453, 37520, 37521, 37770, 37771, 37813, 37835, 37894,
               37895, 37896, 94997, 37958, 37959, 37960}
STAIR_FILE = os.path.join(ROOT, 'tools', 'found_gd', 'ways', 'spiral_stair.gd')


def stair_names(path=STAIR_FILE):
    """The names SpiralStair.APPLIED_NAMES treats as the Endless Stair's rooms (MAPEDIT.17: a rule by name, no id list)."""
    if not os.path.exists(path):
        return set()
    with open(path, encoding='utf-8') as fh:
        m = re.search(r'const APPLIED_NAMES: Array\[String\] = \[(.*?)\]', fh.read(), re.S)
    return set(re.findall(r'"([^"]+)"', m.group(1))) if m else set()


ELSEWHERE = [
    {'ticket': 'MAPEDIT.22', 'state': 'landed 2026-10-15, needs verification (owner chimney-stair)',
     'what': "Durin's Chimney: the shaft round its rooms and its one tower (ChimneyShaft, ChimneyLevels; "
             'docs/durins-chimney-and-tower.md)', 'ids': CHIMNEY_IDS},
    {'ticket': 'MAPEDIT.17', 'state': 'landed 2026-10-15, needs verification (owner chimney-stair)',
     'what': 'the Endless Stair: quarter-turn rooms round a newel (SpiralStair), the Foot and the landing',
     'names': stair_names(), 'ids': {38236, 38003}},
    {'ticket': 'FEAT.16', 'state': 'map edits 2026-10-15, accepted by the user ("glorious")',
     'what': 'the chasm of Unqalome: its hand layout (keep:mume:12182505), faces and trail',
     'area': 'Dunland', 'name': re.compile(r'\bchasm\b', re.I)},
    {'ticket': 'MAPEDIT.33', 'state': 'open', 'what': "Rivendell: its layout, arrows and jumps, by hand first",
     'area': 'Rivendell'},
]


def elsewhere(key, id, name, area):
    """The ticket that treats a room by hand (ELSEWHERE), or None."""
    for e in ELSEWHERE:
        if id in e.get('ids', ()) or key in e.get('keys', ()) or (name or '') in e.get('names', ()):
            return e['ticket']
        if 'area' in e and (area or '') == e['area'] and ('name' not in e or e['name'].search(name or '')):
            return e['ticket']
    return None


# The next places FEAT.29 proposes to treat (2026-10-16), one of each kind the phase 2 design named; none is owned by
# another ticket. They wait for the user's pick: nothing is built for them.
PROPOSED = [
    ('hall', 'mume:5886501', 'Bronze Hall (Moria, 34431 and 34435)', 'the hall preset with a ceiling SEEN: a copper '
     'vault over dead lamps, pillar rows; the first bounded vast place, where the cavern was a dark without a top'),
    ('smob lair', 'mume:14545420', "The Great Throne (Moria, 37989), Muranog's",
     'seven blackened walls, a tapestry ceiling, columns, a jewelled stone throne and brazier smoke: set pieces from '
     'the words round the smob, in one room'),
    ('landmark tower', 'mume:7487384', 'At the Base of a White Tower (the Road to Grey Havens, 1191)',
     'a white stone tower "several hundred feet" on the highest hill: a model seen from afar over the downs, '
     'outdoors, where the cavern was under rock'),
]

FIGHTING = re.compile(r'fighting (?!you)', re.I)


def legend_home(room):
    """A room players wrote for a player renting it: the user's list, or the no-server possessive rule."""
    if room['name'] in LEGEND_HOMES:
        return True
    if room['server']:
        return False
    m = POSSESSIVE.search(room['name'])
    return bool(m) and m.group(1) not in NOT_PERSONAL and m.group(1) not in LORE_NAMES


def user_lair_ids(mm):
    """id -> (smob key, the user's words) for the lairs the user placed by room."""
    out = {}
    by_name = collections.defaultdict(list)
    for i, r in mm.items():
        by_name[r['name']].append(i)
    for key, words, rooms, _ in USER_LAIRS:
        for name, area in rooms:
            for i in by_name.get(name, []):
                if rr.area_of(mm, i) == area:
                    out[i] = (key, words)
    return out


def norm_name(name):
    return re.sub(r'\s+', ' ', name.strip().lower())


def quote(text, m, pad=24):
    """The words around a match, folded to one line: the evidence a reader can find again."""
    a, b = max(0, m.start() - pad), min(len(text), m.end() + pad)
    s = re.sub(r'\s+', ' ', text[a:b]).strip()
    return ('…' if a else '') + s + ('…' if b < len(text) else '')


def rule_scores(name, desc, enclosed=True):
    """Per class: the score and the evidence of the word rules on the name (worth double) and the description.
    Each rule counts once a room (its best hit); atmosphere counts senses, not words."""
    scores = collections.defaultdict(float)
    evidence = collections.defaultdict(list)
    senses = {}
    for cls, weight, rx, label in RULES:
        for text, factor in ((name, 2.0), (desc, 1.0)):
            m = rx.search(text)
            if not m:
                continue
            w = weight * factor
            if cls == 'vast' and not enclosed and not re.search(r'chasm|abyss|gulf|bottomless', m.group(0), re.I):
                w *= OUTDOOR_VAST
            if cls == 'atmosphere':
                if label in senses and senses[label][0] >= w:
                    break
                senses[label] = (w, '%s: %s' % (label, m.group(0).strip()))
                break
            scores[cls] += w
            evidence[cls].append(m.group(0).strip() if len(m.group(0)) <= 40 else (label or m.group(0)[:40]))
            break
    if senses:
        # One sense is ordinary (a smell, a cold room); two or more make a place.
        scores['atmosphere'] = sum(w for w, _ in senses.values()) + 1.5 * (len(senses) - 1)
        evidence['atmosphere'] = [e for _, e in sorted(senses.values(), reverse=True)]
    return scores, evidence


def landmark(name, desc, name_count):
    """A structure named in the room's name (unique or rare on the map), or a grand one in its description."""
    score, ev = 0.0, []
    m = STRUCTURE_RX.search(name)
    if m and not COMMON_STRUCTURE_NAMES.match(name.strip()):
        base = 3.0 if name_count == 1 else 2.0 if name_count <= 3 else 1.0 if name_count <= 8 else 0.0
        if base:
            # A proper name (a capital past the first word, or a possessive) is a place of its own.
            proper = bool(re.search(r"\b[A-Z][a-z]+'s\b|\bof (?:the )?[A-Z]", name)) or \
                len([w for w in name.split()[1:] if w[:1].isupper() and w.lower() not in ('of', 'the')]) > 1
            score += base + (1.5 if proper else 0.0)
            ev.append('name: %s' % m.group(0))
    for m in STRUCTURE_RX.finditer(desc):
        before = desc[max(0, m.start() - 30):m.start()]
        if GRAND.search(before):
            score += 1.5
            ev.append(quote(desc, m, 18) if len(ev) < 3 else m.group(0))
            break
    return score, ev


def reading_scores(reading):
    """What the stored reading (rr-6) adds: `place scale`, the ceiling, the walls' decoration, the light's look,
    the ambience rows. Each row its own evidence, marked `reading:`."""
    scores, ev = collections.defaultdict(float), collections.defaultdict(list)
    if not reading:
        return scores, ev
    senses = set()
    for row in reading.get('features', []):
        if len(row) < 3:
            continue
        group, key, value = row[0], row[1], row[2]
        text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)
        if (group, key) == ('place', 'scale'):
            w = {'vast': 3.0, 'huge': 2.0, 'large': 1.0, 'big': 1.0}.get(str(value).lower(), 0.0)
            if w:
                scores['vast'] += w
                ev['vast'].append('reading: scale %s' % value)
        elif (group, key) == ('built', 'ceiling'):
            if re.search(r'high|lofty|vault|far|lost|unseen|dome|tall', text, re.I):
                scores['height'] += 2.0
                ev['height'].append('reading: ceiling %s' % text[:40])
            elif re.search(r'low|cramped|stoop|crawl', text, re.I):
                scores['height'] += 2.0
                ev['height'].append('reading: ceiling %s' % text[:40])
        elif (group, key) in (('built', 'decoration'), ('built', 'walls_inside')):
            scores['walls'] += 1.0
            if len(ev['walls']) < 2:
                ev['walls'].append('reading: %s' % text[:50])
        elif group == 'light' and key == 'look':
            senses.add('light')
        elif group == 'ambience' and key in ('sound', 'fog', 'particles'):
            senses.add('sound' if key == 'sound' else 'mist')
    if senses:
        scores['atmosphere'] += 1.0 * len(senses)
        ev['atmosphere'].append('reading: %s' % ', '.join(sorted(senses)))
    return scores, ev


def smob_scores(contents):
    """The bosses the room's saved contents show: 6 for the boss itself, 2.5 for its corpse, 1 for a line that only
    names it as someone's opponent."""
    found = []
    for key, boss, rx in SMOBS:
        best = None
        for line in contents.splitlines():
            m = rx.search(line)
            if not m:
                continue
            if re.search(r'\bcorpse\b|\bremains\b', line, re.I) or \
                    re.match(r"'s (?:bodyguard|guard)", line[m.end():], re.I):
                w = 2.5
            elif FIGHTING.search(line) and line.lower().index('fighting') < m.start():
                w = 1.0
            else:
                w = 6.0
            if best is None or w > best[0]:
                best = (w, line.strip())
        if best:
            w = best[0] * (0.5 if key in ZONE_SMOBS else 1.0)
            found.append((key, boss, w, best[1]))
    return found


def groups_of(mm, ids):
    """Rooms of one name joined by exits: id -> the sorted ids of its group (itself alone when none joins it)."""
    by_name = collections.defaultdict(set)
    for i in ids:
        by_name[norm_name(mm[i]['name'])].add(i)
    group = {}
    for name, members in by_name.items():
        left = set(members)
        while left:
            start = left.pop()
            seen, todo = {start}, [start]
            while todo:
                j = todo.pop()
                for d in rr.exit_dirs(mm[j]):
                    for t in mm[j]['exs'][d]:
                        if t in left:
                            left.discard(t)
                            seen.add(t)
                            todo.append(t)
            for j in seen:
                group[j] = sorted(seen)
    return group


def load_readings(paths=None):
    out = {}
    for f in paths or sorted(glob.glob(os.path.join(rr.READINGS, '*.jsonl.gz'))):
        with gzip.open(f, 'rt', encoding='utf-8') as fh:
            for line in fh:
                row = json.loads(line)
                out[row['key']] = row
    return out


def load_read(path=READ_FILE):
    """The hand reading: key -> {text_hash, classes, reject, vision, note}."""
    out = {}
    if os.path.exists(path):
        with open(path, encoding='utf-8') as fh:
            for line in fh:
                if line.strip():
                    row = json.loads(line)
                    out[row['key']] = row
    return out


def presentation(key, layers):
    """What the shipped layers already do with the room, in a few words (empty: a standard room)."""
    parts = []
    rooms = lambda name: layers.get(name, {}).get('rooms', {})
    c = rooms('readings_ceilings').get(key)
    if c and c.get('ceiling_rise'):
        parts.append('ceiling +%g' % c['ceiling_rise'])
    lamp = rooms('readings_light').get(key, {}).get('lamp')
    if lamp:
        parts.append('lamp %s' % lamp.get('kind', '?'))
    mist = rooms('readings_mist').get(key, {}).get('mist')
    if mist:
        parts.append('mist %g' % mist.get('density', 0))
    s = rooms('spaces').get(key)
    if s:
        frame = (s.get('position') or {}).get('frame') or s.get('frame') or ''
        # The space's stored `family` (FEAT.83), the hand's word over the rules'.
        family = next((layers[name]['spaces'][frame]['family'] for name in ('spaces', 'found')
                       if layers.get(name, {}).get('spaces', {}).get(frame, {}).get('family')), '')
        parts.append('hand-placed%s' % (' in %s' % family if family else ''))
    return '; '.join(parts)


def load_layers():
    out = {}
    for name in ('readings_ceilings', 'readings_light', 'readings_mist', 'spaces', 'found'):
        path = os.path.join(ROOT, 'data', 'overlays', name + '.json')
        if os.path.exists(path):
            with open(path, encoding='utf-8') as fh:
                out[name] = json.load(fh)
    return out


def score_room(room, name_count, reading=None):
    """A room's scores and evidence per class, from its own text, its reading and its contents. `room` is a map room
    as room_reading.load() gives it."""
    name, desc = room['name'], room['desc']
    enclosed = room['terrain'] in ENCLOSED
    if reading:
        sky = (reading.get('verdicts') or {}).get('sky')
        if sky and sky[0] in ('under_rock', 'roofed'):
            enclosed = True
    scores, evidence = rule_scores(name, desc, enclosed)
    ls, lev = landmark(name, desc, name_count)
    if ls:
        scores['landmark'] += ls
        evidence['landmark'] += lev
    rs, rev = reading_scores(reading)
    for cls in rs:
        if cls == 'vast' and not enclosed:
            rs[cls] *= OUTDOOR_VAST
        scores[cls] += rs[cls]
        evidence[cls] += rev[cls]
    smobs = smob_scores(room['contents'])
    if smobs:
        scores['smob'] = max(w for _, _, w, _ in smobs)
        evidence['smob'] = ['%s: %s' % (boss, line) for _, boss, _, line in smobs]
    # A long description is a room someone wrote with care.
    bonus = min(1.0, max(0.0, (len(desc) - 400) / 400.0))
    for cls in list(scores):
        if scores[cls] > 0 and cls != 'smob':
            scores[cls] += bonus
    return dict(scores), dict(evidence), [s[0] for s in smobs]


def census(mm, keys, readings, read=None, layers=None):
    """The long list: one entry per room that passes a class's threshold, ranked."""
    read = read or {}
    layers = layers or {}
    names = collections.Counter(norm_name(r['name']) for r in mm.values() if not rr.blank(r))
    scored = {}
    lairs = user_lair_ids(mm)
    for i, room in mm.items():
        if rr.blank(room) or legend_home(room):
            continue
        key = keys[i]
        s, e, smobs = score_room(room, names[norm_name(room['name'])], readings.get(key))
        if i in lairs:
            k, words = lairs[i]
            s['smob'] = 6.0
            e['smob'] = ['the user, 2026-10-14: %s' % words] + e.get('smob', [])
            smobs = sorted(set(smobs) | {k})
        if s:
            scored[i] = (s, e, smobs)
    # Groups: the vast score of a room is its group's best, so every room of "Vast Cavern" is the cavern.
    group = groups_of(mm, [i for i, r in mm.items() if not rr.blank(r)])
    entries = []
    for i, (s, e, smobs) in scored.items():
        members = group.get(i, [i])
        if len(members) > 1 and any(j in scored for j in members):
            best = max((scored[j][0].get('vast', 0), j) for j in members if j in scored)
            if best[0] > s.get('vast', 0):
                s = dict(s, vast=best[0])
                e = dict(e, vast=['group: ' + x for x in scored[best[1]][1].get('vast', [])])
        classes = {c: round(v, 2) for c, v in s.items() if v >= THRESHOLD[c]}
        if not classes:
            continue
        room, key = mm[i], keys[i]
        h = rr.text_hash(mm, i)
        r = read.get(key)
        if r and r.get('text_hash') != h:
            r = None
        entry = {
            'key': key, 'id': i, 'name': room['name'], 'area': rr.area_of(mm, i), 'terrain': room['terrain'],
            'classes': classes, 'evidence': {c: e.get(c, [])[:4] for c in classes},
            'score': round(max(classes.values()) + 0.5 * (sum(classes.values()) - max(classes.values())), 2),
            'group': {'name': room['name'], 'rooms': len(members), 'ids': members[:40]} if len(members) > 1 else None,
            'name_count': names[norm_name(room['name'])], 'desc_len': len(room['desc']), 'text_hash': h,
        }
        if smobs:
            entry['smobs'] = sorted(set(smobs))
        if i in lairs or set(smobs) & {k for k, _, _, whole in USER_LAIRS if whole}:
            entry['user_lair'] = True
        ticket = elsewhere(key, i, room['name'], entry['area'])
        if ticket:
            entry['elsewhere'] = ticket
        p = presentation(key, layers)
        if p:
            entry['presentation'] = p
        if r:
            entry['read'] = {k: r[k] for k in ('classes', 'reject', 'vision', 'note') if r.get(k)}
        entries.append(entry)
    entries.sort(key=lambda x: (-x['score'], x['id']))
    for n, x in enumerate(entries, 1):
        x['rank'] = n
    return entries


def confirmed(entry, cls):
    """A class as the census reports it: what the reading confirmed, else the rule's guess. A reading that rejects
    the class removes it."""
    r = entry.get('read')
    if not r:
        return cls in entry['classes']
    if cls == 'smob' and (entry.get('user_lair') or set(entry.get('smobs', [])) & set(ZONE_SMOBS)):
        # The user placed it, or it is one of the named trees ("some of the named trees are very special").
        return cls in entry['classes']
    if cls in (r.get('reject') or []):
        return False
    return cls in entry['classes'] or cls in (r.get('classes') or [])


def by_class(entries, cls):
    """The places of a class, best first: the read and confirmed places, then the unread ones by score; a group of
    one name is one place (its best room)."""
    out, seen_groups = [], set()
    for x in sorted(entries, key=lambda x: (not x.get('read'), -(x['classes'].get(cls) or 0), x['id'])):
        if not confirmed(x, cls):
            continue
        if cls == 'vast' and x.get('group'):
            gid = (x['group']['name'], x['group']['ids'][0])
            if gid in seen_groups:
                continue
            seen_groups.add(gid)
        out.append(x)
    return out


def counts(entries):
    out = {}
    for cls in CLASSES:
        places = by_class(entries, cls)
        out[cls] = {'rooms': sum(1 for x in entries if confirmed(x, cls)), 'places': len(places),
                    'read': sum(1 for x in places if x.get('read'))}
    out['total_rooms'] = len(entries)
    out['read'] = sum(1 for x in entries if x.get('read'))
    out['elsewhere'] = dict(collections.Counter(x['elsewhere'] for x in entries if x.get('elsewhere')))
    return out


def batch_rows(mm, entries, n, read):
    """The rooms to read next: the best unread places of each class in turn (a group once), n in all."""
    queues = [[x for x in by_class(entries, cls) if not x.get('read')] for cls in CLASSES]
    picked, seen = [], set()
    while len(picked) < n and any(queues):
        for q in queues:
            while q and q[0]['key'] in seen:
                q.pop(0)
            if q and len(picked) < n:
                x = q.pop(0)
                seen.add(x['key'])
                picked.append(x)
    rows = []
    for x in picked:
        r = mm[x['id']]
        rows.append({'key': x['key'], 'text_hash': x['text_hash'], 'id': x['id'], 'name': r['name'],
                     'area': x['area'], 'terrain': r['terrain'], 'group': x['group'] and x['group']['rooms'],
                     'rule_classes': x['classes'], 'evidence': x['evidence'],
                     'desc': re.sub(r'\s+', ' ', r['desc']).strip(), 'contents': r['contents'].strip()[:600]})
    return rows


def place_bundles(mm, entries, depth=2, cap=14):
    """The selected places to reread before building (the user, 2026-10-14: "reread the room descs for the actual
    selected rooms and may be a few rooms around them"): the enclosed vast places read and confirmed, each with every
    room of its group and the rooms up to `depth` exits round it (at most `cap`, nearest first), as text."""
    def text(i, ring):
        r = mm[i]
        ways = {d: [mm[t]['name'] for t in r['exs'][d] if t in mm] for d in rr.exit_dirs(r)}
        return {'id': i, 'ring': ring, 'name': r['name'], 'terrain': r['terrain'], 'ways': ways,
                'doors': {d: n for d, n in r['door'].items()},
                'desc': re.sub(r'\s+', ' ', r['desc']).strip(), 'contents': r['contents'].strip()[:400]}
    out = []
    for x in by_class(entries, 'vast'):
        if not x.get('read') or x['terrain'] not in ENCLOSED:
            continue
        members = x['group']['ids'] if x.get('group') else [x['id']]
        seen = {i: 0 for i in members}
        frontier = list(members)
        for ring in range(1, depth + 1):
            nxt = []
            for j in frontier:
                for d in rr.exit_dirs(mm[j]):
                    for t in mm[j]['exs'][d]:
                        if t in mm and t not in seen and not rr.blank(mm[t]):
                            seen[t] = ring
                            nxt.append(t)
            frontier = nxt
        around = sorted((ring, i) for i, ring in seen.items() if ring)[:cap]
        out.append({'key': x['key'], 'id': x['id'], 'name': x['name'], 'area': x['area'],
                    'vision': x['read'].get('vision', ''), 'evidence': x['evidence'].get('vast', []),
                    'presentation': x.get('presentation', ''),
                    'rooms': [text(i, 0) for i in members] + [text(i, ring) for ring, i in around]})
    return out


def briefs_markdown(briefs):
    """The --briefs-md report (<storage>/reports/special-places/special-places-briefs.md): the reread of the indoor
    vast places (data/world/special_places_briefs.jsonl), by scale and preset, each place's spirit and the quoted
    details the envelope is built from."""
    q = lambda x: ' ("%s")' % x['quote'] if x.get('quote') else ''
    c = collections.Counter((b['scale'], b['preset']) for b in briefs)
    out = ['# Special places: the briefs of the indoor vast places (FEAT.29 phase 2)', '',
           'Generated by `tools/special_places.py --briefs-md` from `data/world/special_places_briefs.jsonl`; do not '
           'edit by hand. The user (2026-10-14): "reread the room descs for the actual selected rooms and may be a few '
           'rooms around them as well, just to make sure we get the spirit and details properly before building." '
           'Each place was reread with its own rooms and those up to two exits round it; every quote is verbatim '
           'from those texts.', '',
           '| scale | cavern | hall | chasm | custom |', '| --- | --- | --- | --- | --- |']
    for sc, title in SCALES.items():
        out.append('| %s | %s |' % (title, ' | '.join(str(c[(sc, p)]) for p in ('cavern', 'hall', 'chasm', 'custom'))))
    out.append('')
    for sc, title in SCALES.items():
        for preset in ('cavern', 'hall', 'chasm', 'custom'):
            group = [b for b in briefs if b['scale'] == sc and b['preset'] == preset]
            if not group:
                continue
            out += ['## %s: %s (%d)' % (title, preset, len(group)), '']
            for b in group:
                size = b.get('size') or {}
                ceil = b.get('ceiling') or {}
                out += ['### %s (%s) `%s`, %d room%s' % (b['name'], b['area'] or 'no area', b['key'], len(b['rooms']),
                                                       '' if len(b['rooms']) == 1 else 's'), '',
                        b['spirit'], '',
                        '- **Size:** %s%s' % (size.get('words', ''), (' (guess %s m)' % '×'.join(
                            str(v) for v in size['guess_m'])) if size.get('guess_m') else ''),
                        '- **Ceiling:** %s, %s%s' % ('seen' if ceil.get('seen') else 'out of sight',
                                                     ceil.get('height', ''), q(ceil)),
                        '- **Edges:** %s' % b.get('edges', ''), '- **Floor:** %s' % b.get('floor', '')]
                for label, field, key in (('Light', 'light', 'source'), ('Air', 'sound_smell_air', 'what'),
                                          ('Dressing', 'dressing', 'what')):
                    items = b.get(field) or []
                    if items:
                        out.append('- **%s:** %s' % (label, '; '.join(
                            '%s%s%s' % (x.get(key, ''), (', ' + x['where']) if x.get('where') else '', q(x))
                            for x in items)))
                if b.get('inside_layout'):
                    out.append('- **Layout:** %s' % b['inside_layout'])
                if b.get('approaches'):
                    out.append('- **Approaches:** %s' % '; '.join('%s %s: %s%s' % (
                        x.get('dir', ''), x.get('from', ''), x.get('how', ''), q(x)) for x in b['approaches']))
                for label, field in (('From the neighbours', 'neighbours_add'), ('Must not', 'must_not'),
                                     ('Doubts', 'doubts')):
                    if b.get(field):
                        out.append('- **%s:** %s' % (label, b[field]))
                out.append('')
    return '\n'.join(out) + '\n'


def cell(text):
    return str(text).replace('|', '\\|').replace('\n', ' ')


def markdown(entries, meta, per_class=40):
    c = counts(entries)
    out = ['# Special places: the census (FEAT.29 phase 1)', '',
           'Generated by `tools/special_places.py` from `%s` (sha1 %s), the stored readings and the mob data; do not '
           'edit by hand. The full list is `data/special_places.json`; the hand reading is '
           '`data/world/special_places_read.jsonl`.' % (meta['map']['file'], meta['map']['sha1'][:12]), '',
           'A room is on the long list when one class scores at least its threshold (%s). **Rooms** counts every '
           'room of the class; **places** counts a group of same-named joined rooms once. **Read** (✓) marks the rooms '
           'whose text a model read in one pass (FEAT.29, 2026-10-14): the class confirmed, and one line of what '
           'should be seen. *Now* is what '
           'the shipped layers already do (ceiling rise, lamp, mist, hand placement); empty is a standard room.'
           % ', '.join('%s %g' % (k, v) for k, v in THRESHOLD.items()), '',
           '| class | rooms | places | read |', '| --- | --- | --- | --- |']
    for cls in CLASSES:
        out.append('| %s | %d | %d | %d |' % (TITLES[cls], c[cls]['rooms'], c[cls]['places'], c[cls]['read']))
    out += ['', 'Long list: %d rooms, %d of them read.' % (c['total_rooms'], c['read']), '']
    out += ['## Treated elsewhere', '',
            'FEAT.29 owns this list of special places. Hand tickets keep their places: a room another ticket treats '
            'by hand is marked **treated elsewhere: TICKET** in the tables (`elsewhere` in the JSON), and FEAT.29 '
            '(tools/place_envelopes.py) never treats it twice. The hand list is `ELSEWHERE` in the tool.', '',
            '| ticket | state | what it treats | rooms on the long list |', '| --- | --- | --- | --- |']
    for e in ELSEWHERE:
        out.append('| %s | %s | %s | %d |' % (e['ticket'], cell(e['state']), cell(e['what']),
                                               c['elsewhere'].get(e['ticket'], 0)))
    out += ['', '## Proposed next (waiting for the user\'s pick)', '',
            'One of each kind the phase 2 design named, none owned by another ticket; nothing is built for them yet.', '',
            '| kind | room | place | why |', '| --- | --- | --- | --- |']
    for kind, key, where, why in PROPOSED:
        out.append('| %s | %s | %s | %s |' % (kind, key, cell(where), cell(why)))
    out.append('')
    for cls in CLASSES:
        places = by_class(entries, cls)
        limit = len(places) if cls == 'smob' else per_class
        out += ['## %s' % TITLES[cls], '',
                'Top %d of %d places.' % (min(limit, len(places)), len(places)), '',
                '| # | room | name | area | score | group | evidence | what should be seen | now |',
                '| --- | --- | --- | --- | --- | --- | --- | --- | --- |']
        for n, x in enumerate(places[:limit], 1):
            r = x.get('read') or {}
            vision = r.get('vision', '')
            out.append('| %d | %s (%d) | %s | %s | %g | %s | %s | %s | %s |' % (
                n, x['key'], x['id'], cell(x['name']), cell(x['area']), x['classes'].get(cls, 0),
                ('%d rooms' % x['group']['rooms']) if x.get('group') else '',
                cell('; '.join(x['evidence'].get(cls, [])[:3]) or ('read: ' + cls if r else '')),
                cell(('✓ ' if r else '') + vision), cell('; '.join(filter(None, [
                    ('**treated elsewhere: %s**' % x['elsewhere']) if x.get('elsewhere') else '', x.get('presentation', '')])))))
        out.append('')
        if cls == 'smob':
            placed = {k for x in places for k in x.get('smobs', [])}
            missing = [boss for k, boss, _ in SMOBS if k not in placed]
            out += ['Super mobs without a lair room yet (no saved room line shows them, or the reading found them '
                    'only passing through): %s.' % ', '.join(missing), '',
                    "Where they live, the user's words (2026-10-14); a lair named by room is in the table above:", '']
            boss = {k: b for k, b, _ in SMOBS}
            for k, words, rooms, whole in USER_LAIRS:
                where = '; '.join('%s (%s)' % r for r in rooms) or ('the rooms its line shows' if whole else
                                                                      'not yet found on the map')
                out.append('- %s: %s. Lair: %s.' % (boss.get(k, k), words, where))
            out += ['', 'Not special (the user): %s.' % ', '.join(NOT_SPECIAL.values()), '']
    homes = meta.get('legend_homes') or []
    out += ['## Legend homes left out', '',
            'Rooms written by players for players renting them (the user, 2026-10-14), skipped by the census: the '
            "user's list, and every room without a MUME server id whose name is a personal name in the possessive. "
            '%d rooms; a real place among them goes into `NOT_PERSONAL` or `LORE_NAMES`.' % len(homes), '',
            ', '.join('%s (%d, %s)' % (cell(n), i, a or 'no area') for _, i, n, a in homes), '']
    return '\n'.join(out) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=DEFAULT_MAP)
    ap.add_argument('--json', default=os.path.join(ROOT, 'data', 'special_places.json'))
    ap.add_argument('--md', default=os.path.join(store_paths.reports('special-places'), 'special-places.md'))
    ap.add_argument('--read', default=READ_FILE)
    ap.add_argument('--batch', type=int, default=0, help='write the top N unread rooms to --batch-out and stop')
    ap.add_argument('--batch-out')
    ap.add_argument('--briefs-md', help='write the briefs doc from data/world/special_places_briefs.jsonl and stop')
    ap.add_argument('--bundles', help='write the selected places to reread, with the rooms round them, and stop')
    a = ap.parse_args(argv)
    if a.briefs_md:
        with open(BRIEFS_FILE, encoding='utf-8') as fh:
            briefs = [json.loads(line) for line in fh if line.strip()]
        with open(a.briefs_md, 'w', encoding='utf-8') as fh:
            fh.write(briefs_markdown(briefs))
        print('special_places: %d briefs in %s' % (len(briefs), a.briefs_md))
        return 0
    mm = rr.load(a.map)
    keys, _ = rr.by_key(mm)
    read = load_read(a.read)
    entries = census(mm, keys, load_readings(), read, load_layers())
    if a.bundles:
        rows = place_bundles(mm, entries)
        with open(a.bundles, 'w', encoding='utf-8') as fh:
            for row in rows:
                fh.write(json.dumps(row, ensure_ascii=False) + '\n')
        print('special_places: %d places, %d rooms in %s' % (len(rows), sum(len(r['rooms']) for r in rows), a.bundles))
        return 0
    if a.batch:
        rows = batch_rows(mm, entries, a.batch, read)
        with open(a.batch_out, 'w', encoding='utf-8') as fh:
            for row in rows:
                fh.write(json.dumps(row, ensure_ascii=False) + '\n')
        print('special_places: %d rooms to read in %s' % (len(rows), a.batch_out))
        return 0
    from bake.shared import keys as room_keys
    homes = sorted((keys[i], i, r['name'], rr.area_of(mm, i)) for i, r in mm.items()
                   if not rr.blank(r) and legend_home(r))
    meta = {'map': {'file': map_seed.file_name(a.map), 'sha1': room_keys.file_hash(a.map, 'sha1')}, 'legend_homes': homes}
    doc = {'schema': 1, 'about': 'FEAT.29 phase 1: the special-places census, written by tools/special_places.py; '
                                 'see docs/special-places.md.',
           'map': meta['map'], 'thresholds': THRESHOLD,
           'legend_homes': [{'key': k, 'id': i, 'name': n, 'area': a} for k, i, n, a in homes], 'counts': counts(entries), 'rooms': entries}
    with open(a.json, 'w', encoding='utf-8') as fh:
        # One room a line: the census diffs by room when it is run again.
        head = {k: v for k, v in doc.items() if k != 'rooms'}
        fh.write(json.dumps(head, ensure_ascii=False, sort_keys=True)[:-1] + ', "rooms": [\n')
        fh.write(',\n'.join(json.dumps(x, ensure_ascii=False, sort_keys=True) for x in entries))
        fh.write('\n]}\n')
    with open(a.md, 'w', encoding='utf-8') as fh:
        fh.write(markdown(entries, meta))
    print('special_places: %d rooms on the long list; %s' % (len(entries), json.dumps(
        {c: v for c, v in doc['counts'].items() if c in CLASSES})))
    return 0


if __name__ == '__main__':
    sys.exit(main())
