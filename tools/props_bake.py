#!/usr/bin/env python3
"""The props bake (FEAT.126 stage 2): every room's props decided once, from the whole reading, into data/overlays/props.json.gz.

Written from the earlier readings props tool (Y.4), which only added a slice beside the word rules. This one decides, and the
decisions it used to hold in lists (ALIAS, BOUNDARY, CREATURE, RACKS, leads_somewhere) are the registry's now
(data/props/registry.json, tools/props_registry.py): a kind's row says whether it is drawn (and by which builder),
aliased, another system's, the crowd's, loose, left out for a reason, or waits for the reread.

Per room (every room of the release map has an entry, an empty list included: "absent" means only "a room the bake never
saw", and such a room gets NO props until the next bake, FEAT.126 Q3 -- the client has no word rules of its own):
  1. what the reading names wins: its props, its prop-naming feature rows (`row:<category>.<sub>`) and its exit kinds
     (`exit:<kind>`: an archway or doorway exit is the side's opening). Each carries the reading's count, place and a
     first pass of material, make, size and state from its words (the reread, stage 4, fills the rest);
  2. what the word rules (RoomProps.derive(), run by `tools/bake_props.gd --dump`) name that the reading does not is kept
     as `origin: words` only where the registry row of the kind says `words_fill: true` (none does: Q1 answered "reading
     only + features"); a room no reading covers gets no props (Q3);
     where both name a kind the words' record rides on the reading's item as `also`. FEAT.126 Q1 is open: the switch
     is that registry field, and the report counts the word-filled items per kind;
  2b. the game's own flags (MMapper mob and load flags: the shops, inns, guilds, stables, mail, clocks, herbs) add the
     furniture set the registry's `flag_sets` gives the flag, `origin: flag` with the flag as its provenance (the
     user, 2026-10-31: "use flags for shops, herbs and similar to add furniture"); the reading wins (no kind it already
     placed), a room under a roof (or a city's) takes the set's `indoor` list and any other its `outdoor` list, a slot
     of alternatives is chosen by a hash of the room's key (stable variety), and a hand layer still owns its room;
  3. a doorway kind resolves ONCE, on one side, as the side's opening (never a loose prop); one a door draws on its side
     is the door's;
  4. max_props counts what is left, the reading's items first (an opening is a side's, not counted).
Every reading prop, row and exit ends in exactly one OUTCOME from a closed set (`drawn:<builder>` or `decided:<why>`);
an outcome outside the set, or a kind with no registry row, stops the bake (non-zero exit).

The props reread (stage 4b, data/props/readings_rr7.jsonl.gz) decides each reading prop, row and catch-all it answered:
its kind and verdict (tools/props_amounts.py reread_decision), its closed fields ride on the item (with_reread). What it
did not answer keeps Y.4b's guard (`decided:unverified`) and the catch-alls' `decided:reread`.

  tools/props_bake.sh [--report=DIR]                       the whole run: the word dump, then this tool
  python3 tools/props_bake.py --dump=<dump.json> [--map=...] [--out=data/overlays/props.json.gz] [--report=DIR] [--dry-run]

The layer is NOT loaded by the client yet (stage 3). Its header holds a digest of every input (`inputs`).
"""
import argparse
import collections
import hashlib
import json
import os
import re
import sys

sys.path[:0] = [os.path.dirname(os.path.dirname(os.path.abspath(__file__))), os.path.dirname(os.path.abspath(__file__))]  # the project (the package bake), then tools/
from bake import room_reading as rr  # noqa: E402
from bake import sky as room_sky  # noqa: E402
import props_flag_sets as pfs  # noqa: E402
from props_amounts import AMOUNT_RANK, amount_word, load_rr7, merge_count, with_amount  # noqa: E402,F401
from props_amounts import REREAD_TALLIES, reread_decision, with_reread  # noqa: E402
from props_fields import MAKES, MATERIALS, SIZES, STATES, closed_fields, item_fields  # noqa: E402,F401
from bake import overlay_layer  # noqa: E402
import props_registry as pr  # noqa: E402
from props_drawn import drawn_building  # noqa: E402
import props_contents as pc  # noqa: E402
from props_files import load_dump, write_gz  # noqa: E402,F401
from props_where import CORNER, SIDE, SIDES4, UNSAID, WAY_ONLY_KINDS, hang, norm, where_of  # noqa: E402,F401
from props_looks import corpse_look, y13_look  # noqa: E402,F401
from props_water import BANKED_TERRAIN, UNDER_WATER_TERRAIN, WATER_GUARD  # noqa: E402
from bake import count_bands, paths as store_paths, town_houses, vocab  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'props.json.gz')   # gzipped: 12 MB as text, 1.8 MB packed (the stage-3 client reads gz)
RULES = pr.RULES
REGIONS = os.path.join(rr.ROOT, 'data', 'overlays', 'regions.json')
WORD_RULE_INPUTS = ('data/props/rules.json', 'data/vocab/room_words.json', 'data/props/amount_words.json')
# The shipped hand layers over the props (MapOverlay.DEFAULTS): the bake only reports what a hand entry overrides.
HAND_LAYERS = ('readings.json', 'layout_hand.json', 'relief_climbs.json', 'relief_scale.json')
TOOL = 'reading'

# --- The closed set of outcomes ----------------------------------------------------------------------------------------
DRAWN = tuple('drawn:' + b for b in pr.BUILDERS)
DECIDED_WHY = ('crowd', 'loose', 'system', 'skip', 'reread', 'none',  # the registry's decisions
               'unverified',      # Y.4b's guard dropped it and the reread did not answer it (Q2)
               'mismap',          # the reread's verdict: the room's words do not support the reader's kind
               'unquoted',        # the quote is not in the room's words
               'span',            # a bridge: the hand's survey
               'hand',            # a hand layer owns the room's props, `add` or the kind
               'placement',       # cannot stand here (a nest aloft, a pool in water, a tall kind under a roof, frontage not beside)
               'merged',          # the kind is already in the room from something that outranks it: it rides on that item
               'doorway_elsewhere',  # the side's door or opening draws it
               'over_limit',      # past max_props
               'unregistered')    # no row in the registry yet: drawn nothing, counted (FEAT.358, data/count_bands.json registry_kinds)
OUTCOMES = frozenset(DRAWN + tuple('decided:' + w for w in DECIDED_WHY))


class BakeError(Exception):
    """A kind with no registry row, or an outcome outside the closed set: the bake stops."""


def outcome(name):
    if name not in OUTCOMES:
        raise BakeError('outcome %r is not one of the declared outcomes' % name)
    return name


