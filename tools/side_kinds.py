#!/usr/bin/env python3
"""One kind for every closed outdoor side (FEAT.91 package 17, docs/tasks/natural-separators/BARRIER-WORDS.md "Default").

The unit is the EDGE between two cells of the grid at one level (one barrier per edge, package 11): every closed side
(no way through it, readings_sides.closed_ways()) of an outdoor room (OUTDOOR) lies on one, and both rooms' copies of
an edge get the same kind. Per edge, one path (edge_candidates(), then pick()):
  1. the candidates: every plausible kind for the pair of terrain classes, with a weight (CANDIDATES, first match on
     the pair, symmetric; nobody across counts as the room's own terrain, but open land for water: the shore);
  2. the evidence, strongest first, each a small function that removes or weights candidates (EVIDENCE); the chain of
     what applied is the edge's reason. `words` (a room's own barrier words for that side, package 16) and `reading`
     (readings_sides' finer kind, built on the same land) decide outright; the rest weight: `water` (the water's kind: river, lake, sea,
     shallow, rapids, from the bake's own water.json and sea mask), `drop` (the height across the edge on the bake's
     own height.bin, the water's level for water), `settled`, `wild`, `marsh near`, `high country`
     (the rooms within AREA cells: their terrains and words);
  3. a seeded, coherent pick: edges of one border (sharing a grid corner where no third edge meets, the same level and
     the same candidates after the evidence) form a run; a run takes ONE kind, drawn by weight with a seed made of its
     first room's key and side (the rooms' stored keys, FEAT.106's way: no map position, no id), so the kind changes
     only at a junction, a terrain change or new evidence, never side by side by chance.

  <out folder>/side_kinds.json   {"rooms": {"<overlay key>": {"<side>": {"kind", "reason": [...], "candidates": {...}}}}}

Kinds: package 16's (barrier_words.KIND_ORDER) and two of the shore: `reeds` (a reed bed at the water's edge) and
`shore` (a gravel or stone shore with a low lip).

A STAGE OF THE BAKE (BAKE.12): the planes stage makes the table on the land THIS bake wrote (stage(): its water.json, its sea
mask, its height.bin, and readings_sides built on that same land) before its tiles, writes it as the out folder's side_kinds.json
(an output of the bake, with the table's `land`: land_key()), and face_kinds.py and side_facts.terrain_facts() read that file there. No
committed table and no shipped land is read, so bake N+1 does not depend on bake N's land. Its other inputs are the committed
ones: the map, the barrier words (data/sides/barrier_words.json), the hand's lines (data/overlays/sides_hand.json) and the layers'
hand sides. This tool is the census over that stage, on any world folder (default the shipped one).
The census counts kinds by terrain pair, which evidence decided, the run lengths and the sides whose drawn kind would
change (drawn_kind(): what is drawn now).

  python3 tools/side_kinds.py [--map=MAP] [--world=data/world] [--out=FILE] [--area=ID]   (the census; --out writes the table)
"""
import argparse
import collections
import hashlib
import json
import os
import re
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
import barrier_words as bw  # noqa: E402
from bake.shared import exit_rule  # noqa: E402
from bake.inputs import readings_sides as rs  # noqa: E402
from bake.side_pieces import side_small as sm
from bake.inputs import drawn_rooms as rd, room_reading as rr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.words import MARSH_WITH_REEDS as MARSH_WORDS  # noqa: E402  (BAKE.6: bake/shared/words.py; the marsh words and reeds)

TABLE_NAME = 'side_kinds.json'     # in the bake's out folder (an output)
SIDES_HAND = os.path.join(rr.ROOT, 'data', 'overlays', 'sides_hand.json')
HAND_COMMENT = [
    'The user\'s lines of closed sides (FEAT.91 package 17, the user 2026-10-25: "I will sometimes give my opinion on '
    'what this or the other line (a set of neighbouring sides) should be ... And this should then be prefered"). '
    'Read by tools/side_kinds.py: the strongest evidence, above a room\'s own words; a line\'s sides are one run.',
    'lines: {"<name>": {"kind": one of bake/side_plan/side_hand.py HAND_KINDS, "sides": ["<map room id> <north|east|south|west>", '
    '...], "origin": "hand", "evidence": who said it, when, their words}}. Write with tools/side_kinds.py --add-line.',
    'A line of a face kind (cliff: bake/side_plan/side_hand.py face_lines()) also states "way": "up" (the land beyond stands over the room) or "down" '
    '(under it), and may state "by_at_least" (the step at the least, else side_hand.FACE_HEIGHT): a height statement the story and the '
    'side facts hold (FIX.798 call C).',
]
WORLD = os.path.join(rr.ROOT, 'data', 'world')
KINDS = bw.KIND_ORDER + ['reeds', 'shore', 'rapids', 'palisade']
CLASS = {'MOUNTAINS': 'mountain', 'HILLS': 'hills', 'WATER': 'water', 'RAPIDS': 'water', 'UNDERWATER': 'water',
         'SHALLOW': 'shallow', 'FOREST': 'forest', 'BRUSH': 'brush', 'FIELD': 'open', 'ROAD': 'open', 'CITY': 'town',
         'INDOORS': 'built', 'TUNNEL': 'under', 'CAVERN': 'under'}
