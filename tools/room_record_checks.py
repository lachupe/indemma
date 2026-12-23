"""The drawn-vs-read checks of tools/room_record.py (plan: fable-room-record-2026-11-12.md, section 2).

Each handler takes the room's `Ctx` (the room's id, key, direction helpers and the loaded sources) and one read fact and
returns `(group, drawn)` where `drawn = {state, by, value}`. Verdicts come from bake output files, never from the room's text.
State: drawn (a bake output names it), generic (drawn by a kind that lost the detail), missing (read, nothing drawn),
disagree (drawn contradicts the reading), parked (no bake stage reads the field), n/a (nothing to draw).

Checks the files cannot answer today, said once here: landform_groups membership (P3, not baked), mouth_seats and sites.py
culture (feat/224, not landed), water.json (not in the tree: the water check reads readings_water and the edges' banks),
the lc-2 `notice` row (no lc-2 run yet: the notice is the record's best-scored item).
"""
import json
import os
import re

from bake.room_rules.wall_kits import people_kit
from bake.shared.words import home_named

DIRS = {'n': 'north', 'e': 'east', 's': 'south', 'w': 'west'}
NAME_DIR = {v: k for k, v in DIRS.items()}
CONF = {'stated': 0.9, 'implied': 0.7, 'context': 0.5, 'guess': 0.3, 'lore': 0.5, 'flag': 0.85, 'hand': 1.0}

# Props the bake draws as one stand-in whatever the room's words say (props_bake.py re-kinds a notice to sign_trade, a species
# to the kit tree, ...): drawn, but generic. Evidence "[rr-7: X]" names the kind the prop was re-kinded to.
STANDINS = {'sign_trade', 'tree', 'bush', 'ruins', 'rubble'}
# The read words each drawn kind really covers, besides its own name and the registry's aliases that resolve to it
# (data/props/registry.json: jetty -> landing): synonyms and compounds the registry leaves out. A prop drawn for a row whose
# words name none of them is a stand-in ("kilns" drawn as pottery), state generic, the card says "as pottery". A word also
# counts when it ends in a covered word of four letters or more (armchair, bookshelf); plurals are folded.
COVERS = {'chair': ('armchair', 'stool', 'seat', 'throne'), 'shelf': ('bookcase', 'rack', 'shelving', 'cupboard', 'closet', 'showcase'),
          'rug': ('carpet', 'mat', 'carpeting'), 'lamp': ('lantern', 'lanthorn', 'torch', 'sconce'), 'counter': ('bar', 'desk', 'stall'),
          'table': ('desk', 'tabletop'), 'wall_painting': ('picture', 'painting', 'mural', 'portrait', 'scene', 'drawing', 'pictograph', 'image', 'gobelin'),
          'signpost': ('guidepost', 'fingerpost', 'waymarker'), 'notice': ('note', 'poster', 'bill', 'placard', 'plaque', 'board', 'sign'),
          'banner': ('tapestry', 'standard', 'flag', 'pennant', 'crest', 'shield'), 'statue': ('caryatid', 'sculpture', 'statuary', 'effigy', 'idol', 'carved'),
          'fountain': ('spring',), 'barrel': ('cask', 'keg', 'tun'), 'flowers': ('bloom', 'blossom', 'orchid', 'iris', 'petal', 'flower'),
          'herbs': ('clover', 'berry', 'plant'), 'crops': ('wheat', 'bean', 'oat', 'barley', 'grain', 'corn', 'cereal'),
          'cairn': ('pile', 'mound', 'stone', 'stack'), 'log': ('tree', 'trunk', 'timber'), 'fence_run': ('wall', 'dyke', 'dike', 'hedge'),
          'lumber': ('beam', 'wood', 'plank', 'timber'), 'bedroll': ('mat', 'pallet', 'bed', 'fur', 'pelt', 'skin'),
          'vine': ('leaf', 'leave', 'creeper', 'ivy'), 'hedge': ('hedgerow', 'thorn', 'holly'), 'reeds': ('stem', 'cattail', 'bullrush', 'rush'),
          'campfire': ('fireplace', 'fire', 'ember', 'firepit'), 'workbench': ('bench', 'bench'), 'bracken': ('frond', 'fern'),
          'stumps': ('stump', 'snag', 'trunk'), 'tent': ('shelter', 'hut', 'shack'), 'cobweb': ('web', 'silk', 'strand'),
          'palisade': ('stockade', 'pole'), 'hay': ('fodder', 'straw'), 'bones': ('carcass', 'skeleton', 'rib', 'skull')}
