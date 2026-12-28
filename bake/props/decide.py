"""The props decisions (FEAT.126 stage 2, FEAT.606): every room's props decided once, from the whole reading.

The decisions it used to hold in lists (ALIAS, BOUNDARY, CREATURE, RACKS, leads_somewhere) are the registry's
(data/props/registry.json, bake/props/registry.py): a kind's row says whether it is drawn (and by which builder),
aliased, another system's, the crowd's, loose, left out for a reason, or waits for the reread. Release step `props`
(bake/props/transform_props.py) stores the answer as pieces; no file is written here.

Per room (every room of the release map has an entry, an empty list included):
  1. what the reading names wins: its props, its prop-naming feature rows (`row:<category>.<sub>`) and its exit kinds
     (`exit:<kind>`: an archway or doorway exit is the side's opening). Each carries the reading's count, place and a
     first pass of material, make, size and state from its words (the reread, stage 4, fills the rest);
  2. what the word rules (bake/props/word_rules.py, the port of RoomProps.derive()) name that the reading does not is kept
     as `origin: words` only where the registry row of the kind says `words_fill: true` (Q1 answered "reading only +
     features"; the user excepted `roof_timbers` on 2026-12-23) and none of its `words_fill_unless` stands there, or
     where the rule's row says `fill` (a ruined house's props, the user, 2026-12-11); a room no reading covers gets no props (Q3);
     where both name a kind the words' record rides on the reading's item as `also`;
  2b. the game's own flags (MMapper mob and load flags: the shops, inns, guilds, stables, mail, clocks, herbs) add the
     furniture set the registry's `flag_sets` gives the flag, `origin: flag` with the flag as its provenance (the
     user, 2026-10-31: "use flags for shops, herbs and similar to add furniture"); the reading wins (no kind it already
     placed), a room under a roof (or a city's) takes the set's `indoor` list and any other its `outdoor` list, a slot
     of alternatives is chosen by a hash of the room's key (stable variety), and a hand layer still owns its room;
  3. a doorway kind resolves ONCE, on one side, as the side's opening; one a door draws on its side is the door's; one
     on a side with no way out is that side's blind arch (the side's kit gate set in its wall, its gap filled by wall:
     bake/edges/kit_face.py blind()); one with no side is never placed (`no_wall`, ADR 0427: never a single archway);
  4. max_props counts what is left, the reading's items first (an opening is a side's, not counted).
Every reading prop, row and exit ends in exactly one OUTCOME from a closed set (`drawn:<builder>` or `decided:<why>`);
an outcome outside the set, or a kind with no registry row, stops the bake (BakeError).

The props reread (stage 4b, data/props/readings_rr7.jsonl.gz) decides each reading prop, row and catch-all it answered:
its kind and verdict (bake/props/amounts.py reread_decision), its closed fields ride on the item (with_reread). What it
did not answer keeps Y.4b's guard (`decided:unverified`) and the catch-alls' `decided:reread`.
"""
import collections
import json
import math
import os
import re
import sys

from bake.shared import code_ran
from bake.shared import exit_rule
from bake.inputs import folk
from bake.inputs import room_reading as rr
from bake.inputs import sky as room_sky
from bake.props import flag_sets as pfs
from bake.props.amounts import AMOUNT_RANK, amount_word, load_rr7, merge_count, with_amount  # noqa: F401
from bake.props import reread_match
from bake.props.amounts import REREAD_TALLIES, plant_of, reread_decision, with_reread
from bake.props.fields import MAKES, MATERIALS, SIZES, STATES, closed_fields, item_fields, put_out  # noqa: F401
from bake.props import registry as pr
from bake.props.drawn import drawn_building
from bake.props import contents as pc
from bake.props.where import CORNER, SIDE, SIDES4, UNSAID, WAY_ONLY_KINDS, hang, norm, where_of  # noqa: F401
from bake.props.looks import BEAMS, corpse_look, wagon_look, y13_look  # noqa: F401
from bake.props.water import BANKED_TERRAIN, ON_WATER, UNDER_WATER_TERRAIN, WATER_GUARD
from bake.props.word_rules import NO_KIND, kinds_of
from bake.room_rules.room_facts import words as word_lists
from bake.side_pieces import town_houses
from bake.shared import count_bands
from bake.room_rules import model_pool
from bake.shared import vocab

WALL_ART_KINDS = ('mural', 'wall_painting', 'wall_relief')
ART_NOUN = (r'(?:paintings?|murals?|frescoe?s?|carvings?|bas-reliefs?|reliefs?|runes?|etchings?|engravings?|drawings?|'
            r'images?|pictures?|portraits?|tapestr(?:y|ies)|writings?|letters?|inscriptions?|motifs?|maps?|designs?|'
            r'patterns?|symbols?)')
FADED_ART = re.compile(
    r'(?:almost completely faded|all but faded|faded?(?: away| with age)?|faint|dimly (?:seen|visible)|'
    r'dim remnants? of|barely (?:visible|legible|detectable)|scarcely visible|hardly visible|blurred(?: with age)?|'
    r'flaked away|worn away|peeling|unreadable)\W+(?:\w+\W+){0,4}?' + ART_NOUN
    + r'|' + ART_NOUN + r'\W+(?:\w+\W+){0,8}?(?:have |has |are |is |seem |were |was |now |still |almost |completely |'
    r'mostly |nearly |for the most part |many are |though |and |but )*'
    r'(?:faded|faint|blurred(?: with age)?|worn away|peeling|unreadable|barely (?:visible|legible|detectable)|'
    r'dimly (?:seen|visible)|almost completely faded|all but faded|no longer able to be seen)'
    + r'|\bpaint\W+(?:\w+\W+){0,2}?peeling\b',
    re.I,
)
FEW_ART = re.compile(r'\b(?:a few|few|couple of|some old)\s+(?:of (?:the|these|its) )?(?:(?!(?:a|an|the|with|of)\b)[\w-]+,?\s+){0,6}?'
                     + ART_NOUN + r'\b', re.I)