CLASS_ORDER = ['mountain', 'under', 'town', 'built', 'water', 'shallow', 'hills', 'forest', 'brush', 'open']
OUTDOOR = ('FIELD', 'ROAD', 'FOREST', 'BRUSH', 'HILLS', 'MOUNTAINS', 'WATER', 'RAPIDS', 'SHALLOW', 'CITY')
LAND = {'hills', 'forest', 'brush', 'open'}
WET = {'water', 'shallow'}
# (classes one cell of the pair must have, classes the other must have, {kind: weight}); the first that matches wins.
CANDIDATES = [
    ({'mountain'}, {'water'}, {'cliff': 3, 'rock': 2, 'mountain': 1}),
    ({'mountain'}, None, {'mountain': 4, 'cliff': 1, 'rock': 1}),
    ({'under'}, None, {'rock': 1}),
    ({'town', 'built'}, WET, {'wall': 3, 'shore': 1}),                       # a quay, or a town's strand
    ({'water'}, {'water'}, {'rock': 2, 'shore': 1}),                         # rocks or a gravel bar between two waters
    ({'shallow'}, {'water', 'shallow'}, {'reeds': 3, 'marsh': 2}),
    ({'shallow'}, None, {'marsh': 3, 'reeds': 2, 'bank': 1}),
    ({'water'}, LAND, {'bank': 4, 'reeds': 2, 'shore': 1, 'rock': 1, 'cliff': 1}),
    ({'hills'}, None, {'bank': 4, 'rock': 2, 'rock_slope': 1, 'cliff': 1}),  # the hill scarp: the steep earth cliff
    ({'town', 'built'}, None, {'wall': 3, 'fence': 1}),
    ({'forest'}, None, {'growth': 4, 'thorns': 1, 'bank': 1}),
    ({'brush'}, None, {'thorns': 3, 'growth': 2, 'hedge': 1}),
    ({'open'}, {'open'}, {'hedge': 4, 'fence': 2, 'wall': 1, 'bank': 1}),
]
AREA = 2                     # cells round the edge the area evidence reads (Chebyshev, the same level)
SETTLED_LEAST = 2            # civil rooms in the area that make it settled
WILD_LEAST = 3               # wild rooms in the area (none civil) that make it wild
MARSH_LEAST = 2              # marsh rooms in the area
HIGH_SHARE = 0.5             # share of hills and mountain rooms in the area for high country
DROP_HIGH, DROP_MID, DROP_LOW = 6.0, 2.4, 1.0
UP, DOWN = 3.0, 0.3
SETTLED_WORDS = re.compile(r'\b(?:villages?|hamlets?|farm\w*|homesteads?|inns?|taverns?|towns?|cottages?|houses?|barns?|'
                           r'corn|cornfields?|wheat|barley|oats|crops?|orchards?|gardens?|paddocks?|pastures?|plough\w*|'
                           r'cultivat\w*|vineyards?|mill|smithy|stables?|sheep|cattle|cows?|hedgerows?|farmland)\b', re.I)
WILD_WORDS = re.compile(r'\b(?:wild\w*|untamed|desolate|barren|deserted|forsaken|lonely|primeval|ancient forest|'
                        r'deep (?:in(?:to)? )?(?:the )?(?:forest|woods?)|dark forest|no sign of)\b', re.I)
# What is drawn now, in the same kinds: readings_sides.json's fine kinds and coarse kinds, and the room's terrain where
# the layer says nothing (MapPresentation.closed_kind(), RoomBorders.accent_of()'s place).
DRAWN_FINE = {'cliff': 'cliff', 'crag': 'cliff', 'scree': 'rock', 'bank': 'bank', 'brush': 'growth', 'thorns': 'thorns',
              'wood_edge': 'growth', 'fence': 'fence', 'ruin_wall': 'ruin', 'hedge': 'hedge', 'sea_edge': 'water'}
DRAWN_TERRAIN = {'MOUNTAINS': 'mountain', 'HILLS': 'rock', 'WATER': 'rock', 'RAPIDS': 'rock', 'SHALLOW': 'rock',
                 'FOREST': 'growth', 'FIELD': 'hedge', 'ROAD': 'hedge', 'BRUSH': 'hedge', 'CITY': 'wall'}


def pair_classes(terrain, across=''):
    """The two classes of an edge ('' across: nobody there, the room's own class, open land beside water)."""
    a = CLASS.get(terrain, 'open')
    b = CLASS.get(across, 'open') if across else 'open' if a == 'water' else a
    return a, b


def candidates(terrain, across=''):
    """Every plausible kind of a closed side between `terrain` and `across`, with its weight (CANDIDATES); symmetric."""
    a, b = pair_classes(terrain, across)
    for one, other, kinds in CANDIDATES:
        for x, y in ((a, b), (b, a)):
            if x in one and (other is None or y in other):
                return dict(kinds)
    return {'hedge': 1}


# --- the evidence: each takes the edge's facts and the candidates, returns (new candidates, note) or None -----------

def _weight(cands, factors):
    """Candidates times factors (0 removes); None when nothing changes or nothing would be left."""
    out = {k: w * factors.get(k, 1.0) for k, w in cands.items()}
    out = {k: round(w, 3) for k, w in out.items() if w > 0}
    if not out or out == cands:
        return None
    return out


def ev_hand(facts, cands):
    """A line the user drew by hand (data/overlays/sides_hand.json) decides, above every word."""
    hand = facts.get('hand')
    if not hand:
        return None
    return {hand[1]: 1}, 'hand %s' % hand[0]


def ev_words(facts, cands):
    """A room's own barrier words for its side on this edge decide (the first room by key; across counts the same)."""
    for key, kind in facts.get('words', ()):
        return {kind: 1}, 'words %s' % key
    return None


def ev_reading(facts, cands):
    """The stored readings' finer kind of a side on this edge decides (a coarse kind alone is a guess: not taken)."""
    for key, fine in facts.get('readings', ()):
        if fine in DRAWN_FINE:
            return {DRAWN_FINE[fine]: 1}, 'reading %s %s' % (key, fine)
    return None