# Every kind is named by the room's own words (Y.4b, the user on the captures: a skull on a branch read as a signpost, a
# mailbox as a chest): within NEAR characters of the reader's quote the words say the kind or a close synonym, matched at a
# word's start (`ruin`: ruined, ruins); a kind without an entry is named by its own name or a registry alias onto it.
NEAR = 100
NAMES = {
    'ruins': r'ruin|crumbl|collapsed|foundations|remains',
    'graves': r'grave|tomb|barrow|burial|headstone|cemetery|graveyard',
    'sarcophagus': r'sarcophag|coffin|tomb|bier',
    'statue': r'statue|monument|figure|effigy|carving|carved|sculpt|idol|bust',
    'standing_stone': r'menhir|monolith|megalith|obelisk|standing stones?\b|(?:great|huge|big|tall|large|upright|ancient|'
                      r'lone|enormous|massive) (?:grey |gray |white |black )?(?:block of |slab of )?stones?\b|stone (?:pillar|monument)',
    'windmill': r'windmill|mill',
    'watermill': r'mill|water ?wheel',
    'fountain': r'fountain', 'well': r'well\b|wells\b',
    'altar': r'altar|shrine', 'throne': r'throne',
    'smithy': r'forge|smith|anvil', 'camp': r'camp|tent',
    'tent': r'tent|pavilion',
    'cage': r'cage',
    'hanged': r'hang|hung|gallows|noose|gibbet',
    'rubble': r'rubble|debris|scree|rocks?\b|stones?\b|boulders?\b|crumbl|collapsed|shattered|broken|fallen|shards?\b|gravel',
    'boulder': r'boulder|rocks?\b|stones?\b|crag|outcrop|slab',
    'log': r'logs?\b|trunks?\b|(?:fallen|dead|collapsed|felled|toppled) trees?\b|timber|deadwood',
    'bush': r'bush|shrub|brush|thicket|undergrowth|scrub|bramble|briar|gorse|broom\b|thorn|holly|juniper|heather',
    'cobweb': r'cobweb|webs?\b|webbing|gossamer', 'stumps': r'stumps?\b',
    'shelf': r'shel(?:f|ves)|bookcase|bookshel|racks?\b|cupboard|cabinet|ledges?\b|niches?\b',
    'stone_blocks': r'blocks?\b|slabs?\b|hewn|masonry|ashlar|stonework|dressed stone|cut stone',
    'column': r'columns?\b|pillars?\b|pilaster|colonnade',
    'fence_run': r'fenc|rails?\b|railing|paling|picket', 'lamp': r'lamps?\b|lantern',
    'wall_painting': r'painting|painted|tapestr|mural|fresco|pictures?\b|portrait|hangings?\b',
    'campfire': r'fires?\b|campfire|embers|ashes|fire ?pit|coals?\b|smoulder|smolder',
    'tree': r'trees?\b|oaks?\b|ash\b|ash trees?|elms?\b|beech|pines?\b|birch|willow|firs?\b|yews?\b|maple|holly|alder|'
            r'rowan|chestnut|poplar|cedar|spruce|larch|sapling|mallorn|linden|hawthorn|orchard',
    'signpost': r'signpost|sign ?posts?\b|signs?\b|posts?\b|milestone|waymark|marker|pointing',
    'vine': r'vines?\b|ivy|creeper|climbing',
    'crops': r'crops?\b|fields?\b|barley|wheat|corn\b|oats?\b|rye\b|grain|vegetable|cabbage|turnip|potato|beans?\b|'
             r'peas?\b|carrot|pipe ?weed|tobacco|harvest|planted|plant|furrow|garden|hops\b|rows?\b|tilled|ploughed|'
             r'plowed|farm|sown|leaf|pumpkin|squash|onion|leek',
    'spring': r'springs?\b|fountain|wells?\b|trickl|bubbl|seeps?\b|seeping|welling|gush|spout|source\b|emerg',
    'workbench': r'workbench|benche?s?\b|tables?\b|work ?table|trestle|counter',
    'bed': r'beds?\b|cots?\b|bunks?\b|pallet|mattress|bedstead|cradle',
    'portcullis': r'portcullis|gates?\b|grates?\b|grill|bars\b|gateway',
    'banner': r'banners?\b|pennants?\b|flags?\b|standards?\b|pennons?\b|streamers?\b|ensign',
    'bones': r'bones?\b|skelet|skull|remains|carcass|corpse',
    'rug': r'rugs?\b|carpet|mats?\b|hides?\b|furs?\b|skins?\b|pelts?\b',
    'lumber': r'lumber|timber|planks?\b|wood|boards?\b|beams?\b|firewood|kindling|logs?\b',
    'hearth': r'hearth|fireplace|fires?\b|chimney|grate|stove|ashes',
    'table': r'tables?\b|desks?\b|trestle',
    'flowers': r'flower|blossom|bloom|daisy|daisies|roses?\b|lil(?:y|ies)|violet|tulip|popp(?:y|ies)|primrose|bluebell|'
               r'buttercup|clover|lavender|petal|marigold|daffodil|heather|garden|asphodel|elanor|niphredil|foxglove|'
               r'honeysuckle|dandelion|blooming|flowering|forget me not',
    'archway': r'arch|vault',
    'boat': r'boats?\b|canoe|raft|skiff|barge|ships?\b|vessel|dinghy|rowboat|ferry|punt',
    'hay': r'hay|straw|bales?\b|fodder|thatch',
    'pottery': r'pots?\b|pottery|jars?\b|jugs?\b|vases?\b|urns?\b|crock|amphora|bowls?\b|ceramic|clay|earthenware|'
               r'pitcher|vessel|flagon|ewer',
    'pot': r'pots?\b|kettle|cauldron|pans?\b|cooking|stewpot',
    'notice': r'notices?\b|signs?\b|board|posters?\b|placard|plaque|inscri|scrolls?\b|parchment|writing|written|letters',
    'reeds': r'reeds?\b|rush|bulrush|cattail|sedge',
    'bedroll': r'bedroll|blanket|sleeping|bedding|pallet|furs?\b|hides?\b|straw|mats?\b',
    'chest': r'chests?\b|trunks?\b|coffer|strongbox|box\b|boxes\b|casket',
    'chair': r'chairs?\b|seats?\b|stools?\b|throne|armchair',
    'candle_stand': r'candle|candelabr|taper',
    'crate': r'crates?\b|box\b|boxes\b|packing|cases?\b',
    'cairn': r'cairn|(?:pile|heap|mound|stack)s? of (?:\w+ )?stones?\b|stones? (?:piled|heaped|stacked)|piled stones',
    'stalagmites': r'stalagm|stalact|dripstone|formation',
    'ladder': r'ladder|rungs?\b',
    'herbs': r'herb|thyme|sage\b|mint\b|rosemary|parsley|basil|athelas|kingsfoil|camomile|chamomile|oregano|dill\b|'
             r'fennel|tarragon|lovage|aromatic|fragran',
    'hedge': r'hedge',
    'palisade': r'palisade|stockade|stakes?\b|fenc|wooden wall|barricade',
    'wagon': r'wagon|waggon|carts?\b|carriage|wain',
    'bracken': r'bracken|ferns?\b',
    'stall': r'stalls?\b|booths?\b|stands?\b|market|counter|wares',
    'crystals': r'crystal|gems?\b|gemstone|quartz|mineral|glitter|sparkl|glint',
    'anvil': r'anvil',
    'bench': r'benche?s?\b|pews?\b|seats?\b',
    'torch': r'torch|sconce',
    'lilies': r'lil(?:y|ies)|lotus',
    'counter': r'counter|bar\b|desk|stalls?\b',
    'drying_herbs': r'herb|drying|dried|bundles?\b',
    'mine_cart': r'carts?\b|wagon|trolley|minecart|tubs?\b',
    'mushrooms': r'mushroom|fung|toadstool',
    'barrel': r'barrels?\b|casks?\b|kegs?\b|vats?\b|tuns?\b|hogshead',
    'target': r'targets?\b|butts?\b|archery|bullseye',
    'bread_oven': r'ovens?\b|bake|bakin|kiln',
    'cart': r'carts?\b|wagon|wheelbarrow|barrow',
    'trough': r'trough|manger',
    'millstone': r'millstone|grindstone|quern|mill',
    'fish_rack': r'racks?\b|fish|drying|nets?\b',
    'lectern': r'lectern|podium|pulpit|book ?stand',
    'cauldron': r'cauldron|kettle|pots?\b',
    'clothesline': r'clothesline|clothes|washing|laundry|line\b|lines\b',
    'clock': r'clock|sundial|hourglass',
    'urn': r'urns?\b|vases?\b|jars?\b|amphora',
    'flag': r'flags?\b|banners?\b|pennants?\b|standards?\b',
    'ford': r'ford|crossing|shallows|stepping',
    'weapon_rack': r'racks?\b|weapons|spears|swords|arms\b|armou?r',
    'scarecrow': r'scarecrow',
    'pews': r'pews?\b|benche?s?\b',
    'bunk': r'bunks?\b|beds?\b',
    'shield': r'shields?\b',
    # Y.13's kinds.
    'bones': r'bones?\b|skulls?|skeletons?|remains|ribs?\b|ribcage',
    'corpse': r'corpses?\b|carcass|bod(?:y|ies)\b|cadaver|carrion|remains|skeletons?\b',
    'nest': r'nests?\b|eyrie|aerie|twigs',
    'pool': r'pools?\b|ponds?\b|puddles?\b|tarn\b|basin|water ?hole|watering hole',
    'roots': r'roots?\b',
    'rope': r'ropes?\b|cords?\b|noose|hawser|cordage',
    'stove': r'stoves?\b',
    'lever': r'levers?\b',
    'shackles': r'shackle|chains?\b|manacle|fetter|irons\b',
    'hut': r'huts?\b|hovels?\b|shacks?\b|sheds?\b|cabins?\b|cottages?\b|shant(?:y|ies)\b|lean ?tos?\b|shelters?\b|'
           r'lodges?\b|refuge\b|bunkers?\b|stonehuts?\b|dwellings?\b|(?:small|smallish|little|tiny|wooden|old|crude|'
           r'dark|stone|round) (?:\w+ )?(?:building|structure|house)s?\b',
    'barn': r'barns?\b|byres?\b|granar(?:y|ies)\b|hayloft',
    'stable': r'stables?\b|stalls?\b',
    'house': r'houses?\b|cottages?\b|farm(?:house|stead)?s?\b|homesteads?\b|buildings?\b|structures?\b|'
             r'dwellings?\b|way station',
}
def named(kind, near):
    """Whether the words `near` (norm()ed) name the kind, at a word's start."""
    return re.search(r'\b(?:%s)' % names_kind(kind), near) is not None


# Y.13's huts seen beside a room (the user, 2026-10-04: "huts seen beside a room become frontage pieces along its side
# (culture by region, no mannish huts in elven places)"). A `hut` stands against the side the words name, its back to
# that side and its front to the room (place `wall` in data/props/rules.json), a prop keeping its evidence like every other.
HOUSE_KINDS = {'house', 'houses', 'building', 'buildings', 'farmhouse', 'structure', 'dwelling'}
HUT_WORDS = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|cabins?|cottages?|shant(?:y|ies)|lean-?tos?|shelters?|'
                       r'lodges?|refuge|bunkers?)\b')
# A room an exit leads to that is the hut itself: named for it ("An Old Mountain Hut", "Inside the Shed", "Smuggler's
# Hovel"), not for something by it ("Field at a Hut", "Path to the Shack").
HUT_ROOM = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|toolshed|cabins?|cottages?|shant(?:y|ies)|lean-?to|'
                      r'shelters?|lodges?|refuge|bunkers?|stonehut|house|home|homestead|farmhouse|quarters|retreat)\b')
# The same, a hut by name alone (no "Inside ...", house, home or quarters), for a hut room near the room.
HUT_NAMED = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|toolshed|cabins?|cottages?|shant(?:y|ies)|lean-?to|'
                       r'shelters?|lodges?|refuge|stonehut)\b')
BY_THE_HUT = re.compile(r'\b(?:at|by|before|outside|near|behind|beside|front|to|along|path|trail|field|road|lane|'
                        r'track|yard|garden)\b')
# Seen far off, not beside the room: the frontage is for what stands at the room's side.
FAR = re.compile(r'\b(?:far|distance|distant|horizon|afar|faraway|far-off|across the (?:river|valley|plain|plains|lake|'
                 r'water|stream))\b')