def sentence_at(text, quote):
    if not text or not quote:
        return quote or ''
    low_t = text.lower()
    low_q = quote.lower().strip()
    idx = low_t.find(low_q)
    if idx < 0:
        return quote
    start = max(low_t.rfind('.', 0, idx), low_t.rfind('!', 0, idx), low_t.rfind('?', 0, idx)) + 1
    ends = [pos for pos in (low_t.find('.', idx + len(low_q)), low_t.find('!', idx + len(low_q)), low_t.find('?', idx + len(low_q))) if pos >= 0]
    end = min(ends) + 1 if ends else len(text)
    return text[start:end].strip()


def apply_wall_art(item, kind, p, desc):
    if kind not in WALL_ART_KINDS:
        return
    text = '%s. %s' % (str(p.get('what', '')), sentence_at(desc, str(p.get('e', ''))))
    if FADED_ART.search(text):
        item['faded'] = True
    if FEW_ART.search(text):
        item['few'] = True


RULES = pr.RULES
HAND_LAYERS = ('readings.json', 'layout_hand.json', 'relief_climbs.json', 'relief_scale.json')
TOOL = 'reading'

DRAWN = tuple('drawn:' + b for b in pr.BUILDERS)
DECIDED_WHY = ('crowd', 'loose', 'system', 'skip', 'reread', 'none',
               'unverified',
               'mismap',
               'unquoted',
               'span',
               'hand',
               'placement',
               'merged',
               'doorway_elsewhere',
               'no_arch',
               'no_wall',
               'over_limit',
               'unregistered')
OUTCOMES = frozenset(DRAWN + tuple('decided:' + w for w in DECIDED_WHY))


class BakeError(Exception):
    """A kind with no registry row, or an outcome outside the closed set: the bake stops."""


def outcome(name):
    if name not in OUTCOMES:
        raise BakeError('outcome %r is not one of the declared outcomes' % name)
    return name


NEAR = 100
ARCH_STATED = re.compile(r'\b(?:arch(?:es|ed|way|ways)?|arcades?|gateways?)\b', re.I)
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
    'timber_supports': r'columns?\b|pillars?\b|props?\b|posts?\b|supports?\b|timbers?\b|beams?\b|shor(?:es?|ing|ed)\b',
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
    'stalagmites': r'stalagm|dripstone|formation',
    'ladder': r'ladder|rungs?\b',
    'herbs': r'herb|thyme|sage\b|mint\b|rosemary|parsley|basil|athelas|kingsfoil|camomile|chamomile|oregano|dill\b|'
             r'fennel|tarragon|lovage|aromatic|fragran',
    'hedge': r'hedge',
    'palisade': r'palisade|stockade|stakes?\b|fenc|wooden wall|barricade',
    'wagon': r'wagon|waggon|carts?\b|carriage|wain|coach',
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
    'cart': r'carts?\b|wagon|waggon|carriage|wain|coach|wheelbarrow|barrow',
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
HOUSE_KINDS = {'house', 'houses', 'building', 'buildings', 'farmhouse', 'structure', 'dwelling'}
HUT_WORDS = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|cabins?|cottages?|shant(?:y|ies)|lean-?tos?|shelters?|'
                       r'lodges?|refuge|bunkers?)\b')
HUT_ROOM = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|toolshed|cabins?|cottages?|shant(?:y|ies)|lean-?to|'
                      r'shelters?|lodges?|refuge|bunkers?|stonehut|house|home|homestead|farmhouse|quarters|retreat)\b')
HUT_NAMED = re.compile(r'\b(?:huts?|hovels?|shacks?|sheds?|toolshed|cabins?|cottages?|shant(?:y|ies)|lean-?to|'
                       r'shelters?|lodges?|refuge|stonehut)\b')
BY_THE_HUT = re.compile(r'\b(?:at|by|before|outside|near|behind|beside|front|to|along|path|trail|field|road|lane|'
                        r'track|yard|garden)\b')
FAR = re.compile(r'\b(?:far|distance|distant|horizon|afar|faraway|far-off|across the (?:river|valley|plain|plains|lake|'
                 r'water|stream))\b')
RUINED = re.compile(r'\b(?:ruin\w*|collaps\w*|roofless|burn(?:ed|t)|blackened|decay\w*|rott\w*|dilapidated|derelict|'
                    r'tumbled|caved)\b')
ELVEN_REGIONS = ('grey_havens', 'rivendell', 'lorien', 'valinor')
ELVEN_WORDS = re.compile(r'\b(?:elf|elves|elven|elvish|eldar|silvan|noldor|sindar)\b')
HUT_LOOK = {'mannish': 'timber', 'dunland': 'round', 'dwarven': 'stone', 'orc': 'lean_to', 'troll': 'lean_to', 'hobbit': 'shire'}
ELVEN_PEOPLES = ('elven', 'silvan')
STONE_WORDS = re.compile(r'\b(?:stones?|stone-built|stonework|rock)\b')
LEAN_WORDS = re.compile(r'\b(?:lean-?tos?|of (?:branches|sticks|boughs|hides|skins))\b')
SEVERAL = re.compile(r'\b(?:huts|hovels|shacks|sheds|cabins|cottages|shanties|houses|dwellings|buildings|structures|barns|stables|'
                     r'bunkers|lean-?tos)\b')
