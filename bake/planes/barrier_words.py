#!/usr/bin/env python3
"""Barrier words per side (FEAT.91 package 16, docs/tasks/natural-separators/BARRIER-WORDS.md).

Each sentence of a room's description that states a barrier ("A nearly continuous wall of trees and greenery blocks your
way north and east") becomes side -> barrier kind for every compass side it names, with the sentence as evidence:

  data/sides/barrier_words.json   {"rooms": {"<overlay key>": {"<side>": {kind, evidence, words, height?, dense?}}}}

A table of what the words say, not a layer: nothing loads it yet. The barrier record (package 11), the default for
undescribed sides (17) and the bake read it when they come; until then the drawn side kinds stay
data/overlays/readings_sides.json's (the stored readings' quoted `blocked` rows). The census compares the two and counts
the sides whose drawn kind would change if the words decided.

How a sentence is read (one rule, barrier_sides()):
  - a barrier: a blocking verb or phrase (BLOCK: blocks, prevents, impassable, too steep, cannot go, walls off...), not
    negated just before it ("do not block"), not a view ("blocks all view", NOT_BARRIER);
  - split into clauses at ';', ', but', ', while', ' while ' and ', and' not followed by a direction; the clauses with a
    blocking word are read, each on its own;
  - the sides: the compass words of that clause (north, northern, northward...; diagonals are counted, not used); "both
    sides", "either side", "all sides", "every direction", "elsewhere", "other directions" mean every compass side
    without a way through it; "except (to the) X" leaves X out. A clause with a blocking word and no side of its own
    takes the sides of the sentence's other clauses only when it says "that direction"/"there"; otherwise it is "not
    understood: no side";
  - the kind: the first of KINDS (an order of precedence, landforms before cover, cover before built things) whose words
    the clause holds; "a wall of trees" is growth, not a wall; a wall the words make the land's (rs.mapped(): rock walls,
    a gorge's walls) is a cliff, a wooden one a fence, a ruined one a ruin; a slope or bank with rock words in its clause
    is a rock slope (MAPEDIT.9: 15161 "a steep slope covered by fallen boulders blocks your way south" is south = rock
    slope), else an earth bank;
  - height: readings_sides.height_of() (low / high); dense: DENSE words (thick, impenetrable, tangled...).
A side a way leads through (readings_sides.closed_ways()) is not written: the words then describe the land beyond.
Where two clauses name one side, the kind first in KINDS wins and both sentences stay as evidence.

  python3 tools/barrier_words.py [--map=MAP] [--out=data/sides/barrier_words.json] [--report=FILE] [--dry-run]
"""
import argparse
import collections
import json
import os
import re

from bake.inputs import readings_sides as rs  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.planes import landform_names
from bake.shared import words as word_lists  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

TABLE = os.path.join(rr.ROOT, 'data', 'sides', 'barrier_words.json')
LETTERS = ('n', 'e', 's', 'w')
BLOCK = re.compile(
    r"\b(?:impassable|impenetrable|unpassable|untraversable|block(?:s|ed|ing)?|prevent(?:s|ed|ing)?|"
    r"bar(?:s|red|ring)? (?:the |your |any )?(?:way|passage|path|travel|progress|movement)|barring|no way|"
    r"too (?:steep|thick|dense|deep|high|sheer|tangled|overgrown|wide|strong|swift)|"
    r"walls? (?:you )?(?:off|in)|walled off|hems? (?:you )?in|fences? (?:you )?in|keeps? you from|stops? you|"
    r"(?:is|are) no (?:passage|path|way)|no passage|halts? (?:your|any)|closes? off|cuts? off|"
    r"surround\w* (?:you )?on (?:all|every) sides?|surround\w*(?=[^.]*\bexcept\b))\b", re.I)
# Weaker words state a barrier only beside a word of going (MOVE): "cannot pass", "makes travel impossible", not
# "cannot be sure" or "impossible to tell".
WEAK = re.compile(r"\b(?:cannot|can ?not|can't|unable|impossible|prohibit\w*|hinder\w*|inhibit\w*|obstruct\w*)\b",
                  re.I)
MOVE = re.compile(r"\b(?:go|goes|going|pass\w*|travel\w*|enter\w*|leav\w*|climb\w*|cross\w*|proceed\w*|continu\w*|"
                  r"reach\w*|mov\w*|walk\w*|get through|push\w*|journey\w*|ventur\w*|swim\w*|descend\w*|ascend\w*|"
                  r"approach\w*|progress|passage|way|access\w*|wad\w*|penetrat\w*|step\w*)\b", re.I)
