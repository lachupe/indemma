#!/usr/bin/env python3
"""The numbers behind docs/current/map-knowledge.md, "Room readings": what the stored room readings (rr-6) hold and how far they reach.

A program over the store, the map and (optionally) the proofreading's joined rule comparison and zone pass; it reads,
counts and writes tables, never changes a reading. Re-run it after a new store to refresh the tables:

  python3 tools/readings_stats.py --map=$MUME_MAP \
      [--readings=data/world/readings] [--joined=<store>/readings-runs/proofreading/final/joined.jsonl] \
      [--zone=<store>/readings-runs/proofreading/final/zone-all.json] [--out-dir=<storage>/readings-analysis]

It writes into --out-dir:
  stats.json     every number below, machine-readable (the main page quotes from it)
  areas.md/.tsv  coverage and quality by area: rooms, quotes not found, the basis mix of the decisive verdicts, guesses
  fields.md/.tsv every field: rooms, basis mix, top values, values off the suggested list, how neighbours agree
  values.tsv     the full value vocabulary of every field (field, value, rooms)
  other.md       the readers' `other` notes and `schema_wish` entries grouped by theme, with examples
  places.md      place-level lists: rooms read underground on open land, villages, bridges, waterfalls, cliffs, trees
  places.tsv     every cluster of those lists
  props.tsv      prop kinds, and whether the client's prop list (the prompt's) has the kind

Definitions (also on the main page):
- a field is a verdict (`verdicts.<name>`), a feature row (`<group>.<name>`; `view` and `blocked` by group only),
  an exit field (`exits.<name>`), the rises, a prop kind.
- a room "has" a field when its reading has at least one row of it; for a verdict, when the value is not the
  default nothing (sky open, stance ground, storey 0, indoors false, up_a_tree false are still counted, in values).
- neighbours: the rooms joined by an exit either way, inside one area. "nb has it" is the share of a room's
  neighbours (with a reading) that have the field too when the room has it; "lift" divides that by the field's share
  of all rooms; "nb agree" is the share of neighbour pairs, both having the field, that share a value.
- decisive verdicts: sky, stance, up_a_tree, storey, elevation, indoors (docs/current/map-knowledge.md, "Proofreading"); `pos`
  is counted beside them.
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

DECISIVE = ('sky', 'stance', 'up_a_tree', 'storey', 'elevation', 'indoors')
BASES = rr.BASES
OPEN_TERRAIN = ('FIELD', 'FOREST', 'HILLS', 'MOUNTAINS', 'BRUSH', 'ROAD', 'WATER', 'SHALLOW', 'RAPIDS')

# The prompt's suggested words (data/world/readings/prompt.md, rr-6), for "off the list". A field not here has no list.
SUGGESTED = {
    'verdicts.sky': 'open canopy roofed under_rock mixed',
    'verdicts.stance': 'ground aloft_tree aloft_built ledge on_bridge under_bridge on_water in_water underwater '
                       'underground cellar upper_storey rooftop',
    'verdicts.landform': 'summit ridge crest hillside slope cliff_top cliff_foot cliff_face ledge plateau pass '
                         'valley_floor gully ravine hollow plain riverbank shore marsh island cave built',
    'verdicts.ground': 'grass turf dirt mud leaf_litter moss roots rock scree gravel pebbles sand snow ice cobbles '
                       'paving flagstones brick planks boards carpet rushes straw water marsh',
    'verdicts.light': 'daylight dappled dim dark firelit lamplit torchlit magical',
    'verdicts.elevation': ' '.join(rr.ELEVATIONS),
    'provenance.built_by': 'natural dwarven elven_noldor elven_sindar elven_silvan elven numenorean mannish_bree '
                           'mannish_dunlending mannish_rohirrim mannish_beorning mannish_woodmen mannish_hillmen '
                           'mannish hobbit orcish trollish entish unknown',
    'provenance.used_by': 'natural dwarven elven_noldor elven_sindar elven_silvan elven numenorean mannish_bree '
                          'mannish_dunlending mannish_rohirrim mannish_beorning mannish_woodmen mannish_hillmen '
                          'mannish hobbit orcish trollish entish unknown travellers beasts undead none',
    'provenance.state': 'thriving lived_in worn neglected abandoned ruined long_forgotten haunted defiled untouched',
    'provenance.age': 'recent old ancient primeval',
    'place.scale': 'cramped small medium large vast',
    'place.enclosure': 'open walled fenced hedged enclosed',
    'place.width': 'narrow medium wide',
    'vegetation.density': 'sparse open thick impenetrable',
    'sky_light.canopy': 'closed broken open',
    'senses.mood': 'peaceful eerie oppressive cheerful desolate watched threatened',
    'ambience.fog': 'mist fog haze smoke steam dust',
    'ambience.particles': 'falling_leaves snow rain ash pollen spray embers fireflies drips',
    'ambience.sound': 'water waterfall wind birds insects bells voices forge howling creaking',
    'ambience.wind': 'breeze strong gale',
    'light.look': 'dim dappled gloomy bright glowing',
    'ground.cover': 'snow ice frost mud puddles ash fallen_leaves',
    'water.current': 'still slow fast torrent',
    'water.feature': 'waterfall rapids whirlpool spring foam',
    'height.drop_below': 'small high very_high',
    'blocked': 'cliff wall thorns river chasm rubble hedge forest water',
    'forage': 'herb berries fruit nuts mushrooms roots crop',
    'exits.door.hidden': 'rock bush turf slab panel',
    'exits.kind': 'path track road street lane alley open_ground doorway door gate archway passage corridor stairs '
                  'steps ladder rope_ladder rope climb scramble slope ramp tunnel crawl hole trapdoor chimney window '
                  'bridge ford wade swim dive jump drop tree_climb branch root gap_in_hedge',
    'props.kind': 'altar anvil archway banner barrel bed bedroll beehive bench boat boulder bracken bread_oven bridge '
                  'bush cage cairn camp campfire candle_stand cart cauldron chair chest clothesline cobweb column '
                  'counter crate crops crystals drying_herbs fence_run fish_rack flag flowers ford fountain graves hay '
                  'hearth hedge herbs ladder lamp lectern lilies log lumber millstone mine_cart mushrooms notice '
                  'palisade pews portcullis pot pottery reeds rubble rug ruins sarcophagus scarecrow shelf signpost '
                  'smithy spring stalagmites stall standing_stone statue stone_blocks stumps table target tent throne '
                  'torch trough urn vine wagon wall_painting well windmill workbench',
    'hazard.danger': 'nuisance harm deadly',
    'life.mobs_seen': 'keeper guard resident worker animal mount monster passer_by player_like',
}
SUGGESTED = {k: set(v.split()) for k, v in SUGGESTED.items()}

# For a dict value, the key whose word is the field's value (the rest are counted as sub-keys).
MAIN_KEY = {'ambience.fog': 'kind', 'ambience.sound': 'source', 'light.look': 'quality', 'hazard.danger': 'severity',
            'ground.cover': 'kind', 'exits.door': 'look', 'exits.door.hidden': 'look', 'provenance.built_by': 'who',
            'provenance.used_by': 'who', 'life.mobs_seen': 'role'}
SUB_KEYS = {'ambience.fog': ('density', 'where'), 'ambience.sound': ('side', 'loudness'),
            'light.look': ('source', 'tint', 'from', 'cover'), 'hazard.danger': ('what', 'toward'),
            'ground.cover': ('amount',), 'exits.door': ('material',)}

# Fields named in the task, in the order of the main page.
SCENE = ['verdicts.elevation', 'rises', 'verdicts.pos', 'verdicts.sky', 'sky_light.canopy', 'light.look',
         'ground.cover', 'ambience.fog', 'ambience.particles', 'ambience.sound', 'ambience.wind', 'water.current',
         'water.feature', 'blocked', 'exits.door.hidden', 'height.drop_below', 'view', 'props.text', 'forage', 'props',
         'provenance.built_by', 'provenance.used_by', 'provenance.state', 'provenance.age']


def word(v):
    """A value as one comparable word: lower case, spaces as underscores, at most 40 characters."""
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return re.sub(r'\s+', '_', v.strip().lower())[:40]
    return json.dumps(v, ensure_ascii=False)[:40]


def words(field, v):
    """The words a value counts as in the vocabulary (a list of words, a dict by its main key)."""
    if isinstance(v, list):
        out = []
        for x in v:
            out.extend(words(field, x))
        return out
    if isinstance(v, dict):
        key = MAIN_KEY.get(field)
        for k in ([key] if key else []) + ['kind', 'source', 'what', 'who', 'quality', 'look', 'cover', 'by']:
            if k and k in v and not isinstance(v[k], (dict, list)):
                return [word(v[k])]
        if field == 'life.mobs_seen' and 'role' in v:
            return [word(v['role'])]
        return [word(v)]
    return [word(v)]


def rows_of(reading):
    """(field, value, basis, evidence) of every row a reading has, the scene's own field names used."""
    verdicts = reading.get('verdicts') or {}
    for name, f in verdicts.items():
        if rr.is_feature(f):
            if name == 'pos' and rr.is_pos(f):
                yield 'verdicts.pos', f[0][1], f[1], f[2:]
            else:
                yield 'verdicts.' + name, f[0], f[1], f[2:]
    for row in reading.get('features') or []:
        if not rr.is_row(row):
            continue
        group, name = row[0], row[1]
        if group in ('view', 'blocked', 'forage'):
            field = group
            value = row[2] if group != 'forage' else name
        else:
            field, value = '%s.%s' % (group, name), row[2]
        yield field, value, row[3], row[4:]
    for direction, ex in (reading.get('exits') or {}).items():
        if not isinstance(ex, dict):
            continue
        for name, f in ex.items():
            if rr.is_feature(f):
                yield 'exits.' + name, f[0], f[1], f[2:]
    for row in reading.get('rises') or []:
        if rr.is_rise(row):
            yield 'rises', row[1], row[2], row[3:]
    for p in reading.get('props') or []:
        if isinstance(p, dict):
            yield 'props', p.get('kind', '?'), 'stated', [p.get('e')] if p.get('e') else []
            if p.get('text'):
                yield 'props.text', p.get('kind', '?'), 'stated', [p.get('e')] if p.get('e') else []