RUINED = re.compile(r'\b(?:ruin\w*|collaps\w*|roofless|burn(?:ed|t)|blackened|decay\w*|rott\w*|dilapidated|derelict|'
                    r'tumbled|caved)\b')
ELVEN_REGIONS = ('grey_havens', 'rivendell', 'lorien', 'valinor')
ELVEN_WORDS = re.compile(r'\b(?:elf|elves|elven|elvish|eldar|silvan|noldor|sindar)\b')
# A region's people where the reading names no builder; anywhere else Men's (mannish).
REGION_CULTURE = {'shire': 'shire', 'dunland': 'dunlending', 'goblin_caves': 'orcish', 'dol_guldur': 'orcish',
                  'moria': 'orcish'}
# The reading's `provenance.built_by` -> the hut's culture (None: an elven structure, never drawn).
BUILDER_CULTURE = {'mannish': 'mannish', 'mannish_bree': 'mannish', 'mannish_beorning': 'mannish',
                   'mannish_rohirrim': 'mannish', 'numenorean': 'mannish', 'dunedain': 'mannish',
                   'arnorian': 'mannish', 'gondorian': 'mannish', 'mannish_dunlending': 'dunlending',
                   'dwarven': 'dwarven', 'orcish': 'orcish', 'trollish': 'orcish', 'hobbit': 'shire',
                   'elven': None, 'elven_noldor': None, 'elven_sindar': None, 'elven_silvan': None, 'silvan': None}
# A people's kind of hut: the appearances of data/props/rules.json `hut` (ObjectDwellings.build_hut()).
HUT_LOOK = {'mannish': 'timber', 'dunlending': 'round', 'dwarven': 'stone', 'orcish': 'lean_to', 'shire': 'shire'}
STONE_WORDS = re.compile(r'\b(?:stones?|stone-built|stonework|rock)\b')
LEAN_WORDS = re.compile(r'\b(?:lean-?tos?|of (?:branches|sticks|boughs|hides|skins))\b')
# Several huts seen (a village's, a hold's): one of them a room leaves the others to be drawn.
SEVERAL = re.compile(r'\b(?:huts|hovels|shacks|sheds|cabins|cottages|shanties|houses|dwellings|buildings|structures|barns|stables|'
                     r'bunkers|lean-?tos)\b')
ON_WATER = {'UNDERWATER', 'WATER', 'RAPIDS'}   # the water question (room.water, its own row after FIX.800 step 5)
SIDE_EXIT = vocab.letters(4)
# The places (data/props/rules.json `place`) of a landmark: a thing standing in a room, one a room (`max` 1), that the words of the
# room beside it may see through the way (Baker.seen_beyond(); FIX.465). Walls, edges and corners run on through rooms.
LANDMARK_PLACES = ('middle', 'quadrant')
EXIT_WORD = vocab.names()


# Package 5's frontage kinds (frontage()): the words that name a room as the barn, the stable or the house itself,
# (loose, strict) as HUT_ROOM and HUT_NAMED for the hut.
FRONTAGE_KINDS = ('hut', 'barn', 'stable', 'house')
BARN_ROOM = re.compile(r'\b(?:barns?|byres?|hayloft|haylofts|granar(?:y|ies))\b')
STABLE_ROOM = re.compile(r'\b(?:stables?|stalls?)\b')
HOUSE_NAMED = re.compile(r'\b(?:houses?|cottages?|farmhouses?|homesteads?|farmstead)\b')
ROOM_WORDS = {'hut': (HUT_ROOM, HUT_NAMED), 'barn': (BARN_ROOM, BARN_ROOM), 'stable': (STABLE_ROOM, STABLE_ROOM),
              'house': (HUT_ROOM, HOUSE_NAMED)}


def hut_room(name, strict=False, kind='hut'):
    """Whether a room named `name` is a hut itself (an exit leading into the hut), not a place by one. `strict`: named
    a hut (HUT_NAMED), not only "Inside ..." or a house, a home or quarters. `kind`: the barn, the stable or the house
    of package 5's frontage instead (ROOM_WORDS)."""
    name = str(name or '').lower()
    if name.startswith('inside ') and not strict:
        return True
    found = list(ROOM_WORDS[kind][1 if strict else 0].finditer(name))
    return bool(found) and not BY_THE_HUT.search(name[:found[-1].start()])


def builders(reading):
    """The reading's `provenance.built_by` rows as (who, what, basis)."""
    for row in reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 4 and row[0] == 'provenance' and row[1] == 'built_by':
            value = row[2]
            who = value.get('who') if isinstance(value, dict) else value
            what = value.get('what') if isinstance(value, dict) else ''
            yield str(who or ''), str(what or '').lower(), str(row[3])


def hut_culture(reading, region):
    """(culture, why) of a hut beside a room: the builder the reading names for the hut (on any basis, a guess
    included), else for the room as a whole (not on a guess), else the region's people. culture None: an elven
    structure (never drawn). Hobbit work is the Shire's look only in the Shire (hobbit-holes and their kind belong to
    the Shire only); elsewhere it is drawn as Men's."""
    rows = [r for r in builders(reading) if r[0] in BUILDER_CULTURE]
    for who, what, basis in [r for r in rows if HUT_WORDS.search(r[1])] + \
            [r for r in rows if not r[1] and r[2] in ('stated', 'implied', 'lore', 'context')]:
        culture = BUILDER_CULTURE[who]
        if culture == 'shire' and region != 'shire':
            return 'mannish', 'built by hobbits (%s) outside the Shire: drawn as Men\'s' % basis
        if region == 'shire' and culture not in ('shire', None):
            # The Shire's dwellings are its own (hobbit-holes and the Shire's buildings), whoever the words say built them.
            return 'shire', 'in the Shire (the words: built by %s, %s)' % (who, basis)
        return culture, 'built by %s (%s)' % (who, basis)
    return REGION_CULTURE.get(region, 'mannish'), 'the region\'s people (%s)' % (region or 'no region')


# MMapper's grid: north is +y, east +x (an exit north leads to y + 1).
STEP = {'north': (0, 1), 'east': (1, 0), 'south': (0, -1), 'west': (-1, 0)}
NEAR_STEPS = 3
NEAR_CELLS = 3


def hut_nearby(room, sides, cells, mm, kind='hut'):
    """The name of a room that is a hut itself (hut_room()) near the room, or '' for none: within NEAR_STEPS steps by
    the ways out, or in the cells beyond `sides` (NEAR_CELLS out, two either side; all round when no side is named) a
    storey up or down included. That hut is a room, drawn as a building in its own cell already, and the words of the
    rooms round it see it (the Flimsy Hut from Field at a Hut, Abandoned Field, Windswept Valley and Bushy Valley; the
    hut of End of the Path from five Rocky Paths), so a hut drawn here too would stand twice."""
    seen, frontier = {id(room)}, [room]
    for _ in range(NEAR_STEPS):
        nxt = []
        for here in frontier:
            for d, targets in (here.get('exs') or {}).items():
                for t in targets:
                    there = mm.get(t)
                    if there is None or id(there) in seen:
                        continue
                    if hut_room(there.get('name', ''), True, kind) or drawn_building(there, kind):
                        return there.get('name') or '(unnamed)'
                    seen.add(id(there))
                    nxt.append(there)
        frontier = nxt
    at = room.get('at')
    if not at or not cells:
        return ''
    x, y, z = at
    spots = set()
    if sides:
        dx, dy = (sum(STEP[s][0] for s in sides), sum(STEP[s][1] for s in sides))
        for out in range(1, NEAR_CELLS + 1):
            for lateral in range(-2, 3):
                spots.add((x + dx * out + (dy != 0) * lateral, y + dy * out + (dx != 0) * lateral))
    else:
        spots = {(x + a, y + b) for a in range(-2, 3) for b in range(-2, 3) if a or b}
    for spot in sorted(spots):
        for storey in (z, z - 1, z + 1):
            for name in cells.get(spot + (storey,), ()):
                if hut_room(name, True, kind):
                    return name
    return ''


def hut_look(culture, said):
    """The hut's appearance (data/props/rules.json `hut`): its people's kind of hut -- Men's timber, the Dunlendings'
    round hide-roofed one, the dwarves' squat stone one, the orcs' lean-to, the Shire's shed -- unless the words say
    what it is made of (stone, or branches and hides), and `_ruined` where they say it is falling down."""
    look = HUT_LOOK[culture]
    if culture == 'mannish' and STONE_WORDS.search(said):
        look = 'stone'
    elif culture in ('mannish', 'dunlending') and LEAN_WORDS.search(said):
        look = 'lean_to'
    return look + ('_ruined' if RUINED.search(said) and look != 'lean_to' else '')


# A Man's house in good repair: one of the Meshy mannish cottages (data/props/rules.json `house` timber looks), the
# same at a place every time, by a hash of its overlay key (the user: variety stable per place; a hand entry wins).
# Not the moss cottage, kept for real named places (the user, 2026-10-10).
HOUSE_TIMBER = ('timber', 'timber_cozy')
# A house in the Shire: a hobbit-hole (data/props/rules.json `house` shire looks, the Shire's hobbit-house models), one
# of the two holes by the same hash, or the Shire's low stone house under turf where the words say stone or brick; never
# the small whitewashed cottage that read as a Man's cottage in the Shire's fields (the user, 2026-11-01).
HOUSE_SHIRE = ('shire', 'shire_hole')
# A frontage in a city (bake/town_houses.py, FEAT.116, ADR 0128): every kind (a house, a hut, a barn, a stable) is the city's town house at the
# town's scale (data/props/rules.json `town_<people>` looks: town_houses.TOWN_HOUSES), never a cottage.
TOWN_LOOK = 'town_%s'


