"""The look of a reading prop of Y.13's kinds, chosen from the reader's own words (split out of tools/props_bake.py):
corpses (skeleton, body, carcass), hanged corpses, hanging ropes, frozen or murky pools, stone tables, nests aloft."""
import hashlib
import re

from bake.props.fields import item_fields
from bake.room_rules.room_facts.sky import CAVE_TERRAIN

HANGING = re.compile(r'\b(?:hang\w*|hung|dangl\w*|swing\w*|suspended|noose|tied|descend\w*|from (?:the |a |an )?'
                     r'(?:ceiling|roof|beam|rafters?|branch\w*|bough\w*|hooks?|pegs?|bars?))\b')
ALOFT = re.compile(r'\b(?:cliff ?face|face of the cliff|trees?|treetops?|branch\w*|boughs?|canopy|rafters|ceiling|eaves|overhead|above|aloft|high up|'
                   r'out of reach)\b')
FROZEN = re.compile(r'\b(?:frozen|ice|icy|iced)\b')
MURKY = re.compile(r'\b(?:stagnant|murky|algae\w*|brown|foul|slim\w*|scum\w*|mud\w*|muddy|filth\w*|'
                   r'putrid|fetid|stinking|oily)\b')
WATER_TERRAIN = {'WATER', 'SHALLOW', 'UNDERWATER', 'RAPIDS'}
TABLE_STONE = re.compile(r'\b(stone|marble|granite|rock)\b')
TIMBER_POSTS = re.compile(
    r'\b(?:wood|wooden|timber|log)\b,?(?: [\w-]+){0,2} (?:pillars?|columns?|props?|posts?|supports?|shores|shoring)\b|'
    r'\btimbers\b|\b(?:pillars?|columns?|props?|posts?|supports?) (?:made )?of (?:[\w-]+ ){0,3}(?:wood|timber|logs)\b')
TIMBER_BEAMS = re.compile(r'\b(?:wood|wooden|timber|log)\b,?(?: [\w-]+){0,2} beams?\b')
LIKENESS = re.compile(r'\b(?:like|as if|resembl\w+|imitat\w+)\b')
BEAMS = re.compile(r'\bbeams?\b')


def timber_frame(what, under_rock, beams_over):
    what = what.lower()
    if LIKENESS.search(what):
        return False
    posts = TIMBER_POSTS.search(what) is not None
    return (posts and (under_rock or beams_over)) or (under_rock and TIMBER_BEAMS.search(what) is not None)


CORPSE_SKELETON = re.compile(r'\b(?:skeletons?|bones?|skulls?|remains)\b')
CORPSE_SKELETON_ONLY = re.compile(r'\b(?:skeletons?|remains)\b')
CORPSE_BODY = re.compile(r'\b(?:corpses?|bod(?:y|ies)|cadavers?|dead (?:men|man|dwarf|dwarves|elf|elves|orcs?|hobbits?|travell?ers?|'
                         r'soldiers?|warriors?)|slain)\b')
CORPSE_CARCASS = re.compile(r'\b(?:carcass(?:es)?|carrion|dead (?:animals?|beasts?|deer|horses?|ponies|ponys?|wolf|wolves|boars?|'
                            r'sheep|cattle|goats?|oxen|cows?|bears?|stags?|elks?))\b')
CORPSE_ANIMAL = re.compile(r'\b(?:animals?|beasts?|deer|stags?|elks?|horses?|ponies|pony|wolf|wolves|boars?|sheep|cattle|goats?|oxen|'
                           r'cows?|bears?|rats?|bats?|rodents?|squirrels?|hares?|rabbits?|foxes|fox|dogs?|birds?|livestock)\b')
CORPSE_PERSON = re.compile(r'\b(?:men|man|humans?|dwarf|dwarves|dwarven|elf|elves|elven|orcs?|orkish|goblins?|hobbits?|travell?ers?|'
                           r'soldiers?|warriors?|people|persons?|folk|adventurers?|victims?|prisoners?)\b')
WAGON_DRAWN = re.compile(
    r'\b(?:horses?|pony|ponies|mules?|donkeys?|oxen|ox) and (?:a |an )?(?:[a-z]+ )?'
    r'(?:carts?|wagons?|waggons?|wains?|carriages?|coach(?:es)?)\b'
    r'|\b(?:hitched|harnessed|yoked|tethered) to (?:a|an|the)\b[^.;]{0,20}?'
    r'\b(?:carts?|wagons?|waggons?|wains?|carriages?|coach(?:es)?)\b'
    r'|\b(?:carts?|wagons?|waggons?|wains?|carriages?|coach(?:es)?)\b[^.;]{0,30}?'
    r'\b(?:drawn|pulled|hauled) by (?:a|an|two|four|six|the)\b[^.;]{0,20}?'
    r'\b(?:horses?|pony|ponies|mules?|donkeys?|oxen|ox)\b'
    r'|\bcoach to\b')
CART_WRECKED = re.compile(
    r'\b(?:wreck\w*|broken|ruin\w*|burn(?:ed|t)|rotting|rotten|decay\w*|destroyed|crashed|'
    r'abandoned|overturned|dilapidated|battered|tilted|on its side|in pieces|in shambles|'
    r'missing (?:its |the )?(?:rear |front )?wheels?|without wheels|remains of|remnants of|'
    r'parts of|vestiges of|ravaged)\b')


