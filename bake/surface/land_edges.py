"""Step 9 of land_compile: `edges`, the land's shape from passability (the user's rule: the land follows what can be walked).

Per room and compass side n/e/s/w one entry:
  {"edge": "walk", "to": [ids]}          the side has an exit
  {"edge": "smooth", "by": level, "nb": id}   closed side, the neighbour across is the same land
  {"edge": "face", "by": level, "why": text, "nb": id}   closed side, the neighbour is different land: an abrupt face
  {"edge": "open", "why": "no neighbour"}   closed side with no room across
  {"edge": "wall", "why": text}          closed side of a canyon member with no room across (FEAT.227): the canyon's wall, not open land
The neighbour across a closed side is a room the DRAWN layout puts against that side (bake/rooms/drawn_sides.py: where the client draws
the rooms, a hand's moves and squeezed rectangles included, never MMapper's cells; route A, 2026-11-29): a room whose one-way exit
reaches this side when it stands there, else the one of the same area sharing the longest stretch of the side, else any. A room the
hand moved away is no neighbour; a side no drawn room touches has none. "What land is it" takes the first level that has both rooms:
  words    the name's form (name_facts) else the land shape (land_world.form(): lc-3); equal -> smooth, unequal -> face
  area     the hill, trench or patch body a room belongs to; a shared body -> smooth, else (one has a body) face
  terrain  the map's terrain class; equal or unknown -> smooth, unequal -> face
Walk and face entries also carry `look` (+ `look_by`, sometimes `owner`, `families`): how the boundary looks, from the pair
of land families (land_looks.py, a trial table); `edge` itself is never touched.
h_rel steps are not an input. Nothing is dropped: every side of every room gets an entry.
"""
import collections
import functools

from bake.inputs import readings_sides
from bake.surface import land_looks
from bake.surface.land_trench import RIM_LANDFORMS
from bake.surface.land_hills import HILL_LANDFORMS
from bake.surface.land_world import HORIZONTAL, LETTER_OF, form
from bake.shared import lexicon

OPP = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e'}
HILL_FORMS = lexicon.HILL_FORMS
# The words level compares land FAMILIES, not words (the lexicon's `families`): a hill's slope and its top are one land, a valley floor
# and a plain are one low ground (a trial grouping, 11-12; the first run compared exact words and called "slope" beside "hill" a face).
BODY_KINDS = ('hill', 'trench', 'patch')
OPEN_KINDS = ('open', 'gentle_slope')     # sd-2 side kinds that say the side is open or flat


def bodies_of(doc):
    """{room id: {(kind, n)}} over the hill, trench and patch objects. A trench's rims stand on the land above it: they are not of its
    body (a rim and its canyon are different land, FEAT.227)."""
    out = collections.defaultdict(set)
    for kind in BODY_KINDS:
        for n, obj in enumerate(doc[kind]):
            for i in list(obj['members']) + ([] if kind == 'trench' else list(obj.get('rims') or ())):
                out[i].add((kind, n))
    return out


def word_label(room, facts, not_hill=()):
    """The land family the room's own words name (lexicon.family), or None: the name's form, else the land shape. A rim room
    named for its canyon ("Canyon Trail" on the cliff top) is the land above it: its shape wins over a canyon form of its name. A room of `not_hill`
    (the hand's, land_hills.members_of()) that its words would make a hill is the ground its reading says, else the hill's foot: low ground."""
    named = (facts.get(str(room.id)) or {}).get('forms')
    if named and form(room) in RIM_LANDFORMS and all(f in lexicon.CANYON_FORMS for f in named):
        named = None
    if named:
        word = 'hill' if any(f in HILL_FORMS for f in named) else named[0]
    else:
        word = form(room)
    if str(room.id) in not_hill and word in ('hill',) + HILL_LANDFORMS:
        word = form(room)
        if lexicon.family(word) in (None, 'high'):
            word = 'foot'
    if word is None:
        return None
    return lexicon.family(word) or word, word


def compare(a, b, bodies, facts, not_hill=()):
    """(same, by, why) for two rooms, by the first level that tells."""
    la, lb = word_label(a, facts, not_hill), word_label(b, facts, not_hill)
    if la is not None and lb is not None:
        return la[0] == lb[0], 'words', '%s (%s) vs %s (%s) (name forms, else land shape)' % (la[1], la[0], lb[1], lb[0])
    ba, bb = bodies.get(a.id, set()), bodies.get(b.id, set())
    if ba or bb:
        same = bool(ba & bb)
        return same, 'area', '%s vs %s (body)' % (sorted(ba) or 'none', sorted(bb) or 'none')
    if a.terrain and b.terrain:
        return a.terrain == b.terrain, 'terrain', '%s vs %s (terrain class)' % (a.terrain, b.terrain)
    return True, 'terrain', 'terrain unknown'