def stable_pick(looks, key):
    """One of `looks` by a hash of `key`: the same at a place every time."""
    return looks[int(hashlib.md5(str(key).encode()).hexdigest(), 16) % len(looks)]


def frontage_look(kind, culture, said, key=''):
    """A frontage's appearance (data/props/rules.json): the hut's by hut_look(); a barn or a stable timber, stone where
    the words say stone or the dwarves built it; a house its people's: in the Shire a hobbit-hole (one of HOUSE_SHIRE by
    a hash of `key`, `shire_stone` where the words say stone or brick), stone for the dwarves or where the words say
    stone or brick, else timber (a house of Men one of HOUSE_TIMBER by a hash of `key`, the Dunlendings' `dunland`); `_ruined` where the words say
    it is falling down."""
    if kind == 'hut':
        return hut_look(culture, said)
    stone = bool(STONE_WORDS.search(said) or re.search(r'\bbrick', said)) or culture == 'dwarven'
    if kind == 'house' and culture == 'shire':
        if RUINED.search(said):
            return 'shire_ruined'
        return 'shire_stone' if stone else stable_pick(HOUSE_SHIRE, key)
    look = 'stone' if stone else 'timber'
    if RUINED.search(said):
        return look + '_ruined'
    if kind == 'house' and look == 'timber':   # a Dunlending house is their longhouse, never Bree's cottage (the user, 2026-11-07)
        look = 'dunland' if culture == 'dunlending' else stable_pick(HOUSE_TIMBER, key)
    return look


def city_house(mm, rid):
    """(area, people) of room `rid` where it is a city's (bake/town_houses.cities(), FEAT.116, ADR 0128), else None; the map's cities once per map."""
    if rid is None:
        return None
    if _CITIES.get('map') is not mm:
        _CITIES.update(map=mm, rooms=town_houses.cities(mm))
    return _CITIES['rooms'].get(rid)


_CITIES = {}


def hut_frontage(p, room, mm, reading, region, cells=None, kind='hut', key='', rid=None):
    """Where and how a hut the reading sees beside the room stands: {'look', 'side', 'how', 'culture', 'why'}, or
    {'skip': reason}. Only a hut seen beside the room: not one that is the room, nor the room an exit leads to, nor a
    hut room near it (hut_nearby()), nor one far off, nor in a room indoors, on the water or in a street (TownKit's
    frontage builds along a street); none in an elven region (the user: no mannish huts in elven places). Where the
    words see several huts (a village's, a hold's), one of them being a room does not make the others rooms. The side is
    the one the reading's `where` (or its quote) names; unnamed, the first side with no way out (north, east, south,
    west), else the first whose way out leads to no hut, the hut standing beside that way."""
    terrain = room.get('terrain', '')
    if room_sky.covered(room_sky.of_room(room)) or terrain in ON_WATER:
        return {'skip': 'a room indoors, underground or on the water (%s): the hut is the room or one beyond it' % terrain}
    if terrain == 'CITY':
        return {'skip': "a street (CITY): TownKit's frontage builds along its sides"}
    if hut_room(room.get('name', ''), True, kind) or drawn_building(room, kind):
        return {'skip': 'the room is the %s itself (%s)' % (kind, room.get('name', ''))}
    said = ' '.join(str(p.get(f, '')) for f in ('what', 'where', 'e')).lower()
    if region in ELVEN_REGIONS:
        elven = ELVEN_WORDS.search(said) or any(BUILDER_CULTURE.get(w, '') is None for w, _, _ in builders(reading))
        return {'skip': 'an elven region (%s): no mannish huts in elven places%s' % (
            region, '; the words describe an elven structure' if elven else '')}
    city = city_house(mm, rid)
    if city is not None and town_houses.town_house(city[1]) is None:      # ADR 0128: never a cottage in a city to cover a gap
        return {'skip': 'a room of the city of %s: no cottage in a city, and no town house of its people yet (%s, docs/model-requests.md)' % (
            city[0], town_houses.MODEL_GAPS.get(city[1], city[1]))}
    culture, why = hut_culture(reading, region)
    if culture is None and city is None:
        return {'skip': 'the words describe an elven structure (%s)' % why}
    if FAR.search(said):
        return {'skip': 'seen far off, not beside the room'}
    several = bool(SEVERAL.search(said))
    exits = {d: [mm[t].get('name', '') for t in ts if t in mm] for d, ts in (room.get('exs') or {}).items()
             if 'NO_EXIT' not in (room.get('xf') or {}).get(d, ())}
    suffix, how = where_of(p.get('where', ''), False)
    if not suffix:
        suffix, how2 = where_of(p.get('e', ''), False)
        how = how2 if suffix else how
    named = [s for s in SIDE_EXIT if s in suffix] if suffix else []
    for d, names in sorted(exits.items()):
        if ((named and EXIT_WORD.get(d) in named) or (not named and not several)) and any(hut_room(n, False, kind) for n in names):
            return {'skip': 'the %s is the room the %s exit leads to (%s)' % (
                kind, EXIT_WORD.get(d, d), next(n for n in names if hut_room(n, False, kind)))}
    nearby = '' if several else hut_nearby(room, named, cells, mm, kind)
    if nearby:
        return {'skip': 'the %s is a room near this one (%s)' % (kind, nearby)}
    if not suffix:
        free = [s for s in SIDE_EXIT if not exits.get(SIDE_EXIT[s])]
        beside = [s for s in SIDE_EXIT if not any(hut_room(n, False, kind) for n in exits.get(SIDE_EXIT[s], ()))]
        if free:
            suffix, how = free[0], 'unnamed: the first side with no way out'
        elif beside:
            suffix, how = beside[0], 'unnamed: beside the way out on the first side whose way leads to no hut'
        else:
            return {'skip': 'no side named, and every way out leads to a hut'}
    look = TOWN_LOOK % city[1] if city is not None else frontage_look(kind, culture, said, key)     # a city's: its town house at the town's scale, whatever the words call it
    return {'look': look, 'side': suffix, 'how': how, 'culture': culture if city is None else city[1],
            'why': why + (('; several huts' if kind == 'hut' else '; several') if several else ''), 'several': several and city is None,
            'one': city is not None}     # a city's town house stands alone on its side, at the town's scale (FEAT.116)


def frontage(p, room, mm, reading, region, cells=None, kind='hut', key='', rid=None):
    """Package 5's name for hut_frontage(): a hut, a barn, a stable or a house seen beside the room."""
    return hut_frontage(p, room, mm, reading, region, cells, kind, key, rid)



def hand_rooms(paths):
    """Overlay key -> {'add': layer, 'props': layer, 'suppress': set} from the shipped hand layers' rooms."""
    out = {}
    for path in paths:
        if not os.path.exists(path):
            continue
        rooms = json.load(open(path, encoding='utf-8')).get('rooms', {})
        for key, entry in (rooms.items() if isinstance(rooms, dict) else ()):
            if not isinstance(entry, dict):
                continue
            seen = out.setdefault(key, {'suppress': set()})
            for field in ('add', 'props'):
                if entry.get(field):
                    seen[field] = os.path.basename(path)
            seen['suppress'].update(str(s) for s in entry.get('suppress') or [])
            # A hand that roofs the room (Map Editing's A1 town roofs in readings.json: "roofed and indoors").
            if entry.get('environment') == 'interior' or entry.get('sky') in ('roofed', 'underground'):
                seen['roofed'] = os.path.basename(path)
    return out


def kind_of(name):
    return str(name).split('@')[0].split(':')[0]


# A tree stands taller than a room's roof: in a room the map types INDOORS, TUNNEL or CAVERN, drawn under a lid or rock, it
# pokes through (buildings_smoke: Apple's Orchard, 113315, an orchard MMapper types INDOORS). Until such a room's sky is
# its reading's (TODO Y.8, A3: INDOORS-typed open places), its trees wait. The same where a hand layer roofs the room
# (environment interior or a roofed sky, Map Editing's A1 town roofs): A Cluttered Observatory (1704, the Grey Havens),
# a CITY room under a glass ceiling with "a sturdy young tree" on an earthen platform, put its tree 0.81 into the lid of
# its tower (building 1649, buildings_smoke, 2026-10-04).
UNDER_A_ROOF_NOT = {'tree'}




# A rack is the rack of what the reading says it holds (Y.13): the registry's row for `rack` lists the kinds.
RACK_WORDS = {'bow_rack': re.compile(r'\b(?:bows?|quivers?|arrows?)\b'),
              'weapon_rack': re.compile(r'\b(?:weapons?|arms|armou?r|spears?|swords?|axes?|polearms?|pikes?|halberds?|'
                                        r'maces?|blades?|shields?|backswords?|shortswords?|longspears?)\b'),
              'tool_rack': re.compile(r'\btools?\b|\b(?:shovels?|rakes?|saws?|hammers?|picks?)\b')}


def code_files(root=None):
    """The props bake's own code (tools/props_bake.py and every tools/props_*.py it imports, followed through their imports), as
    repo paths: an input of the layer as the data is (inputs_digest()), so a change of the bake's rules alone makes the layer stale
    and the package bakes it again (tools/land_package.sh 5b, land.sh). Read from the files' import lines, never from sys.modules
    (a test run imports more). FIX.465: a rule added to the bake alone never reached the shipped layer."""
    root = root or rr.ROOT
    found, todo = set(), ['props_bake']
    while todo:
        name = todo.pop()
        rel = os.path.join('tools', name + '.py')
        if name in found or not os.path.exists(os.path.join(root, rel)):
            continue
        found.add(name)
        with open(os.path.join(root, rel), encoding='utf-8') as f:
            todo.extend(re.findall(r'^\s*(?:from|import)\s+(props_\w+)', f.read(), re.M))
    return sorted(os.path.join('tools', n + '.py') for n in found)


