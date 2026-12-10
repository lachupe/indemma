"""The instances rule pass (FEAT.224 R1; package 5 of the instances build plan): per space with a way in, its gathered record
(gather(): the space's rooms, words and readings, and every way in with both rooms' words and the bake's portal fields) and the
rule's row (rule_row(): TYPE, VARIANT, CULTURE, RECIPE, ICON and every ENTRANCE: room outside, side, kind, set into, facing,
door, leaf, frame, size, closed side, group). The bake's site step (bake/sites.py) runs it on the edge table it bakes from; the
reading tools (tools/readings_instances.py, tools/readings_instances_group.py) gather and judge with the same code.

The vocabularies are closed: the readings' prompts copy them, the hand rows (data/overlays/instances_hand.json) are checked
against them (SITE_KINDS, SITE_SET_INTO: the group reading's gri-3b words over the rule's)."""
import collections
import gzip
import json
import os
import re

from bake import edge_records
from bake.shared import paths as store_paths
from bake import room_reading as rr
from bake.shared import vocab
from bake.shared.common import UnionFind

ROOT = store_paths.ROOT
TEXT_OUT = 520               # characters of the room outside's description
TEXT_IN = 360                # characters of the room inside's description
NAMES = 14                   # room names of a space given to the reader

# --- The closed vocabularies (the prompt copies these) --------------------------------------------------------------
# TYPE: what the instance is; `variant` refines it (the culture, the animal).
TYPES = ('city', 'town', 'village', 'fort', 'orc_camp', 'camp', 'tent', 'tower', 'temple', 'house', 'elven_home',
         'hut', 'inn', 'shop', 'farm', 'barn', 'mill', 'cellar', 'cave', 'cave_system', 'mine', 'underground_hall',
         'barrow', 'lair', 'nest', 'ent_house', 'tree_house', 'ruin', 'ship', 'garden', 'grove', 'thicket', 'shaft',
         'water', 'path', 'other')
VARIANTS = {'lair': ('spider', 'wolf', 'bear', 'snake', 'rat', 'troll', 'beast'),
            'nest': ('bird', 'hornet', 'bees', 'wasp', 'other'),
            'elven_home': ('talan', 'flet', 'house'),
            'tent': ('dunland', 'rohan', 'orc', 'bandit', 'ranger', 'plain'),
            'camp': ('dunland', 'rohan', 'orc', 'bandit', 'ranger', 'plain'), 'orc_camp': ('orc', 'goblin', 'uruk')}
CULTURES = ('dunland', 'orc', 'elven', 'dwarven', 'hobbit', 'dunedain', 'mannish', 'rohan', 'beorning', 'ent',
            'natural', '')
# KIND: what the player walks through at the entrance.
KINDS = ('cave_mouth', 'lair_mouth', 'nest_hole', 'house_door', 'gate', 'archway', 'stair_head', 'hatch', 'ladder',
         'climb', 'tunnel', 'gangway', 'tent_flap', 'path', 'gap', 'hole', 'dive', 'other')
# SET_INTO: what the entrance sits in (the land or the thing round it).
SET_INTO = ('cliff', 'hillside', 'outcrop', 'knoll', 'ground', 'wall', 'building', 'palisade', 'hedge', 'thicket',
            'tree', 'open', 'water_edge', 'water')
DOORS = ('none', 'leaf', 'hidden')
LEAVES = ('', 'wood', 'iron', 'stone', 'rock', 'boulder', 'branches', 'hide', 'grate', 'trapdoor', 'web')
SIZES = ('narrow', 'door', 'wide', 'gate')
CONF = (0.9, 0.7, 0.4, 0.2)
# The group reading's words over the rule's (gri-3/3b), which a site and a hand row speak too: one-way ways take the kind of
# what is seen; culvert (a dug-out's mouth in a bank) and window are kinds, water_gate a gate at the water; bank and fence
# settings; ruin is a STATE, not a type.
SITE_KINDS = KINDS + ('water_gate', 'culvert', 'window')
SITE_SET_INTO = SET_INTO + ('bank', 'fence')
FRAMES = ('rock', 'earth', 'timber', 'stone', 'brick', 'wattle', 'none', '')
STATES = ('intact', 'worn', 'ruined', 'abandoned', 'defiled', 'burned', 'flooded', 'overgrown', '')
SHOW = ('instance', 'miniature', 'world')
PARTS = ('building', 'yard', 'garden', 'cellar', 'loft', 'tower', 'gatehouse', 'hall', 'chamber', 'crypt', 'tunnels',
         'cave', 'lair', 'street', 'water', 'battlements', 'stair', 'other')