# What each kind's models are made of, for the kinds whose pieces have one material (data/props/rules.json: a landing is planks
# and a barrel). A row whose words name another material (MATERIAL_WORDS) is drawn by a stand-in: "rock jetty" laid as the plank
# landing is generic, the card says "as landing (wood)". A kind not listed here is not judged by its material.
MADE_OF = {'landing': {'wood'}, 'lumber': {'wood'}, 'log': {'wood'}, 'palisade': {'wood'}, 'workbench': {'wood'}, 'barrel': {'wood'},
           'cairn': {'stone'}}
# The read words that name a material, by the material they name.
MATERIAL_WORDS = {'rock': 'stone', 'stone': 'stone', 'marble': 'stone', 'granite': 'stone', 'flint': 'stone', 'boulder': 'stone',
                  'masonry': 'stone', 'brick': 'stone', 'wood': 'wood', 'wooden': 'wood', 'timber': 'wood', 'plank': 'wood', 'log': 'wood',
                  'oak': 'wood', 'pine': 'wood', 'iron': 'metal', 'steel': 'metal', 'bronze': 'metal', 'brass': 'metal', 'copper': 'metal',
                  'metal': 'metal', 'clay': 'clay', 'earthen': 'clay', 'ice': 'ice', 'bone': 'bone', 'glass': 'glass', 'crystal': 'glass'}
_REGISTRY = None
# Words a prop's look can carry that its kind alone loses (colour, emblem, state, make): not covered unless the drawn prop names them.
DETAIL = set(('black white red green blue grey gray golden gold silver brown yellow dragon eye spider skull carved broken '
              'rusty rusted burnt painted bushes bush moss ivy vines thorny hanging bloody').split())
SIZE_WORDS = {'huge', 'large', 'big', 'small', 'tall', 'great', 'little', 'tiny', 'enormous', 'gigantic', 'massive', 'immense', 'vast',
              'giant', 'colossal', 'towering', 'mighty', 'miniature'}
MATERIAL_SYN = {'roots': {'growth', 'roots'}, 'wood': {'wood', 'timber', 'living_wood'}, 'rock': {'rock', 'stone'},
                'stone': {'stone', 'rock'}, 'iron': {'iron', 'metal'}, 'metal': {'iron', 'metal'}}
CLIFF = {'sheer_cliff', 'cliff', 'rock_face', 'cliff_face', 'gorge', 'chasm', 'waterfall'}
SLOPE = {'steep_slope': 'T', 'slope': 'S', 'gentle_slope': 'S', 'scree': 'S'}
THING = {'boulder': 'boulder', 'boulders': 'boulder', 'boulder_field': 'boulder', 'cliff': 'cliff', 'sheer_cliff': 'cliff',
         'rock_face': 'cliff', 'cleft': 'bush', 'fence': 'fence', 'fenced': 'fence'}
PARKED_CATEGORIES = {'life': 'objects', 'senses': 'ambience', 'hazard': 'story', 'story': 'story', 'view': 'story', 'lore': 'story',
                     'forage': 'growth', 'position': 'land', 'sky_light': 'ambience', 'height': 'land'}
FEET = {'foot': 1, 'feet': 1, 'ft': 1}


def d(state, by='', value=None, census=None):
    """A drawn verdict; a disagree names its census category (`census`: disagree_census.json counts it under its value, "word→drawn")."""
    out = {'state': state, 'by': by, 'value': value}
    if census:
        out['census'] = census
    return out


# RC5 (fable-root-causes-2026-11-13): a row is drawn only where what is drawn AGREES with what the words say, not where something
# is drawn at all. The word class and the drawn class of each category; DISAGREE lists the pairs that contradict each other.
BLOCKED_CLASS = (('built', {'wall', 'walls', 'fence', 'fences', 'palisade', 'gate', 'door', 'building', 'buildings', 'house', 'stockade'}),
                 ('growth', {'forest', 'thorns', 'thorn', 'hedge', 'hedges', 'brush', 'bushes', 'bush', 'roots', 'trees', 'tree', 'thicket',
                             'vegetation', 'reeds', 'undergrowth', 'brambles', 'briars', 'branches', 'woods'}),
                 ('rock', {'cliff', 'chasm', 'rubble', 'rock', 'rocks', 'boulders', 'boulder', 'ravine', 'mountain', 'mountains', 'crag',
                           'scree', 'gorge', 'rockslide', 'stone', 'stones'}))
SOFT_WALLS = {'timber', 'wood', 'wooden', 'log', 'logs', 'earth', 'earthen', 'clay', 'mud', 'sod', 'turf', 'hide', 'hides', 'wattle',
              'thatch', 'canvas', 'leather', 'straw', 'living_wood', 'dirt'}