def inputs_digest(map_path, readings_dir=None, root=None):
    """The header's digest of every input: {'digest', 'files': {name: sha256}} over the readings, the reread (once it
    exists), the registry, the word rules' inputs, the regions, the hand layers, the bake's own code (code_files()) and the map."""
    root = root or rr.ROOT
    readings_dir = readings_dir or rr.READINGS
    files = {}

    def add(name, path):
        h = hashlib.sha256()
        with open(path, 'rb') as f:
            for chunk in iter(lambda: f.read(1 << 20), b''):
                h.update(chunk)
        files[name] = h.hexdigest()
    for base, _, names in sorted(os.walk(readings_dir)):
        for n in sorted(names):
            if n.endswith(('.jsonl.gz', '.json', '.jsonl')):
                add(os.path.relpath(os.path.join(base, n), root), os.path.join(base, n))
    for rel in ('data/props/registry.json', 'data/props/readings_rr7.jsonl.gz', 'data/overlays/regions.json') + \
            WORD_RULE_INPUTS + pc.INPUTS + tuple('data/overlays/' + n for n in HAND_LAYERS):
        if os.path.exists(os.path.join(root, rel)):
            add(rel, os.path.join(root, rel))
    for rel in code_files(root):
        add(rel, os.path.join(root, rel))
    if map_path and os.path.exists(map_path):
        add('map:' + os.path.basename(map_path), map_path)
    total = hashlib.sha256(json.dumps(files, sort_keys=True).encode()).hexdigest()
    return {'digest': total, 'files': files}


def aliases_of(reg):
    """{client kind: [the words that alias onto it]} from the registry's alias rows, for the guard's patterns."""
    out = collections.defaultdict(list)
    for key, row in reg.items():
        if row.get('decision') == 'alias' and ':' not in key:
            end = pr.final(reg, key)
            for k in pr.drawn_kinds(end) if end else ():
                out[k].append(key.replace('_', ' '))
    return out


def tops_of(reg):
    """The client kinds a thing can stand on: the registry's draw rows marked `top` (a table, a cart, a counter, a chest)."""
    return {row.get('kind') or key for key, row in reg.items() if row.get('decision') == 'draw' and row.get('top')}


ON = re.compile(r'^(?:on top of|on|upon|atop)\b(.*)$')
ON_PHRASE_END = re.compile(r'\b(?:before|behind|beside|by|near|next|at|in|of|with|and|or|under|against|along|to)\b|[,;.]')


def stand_on(items, tops, aliases=None):
    """FIX.786 (the user, 2026-12-02, at 116785 Abandoned Mining Tunnel: "I do not see a lamp"; its words: "on the cart, there is a
    hooded brass lantern"): an item whose reading's `where` puts it on a thing with a top (tops_of()) that the same room holds stands
    on it, `on` that item's name (MapProps stands it on its host's top: neither arranged along the walls nor hung). The host is the
    thing the words' first phrase after "on" names ("on the wall before the bookshelves" names the wall, no host); a thing that has a
    top itself (furniture) stands on the floor; an item is never its own host."""
    for it in items:
        said = ON.match(norm(str(it.get('where', '') or '')))
        if not said or kind_of(it['prop']) in tops:
            continue
        phrase = ON_PHRASE_END.split(said.group(1), 1)[0]
        hosts = [h for h in items if h is not it and kind_of(h['prop']) in tops and named(kind_of(h['prop']), phrase, aliases)]
        # Two kinds whose words both name it (a desk: the counter's and the table's): the one the registry itself names so, its own
        # name or an alias row onto it, else the first in the room's order.
        own = [h for h in hosts if re.search(r'\b(?:%s)s?\b' % '|'.join(re.escape(w) for w in
                                                                  [kind_of(h['prop']).replace('_', ' ')] + list((aliases or {}).get(kind_of(h['prop']), ()))), phrase)]
        if hosts:
            it['on'] = (own or hosts)[0]['prop']
    return items


def names_kind(kind, aliases=None):
    """The pattern of the words that name `kind`: NAMES, or the kind's own name and the reader's words the registry
    aliases onto it."""
    if kind in NAMES:
        return NAMES[kind]
    words = [kind.replace('_', ' ')] + list((aliases or {}).get(kind, ()))
    return '|'.join(re.escape(w) for w in sorted(set(words), key=len, reverse=True))


def named(kind, near, aliases=None):
    """Whether the words `near` (norm()ed) name the kind, at a word's start."""
    return re.search(r'\b(?:%s)' % names_kind(kind, aliases), near) is not None


def item_name(kind, look, suffix):
    return kind + (':' + look if look else '') + ('@' + suffix if suffix else '')


def counted(entry, prop):
    """The entry with the reading's count and place where it gave them (`n`, `where`: FIX.119), which the client's
    arrangement reads (PropArrangement) instead of reading the room's words again."""
    n = prop.get('n')
    if isinstance(n, (int, float)) and not isinstance(n, bool) and 1 <= n <= 99:
        entry['n'] = int(n)
    where = str(prop.get('where', '') or '').strip()
    if where:
        entry['where'] = where
    if AMOUNT_RANK.get(prop.get('amount'), 0) > 0:
        entry['amount'] = prop['amount']
    return entry


class Room:
    """One room's bake: the items so far and one record per reading prop, row and exit (its outcome, set once)."""

    def __init__(self):
        self.items = []
        self.records = []      # [category, registry key, outcome]
        self.kinds = {}        # record index -> the client kind it stood for (the diff report's reasons)
        self.dropped = []      # (kind, why) of the word records not kept

    def record(self, category, key, name):
        self.records.append([category, key, outcome(name)])
        return len(self.records) - 1

    def find_said(self, kind, quote):   # the item of `kind` with no side the same words (`quote`) already made, or None
        return next((it for it in self.items if quote and kind_of(it['prop']) == kind and '@' not in it['prop'] and any(
            '"%s"' % quote in e for e in [it.get('evidence', '')] + it.get('also', []))), None)

    def find(self, kind, side=None):
        return next((it for it in self.items if kind_of(it['prop']) == kind
                     and (side is None or it['prop'].split('@')[-1] == side)), None)


def row_value(f):
    v = f[2]
    return ' '.join(str(x) for x in (v.values() if isinstance(v, dict) else v if isinstance(v, list) else [v]))