WATER_FACTORS = {
    'sea': {'shore': UP, 'rock': 2, 'cliff': 2, 'reeds': 0, 'marsh': 0},
    'lake': {'shore': UP, 'reeds': 2},
    'river': {'bank': 2, 'reeds': 1.5},
    'shallow': {'reeds': UP, 'marsh': 2, 'shore': DOWN},
    'rapids': {'rock': UP, 'cliff': 2, 'reeds': 0, 'marsh': 0},
}


def ev_water(facts, cands):
    """The water's kind beside the edge: sea shores and rapids are rock, lakes a shore, still water reeds."""
    kind = facts.get('water')
    if kind not in WATER_FACTORS:
        return None
    out = _weight(cands, WATER_FACTORS[kind])
    return (out, 'water %s' % kind) if out else None


def ev_drop(facts, cands):
    """The height across the edge on the shipped land: a big drop is a cliff, a mid one a bank, level ground low."""
    dz = facts.get('drop')
    if dz is None:
        return None
    if dz >= DROP_HIGH:
        out = _weight(cands, {'cliff': 5, 'rock_slope': 2, 'mountain': 2, 'reeds': 0, 'marsh': 0, 'hedge': 0,
                              'fence': 0, 'shore': 0})
    elif dz >= DROP_MID:
        out = _weight(cands, {'bank': 2, 'rock_slope': 1.5, 'reeds': 0, 'shore': 0.5})
    elif dz < DROP_LOW:
        out = _weight(cands, {'cliff': 0, 'rock_slope': 0, 'reeds': 1.5, 'shore': 1.5})
    else:
        return None
    return (out, 'drop %.1f' % dz) if out else None


def ev_settled(facts, cands):
    """Villages, farms, corn and houses nearby: fences and walls of people beside the hedge (dry edges only: a quay
    is the town's own table row)."""
    if facts.get('civil', 0) < SETTLED_LEAST or facts.get('water'):
        return None
    out = _weight(cands, {'fence': 2, 'wall': 2, 'bank': 0.5, 'thorns': DOWN, 'growth': 0.5})
    return (out, 'settled %d' % facts['civil']) if out else None


def ev_wild(facts, cands):
    """Wild, deep or empty land with nobody about: no hedge, fence or wall."""
    if facts.get('civil', 0) or facts.get('wild', 0) < WILD_LEAST:
        return None
    out = _weight(cands, {'hedge': 0, 'fence': 0, 'wall': 0})
    return (out, 'wild %d' % facts['wild']) if out else None


def ev_marsh(facts, cands):
    """Marsh, reeds or shallow water nearby: reeds and wet ground."""
    if facts.get('marsh', 0) < MARSH_LEAST:
        return None
    out = _weight(cands, {'reeds': UP, 'marsh': 2})
    return (out, 'marsh near %d' % facts['marsh']) if out else None


def ev_high(facts, cands):
    """Hill and mountain country round about: rock and cliffs (mountain sides keep their own mix)."""
    if facts.get('high', 0.0) < HIGH_SHARE or 'mountain' in cands:
        return None
    out = _weight(cands, {'cliff': 2, 'rock': 2, 'rock_slope': 1.5})
    return (out, 'high country') if out else None


# Strongest first; a deciding one (words, reading) ends the chain.
EVIDENCE = [(ev_hand, True), (ev_words, True), (ev_reading, True), (ev_water, False), (ev_drop, False), (ev_settled, False),
            (ev_wild, False), (ev_marsh, False), (ev_high, False)]


def edge_candidates(facts):
    """(candidates left, reason chain, decider, the evidence applied) of one edge: the table, then the evidence in
    order. The decider is the last evidence that changed the leading candidate ('table' if none did)."""
    cands = candidates(facts['terrain'], facts.get('across', ''))
    chain = ['table %s/%s' % pair_classes(facts['terrain'], facts.get('across', ''))]
    decider, applied = 'table', []
    for fn, decides in EVIDENCE:
        got = fn(facts, cands)
        if not got:
            continue
        lead = max(sorted(cands), key=cands.get)
        cands, note = got
        chain.append(note)
        applied.append(fn.__name__[3:])
        if decides or max(sorted(cands), key=cands.get) != lead:
            decider = fn.__name__[3:]
        if decides:
            break
    return cands, chain, decider, applied


def pick(cands, seed):
    """One kind of the candidates, drawn by weight with a seed text (deterministic)."""
    u = int(hashlib.sha1(seed.encode('utf-8')).hexdigest()[:12], 16) / float(16 ** 12)
    total = sum(cands.values())
    acc = 0.0
    for kind in sorted(cands):
        acc += cands[kind] / total
        if u < acc:
            return kind
    return sorted(cands)[-1]


# --- the map: edges, their facts, runs ------------------------------------------------------------------------------

def context(facts, cands, applied):
    """What a run shares: a decided kind (words, reading), or the terrain pair, the water's kind and the area evidence
    that applied. The drop is left out: it varies along a border, and run_kinds() splits where it rules the kind out."""
    if applied and applied[-1] == 'hand':
        return ('hand', facts['hand'][0])
    if applied and applied[-1] in ('words', 'reading'):
        return ('fixed',) + tuple(sorted(cands))
    pair = tuple(sorted(pair_classes(facts['terrain'], facts.get('across', ''))))
    return pair + (facts.get('water', ''),)


def edge_of(x, y, z, d):
    """The edge key of cell (x, y, z)'s side d: (x, y, z, 'n' or 'e') of the cell south or west of it."""
    if d in ('n', 'e'):
        return (x, y, z, d)
    dx, dy = rs.STEP[d]
    return (x + dx, y + dy, z, rs.OPPOSITE[d])


def corners(edge):
    x, y, z, d = edge
    return ((x, y + 1, z), (x + 1, y + 1, z)) if d == 'n' else ((x + 1, y, z), (x + 1, y + 1, z))