SIDE_EXIT = vocab.letters(4)
LANDMARK_PLACES = ('middle', 'quadrant')
EXIT_WORD = vocab.names()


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


def hut_culture(key, people):
    """(culture, why) of a hut, a barn, a stable or a house beside the room of overlay key `key`: the room's people in `people` (bake/inputs/folk.py, the one
    owner of place.people, O1), as a row of HUT_LOOK (a people with none of its own by its `size_as` row: Dunedain, Rohan, Beorning huts
    are Men's), Men's where none is known. culture None: an elven people's (never drawn)."""
    people = folk.people_of(key, people)
    if people in ELVEN_PEOPLES:
        return None, 'built by %s: never a hut' % people
    row = people if people in HUT_LOOK else folk.size_as(people) if people else 'mannish'
    return (row if row in HUT_LOOK else 'mannish'), 'the room\'s people (%s)' % (people or 'none known')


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
    elif culture in ('mannish', 'dunland') and LEAN_WORDS.search(said):
        look = 'lean_to'
    return look + ('_ruined' if RUINED.search(said) and look != 'lean_to' else '')


HOUSE_TIMBER = ('timber', 'timber_cozy')
HOUSE_SHIRE = ('shire', 'shire_hole')
TOWN_LOOK = 'town_%s'


def frontage_look(kind, culture, said, key=''):
    """A frontage's appearance (data/props/rules.json): the hut's by hut_look(); a barn or a stable timber, stone where
    the words say stone or the dwarves built it; a house its people's: in the Shire a hobbit-hole (one of HOUSE_SHIRE by
    a hash of `key`, `shire_stone` where the words say stone or brick), stone for the dwarves or where the words say
    stone or brick, else timber (a house of Men one of HOUSE_TIMBER by a hash of `key`, the Dunlendings' `dunland`); `_ruined` where the words say
    it is falling down."""
    if kind == 'hut':
        return hut_look(culture, said)
    stone = bool(STONE_WORDS.search(said) or re.search(r'\bbrick', said)) or culture == 'dwarven'
    if kind == 'house' and culture == 'hobbit':
        if RUINED.search(said):
            return 'shire_ruined'
        return 'shire_stone' if stone else model_pool.pool_pick(HOUSE_SHIRE, key)
    look = 'stone' if stone else 'timber'
    if RUINED.search(said):
        return look + '_ruined'
    if kind == 'house' and look == 'timber':
        look = 'dunland' if culture == 'dunland' else model_pool.pool_pick(HOUSE_TIMBER, key)
    return look


def city_house(mm, rid):
    """(area, people) of room `rid` where it is a city's (bake/town_houses.cities(), FEAT.116, ADR 0128), else None; the map's cities once per map."""
    if rid is None:
        return None
    return mm.city(rid) if hasattr(mm, "city") else _cities(mm).get(rid)


@code_ran.memo(maxsize=1, key=id)
def _cities(mm):
    return town_houses.cities(mm)


def hut_frontage(p, room, mm, reading, region, people, cells=None, kind='hut', key='', rid=None):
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
        elven = ELVEN_WORDS.search(said) or folk.people_of(key, people) in ELVEN_PEOPLES
        return {'skip': 'an elven region (%s): no mannish huts in elven places%s' % (
            region, '; the words describe an elven structure' if elven else '')}
    city = city_house(mm, rid)
    if city is not None and town_houses.town_house(city[1]) is None:
        return {'skip': 'a room of the city of %s: no cottage in a city, and no town house of its people yet (%s, docs/model-requests.md)' % (
            city[0], town_houses.MODEL_GAPS.get(city[1], city[1]))}
    culture, why = hut_culture(key, people)
    if culture is None and city is None:
        return {'skip': 'the words describe an elven structure (%s)' % why}
    if FAR.search(said):
        return {'skip': 'seen far off, not beside the room'}
    several = bool(SEVERAL.search(said))
    exits = {d: [mm[t].get('name', '') for t in ts if t in mm] for d, ts in (room.get('exs') or {}).items()
             if exit_rule.is_exit((room.get('xf') or {}).get(d, ()))}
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
    look = TOWN_LOOK % city[1] if city is not None else frontage_look(kind, culture, said, key)
    return {'look': look, 'side': suffix, 'how': how, 'culture': culture if city is None else city[1],
            'why': why + (('; several huts' if kind == 'hut' else '; several') if several else ''), 'several': several and city is None,
            'one': city is not None}


def frontage(p, room, mm, reading, region, people, cells=None, kind='hut', key='', rid=None):
    """Package 5's name for hut_frontage(): a hut, a barn, a stable or a house seen beside the room."""
    return hut_frontage(p, room, mm, reading, region, people, cells, kind, key, rid)


def hand_rooms(entries):
    """Overlay key -> {'add': layer, 'props': layer, 'suppress': set, 'roofed': layer} from the hand layers' room entries: `entries` is
    {entry piece key: room entry} of the layers HAND_LAYERS names (bake/inputs/ingest.py: `<file>#rooms#<key>`)."""
    out = {}
    for name in HAND_LAYERS:
        prefix = 'data/overlays/%s#rooms#' % name
        for piece, entry in sorted(entries.items()):
            if not piece.startswith(prefix) or not isinstance(entry, dict):
                continue
            seen = out.setdefault(piece[len(prefix):], {'suppress': set()})
            for field in ('add', 'props'):
                if entry.get(field):
                    seen[field] = name
            seen['suppress'].update(str(s) for s in entry.get('suppress') or [])
            if any(kind_of(line.get('prop')) == 'hanging_roots' for line in entry.get('hand') or []):
                seen['suppress'].add('hanging_roots')
            if entry.get('environment') == 'interior' or entry.get('sky') in ('roofed', 'underground'):
                seen['roofed'] = name
    return out