class Baker:
    """The bake over one map: the registry, the rules, the hand layers, the regions, and the tallies of the report."""

    def __init__(self, mm, keys, readings, reg, rules, hand=None, regions=None, sets=None, rr7=None, contents=None):
        self.mm, self.keys, self.readings, self.reg, self.rules = mm, keys, readings, reg, rules
        self.contents = contents or {'lines': {}, 'kinds': {}}   # load_contents(): the fixture lines and the nouns' kinds (fill_contents)
        self.contents_filled = collections.Counter()
        self.rr7 = rr7 or {}     # load_rr7(): the props reread, which decides what it answered (stage 4b)
        self.reread = collections.defaultdict(collections.Counter)   # reread_decision()'s tallies
        self.sets = {k: v for k, v in (sets or {}).items() if not k.startswith('_')}
        self.flag_items = collections.Counter()      # (flag, kind) -> items the flag sets added
        self.flag_rooms = collections.Counter()      # flag -> rooms that got at least one item of its set
        self.flag_skipped = collections.Counter()    # (flag, why) -> set items not added
        self.hand, self.regions = hand or {}, regions or {}
        self.aliases = aliases_of(reg)
        self.tops = tops_of(reg)
        self.kinds = rules['kinds']
        self.on_land = {k for k, v in self.kinds.items() if v.get('on_land')}   # the water guard's kinds
        self.water_guard = {name: collections.Counter() for name in WATER_GUARD}
        self.max_props = int(rules['limits']['max_props'])
        self.cells = collections.defaultdict(list)
        for room in mm.values():
            if room.get('at'):
                self.cells[tuple(room['at'])].append(room.get('name', ''))
        self.outcomes = {c: collections.Counter() for c in ('prop', 'row', 'exit')}
        self.by_kind = collections.defaultdict(collections.Counter)   # registry key -> outcome -> count
        self.unregistered = collections.Counter()    # reading kinds with no registry row -> records (a counting check: unregistered())
        self.words = {'filled': collections.Counter(), 'unread': collections.Counter(),
                      'dropped': collections.Counter(), 'also': collections.Counter(),
                      'rekinded': collections.Counter()}
        self.huts = {'written': [], 'skipped': []}
        self.no_gateway = []   # way-only kinds (a portcullis) that hang in no gateway: gateway()
        self.beyond = []       # things the words see through a way, standing in the room it leads to: seen_beyond()
        self.where_how = collections.Counter()
        self.skipped_guard = collections.Counter()
        self.items_by = collections.Counter()

    # -- the registry ------------------------------------------------------------------------------------------------
    def row_of(self, key):
        row = self.reg.get(key)
        if row is None:
            raise BakeError('kind %r has no row in data/props/registry.json: decide it there' % key)
        end = pr.final(self.reg, key)
        if end is None:
            raise BakeError('registry row %r is an alias that ends in no row' % key)
        return end

    def pick_kind(self, key, end, text):
        """The client kind a drawable row stands for: its `kind`, or of its `kinds` the one the words name (a rack by
        what it holds, undergrowth by its value); '' when none is named."""
        kinds = pr.drawn_kinds(end)
        if len(kinds) == 1:
            kind = kinds[0]
        else:
            text = norm(text)
            kind = next((k for k in kinds if (RACK_WORDS[k].search(text) if k in RACK_WORDS else named(k, text, self.aliases))), '')
        if kind == 'house' and key in HOUSE_KINDS and 'hut' in self.kinds and HUT_WORDS.search(text.lower()):
            kind = 'hut'
        return kind

    # -- one room ----------------------------------------------------------------------------------------------------
    def room(self, key, i, dump):
        """(entry, Room) for the room `key` (MMapper id i); `dump` is the word dump's entry for it ({} when missing)."""
        r = Room()
        reading = self.readings.get(key)
        room = self.mm[i]
        seen = self.hand.get(key, {})
        ctx = {'key': key, 'i': i, 'room': room, 'reading': reading or {}, 'seen': seen, 'dump': dump,
               'doors': set(dump.get('doors', ())), 'open': set(dump.get('open', ())), 'r': r,
               'words': norm(room.get('desc', '') + ' ' + room.get('contents', '')),
               'word_sides': {w['kind']: w['side'] for w in dump.get('words', ()) if w.get('side')},
               'doorway_tally': any(k.startswith('doorway:') and not k.endswith('on its side') for k in dump.get('tally', {}))}
        if reading:
            said = self.rr7.get(key, {})
            for n, p in enumerate(reading.get('props') or []):
                if isinstance(p, dict):
                    self.one(ctx, 'prop', pr.norm(p.get('kind', '')), with_reread(p, said.get('p%d' % n)))
            for f_i, f in enumerate(reading.get('features') or []):
                if len(f) > 1 and (f[0] in pr.ROW_CATEGORIES or (f[0], f[1]) in pr.EXTRA_ROWS):
                    value = row_value(f)
                    quote = str(f[4]) if len(f) > 4 else ''
                    self.one(ctx, 'row', 'row:%s.%s' % (f[0], f[1]), with_reread({'kind': f[1], 'what': value, 'where': '', 'e': quote},
                             said.get('f%d' % f_i)))
            for side, e in sorted((reading.get('exits') or {}).items()):
                if isinstance(e, dict) and isinstance(e.get('kind'), list) and e['kind']:
                    self.one(ctx, 'exit', 'exit:' + pr.norm(e['kind'][0]), with_reread({'kind': e['kind'][0], 'what': e['kind'][0],
                             'where': side, 'e': str(e['kind'][2]) if len(e['kind']) > 2 else ''}, said.get('x:' + side), exit=True),
                             side=side)
        self.fill_flags(ctx, reading is not None)
        self.fill_words(ctx, reading is not None)
        pc.fill(self, ctx, reading is not None, kind_of, item_name)
        self.cap(r, self.regions.get(i, ''))
        for category, regkey, name in r.records:
            self.outcomes[category][name] += 1
            self.by_kind[regkey][name] += 1
        for it in r.items:
            self.items_by[(it['origin'], it['source'], it['builder'])] += 1
        stand_on(r.items, self.tops, self.aliases)
        entry = {'baked_props': [{k: v for k, v in it.items() if not k.startswith('_')} for it in r.items]}
        variant = dump.get('variant', -1)
        if isinstance(variant, int) and variant >= 0:
            entry['variant'] = variant
        return entry, r

    def one(self, ctx, category, regkey, p, side=None):
        """Decides one reading prop, row or exit: an item, or its declared outcome."""
        r = ctx['r']
        if regkey not in self.reg:     # a kind a new map's readings name before its row is decided: nothing drawn, counted (FEAT.358)
            self.unregistered[regkey] += 1
            r.record(category, regkey, 'decided:unregistered')
            return
        end = self.row_of(regkey)
        said = p.get('_reread')
        pick = regkey.split(':', 1)[-1] if category == 'prop' else regkey
        moved = False
        if said:   # the reread decides (stage 4b): its kind through the registry, then its verdict
            why, said_end, rekind = reread_decision(said, self.row_of, self.reread, category, regkey, end)
            if why:
                at = r.record(category, regkey, 'decided:' + why)
                if why == 'mismap':
                    r.kinds[at] = rekind
                return
            moved, end, pick = said_end is not end, said_end, rekind
            if said.get('place') == 'far':   # the reread saw it far off: neither in the room nor beside it
                self.reread[REREAD_TALLIES[4]][rekind] += 1
                r.record(category, regkey, 'decided:placement')
                return
        d = end['decision']
        if d == 'undecided':
            raise BakeError('kind %r is undecided in data/props/registry.json' % regkey)
        at = r.record(category, regkey, 'decided:' + d if d != 'draw' else 'decided:skip')

        def decide(why):
            r.records[at][2] = outcome('decided:' + why)
        if category == 'prop' and p.get('fixed') is False and d == 'draw':
            decide('crowd' if end['decision'] == 'crowd' else 'loose')
            return
        if d != 'draw':
            return
        kind = self.pick_kind(pick, end, p.get('what', ''))
        r.kinds[at] = kind
        if not kind:
            decide('skip')   # a rack of something the client has no rack for
            return
        builder = end['builder']
        spec = self.kinds[kind]
        if spec.get('place') == 'span':
            decide('span')
            return
        room, seen, words = ctx['room'], ctx['seen'], ctx['words']
        quote = str(p.get('e', '')).strip()
        if category == 'prop':
            near_at = words.find(norm(quote)) if quote else -1
            if near_at < 0 or not norm(quote):
                decide('unquoted')
                return
        kind, look, unwritten = y13_look(kind, p, room.get('terrain'), ctx['key'])
        if unwritten:
            decide('placement')
            return
        if kind in self.on_land and room.get('terrain') in UNDER_WATER_TERRAIN:   # the water guard
            self.water_guard[WATER_GUARD[0]][kind] += 1
            decide('placement')
            return
        if category == 'prop' and not said and \
                not named(kind, words[max(0, near_at - NEAR):near_at + len(norm(quote)) + NEAR], self.aliases):
            self.skipped_guard[kind] += 1
            decide('unverified')
            return
        hut = {}
        if kind in FRONTAGE_KINDS:
            hut = frontage(p, room, self.mm, ctx['reading'], self.regions.get(ctx['i'], ''), self.cells, kind, ctx['key'], ctx['i'])
            if 'skip' in hut:
                decide('placement')
                self.huts['skipped'].append({'key': ctx['key'], 'name': room.get('name', ''), 'kind': kind, 'quote': quote,
                                             'reason': hut['skip']})
                return
        if kind in UNDER_A_ROOF_NOT and (room_sky.covered(room_sky.of_room(room)) or seen.get('roofed')):
            decide('placement')
            return
        if seen.get('add') or seen.get('props') or kind in seen.get('suppress', ()):
            decide('hand')
            return
        doorway = builder == 'opening'
        if doorway:
            suffix = side if category == 'exit' else where_of(p.get('where', ''), True)[0]
            how = 'the exit' if category == 'exit' else 'a side'
            if kind in WAY_ONLY_KINDS and category != 'exit':   # hangs in its gateway or nowhere, never loose (props_where)
                suffix, how, why = hang(ctx, kind, p, quote, suffix, self.no_gateway)
                if why:
                    decide(why)
                    return
            if not suffix:
                suffix = ctx['word_sides'].get(kind, '')
                how = 'the word rules'
            if suffix and suffix not in ctx['open']:
                suffix, how = '', 'no way out there: stands free'
            if suffix in ctx['doors']:
                decide('doorway_elsewhere')   # the door on that side draws it (FIX.68)
                return
            if not suffix and ctx['doorway_tally']:
                decide('doorway_elsewhere')   # the word rules found the way: the exit's own opening draws it
                return
            # (no side: the same words read by a reading's prop and its row are one thing: 121465 Thistle Patch's arch stood twice)
            same = r.find(kind, suffix) if suffix else r.find_said(kind, quote)
        else:
            suffix, how = where_of(p.get('where', ''), bool(spec.get('sided')))
            same = r.find(kind)
        if hut:
            look, suffix, how = hut['look'], hut['side'], hut['how']
        if same is not None and not (hut and hut.get('several') and not same.get('_second')):
            decide('merged')
            same.setdefault('also', []).append('%s %s "%s"' % (category, regkey, quote))
            merge_count(same, p, category)
            return
        what = str(p.get('what', '')).strip()
        detail = '; '.join(s for s in (what, str(p.get('where', '')).strip()) if s and category != 'exit')
        evidence = '%s: %s "%s"' % (TOOL, str(p.get('kind', '')).strip(), quote)
        if category == 'row':
            evidence = '%s: %s %s "%s"' % (TOOL, regkey, what, quote)
        if category == 'exit':
            evidence = '%s: exit %s (%s) "%s"' % (TOOL, side, str(p.get('kind', '')).strip(), quote)
        if detail and category == 'prop':
            evidence += ' (%s)' % detail
        if hut:
            evidence += ' [a %s beside the room: %s, %s; side %s, %s]' % (kind, hut['culture'], hut['why'], hut['side'], hut['how'])
            self.huts['written'].append({'key': ctx['key'], 'name': room.get('name', ''), 'kind': kind,
                                         'prop': item_name(kind, look, suffix)})
        if kind in WAY_ONLY_KINDS and not suffix:
            raise BakeError('%s: a %s with no side (a way-only kind hangs in its gateway: gateway())' % (ctx['key'], kind))
        item = {'prop': item_name(kind, look, suffix), 'origin': 'reading', 'builder': builder,
                'source': category, 'evidence': evidence, '_at': at}
        item.update(item_fields(p))
        counted(item, p)
        if hut and hut.get('one'):
            item.pop('amount', None)
            if 'n' in item:
                item['n'] = 1
        if said or p.get('_fields'):
            item['evidence'] += ' [rr-7%s]' % (': ' + kind if moved else '')
        if kind in self.on_land and room.get('terrain') in BANKED_TERRAIN:
            self.water_guard[WATER_GUARD[1]][kind] += 1
        self.where_how[how] += 1
        r.items.append(item)
        r.records[at][2] = outcome('drawn:' + builder)
        if hut and hut.get('several'):
            r.items.append(dict(item, evidence=evidence + ' [the second of several]', _second=True))

    def landmark_side(self, item):
        """(kind, side) of a baked item that is a landmark (LANDMARK_PLACES, one a room) placed on one side (north, east, south,
        west), else (kind, '')."""
        kind = kind_of(item['prop'])
        spec = self.kinds.get(kind, {})
        if spec.get('place') not in LANDMARK_PLACES or int(spec.get('max', 0)) != 1:
            return kind, ''
        side = where_of(item.get('where', ''), False)[0]
        return kind, side if side in SIDE_EXIT else ''

    def drop_seen_beyond(self, rooms, baked):
        """The one owner of which room a landmark the words see stands in (the registry row prop.room): a landmark baked on a side
        whose way leads to a room that bakes the same kind of its own (not placed back towards this one) is that room's, seen through
        the way, and is drawn there only (FIX.465: 108514 Market Square reads "between it and you there is a well", south, and stood a
        second well beside 3890 At the Well's own). Two rooms each seeing the other's keep theirs. Decided on the rooms' final items
        (after the reread's kinds and places), all at once, then dropped: `decided:placement`. Fences, hedges, boulders or cobwebs
        run on through the rooms and stand in both (not landmarks)."""
        back = {'north': 'south', 'south': 'north', 'east': 'west', 'west': 'east'}
        own = {i: {} for i in baked}
        for i, r in baked.items():
            for it in r.items:
                kind, side = self.landmark_side(it)
                own[i].setdefault(kind, []).append(side)
        drops = []
        for i, r in baked.items():
            hosts = {it.get('on') for it in r.items if it.get('on')}
            for it in r.items:
                kind, side = self.landmark_side(it)
                if not side or kind in hosts:
                    continue
                for t in (self.mm[i].get('exs') or {}).get(SIDE_EXIT[side], ()):
                    if t != i and t in own and any(s != back[side] for s in own[t].get(kind, ())):
                        drops.append((i, it, t))
                        break
        for i, it, t in drops:
            r = baked[i]
            r.items.remove(it)
            category, regkey, name = r.records[it['_at']]
            r.records[it['_at']][2] = outcome('decided:placement')
            for counter in (self.outcomes[category], self.by_kind[regkey]):
                counter[name] -= 1
                counter['decided:placement'] += 1
            self.items_by[(it['origin'], it['source'], it['builder'])] -= 1
            self.beyond.append({'key': self.keys[i], 'name': self.mm[i].get('name', ''), 'prop': it['prop'], 'there': self.keys[t]})
            rooms[self.keys[i]]['baked_props'] = [{k: v for k, v in x.items() if not k.startswith('_')} for x in r.items]

    def fill_words(self, ctx, read):
        """The word rules' records the reading did not name: kept as `origin: words` where the registry says so."""
        r, seen = ctx['r'], ctx['seen']
        for w in ctx['dump'].get('words', ()):
            kind, side = w['kind'], w.get('side', '')
            have = next((it for it in r.items if kind_of(it['prop']) == kind
                         and (it['origin'] == 'reading' or it['prop'].split('@')[-1] == side)), None)
            if have is not None:
                have.setdefault('also', []).append('words %s: %s' % (w.get('rule', ''), w.get('evidence', '')))
                self.words['also'][kind] += 1
                continue
            row = self.reg.get(kind)
            if row is None or row['decision'] != 'draw':
                raise BakeError('word rules name %r, which is not a drawn row of the registry' % kind)
            # FEAT.126 Q1 (answered): the reading and its features are the source; the game's flags come in by
            # fill_flags (the registry's flag_sets), so a word rule's flag record has already met its item above.
            if not read:
                self.words['dropped'][(kind, 'a room with no reading gets no props (Q3)')] += 1
                r.dropped.append((kind, 'unread room'))
                continue
            if kind in seen.get('suppress', ()):
                self.words['dropped'][(kind, 'a hand layer suppresses the kind')] += 1
                r.dropped.append((kind, 'hand'))
                continue
            if not row.get('words_fill'):
                self.words['dropped'][(kind, 'words_fill is false for the kind in a read room')] += 1
                r.dropped.append((kind, 'words_fill false'))
                continue
            if self.rekinded(ctx, w):
                self.words['rekinded'][kind] += 1
                r.dropped.append((kind, 're-kinded by the reading'))
                continue
            self.words['filled'][kind] += 1
            r.items.append({'_read': read, 'prop': item_name(kind, w.get('appearance', ''), side), 'origin': 'words',
                            'builder': row['builder'], 'source': 'words', 'rule': w.get('rule', ''),
                            'evidence': 'words %s (%s): %s' % (w.get('rule', ''), w.get('source', ''), w.get('evidence', ''))})

    def fill_flags(self, ctx, read):
        """The furniture sets of the room's game flags (registry `flag_sets`, tools/props_flag_sets.py), after the
        reading, which wins."""
        r, seen, room = ctx['r'], ctx['seen'], ctx['room']
        have = {kind_of(it['prop']) for it in r.items}
        owned = 'a room with no reading gets no props (Q3)' if not read else \
            'a hand layer owns the room' if seen.get('add') or seen.get('props') else ''
        adds, skipped = pfs.room_sets(self.sets, room, ctx['key'], have, seen.get('suppress', ()), owned,
                                      bool(seen.get('roofed')))
        self.flag_skipped.update(skipped)
        for flag, kind, look in adds:
            row = self.row_of(kind)
            if row['decision'] != 'draw' or kind not in self.kinds:
                raise BakeError('flag set %s names %r, which is not a drawn kind' % (flag, kind))
            self.flag_items[(flag, kind)] += 1
            r.items.append({'prop': item_name(kind, look, ''), 'origin': 'flag', 'builder': row['builder'],
                            'source': 'flag', 'rule': flag, 'evidence': pfs.evidence(flag)})
        self.flag_rooms.update({flag for flag, _, _ in adds})

    def rekinded(self, ctx, w):
        """The reading names the words' evidence as another kind (a reader's boulder at the words' "stone")."""
        ev = norm(w.get('evidence', ''))
        if not ev:
            return False
        for it in ctx['r'].items:
            if it['origin'] == 'reading' and it.get('source') == 'prop':
                q = norm(re.sub(r'^.*?"', '', it['evidence']).split('"')[0])
                if q and (q in ev or ev in q):
                    return True
        return False

    def cap(self, r, region=''):
        """max_props, counted after the merge: the reading's items first (an opening is a side's, not counted); first out, a kind
        kept to its rules' `regions` anywhere else (Durin's Chimney's tower, Moria only: the user, 2026-11-07)."""
        away = [it for it in r.items if region not in self.kinds.get(kind_of(it['prop']), {}).get('regions', [region])]
        counted_items = [it for it in r.items if it['builder'] != 'opening' and it not in away]
        for it in away + counted_items[self.max_props:]:
            r.items.remove(it)
            why = ('placement', 'not in its regions') if it in away else ('over_limit', 'over max_props')
            if '_at' in it:
                r.records[it['_at']][2] = outcome('decided:' + why[0])
            else:
                self.words['dropped'][(kind_of(it['prop']), why[1])] += 1
                r.dropped.append((kind_of(it['prop']), why[1]))
                if it['origin'] == 'flag':
                    self.flag_items[(it['rule'], kind_of(it['prop']))] -= 1
                else:
                    self.words['filled'][kind_of(it['prop'])] -= 1