def neighbour(room, letter, rooms, layout, inbound=None):
    """The room across `room`'s closed side `letter` where the rooms are drawn (`layout`, a DrawnLayout), or None (see the module text)."""
    near = [i for i in layout.beside(room.id, letter) if i in rooms]
    if not near:
        return None
    back = [i for i in (inbound or {}).get((room.id, letter)) or () if i in near]
    same_area = [i for i in near if rooms[i].area == room.area]
    return (back or same_area or near)[0]


def side_exclusion(room, letter):
    """What occupies the boundary itself, before the merged slope reading can hide it."""
    for row in (room.reading or {}).get('features') or ():
        if len(row) < 4 or row[0] != 'blocked' or LETTER_OF.get(row[1]) != letter or row[3] not in readings_sides.QUOTED:
            continue
        quote = next((v for v in row[4:] if isinstance(v, str)), '')
        if readings_sides.FAR.search(quote):
            continue
        kind, detail = readings_sides.mapped(row[2], quote, room.terrain or '', room.name + '. ' + room.desc)
        if detail == 'water' or kind in ('stone', 'hedge') and detail != 'bank' or row[2] == 'ditch':
            return row[2]
    for side in room.sides or ():
        if LETTER_OF.get(side.get('side')) != letter or side.get('where') not in ('here', None):
            continue
        kind = side.get('kind')
        if kind == 'gentle_slope' or side.get('way') == 'blocked' and kind in ('built', 'wooded', 'water'):
            return kind
    return ''


def edges_of(room, rooms, layout, bodies, facts, inbound=None, not_hill=()):
    label = functools.partial(word_label, not_hill=not_hill)
    canyon = any(kind == 'trench' for kind, _ in bodies.get(room.id, ()))
    out = {}
    for letter in HORIZONTAL:
        if room.exs.get(letter):
            out[letter] = {'edge': 'walk', 'to': list(room.exs[letter])}
            first = room.exs[letter][0]
            if first in rooms:
                out[letter].update(land_looks.look_of(room, rooms[first], True, facts, label))
            continue
        nb = neighbour(room, letter, rooms, layout, inbound)
        if nb is None:
            out[letter] = {'edge': 'wall', 'why': 'canyon member, no room across'} if canyon else {'edge': 'open', 'why': 'no neighbour'}
            continue
        same, by, why = compare(room, rooms[nb], bodies, facts, not_hill)
        out[letter] = ({'edge': 'smooth', 'by': by, 'nb': nb} if same else {'edge': 'face', 'by': by, 'why': why, 'nb': nb})
        if not same:
            out[letter].update(land_looks.look_of(room, rooms[nb], False, facts, label))
            if any(kind == 'hill' for kind, _ in bodies.get(room.id, ())):
                excluded = side_exclusion(room, letter) or side_exclusion(rooms[nb], OPP[letter])
                if excluded:
                    out[letter]['hill_exclusion'] = excluded
    return out


def inbound_of(rooms):
    """{(target id, letter): [source ids]}: a closed side of the target that a one-way exit from a source reaches."""
    out = collections.defaultdict(list)
    for i, r in rooms.items():
        for letter, targets in r.exs.items():
            if letter in OPP:
                for t in targets:
                    if t in rooms and OPP[letter] not in rooms[t].exs:
                        out[(t, OPP[letter])].append(i)
    return out


def counts(rows):
    c = collections.Counter()
    for row in rows.values():
        for e in row['edges'].values():
            c[e['edge'] + (':' + e['by'] if 'by' in e and e['edge'] == 'face' else '')] += 1
    return dict(sorted(c.items()))


def disagreements(rooms, rows):
    """Review lines: a face on a side an sd-2 reading calls open or flat."""
    out = []
    for i, row in sorted(rows.items(), key=lambda kv: int(kv[0])):
        room = rooms[int(i)]
        for letter, e in row['edges'].items():
            sd = (row.get('sides') or {}).get(letter)
            if e['edge'] == 'face' and sd and sd['src'] == 'sd-2' and sd['v'].get('kind') in OPEN_KINDS:
                out.append('%s "%s" %s: face by %s (%s) but sd-2 reads %s' % (i, room.name, letter, e['by'], e['why'], sd['v']['kind']))
    return out