def pct(a, b):
    return '%d%%' % round(100.0 * a / b) if b else '-'


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '|'.join('---' if n == 0 else '---:' for n in range(len(head))) + '|']
    for r in rows:
        out.append('| ' + ' | '.join(str(x).replace('|', '/').replace('\n', ' ') for x in r) + ' |')
    return '\n'.join(out)


def tsv(path, head, rows):
    with open(path, 'w', encoding='utf-8') as f:
        f.write('\t'.join(head) + '\n')
        for r in rows:
            f.write('\t'.join(str(x).replace('\t', ' ').replace('\n', ' ') for x in r) + '\n')


# --- the `other` and `schema_wish` themes (first match wins) ---------------------------------------------------------
OTHER_THEMES = [
    ('not part of the world (OOC, boards, player or joke rooms)',
     r'out.of.character|\booc\b|bulletin|board room|player|joke|not (part of )?(the )?(middle.earth|world|real)|'
     r'no real geography|immortal|god room|builder'),
    ('a side closed without an exit (belongs in `blocked`)',
     r'closed|closes|blocked|block|choked|impassable|impossible|no (way|exit|route|passage)|prevents|barred|'
     r'bars the|cannot|not accessible|unscalable|too (dense|steep|thick)|walls? (off|in)'),
    ('a way opened by digging, pulling or pushing', r'digging|dig |\bpick\b|pull|push'),
    ('text against terrain, flags or the map', r'terrain|\bflag|\bmap\b|map lists|but the|yet an?|contradict|'
     r'although|mismatch|says .* but'),
    ('a deathtrap or a deadly way', r'death|deadly|dies|fatal'),
    ('identical or repeated rooms', r'identical|same (description|text|room)|repeat|duplicate|copy of'),
    ('a hidden thing, search or quest hint', r'hidden|secret|search|quest|key\b|lever|riddle'),
    ('a connection, junction or way to another room', r'leads|junction|connect|exit|way (up|down)|transition|'
                                                     r'border|entrance to|gateway|path to'),
    ('heard or seen from here, not here', r'heard|hear|seen|visible|view|in sight|sound'),
    ('height or vertical arrangement', r'above|below|beneath|under|over the|level|storey|floor|height|climb|drop'),
]
WISH_THEMES = [
    ('layout and geometry (shapes, polylines, junctions, aloft relations, steps)',
     r'polyline|geometry|shape|junction|switchback|bend|relation|aloft|perch|storey|height|step|stub|dead.end|'
     r'compass|up/down|drop|corridor|layout|parent|axis|ramp|slope|terrace|level|constriction|position|room_size|'
     r'arrangement|direction'),
    ('views and backdrops (seen but not reachable)', r'view|backdrop|panorama|seen|visible|sight|horizon|vista'),
    ('doors, secrets and hidden things', r'door|secret|hidden|hides|attention|search'),
    ('scene and look (light, sound, materials, decay)', r'light|sound|smell|colou?r|material|decay|roof|wear|'
                                                         r'texture|weather|temperature|season|aura|glow|water'),
    ('flags for the text itself (typos, contradictions, mismatches)', r'typo|contradict|mismatch|slip|error|wrong'),
    ('people, services and game trivia', r'npc|quest|shop|price|capacity|guest|rank|occupan|organi[sz]ation|'
                                         r'stable|bread|hospitality|traffic|owner|resident|guard|mob|animal'),
]