# The recipes: what the bake lays for the instance, and in which step (land, edges, sides, props). The user,
# 2026-11-10: "these places need to be handled during the bake. They need and deserve embedding into the world";
# never an icon on unchanged land.
RECIPES = {
    'rock_mouth': 'land: a rock face (cliff) or outcrop raised on the cave side, its face toward the room; edges: the '
                  'portal mouth; sides: the opening cut in the rock side; land/paint: a worn approach to the mouth',
    'knoll_mouth': 'land: a grassy knoll raised behind the side, rock only round the opening; sides: the opening in it; '
                   'paint: the approach',
    'hole': 'land: a dip with a rocky rim (hand-picked or a true way down); props: the dark funnel',
    'lair': 'land: a low rock knob or a bank under roots (wolf, bear) or nothing (spider); props: webs in the thicket '
            'or trees, bones, a trodden run; sides: a low opening in rock, roots or thicket',
    'nest': 'props: the nest in its tree crown or on its crag (bird), a paper nest hung in a tree or in the brush '
            '(hornet, wasp), a hive in a hollow trunk or skeps (bees); sides: the climb or the hole; land: none',
    'walled': 'land: a cleared, levelled site; sides: a wall or palisade along the place\'s outer sides with its gate '
              'on the entrance side (a city draws its own walls: its icon or miniature); paint: the road to the gate',
    'orc_camp': 'land: a cleared, trampled site; props: rough tents, fire pits, a crude palisade or stakes and a gap '
                'or gate; paint: a muddy track in',
    'tent': 'land: a cleared, levelled patch; props: one tent of its culture (Dunland hide tent, Rohan pavilion), its '
            'flap toward the room; a camp: several tents round a fire',
    'building': 'land: a level plinth under the building\'s footprint (the land meets it); props: one generic building '
                'of its type and culture with its door toward the room; sides: the building\'s front stands at the side; '
                'paint: the path to the door',
    'landmark_building': 'the Pony recipe (late phase): a modelled building over its own rooms, the rooms shown only '
                         'when entered',
    'in_wall': 'sides: a door or opening in the wall already drawn round the room outside (a street front, a hall); '
               'land: none',
    'barrow': 'land: a round grassy mound raised behind the side; sides: a stone door or passage in its flank',
    'ent_place': 'land: a green bay under a hillside or great trees, a spring; props: huge trees framing the way; '
                 'sides: a path between their trunks; nothing built',
    'talan': 'props: a great tree (mallorn) with a platform in its crown and a rope ladder down the trunk; sides: the '
             'ladder at the foot of the trunk; land: none',
    'tree_house': 'props: a tree with a house or platform in it and a ladder; sides: the climb',
    'stair': 'props: a stair head, hatch or well-head; land: none',
    'water': 'water: a dark eddy or a mouth at the water line; sides: the opening at the water',
    'track': 'sides: a gap in the hedge or trees with a worn path (paint); land: none',
    'ship': 'props: a ship moored at the side with a gangway; water: none',
}
LETTER = vocab.letters(6)                       # the shared directions (data/vocab/directions.json): name -> letter ...
OPPOSITE = vocab.opposite(6, as_letters=True)   # ... and letter -> the opposite letter
WATER = ('WATER', 'SHALLOW', 'RAPIDS', 'UNDERWATER')
CAVE_T = ('CAVERN', 'TUNNEL')


def fold(text):
    return ' '.join(str(text or '').replace('’', "'").split()).lower()


def clip(text, n):
    text = ' '.join(str(text or '').split())
    return text if len(text) <= n else text[:n].rsplit(' ', 1)[0] + ' ...'


# --- gather -----------------------------------------------------------------------------------------------------------

def load_spaces():
    """Every space: the found layer's, a hand space's fields over it (layout_hand.json)."""
    from bake.spaces import found_part
    found = found_part(os.path.join(ROOT, 'data', 'overlays', 'found.json'))['spaces']
    hand = store_paths.read_json(os.path.join(ROOT, 'data', 'overlays', 'layout_hand.json'))['spaces']
    out = {k: dict(v) for k, v in found.items()}
    for k, v in hand.items():
        if v.get('state') == 'rejected':      # a hand turned the rules' space down (its rooms are another place's)
            out.pop(k, None)
            continue
        merged = dict(out.get(k, {}))
        merged.update(v)
        merged['origin'] = 'hand' if k not in found else 'found+hand'
        out[k] = merged
    gone = {k: (found.get(k) or {}).get('parent', '') for k, v in hand.items() if v.get('state') == 'rejected'}
    for v in out.values():          # a rejected parent hands its children to its own parent
        seen = set()
        while v.get('parent') in gone and v['parent'] not in seen:
            seen.add(v['parent'])
            v['parent'] = gone[v['parent']]
    return out


def ancestors(spaces, space):
    """The spaces a space lies in (its parent, the parent's parent ...)."""
    out, s = set(), (spaces.get(space) or {}).get('parent')
    while s and s not in out:
        out.add(s)
        s = (spaces.get(s) or {}).get('parent')
    return out


def load_edges(world):
    with gzip.open(os.path.join(world, 'edges.json.gz'), 'rt', encoding='utf-8') as handle:
        return json.load(handle)


def space_ways(edges, members, spaces=None):
    """{space: [(edge, portal entry for that space or {}, room outside, room inside, side of the room outside)]}: every
    way of the map with one room in the space and the other not (a portal way, or a climb, a stair, a plain exit into a
    miniature or a perch). A portal way's outside is its `face`; any other way's is the room outside the space. A way
    out of a child space into its parent (the Catacombs' water out into Tharbad's river) is the child's way out, not
    an entrance of the parent."""
    up = {s: ancestors(spaces or {}, s) for s in members}
    of_room = collections.defaultdict(set)
    for space, ids in members.items():
        for i in ids:
            of_room[i].add(space)
    out = collections.defaultdict(list)
    for x in edges['edges']:
        pair = edge_records.rooms_of(x)      # a one-face record (a bent exit, FIX.833) names its room across in `far`
        if pair is None:
            continue
        a, b = int(pair[0]), int(pair[1])
        p = x.get('portal') or {}
        rows = {}
        if p.get('space'):
            rows[p['space']] = dict({k: p.get(k) for k in ('face', 'icon', 'look', 'model', 'mouth', 'natural', 'leaf',
                                                           'mine', 'entrance_model', 'piece')})
        for extra in p.get('spaces') or []:
            row = dict((p.get('by_space') or {}).get(extra['space'], {}))
            row.update({k: extra.get(k) for k in ('face', 'icon', 'look', 'model')})
            rows[extra['space']] = row
        crossing = {}
        for inside, outside in ((a, b), (b, a)):
            fresh = {s for s in of_room[inside] - of_room[outside]
                     if not any(s in up.get(o, ()) for o in of_room[outside])}
            if fresh:       # the deepest space the way enters (a child's way is not its parent's entrance)
                crossing[min(fresh, key=lambda s: (len(members[s]), s))] = (outside, inside)
        for space in ((set(rows) & set(members)) or set(crossing)):
            row = rows.get(space, {})
            if row.get('face') in ('a', 'b'):
                face = row['face']
                outside, inside = (a, b) if face == 'a' else (b, a)
            elif space in crossing:
                outside, inside = crossing[space]
                face = 'a' if outside == a else 'b'
            else:
                continue
            if not row and not x.get('exit_' + face):
                continue        # no exit from the room outside: a closed side, not a way in
            side = LETTER.get(x.get('dir_' + face), x.get('dir_' + face))
            out[space].append((x, row, outside, inside, side))
    return out