def linked(at, e, f):
    """Whether two edges at one grid corner continue one border: in line (the same way), or turning at a corner that
    no third edge meets."""
    return e[3] == f[3] or len(at) == 2


def border_pairs(edges):
    """Every pair of edges that continue one border (linked()), once."""
    at = collections.defaultdict(list)
    for e in edges:
        for c in corners(e):
            at[c].append(e)
    for es in at.values():
        for n, e in enumerate(es):
            for f in es[n + 1:]:
                if linked(es, e, f):
                    yield e, f


def runs(edges, signature, joins=()):
    """Runs of edges: edges of one border (border_pairs()) with the same signature; each group of `joins` (a hand
    line's edges) is one run whatever lies between."""
    parent = {e: e for e in edges}

    def find(e):
        while parent[e] != e:
            parent[e] = parent[parent[e]]
            e = parent[e]
        return e

    def join(e, f):
        a, b = find(e), find(f)
        if a != b:
            parent[max(a, b)] = min(a, b)
    for e, f in border_pairs(edges):
        if signature[e] == signature[f]:
            join(e, f)
    for group in joins:
        group = [e for e in group if e in parent]
        for e in group[1:]:
            join(group[0], e)
    out = collections.defaultdict(list)
    for e in edges:
        out[find(e)].append(e)
    return sorted(out.values(), key=min)


def coherence(edges, signature, picked):
    """Neighbouring edges of one border: how many, how many share the kind, and why the others differ (a change of
    context: terrain, water, area or words; or within one context, the drop ruling a kind out)."""
    out = collections.Counter()
    for e, f in border_pairs(edges):
        out['pairs'] += 1
        if picked[e] == picked[f]:
            out['same kind'] += 1
        elif signature[e] != signature[f]:
            out['differ: context changes'] += 1
        else:
            out['differ: within one context'] += 1
    return dict(out)


def run_kinds(run, cands_of, seed_of):
    """{edge: kind} of one run: one kind drawn from the run's pooled candidates (each edge's weights as shares), seeded
    by the run's first side; the edges that rule the kind out (a flat stretch of a cliff run) form runs of their own
    along the border and draw again from theirs."""
    pooled = collections.Counter()
    for e in run:
        total = sum(cands_of[e].values())
        for k, w in cands_of[e].items():
            pooled[k] += w / total
    kind = pick(dict(pooled), seed_of(run))
    out = {e: kind for e in run if kind in cands_of[e]}
    rest = [e for e in run if e not in out]
    if rest:
        for sub in runs(rest, {e: 0 for e in rest}):
            out.update(run_kinds(sub, cands_of, seed_of))
    return out


class Area:
    """The rooms' own flags (civil, wild, marsh, high) on the grid, counted round a cell."""

    def __init__(self, mm, marsh_share):
        self.cells = collections.defaultdict(lambda: [0, 0, 0, 0, 0])   # civil, wild, marsh, high, rooms
        for i, room in mm.items():
            t = room.get('terrain', '')
            text = '%s %s' % (room.get('name', ''), room.get('desc', ''))
            civil = t in ('CITY', 'INDOORS') or bool(SETTLED_WORDS.search(text))
            wild = bool(WILD_WORDS.search(text))
            marsh = t == 'SHALLOW' or marsh_share.get(str(i), 0) >= 0.3 or bool(MARSH_WORDS.search(text))
            high = t in ('HILLS', 'MOUNTAINS')
            c = self.cells[tuple(room['at'])]
            for n, flag in enumerate((civil, wild, marsh, high, True)):
                c[n] += int(flag)

    def round(self, x, y, z):
        total = [0, 0, 0, 0, 0]
        for dx in range(-AREA, AREA + 1):
            for dy in range(-AREA, AREA + 1):
                c = self.cells.get((x + dx, y + dy, z))
                if c:
                    total = [a + b for a, b in zip(total, c)]
        return {'civil': total[0], 'wild': total[1], 'marsh': total[2],
                'high': total[3] / total[4] if total[4] else 0.0}


def read_water(world_dir):
    """(room id -> water kind of its reach, room id -> marsh share, (x, y) -> on the sea) from the shipped world."""
    path = os.path.join(world_dir, 'water.json')
    kinds, marsh = {}, {}
    if os.path.exists(path):
        with open(path, encoding='utf-8') as f:
            water = json.load(f)
        reach = {r['id']: r for r in water['reaches']}
        for room, rid in water['rooms'].items():
            if rid in reach:
                kinds[room] = (reach[rid]['kind'], reach[rid].get('level'))
        marsh = {k: v.get('share', 0) for k, v in water.get('marsh', {}).items()}
    sea = None
    meta_path = os.path.join(world_dir, 'sea_mask.json')
    if os.path.exists(meta_path):
        from bake.shared.world_io import read_raster
        with open(meta_path, encoding='utf-8') as f:
            meta = json.load(f)
        with open(os.path.join(world_dir, 'world.json'), encoding='utf-8') as f:
            world = json.load(f)
        box, per = world['box'], int(world['height']['texels_per_room'])
        grid = read_raster(world_dir, meta)

        def sea(x, y):
            i0, j0 = (x - box['west']) * per, (box['north'] - y) * per
            if not (0 <= i0 and i0 + per <= grid.shape[1] and 0 <= j0 and j0 + per <= grid.shape[0]):
                return False
            return bool(grid[j0:j0 + per, i0:i0 + per].max() >= 128)
    return kinds, marsh, sea


def cell_terrain(mm, rooms):
    """The terrain of a cell's rooms (a miniature's rooms share a cell): the one whose class comes first."""
    ts = [mm[j].get('terrain', '') for j in rooms]
    return min(ts, key=lambda t: CLASS_ORDER.index(CLASS.get(t, 'open'))) if ts else ''