def kind_of(name):
    return str(name).split('@')[0].split(':')[0]


UNDER_A_ROOF_NOT = {'tree', 'boat_afloat'}
CAVE_TERRAIN = {'CAVERN', 'TUNNEL'}
CAVE_ONLY = {'crystals'}
SHELL_CARVES = {'archway'}
SKY_REFUSED = 'placement', 'not under its sky'
CAVE_REFUSED = 'placement', 'the cave shell draws this room'
SKY_REPORT = 'left out under a sky they do not stand under, by kind'


RACK_WORDS = {'bow_rack': re.compile(r'\b(?:bows?|quivers?|arrows?)\b'),
              'weapon_rack': re.compile(r'\b(?:weapons?|arms|armou?r|spears?|swords?|axes?|polearms?|pikes?|halberds?|'
                                        r'maces?|blades?|shields?|backswords?|shortswords?|longspears?)\b'),
              'tool_rack': re.compile(r'\btools?\b|\b(?:shovels?|rakes?|saws?|hammers?|picks?)\b')}
REFUSE_WORDS = re.compile(r'\b(?:garbage|refuse|rubbish|trash|offal|filth|junk|rags?|dung|guano)\b')
STONE_WORDS = re.compile(r'\b(?:stones?|stonework|rocks?|rubble|boulders?|masonry|bricks?|gravel|pebbles?|slabs?|scree|marble|'
                         r'obsidian)\b')
BONE_WORDS = re.compile(r'\bbones?\b')


def heap_matter(p):
    said = norm('%s %s' % (p.get('what', ''), p.get('e', '')))
    if STONE_WORDS.search(said) or not REFUSE_WORDS.search(said):
        return ''
    return 'bones' if BONE_WORDS.search(said) else 'refuse'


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


def quote_denies(text, quote, kind, aliases=None, what=''):
    """Whether the room's words `text` deny every mention of `kind` inside the reading's `quote`, or, where the quote
    names it not at all while the reading's own name for the thing (`what`) does, every mention of it in the words."""
    quote = word_lists.normalize(quote)
    at = text.find(quote)
    text, at = (text, at) if at >= 0 else (quote, 0)
    thing = r'\b(?:%s)[\w-]*' % names_kind(kind, aliases)
    said = [m for m in re.finditer(thing, text) if at <= m.start() < at + len(quote)]
    if not said and re.search(thing, norm(what)):
        said = list(re.finditer(thing, text))
    return bool(said) and all(word_lists.denied(text, m.start(), m.end()) for m in said)


ROOT_ROOF = re.compile(r'\b(?:ceilings?|roof|overhead|dangl\w*|hang(?:s|ing)?)\b', re.I)
ROOT_FLOOR = re.compile(r'\b(?:floor|ground|underfoot|fallen|lying|soil)\b', re.I)


def ceiling_roots(p):
    text = ' '.join(str(p.get(key, '')) for key in ('what', 'where', 'e'))
    return bool(ROOT_ROOF.search(text) and not ROOT_FLOOR.search(text))


def arch_stated(category, p, quote):
    named_as = p.get('kind' if category == 'exit' else 'what', '')
    return ARCH_STATED.search('%s %s' % (named_as, quote)) is not None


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
        self.records = []
        self.kinds = {}
        self.dropped = []

    def record(self, category, key, name):
        self.records.append([category, key, outcome(name)])
        return len(self.records) - 1

    def find(self, kind, side=None):
        return next((it for it in self.items if kind_of(it['prop']) == kind
                     and (side is None or it['prop'].split('@')[-1] == side)), None)


def no_trees_pattern():
    with open(os.path.join(rr.ROOT, 'data', 'props', 'named_trees.json')) as f:
        return re.compile(json.load(f)['states']['none'], re.I)


NO_TREES = no_trees_pattern()


def row_value(f):
    v = f[2]
    return ' '.join(str(x) for x in (v.values() if isinstance(v, dict) else v if isinstance(v, list) else [v]))