DOOR_NAMED = (('gate', {'gate', 'gates', 'wicket', 'fence', 'stile'}), ('door', {'door', 'doors', 'trapdoor', 'hatch'}))
STONE_LEAVES = {'slab', 'boulder', 'rock', 'rockdoor', 'stonedoor'}
ROCK_NAMES = {'rock', 'rocks', 'rocky', 'boulder', 'boulders', 'stone', 'stones', 'wall', 'slab', 'rubble', 'crack', 'crevice', 'debris'}
DISAGREE = {'blocked': {('growth', 'C'), ('growth', 'L'), ('built', 'C'), ('built', 'L')},
            'material': {('soft', 'kit')},
            'door': {(named, leaf) for named in ('gate', 'door') for leaf in STONE_LEAVES}}


ROCK_WALLS = re.compile(r'\b(?:(?:rock|rocky|gully|gorge|ravine|canyon|cliff)\s+walls?|walls?\s+(?:that\s+make\s+up\s+|of\s+)(?:the\s+)?(?:banks?|gorge|ravine|canyon|cliffs?|gully))\b')


def agree(category, word_class, drawn_class):
    """Whether what is drawn (`drawn_class`) agrees with what the words say (`word_class`) in `category` (DISAGREE)."""
    return (word_class, drawn_class) not in DISAGREE.get(category, ())


def word_class(classes, value):
    """The first class of `classes` ((name, words), ...) one of whose words `value` holds, else ''."""
    said = words(ROCK_WALLS.sub(' rock ', text(value).lower()))   # "rock walls", "gully wall", "walls of the banks" are rock, not built
    return next((name for name, ws in classes if said & ws), '')


def blocked_state(letter, value):
    """A `blocked` row against its side letter: rock drawn as a face, growth or a built thing drawn as a cliff disagrees (RC1)."""
    if letter not in ('C', 'L', 'T'):
        return d('missing', 'heights.json:sides', letter or None)
    cls = word_class(BLOCKED_CLASS, value)
    if not agree('blocked', cls, letter):
        return d('disagree', 'heights.json:sides', '%s→%s' % (cls, letter), 'blocked')
    return d('drawn', 'heights.json:sides', letter)


# Walls the room's own words say nobody cut (MaterialRule.UNCUT_SAID_WALLS, FIX.476): rock as found or stone laid rough, quoted from the
# room (`how` OWN_WORDS) in a description with no word of cutting (CUT_WORDS), wear no kit; a kit on their faces disagrees.
UNCUT_WALLS = {'living_rock', 'rough_stone'}
OWN_WORDS = {'stated', 'desc'}
CUT_WORDS = re.compile(r'\b(hewn|hewed|hew|cut|carved|carve|chisel\w*|worked|smooth\w*|dressed)\b', re.I)


def material_state(ctx, value, mat):
    """A `built.material` row against the wall kits laid on the room's faces: walls stated timber, earth or hide in a stone kit disagree
    (RC2), and so do walls the room's own words say are uncut rock or rough stone where nothing says cut (FIX.476)."""
    if not mat:
        return d('missing', 'readings_materials.json', None)
    soft = sorted(words(str(mat.get('walls') or '')) & SOFT_WALLS)   # the walls the reading states, not every material the row names
    kits = sorted({row['edge'].get('kit_a' if row['edge'].get('a') == ctx.id else 'kit_b', {}).get('kit') or '' for row in ctx.edge_rows} - {''})
    if soft and kits and not agree('material', 'soft', 'kit'):
        return d('disagree', 'edges.json.gz:kit', '%s→kit' % soft[0], 'material')
    walls = str(mat.get('walls') or '')
    if walls in UNCUT_WALLS and kits and str((mat.get('how') or {}).get('walls') or '') in OWN_WORDS \
            and not CUT_WORDS.search(getattr(ctx, 'desc', '')) and not agree('material', 'soft', 'kit'):
        return d('disagree', 'edges.json.gz:kit', '%s→kit' % walls, 'material')
    return d('drawn', 'readings_materials.json:materials', mat)


def cave_state(ctx):
    """A natural cave the map calls INDOORS (readings_materials.natural_cave(), FIX.482) against the kit families laid on the room's
    faces: a face of worked stone (a building's dressed wall) disagrees, 'cave→built'."""
    fams = {(row['edge'].get('kit_a' if str(row['edge'].get('a')) == ctx.id else 'kit_b') or {}).get('family') for row in ctx.edge_rows} - {None, ''}
    # A place reading that quotes its walls hewn (readings_places.json `masonry: hewn`, pr-1) is the room's words saying cut: no disagree.
    hewn = str((ctx.overlay('places') or ctx.overlay('places_over') or {}).get('masonry') or '') == 'hewn'
    if 'worked' in fams and not hewn:
        return d('disagree', 'edges.json.gz:kit', 'cave→built', 'place')
    return d('drawn', 'edges.json.gz:kit', sorted(fams)[0] if fams else None)