def plan(mm, keys, readings, dump, reg, rules, hand=None, regions=None, sets=None, rr7=None, contents=None):
    """(rooms, report, baked): the layer's rooms (one entry for every room with a stable overlay key), the bake report, and baked: MMapper id -> Room (the diff's input).
    dump: MMapper id -> the word dump's entry (tools/bake_props.gd --dump); reg: the registry; rules: data/props/rules.json.
    Raises BakeError on more kinds with no registry row than data/count_bands.json lets warn (unregistered()) or an outcome outside the
    closed set."""
    baker = Baker(mm, keys, readings, reg, rules, hand, regions, sets, rr7, contents)
    rooms, baked, unkeyed, unseen = {}, {}, 0, 0
    for i in sorted(keys):
        key = keys[i]
        if key.startswith('local:'):
            unkeyed += 1     # no stable overlay key: an entry here would never reach the game
            continue
        if i not in dump:
            unseen += 1
            continue
        rooms[key], baked[i] = baker.room(key, i, dump[i])
    baker.drop_seen_beyond(rooms, baked)
    unregistered(baker.unregistered)
    return rooms, baker.report(len(rooms), unkeyed, unseen), baked


def unregistered(kinds):
    """The reading kinds with no registry row ({kind: records}), a counting check (data/count_bands.json registry_kinds): within its
    band a warning on stderr, past it BakeError."""
    verdict, line = count_bands.check('registry_kinds', len(kinds), 'reading kinds with no row in data/props/registry.json: %d %s' % (
        len(kinds), sorted(kinds)[:12]))
    if verdict == 'fail':
        raise BakeError(line)
    if verdict == 'warn':
        print('props_bake: ' + line, file=sys.stderr)