class Baker:
    """The bake over one map: the registry, the rules, the hand layers, the regions, and the tallies of the report."""

    def __init__(self, mm, keys, readings, reg, rules, hand=None, regions=None, sets=None, rr7=None, contents=None, people=None):
        self.mm, self.keys, self.readings, self.reg = mm, keys, readings, reg
        self.people = dict(people or {})
        self.contents = contents or {'lines': {}, 'kinds': {}}
        self.rr7 = rr7 or {}
        self.sets = {k: v for k, v in (sets or {}).items() if not k.startswith('_')}
        self.hand, self.regions = hand or {}, regions or {}
        self.aliases = aliases_of(reg)
        self.tops = tops_of(reg)
        self.kinds = kinds_of(rules['kinds'])
        self.on_land = {k for k, v in self.kinds.items() if v.on_land}
        self.max_props = int(rules['limits']['max_props'])
        self.cells = collections.defaultdict(list)
        for room in mm.values():
            if room.get('at'):
                self.cells[tuple(room['at'])].append(room.get('name', ''))
        self.reset_counts()

    COUNT_FIELDS = (
        'contents_filled', 'sky_dropped', 'reread', 'flag_items', 'flag_rooms', 'flag_skipped',
        'water_guard', 'outcomes', 'by_kind', 'unregistered', 'words', 'huts', 'no_gateway',
        'beyond', 'where_how', 'skipped_guard', 'items_by',
    )

    def reset_counts(self):
        self.contents_filled = collections.Counter()
        self.sky_dropped = collections.Counter()
        self.reread = collections.defaultdict(collections.Counter)
        self.flag_items = collections.Counter()
        self.flag_rooms = collections.Counter()
        self.flag_skipped = collections.Counter()
        self.water_guard = {name: collections.Counter() for name in WATER_GUARD}
        self.outcomes = {c: collections.Counter() for c in ('prop', 'row', 'exit')}
        self.by_kind = collections.defaultdict(collections.Counter)
        self.unregistered = collections.Counter()
        self.words = {'filled': collections.Counter(), 'unread': collections.Counter(),
                      'dropped': collections.Counter(), 'also': collections.Counter(),
                      'rekinded': collections.Counter()}
        self.huts = {'written': [], 'skipped': []}
        self.no_gateway = []
        self.beyond = []
        self.where_how = collections.Counter()
        self.skipped_guard = collections.Counter()
        self.items_by = collections.Counter()

    def take_counts(self):
        return {name: getattr(self, name) for name in self.COUNT_FIELDS}

    def set_counts(self, counts):
        for name, value in counts.items():
            setattr(self, name, value)

    def row_of(self, key):
        row = self.reg.get(key)
        if row is None:
            raise BakeError('kind %r has no row in data/props/registry.json: decide it there' % key)
        end = pr.final(self.reg, key)
        if end is None:
            raise BakeError('registry row %r is an alias that ends in no row' % key)
        return end

    def grown(self, ctx, end, said):
        """Whether the reread's answer `said` is the fruit, berries or roots of the plant the registry row `end` stands for, in a room that
        neither stores them under a roof nor sells them."""
        goods = pr.norm(said['kind'])
        return (pr.harvested(end, self.reg.get(goods)) and said.get('verdict') != 'mismap' and said.get('place') != 'far'
                and not ctx['roofed'] and not pfs.deals_in(self.sets, ctx['room'], goods))

    def pick_kind(self, key, end, text, quote=''):
        """The client kind a drawable row stands for: the one its `by_word` gives the words (strawberries are no tree), its `kind`, or of
        its `kinds` the one the words name (a rack by what it holds, undergrowth by its value); '' when none is named."""
        kinds = pr.drawn_kinds(end)
        worded = pr.worded_kind(end, norm('%s %s' % (text, quote)))
        if worded:
            kind = worded
        elif len(kinds) == 1:
            kind = kinds[0]
        else:
            text = norm(text)
            kind = next((k for k in kinds if (RACK_WORDS[k].search(text) if k in RACK_WORDS else named(k, text, self.aliases))), '')
        if kind == 'house' and key in HOUSE_KINDS and 'hut' in self.kinds and HUT_WORDS.search(text.lower()):
            kind = 'hut'
        return kind

    def room(self, key, i, answer):
        """(entry, Room) for the room `key` (MMapper id i); `answer` is the word rules' answer for it (bake/props/word_rules.py room())."""
        r = Room()
        reading = self.readings.get(key)
        room = self.mm[i]
        seen = self.hand.get(key, {})
        roofed = room_sky.covered(room_sky.of_room(room)) or bool(seen.get('roofed'))
        contents_lines = list(pc.eligible_lines(room.get('contents') or '', self.contents['lines'], self.contents.get('also_props', ())))
        ctx = {'key': key, 'i': i, 'room': room, 'reading': reading or {}, 'seen': seen, 'answer': answer,
               'doors': set(answer.get('doors', ())), 'open': set(answer.get('open', ())), 'r': r, 'roofed': roofed,
               'words': norm(' '.join([room.get('desc', ''), *contents_lines])), 'contents_lines': contents_lines,
               'texts': (room.get('desc', ''), *contents_lines),
               'said': word_lists.normalize(' '.join([room.get('desc', ''), *contents_lines])),
               'word_sides': {w['kind']: w['side'] for w in answer.get('words', ()) if w.get('side')}}
        if reading:
            refused = set()
            said = reread_match.answers_for(reading, self.rr7.get(key, {}), refused)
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
            for iid, answer_left in reread_match.still_named(self.rr7.get(key, {}), said, ctx['words'], refused):
                kind = pr.norm(str(answer_left.get('kind', ''))).replace(' ', '_').replace('-', '_')
                if kind in self.reg:
                    p = {'kind': kind, 'what': kind.replace('_', ' '), 'where': '', 'e': str(answer_left['asked'][1])}
                    self.one(ctx, 'prop' if iid.startswith('p') else 'row', kind, dict(with_reread(p, answer_left), _older=True))
        self.fill_flags(ctx, reading is not None)
        self.fill_words(ctx, reading is not None)
        pc.fill(self, ctx, reading is not None, kind_of, item_name)
        self.cap(r, self.regions.get(i, ''))
        self.flag_rooms.update({it['rule'] for it in r.items if it['origin'] == 'flag'})
        if room.get('terrain') in BANKED_TERRAIN:
            self.water_guard[WATER_GUARD[1]].update(kind_of(it['prop']) for it in r.items if kind_of(it['prop']) in self.on_land)
        for category, regkey, name in r.records:
            self.outcomes[category][name] += 1
            self.by_kind[regkey][name] += 1
        for it in r.items:
            self.items_by[(it['origin'], it['source'], it['builder'])] += 1
        stand_on(r.items, self.tops, self.aliases)
        entry = {'baked_props': [{k: v for k, v in it.items() if not k.startswith('_')} for it in r.items]}
        variant = answer.get('variant', -1)
        if isinstance(variant, int) and variant >= 0:
            entry['variant'] = variant
        return entry, r

    def one(self, ctx, category, regkey, p, side=None):
        """Decides one reading prop, row or exit: an item, or its declared outcome."""
        r = ctx['r']
        if regkey not in self.reg:
            self.unregistered[regkey] += 1
            r.record(category, regkey, 'decided:unregistered')
            return
        end = self.row_of(regkey)
        said = p.get('_reread')
        pick = regkey.split(':', 1)[-1] if category == 'prop' else regkey
        moved = False
        if said and self.grown(ctx, end, said):
            self.reread[REREAD_TALLIES[5]][regkey] += 1
            p, said = plant_of(p), None
        if said:
            why, said_end, rekind = reread_decision(said, self.row_of, self.reread, category, regkey, end)
            if why:
                at = r.record(category, regkey, 'decided:' + why)
                if why == 'mismap':
                    r.kinds[at] = rekind
                return
            moved, end, pick = said_end is not end, said_end, rekind
            if said.get('place') == 'far':
                self.reread[REREAD_TALLIES[4]][rekind] += 1
                r.record(category, regkey, 'decided:placement')
                return
        matter = heap_matter(p) if end is self.row_of('rubble') else ''
        if matter:
            end, pick = self.row_of(matter), matter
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
        kind = self.pick_kind(pick, end, p.get('what', ''), p.get('e', ''))
        r.kinds[at] = kind
        if not kind:
            decide('skip')
            return
        if (category == 'row' and kind == 'tree' and NO_TREES.search(str(p.get('what', '')).strip())):
            decide('none')
            return
        builder = end['builder']
        spec = self.kinds[kind]
        if spec.place == 'span':
            decide('span')
            return
        room, seen, words = ctx['room'], ctx['seen'], ctx['words']
        quote = str(p.get('e', '')).strip()
        if category == 'prop':
            near_at = words.find(norm(quote)) if quote else -1
            if near_at < 0 or not norm(quote):
                decide('unquoted')
                return
        kind, look, unwritten = y13_look(kind, p, room.get('terrain'), ctx['key'], norm(room.get('name', '')) + ' ' + words,
                                         room_sky.of_room(room) == room_sky.UNDERGROUND, BEAMS.search(words) is not None)
        if unwritten:
            decide('placement')
            return
        r.kinds[at] = kind
        spec = self.kinds[kind]
        if spec.posts_each and isinstance(p.get('n'), (int, float)) and p['n'] > 1:
            p = dict(p, n=math.ceil(p['n'] / spec.posts_each))
        if category == 'prop' and not said and \
                not named(kind, words[max(0, near_at - NEAR):near_at + len(norm(quote)) + NEAR], self.aliases):
            self.skipped_guard[kind] += 1
            decide('unverified')
            return
        if quote_denies(ctx['said'], quote, kind, self.aliases, p.get('what', '')):
            decide('none')
            return
        hut = {}
        if kind in FRONTAGE_KINDS:
            hut = frontage(p, room, self.mm, ctx['reading'], self.regions.get(ctx['i'], ''), self.people, self.cells, kind, ctx['key'], ctx['i'])
            if 'skip' in hut:
                decide('placement')
                self.huts['skipped'].append({'key': ctx['key'], 'name': room.get('name', ''), 'kind': kind, 'quote': quote,
                                             'reason': hut['skip']})
                return
        if kind == 'roots' and room.get('terrain') in CAVE_TERRAIN and ctx['roofed'] and ceiling_roots(p):
            if 'roots' in seen.get('suppress', ()):
                decide('hand')
                return
            kind = 'hanging_roots'
            r.kinds[at] = kind
            spec = self.kinds[kind]
        if seen.get('add') or seen.get('props') or kind in seen.get('suppress', ()):
            decide('hand')
            return
        fields = item_fields(p, kind, ctx['texts'])
        if not self.placement_allowed(ctx, kind, record=at):
            return
        doorway = builder == 'opening'
        if doorway and kind == 'archway' and not arch_stated(category, p, quote):
            decide('no_arch')
            return
        if doorway:
            suffix = side if category == 'exit' else where_of(p.get('where', ''), True)[0]
            how = 'the exit' if category == 'exit' else 'a side'
            if kind in WAY_ONLY_KINDS and category != 'exit':
                suffix, how, why = hang(ctx, kind, p, quote, suffix, self.no_gateway)
                if why:
                    decide(why)
                    return
            if not suffix:
                suffix = ctx['word_sides'].get(kind, '')
                how = 'the word rules'
            if suffix not in ctx['open'] and suffix not in SIDES4:
                decide('no_wall')
                return
            if suffix in ctx['doors']:
                decide('doorway_elsewhere')
                return
            same = r.find(kind, suffix)
        elif spec.along_way:
            decide('no_wall')
            return
        else:
            suffix, how = where_of(p.get('where', ''), bool(spec.sided))
            same = r.find(kind)
        if hut:
            look, suffix, how = hut['look'], hut['side'], hut['how']
        if same is not None and (same.get('state') == 'empty') != (fields.get('state') == 'empty'):
            same = None
        if same is not None and not (hut and hut.get('several') and not same.get('_second')):
            decide('merged')
            same.setdefault('also', []).append('%s %s "%s"' % (category, regkey, quote))
            merge_count(same, p, category, kind, names_kind(kind, self.aliases), [norm(line) for line in ctx['contents_lines']])
            apply_wall_art(same, kind, p, room.get('desc', ''))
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
        item = {'prop': item_name(kind, look, suffix), 'origin': 'reading', 'builder': builder,
                'source': category, 'evidence': evidence, '_at': at}
        item.update(fields)
        counted(item, p)
        apply_wall_art(item, kind, p, room.get('desc', ''))
        if hut and hut.get('one'):
            item.pop('amount', None)
            if 'n' in item:
                item['n'] = 1
        if said or p.get('_fields'):
            item['evidence'] += ' [rr-7%s]' % (': ' + kind if moved else '')
        self.where_how[how] += 1
        r.items.append(item)
        r.records[at][2] = outcome('drawn:' + builder)
        if hut and hut.get('several'):
            r.items.append(dict(item, evidence=evidence + ' [the second of several]', _second=True))

    def landmark_side(self, item):
        """(kind, side) of a baked item that is a landmark (LANDMARK_PLACES, one a room, or a kind the rules mark `landmark`) placed on one side
        (north, east, south, west), else (kind, '')."""
        kind = kind_of(item['prop'])
        spec = self.kinds.get(kind, NO_KIND)
        if not spec.landmark and (spec.place not in LANDMARK_PLACES or spec.max != 1):
            return kind, ''
        side = where_of(item.get('where', ''), False)[0]
        return kind, side if side in SIDE_EXIT else ''

    def landmarks(self, room):
        own = {}
        for item in room.items:
            kind, side = self.landmark_side(item)
            own.setdefault(kind, []).append(side)
        return own

    def drop_seen_beyond(self, rooms, baked, own=None):
        """The one owner of which room a landmark the words see stands in (the registry row prop.room): a landmark baked on a side
        whose way leads to a room that bakes the same kind of its own (not placed back towards this one) is that room's, seen through
        the way, and is drawn there only (FIX.465: 108514 Market Square reads "between it and you there is a well", south, and stood a
        second well beside 3890 At the Well's own). Two rooms each seeing the other's keep theirs. Decided on the rooms' final items
        (after the reread's kinds and places), all at once, then dropped: `decided:placement`. Fences, hedges, boulders or cobwebs
        run on through the rooms and stand in both (not landmarks)."""
        back = {'north': 'south', 'south': 'north', 'east': 'west', 'west': 'east'}
        if own is None:
            own = {i: self.landmarks(r) for i, r in baked.items()}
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
            if '_at' in it:
                category, regkey, name = r.records[it['_at']]
                for counter in (self.outcomes[category], self.by_kind[regkey]):
                    counter[name] -= 1
                    counter['decided:placement'] += 1
            self.drop(r, it, ('placement', 'seen through a way'))
            if self.mm[i].get('terrain') in BANKED_TERRAIN and kind_of(it['prop']) in self.on_land:
                self.water_guard[WATER_GUARD[1]][kind_of(it['prop'])] -= 1
            self.items_by[(it['origin'], it['source'], it['builder'])] -= 1
            self.beyond.append({'key': self.keys[i], 'name': self.mm[i].get('name', ''), 'prop': it['prop'], 'there': self.keys[t]})
            rooms[self.keys[i]]['baked_props'] = [{k: v for k, v in x.items() if not k.startswith('_')} for x in r.items]

    def fill_words(self, ctx, read):
        """The word rules' records the reading did not name: kept as `origin: words` where the registry says so."""
        r, seen = ctx['r'], ctx['seen']
        for w in ctx['answer'].get('words', ()):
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
            if not read:
                self.words['dropped'][(kind, 'a room with no reading gets no props (Q3)')] += 1
                r.dropped.append((kind, 'unread room'))
                continue
            if kind in seen.get('suppress', ()):
                self.words['dropped'][(kind, 'a hand layer suppresses the kind')] += 1
                r.dropped.append((kind, 'hand'))
                continue
            if not (row.get('words_fill') or w.get('fill')):
                self.words['dropped'][(kind, 'words_fill is false for the kind in a read room')] += 1
                r.dropped.append((kind, 'words_fill false'))
                continue
            if not self.placement_allowed(ctx, kind):
                continue
            if w.get('source') == 'roof' and room_sky.of_room(ctx['room']) != room_sky.ROOFED:
                self.words['dropped'][(kind, 'no built roof over the room')] += 1
                r.dropped.append((kind, 'no built roof'))
                continue
            beside = '' if w.get('fill') else next((kind_of(it['prop']) for it in r.items if kind_of(it['prop']) in row.get('words_fill_unless', ())), '')
            if beside:
                self.words['dropped'][(kind, 'the room has ' + beside)] += 1
                r.dropped.append((kind, 'the room has ' + beside))
                continue
            if self.rekinded(ctx, w):
                self.words['rekinded'][kind] += 1
                r.dropped.append((kind, 're-kinded by the reading'))
                continue
            self.words['filled'][kind] += 1
            cold = kind == 'campfire' and put_out(kind, {'e': w.get('evidence', '')}, ctx['texts'])
            r.items.append({**({'state': 'out'} if cold else {}), '_read': read, 'prop': item_name(kind, w.get('appearance', ''), side), 'origin': 'words',
                            'builder': row['builder'], 'source': 'words', 'rule': w.get('rule', ''),
                            'evidence': 'words %s (%s): %s' % (w.get('rule', ''), w.get('source', ''), w.get('evidence', ''))})

    def fill_flags(self, ctx, read):
        """The furniture sets of the room's game flags (registry `flag_sets`, tools/props_flag_sets.py), after the
        reading, which wins."""
        r, seen, room = ctx['r'], ctx['seen'], ctx['room']
        have = {kind_of(it['prop']) for it in r.items}
        owned = 'a room with no reading gets no props (Q3)' if not read else \
            'a hand layer owns the room' if seen.get('add') or seen.get('props') else ''

        def place(flag, kind, look):
            row = self.row_of(kind)
            if row['decision'] != 'draw' or kind not in self.kinds:
                raise BakeError('flag set %s names %r, which is not a drawn kind' % (flag, kind))
            if not self.placement_allowed(ctx, kind):
                return False
            self.flag_items[(flag, kind)] += 1
            r.items.append({'prop': item_name(kind, look, ''), 'origin': 'flag', 'builder': row['builder'],
                            'source': 'flag', 'rule': flag, 'evidence': pfs.evidence(flag)})
            return True

        self.flag_skipped.update(pfs.room_sets(self.sets, room, ctx['key'], have, place,
                                               seen.get('suppress', ()), owned, ctx['roofed']))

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
        away = [it for it in r.items if (kept := self.kinds.get(kind_of(it['prop']), NO_KIND).regions) is not None and region not in kept]
        counted_items = [it for it in r.items if it['builder'] != 'opening' and it not in away]
        for it in away + counted_items[self.max_props:]:
            self.drop(r, it, ('placement', 'not in its regions') if it in away else ('over_limit', 'over max_props'))

    def placement_allowed(self, ctx, kind, record=None):
        roofed = ctx['roofed']
        terrain = ctx['room'].get('terrain')
        if ctx['room'].get('shell') and kind in SHELL_CARVES:
            why = CAVE_REFUSED
        elif (roofed and kind in UNDER_A_ROOF_NOT) or (kind in CAVE_ONLY and (not roofed or terrain not in CAVE_TERRAIN)):
            self.sky_dropped[kind] += 1
            why = SKY_REFUSED
        elif terrain in UNDER_WATER_TERRAIN and (kind in self.on_land or kind == 'boat_afloat'):
            self.water_guard[WATER_GUARD[0]][kind] += 1
            why = 'placement', WATER_GUARD[0]
        else:
            return True
        self.record_drop(ctx['r'], kind, why, record)
        return False

    def record_drop(self, r, kind, why, record):
        if record is not None:
            r.records[record][2] = outcome('decided:' + why[0])
        else:
            self.words['dropped'][(kind, why[1])] += 1
            r.dropped.append((kind, why[1]))

    def drop(self, r, it, why):
        r.items.remove(it)
        kind = kind_of(it['prop'])
        self.record_drop(r, kind, why, it.get('_at'))
        if '_at' in it:
            return
        if it['origin'] == 'flag':
            self.flag_items[(it['rule'], kind)] -= 1
        else:
            self.words['filled'][kind] -= 1
            if it.get('rule') == 'contents':
                self.contents_filled[kind] -= 1