KW = lambda *ws: [(w, r'\b%s' % w) for w in ws]     # noqa: E731
KEYWORDS = {
    'vegetation.trees': KW('oak', 'pine', 'fir', 'birch', 'beech', 'ash', 'elm', 'willow', 'holly', 'mallorn', 'alder',
                           'larch', 'spruce', 'yew', 'rowan', 'poplar', 'maple', 'chestnut', 'hawthorn', 'cedar',
                           'apple', 'thorn', 'evergreen', 'conifer', 'deciduous', 'dead'),
    'vegetation.undergrowth': KW('bramble', 'brier', 'briar', 'bracken', 'fern', 'thorn', 'bush', 'shrub', 'moss',
                                 'nettle', 'heather', 'gorse', 'ivy', 'vine', 'root', 'weed', 'thicket', 'brush',
                                 'reed', 'grass', 'fung', 'mushroom', 'sapling', 'flower'),
    'built.material': KW('stone', 'rock', 'granite', 'marble', 'brick', 'timber', 'wood', 'log', 'plank', 'thatch',
                         'slate', 'iron', 'mud', 'clay', 'wattle', 'earth', 'turf', 'crystal', 'limestone', 'bone',
                         'hide', 'canvas', 'mithril', 'gold', 'silver', 'glass'),
    'built.roof': KW('thatch', 'slate', 'tile', 'shingle', 'turf', 'stone', 'wood', 'timber', 'canvas', 'hide',
                     'none', 'fallen', 'collaps', 'holed', 'branch', 'leaves'),
    'exits.door.hidden': KW('rock', 'stone', 'boulder', 'slab', 'bush', 'shrub', 'turf', 'grass', 'moss', 'panel',
                            'wall', 'wood', 'plank', 'root', 'tree', 'earth', 'dirt', 'rubble', 'brush', 'hedge',
                            'thorn', 'ivy', 'vine', 'leaves', 'twig', 'branch', 'hatch', 'trapdoor', 'ice', 'water',
                            'curtain', 'tapestry', 'bookcase', 'shelf', 'floor', 'ceiling'),
    'view': KW('misty mountains', 'mountain', 'peak', 'hill', 'forest', 'wood', 'river', 'lake', 'sea', 'tower',
               'castle', 'city', 'town', 'village', 'smoke', 'road', 'plain', 'valley', 'cliff', 'ruin', 'falls|waterfall',
               'weathertop|amon s', 'anduin', 'mirkwood', 'lorien|lothl', 'moria', 'bree', 'old forest', 'shire',
               'ered luin|blue mountains', 'caradhras', 'dol guldur', 'orthanc|isengard', 'hithaeglir'),
    'built.structures': KW('wall', 'fence', 'gate', 'tower', 'house', 'hut', 'cottage', 'bridge', 'stair', 'well',
                           'ruin', 'cairn', 'standing stone|ring of stones|stones', 'palisade', 'hall', 'barn',
                           'shed', 'stable', 'mill', 'arch', 'pillar|column', 'statue', 'tent', 'camp', 'pen',
                           'mound|barrow', 'tomb|grave'),
}


def theme(text, themes):
    t = text.lower()
    for name, pattern in themes:
        if re.search(pattern, t):
            return name
    return 'other'