NEGATED = re.compile(r"\b(?:not|never|no longer|n't)\b(?:\W+\w+){0,4}?\W+(?:block|prevent|bar|hinder|impassable|"
                     r"impossible|inhibit|obstruct)\w*$", re.I)
# Not a barrier of the way: a view, a light, a sound or the wind blocked; a door or a gate's lock.
NOT_BARRIER = re.compile(r"\b(?:block\w*|cut\w* off|bar\w*|hinder\w*|obstruct\w*)\b(?:\W+\w+){0,4}?\W+(?:view|sight|"
                         r"light|sun\w*|wind|sound|noise|sky|stars|vision)\b|\b(?:view|sight|light|sun\w*|wind|sound|"
                         r"noise|sky|vision)\b(?:\W+\w+){0,3}?\W+(?:block\w*|cut off|hinder\w*|obstruct\w*)\b|"
                         r"\b(?:cannot|can't|unable to) (?:see|hear|tell|help|imagine|make out|believe|remember|shake|"
                         r"resist|find|know|decide|discern|seem)\b", re.I)
SPLIT = re.compile(r";|,\s*(?:but|while|whereas|yet)\b|\swhile\s|,\s*and\b(?!\s+(?:to the\s+)?(?:north|south|east|west))"
                   r"|\s+and\s+(?=(?:in|to|on|towards?) the (?:north|south|east|west))",
                   re.I)
SIDE_RX = {'n': r'north(?:ern|wards?)?(?![- ]?(?:east|west))', 's': r'south(?:ern|wards?)?(?![- ]?(?:east|west))',
           'e': r'(?<![a-z-])east(?:ern|wards?)?', 'w': r'(?<![a-z-])west(?:ern|wards?)?'}
SIDE_WORDS = {d: re.compile(r'\b' + rx + r'\b', re.I) for d, rx in SIDE_RX.items()}
DIAGONAL = re.compile(r'\b(?:north|south)[- ]?(?:east|west)(?:ern|wards?)?\b', re.I)
EVERY_SIDE = re.compile(r"\b(?:both sides|either side|all sides|every side|each side|all directions|every direction|"
                        r"any direction|all other directions|other directions|elsewhere|all around|on all sides|anywhere but|"
                        r"any way but|every way but)\b", re.I)
EXCEPT = re.compile(r"\bexcept(?: for)?(?: (?:to|towards?) the| the way| due)?\s+((?:(?:north|south|east|west)\w*"
                    r"(?:,?\s*(?:and|or)?\s*)?)+)", re.I)
BACK_REF = re.compile(r"\b(?:that direction|that way|there|this way|those directions)\b", re.I)
DENSE = re.compile(r"\b(?:dense\w*|thick\w*|impenetrable|impassable|tangle\w*|entangle\w*|entwined|overgrown|"
                   r"(?:nearly |almost )?continuous|matted|choked|wild\w*)\b", re.I)
# The kinds in order of precedence: the first whose words a clause holds names the side.
KINDS = [
    ('cliff', r'cliff\w*|precipice\w*|sheer (?:rock|stone|face|wall)\w*|rock ?faces?|crags?|craggy'),
    ('chasm', r'chasms?|gorges?|ravines?|abyss|crevasses?|gully|gullies|drops? (?:off|away|sharply|down)|'
              r'sheer drop|steep drop|drops?|ledges?|pit|cracks?|fissures?'),
    ('slope', r'slopes?|banks?|riverbanks?|embankments?|escarpments?|scarps?|inclines?|' + landform_names.noun('slope', 'hillside') + r'|mounds?|dikes?|'
              r'dykes?|levees?|rises?|' + landform_names.noun('ridge', 'ridge')),
    ('rock', r'boulders?|rocks?|rocky|rubble|scree|stones|debris|outcrop\w*|slabs?|talus|granite'),
    ('mountain', r'mountains?|peaks?|mountainside|' + landform_names.noun('hill', 'hill')),
    ('ice', r'ice|icy|snow\w*|glaciers?'),
    ('marsh', r'marsh\w*|bogs?|boggy|swamp\w*|mire|quagmire|mud|muddy|reeds?|rushes|fens?'),
    ('water', r'rivers?|streams?|currents?|rapids|waters?|lakes?|pools?|sea|waves|torrent|brook|creek'),
    ('hedge', r'hedge\w*'),
    ('thorns', r'thorn\w*|brambles?|briars?|nettles?'),
    ('growth', r'trees?|forest|woods?|woodland|trunks?|logs?|dead ?wood|deadfall|undergrowth|thickets?|bush\w*|brush\w*|shrub\w*|'
               r'scrub|vines?|creepers?|ivy|roots?|branches|weeds?|vegetation|foliage|greenery|ferns?|plants?|'
               r'grass(?:es)?|growth|oaks?|pines?|willows?|birch\w*|hazels?|groves?|copses?|webs?|wilderness'),
    ('fence', r'fence\w*|palisade\w*|stakes|pal(?:e|ing)s|stockade'),
    ('ruin', r'ruin\w*'),
    ('wall', r'walls?|buildings?|barricade\w*|gates?|houses?|towers?'),
    ('mist', r'mist\w*|fog\w*|darkness|haze'),
]
KIND_RX = [(k, re.compile(r'\b(?:' + rx + r')\b', re.I)) for k, rx in KINDS]
KIND_ORDER = [k for k, _ in KINDS] + ['rock_slope', 'bank']
HEAD_REACH = 16
TARGET = re.compile(r"\b(?:leav\w*|enter\w*|reach\w*|get(?:ting)? (?:out of|into|to|down to|up to)|access\w*|"
                    r"investigat\w*|explor\w*|exit\w*|toward\w*|to the edge of)\s+(?:the |a |an |any |this |that |its )?"
                    r"(?:[\w-]+\s+){0,2}?[\w-]+", re.I)