def plan(mm, keys, readings, answers, reg, rules, hand=None, regions=None, sets=None, rr7=None, contents=None, people=None):
    """(rooms, report, baked): the layer's rooms (one entry for every room with a stable overlay key), the bake report, and baked: MMapper id -> Room (the diff's input).
    answers: MMapper id -> the word rules' answer (bake/props/word_rules.py); reg: the registry; rules: data/props/rules.json; people: {overlay
    key: the people who built the room} (the store's `people` pieces; a room not in it has none known).
    Raises BakeError on more kinds with no registry row than data/count_bands.json lets warn (unregistered()) or an outcome outside the
    closed set."""
    baker = Baker(mm, keys, readings, reg, rules, hand, regions, sets, rr7, contents, people)
    rooms, baked = {}, {}
    for i in sorted(keys):
        rooms[keys[i]], baked[i] = baker.room(keys[i], i, answers[i])
    baker.drop_seen_beyond(rooms, baked)
    unregistered(baker.unregistered)
    return rooms, baker.report(len(rooms)), baked


def unregistered(kinds):
    """The reading kinds with no registry row ({kind: records}), a counting check (data/count_bands.json registry_kinds): within its
    band a warning on stderr, past it BakeError."""
    verdict, line = count_bands.check('registry_kinds', len(kinds), 'reading kinds with no row in data/props/registry.json: %d %s' % (
        len(kinds), sorted(kinds)[:12]))
    if verdict == 'fail':
        raise BakeError(line)
    if verdict == 'warn':
        print('props: ' + line, file=sys.stderr)