def components(nodes, near):
    """Connected parts of `nodes` through `near`."""
    nodes, seen, parts = set(nodes), set(), []
    for n in sorted(nodes):
        if n in seen:
            continue
        seen.add(n)
        part, frontier = [n], [n]
        while frontier:
            nxt = []
            for j in frontier:
                for t in near[j]:
                    if t in nodes and t not in seen:
                        seen.add(t)
                        part.append(t)
                        nxt.append(t)
            frontier = nxt
        parts.append(part)
    return parts


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=os.path.join(rr.ROOT, 'data', 'world', 'readings'))
    ap.add_argument('--joined', default=os.path.join(store_paths.readings_runs(), 'proofreading', 'final', 'joined.jsonl'),
                    help="the proofreading's rule comparison (one line a room with `rule` and `reading`); optional")
    ap.add_argument('--zone', default=os.path.join(store_paths.readings_runs(), 'proofreading', 'final', 'zone-all.json'), help='the zone pass; optional')
    ap.add_argument('--out-dir', default=os.path.join(store_paths.storage(), 'readings-analysis'))
    a = ap.parse_args()
    os.makedirs(a.out_dir, exist_ok=True)

    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    store = rr.stored_readings([a.readings])
    near_all = rr.neighbours(mm)
    area = {i: rr.slug(rr.area_of(mm, i)) for i in mm}
    read = {index[k]: r for k, r in store.items() if k in index}
    stats = {'rooms in the map': len(mm), 'blank rooms': sum(1 for r in mm.values() if rr.blank(r)),
             'readings stored': len(store), 'readings whose key is not in the map': len(store) - len(read)}
    stale = sum(1 for i, r in read.items() if r.get('text_hash') != rr.text_hash(mm, i))
    stats['readings with a stale text hash'] = stale
    stats['prompt versions'] = dict(collections.Counter((r.get('reader') or {}).get('prompt') for r in read.values()))
    stats['readers'] = dict(collections.Counter((r.get('reader') or {}).get('model') for r in read.values()))
    stats['dates'] = dict(collections.Counter((r.get('reader') or {}).get('date') for r in read.values()))
    unread = [i for i in mm if not rr.blank(mm[i]) and i not in read]
    stats['non-blank rooms unread'] = len(unread)
    # neighbours inside an area, both read
    near = {i: {t for t in near_all[i] if t in read and area[t] == area[i]} for i in read}

    # --- per room: fields, words ----------------------------------------------------------------------------------
    has = collections.defaultdict(set)              # field -> rooms
    vals = collections.defaultdict(lambda: collections.defaultdict(set))     # field -> room -> words
    vocab = collections.defaultdict(collections.Counter)                       # field -> word -> rooms
    subvocab = collections.defaultdict(collections.Counter)                    # field.sub -> word -> rows
    basis = collections.defaultdict(collections.Counter)                       # field -> basis -> rows
    rows_n = collections.Counter()
    stray = collections.Counter()
    area_q = collections.defaultdict(collections.Counter)
    missing = collections.defaultdict(list)         # area -> [(quote, room name, key)] of the quotes not found
    for i, r in read.items():
        own, nb = rr.own_text(mm, i), None
        seen_words = collections.defaultdict(set)
        for field, value, b, ev in rows_of(r):
            rows_n[field] += 1
            basis[field][b] += 1
            has[field].add(i)
            ws = words(field, value)
            if field == 'exits.door' and isinstance(value, dict):
                pass
            for w in ws:
                seen_words[field].add(w)
            if isinstance(value, dict):
                for sub in SUB_KEYS.get(field, ()):
                    if sub in value and not isinstance(value[sub], (dict, list)):
                        subvocab['%s.%s' % (field, sub)][word(value[sub])] += 1
            if field == 'verdicts.pos' or field.startswith('props'):
                pass
        # a secret door's look: exits whose door flags hold HIDDEN
        for direction, ex in (r.get('exits') or {}).items():
            d = rr.DIRS.get(direction)
            if isinstance(ex, dict) and d and 'HIDDEN' in mm[i]['dflags'].get(d, []) and rr.is_feature(ex.get('door')):
                has['exits.door.hidden'].add(i)
                rows_n['exits.door.hidden'] += 1
                basis['exits.door.hidden'][ex['door'][1]] += 1
                for w in words('exits.door.hidden', ex['door'][0]):
                    seen_words['exits.door.hidden'].add(w)
            if isinstance(ex, dict):
                for old in ('vertical', 'mentioned', 'rise', 'hidden'):
                    if old in ex:
                        stray['exit field of an older prompt: ' + old] += 1
        for t in r:
            if t not in ('key', 'text_hash', 'reader', 'name', 'summary', 'verdicts', 'features', 'exits', 'rises',
                         'props', 'other', 'schema_wish'):
                stray['a top-level key outside the schema: ' + t] += 1
        for row in r.get('features') or []:
            if not rr.is_row(row):
                stray['a feature row that is not a row'] += 1
        for field, ws in seen_words.items():
            vals[field][i] = ws
            for w in ws:
                vocab[field][w] += 1
        # quotes, as `check` counts them
        quotes = [q for _, _, _, ev in rr.features_of(r) for q in ev if rr.is_quote(q)]  # noqa: E501
        quotes += [q for _, q in rr.loose_quotes(r) if rr.is_quote(q)]
        for q in quotes:
            area_q[area[i]]['quotes'] += 1
            if rr.fold(q) in own:
                continue
            nb = nb if nb is not None else rr.neighbour_text(mm, i)
            if rr.fold(q) in nb:
                area_q[area[i]]['from a neighbour'] += 1
            else:
                area_q[area[i]]['not found'] += 1
                missing[area[i]].append((q, mm[i]['name'], keys[i]))
    stats['stray parts'] = dict(stray)

    # --- 1. coverage and quality by area --------------------------------------------------------------------------
    zone = {}
    if a.zone and os.path.isfile(a.zone):
        with open(a.zone, encoding='utf-8') as f:
            for name, v in json.load(f)['areas'].items():
                zone[name] = v['census'].get('rooms flagged', 0)
    by_area = collections.defaultdict(list)
    for i in mm:
        if not rr.blank(mm[i]):
            by_area[area[i]].append(i)
    area_rows = []
    tot = collections.Counter()
    for name in sorted(by_area, key=lambda n: -len(by_area[n])):
        ids = by_area[name]
        got = [i for i in ids if i in read]
        dec = collections.Counter()
        guessed_rooms = 0
        pos_b = collections.Counter()
        elev_b = collections.Counter()
        for i in got:
            v = read[i].get('verdicts') or {}
            g = False
            for d in DECISIVE:
                if rr.is_feature(v.get(d)):
                    dec[v[d][1]] += 1
                    g = g or v[d][1] == 'guess'
            guessed_rooms += g
            if rr.is_feature(v.get('pos')):
                pos_b[v['pos'][1]] += 1
            if rr.is_feature(v.get('elevation')):
                elev_b[v['elevation'][1]] += 1
        q = area_q[name]
        dn = sum(dec.values())
        text = dec['stated'] + dec['implied']
        outdoor = sum(1 for i in ids if rr.outdoor(mm[i]))
        row = dict(area=name, rooms=len(ids), read=len(got), outdoor=outdoor, quotes=q['quotes'],
                   not_found=q['not found'], neighbour=q['from a neighbour'],
                   dec_text=text, dec_context=dec['context'], dec_lore=dec['lore'], dec_guess=dec['guess'], dec=dn,
                   guessed_rooms=guessed_rooms, elev_text=elev_b['stated'] + elev_b['implied'],
                   elev_guess=elev_b['guess'], pos_guess=pos_b['guess'], pos_text=pos_b['stated'] + pos_b['implied'],
                   zone_flagged=zone.get(name, ''))
        area_rows.append(row)
        for k, val in row.items():
            if isinstance(val, int):
                tot[k] += val
    stats['areas'] = area_rows
    stats['area totals'] = dict(tot)
    head = ['area', 'rooms', 'read', 'outdoor', 'quotes', 'not found ‰', 'from a nb ‰', 'decisive: text', 'context',
            'guess', 'rooms with a guessed decisive', 'elevation from text', 'elevation guess', 'pos guess',
            'zone flags']

    def area_line(r):
        return [r['area'], r['rooms'], r['read'], r['outdoor'], r['quotes'],
                '%.1f' % (1000.0 * r['not_found'] / max(r['quotes'], 1)),
                '%.1f' % (1000.0 * r['neighbour'] / max(r['quotes'], 1)),
                pct(r['dec_text'], r['dec']), pct(r['dec_context'], r['dec']), pct(r['dec_guess'], r['dec']),
                r['guessed_rooms'], pct(r['elev_text'], r['read']), r['elev_guess'], pct(r['pos_guess'], r['read']),
                r['zone_flagged']]
    lines = [area_line(r) for r in area_rows]
    tsv(os.path.join(a.out_dir, 'areas.tsv'), head, lines)
    tot_line = area_line(dict(tot, area='**all**', zone_flagged=sum(zone.values())))

    # basis of the decisive verdicts by terrain class
    by_terrain = collections.defaultdict(collections.Counter)
    for i, r in read.items():
        v = r.get('verdicts') or {}
        for d in DECISIVE + ('pos',):
            if rr.is_feature(v.get(d)):
                by_terrain[(mm[i]['terrain'] or '?', d)][v[d][1]] += 1
    terrains = sorted({t for t, _ in by_terrain}, key=lambda t: -sum(by_terrain[(t, 'sky')].values()))
    terr_rows = []
    for t in terrains:
        n = sum(by_terrain[(t, 'sky')].values())
        line = [t, n]
        for d in ('elevation', 'pos', 'sky', 'stance', 'indoors'):
            c = by_terrain[(t, d)]
            line.append('%s / %s' % (pct(c['stated'] + c['implied'], n), pct(c['guess'], n)))
        terr_rows.append(line)
    stats['decisive by terrain'] = {'%s %s' % k: dict(v) for k, v in by_terrain.items()}

    with open(os.path.join(a.out_dir, 'areas.md'), 'w', encoding='utf-8') as f:
        f.write('# Readings: coverage and quality by area\n\nWritten by `tools/readings_stats.py`; the main page is '
                'docs/readings-analysis.md. Rooms are the non-blank rooms of the area (rooms without an area go to '
                'the nearest one, as `tools/room_reading.py` does). Quotes are every stated or implied evidence '
                'string and every prop and note quote; "not found" is in neither the room\'s own words nor its '
                'neighbours\', "from a nb" only in a neighbour\'s. Decisive verdicts: %s; the shares are of all '
                'decisive verdicts of the area. "Zone flags" are the rooms `tools/room_reading.py zone` flagged.\n\n'
                % ', '.join(DECISIVE))
        f.write(table(head, lines + [tot_line]) + '\n\n')
        f.write('## The quotes not found, in the areas where they are most frequent\n\nMETA: quotes that are '
                'the reader\'s own words about the input ("no sun flag", "terrain WATER", "door keyword ...") '
                'rather than the room\'s.\n\n')
        worst = sorted(area_rows, key=lambda r: -r['not_found'] / max(r['quotes'], 1))[:8]
        meta = re.compile(r'\b(sun flag|terrain [A-Z]|door keyword|flag|exit:|load:)', re.I)
        wrows = []
        for r in worst:
            got = missing[r['area']]
            m = sum(1 for q, _, _ in got if meta.search(q))
            top = collections.Counter(q for q, _, _ in got).most_common(3)
            wrows.append([r['area'], len(got), m, '; '.join('"%s" %d' % (q[:40], c) for q, c in top)])
        stats['quotes not found, meta'] = sum(1 for v in missing.values() for q, _, _ in v if meta.search(q))
        f.write(table(['area', 'not found', 'META', 'commonest'], wrows) + '\n\n')
        f.write('## The basis by terrain class (from the text / guess, of the rooms of that terrain)\n\n')
        f.write(table(['terrain', 'rooms', 'elevation', 'pos', 'sky', 'stance', 'indoors'], terr_rows) + '\n')

    # --- 2. every field -------------------------------------------------------------------------------------------
    n_read = len(read)
    field_rows, value_rows, fstats = [], [], {}
    for field in sorted(has, key=lambda f: -len(has[f])):
        rooms = has[field]
        if len(rooms) < 20 and field not in SCENE:
            continue
        share = len(rooms) / n_read
        # neighbours having it, and sharing a value
        nb_total = nb_has = pairs = agree = 0
        for i in rooms:
            for t in near.get(i, ()):
                nb_total += 1
                if t in rooms:
                    nb_has += 1
                    if i < t:
                        pairs += 1
                        if vals[field].get(i, set()) & vals[field].get(t, set()):
                            agree += 1
        nb_share = nb_has / nb_total if nb_total else 0
        lift = nb_share / share if share else 0
        sugg = SUGGESTED.get(field)
        voc = vocab[field]
        off = collections.Counter({w: c for w, c in voc.items() if sugg is not None and w not in sugg})
        off_rows = sum(off.values())
        all_rows = sum(voc.values())
        b = basis[field]
        bn = sum(b.values())
        fs = dict(rooms=len(rooms), rows=rows_n[field], share=round(share, 4), nb_has=round(nb_share, 3),
                  lift=round(lift, 2), pairs=pairs, nb_agree=round(agree / pairs, 3) if pairs else None,
                  distinct=len(voc), off_list=round(off_rows / all_rows, 3) if sugg is not None and all_rows else None,
                  basis={k: b[k] for k in BASES if b[k]}, top=voc.most_common(12),
                  off_top=off.most_common(8) if sugg is not None else None)
        fstats[field] = fs
        field_rows.append([field, len(rooms), pct(len(rooms), n_read), '%s/%s/%s' % (
            pct(b['stated'] + b['implied'], bn), pct(b['context'] + b['lore'], bn), pct(b['guess'], bn)),
            len(voc), ', '.join('%s %d' % (w, c) for w, c in voc.most_common(6)),
            '-' if sugg is None else '%s: %s' % (pct(off_rows, all_rows),
                                                 ', '.join('%s %d' % (w, c) for w, c in off.most_common(4))),
            pct(nb_has, nb_total), '%.1f' % lift, '-' if not pairs else pct(agree, pairs)])
        for w, c in voc.most_common(150):
            value_rows.append([field, w, c, '' if sugg is None else ('listed' if w in sugg else 'off-list')])
    for sub, c in subvocab.items():
        fstats.setdefault('sub-keys', {})[sub] = c.most_common(12)
    stats['fields'] = fstats
    scene_fields = ('ambience.fog', 'ambience.particles', 'ambience.sound', 'ambience.wind', 'light.look', 'ground.cover',
                    'water.current', 'water.feature', 'blocked', 'height.drop_below', 'view', 'forage',
                    'exits.door.hidden', 'props.text')
    anyscene = set().union(*(has[f] for f in scene_fields))
    stats['rooms with any scene row'] = len(anyscene)
    stats['rooms with a scene row other than view'] = len(set().union(*(has[f] for f in scene_fields if f != 'view')))
    stats['scene rows by area (rooms with any, share)'] = {
        name: round(len([i for i in ids if i in anyscene]) / max(len(ids), 1), 3) for name, ids in by_area.items()}
    fhead = ['field', 'rooms', 'of read', 'basis text/context/guess', 'distinct values', 'top values',
             'off the suggested list', 'nb has it', 'lift', 'nb agree']
    tsv(os.path.join(a.out_dir, 'fields.tsv'), fhead, field_rows)
    tsv(os.path.join(a.out_dir, 'values.tsv'), ['field', 'value', 'rooms', 'suggested'], value_rows)
    scene_rows = [r for f in SCENE for r in field_rows if r[0] == f]
    with open(os.path.join(a.out_dir, 'fields.md'), 'w', encoding='utf-8') as f:
        f.write('# Readings: every field\n\nWritten by `tools/readings_stats.py`. "rooms": rooms with at least one '
                'row of the field, of %d read. Basis: the share of rows from the text (stated, implied), from '
                'context or lore, guessed. "Off the suggested list": the share of rows whose value is not among '
                'the prompt\'s suggested words, and the commonest such values. "nb has it": of the neighbours (same '
                'area, read) of a room with the field, the share that have it too; "lift": that against the '
                'field\'s share of all rooms (1 = no clustering); "nb agree": of neighbour pairs that both have it, '
                'the share with a value in common. The full vocabulary is values.tsv.\n\n' % n_read)
        f.write('## The fields the task names (3D scene, height, provenance)\n\n')
        f.write(table(fhead, scene_rows) + '\n\n')
        f.write('## Sub-keys of the dict values\n\n')
        f.write(table(['sub-key', 'values'], [[s, ', '.join('%s %d' % (w, c) for w, c in v.most_common(10))]
                                              for s, v in sorted(subvocab.items())]) + '\n\n')
        f.write('## All fields with 20 rooms or more\n\n')
        f.write(table(fhead, field_rows) + '\n')

    # rises and pos: how they hang together (the check's height census, recomputed here per area is the zone pass)
    pos_by_class = collections.Counter()
    for i, r in read.items():
        v = (r.get('verdicts') or {}).get('pos')
        if rr.is_pos(v):
            pos_by_class[v[0][1]] += 1
    stats['pos classes'] = dict(pos_by_class)
    hc, _ = rr.height_census(mm, keys, index, store)
    stats['height across exits'] = dict(hc)

    # props
    prop_kinds = collections.Counter()
    prop_rooms = collections.defaultdict(set)
    for i, r in read.items():
        for p in r.get('props') or []:
            if isinstance(p, dict):
                prop_kinds[word(p.get('kind', '?'))] += 1
                prop_rooms[word(p.get('kind', '?'))].add(i)
    listed = SUGGESTED['props.kind']
    tsv(os.path.join(a.out_dir, 'props.tsv'), ['kind', 'props', 'rooms', 'in the client list'],
        [[k, c, len(prop_rooms[k]), 'yes' if k in listed else 'no'] for k, c in prop_kinds.most_common()])
    stats['props'] = dict(total=sum(prop_kinds.values()), rooms=len(has['props']), kinds=len(prop_kinds),
                          listed_share=round(sum(c for k, c in prop_kinds.items() if k in listed)
                                             / max(sum(prop_kinds.values()), 1), 3),
                          unlisted_top=[(k, c, len(prop_rooms[k])) for k, c in prop_kinds.most_common()
                                        if k not in listed][:40],
                          listed_unused=sorted(listed - set(prop_kinds)))

    # free-text fields read through a keyword list: how much of their prose a fixed vocabulary would catch
    kw_rows, kw_stats = [], {}
    raw = collections.defaultdict(dict)       # field -> room -> joined text of its values
    for i, r in read.items():
        for field, value, _, _ in rows_of(r):
            if field in KEYWORDS:
                raw[field][i] = raw[field].get(i, '') + ' ' + json.dumps(value, ensure_ascii=False).lower()
        for direction, ex in (r.get('exits') or {}).items():
            d = rr.DIRS.get(direction)
            if isinstance(ex, dict) and d and 'HIDDEN' in mm[i]['dflags'].get(d, []) and rr.is_feature(ex.get('door')):
                raw['exits.door.hidden'][i] = raw['exits.door.hidden'].get(i, '') + ' ' + json.dumps(
                    ex['door'][0], ensure_ascii=False).lower()
    for field, kws in KEYWORDS.items():
        hits, caught = collections.Counter(), 0
        for i, text in raw[field].items():
            found = [k for k, rx in kws if re.search(rx, text)]
            caught += bool(found)
            for k in found:
                hits[k] += 1
        n = len(raw[field])
        kw_stats[field] = dict(rooms=n, caught=caught, top=hits.most_common(25))
        kw_rows.append([field, n, pct(caught, n), ', '.join('%s %d' % kv for kv in hits.most_common(14))])
    stats['keywords'] = kw_stats

    # the field against the rooms it is for
    def population(test):
        return {i for i, r in read.items() if test(i, r)}
    water_terr = vocab.terrain('water_and_under')
    pops = [
        ('water.current', 'rooms of water terrain (WATER, SHALLOW, RAPIDS, UNDERWATER)',
         population(lambda i, r: mm[i]['terrain'] in water_terr)),
        ('water.current', 'rooms with a water.kind row whose water is here',
         population(lambda i, r: any(fld == 'water.where' and word(v) == 'here' for fld, v, _, _ in rows_of(r)))),
        ('exits.door.hidden', 'rooms with a HIDDEN door exit',
         population(lambda i, r: any('HIDDEN' in mm[i]['dflags'].get(d, []) for d in rr.exit_dirs(mm[i])))),
        ('height.drop_below', 'rooms read aloft (stance aloft_tree, aloft_built, on_bridge, rooftop)',
         population(lambda i, r: (r.get('verdicts') or {}).get('stance', [None])[0] in
                    ('aloft_tree', 'aloft_built', 'on_bridge', 'rooftop'))),
        ('forage', "rooms with MMapper's HERB load flag", population(lambda i, r: 'HERB' in mm[i]['load'])),
        ('light.look', 'rooms with the flag LIT', population(lambda i, r: mm[i]['flags'].get('light') == 'LIT')),
        ('light.look', 'rooms read lamplit, torchlit, firelit or magical',
         population(lambda i, r: (r.get('verdicts') or {}).get('light', [None])[0] in
                    ('lamplit', 'torchlit', 'firelit', 'magical'))),
        ('ground.cover', 'rooms of MOUNTAINS terrain', population(lambda i, r: mm[i]['terrain'] == 'MOUNTAINS')),
        ('sky_light.canopy', 'rooms of FOREST terrain', population(lambda i, r: mm[i]['terrain'] == 'FOREST')),
        ('vegetation.trees', 'rooms of FOREST terrain', population(lambda i, r: mm[i]['terrain'] == 'FOREST')),
        ('props.text', 'rooms with a notice or signpost prop',
         population(lambda i, r: any(isinstance(p, dict) and p.get('kind') in ('notice', 'signpost', 'sign')
                                     for p in r.get('props') or []))),
        ('blocked', 'outdoor rooms with fewer than four compass exits',
         population(lambda i, r: rr.outdoor(mm[i]) and sum(d in 'nesw' for d in rr.exit_dirs(mm[i])) < 4)),
    ]
    pop_rows = []
    for field, what, ids in pops:
        got = len(ids & has[field])
        pop_rows.append([field, what, len(ids), got, pct(got, len(ids)), len(has[field] - ids)])
    stats['populations'] = [dict(field=f, of=w, rooms=r, have=g, outside=o) for f, w, r, g, _, o in pop_rows]
    with open(os.path.join(a.out_dir, 'fields.md'), 'a', encoding='utf-8') as f:
        f.write('\n## Free-text fields through a keyword list\n\nHow many rooms with the field have a value that one '
                'of a fixed list of words catches (the lists are `KEYWORDS` in the script): what a vocabulary '
                'cleanup could map without a model.\n\n')
        f.write(table(['field', 'rooms', 'caught', 'keywords (rooms)'], kw_rows) + '\n\n')
        f.write('## Fields against the rooms they are for\n\n')
        f.write(table(['field', 'the rooms it is for', 'rooms', 'with the field', 'share', 'with it elsewhere'],
                      pop_rows) + '\n')

    # --- 3. other and schema_wish ---------------------------------------------------------------------------------
    others, wishes = collections.defaultdict(list), collections.defaultdict(list)
    for i, r in read.items():
        for o in r.get('other') or []:
            note = o.get('note', '') if isinstance(o, dict) else str(o)
            others[theme(note, OTHER_THEMES)].append((keys[i], mm[i]['name'], area[i], note))
        for w in r.get('schema_wish') or []:
            text = w if isinstance(w, str) else json.dumps(w, ensure_ascii=False)
            wishes[theme(text, WISH_THEMES)].append((keys[i], mm[i]['name'], area[i], text))
    stats['other'] = {k: len(v) for k, v in others.items()}
    stats['schema_wish'] = {k: len(v) for k, v in wishes.items()}
    stats['other rooms'] = sum(1 for r in read.values() if r.get('other'))
    stats['schema_wish rooms'] = sum(1 for r in read.values() if r.get('schema_wish'))
    stats['schema_wish by area'] = dict(collections.Counter(area[i] for i, r in read.items()
                                                            for _ in r.get('schema_wish') or []).most_common())
    stats['other by area'] = dict(collections.Counter(area[i] for i, r in read.items()
                                                      for _ in r.get('other') or []).most_common())
    with open(os.path.join(a.out_dir, 'other.md'), 'w', encoding='utf-8') as f:
        f.write('# Readings: the readers\' `other` notes and `schema_wish` entries\n\nWritten by '
                '`tools/readings_stats.py`; themes by keyword, first match wins, so a note sits in one theme only. '
                'rr-6 does not ask for `schema_wish`: the readers wrote it anyway. By area, `schema_wish`: %s; '
                '`other`: %s.\n\n' % (', '.join('%s %d' % kv for kv in list(stats['schema_wish by area'].items())[:8]),
                                      ', '.join('%s %d' % kv for kv in list(stats['other by area'].items())[:8])))
        for title, groups, show in (('`other`', others, 12), ('`schema_wish`', wishes, 1000)):
            f.write('## %s: %d entries in %d themes\n\n' % (title, sum(map(len, groups.values())), len(groups)))
            f.write(table(['theme', 'entries'], [[k, len(v)] for k, v in sorted(groups.items(),
                                                                                key=lambda x: -len(x[1]))]) + '\n\n')
            for k, v in sorted(groups.items(), key=lambda x: -len(x[1])):
                f.write('### %s (%d)\n\n' % (k, len(v)))
                for key, name, ar, text in sorted(v, key=lambda x: (x[2], x[1]))[:show]:
                    f.write('- %s (%s, %s `%s`)\n' % (text[:200].replace('\n', ' '), name, ar, key))
                if len(v) > show:
                    f.write('- ... and %d more\n' % (len(v) - show))
                f.write('\n')

    # --- 4. place-level lists ---------------------------------------------------------------------------------------
    joined = {}
    if a.joined and os.path.isfile(a.joined):
        with open(a.joined, encoding='utf-8') as f:
            for line in f:
                j = json.loads(line)
                if j.get('key') in index:
                    joined[index[j['key']]] = j

    def feat(r, field):
        return [(v, b) for fld, v, b, _ in rows_of(r) if fld == field]

    def verdict(r, name):
        f = (r.get('verdicts') or {}).get(name)
        return f[0] if rr.is_feature(f) else None

    picks = collections.OrderedDict()
    picks['underground on open land'] = (
        'read under rock or underground (sky under_rock, or stance underground or cellar) while the map has an open '
        'terrain class (%s) and no sun flag NO_SUNDEATH; with the rule\'s sky where the proofreading joined it'
        % ', '.join(OPEN_TERRAIN),
        lambda i, r: mm[i]['terrain'] in OPEN_TERRAIN and mm[i]['flags'].get('sundeath') != 'NO_SUNDEATH'
        and (verdict(r, 'sky') == 'under_rock' or verdict(r, 'stance') in ('underground', 'cellar')))
    picks['indoors on open land'] = (
        'read indoors (a building, a tent, a cave) while the map\'s terrain is open land',
        lambda i, r: mm[i]['terrain'] in OPEN_TERRAIN and verdict(r, 'indoors') is True)
    picks['villages and towns'] = (
        'place kind village, hamlet, town, city, settlement or camp (a lived-in camp: used_by not none)',
        lambda i, r: any(word(v) in ('village', 'hamlet', 'town', 'city', 'settlement', 'village_square', 'square',
                                     'street', 'farmstead', 'farm') for v, _ in feat(r, 'place.kind')))
    picks['bridges'] = (
        'stance on_bridge or under_bridge, place kind bridge, or an exit of kind bridge',
        lambda i, r: verdict(r, 'stance') in ('on_bridge', 'under_bridge')
        or any(word(v) == 'bridge' for v, _ in feat(r, 'place.kind') + feat(r, 'exits.kind')))
    picks['waterfalls'] = (
        'water feature waterfall, a waterfall sound, or water kind waterfall',
        lambda i, r: any('waterfall' in words('x', v) for v, _ in feat(r, 'water.feature') + feat(r, 'water.kind'))
        or any(isinstance(v, dict) and word(v.get('source', '')) == 'waterfall' for v, _ in feat(r, 'ambience.sound')))
    picks['cliffs'] = (
        'a relief cliff row, a side blocked by a cliff, or landform cliff_top, cliff_foot, cliff_face or ledge whose '
        'quote names a cliff, precipice, drop, ledge, crag or escarpment (575 rooms have such a landform without a '
        'cliff row; in 384 of them the quote names none, e.g. "slope of the northern hill" read as cliff_foot)',
        lambda i, r: bool(feat(r, 'relief.cliff')) or any('cliff' in word(v) for v, _ in feat(r, 'blocked'))
        or (verdict(r, 'landform') in ('cliff_top', 'cliff_foot', 'cliff_face', 'ledge')
            and re.search(r'cliff|precip|drop|ledge|sheer|escarp|crag',
                          ' '.join(x for x in r['verdicts']['landform'][2:] if isinstance(x, str)).lower())))
    picks['cliffs on flat terrain'] = (
        'the cliffs above in rooms whose terrain is FIELD, ROAD, BRUSH or FOREST (where today\'s land is gentlest)',
        lambda i, r: mm[i]['terrain'] in ('FIELD', 'ROAD', 'BRUSH', 'FOREST') and picks['cliffs'][1](i, r))
    picks['up a tree'] = ('up_a_tree true or stance aloft_tree', lambda i, r: verdict(r, 'up_a_tree') is True
                          or verdict(r, 'stance') == 'aloft_tree')
    picks['ruins'] = ('provenance state ruined or long_forgotten, of something built (built_by not natural)',
                      lambda i, r: any(word(v) in ('ruined', 'long_forgotten') for v, _ in feat(r, 'provenance.state'))
                      and not all(word(v) == 'natural' for v, _ in feat(r, 'provenance.built_by')))
    picks['mist and fog'] = ('an ambience fog row (mist, fog, haze, smoke, steam, dust)',
                             lambda i, r: bool(feat(r, 'ambience.fog')))
    picks['snow and ice'] = ('ground cover snow, ice or frost, or snow falling',
                             lambda i, r: any(w in ('snow', 'ice', 'frost') for v, _ in feat(r, 'ground.cover')
                                              for w in words('ground.cover', v))
                             or any(word(v) == 'snow' for v, _ in feat(r, 'ambience.particles')))
    place_rows, place_stats = [], {}
    with open(os.path.join(a.out_dir, 'places.md'), 'w', encoding='utf-8') as f:
        f.write('# Readings: place-level lists\n\nWritten by `tools/readings_stats.py`. Each list is the rooms whose '
                'reading matches, joined into places through their exits (any area); a place is named by its '
                'commonest `named_place` (else its commonest room name). The top 20 places by rooms are shown; '
                'every place is in places.tsv. x, y are MMapper\'s coordinates of the place\'s first room.\n\n')
        for title, (what, test) in picks.items():
            ids = [i for i, r in read.items() if test(i, r)]
            parts = sorted(components(ids, near_all), key=lambda p: (-len(p), min(p)))
            place_stats[title] = dict(rooms=len(ids), places=len(parts))
            f.write('## %s: %d rooms in %d places\n\n%s.\n\n' % (title, len(ids), len(parts), what))
            rows = []
            sky_list = title.startswith(('underground', 'indoors'))
            for p in parts:
                named = collections.Counter(word(v).replace('_', ' ') for i in p for v, _ in
                                            feat(read[i], 'place.named_place'))
                label = named.most_common(1)[0][0] if named else \
                    collections.Counter(mm[i]['name'] for i in p).most_common(1)[0][0]
                ar = collections.Counter(area[i] for i in p).most_common(1)[0][0]
                terr = collections.Counter(mm[i]['terrain'] for i in p).most_common(2)
                first = min(p)
                extra, opened = '', 0
                if sky_list:
                    rule = collections.Counter(joined[i]['rule'].get('sky', '?') for i in p if i in joined)
                    extra = ', '.join('%s %d' % kv for kv in rule.most_common(3))
                    opened = rule.get('open', 0)
                rows.append([label, ar, len(p), ', '.join('%s %d' % kv for kv in terr), extra,
                             '%d, %d' % (mm[first]['at'][0], mm[first]['at'][1]), keys[first], opened])
                place_rows.append([title] + rows[-1][:-1])
            head_p = ['place', 'area', 'rooms', 'terrain'] + (["today's rule sky"] if sky_list else []) + \
                ['x, y', 'a key']
            if sky_list:
                shown = sorted([r for r in rows if r[-1]], key=lambda r: -r[-1])
                place_stats[title]['rooms the rule draws open'] = sum(r[-1] for r in rows)
                place_stats[title]['places the rule draws open'] = len(shown)
                f.write('Of these, %d rooms in %d places are drawn under an open sky by today\'s rule; the rest the '
                        'rule already covers. Those places, largest first:\n\n' % (sum(r[-1] for r in rows),
                                                                                 len(shown)))
                f.write(table(head_p, [r[:-1] for r in shown[:25]]) + '\n\n')
            else:
                f.write(table(head_p, [r[:4] + r[5:7] for r in rows[:20]]) + '\n\n')
    tsv(os.path.join(a.out_dir, 'places.tsv'), ['list', 'place', 'area', 'rooms', 'terrain', 'rule sky', 'x, y',
                                                'a key'], place_rows)
    stats['places'] = place_stats

    with open(os.path.join(a.out_dir, 'stats.json'), 'w', encoding='utf-8') as f:
        json.dump(stats, f, ensure_ascii=False, indent=1, default=str)
    print('read %d rooms of %d non-blank; unread %d; stale %d -> %s' % (
        n_read, len(mm) - stats['blank rooms'], len(unread), stale, a.out_dir))
    return 0


if __name__ == '__main__':
    sys.exit(main())