def text(value):
    """A short string of a reading value."""
    if isinstance(value, dict):
        return ' '.join(str(v) for v in value.values())
    if isinstance(value, list):
        return ' '.join(text(v) for v in value)
    return str(value)


def sizes(*parts):
    """The size words (gigantic, tiny ...) the reading's strings carry, sorted."""
    return sorted(words(list(parts)) & SIZE_WORDS)


def words(s):
    return set(re.findall(r'[a-z]+', text(s).lower()))


def height_units(phrase):
    """A quoted height in the world's units (0.3 a foot), or None where it is only a word ("near-vertical", "high")."""
    s = (phrase or '').lower()
    match = re.search(r'(\d+)\s*(?:hundred)?\s*(feet|foot|ft)', s)
    if match:
        n = float(match.group(1))
        return n * (100 if 'hundred' in s[match.start():match.end()] else 1) * 0.3
    if 'hundred' in s and re.search(r'feet|foot', s):
        return (300 if 'several' in s else 100) * 0.3
    if 'thousand' in s and re.search(r'feet|foot', s):
        return 1000 * 0.3
    return None


def kit_laid(ctx, built_by):
    """What the bake laid for a provenance.built_by row naming `built_by` ("dwarven", "mannish_bree"): the wall kits on the room's
    faces (the edge table's `kit_a`/`kit_b`, which WallKitRule.kit_for() decided) that are that people's, as "a, b"; "" where the
    faces carry none of them (the plain kit); None where the room has no faces with kit facts (the caller falls back).
    A people's kits are the ones named for it (dwarven_ruined is dwarven, elven_house elven) and the ones that stand in for them in a
    place (wall_kits.json `places`: rivendell_house is elven); a people with no kit has none."""
    stem = (built_by.split() or [''])[0].split('_')[0]
    known, kits = False, set()
    for row in ctx.edge_rows:
        edge = row['edge']
        face = edge.get('kit_a' if edge.get('a') == ctx.id else 'kit_b')
        if isinstance(face, dict):
            known = True
            if face.get('kit'):
                kits.add(face['kit'])
    if not known:
        return None
    mine = sorted(k for k in kits if stem and (people_kit(k) + '_').startswith(stem + '_'))
    return ', '.join(mine)


class Ctx:
    """One room and the sources it is joined to."""

    def __init__(self, src, rid, key):
        self.src, self.id, self.key = src, str(rid), key
        self.heights = src.heights.get(self.id) or {}
        self.sides = self.heights.get('sides') or ''
        self.side_facts = self.heights.get('side_facts') or {}
        self.faces = self.heights.get('faces') or ''
        self.props = (src.props.get(key) or {}).get('baked_props') or []
        self.features = src.features_by_id.get(self.id) or []
        self.edge_rows = src.edges_by_room.get(self.id) or []
        self.desc = str(((getattr(src, 'mm', None) or {}).get(rid) or {}).get('desc') or '')

    def letter(self, side):
        """heights.json `sides` letter of a side name (north..west); '' where the room has no row."""
        k = NAME_DIR.get(side)
        return self.sides['nesw'.index(k)] if k and len(self.sides) == 4 else ''

    def walked(self, side):
        """Whether the room has a walked exit that way: an edge on that side whose end at this room is an exit (the exits decide passage)."""
        want = {'n': 'north', 'e': 'east', 's': 'south', 'w': 'west'}.get(NAME_DIR.get(side), side)
        for row in self.edge_rows:
            edge = row['edge']
            end = 'a' if str(edge.get('a')) == self.id and edge.get('dir_a') == want else 'b' if str(edge.get('b')) == self.id and edge.get('dir_b') == want else ''
            if end and edge.get('exit_' + end):
                return True
        return False

    def face(self, side):
        """The `faces` family letter of a side (R rock, C clay, ...), '' where none."""
        k = NAME_DIR.get(side)
        m = re.search(k + r'([A-Z])\d', self.faces) if k else None
        return m.group(1) if m else ''

    def land_face(self, side):
        """(points of 5 that step, the largest steep part) of the final land across a side (north..west, or a letter), None where the
        land does not hold the room or the sources have no measurement (room_record.land_faces())."""
        faces = getattr(self.src, 'land_faces', None)
        return faces.get((self.id, NAME_DIR.get(side, side))) if faces is not None else None

    def land_floors(self):
        """(the room's floor, [floors of the rooms beside it on the land]), None where unknown."""
        floors = (getattr(self.src, 'beside_floors', None) or {}).get(self.id)
        own = self.heights.get('floor')
        return (float(own), floors) if floors and own is not None else None

    def overlay(self, layer):
        return (self.src.layers.get(layer) or {}).get(self.key)

    def prop_for(self, quote):
        """The baked prop whose evidence quotes this reading row, or None."""
        if not quote:
            return None
        for p in self.props:
            if '"%s"' % quote in (p.get('evidence') or ''):
                return p
        return None

    def prop_for_row(self, category, field):
        for p in self.props:
            if 'row:%s.%s' % (category, field) in (p.get('evidence') or ''):
                return p
        return None