# What the drawn layer would write for a kind (readings_sides.json `boundaries`, `side_kinds`): '' for none (water bounds
# itself; mist and ice are not drawn as a side). The census compares on the coarse kind.
DRAWN = {'cliff': ('rock', 'cliff'), 'chasm': ('rock', 'cliff'), 'rock_slope': ('rock', ''), 'bank': ('hedge', 'bank'),
         'rock': ('rock', 'scree'), 'mountain': ('rock', ''), 'ice': ('', ''), 'marsh': ('', ''), 'water': ('', ''),
         'hedge': ('hedge', ''), 'thorns': ('hedge', 'thorns'), 'growth': ('hedge', 'wood_edge'),
         'fence': ('hedge', 'fence'), 'ruin': ('stone', 'ruin_wall'), 'wall': ('stone', ''), 'mist': ('', '')}


def drawn_coarse(entry, terrain):
    """The coarse kind readings_sides.json would write for a table entry (DRAWN; a bank by readings_sides.bank_or_rock(),
    which keeps plain rock in the mountains, a town and underground), for the census only."""
    if entry['kind'] == 'bank':
        return rs.bank_or_rock('slope', entry['evidence'], terrain)[0]
    return DRAWN[entry['kind']][0]


def clauses(sentence):
    return [c.strip() for c in SPLIT.split(sentence) if c and c.strip()]


def is_barrier(clause):
    """Whether a clause states a barrier of the way (BLOCK, or WEAK beside a word of going, MOVE; not NEGATED just
    before the word, not NOT_BARRIER, not far: readings_sides.FAR)."""
    return barrier_at(clause) is not None


def sides_named(clause, closed):
    """The compass letters a clause names, (letters, diagonal named). `closed`: the room's sides without a way through,
    for "both sides", "elsewhere" and the like; "except X" leaves X out."""
    found = {d for d, rx in SIDE_WORDS.items() if rx.search(clause)}
    leave = set()
    m = EXCEPT.search(clause)
    if m:
        leave = {d for d, rx in SIDE_WORDS.items() if rx.search(m.group(1))}
        before = clause[:m.start()]
        found = {d for d, rx in SIDE_WORDS.items() if rx.search(before)}
    if EVERY_SIDE.search(clause) or (m and not found):
        found = set(closed) | found
    return found - leave, bool(DIAGONAL.search(clause))