def member_ids(space, record, frames, index):
    if space in frames and frames[space].get('rooms'):
        return {int(k) for k in frames[space]['rooms']}
    out = set()
    for key in record.get('rooms') or []:
        if key.startswith('map:') and key[4:].isdigit():
            out.add(int(key[4:]))
        elif key in index:
            out.add(index[key])
    return out


def reading_rows(reading, kind):
    return [f for f in (reading or {}).get('features') or [] if isinstance(f, list) and len(f) >= 3 and f[0] == kind]


def room_brief(mm, keys, readings, i, chars):
    r = mm[i]
    reading = readings.get(keys.get(i), {})
    out = {'id': i, 'name': r['name'], 'terrain': r['terrain'], 'at': r['at'], 'text': clip(r['desc'], chars)}
    v = reading.get('verdicts') or {}
    if v.get('landform'):
        out['landform'] = v['landform'][0]
    rel = [[f[1], f[2]] for f in reading_rows(reading, 'relief') if f[1] in ('cliff', 'cliff_height', 'cliff_material',
                                                                               'slope', 'hill', 'rock', 'ridge')]
    if rel:
        out['relief'] = rel[:4]
    kinds = [f[2] for f in reading_rows(reading, 'place') if f[1] == 'kind']
    if kinds:
        out['place'] = kinds[0]
    return out


def gather(world, map_path, extra=None, edges=None, mm=None):
    """One record per space with a way in. `extra` ({id: set of room ids}): gather these groups instead of the
    spaces (readings_instances_group.py's groups of small rooms). `edges`: the edge table (else `world`'s
    edges.json.gz); `mm`: the map loaded (rr.load())."""
    mm = mm if mm is not None else rr.load(map_path)
    keys, index = rr.by_key(mm)
    readings = rr.stored_readings([rr.READINGS])
    spaces = load_spaces() if extra is None else {}
    edges = edges if edges is not None else load_edges(world)
    frames = edges.get('frames', {}) if extra is None else {}
    members = {s: member_ids(s, v, frames, index) for s, v in spaces.items()} if extra is None else dict(extra)
    for s in frames:
        members.setdefault(s, {int(k) for k in frames[s].get('rooms') or {}})
    ways = space_ways(edges, members, spaces)
    cells = {tuple(r['at']): i for i, r in mm.items()}
    out = []
    for space in sorted(ways):
        record = spaces.get(space, {})
        entrances = []
        for x, p, outside, inside, side in ways[space]:
            if outside not in mm or inside not in mm or not side:
                continue
            r = mm[outside]
            nb = {}
            for d in rr.exit_dirs(r):
                t = [k for k in r['exs'][d] if k in mm]
                if t and d != side:
                    nb[d] = '%s (%s)' % (mm[t[0]]['name'], mm[t[0]]['terrain'])
            closed = [d for d in 'nesw' if d not in r['exs']]
            entrances.append({
                'way': x['key'], 'way_kind': x.get('way_kind') or '', 'side': side, 'class_pair': x.get('class_pair', ''),
                'outside': room_brief(mm, keys, readings, outside, TEXT_OUT),
                'inside': room_brief(mm, keys, readings, inside, TEXT_IN),
                'door': r['door'].get(side, ''), 'door_flags': r['dflags'].get(side, []),
                'exit_flags': sorted(r['xf'].get(side, set()) - {'EXIT'}),
                'back': any(outside in mm[inside]['exs'].get(b, []) for b in rr.exit_dirs(mm[inside])),
                'others': nb, 'closed_sides': closed,
                'now': {k: v for k, v in p.items() if v not in ('', None, False)},
            })
            if side == 'u' and r['terrain'] in WATER:      # the rooms beside a river a cave is entered up from (FIX.636: bank_of())
                entrances[-1]['beside'] = {d: {'terrain': mm[j]['terrain'], 'name': mm[j]['name']} for d, j in
                                           ((d, cells.get((r['at'][0] + dx, r['at'][1] + dy, r['at'][2]))) for d, (dx, dy) in STEP.items()) if j}
        members_here = members.get(space, set())
        if not entrances:
            continue
        inner = members_here | {e['inside']['id'] for e in entrances}
        names = collections.Counter(mm[i]['name'] for i in inner if i in mm)
        terr = collections.Counter(mm[i]['terrain'] for i in inner if i in mm)
        zs = [mm[i]['at'][2] for i in inner if i in mm]
        place, material, built, state = (collections.Counter() for _ in range(4))
        for i in inner:
            reading = readings.get(keys.get(i), {})
            for f in reading_rows(reading, 'place'):
                if f[1] == 'kind' and isinstance(f[2], str):
                    place[f[2]] += 1
            for f in reading_rows(reading, 'built'):
                if f[1] == 'material' and isinstance(f[2], str):
                    material[f[2]] += 1
            for f in reading_rows(reading, 'provenance'):
                if f[1] == 'built_by':
                    who = f[2].get('who') if isinstance(f[2], dict) else f[2]
                    built[str(who)] += 1
                elif f[1] == 'state' and isinstance(f[2], str):
                    state[f[2]] += 1
        name = record.get('name') or ''
        if not name or re.match(r'a-space-in|.*-\d+$', name):
            name = collections.Counter(e['inside']['name'] for e in entrances).most_common(1)[0][0]
        out.append({
            'space': space, 'name': name, 'ways': collections.Counter(e['way_kind'] for e in entrances),
            'kind': record.get('kind', ''), 'icon': record.get('icon', ''), 'family': record.get('family', ''),
            'display': (frames.get(space) or {}).get('kind') or record.get('display') or '',
            'origin': record.get('origin', ''), 'parent': record.get('parent', ''), 'depth': record.get('depth', 0),
            'rooms': len(inner), 'storeys': (max(zs) - min(zs) + 1) if zs else 0,
            'terrain': dict(terr.most_common(4)), 'names': [n for n, _ in names.most_common(NAMES)],
            'place_kinds': dict(place.most_common(5)), 'materials': dict(material.most_common(4)),
            'built_by': dict(built.most_common(3)), 'state': dict(state.most_common(3)),
            'entrances': entrances, 'members': sorted(inner),
        })
    return out