def covered(prop, detail):
    """Whether the drawn prop carries a look word of the reading."""
    have = words([prop.get('prop'), prop.get('material'), prop.get('state'), prop.get('variant'), prop.get('look')])
    return detail <= have


def standin_of(prop):
    evidence = prop.get('evidence') or ''
    match = re.search(r'\[rr-7: (\w+)\]', evidence)
    return match.group(1) if match and match.group(1) in STANDINS else ''


def registry_words():
    """{drawn kind: the words naming it}: the kind, and every registry alias that resolves to it (jetty -> landing)."""
    global _REGISTRY
    if _REGISTRY is None:
        found = {}
        try:
            with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'data', 'props', 'registry.json'), encoding='utf-8') as handle:
                kinds = json.load(handle)['kinds']
        except (OSError, ValueError, KeyError):
            kinds = {}
        for name, row in kinds.items():
            target, hops = row, 0
            while target.get('decision') == 'alias' and hops < 5:
                target, hops = kinds.get(target.get('to'), {}), hops + 1
            if target.get('decision') == 'draw' and target.get('kind'):
                found.setdefault(target['kind'], set()).add(name)
        for kind, extra in COVERS.items():
            found.setdefault(kind, set()).update(extra)
        _REGISTRY = found
    return _REGISTRY


def singular(word):
    if word.endswith('ies') and len(word) > 4:
        return word[:-3] + 'y'
    if word.endswith('ves') and len(word) > 4:
        return word[:-3] + 'f'
    if word.endswith('es') and word[:-2].endswith(('ch', 'sh', 'x', 's')):
        return word[:-2]
    return word[:-1] if word.endswith('s') and not word.endswith('ss') else word


def covers(base, what):
    """Whether the drawn kind `base` stands for what the row's `what` words name, not a stand-in for another thing."""
    named = {base, base.replace('_', ' ')} | registry_words().get(base, set())
    named = {singular(w) for n in named for w in re.findall(r'[a-z]+', n.lower())} | {n.lower() for n in named}
    seen = {singular(w) for w in re.findall(r'[a-z]+', text(what).lower())}
    return any(w in named or any(w.endswith(n) and len(n) >= 4 for n in named) for w in seen)


def prop_state(ctx, prop, what, said=False):
    """The state of a drawn prop against the row's `what` words: drawn; generic where the kind lost a look word, or stands
    in for another thing (the value's `as` says the kind). `said`: the row is a reader's props row, whose words name the thing;
    a feature row's value is classified by the bake itself, so its kind is not second-guessed."""
    base = (prop.get('prop') or '').split('@')[0]
    wanted = (words(what) & DETAIL)
    by = 'props.json.gz:baked_props'
    if standin_of(prop) or (base in STANDINS and not (words(what) <= {base} | SIZE_WORDS)):
        return d('generic', by, base)
    if said and what and words(what) - {'a', 'an', 'the'} and not covers(base, what) and not (words(what) <= {base} | SIZE_WORDS):
        return dict(d('generic', by, base), **{'as': base})
    named = {MATERIAL_WORDS[w] for w in (singular(x) for x in words(what)) if w in MATERIAL_WORDS} if said and what else set()
    if named and base in MADE_OF and not (named & MADE_OF[base]):
        return dict(d('generic', by, base), **{'as': '%s (%s)' % (base, '/'.join(sorted(MADE_OF[base])))})
    if wanted and not covered(prop, wanted):
        return d('generic', by, base)
    return d('drawn', by, base)