def wagon_look(kind, p):
    text = ' '.join(str(p.get(f, '')) for f in ('what', 'where', 'e')).lower()
    state = item_fields(p).get('state', '')
    if state in ('ruined', 'broken') or CART_WRECKED.search(text):
        return 'cart', 'wrecked'
    if WAGON_DRAWN.search(text):
        return 'wagon', ''
    return 'cart', ''


def corpse_fits(text, kind, context):
    """The looks the words `text` name, sorted: skeleton, body, carcass; `context` (all the reader's words for the thing)
    says whether a person or an animal is meant."""
    fits = []
    if CORPSE_BODY.search(text):
        fits.append('body')
    if kind != 'bones' and CORPSE_CARCASS.search(text):
        fits.append('carcass')
    bony = CORPSE_SKELETON_ONLY if kind == 'bones' else CORPSE_SKELETON
    if bony.search(text):
        animal, person = CORPSE_ANIMAL.search(context) is not None, CORPSE_PERSON.search(context) is not None
        if person or not animal:
            fits.append('skeleton')
        elif not fits:
            fits.append('bones')
    return sorted(fits)


def corpse_look(kind, p, key):
    """(kind, appearance) of a reading prop the registry made a `corpse` or `bones` (skeleton, skeletons, remains, bones):
    the look its words name, the reader's noun (`kind`) first, then its `what`. skeleton: a skeleton, or remains, of a
    person (or of no animal); body: corpse, body, bodies, cadaver; carcass: carcass, carrion, a dead animal. Words that
    fit several take one by a hash of the room key (stable variety). Bones as such (the `bones` kind: piles, heaps, a
    skull) and the skeleton of an animal stay the `bones` kind's own look."""
    raw = str(p.get('kind', '')).lower().replace('_', ' ')
    what = str(p.get('what', '')).lower()
    fits = corpse_fits(raw, kind, raw + ' ' + what) or corpse_fits(what, kind, raw + ' ' + what)
    if not fits or fits == ['bones']:
        return ('bones', '') if fits else (kind, '')
    fits = [f for f in fits if f != 'bones']
    return 'corpse', fits[int(hashlib.md5(key.encode()).hexdigest(), 16) % len(fits)]


FUNGUS_LOOK = re.compile(
    r'\b(glowing|luminous|(?:bio)?luminescent|phosphorescent|red|black|green|huge|giant)\s+'
    r'(?:(?:black|green|red|white|sickly|cave)\s+){0,2}(?:fungus|fungi|mushrooms?|toadstools?)\b')


def fungus_look(what):
    match = FUNGUS_LOOK.search(what.lower())
    if not match:
        return ''
    look = match[1]
    return 'glowing' if look in ('luminous', 'luminescent', 'bioluminescent', 'phosphorescent') else look


INN_NAMED = re.compile(r'\b(prancing pony)\b')
INN_BOARD = re.compile(r'\bsign ?boards?\b|\bsign of the\b')


def y13_look(kind, p, terrain, key='', place='', under_rock=False, beams_over=False):
    """(kind, appearance, reason) for a reading prop of Y.13's kinds: a corpse the words hang is the hanged one, any other
    by its words (corpse_look(): skeleton, body or carcass); columns its `what` calls wooden are `timber_supports` where
    the room lies `under_rock` or its words name beams (`beams_over`), and wooden beams themselves only `under_rock`; a rope
    hung or dangling is `hanging`; a pool `frozen` or `murky` by its words; a table of stone, marble, granite or rock by
    its `what` (FIX.48); a sign in a place whose name, description or contents (`place`) speak of an inn and of its board carries that inn's own. reason (a census line) when it is not written:
    a nest aloft (props stand on the ground), a pool in a room the map types water (the room is the water)."""
    text = ('%s; %s' % (p.get('what', ''), p.get('where', ''))).lower()
    if kind == 'mushrooms' and terrain in CAVE_TERRAIN:
        return kind, fungus_look(str(p.get('what', ''))), ''
    if kind == 'corpse' and HANGING.search(text):
        return 'hanged', '', ''
    if kind in ('corpse', 'bones'):
        kind, look = corpse_look(kind, p, key)
        return kind, look, ''
    if kind in ('wagon', 'cart'):
        kind, look = wagon_look(kind, p)
        return kind, look, ''
    if kind == 'column' and timber_frame(str(p.get('what', '')), under_rock, beams_over):
        return 'timber_supports', '', ''
    if kind == 'rope':
        return kind, 'hanging' if HANGING.search(text) else '', ''
    if kind == 'table':
        stone = TABLE_STONE.search(str(p.get('what', '')).lower())
        return kind, stone.group(1) if stone else '', ''
    if kind == 'sign_trade':
        inn = INN_NAMED.search(place)
        return kind, inn.group(1).replace(' ', '_') if inn and INN_BOARD.search(place) else '', ''
    if kind == 'nest' and ALOFT.search(text):
        return kind, '', 'a nest in a tree or out of reach: props stand on the ground (Y.13)'
    if kind == 'pool':
        if terrain in WATER_TERRAIN:
            return kind, '', 'a pool in a room the map types water: the room is the water (Y.13)'
        return kind, 'frozen' if FROZEN.search(text) else 'murky' if MURKY.search(text) else '', ''
    return kind, '', ''