# --- rules ------------------------------------------------------------------------------------------------------------
# A space's type from its name first (the mapper's and MUME's own word), then the found layer's kind, then the rooms'
# readings (rr-6 place.kind). The first match wins, so the specific names come first.
NAME_TYPES = (
    ('nest', r"\b(nest|nests|hive|beehive|eyrie)\b"),
    ('lair', r"\b(lair|spiders?'?|webs?|webbed|web-draped|wolf|wolves'?|warg|wargs|bear's)\b"),
    ('ent_house', r"\b(ent-?house|ent-?home|entwife|entwives)\b"),
    ('elven_home', r"\b(talan|flet|flets|mallorn)\b"),
    ('ship', r'\b(ship|boat|barge|wreck|raft|galley)\b'),
    ('tent', r'\b(tent|pavilion)\b'),
    ('camp', r'\b(camp|encampment|bivouac)\b'),
    ('mine', r'\b(mine|mines|mineshaft)\b'),
    ('barrow', r'\b(barrow|barrows|tomb|crypt|mausoleum|cairn)\b'),
    ('fort', r'\b(fort|fortress|outpost|stronghold|garrison|barracks|castle|citadel|bastion|keep|hold)\b'),
    ('city', r'\b(city|ost-in-edhil|tharbad|fornost|annuminas)\b'),
    ('village', r'\b(village|hamlet)\b'),
    ('tower', r'\b(tower|watchtower|turret|spire|lighthouse)\b'),
    ('temple', r'\b(temple|shrine|chapel|sanctuary|church|sanctum|cloister|monastery)\b'),
    ('inn', r'\b(inn|tavern|pub|alehouse|hostel|cafe)\b'),
    ('mill', r'\b(mill|windmill|watermill)\b'),
    ('farm', r'\b(farm|farmhouse|farmyard|homestead)\b'),
    ('barn', r'\b(barn|stable|stables|pigsty|pen|coop|shed|corral)\b'),
    ('shop', r'\b(shop|store|smithy|forge|stall|bakery|market|workshop)\b'),
    ('cellar', r'\b(cellar|basement)\b'),
    ('tree_house', r'\b(treehouse|tree-house|tree house|treetops|boughs|trunk|stump|roots)\b'),
    ('hut', r'\b(hut|cabin|shack|hovel|shanty|lean-to)\b'),
    ('house', r'\b(house|home|cottage|smial|hobbit-hole|hobbit hole|lodge|dwelling|manor|mansion|residence|study|guild|'
              r'hideout|abode|quarters|condo|suite|bedchamber|livingroom|living room|library)\b'),
    ('shaft', r'\b(well|cistern|sewer|sewers|drain|shaft|chute|sinkhole|doline|hole)\b'),
    ('ruin', r'\b(ruin|ruins|ruined|remains)\b'),
    ('underground_hall', r'\b(delving|halls|dwarven|dwarf)\b'),
    ('cave', r'\b(cave|cavern|caves|grotto|den|burrow|hollow|alcove|tunnel|tunnels|passage|crevice|cleft|pit|'
             r'underground|beneath|under|recess)\b'),
    ('garden', r'\b(garden|orchard|yard|courtyard)\b'),
    ('thicket', r'\b(thicket|thorns|bushes|brambles|briars|undergrowth|entangled)\b'),
    ('grove', r'\b(grove|forest|wood|woods|trees|tree|glade|clearing)\b'),
    ('path', r'\b(path|paths|trail|track|road)\b'),
)
KIND_TYPES = {'cave': 'cave', 'house': 'house', 'hut': 'hut', 'tower': 'tower', 'dark tower': 'tower', 'gate': 'fort',
              'keep': 'fort', 'inn': 'inn', 'mine': 'mine', 'barrow': 'barrow', 'temple': 'temple', 'door': 'house',
              'path': 'path'}
PLACE_TYPES = {'cave': 'cave', 'tunnel': 'cave', 'den': 'lair', 'mine': 'mine', 'hall': 'underground_hall',
               'room_in_house': 'house', 'hut': 'hut', 'inn': 'inn', 'shrine': 'temple', 'tower': 'tower',
               'tomb': 'barrow', 'camp': 'camp', 'tent': 'tent', 'tree_house': 'tree_house', 'flet': 'elven_home',
               'barn': 'barn', 'stable': 'barn', 'shop': 'shop', 'cellar': 'cellar', 'garden': 'garden',
               'wilderness': 'path', 'street': 'village', 'ruin': 'ruin', 'wreck': 'ship', 'boat': 'ship',
               'windmill': 'mill', 'guardhouse': 'fort', 'hobbit_hole': 'house', 'burrow': 'lair', 'lodge': 'house',
               'tree_top': 'tree_house', 'yard': 'garden', 'glade': 'grove', 'field': 'path', 'road': 'path'}
UNDER = ('cave', 'cave_system', 'mine', 'underground_hall', 'barrow', 'shaft', 'lair')
WALLED = ('city', 'town', 'village', 'fort')
BUILDING = ('house', 'hut', 'inn', 'shop', 'farm', 'barn', 'mill', 'temple', 'tower', 'cellar', 'ruin', 'elven_home')
OPEN = ('path', 'grove', 'thicket', 'garden', 'other', 'ent_house')
FAMILIES = (UNDER + ('lair', 'cellar'), BUILDING + ('tree_house', 'barrow'), WALLED + ('tower', 'orc_camp', 'ruin'),
            OPEN + ('camp', 'tent', 'orc_camp', 'village', 'lair', 'nest', 'elven_home'))
# The generic symbol of a type (the user, 2026-11-10: where no fitting icon or model exists, ONE generic icon or model
# per type, never nothing and never a guess). Icons the client has today; the late phase adds ruin, temple, inn.
ICON_OF = {'city': 'town', 'town': 'town', 'village': 'village', 'fort': 'gate', 'orc_camp': 'gate', 'camp': 'hut',
           'tent': 'hut', 'tower': 'tower', 'temple': 'house', 'house': 'house', 'elven_home': 'house', 'hut': 'hut',
           'inn': 'house', 'shop': 'house', 'farm': 'house', 'barn': 'house', 'mill': 'house', 'cellar': 'stair',
           'cave': 'cave', 'cave_system': 'cave', 'mine': 'cave', 'underground_hall': 'gate', 'barrow': 'door',
           'lair': 'cave', 'nest': 'thicket', 'ent_house': 'path', 'tree_house': 'path', 'ruin': 'tower',
           'ship': 'ship', 'garden': 'path', 'grove': 'path', 'thicket': 'thicket', 'shaft': 'stair', 'water': 'shaft',
           'path': 'path', 'other': 'waymark'}