def bridge_drawn(ctx):
    """A bridge drawn for the room outside props.json: the hand layer's bridge:<kind>@<side> add, else the bridge catalogue
    (data/props/bridges.json, the deck's kind and where it stands); None where neither."""
    layer = ctx.overlay('readings') or {}
    for add in layer.get('add') or []:
        if str(add).startswith('bridge'):
            return d('drawn', 'readings.json:add', add)
    bridges = getattr(ctx.src, 'bridges', None) or {}
    row = bridges.get(ctx.key)
    if row:
        return d('drawn', 'bridges.json', row.get('model') or row.get('today') or row.get('kind'))
    # the bridge over the room (Under the Last Bridge 5774: "bridge of worn stone blocks"), which the deck of the room its way
    # up leads to draws (one owner per bridge, FIX.491)
    room = (getattr(ctx.src, 'mm', None) or {}).get(int(ctx.id)) if str(ctx.id).isdigit() else None
    keys = getattr(ctx.src, 'keys', None) or {}
    for up in ((room or {}).get('exs') or {}).get('u') or []:
        over = bridges.get(keys.get(up))
        if over:
            return d('drawn', 'bridges.json:over', '%s over (%s)' % (over.get('model') or over.get('today') or over.get('kind'), over.get('map_id')))
    return None


BRIDGE_SOURCES = ('bridges.json', 'bridges.json:over', 'readings.json:add')


def water_under_bridge(ctx):
    """The river the bake drew under a bridge deck of the room (heights.json `fixed`: kind bridge with a river room), or None."""
    fixed = (getattr(ctx.src, 'bridge_water', None) or {}).get(ctx.id)
    return d('drawn', 'heights.json:fixed', fixed.get('river')) if fixed else None


def feature_for(ctx, kinds, side=None):
    for f in ctx.features:
        if f.get('kind') in kinds and (side is None or f.get('side') in (side, 'here')):
            return f
    return None


# FIX.498: a mob (a wolf, a fox, roots that ensnare travellers) is dynamic: the mob layer shows it from the game, the bake draws no look for
# it, so it is never missing. A props row is a mob where the reading's own life rows (mobs_seen, animals, people) name it, or quote the same
# words for a row of a living kind (a sleeping fox for the fox; never the burrow beside the rabbit), or its quote opens
# a mob's room line in the mob database (data/mobs/mobs.json `room`). A name alone is not enough (a mob named "tree" is no tree's proof).
LIFE_FIELDS = ('mobs_seen', 'animals', 'people')
MOB_QUOTE_MIN = 10
LIVING_KINDS = ('animal', 'person')
REMAINS = re.compile(r'\b(?:corpses?|carcass(?:es)?|remains|skeletons?)\b')


def mob_text(s):
    return re.sub(r'[^a-z ]+', '', str(s or '').lower()).strip()


def life_names(reading):
    """{name: the quotes} of the rr-6 reading's own life rows (mob_text() each); a row's value is one name or a list of {who}."""
    out = {}
    for f in (reading or {}).get('features') or []:
        if len(f) > 2 and f[0] == 'life' and f[1] in LIFE_FIELDS:
            quote = mob_text(f[4]) if len(f) > 4 else ''
            if isinstance(f[2], str):
                alive = [] if REMAINS.search(mob_text(f[2])) else [f[2]]
            else:
                alive = [x.get('who') for x in f[2] if isinstance(x, dict)]
            for who in alive:
                if who:
                    out.setdefault(mob_text(who), set()).add(quote)
    return out


def mob_line(lines, quote):
    """Whether `quote` opens one of the sorted mob room `lines` (mob_text() each)."""
    import bisect
    q = mob_text(quote)
    if len(q) < MOB_QUOTE_MIN or not lines:
        return False
    i = bisect.bisect_left(lines, q)
    return i < len(lines) and lines[i].startswith(q)


def is_mob(ctx, row):
    """Whether an rr-6 props row is a mob (the reading's life rows state it, or it quotes a mob's room line)."""
    life = getattr(ctx, 'life', None) or {}
    if mob_text(row.get('what')) in life:
        return True
    quote, kind = mob_text(row.get('e')), mob_text(row.get('kind'))
    said = [name for name, quotes in life.items() if quote and quote in quotes and not REMAINS.search(name)]
    if any(kind in LIVING_KINDS or kind in name.split() for name in said):
        return True
    return mob_line(getattr(getattr(ctx, 'src', None), 'mob_lines', None), row.get('e'))


def object_row(ctx, row):
    """rr-6 props row {kind, what, where, e}: the baked prop quoting it; else a mob is the mob layer's (n/a); else a compiled sides feature
    of the kind; else missing."""
    prop = ctx.prop_for(row.get('e'))
    if prop:
        return 'objects', prop_state(ctx, prop, row.get('what'), said=True)
    if is_mob(ctx, row):
        return 'objects', d('n/a', 'mobs.json', 'mob: the mob layer shows it')
    kind = row.get('kind') or ''
    if kind == 'bridge' or 'bridge' in words(row.get('what')):
        found = bridge_drawn(ctx)
        if found:
            return 'objects', found
    if THING.get(kind) in ('boulder', 'cliff'):
        want = {'boulder': ('boulder_field', 'boulders', 'boulder'), 'cliff': ('cliff',)}[THING[kind]]
        found = feature_for(ctx, want)
        if found:
            return 'objects', d('drawn', 'features.json.gz:features', found['kind'])
    return 'objects', d('missing', 'props.json.gz:baked_props', None)