def _report(self, n_rooms):
    """The bake report: every outcome counted, by category and by registry key; the words' fill and drop counts."""
    def table(counter):
        return dict(sorted(counter.items(), key=lambda kv: (-kv[1], str(kv[0]))))
    bad = sorted(o for c in self.outcomes.values() for o in c if o not in OUTCOMES)
    if bad:
        raise BakeError('outcomes outside the declared set: %s' % bad)
    return {
        'rooms baked': n_rooms,
        'outcomes, reading props': table(self.outcomes['prop']),
        'outcomes, feature rows': table(self.outcomes['row']),
        'outcomes, exit kinds': table(self.outcomes['exit']),
        'outcomes, all': table(sum(self.outcomes.values(), collections.Counter())),
        'items by origin / source / builder': {'%s / %s / %s' % k: v for k, v in table(self.items_by).items()},
        'items': sum(self.items_by.values()),
        'contents source: items added by fill_contents, by kind': table(+self.contents_filled),
        SKY_REPORT: table(self.sky_dropped),
        'reading kinds with no registry row (drawn nothing)': table(self.unregistered),
        'by registry key': {k: table(v) for k, v in sorted(self.by_kind.items(), key=lambda kv: -sum(kv[1].values()))},
        'unverified (Y.4b guard) by kind': table(self.skipped_guard),
        **{'reread: ' + k: table(self.reread[k]) for k in REREAD_TALLIES},
        **{k: table(+self.water_guard[k]) for k in WATER_GUARD},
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