CULTURE_WORDS = (('dunland', r'dunland|dunlend|dobac'), ('orc', r'\borc|ork|goblin|uruk|troll'),
                 ('elven', r'elv|elf|noldor|sindar|silvan|galadhrim|teler'), ('dwarven', r'dwar|khazad|longbeard'),
                 ('hobbit', r'hobbit|halfling|shire'), ('rohan', r'rohan|rohirr|eorling'), ('ent', r'\bent\b|onodrim'),
                 ('beorning', r'beorn'), ('dunedain', r'dunedain|numenor|arnor|ranger'),
                 ('mannish', r'mannish|bree|man\b|men\b|human'), ('natural', r'natural|animal|beast'))

WORDS = {
    'stair': r'\b(stairs?|stairway|staircase|steps|flight of)\b',     # a built stair the words name (FIX.636), as SpaceRules' own
    'cliff': r'\b(cliffs?|precipice|rock ?walls?|wall of (grey |black |solid )?rock|sheer|crags?|rock ?face|escarpment)\b',
    'hill': r'\b(hills?|hillside|slopes?|mound|knoll|ridge|rise|bank|hummock)\b',
    'rock': r'\b(rocks?|rocky|boulders?|stones?|outcrop|ledge|granite)\b',
    'palisade': r'\b(palisade|stockade|wooden wall|log wall|fence of logs|picket|stakes)\b',
    'wall': r'\b(walls?|rampart|battlements?)\b',
    'gate': r'\b(gates?|gateway|gatehouse|portcullis)\b',
    'hedge': r'\b(hedges?|thicket|bushes|brambles|thorns|briars|undergrowth)\b',
    'tree': r'\b(trees?|trunk|branches|oak|forest|woods?|mallorn|beech|boughs?)\b',
    'down': r'\b(hole|pit|shaft|opening in the ground|down into|trapdoor|hatch)\b',
    'narrow': r'\b(crack|cleft|fissure|crevice|crawl|squeeze)\b',
}
LEAF_WORDS = (('trapdoor', r'trap ?door|hatch'), ('grate', r'grate|grating|bars|grille'), ('iron', r'iron|steel'),
              ('web', r'web'), ('boulder', r'boulder|heap|looserocks|rocks|rubble'), ('rock', r'rock|stone|slab'),
              ('branches', r'bush|branch|brush|hedge|vine|ivy|thorn|leaves|foliage|curtain|roots'),
              ('hide', r'hide|flap|skin|tent'), ('wood', r'.'))
MOUTH_SET = {'rock_face': 'cliff', 'outcrop': 'outcrop', 'hump': 'knoll', 'fissure': 'cliff', 'bank': 'water_edge',
             'hole': 'ground'}
CLIMB_WAYS = ('climb', 'tree', 'ladder', 'rope_ladder', 'rope')
# A cave entered up out of a river (FIX.636, decided by Fable 2026-11-25): its mouth on a bank side, never in the stream (bank_of()).
STEP = {'n': (0, 1), 'e': (1, 0), 's': (0, -1), 'w': (-1, 0)}     # MMapper cells: north is +y
BANK_RANK = {'MOUNTAINS': 3, 'HILLS': 2}     # land beside the water by how high it stands over it; other land 1, water or nothing 0
BANK_HEIGHT = (1.0, 3.04, 4.6)              # units of bank over the water by rank 1..3 (mouth_land LIP, RISE, LEVEL_HEIGHT); a named cliff the last
SILL_MOST = 2.0                             # the sill: a climb above the waterline, this or a third of the bank, whichever is less
BANK_NAMES = r'\b(banks?|walls?|cliffs?|precipice|crags?|escarpment)\b'


def says(key, text):
    return bool(re.search(WORDS[key], text))


def compatible(a, b):
    return a == b or any(a in f and b in f for f in FAMILIES)


def culture_of(rec):
    text = ' '.join(rec['built_by']) + ' ' + fold(rec['name']) + ' ' + ' '.join(fold(n) for n in rec['names'][:6])
    return next((c for c, rx in CULTURE_WORDS if re.search(rx, text)), '')


def variant_of(typ, rec, culture):
    text = fold(rec['name'] + ' ' + ' '.join(rec['names'][:6]) + ' ' + ' '.join(e['inside']['text'] for e in rec['entrances'][:2]))
    if typ == 'lair':
        return next((v for v, rx in (('spider', r'spider|web'), ('wolf', r'wol(f|ves)|warg'), ('bear', r'\bbear'),
                                     ('snake', r'snake|serpent'), ('rat', r'\brats?\b'), ('troll', r'troll'))
                     if re.search(rx, text)), 'beast')
    if typ == 'nest':
        return next((v for v, rx in (('hornet', r'hornet'), ('wasp', r'wasp'), ('bees', r'\bbees?\b|hive|honey'),
                                     ('bird', r'eagle|eyrie|hawk|owl|bird|crow|raven|heron|nest of twigs'))
                     if re.search(rx, text)), 'other')
    if typ == 'elven_home':
        return 'talan' if re.search(r'talan|flet|mallorn|tree|bough', text) else 'house'
    if typ in ('tent', 'camp'):
        return culture if culture in ('dunland', 'rohan', 'orc') else 'bandit' if 'bandit' in text else 'plain'
    return ''