def side_row(ctx, row):
    """sd-2 sides row {side, kind, where, height, rock}: the sides letter and face the bake wrote for that side."""
    kind, side = row['kind'], row['side']
    if row.get('where') != 'here':
        return 'sides', d('n/a', 'heights.json:sides', 'not on this room: %s' % row.get('where'))
    letter, face = ctx.letter(side), ctx.face(side)
    if not letter:
        return 'sides', d('missing', 'heights.json:sides', 'no height row')
    want = 'C' if kind in CLIFF else SLOPE.get(kind)
    if want is None:
        return 'sides', d('n/a', 'heights.json:sides', 'kind %s has no letter' % kind)
    ok = letter == want or (want == 'T' and letter == 'C') or (want == 'S' and letter in 'ST')
    if not ok and letter in 'ST' and (want == 'C' or want == 'T') and ctx.walked(side):
        # a side with a walked exit agrees at S or T: the exit passes, so it is never drawn C (exits decide passage, readings the look);
        # the card says the cliff stands in as the slope drawn, never that a cliff is drawn (FIX.499)
        return 'sides', standin(d('generic', 'heights.json:sides', letter), SLOPE_WORD[letter]) if want == 'C' else d('drawn', 'heights.json:sides', letter)
    if not ok and kind == 'scree' and letter == 'C' and NAME_DIR.get(side, '') in (ctx.heights.get('canyon_walls') or ''):
        ok = True   # a canyon-walled side the words call scree keeps its wall and gets the scree at its foot (bake/side_pieces/canyon_dress.py; the user, 2026-11-13)
    if not ok:
        return 'sides', d('disagree', 'heights.json:sides', '%s→%s' % (kind, letter), 'sides')
    if letter == 'C' and want == 'C':
        drawn = cliff_face(ctx, side)
        if drawn:
            return 'sides', drawn
    return 'sides', d('drawn', 'heights.json:sides', '%s%s' % (letter, ('/' + face) if face else ''))


# FIX.499: a C letter is the bake's closed side, not a face: the bake keeps C where the words name a cliff even where the final land does
# not step (bake/side_plan/closed_sides.py "cliff_words", a water room's own closed side), so the card's "cliff north" stood on flat land. A cliff
# counts drawn only where the land steps across the side (bake/closed_sides.face(): over LAND_STEP at CLIFF_POINTS of 5 points, the
# client's rule); a face at fewer points is a low face standing in for it; none is missing.
CLIFF_POINTS = 4
SLOPE_WORD = {'S': 'slope', 'T': 'steep slope', 'C': 'cliff', 'L': 'climb', 'F': 'flat'}


def standin(verdict, kind):
    """A generic verdict that says what stands in for the read thing (the card: "cliff north as steep slope")."""
    verdict['as'] = kind
    return verdict


def cliff_face(ctx, side):
    """The verdict of a cliff side whose letter is C, from the final land's face across it; None where the land is not measured."""
    land = ctx.land_face(side) if hasattr(ctx, 'land_face') else None
    if land is None:
        return None
    points, part = land
    if points >= CLIFF_POINTS:
        return d('drawn', 'height_fine.bin:face', 'C, face %g u' % round(part, 1))
    if points:
        return standin(d('generic', 'height_fine.bin:face', 'C, face at %d of 5 points' % points), 'low face')
    return d('missing', 'height_fine.bin:face', 'C, flat land (step %g u)' % round(part, 1))


# Landforms whose look is the land's own shape (FIX.499: "where is the HILL the room name states"): a cliff foot or top needs a face on
# some side, a summit stands above every room beside it on the land, a hollow below every one. RISE_EPS: floors closer than this are level.
FACE_FORMS = {'cliff_foot', 'cliff_top', 'cliff_face'}
TOP_FORMS = {'summit', 'crest', 'hillock', 'knoll', 'mound', 'rise', 'peak'}
LOW_FORMS = {'hollow', 'pit', 'sunken'}
RISE_EPS = 0.25