def edge_facts(mm, keys, words, drawn, at_index, area, land, water, edge, sides):
    """The facts of one edge: the two cells' terrains, the words and readings of its rooms' sides on it, the water's
    kind, the drop across it and the area round it."""
    kinds, _, sea = water
    x, y, z, d = edge
    dx, dy = rs.STEP[d]
    cell_a, cell_b = at_index.get((x, y, z), []), at_index.get((x + dx, y + dy, z), [])
    facing = {j: d for j in cell_a}
    facing.update({j: rs.OPPOSITE[d] for j in cell_b})
    # `terrain` is the cell of a room with a closed outdoor side on the edge, `across` the other cell.
    here, there = (cell_a, cell_b) if sides[0][0] in cell_a else (cell_b, cell_a)
    facts = {'terrain': cell_terrain(mm, here), 'across': cell_terrain(mm, there), 'words': [], 'readings': []}
    # Every room of both cells, its side facing the edge: the closed outdoor sides first, then the rest (the room
    # across, whose side here may be a way or indoors): one barrier per edge.
    closed = {j for j, _ in sides}
    for j in sorted(facing, key=lambda j: (j not in closed, keys.get(j) or '')):
        key, side = keys.get(j), rs.SIDE_NAME[facing[j]]
        if not key:
            continue
        w = words.get(key, {}).get(side)
        if w:
            facts['words'].append((key, w['kind']))
        fine = drawn.get(key, {}).get('side_kinds', {}).get(side, {}).get('kind', '')
        if fine:
            facts['readings'].append((key, fine))

    def level(rooms, cx, cy):
        for j in rooms:
            k = kinds.get(str(j))
            if k and k[1] is not None:
                return k[1]
        return land(cx, cy) if land else None
    wet = [j for j in cell_a + cell_b if CLASS.get(mm[j].get('terrain', '')) in WET]
    if wet:
        j = wet[0]
        jx, jy, _ = mm[j]['at']
        if mm[j].get('terrain') == 'RAPIDS':
            facts['water'] = 'rapids'
        elif sea and sea(jx, jy):
            facts['water'] = 'sea'
        else:
            k = kinds.get(str(j), (None,))[0]
            facts['water'] = {'course': 'river', None: 'shallow' if mm[j].get('terrain') == 'SHALLOW' else 'river'}.get(k, k)
    a, b = level(cell_a, x, y), level(cell_b, x + dx, y + dy)
    if a is not None and b is not None:
        facts['drop'] = round(abs(a - b), 2)
    facts.update(area.round(x, y, z))
    return facts


def closed_edges(mm, keys):
    """{edge: [(room id, direction letter)]}: every closed side of every OUTDOOR room, by the edge it lies on."""
    ways = rs.closed_ways(mm)
    edges = collections.defaultdict(list)
    for i in sorted(mm):
        room = mm[i]
        if not keys.get(i) or room.get('terrain', '') not in OUTDOOR:
            continue
        x, y, z = room['at']
        for d in bw.LETTERS:
            if (i, d) not in ways:
                edges[edge_of(x, y, z, d)].append((i, d))
    return edges


def side_of(mm, text):
    """'1234 north' -> (1234, 'n'); a ValueError for a room or side the map does not have."""
    room, side = text.split()
    i, d = int(room), rs.SIDES.get(side, side)
    if i not in mm or d not in rs.STEP:
        raise ValueError('no such room side: %r' % text)
    return i, d


def hand_edges(mm, edges, hand):
    """(edge -> (line name, kind), [the edges of each line], [hand sides that are no closed outdoor side])."""
    out, joins, missing = {}, [], []
    for name, line in sorted(hand.items()):
        group = []
        for text in line['sides']:
            i, d = side_of(mm, text)
            x, y, z = mm[i]['at']
            e = edge_of(x, y, z, d)
            if e not in edges or (i, d) not in edges[e]:
                missing.append('%s: %s' % (name, text))
                continue
            out[e] = (name, line['kind'])
            group.append(e)
        joins.append(group)
    return out, joins, missing


def line_between(edges, mm, start, end):
    """The sides of the border from one closed side to another (both 'room side'), along border_pairs(): the shortest
    chain of neighbouring edges, as 'room side' texts (each edge's first room)."""
    a, b = [edge_of(*mm[i]['at'], d) for i, d in (side_of(mm, start), side_of(mm, end))]
    nexts = collections.defaultdict(list)
    for e, f in border_pairs(edges):
        nexts[e].append(f)
        nexts[f].append(e)
    back, todo = {a: None}, collections.deque([a])
    while todo and b not in back:
        e = todo.popleft()
        for f in sorted(nexts[e]):
            if f not in back:
                back[f] = e
                todo.append(f)
    if b not in back:
        raise ValueError('no border runs from %s to %s' % (start, end))
    path, e = [], b
    while e is not None:
        path.append(e)
        e = back[e]
    return ['%d %s' % (edges[e][0][0], rs.SIDE_NAME[edges[e][0][1]]) for e in reversed(path)]


def load_hand(path=None):
    path = path or SIDES_HAND
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as f:
        return json.load(f).get('lines', {})


def bridge_rooms(world_dir=WORLD):
    """The rooms the bake stands as a bridge or a deck (heights.json `fixed`, kinds bridge and deck) in `world_dir`, as strings; empty without
    heights.json."""
    path = os.path.join(world_dir, 'heights.json')
    if not os.path.exists(path):
        return set()
    with open(path, encoding='utf-8') as f:
        fixed = json.load(f).get('fixed') or {}
    return {str(i) for i, e in fixed.items() if (e or {}).get('kind') in ('bridge', 'deck')}


