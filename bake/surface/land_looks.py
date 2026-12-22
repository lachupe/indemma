"""The look of a land boundary (TRIAL, 11-12): how a walk or a closed side between two rooms should LOOK.

Exits alone decide passability (the `edge` of land_edges); the readings only form the view. The pair of land families
on the two sides (the lexicon's families: high, low, cut, under, built; plus water) picks one look from this table.
Review it in game terms; the first row whose pair fits wins. "here" is the room that owns the side, "there" is across.

  pair (here vs there)                  walk (an exit)    closed side
  high vs low, low vs high              slope_path        rock_step (words: cliff, scarp, crag, sheer, rock face),
                                                          else steep_bank (never a slope: a closed side between
                                                          different land is an abrupt face, FEAT.226, the user 11-11)
  same family                           (no look)         (no look: smooth)
  water vs land (WATER, SHALLOW,        ford_or_bank      bank   (walk is `ford` when the words say ford)
    RAPIDS terrain, or water rows)
  built vs not built                    opening           building_side   (owner "sides": a hint, the side pieces draw it)
  under (cave, tunnel) vs high/low/cut  cave_mouth        rock_wall
  under vs built                        hewn_doorway      hewn_wall
  cut vs high/low                       path_down (here is outside the cut) / path_up (here is inside)
                                                          canyon_wall (inside the cut) / rim_edge (outside)
  anything else (a family unknown)      closed only: "change", the two families named; a walk gets no look

Each entry also carries `look_by` (the words or terrain that chose it). `edge` is never changed.
"""
import collections

from bake.shared import vocab
from bake.surface.land_world import feature_value, features, form, verdict

WATER_TERRAIN = tuple(vocab.terrain('water'))
CLIFF_WORDS = ('cliff', 'scarp', 'crag', 'sheer', 'rock face')
LAND = ('high', 'low', 'cut')


UNDER_TERRAIN = ('CAVERN', 'TUNNEL')
BUILT_TERRAIN = vocab.terrain("town")


def family(room, facts, fam_of, word_label):
    """(family, why) of a room: water, else the words' family (name forms, land shape), else under or built by its terrain (the land
    shape names neither), else (None, why)."""
    if room.terrain in WATER_TERRAIN:
        return 'water', 'terrain %s' % room.terrain
    if verdict(room, 'ground') == 'water' or features(room, 'water', 'kind') or features(room, 'water', 'flow'):
        return 'water', 'rr-6 water'
    label = word_label(room, facts)
    if label is None:
        if room.terrain in UNDER_TERRAIN:
            return 'under', 'terrain %s' % room.terrain
        if room.terrain in BUILT_TERRAIN:
            return 'built', 'terrain %s' % room.terrain
        return None, 'no words'
    return label[0], label[1]


def text_of(room, facts):
    """The words of a room: its name, name forms, land shape, side kinds and relief rows, lower case."""
    parts = [room.name or '', ' '.join((facts.get(str(room.id)) or {}).get('forms') or ()), str(form(room) or '')]
    parts += [str(s.get('kind', '')) + ' ' + str(s.get('side', '')) for s in room.sides or () if isinstance(s, dict)]
    parts += [str(r[2]) for r in features(room, 'relief', 'kind')] + [str(r[2]) for r in features(room, 'sides', 'relief')]
    return ' '.join(parts).lower()


def pick(fa, fb, walk, words):
    """(look, owner or None) for the family pair (here, there); None when no look is called for."""
    if fa == fb:
        return None
    pair = {fa, fb}
    ford = 'ford' in words
    if 'water' in pair:
        return ('ford' if ford else 'ford_or_bank') if walk else 'bank', None
    if 'built' in pair:
        return ('opening', 'sides') if walk else ('building_side', 'sides')
    if 'under' in pair:
        if pair & set(LAND):
            return ('cave_mouth' if walk else 'rock_wall'), None
        return None
    if pair == {'high', 'low'}:
        if walk:
            return 'slope_path', None
        if any(w in words for w in CLIFF_WORDS):
            return 'rock_step', None
        return 'steep_bank', None
    if 'cut' in pair and pair & {'high', 'low'}:
        inside = fa == 'cut'
        return (('path_up' if inside else 'path_down') if walk else ('canyon_wall' if inside else 'rim_edge')), None
    return None


def under_built(fa, fb, walk):
    if {fa, fb} == {'under', 'built'}:
        return 'hewn_doorway' if walk else 'hewn_wall'
    return None


def look_of(room, other, walk, facts, word_label):
    """{'look', 'look_by', ['owner'], ['families']} for a side of `room` toward `other`, or {} when none."""
    fa, wa = family(room, facts, None, word_label)
    fb, wb = family(other, facts, None, word_label)
    by = '%s (%s) vs %s (%s)' % (wa, fa, wb, fb)
    if fa is None or fb is None:
        return {} if walk else {'look': 'change', 'look_by': by, 'families': [fa or 'unknown', fb or 'unknown']}
    uh = under_built(fa, fb, walk)
    if uh:
        return {'look': uh, 'look_by': by}
    words = text_of(room, facts) + ' ' + text_of(other, facts)
    got = pick(fa, fb, walk, words)
    if got is None:
        if fa == fb:
            return {}
        return {'look': 'change', 'look_by': by, 'families': [fa, fb]}
    out = {'look': got[0], 'look_by': by}
    if got[1]:
        out['owner'] = got[1]
    return out


def counts(rows):
    c = collections.Counter()
    for row in rows.values():
        for e in row['edges'].values():
            if 'look' in e:
                c[e['look']] += 1
    return dict(sorted(c.items()))
