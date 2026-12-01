"""The look of a reading prop of Y.13's kinds, chosen from the reader's own words (split out of tools/props_bake.py):
corpses (skeleton, body, carcass), hanged corpses, hanging ropes, frozen or murky pools, stone tables, nests aloft."""
import hashlib
import re

HANGING = re.compile(r'\b(?:hang\w*|hung|dangl\w*|swing\w*|suspended|noose|tied|descend\w*|from (?:the |a |an )?'
                     r'(?:ceiling|roof|beam|rafters?|branch\w*|bough\w*|hooks?|pegs?|bars?))\b')
ALOFT = re.compile(r'\b(?:cliff ?face|face of the cliff|trees?|treetops?|branch\w*|boughs?|canopy|rafters|ceiling|eaves|overhead|above|aloft|high up|'
                   r'out of reach)\b')
FROZEN = re.compile(r'\b(?:frozen|ice|icy|iced)\b')
MURKY = re.compile(r'\b(?:stagnant|murky|algae\w*|brown|foul|slim\w*|scum\w*|mud\w*|muddy|filth\w*|'
                   r'putrid|fetid|stinking|oily)\b')
WATER_TERRAIN = {'WATER', 'SHALLOW', 'UNDERWATER', 'RAPIDS'}
# A table the reader saw of stone (FIX.48): the table kind's look of that name (data/props/rules.json, the stone feast
# table), as the word rules' `appearance` gives it. Read from `what` alone: a `where` "on the stone floor" says nothing.
TABLE_STONE = re.compile(r'\b(stone|marble|granite|rock)\b')


# What lies there for good (FEAT.270 follow-up, the user, 2026-11-15): the look of a corpse prop, chosen from the reader's
# own words for the thing (its kind, `what`), never a slain mob's corpse (the room's contents carry that) and never gore.
# Models: corpse:skeleton (a man's bones lying full length), corpse:body (a long-dead body in a torn cloak), corpse:carcass
# (an old animal carcass, dry hide over a bare ribcage); data/props/rules.json `corpse`.
CORPSE_SKELETON = re.compile(r'\b(?:skeletons?|bones?|skulls?|remains)\b')
CORPSE_SKELETON_ONLY = re.compile(r'\b(?:skeletons?|remains)\b')   # the bones kind's own noun "bones" stays its piles and heaps
CORPSE_BODY = re.compile(r'\b(?:corpses?|bod(?:y|ies)|cadavers?|dead (?:men|man|dwarf|dwarves|elf|elves|orcs?|hobbits?|travell?ers?|'
                         r'soldiers?|warriors?)|slain)\b')
CORPSE_CARCASS = re.compile(r'\b(?:carcass(?:es)?|carrion|dead (?:animals?|beasts?|deer|horses?|ponies|ponys?|wolf|wolves|boars?|'
                            r'sheep|cattle|goats?|oxen|cows?|bears?|stags?|elks?))\b')
CORPSE_ANIMAL = re.compile(r'\b(?:animals?|beasts?|deer|stags?|elks?|horses?|ponies|pony|wolf|wolves|boars?|sheep|cattle|goats?|oxen|'
                           r'cows?|bears?|rats?|bats?|rodents?|squirrels?|hares?|rabbits?|foxes|fox|dogs?|birds?|livestock)\b')
CORPSE_PERSON = re.compile(r'\b(?:men|man|humans?|dwarf|dwarves|dwarven|elf|elves|elven|orcs?|orkish|goblins?|hobbits?|travell?ers?|'
                           r'soldiers?|warriors?|people|persons?|folk|adventurers?|victims?|prisoners?)\b')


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
            fits.append('bones')   # a skeleton of an animal: no animal skeleton model yet (docs/model-requests.md)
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


def y13_look(kind, p, terrain, key=''):
    """(kind, appearance, reason) for a reading prop of Y.13's kinds: a corpse the words hang is the hanged one, any other
    by its words (corpse_look(): skeleton, body or carcass); a rope
    hung or dangling is `hanging`; a pool `frozen` or `murky` by its words; a table of stone, marble, granite or rock by
    its `what` (FIX.48). reason (a census line) when it is not written:
    a nest aloft (props stand on the ground), a pool in a room the map types water (the room is the water)."""
    text = ('%s; %s' % (p.get('what', ''), p.get('where', ''))).lower()
    if kind == 'corpse' and HANGING.search(text):
        return 'hanged', '', ''
    if kind in ('corpse', 'bones'):
        kind, look = corpse_look(kind, p, key)
        return kind, look, ''
    if kind == 'rope':
        return kind, 'hanging' if HANGING.search(text) else '', ''
    if kind == 'table':
        stone = TABLE_STONE.search(str(p.get('what', '')).lower())
        return kind, stone.group(1) if stone else '', ''
    if kind == 'nest' and ALOFT.search(text):
        return kind, '', 'a nest in a tree or out of reach: props stand on the ground (Y.13)'
    if kind == 'pool':
        if terrain in WATER_TERRAIN:
            return kind, '', 'a pool in a room the map types water: the room is the water (Y.13)'
        return kind, 'frozen' if FROZEN.search(text) else 'murky' if MURKY.search(text) else '', ''
    return kind, '', ''