def kind_of(text, terrain='', words=''):
    """The barrier kind of a piece of a sentence and the words that made it, ('', []) for none: the first barrier word
    in it (the phrase's head: "a steep slope covered by fallen boulders"), unless a word of a kind earlier in KINDS
    follows within HEAD_REACH characters ("a sandstone rock cliff"); a wall followed by "of" is no head ("a wall of
    trees" is growth). A slope with rock words (word_lists.SIDES_ROCKY) is a rock slope, else a bank; a wall goes by
    readings_sides.mapped() (the land's walls a cliff, a wooden one a fence, a ruined one a ruin, an earthen one a bank)."""
    hits = []
    for rank, (kind, rx) in enumerate(KIND_RX):
        for m in rx.finditer(text):
            if (kind == 'wall' or m.group(0).lower() in ('mound', 'mounds')) and re.match(r'\s+of\b(?!(?:\W+\w+){0,4}?\W+(?:stones?|bricks?|masonry)\b)',
                                            text[m.end():]):
                continue
            hits.append((m.start(), rank, kind, m))
    if not hits:
        return '', []
    hits.sort(key=lambda h: (h[0], h[1]))
    head = hits[0]
    for h in hits[1:]:
        if h[0] <= head[3].end() + HEAD_REACH and h[1] < head[1]:
            head = h
    kind = head[2]
    found = sorted({h[3].group(0).lower() for h in hits if h[2] == kind})
    if kind == 'slope':
        return ('rock_slope' if word_lists.SIDES_ROCKY.search(text) else 'bank'), found
    if kind == 'wall':
        coarse, fine = rs.mapped('wall', text, terrain, words)
        if coarse == 'rock':
            return 'cliff', found
        if fine in ('fence', 'bank'):
            return fine, found
        if fine == 'ruin_wall':
            return 'ruin', found
    return kind, found


def strip_targets(text):
    """`text` without the places a way leads to ("from leaving the river", "entering the woods"): the barrier's words,
    not its goal's."""
    return TARGET.sub(' ', text)


def barrier_at(clause):
    """The first blocking word of a clause that counts (is_barrier()'s rule), or None."""
    if NOT_BARRIER.search(clause) or rs.FAR.search(clause):
        return None
    for rx in (BLOCK, WEAK):
        for m in rx.finditer(clause):
            if rx is WEAK and not MOVE.search(clause):
                continue
            if not NEGATED.search(clause[:m.end()]):
                return m
    return None


def barrier_sides(text, closed, terrain='', words=''):
    """side letter -> {kind, evidence, words, height?, dense?} for the barrier sentences of `text`, and the census of
    what was not used: (sides, census Counter, list of (reason, sentence))."""
    out, census, odd = {}, collections.Counter(), []
    for sentence in rs.sentences(text):
        parts = clauses(sentence)
        hits = [c for c in parts if is_barrier(c)]
        if not hits:
            continue
        census['barrier sentences'] += 1
        used, before = False, set()
        for c in parts:
            sides, diagonal = sides_named(c, closed)
            m = barrier_at(c) if c in hits else None
            segment = c if m is None else next((g for g in re.split(r',|\s-\s|\s--\s', c) if m.group(0) in g), c)
            if m is not None and not EVERY_SIDE.search(c) and not EXCEPT.search(c):
                tail = segment[segment.find(m.group(0)):]
                sides = sides_named(tail, closed)[0] or sides_named(segment, closed)[0] or sides
            if not sides and (before or BACK_REF.search(c)):
                sides = before
            before = sides or before
            if m is None:
                continue
            kind, found = kind_of(strip_targets(segment), terrain, words)
            if not kind:
                kind, found = kind_of(strip_targets(c), terrain, words)
            if not kind:
                kind, found = kind_of(strip_targets(sentence), terrain, words)
            if not sides:
                why = 'a diagonal side only' if diagonal else 'no side named'
                census['not understood: ' + why] += 1
                odd.append((why, sentence))
                continue
            if not kind:
                census['not understood: no barrier word'] += 1
                odd.append(('no barrier word', sentence))
                continue
            used = True
            for d in sorted(sides):
                entry = {'kind': kind, 'evidence': sentence, 'words': sorted(set(found))}
                height = rs.height_of(segment)
                if height:
                    entry['height'] = height
                if DENSE.search(segment):
                    entry['dense'] = True
                old = out.get(d)
                if old is None or KIND_ORDER.index(kind) < KIND_ORDER.index(old['kind']):
                    if old is not None and old['evidence'] != sentence:
                        entry['evidence'] = sentence + ' | ' + old['evidence']
                    out[d] = entry
                elif old['evidence'] != sentence and sentence not in old['evidence']:
                    old['evidence'] += ' | ' + sentence
        if used:
            census['barrier sentences read'] += 1
    return out, census, odd