def parapet_lines(mm, hand, bridges):
    """[(line name, 'room side')]: the hand's sides that lie along a bridge's deck, which its parapet holds (bake/side_pieces/side_small.py
    deck_sides(), held "bridge" by side_pieces.run(): no piece is ever laid there, whatever the line says). MAPEDIT.1305's cliff east of A
    Creaking Bridge 8537 drew nothing for this reason: such a side is closed by raising the land beside the deck, not by a line."""
    out = []
    for name, line in sorted(hand.items()):
        for text in line.get('sides') or ():
            try:
                i, d = side_of(mm, text)
            except ValueError:
                continue
            if str(i) not in bridges:
                continue
            dirs = {rs.SIDE_NAME[k] for k in mm[i]['exs'] if k in rs.STEP and exit_rule.is_exit(mm[i]['xf'].get(k, ()))}
            if rs.SIDE_NAME[d] in sm.parapet_sides(dirs):
                out.append((name, text))
    return out


def refuse_parapet(mm, name, sides, bridges):
    """A ValueError where a new hand line names a side a bridge's parapet holds (parapet_lines())."""
    held = parapet_lines(mm, {name: {'sides': list(sides)}}, bridges)
    if held:
        raise ValueError('hand line %s: %s along a bridge\'s deck: its parapet holds it, no piece is laid there (raise the land beside '
                         'the deck instead)' % (name, ', '.join(text for _n, text in held)))


def add_line(path, name, kind, sides, evidence, way=None, by_at_least=None):
    """Write one hand line into the layer at `path` (replacing a line of that name). Only a kind the bake lays (bake/side_plan/side_hand.py HAND_KINDS): a
    line of another kind (`mist`, a word's barrier) was dropped by the bake without a word (2026-12-03). A line of a face kind (side_hand.py
    face_lines(): the land's step closes it) states its `way` (up: the land beyond over the room, down: under it) and may state `by_at_least`
    (else side_hand.FACE_HEIGHT): FIX.798 call C, the story and the side facts hold it."""
    from bake.side_plan import side_hand
    if kind not in side_hand.HAND_KINDS:
        raise ValueError('not a kind the bake lays on a side: %s (%s)' % (kind, ', '.join(sorted(side_hand.HAND_KINDS))))
    face = side_hand.HAND_KINDS.get(kind) in side_hand.FACE_KINDS
    if face and way not in side_hand.FACE_WAYS:
        raise ValueError('a %s line states its way (--way %s): which side of it stands higher' % (kind, ' or '.join(side_hand.FACE_WAYS)))
    if not face and (way is not None or by_at_least is not None):
        raise ValueError('only a face line (%s) states a way or a height' % ', '.join(k for k, v in side_hand.HAND_KINDS.items() if v in side_hand.FACE_KINDS))
    data = {'_comment': HAND_COMMENT, 'lines': {}}
    if os.path.exists(path):
        with open(path, encoding='utf-8') as f:
            data = json.load(f)
    line = {'kind': kind, 'sides': list(sides), 'origin': 'hand', 'evidence': evidence}
    if face:
        line['way'] = way
        if by_at_least is not None:
            line['by_at_least'] = float(by_at_least)
    data.setdefault('lines', {})[name] = line
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')


def remove_line(path, name):
    """Take the hand line `name` out of the layer at `path` (the one writer of sides_hand.json, beside add_line())."""
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    data.get('lines', {}).pop(name, None)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')


def drop_sides(path, sides, evidence):
    """Take `sides` ("<map room id> <direction>") out of the hand lines at `path`, through add_line() and remove_line(): a line
    left with no side goes, one that keeps others is written again with what left it in its evidence (tools/hand_move.py --drop,
    FIX.791). The names of the lines changed."""
    with open(path, encoding='utf-8') as f:
        lines = json.load(f).get('lines', {})
    changed = []
    for name, line in list(lines.items()):
        gone = [side for side in line.get('sides', []) if side in sides]
        if not gone:
            continue
        changed.append(name)
        kept = [side for side in line['sides'] if side not in sides]
        if kept:
            add_line(path, name, line['kind'], kept,
                     '%s Dropped %s: %s' % (line.get('evidence', '').rstrip(), ', '.join(gone), evidence),
                     line.get('way'), line.get('by_at_least'))
        else:
            remove_line(path, name)
    return changed