def type_of(rec):
    """(type, variant, culture, conf, why, doubts)."""
    name = fold(rec['name'])
    doubts = []
    by_name = next((t for t, rx in NAME_TYPES if re.search(rx, name)), '')
    by_kind = KIND_TYPES.get(rec['kind'], '')
    if rec['icon'] == 'town':
        by_kind = 'city' if rec['rooms'] >= 100 else 'town'
    elif rec['icon'] == 'village':
        by_kind = 'village'
    elif rec['icon'] == 'ship':
        by_kind = 'ship'
    elif rec['icon'] == 'shaft':
        by_kind = 'water' if any(e['inside']['terrain'] in WATER for e in rec['entrances']) else 'shaft'
    if not by_kind and rec['display'] == 'legendhome':
        by_kind = 'house'
    pk = rec['place_kinds']
    top = max(pk, key=pk.get) if pk else ''
    by_place = PLACE_TYPES.get(top, '')
    typ = by_name or by_kind or by_place or 'other'
    if by_name and by_kind and not compatible(by_name, by_kind):
        doubts.append('name says %s, the map says %s' % (by_name, rec['kind'] or rec['icon']))
    if by_place and typ != 'other' and not compatible(typ, by_place) and pk.get(top, 0) >= max(2, rec['rooms'] // 2):
        doubts.append('its rooms read as %s (%d of %d)' % (top, pk[top], rec['rooms']))
    if typ == 'other':
        doubts.append('nothing names a type')
    culture = culture_of(rec)
    under = sum(n for t, n in rec['terrain'].items() if t in CAVE_T)
    if typ == 'cave' and (rec['rooms'] >= 10 or rec['storeys'] > 1):
        typ = 'cave_system'
    if typ in ('cave', 'cave_system') and sum(pk.get(k, 0) for k in ('hall', 'corridor', 'chamber')) > rec['rooms'] / 2:
        typ = 'underground_hall'
    if typ in ('camp', 'fort', 'tent') and culture == 'orc' and not under:
        typ = 'orc_camp' if typ != 'fort' or re.search(r'camp|outpost', name) else typ
    if typ == 'house' and culture == 'elven' and any(e['side'] == 'u' for e in rec['entrances']):
        typ = 'elven_home'
    if typ == 'underground_hall' and not under:
        doubts.append('a hall under the ground with no cave or tunnel room')
    ruined = rec['state'].get('ruined', 0) + rec['state'].get('ruin', 0)
    if typ != 'ruin' and ruined > rec['rooms'] / 2 and typ in BUILDING + WALLED:
        doubts.append('mostly ruined or abandoned: a ruin of a %s?' % typ)
    conf = 0.9 if by_name and (not by_kind or compatible(by_name, by_kind)) else 0.7 if (by_name or by_kind) else 0.4
    if doubts:
        conf = min(conf, 0.4)
    why = 'name' if by_name else 'kind/icon' if by_kind else 'readings' if by_place else '-'
    return typ, variant_of(typ, rec, culture), culture, conf, why, doubts


def leaf_of(door, typ):
    name = fold(door)
    if not name:
        return 'rock' if typ in UNDER else ''
    return next(leaf for leaf, rx in LEAF_WORDS if re.search(rx, name))


def mouth_setting(e, text):
    """Where a mouth into rock or earth sits: the bake's portal `mouth` (DoorLook.mouth_of(), step A) first, then the words."""
    out_room = e['outside']
    mouth = e['now'].get('mouth', '')
    lf = out_room.get('landform', '')
    if out_room['terrain'] in WATER:
        return 'cliff' if says('cliff', text) or says('rock', text) else 'water_edge'
    if mouth in MOUTH_SET:
        return MOUTH_SET[mouth]
    if says('cliff', text) or lf == 'cliff_foot':
        return 'cliff'
    if out_room['terrain'] == 'MOUNTAINS' or says('rock', text):
        return 'outcrop'
    if out_room['terrain'] == 'HILLS' or says('hill', text) or lf in ('hillside', 'slope'):
        return 'hillside'
    return ''


def bank_of(e):
    """Where the mouth of a way up out of a river into a cave stands (Fable's point 1): (side letter, sill units), ('', 0.0) for none.
    Never a side with an exit; of the closed sides (a) the one whose land beside is higher than the water and named a cliff, bank or wall,
    (b) else the one with the highest land beside, (c) else a closed side (across the water's flow); ties in the order n, e, s, w."""
    beside = e.get('beside') or {}
    best, key = '', None
    for d in 'nesw':
        if d not in e['closed_sides']:
            continue
        b = beside.get(d) or {}
        rank = BANK_RANK.get(b.get('terrain'), 1) if b and b['terrain'] not in WATER else 0
        named = rank > 0 and bool(re.search(BANK_NAMES, fold(b.get('name', ''))))
        if key is None or (named, rank) > key:
            best, key = d, (named, rank)
    if not best:
        return '', 0.0
    bank = BANK_HEIGHT[-1] if key[0] else BANK_HEIGHT[max(key[1], 1) - 1]
    return best, round(min(SILL_MOST, bank / 3.0), 2)


def entrance_of(rec, typ, variant, e):
    """The rule's entrance row and its doubts."""
    out_room, in_room = e['outside'], e['inside']
    text = fold(out_room['text'] + ' ' + out_room['name'])
    inner = fold(in_room['text'] + ' ' + in_room['name'])
    side = e['side']
    t_out, t_in = out_room['terrain'], in_room['terrain']
    doubts = []
    hidden = 'HIDDEN' in e['door_flags'] or 'HIDDEN' in e['exit_flags'] or e['way_kind'] == 'hidden'
    has_leaf = bool(e['door']) or 'DOOR' in e['exit_flags']
    row = {'way': e['way'], 'room': out_room['id'], 'side': side,
           'facing': OPPOSITE[side] if side in 'nesw' else ('up' if side == 'd' else 'down'),
           'door': 'hidden' if hidden else 'leaf' if has_leaf else 'none',
           'leaf': leaf_of(e['door'], typ) if (has_leaf or hidden) else '', 'size': 'door', 'closed_side': True}
    kind, setting = '', ''
    if t_out in WATER and t_in in WATER and typ in UNDER and side in 'nesw' and 'UNDERWATER' not in (t_out, t_in):
        # a swim from open water into the water of a cave (the troll hold's Pool 16165 from Confluence of Two Streams 16026,
        # FIX.635): a low mouth at the water line in the bank's rock, never an opening standing in the stream
        kind, setting = 'cave_mouth', mouth_setting(e, text)
    elif t_out in WATER and typ in UNDER and side == 'u' and 'UNDERWATER' not in (t_out, t_in) and not says('stair', text + ' ' + inner):
        # a way up out of a river into a cave (12721 Glanduin up 13237 Cave in the Cliff, FIX.636): its mouth in the bank's rock above the water,
        # facing the water (SpaceRules draws it a cave), never a stair head or a shaft standing in the stream
        kind, setting = 'cave_mouth', mouth_setting(e, text)
        row['bank'], row['sill'] = bank_of(e)       # on a bank side above the waterline, facing the water (FIX.636)
    elif t_out in WATER and t_in in WATER:
        kind, setting = ('dive' if 'UNDERWATER' in (t_out, t_in) or side == 'd' else 'gap'), 'water'
    elif typ == 'nest':
        if side == 'u' or e['way_kind'] in CLIMB_WAYS:
            kind, setting = 'climb', ('cliff' if t_out == 'MOUNTAINS' or says('cliff', text) else 'tree')
        else:
            kind, setting = 'nest_hole', ('tree' if says('tree', text + ' ' + inner) else 'thicket' if t_out == 'BRUSH'
                                          else 'ground')
        row['size'] = 'narrow'
    elif typ == 'elven_home' and variant == 'talan' and side in 'ud':
        kind, setting = 'ladder', 'tree'
    elif side in 'ud':
        if typ == 'tree_house' or e['way_kind'] in ('tree',) or (side == 'u' and says('tree', text + ' ' + inner)
                                                                    and t_out not in ('INDOORS', 'CITY')):
            kind, setting = ('ladder' if e['way_kind'] in ('ladder', 'rope_ladder') else 'climb'), 'tree'
        elif side == 'u' and e['way_kind'] in ('climb', 'rope') and t_out not in ('INDOORS', 'CITY'):
            kind, setting = 'climb', 'cliff' if says('cliff', text) or t_out == 'MOUNTAINS' else 'hillside'
        elif side == 'd' and (re.search(r'trap ?door|hatch', fold(e['door'])) or e['way_kind'] == 'trapdoor'):
            kind, setting = 'hatch', 'building' if t_out == 'INDOORS' else 'ground'
        elif side == 'd' and typ in UNDER and t_out not in ('INDOORS', 'CITY'):
            kind, setting = 'hole', 'ground'
            if says('cliff', text) or says('rock', text):
                setting = 'outcrop'
        elif e['way_kind'] in ('ladder', 'rope_ladder'):
            kind, setting = 'ladder', 'building' if t_out == 'INDOORS' else 'ground'
        else:
            kind, setting = 'stair_head', 'building' if t_out in ('INDOORS', 'CITY') else 'ground'
        row['closed_side'] = False
    elif typ == 'ship':
        kind, setting = 'gangway', 'water_edge'
        row['closed_side'] = False
    elif typ == 'tent':
        kind, setting = 'tent_flap', 'open'
        row['leaf'] = row['leaf'] or 'hide'
        row['closed_side'] = False
    elif typ == 'lair':
        kind = 'lair_mouth'
        setting = mouth_setting(e, text) or ('thicket' if says('hedge', text) or t_out in ('BRUSH', 'FOREST')
                                             else 'knoll')
        if t_out in CAVE_T:
            kind, setting = 'tunnel', 'outcrop'
        if variant == 'spider':
            row['leaf'] = 'web'
        row['size'] = 'narrow'
    elif typ == 'ent_house':
        kind, setting = 'path', 'tree'
        row['closed_side'] = False
        row['size'] = 'wide'
    elif typ in UNDER or (t_in in CAVE_T and typ not in WALLED + BUILDING + ('orc_camp', 'camp')):
        if typ == 'barrow':
            kind, setting = 'house_door', 'knoll'
            row['leaf'] = row['leaf'] or 'stone'
        elif t_out in CAVE_T:
            kind, setting = 'tunnel', 'outcrop'
        elif t_out == 'INDOORS':
            kind, setting = ('house_door' if has_leaf else 'tunnel'), 'building'
        elif t_out == 'CITY':
            kind, setting = ('house_door' if has_leaf else 'stair_head'), 'wall'
        else:
            kind = 'cave_mouth'
            setting = mouth_setting(e, text)
            if not setting:
                setting = 'knoll'
                doubts.append('cave mouth on open ground: no rock or hill in the words (%s)' % e['way'])
            if says('down', text) and not says('cliff', text):
                doubts.append('the words say a hole going down (%s)' % e['way'])
            if says('narrow', text) or e['now'].get('mouth') == 'fissure':
                row['size'] = 'narrow'
    elif typ in WALLED + ('orc_camp', 'camp'):
        if t_out == 'INDOORS':
            kind, setting = 'house_door', 'building'
        elif t_out == 'CITY' and t_in == 'INDOORS':
            kind, setting = 'house_door', 'building'
            doubts.append('a %s entered from a street into a building (%s): an inner door, not its gate' % (typ, e['way']))
        elif typ == 'camp' and not says('palisade', text + ' ' + inner) and not says('gate', text + ' ' + inner):
            kind, setting = 'path', 'open'
            row['closed_side'] = False
        elif re.search(r'\b(breach|collapsed|crumbl\w*|gap in the wall|broken wall)\b', inner + ' ' + text):
            kind, setting = 'gap', 'wall'
        else:
            kind = 'gate'
            setting = 'palisade' if (says('palisade', text + ' ' + inner) or typ in ('village', 'orc_camp', 'camp')
                                     and not says('wall', text + ' ' + inner)) else 'wall'
            row['size'] = 'gate'
            row['leaf'] = row['leaf'] or 'wood'
            if not says('gate', text + ' ' + inner + ' ' + fold(e['door'])):
                doubts.append('no gate in the words (%s)' % e['way'])
    elif typ in BUILDING + ('tree_house',):
        kind, setting = 'house_door', 'building'
        if t_out in WATER:
            setting = 'water_edge'
            doubts.append('a building entered from water (%s)' % e['way'])
        elif t_out not in ('INDOORS', 'CITY'):
            row['closed_side'] = False
        if typ == 'cellar':
            kind = 'stair_head'
        if says('gate', fold(e['door'])):
            kind, row['size'] = 'gate', 'wide'
    else:
        if t_out in WATER:
            kind, setting = 'gap', 'water_edge'
        elif typ == 'thicket' or (says('hedge', inner + ' ' + text) and typ != 'grove'):
            kind, setting = 'gap', 'hedge'
        elif typ == 'grove' or t_in == 'FOREST':
            kind, setting = 'path', 'tree'
        else:
            kind, setting = 'path', 'open'
        row['closed_side'] = False
    row['kind'], row['set_into'] = kind, setting
    row['frame'] = frame_of(rec, typ, kind, setting)
    return row, doubts


def frame_of(rec, typ, kind, setting):
    if kind in ('cave_mouth', 'hole', 'tunnel', 'lair_mouth') and setting not in ('building', 'wall'):
        return 'rock' if setting in ('cliff', 'outcrop', 'hillside', 'ground', 'water_edge') else 'earth'
    if kind in ('path', 'gap', 'climb', 'ladder', 'dive', 'tent_flap', 'gangway', 'nest_hole'):
        return 'none'
    if setting == 'palisade':
        return 'timber'
    mats = rec['materials']
    top = max(mats, key=mats.get) if mats else ''
    return {'timber': 'timber', 'wood': 'timber', 'logs': 'timber', 'stone': 'stone', 'brick': 'brick',
            'marble': 'stone', 'mud': 'wattle', 'wattle': 'wattle'}.get(top, 'stone' if typ in WALLED else 'timber')


def groups_of(entrances, rows):
    """A group id per entrance: entrances whose rooms outside lie within two cells of each other and share a kind are
    one building's (or one place's) doors; the rest are disjoint entrances (a tower door, a cave nearby, a way up from
    underground)."""
    sets = UnionFind()
    for a in range(len(rows)):
        for b in range(a + 1, len(rows)):
            pa, pb = entrances[a]['outside']['at'], entrances[b]['outside']['at']
            near = abs(pa[0] - pb[0]) + abs(pa[1] - pb[1]) <= 2 and abs(pa[2] - pb[2]) <= 1
            if near and rows[a]['kind'] == rows[b]['kind']:
                sets.join(a, b)
    names = {}
    for k in range(len(rows)):
        rows[k]['group'] = names.setdefault(sets.find(k), len(names) + 1)
    return len(names)


def recipe_of(typ, rows):
    """The representation of the instance (a RECIPES key), from its type and its main entrance group."""
    kinds = collections.Counter(r['kind'] for r in rows)
    sets = collections.Counter(r['set_into'] for r in rows)
    simple = {'ship': 'ship', 'tent': 'tent', 'orc_camp': 'orc_camp', 'barrow': 'barrow', 'lair': 'lair',
              'nest': 'nest', 'ent_house': 'ent_place', 'tree_house': 'tree_house'}
    if typ in simple:
        return simple[typ]
    if typ == 'elven_home':
        return 'talan' if kinds.get('ladder') else 'building'
    if typ in WALLED + ('camp',):
        return 'walled' if kinds.get('gate') else 'tent' if typ == 'camp' else 'in_wall'
    if typ in UNDER:
        if kinds.get('cave_mouth'):
            top = sets.most_common(1)[0][0]
            return {'knoll': 'knoll_mouth', 'water_edge': 'water', 'ground': 'hole'}.get(top, 'rock_mouth')
        if kinds.get('hole'):
            return 'hole'
        if kinds.get('dive'):
            return 'water'
        return 'in_wall' if sets.get('building') or sets.get('wall') else 'stair'
    if typ in BUILDING:
        doors = [r for r in rows if r['kind'] in ('house_door', 'gate')]
        if doors and all(r['closed_side'] for r in doors):
            return 'in_wall'
        if not doors and (kinds.get('stair_head') or kinds.get('hatch') or kinds.get('ladder')):
            return 'stair'
        return 'building'
    if kinds.get('dive') or typ == 'water':
        return 'water'
    if typ == 'shaft':
        return 'hole' if kinds.get('hole') else 'stair'
    return 'track'


def rule_row(rec):
    typ, variant, culture, conf, why, doubts = type_of(rec)
    rows = []
    for e in rec['entrances']:
        row, d = entrance_of(rec, typ, variant, e)
        rows.append(row)
        doubts.extend(d)
    n_groups = groups_of(rec['entrances'], rows)
    if n_groups > 1 and typ in BUILDING:
        doubts.append('%d separate entrance groups for one %s' % (n_groups, typ))
    recipe = recipe_of(typ, rows)
    return {'space': rec['space'], 'name': rec['name'], 'type': typ, 'variant': variant, 'culture': culture,
            'type_by': 'rule', 'type_why': why, 'conf': conf, 'recipe': recipe,
            'icon': rec['icon'] or ICON_OF.get(typ, 'waymark'), 'icon_generic': not rec['icon'],
            'portal': bool(rec['ways'].get('portal')), 'display': rec['display'], 'rooms': rec['rooms'],
            'entrances': rows, 'groups': n_groups, 'doubt': doubts}


def census(rows):
    def line(title, counter):
        print('%s: %s' % (title, ', '.join('%s %d' % kv for kv in counter.most_common())))
    line('types', collections.Counter(r['type'] for r in rows))
    line('types (portal spaces)', collections.Counter(r['type'] for r in rows if r['portal']))
    line('variants', collections.Counter('%s/%s' % (r['type'], r['variant']) for r in rows if r['variant']))
    line('recipes', collections.Counter(r['recipe'] for r in rows))
    ents = [e for r in rows for e in r['entrances']]
    line('entrances %d; kinds' % len(ents), collections.Counter(e['kind'] for e in ents))
    line('set_into', collections.Counter(e['set_into'] for e in ents))
    doubtful = [r for r in rows if r['doubt']]
    print('doubtful spaces %d of %d (portal %d); generic icon %d' % (
        len(doubtful), len(rows), sum(r['portal'] for r in doubtful), sum(r['icon_generic'] for r in rows)))
    reasons = collections.Counter(re.sub(r' \(.*', '', re.sub(r'\d+', 'N', d)) for r in doubtful for d in r['doubt'])
    for reason, n in reasons.most_common(20):
        print('  %4d  %s' % (n, reason))