def plan(mm, keys, drawn=None):
    """The table's rooms and the report. `drawn`: readings_sides.json's rooms (the drawn side kinds) for the census."""
    drawn = drawn or {}
    ways = rs.closed_ways(mm)
    rooms, census, odd = {}, collections.Counter(), collections.defaultdict(list)
    kinds, terrains = collections.Counter(), collections.Counter()
    compare, changes = collections.Counter(), collections.Counter()
    change_examples, by_kind = collections.defaultdict(list), collections.Counter()
    for i in sorted(mm):
        room, key = mm[i], keys.get(i)
        if not key:
            continue
        closed = [d for d in LETTERS if (i, d) not in ways]
        words = '%s. %s' % (room.get('name') or '', room.get('desc') or '')
        sides, c, notes = barrier_sides(room.get('desc') or '', closed, room.get('terrain', ''), words)
        census.update(c)
        if c['barrier sentences']:
            census['rooms with barrier words'] += 1
        for why, sentence in notes:
            if len(odd[why]) < 12:
                odd[why].append('%d %s: %s' % (i, room.get('name', ''), sentence[:180]))
        table = {}
        for d, entry in sides.items():
            if (i, d) in ways:
                census['side with a way through it: not written'] += 1
                continue
            table[rs.SIDE_NAME[d]] = entry
        if not table:
            continue
        rooms[key] = table
        terrains[room.get('terrain', '')] += 1
        layer = drawn.get(key, {})
        for side, entry in table.items():
            kinds[entry['kind']] += 1
            want = drawn_coarse(entry, room.get('terrain', ''))
            have = layer.get('boundaries', {}).get(side, '')
            have_fine = layer.get('side_kinds', {}).get(side, {}).get('kind', '')
            if not have:
                compare['drawn layer sets nothing (terrain default)' + (': words want none' if not want else '')] += 1
            elif have == 'none' or have_fine == 'sea_edge':
                compare['drawn layer: sea edge or open'] += 1
            elif want == have:
                compare['same coarse kind'] += 1
            else:
                compare['conflict: drawn %s, words %s' % (have, want or 'none')] += 1
                by_kind[(have, entry['kind'])] += 1
                if len(change_examples[(have, entry['kind'])]) < 3:
                    change_examples[(have, entry['kind'])].append('%d %s %s: %s' % (
                        i, side, room.get('name', ''), entry['evidence'][:140]))
            if want and want != have and have != 'none':
                changes['%s -> %s' % (have or 'terrain default', want)] += 1
    report = {
        'rooms with barrier words': census['rooms with barrier words'],
        'barrier sentences': census['barrier sentences'],
        'barrier sentences read': census['barrier sentences read'],
        'rooms in the table': len(rooms), 'sides in the table': sum(kinds.values()),
        'sides by kind': dict(kinds.most_common()),
        'rooms by terrain': dict(terrains.most_common()),
        'not used': {k: v for k, v in census.most_common() if k.startswith('not understood') or k.startswith('side with')},
        'not understood (examples)': dict(odd),
        'against the drawn layer (readings_sides.json)': dict(compare.most_common()),
        'sides whose drawn coarse kind would change': sum(changes.values()),
        'changes by kind': dict(changes.most_common()),
        'conflicts by drawn kind and word kind': {'%s drawn, words %s' % k: v for k, v in by_kind.most_common()},
        'conflict examples': {'%s drawn, words %s' % k: v for k, v in sorted(change_examples.items())},
    }
    return rooms, report


def table(rooms, report):
    return {
        '_comment': [
            'GENERATED by tools/barrier_words.py (FEAT.91 package 16) from the map\'s room descriptions: each barrier '
            'sentence per compass side it names -> the barrier kind, with the sentence as evidence. Never edit by hand.',
            'A table, not a layer: nothing draws from it yet (packages 11 and 17 and the bake will). The drawn side kinds '
            'are data/overlays/readings_sides.json\'s.',
            'Kinds: %s.' % ', '.join(k for k in KIND_ORDER if k != 'slope'),
            'Sides per kind: %s.' % ', '.join('%s %d' % kv for kv in report['sides by kind'].items()),
        ],
        'rooms': rooms,
    }


def build(map_path, layer_path=rs.LAYER):
    mm = rr.load(map_path)
    keys, _ = rr.by_key(mm)
    drawn = {}
    if os.path.exists(layer_path):
        with open(layer_path, encoding='utf-8') as f:
            drawn = json.load(f).get('rooms', {})
    return plan(mm, keys, drawn)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--out', default=TABLE)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    rooms, report = build(a.map)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    os.makedirs(os.path.dirname(a.out), exist_ok=True)
    with open(a.out, 'w', encoding='utf-8') as f:
        json.dump(table(rooms, report), f, ensure_ascii=False, indent=0, sort_keys=True)
        f.write('\n')
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