def plan(mm, keys, words, drawn, land=None, water=({}, {}, None), hand=None):
    """The table's rooms and the report: every closed side of every OUTDOOR room, one kind per edge."""
    at_index = collections.defaultdict(list)
    for i, room in mm.items():
        at_index[tuple(room['at'])].append(i)
    area = Area(mm, water[1])
    edges = closed_edges(mm, keys)
    by_hand, joins, missing = hand_edges(mm, edges, hand or {})
    info, signature = {}, {}
    for e, sides in edges.items():
        facts = edge_facts(mm, keys, words, drawn, at_index, area, land, water, e, sides)
        if e in by_hand:
            facts['hand'] = by_hand[e]
        cands, chain, decider, applied = edge_candidates(facts)
        info[e] = (facts, cands, chain, decider, applied)
        signature[e] = context(facts, cands, applied)
    rooms = collections.defaultdict(dict)
    kinds, by_pair, deciders, lengths = (collections.Counter() for _ in range(4))
    changes, examples = collections.Counter(), collections.defaultdict(list)
    off_lead, evidence = 0, collections.Counter()
    cands_of = {e: v[1] for e, v in info.items()}

    def seed_of(run):
        return 'side_kind:%s:%s' % min((keys[i], rs.SIDE_NAME[d]) for e in run for i, d in edges[e])
    picked, run_of = {}, {}
    for run in runs(list(edges), signature, joins):
        picked.update(run_kinds(run, cands_of, seed_of))
    for run in runs(list(edges), {e: picked[e] for e in edges}, joins):
        lengths[len(run)] += 1
        for e in run:
            run_of[e] = len(run)
    for e in sorted(edges):
        kind = picked[e]
        if True:
            facts, cands, chain, decider, _ = info[e]
            off_lead += int(kind != max(sorted(cands), key=cands.get))
            pair = '/'.join(sorted(pair_classes(facts['terrain'], facts['across'])))
            by_pair[pair, kind] += 1
            deciders[decider] += 1
            for name in info[e][4]:
                evidence[name] += 1
            for i, d in edges[e]:
                side = rs.SIDE_NAME[d]
                rooms[keys[i]][side] = {'kind': kind, 'reason': chain, 'candidates': cands, 'run': run_of[e]}
                kinds[kind] += 1
                have = drawn_kind(drawn.get(keys[i], {}), side, mm[i].get('terrain', ''))
                if have != kind:
                    changes['%s -> %s' % (have, kind)] += 1
                    if len(examples['%s -> %s' % (have, kind)]) < 3:
                        examples['%s -> %s' % (have, kind)].append('%d %s %s' % (i, side, mm[i].get('name', '')))
    sides = sum(kinds.values())
    pairs = collections.defaultdict(dict)
    for (pair, kind), n in sorted(by_pair.items(), key=lambda kv: -kv[1]):
        pairs[pair][kind] = n
    in_runs = sum(n * c for n, c in lengths.items())
    report = {
        'closed outdoor sides': sides, 'rooms': len(rooms), 'edges': len(edges),
        'hand lines': len(hand or {}), 'hand sides that are no closed outdoor side': missing,
        'by kind': dict(kinds.most_common()),
        'by terrain pair (edges)': dict(sorted(pairs.items(), key=lambda kv: -sum(kv[1].values()))),
        'decided by (edges)': dict(deciders.most_common()),
        'evidence applied (edges)': dict(evidence.most_common()),
        'border pairs': coherence(edges, signature, picked),
        'runs': {'count': sum(lengths.values()), 'edges in runs of 1': lengths[1],
                 'edges in runs of 3+': sum(n * c for n, c in lengths.items() if n >= 3),
                 'mean': round(in_runs / max(1, sum(lengths.values())), 2), 'longest': max(lengths) if lengths else 0},
        'edges picked off the leading candidate': off_lead,
        'sides whose drawn kind would change': sum(changes.values()),
        'would change (drawn now -> table)': dict(changes.most_common(20)),
        'examples': {k: examples[k] for k, _ in changes.most_common(12)},
    }
    return dict(rooms), report


def drawn_kind(layer_room, side, terrain):
    """What a closed side is drawn as now, in package 16's kinds (DRAWN_FINE, the coarse kind, DRAWN_TERRAIN)."""
    fine = layer_room.get('side_kinds', {}).get(side, {}).get('kind', '')
    if fine in DRAWN_FINE:
        return DRAWN_FINE[fine]
    coarse = layer_room.get('boundaries', {}).get(side, '')
    if coarse == 'none':
        return 'none'
    if coarse == 'stone':
        return 'wall'
    if coarse == 'rock':
        return 'mountain' if terrain == 'MOUNTAINS' else 'rock'
    if coarse == 'hedge':
        return 'growth' if terrain == 'FOREST' else 'hedge'
    return DRAWN_TERRAIN.get(terrain, 'hedge')


# the files of a world folder the table measures (read_water(), world_io.cell_heights()): their sums are the table's `land`
LAND_FILES = ('world.json', 'height.bin', 'water.json', 'sea_mask.json', 'sea_mask.bin')


def land_key(world_dir=WORLD):
    """The land a build measures: a short sha256 over LAND_FILES of `world_dir` (a missing file counts as missing), None without
    height.bin (the world not pulled: no drop is measured)."""
    if not os.path.exists(os.path.join(world_dir, 'height.bin')):
        return None
    digest = hashlib.sha256(b'side_kinds land 1')
    for name in LAND_FILES:
        path = os.path.join(world_dir, name)
        digest.update(name.encode() + b'\0')
        if not os.path.exists(path):
            digest.update(b'missing')
        elif name == 'world.json':
            # the land world.json describes, not the run that wrote it: its timings and the folder's own path are not the land
            # (bake/shared/volatile.py normalise(), the one list of a bake's volatile keys), so two bakes of one land share the key
            from bake.shared.volatile import canonical, normalise
            with open(path, 'rb') as f:
                raw = f.read()
            try:
                data = normalise(json.loads(raw), sorted({os.path.abspath(world_dir), os.path.realpath(world_dir)}, key=len, reverse=True))
                raw = canonical(data).encode()
            except ValueError:
                pass                                 # not JSON: its bytes
            digest.update(hashlib.sha256(raw).digest())
        else:
            with open(path, 'rb') as f:
                digest.update(hashlib.sha256(f.read()).digest())
    return digest.hexdigest()[:12]


def table(rooms, report, land=None):
    return {
        '_comment': [
            'GENERATED by tools/side_kinds.py (FEAT.91 package 17): every closed side of an outdoor room -> one barrier '
            'kind, the chain of evidence that left its candidates (reason) and the candidates with their weights; '
            'one kind per edge and per run of a border, seeded by the run\'s first room key. Never edit by hand.',
            'A bake output (BAKE.12): the planes stage made it on the land its bake wrote (drop, water), and reads it for the face kinds '
            'and the rock barrier masses (`land`: the land it measured, tools/side_kinds.py land_key()).',
            'Sides per kind: %s.' % ', '.join('%s %d' % kv for kv in report['by kind'].items()),
        ],
        'land': land,
        'rooms': rooms,
    }


def dumps(data):
    """The table as JSON with one room per line (about 13,500 lines, diffs stay readable)."""
    head = json.dumps(data['_comment'], ensure_ascii=False, indent=1)
    rows = ',\n'.join('%s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False, sort_keys=True, separators=(',', ':')))
                      for k, v in sorted(data['rooms'].items()))
    return '{"_comment": %s,\n"land": %s,\n"rooms": {\n%s\n}}\n' % (head, json.dumps(data.get('land')), rows)