def landform_state(ctx, form):
    """The land's verdict on a landform or elevation word the land itself draws, None where the land does not decide it (or is not measured)."""
    if form in FACE_FORMS:
        faces = [ctx.land_face(s) for s in DIRS.values()] if hasattr(ctx, 'land_face') else []
        if not faces or None in faces:
            return None
        best = max(points for points, _part in faces)
        if best >= CLIFF_POINTS:
            return d('drawn', 'height_fine.bin:face', ctx.sides)
        if best:
            return standin(d('generic', 'height_fine.bin:face', 'face at %d of 5 points: sides %s' % (best, ctx.sides)), 'low face')
        return d('missing', 'height_fine.bin:face', 'no face: sides %s' % ctx.sides)
    if form in TOP_FORMS or form in LOW_FORMS:
        floors = ctx.land_floors() if hasattr(ctx, 'land_floors') else None
        if not floors:
            return None
        own, beside = floors
        up = form in TOP_FORMS
        bad = [f for f in beside if (f > own - RISE_EPS if up else f < own + RISE_EPS)]
        if bad:
            return d('missing', 'heights.json:floor', '%s %d of %d beside: sides %s' % ('not above' if up else 'not below', len(bad), len(beside), ctx.sides))
        return d('drawn', 'heights.json:floor', ctx.sides)
    return None


def height_item(ctx, row):
    """The quoted height of a cliff against the drawn height (side_facts): off by more than 2x is a disagree."""
    quoted = height_units(row.get('height'))
    fact = ctx.side_facts.get(NAME_DIR.get(row['side'], ''))
    if quoted is None or not fact:
        return None
    drawn = float(fact[1])
    if quoted > 2 * drawn or drawn > 2 * quoted:
        return d('disagree', 'heights.json:side_facts', '%g u drawn, %g u quoted' % (drawn, quoted), 'height:quoted→drawn over 2x')
    return d('drawn', 'heights.json:side_facts', '%g u' % drawn)


def exit_door(ctx, direction, door):
    look, material = door.get('look') or '', door.get('material') or ''
    edge = ctx.src.doors.get('%s:%s' % (ctx.id, direction))
    if not edge:
        return d('missing', 'edges.json.gz:doors', None)
    # (a door its own name or the reading calls stone or rock, "rocks", "a stone slab among the boulders", is that)
    named = '' if words(' '.join([str(edge.get('named') or ''), look, material])) & ROCK_NAMES else word_class(DOOR_NAMED, ' '.join([look, str(edge.get('read') or ''), str(edge.get('named') or '')]))
    leaf = next((x for x in (edge.get('leaf'), edge.get('found_leaf')) if x in STONE_LEAVES), edge.get('leaf'))
    if named and not agree('door', named, leaf):   # a gate or door the words name, drawn as a slab or a rock (RC3)
        return d('disagree', 'edges.json.gz:doors', '%s→%s' % (named, leaf), 'door')
    if edge.get('walled'):   # a kit wall draws its own door (rule 11-05): no material comparison
        return d('drawn', 'edges.json.gz:doors', edge.get('read') or edge.get('leaf'))
    got = {edge.get('material'), edge.get('found_material'), edge.get('family'), edge.get('look')}
    if material and not (MATERIAL_SYN.get(material, {material}) & got) and edge.get('look') in ('', 'plain', None):
        return d('generic', 'edges.json.gz:doors', edge.get('leaf'))
    return d('drawn', 'edges.json.gz:doors', edge.get('leaf'))


def exit_field(ctx, direction, field, value):
    if field == 'door':
        return 'entrances', exit_door(ctx, direction, value if isinstance(value, dict) else {})
    if field == 'kind':
        way = [e for e in ctx.edge_rows if e['dir'] == direction]
        kind = value if isinstance(value, str) else text(value)
        if kind in ('door', 'gate'):
            return 'entrances', d('n/a', 'edges.json.gz:doors', 'carried by the door item')
        hit = any(e['edge'].get('way_kind') and e['edge'].get('way_kind') != 'open' for e in way)
        return 'entrances', d('drawn' if hit else 'n/a', 'edges.json.gz:edges', way[0]['edge'].get('way_kind') if way else None)
    if field == 'seen':
        doorway = next((e['edge']['doorway'] for e in ctx.edge_rows if e['dir'] == direction and e['edge'].get('doorway')), None)
        if doorway and home_named(text(value)):
            return 'land', d('drawn', 'edges.json.gz:doorway', doorway.get('file'))
        if direction in NAME_DIR:
            ok = ctx.letter(direction) not in ('', 'F')
            return 'land', d('drawn' if ok else 'missing', 'heights.json:sides', ctx.letter(direction))
        real = feature_for(ctx, ('cliff', 'ridge', 'slope', 'outcrop', 'ledge'))
        # A climb way is drawn by the CLIMB flag alone (features source `exit`): what the reading SEES from it is not.
        if real and real.get('source') in ('sides', 'reading'):
            return 'land', d('drawn', 'features.json.gz:features', real['kind'])
        return 'land', d('missing', 'features.json.gz:features', 'the climb way is drawn, the seen face is not')
    return 'entrances', d('parked', '', None)