def _report(self, n_rooms, unkeyed, unseen):
    """The bake report: every outcome counted, by category and by registry key; the words' fill and drop counts."""
    def table(counter):
        return dict(sorted(counter.items(), key=lambda kv: (-kv[1], str(kv[0]))))
    bad = sorted(o for c in self.outcomes.values() for o in c if o not in OUTCOMES)
    if bad:
        raise BakeError('outcomes outside the declared set: %s' % bad)
    return {
        'rooms baked': n_rooms, 'rooms without a stable key (local:), not baked': unkeyed,
        'rooms missing from the word dump, not baked': unseen,
        'outcomes, reading props': table(self.outcomes['prop']),
        'outcomes, feature rows': table(self.outcomes['row']),
        'outcomes, exit kinds': table(self.outcomes['exit']),
        'outcomes, all': table(sum(self.outcomes.values(), collections.Counter())),
        'items by origin / source / builder': {'%s / %s / %s' % k: v for k, v in table(self.items_by).items()},
        'items': sum(self.items_by.values()),
        'contents source: items added by fill_contents, by kind': table(+self.contents_filled),
        'reading kinds with no registry row (drawn nothing)': table(self.unregistered),
        'by registry key': {k: table(v) for k, v in sorted(self.by_kind.items(), key=lambda kv: -sum(kv[1].values()))},
        'unverified (Y.4b guard) by kind': table(self.skipped_guard),
        **{'reread: ' + k: table(self.reread[k]) for k in REREAD_TALLIES},
        **{k: table(self.water_guard[k]) for k in WATER_GUARD},
        'words: items kept in read rooms (words_fill), by kind': table(+self.words['filled']),
        'flag sets: items added, by flag and kind': {'%s %s' % k: v for k, v in table(+self.flag_items).items()},
        'flag sets: rooms given items, by flag': table(self.flag_rooms),
        'flag sets: items not added, by flag and reason': {'%s: %s' % k: v for k, v in table(self.flag_skipped).items()},
        'words: records dropped, by kind and reason': {'%s: %s' % k: v for k, v in table(self.words['dropped']).items()},
        'words: records riding on a reading item (also), by kind': table(self.words['also']),
        'words: records re-kinded by the reading, by kind': table(self.words['rekinded']),
        'where the written items stand': table(self.where_how),
        'frontage written': len(self.huts['written']), 'frontage left out': self.huts['skipped'],
        'way-only kinds in no gateway': self.no_gateway,
        'seen through a way, drawn in the room beyond': self.beyond,
    }


Baker.report = _report


# --- The layer, the diff against today, the command -----------------------------------------------------------------------
def layer(rooms, report, inputs):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/props_bake.py (FEAT.126 stage 2) from the stored room readings, the props registry and '
            "the word rules' dump. Never edit by hand: run tools/props_bake.sh; put a correction in readings.json.",
            'One entry for EVERY room of the release map, an empty list included. A room with no entry is a room the bake '
            'never saw (newer than the map): it gets NO props until the next bake (FEAT.126 Q3; the client has no word rules '
            'of its own).',
            'baked_props: {prop: kind[:look][@side], origin: reading|flag|words, builder, source, evidence, n, where, material, '
            'make, size, state (each only when not unknown/normal/whole), also, rule}. origin flag = the furniture set of a game '
            'flag (registry flag_sets; rule names the flag); the reading wins where it names the kind; the word rules place nothing in a read room (FEAT.126 Q1: reading and features only), and a room with no reading gets no props (Q3). '
            
            'The props reread (data/props/readings_rr7.jsonl.gz) decides what it answered; its items end their evidence '
            'with [rr-7] (or [rr-7: kind] where it re-kinded). `inputs` is the digest of every input; '
            'tests/test_props_layer_fresh.py compares it with the current inputs.',
            'Items: %d; by origin: %s.' % (report['items'], dict(_by_origin(report))),
        ],
        rooms=rooms, inputs=inputs)


def _by_origin(report):
    out = collections.Counter()
    for k, v in report['items by origin / source / builder'].items():
        out[k.split(' / ')[0]] += v
    return out


def diff(mm, keys, baked, dump, hand):
    """The bake against today's rooms (the dump's `today`: the word rules plus every shipped layer, the earlier layer
    included, without the seeded accents), by reason. Only the word rules' and the reading layer's items are compared; a
    hand entry, the rug and the accents are not the bake's. Returns the report and the rows (reason, id, key, name, kind)."""
    rooms_by, items_by, added_kind = collections.defaultdict(set), collections.Counter(), collections.Counter()
    rows, changed, same = [], set(), 0
    for i, r in sorted(baked.items()):
        today = [(kind_of(t['prop']), t['prop'].split('@')[-1] if '@' in t['prop'] else '', t['origin'])
                 for t in dump[i].get('today', ()) if t.get('origin') in ('words', 'reading')]
        now = [(kind_of(it['prop']), it['prop'].split('@')[-1] if '@' in it['prop'] else '', it['origin'], it['source'])
               for it in r.items]
        outcomes = collections.defaultdict(list)
        for at, kind in r.kinds.items():
            outcomes[kind].append(r.records[at][2])
        dropped = dict(r.dropped)
        hand_props = bool(hand.get(keys[i], {}).get('props'))
        found = []
        if hand_props:
            found.append(('a hand `props` list owns the room (the bake is unseen there)', ''))
        else:
            now_kinds = {n[0] for n in now}
            today_kinds = {t[0] for t in today}
            for n in now:
                if n[0] not in today_kinds:
                    found.append(('added from %s%s' % (n[3], ' (words)' if n[2] == 'words' else ''), n[0]))
                    added_kind['%s: %s' % (n[3], n[0])] += 1
            for t in today:
                if t[0] in now_kinds:
                    continue
                outs = [o for o in outcomes.get(t[0], ()) if not o.startswith('drawn:')]
                if outs:
                    why = 'the reading names it: %s' % outs[0]
                elif t[0] in dropped:
                    why = 'words dropped: %s' % dropped[t[0]]
                elif t[2] == 'reading':
                    why = 'in the old readings layer, not reproduced'
                else:
                    why = 'words, not reproduced'
                found.append(('removed: ' + why, t[0]))
            for n in now:
                for t in today:
                    if n[0] == t[0] and n[1] != t[1] and n[0] in today_kinds:
                        found.append(('moved to another side', n[0]))
                        break
        if not found:
            same += 1
            continue
        changed.add(i)
        for reason, kind in found:
            rooms_by[reason].add(i)
            items_by[reason] += 1
            rows.append((reason, i, keys[i], mm[i].get('name', ''), kind))
    report = {'rooms compared': len(baked), 'rooms unchanged': same, 'rooms that change': len(changed),
              'rooms by reason': {k: len(v) for k, v in sorted(rooms_by.items(), key=lambda kv: -len(kv[1]))},
              'items by reason': dict(items_by.most_common()),
              'added items by source and kind': dict(added_kind.most_common())}
    return report, rows


def write_reports(folder, report, diff_report, rows):
    os.makedirs(folder, exist_ok=True)
    for name, data in (('bake-report.json', report), ('diff-report.json', diff_report)):
        with open(os.path.join(folder, name), 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
    with open(os.path.join(folder, 'diff-rooms.tsv'), 'w', encoding='utf-8') as f:
        f.write('reason\tid\tkey\tname\tkind\n')
        for row in rows:
            f.write('\t'.join(str(c) for c in row) + '\n')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--dump', required=True, help="tools/bake_props.gd --dump's file")
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='folder for the bake report and the diff against today')
    ap.add_argument('--dry-run', action='store_true', help='write no layer')
    a = ap.parse_args()
    mm = room_sky.stamp(rr.load(a.map))
    keys, _ = rr.by_key(mm)
    readings = rr.stored_readings([a.readings])
    reg = pr.load()
    with open(RULES, encoding='utf-8') as f:
        rules = json.load(f)
    overlays = os.path.join(rr.ROOT, 'data', 'overlays')
    hand = hand_rooms([os.path.join(overlays, n) for n in HAND_LAYERS])
    area_region = {area: str(v.get('region', '')) for area, v in json.load(open(REGIONS, encoding='utf-8'))
                   .get('areas', {}).items() if isinstance(v, dict)}
    index = {k: i for i, k in keys.items()}
    regions = {i: area_region.get(rr.area_of(mm, i), '') for k, i in index.items() if k in readings}
    dump = load_dump(a.dump)
    try:
        rooms, report, baked = plan(mm, keys, readings, dump, reg, rules, hand, regions, pr.flag_sets(), load_rr7(), pc.load_contents())
    except BakeError as e:
        print('props_bake: %s' % e, file=sys.stderr)
        sys.exit(1)
    diff_report, rows = diff(mm, keys, baked, dump, hand)
    print(json.dumps({'bake': {k: v for k, v in report.items() if k.startswith('outcomes') or k in ('rooms baked', 'items')},
                      'diff': diff_report}, ensure_ascii=False, indent=1))
    if a.report:
        write_reports(a.report, report, diff_report, rows)
    if a.dry_run:
        return
    write_gz(a.out, layer(rooms, report, inputs_digest(a.map, a.readings)))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