def load_world(world_dir=WORLD):
    """The shipped land (bake.shared.world_io.cell_heights()) and water (None and empty when the world is not pulled)."""
    from bake.shared.world_io import cell_heights
    return (cell_heights(world_dir) if os.path.exists(os.path.join(world_dir, 'height.bin')) else None), read_water(world_dir)


def build(map_path, words_path=bw.TABLE, layer_path=None, world_dir=WORLD, hand_path=None):
    """(mm, keys, rooms, report) on the land of `world_dir`. `drawn` (readings_sides' kinds, the `reading` evidence) is built on that
    same land, in memory, unless `layer_path` names a layer file (a test's)."""
    mm = rd.load_drawn(map_path)
    keys, _ = rr.by_key(mm)
    with open(words_path, encoding='utf-8') as f:
        words = json.load(f)['rooms']
    if layer_path is not None:
        drawn = {}
        if os.path.exists(layer_path):
            with open(layer_path, encoding='utf-8') as f:
                drawn = json.load(f).get('rooms', {})
    else:
        drawn_rooms, _report = rs.build(map_path)
        drawn = json.loads(json.dumps(drawn_rooms))     # as the layer file reads back (tuples are lists)
    land, water = load_world(world_dir)
    hand = load_hand(hand_path)
    rooms, report = plan(mm, keys, words, drawn, land, water, hand)
    report['hand on a parapet'] = ['%s: %s' % held for held in parapet_lines(mm, hand, bridge_rooms(world_dir))]
    return mm, keys, rooms, report


def stage(world_dir, map_path, say=print):
    """The bake's stage: the table of the land in `world_dir`, written as its side_kinds.json. Returns the count of rooms. A
    folder with no height.bin has no land to measure, and gets a table without the drop and the water evidence (a quick bake)."""
    mm, keys, rooms, report = build(map_path, world_dir=world_dir)
    path = os.path.join(world_dir, TABLE_NAME)
    tmp = path + '.%d.part' % os.getpid()
    with open(tmp, 'w', encoding='utf-8') as f:
        f.write(dumps(table(rooms, report, land_key(world_dir))))
    os.replace(tmp, path)
    say('side kinds: %d outdoor rooms, sides per kind %s' % (len(rooms), ', '.join('%s %d' % kv for kv in report['by kind'].items())))
    for held in report['hand on a parapet']:
        say('warning: hand line refused, %s lies along a bridge\'s deck: its parapet holds the side, no piece is laid' % held)
    return len(rooms)


def area_table(mm, keys, rooms, centre, radius=1):
    """The picks round a room, for a person to check by eye: room, side, kind, reason."""
    x0, y0, z0 = mm[centre]['at']
    lines = []
    for i in sorted(mm):
        x, y, z = mm[i]['at']
        if z == z0 and abs(x - x0) <= radius and abs(y - y0) <= radius and keys.get(i) in rooms:
            for side, entry in sorted(rooms[keys[i]].items()):
                lines.append('%d %s | %s | %s | %s' % (i, mm[i].get('name', ''), side, entry['kind'],
                                                        ', '.join(entry['reason'])))
    return lines


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--world', default=WORLD, help='the land to measure (a bake folder; default the shipped data/world)')
    ap.add_argument('--out', default=None, help='write the table here (default: the census only; the bake writes its own)')
    ap.add_argument('--area', type=int, action='append', default=[], help='print the picks round this room id')
    ap.add_argument('--hand', default=SIDES_HAND, help='the hand layer of lines')
    ap.add_argument('--add-line', metavar='NAME', help='write a hand line into --hand first (then build)')
    ap.add_argument('--kind', help='the hand line\'s kind')
    ap.add_argument('--sides', help='the hand line\'s sides: "1234 north, 1235 north"')
    ap.add_argument('--from', dest='start', help='the hand line along the border from this side ("1234 north") ...')
    ap.add_argument('--to', dest='end', help='... to this one')
    ap.add_argument('--evidence', help='the hand line\'s evidence: who said it, when, their words')
    ap.add_argument('--way', choices=('up', 'down'), help='a face line (cliff): the land beyond stands over the room (up) or under it (down)')
    ap.add_argument('--by-at-least', type=float, help='a face line: the step at the least (default bake/side_plan/side_hand.py FACE_HEIGHT)')
    a = ap.parse_args()
    if a.add_line:
        if not (a.kind and a.evidence and (a.sides or (a.start and a.end))):
            ap.error('--add-line needs --kind, --evidence and --sides or --from/--to')
        mm = rd.load_drawn(a.map)
        if a.sides:
            sides = [t.strip() for t in a.sides.split(',') if t.strip()]
        else:
            sides = line_between(closed_edges(mm, rr.by_key(mm)[0]), mm, a.start, a.end)
        try:
            refuse_parapet(mm, a.add_line, sides, bridge_rooms(a.world))
        except ValueError as refused:
            ap.error(str(refused))
        try:
            add_line(a.hand, a.add_line, a.kind, sides, a.evidence, a.way, a.by_at_least)
        except ValueError as refused:
            ap.error(str(refused))
        print('hand line %s: %s, %d sides' % (a.add_line, a.kind, len(sides)))
    mm, keys, rooms, report = build(a.map, world_dir=a.world, hand_path=a.hand)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    for centre in a.area:
        print('\n'.join(['', 'round %d:' % centre] + area_table(mm, keys, rooms, centre)))
    if a.out:
        os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
        with open(a.out, 'w', encoding='utf-8') as f:
            f.write(dumps(table(rooms, report, land_key(a.world))))
        print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
