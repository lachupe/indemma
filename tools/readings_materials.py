#!/usr/bin/env python3
"""The readings' wall and floor materials per room as a generated overlay layer (TODO Y.21, with Y.17's first half, the
masonry by culture; docs/readings-proposals/materials.md). Step 1 wrote it as data; step 2 (2026-10-05) loads and draws
it (OverlaySchema.READINGS_MATERIALS_LAYER, MaterialRule, RoomMaterials).

The user (2026-10-04): apply the room readings, "Walls, props, mist, fog, lightning, wall textures, etc". Today every
built wall above ground is the dungeon kit's dressed stone (CaveKit "worked"), every cave wall the cave kit's rock
("natural"), only three regions name a `masonry` (Moria, Isengard worked; the goblin caves natural), and an indoor
floor is the terrain shader's paving. This layer says, per room, what the readings say instead:

  walls     a closed kind: dressed_stone, rough_stone, hewn_rock, living_rock, marble, brick, timber, wattle, earth,
            hide, living_wood
  floor     a closed kind: flagstones, cobbles, tiles, marble, planks, earth, rushes, carpet, rock, sand, broken
            (broken paving: a street's own words say its stones are broken, cracked, missing or under mud)
  family    the CaveKit family a stone kind is drawn with today (living_rock natural, the other stone kinds worked)
  tone      a stone's colour where the words give one: pale, dark, grey, red, warm, green (a palette tint, not a texture)
  culture   who built it, from `provenance.built_by`: dwarven, numenorean, elven, silvan, mannish, dunlending, hobbit,
            orcish, trollish
  state     its wear, from `provenance.state`: ruined, forgotten, abandoned, neglected, worn, and defiled (what
            orcs have spoiled: WallKitRule draws a dwarven hall's walls defiled); kept, lived in or thriving, is
            today's look and not written
  rug       the quote of a rug the room's words name, on a carpet floor (RUG_WORDS): drawn as a rug prop (step 2)
  roof      what a roofed room's ceiling is built of, timber or stone (ARCH.26: RoomCeiling.ceiling_kind() reads it and
            no word): see roof_plan()
  roof_stone  slate or dark_slate where a STONE_OVER sentence names slate or black/dark slate overhead (shares how.roof `named`)
  how       per field, the basis: stated, implied, lore, desc (a keyword in the room's own words), building (from a
            room of the same building), region (a guess the region or the area agrees with), and for a roof only: named (the
            room's own words put stone overhead: the elven and silvan ceiling layers of data/house_kit/ceilings.json
            draw it as cut stone, where `desc` keeps their plaster)

Sources, the reader's basis first (stated > implied > guess): the walls from `built.walls_inside`, then
`built.material` (only where the room has walls, or its quote names a wall or a building; never a bridge's, a
statue's or a door's), then a keyword pass over the room's own description; the floor from `built.floor_material`,
then `verdicts.ground`, then the description. Each value is free prose, so a keyword pass turns it into a kind: the
first material named in it wins ("stone and timber" is stone), its finish (rough, hewn, dressed) and the room's
context (a cave or a building) pick among the stone kinds. A guess is dropped unless the region's `masonry` or the
quoted majority of its area agrees. MMapper's terrain is a hard fact (never re-derived from the words): a room of
INDOORS, CAVERN or TUNNEL has walls; a cave's (CAVERN, TUNNEL) walls are never timber, wattle, hide or living wood;
a cave floor of rock and an outdoor floor of natural ground (grass, dirt, rock) are the terrain's own and not
written -- but a room of water (WATER, SHALLOW, RAPIDS) keeps a bed of sand or gravel its words name (the water.bed fact: else
the terrain's own silt), and a town's street (terrain CITY under the sky), whose terrain is paving, keeps earth, sand and gravel, and broken paving where its words say so (FIX.116: MaterialRule.street_floor() reads it). An indoor room with no walls of its own takes the nearest stated walls of its building (rooms joined
through exits, all with walls, in one area, within three steps; never down into a cellar, basement or room beneath, whose dug walls are not the house's, and never
between an indoor room and a tunnel or cavern under it, either way: the passage leads to another building). A room in a tent
(house_type.in_a_tent()) whose words name no wall material has hide walls, whatever a guess says, borrows none from its building
and lends none. Culture and state are written only for a room with
something built (walls or a floor of a built kind, or a `built` row); guesses are dropped.

Each room's `materials` carries its own `evidence` (the quotes behind each field). MapOverlay.DEFAULTS lays the layer
under readings.json and every hand layer; OverlaySchema validates `materials` against this vocabulary.

  python3 tools/readings_materials.py [--map=$MUME_MAP]
      [--out=data/overlays/readings_materials.json] [--report=<file.json>] [--dry-run]
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.room_rules.room_facts import words as word_lists  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.room_rules.side_records.house_type import in_a_tent  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.rooms import room_floors  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_materials.json')
DWARVEN_FLOOR_WORDS = os.path.join(rr.ROOT, 'data', 'vocab', 'dwarven_floor_words.json')
REGIONS = os.path.join(rr.ROOT, 'data', 'overlays', 'regions.json')
PLACES = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_places.json')

WALLS = ('dressed_stone', 'rough_stone', 'hewn_rock', 'living_rock', 'marble', 'brick', 'timber', 'wattle', 'earth',
         'hide', 'living_wood')
FLOORS = ('flagstones', 'cobbles', 'tiles', 'marble', 'planks', 'earth', 'rushes', 'carpet', 'rock', 'sand', 'gravel',
          'broken')
STONE_WALLS = {'dressed_stone': 'worked', 'rough_stone': 'worked', 'hewn_rock': 'worked', 'living_rock': 'natural',
               'marble': 'worked', 'brick': 'worked'}
MATERIAL_OF_WALLS = {'timber': 'wood', 'earth': 'earth', **{kind: 'stone' for kind in STONE_WALLS if kind != 'brick'}}
CULTURES = ('dwarven', 'numenorean', 'elven', 'silvan', 'mannish', 'dunlending', 'hobbit', 'orcish', 'trollish')
STATES = ('ruined', 'forgotten', 'abandoned', 'neglected', 'worn', 'defiled')
QUOTED = ('stated', 'implied')
CAVES = {'CAVERN', 'TUNNEL'}
NOT_IN_CAVES = {'timber', 'wattle', 'hide', 'living_wood'}
BUILDING_FLOOR_TERRAINS = ('INDOORS', 'CITY', 'ROAD')
STRUCTURAL_FLOORS = {'flagstones', 'cobbles', 'tiles', 'marble', 'planks'}
BUILT_FLOORS = {'flagstones', 'cobbles', 'tiles', 'marble', 'planks', 'rushes', 'carpet', 'broken'}
BUILDING_STEPS = 3
CELLAR_NAME = re.compile(r'\b(?:cellar|basement|undercroft|beneath|underneath)\b', re.I)
ROOF_WORDS = os.path.join(rr.ROOT, 'data', 'vocab', 'roof_words.json')
ROOFS = ('timber', 'stone')
ROOF_STONES = ('slate', 'dark_slate')
# The roof (roof_plan()): how many rooms of its building a silent room asks, and how clearly its area's rooms must say
# stone (at least AREA_STONE of them, AREA_LEAN times as many as say wood) for a silent room there to be vaulted.
ROOF_ASKED = 12
AREA_STONE = 4
AREA_LEAN = 2.0
# Walls that say the building is wood (no stone family, so masonry_of() cannot tell the ceiling: a timber roof).
WOOD_WALLS = {'timber', 'wattle', 'living_wood'}
EVIDENCE = 'reading (Y.21): '
QUOTE_MOST = 60

# The materials a wall is made of, as the words name them; the first named in a text wins.
MATERIAL_WORDS = [
    ('marble', r'marble|alabaster'),
    ('brick', r'bricks?|brickwork'),
    ('hide', r'canvas|hides?|leather|skins|tent|felt'),
    ('living_wood', r'living (?:wood|trees?)|woven (?:branches|boughs|roots)|bowers?|hollow (?:of )?(?:a |the )?(?:tree|trunk)'),
    ('wattle', r'wattle|daub|plaster(?:ed)?|whitewash(?:ed)?'),
    ('timber', r'timbers?|timbered|wood(?:en)?|logs?|planks?|boards?|panel(?:l?ed|l?ing|s)?(?! (?:with|of) (?:slates?|slabs?|tiles?)\b)|oak(?:en)?|pine|beams?'),
    ('earth', r'earth(?:en)?|dirt|mud|clay|turf|soil|loam'),
    ('stone', r'stones?|stonework|masonry|ashlar|blocks?|slabs?|cobbles?|flagstones?'),
    ('rock', r'rock|rocky|granite|basalt|limestone|sandstone|travertine|slate|obsidian|flint|chalk'),
]
ROUGH = r'rough|crude|jagged|uneven|untooled|unhewn|dry[ -]?stone|natural|craggy|raw|unworked|piled'
HEWN = r'hewn|hewed|carved|cut (?:into|from|out of|in)|chisel+ed|delved|excavated|smooth|polished|worked|tooled|dug'
DRESSED = r'dressed|blocks?|slabs?|ashlar|masonry|stonework|mortar|fitted|courses|bricks?|tiles?|tiled|faced|squared|cut stones?'
TONES = [('pale', r'white|pale|ivory|limestone|chalk|alabaster'), ('dark', r'black|dark|basalt|slate|obsidian|jet'),
         ('red', r'red|rust|crimson'), ('warm', r'yellow|golden|brown|tan|sandstone|honey'), ('green', r'green'),
         ('grey', r'gr[ae]y|granite|silver')]
# Things a `built.material` row names that are not the room's walls.
NOT_WALLS = (r'bridge|statue|fence|door|gate|bench|table|bed|headboard|chest|cart|wagon|boat|ship|raft|ladder|sign|'
             r'post|pole|bar|counter|shelf|shelves|chair|stool|throne|altar|coffin|sarcophag|barrel|crate|box|cage|'
             r'well|pillar|column|stair|step|bucket|tool|weapon|anvil|forge|kiln|oven|stove|hearth|fireplace|chimney|'
             r'lamp|torch|lantern|cross|monument|obelisk|cairn|marker|milestone|grave|tomb|road|path|trail|pier|dock|'
             r'jetty|palisade|railing|rail|bowl|cup|plate|furniture|desk|cabinet|wardrobe|loom|wheel|chain|bars?\b')
FLOORISH = r'floor|flooring|floorboard|ground|paved|paving|underfoot|tiled floor|street|courtyard|yard|square|plaza'
WALLISH = (r'walls?|building|house|hut|cabin|hall|room|chamber|tower|cottage|shack|shed|lodge|inn|tavern|shop|store|'
           r'temple|keep|fort|castle|ruin|tent|smial|interior|structure|built|constructed|made of|panel')
# The room's own words: phrases that say what its walls or its floor are.
DESC_WALLS = re.compile(r'\b(?:(?:[a-z-]+ ){0,2}walls?\b(?: (?:are|is|of|made of|built of|built from|consist of|'
                        r'formed of|carved from|hewn from|cut from|lined with|panelled with|covered with)){1,2}'
                        r'(?: [a-z-]+){1,3}|(?:[a-z-]+[ ,]+){1,3}walls?\b)')
DESC_FLOOR = re.compile(r'\b(?:(?:[a-z-]+ ){1,2}(?:floor(?:ing)?|floorboards)\b|(?:floor(?:ing)?|ground) (?:is|are|of|'
                        r'made of|covered (?:in|with)|strewn with|laid with|paved with)(?: [a-z-]+){1,3}|'
                        r'floorboards|flagstones|flagged floor|rushes(?! (?:past|by|through|into|down|out|along|over|across|up|towards?)\b)|'
                        r'carpets?|rugs?)\b')
FLOOR_OR_ROOF_OF = re.compile(r'\b(?:floor|flooring|roof|ceiling) (?:(?:is|are) )?(?:(?:made|composed|formed|built) )?of (?:[a-z-]+,? ){0,3}$')
FLOOR_WORDS = [
    ('marble', r'marble'),
    ('tiles', r'tiles?|tiled|mosaic'),
    ('carpet', r'carpets?|carpeted|rugs?|furs?|skins|pelts'),
    ('rushes', r'rushes|straw|hay|sawdust|reeds'),
    ('planks', r'planks?|boards?|floorboards|wood(?:en)?|timber|oak(?:en)?|slats|talan|deck'),
    ('cobbles', r'cobbles?|cobblestones?|cobbled'),
    ('flagstones', r'flagstones?|flags|flagged|paving|paved|slabs?|stone|polished stone|granite|limestone|obsidian|'
                   r'slate|basalt|steps|hewn'),
    ('earth', r'earth(?:en)?|dirt|mud|clay|soil|dry_earth|humus|peat|loam|dust|guano|ash'),
    ('sand', r'sand|silt'),
    ('gravel', r'gravel(?:led|ly)?|pebbles?|pebbly|shingle|crushed stones?'),
    ('rock', r'rock|rocky|scree|rubble|stones|boulders'),
]
NATURAL_GROUND = {'earth', 'rock', 'sand', 'gravel'}
STREET_GROUND = {'earth', 'sand', 'gravel'}
WATER_TERRAINS = set(vocab.terrain('water'))
BED_GROUND = set(room_floors.BEDS)
# Broken paving, in a sentence of the street's own words: its stones damaged, or under mud. Read only where the street's
# floor is stone (flagstones, cobbles), or where stones are said to lie under mud (A Small Square, 21424: "a few stones
# poke out of the mud ... once, this road was paved with cobblestone").
_PAVE = r'(?:paving(?: ?stones)?|paved (?:street|road|way|square)|pavement|cobbl\w*|flagstones?|stones)'
_DAMAGE = r'(?:broken|cracked|crumbl\w*|shattered|splintered|missing|loose|upturned|heaved|potholes?)'
_UNDER = (r'(?:covered (?:with|in|by)|buried (?:in|under)|sunk(?:en)? in|obscured by|poke out of|poking out of|'
          r'half[- ]buried in) (?:[\w-]+ ){0,2}(?:mud|dirt|earth|filth|muck|gunk)')
_WORDS = r"(?:[\w'-]+ ){0,4}"
BROKEN_RX = re.compile(r'\b%s (?:are |is |have |has |lie |now )?%s%s\b|\b%s (?:[\w-]+ )?%s\b' % (
    _PAVE, _WORDS, _DAMAGE, _DAMAGE, _PAVE))
UNDER_MUD_RX = re.compile(r'\b%s %s%s' % (_PAVE, _WORDS, _UNDER))
STONE_STREET = {'flagstones', 'cobbles'}
STREET_KINDS = STREET_GROUND | {'broken'}
# A rug the room's words name (the user, 2026-10-04: "carpets as rug props where named", Y.21 step 2): a carpet floor
# whose reader's quote, stated or implied, names a rug, a carpet, a mat or a fur and stands in the room's own words.
# "A carpet of leaves", "carpeted with moss" are no rugs.
RUG_WORDS = r'rugs?|carpets?|carpeting|carpeted|mats?|furs?|skins|pelts?'
NOT_A_RUG = re.compile(r'\bcarpet(?:s|ed|ing)? (?:of|with|by)\b')
CULTURE_OF = {'dwarven': 'dwarven', 'numenorean': 'numenorean', 'dunedain': 'numenorean', 'arnorian': 'numenorean',
              'gondorian': 'numenorean', 'elven': 'elven', 'elven_noldor': 'elven', 'elven_sindar': 'elven',
              'elven_silvan': 'silvan', 'mannish': 'mannish', 'mannish_bree': 'mannish', 'mannish_beorning': 'mannish',
              'mannish_rohirrim': 'mannish', 'mannish_dunlending': 'dunlending', 'hobbit': 'hobbit',
              'orcish': 'orcish', 'trollish': 'trollish'}
STATE_OF = {'ruined': 'ruined', 'collapsed': 'ruined', 'destroyed': 'ruined', 'long_forgotten': 'forgotten',
            'forgotten': 'forgotten', 'abandoned': 'abandoned', 'neglected': 'neglected', 'worn': 'worn',
            'defiled': 'defiled', 'lived_in': 'kept', 'thriving': 'kept', 'kept': 'kept'}
# A kept place (lived in, thriving) is today's look: counted, not written.
CULTURE_BASES = ('stated', 'implied', 'lore')


def _rx(pattern, plural=False):
    return re.compile(r'\b(?:%s)%s\b' % (pattern, '(?:s|es)?' if plural else ''))


MATERIAL_RX = [(k, _rx(p)) for k, p in MATERIAL_WORDS]
FAMILY_OF_WORD = {**{kind: kind for kind, _ in MATERIAL_WORDS}, 'marble': 'stone', 'brick': 'stone', 'rock': 'stone', 'timber': 'wood', 'living_wood': 'wood'}
INSIDE_TREE_RX = re.compile(r'\binside (?:a|an|the) (?:[\w-]+ ){0,3}?(?:tree|trunk|oak)\b', re.I)
HOUSE_RX = re.compile(r'\b(?:building|house|structure|tower|cottage|hut|cabin|keep)s?\b')
FLOOR_RX = [(k, _rx(p)) for k, p in FLOOR_WORDS]
GRAVEL_RX = dict(FLOOR_RX)['gravel']
TONE_RX = [(k, _rx(p)) for k, p in TONES]
NATURAL_RX = re.compile(r'\bnatural(?:ly)?\b')
ROUGH_RX, HEWN_RX, DRESSED_RX = _rx(ROUGH), _rx(HEWN), _rx(DRESSED)
RUG_RX = _rx(RUG_WORDS)
NOT_WALLS_RX, WALLISH_RX, FLOORISH_RX = _rx(NOT_WALLS, True), _rx(WALLISH, True), _rx(FLOORISH, True)


def text_of(value):
    """A reading's free value as one lower-case text: a string, a list of strings, or a dict's values."""
    if isinstance(value, dict):
        value = ' '.join(str(v) for v in value.values() if isinstance(v, (str, int, float)))
    elif isinstance(value, list):
        value = ' '.join(text_of(v) for v in value)
    return str(value or '').lower().replace('_', ' ')


def first_named(text, table):
    """The kind of the table whose word comes first in `text`, or None."""
    best = None
    for kind, rx in table:
        m = rx.search(text)
        if m and (best is None or m.start() < best[0]):
            best = (m.start(), kind)
    return best[1] if best else None


def house_quoted(text, quote):
    """The quote in the value's stead where it names a house and one material, which the value lists after another."""
    said = {FAMILY_OF_WORD[kind] for kind, rx in MATERIAL_RX if rx.search(quote)}
    first = first_named(text, MATERIAL_RX)
    if len(said) != 1 or first is None or not HOUSE_RX.search(quote) or FAMILY_OF_WORD[first] in said:
        return text
    return quote if said <= {FAMILY_OF_WORD[kind] for kind, rx in MATERIAL_RX if rx.search(text)} else text


def tone_of(text):
    return first_named(text, TONE_RX)


NAMED_ROCK = _rx(r'granite|basalt|limestone|sandstone|travertine|slate|obsidian|flint|chalk')


def wall_kind(text, cave, finish='', under_rock=False):
    """The wall kind the words name, or None. The material is the first one `text` names; its finish (rough, hewn,
    dressed) is read from `text` and `finish` (the quote round it). In a cave (CAVERN, TUNNEL, a cave's landform) rock
    is the living rock unless hewn; under rock elsewhere (a dwarven hall) rock is hewn; in a building plain rock is
    rough stone and a named stone (granite, basalt) dressed."""
    material = first_named(text, MATERIAL_RX)
    both = text + ' ' + finish
    rough, hewn, dressed = ROUGH_RX.search(both), HEWN_RX.search(both), DRESSED_RX.search(both)
    if material is None:
        # "rough", "smooth and polished": a finish alone says stone of the room's own kind.
        if ROUGH_RX.search(text):
            return 'living_rock' if cave else 'rough_stone'
        if HEWN_RX.search(text):
            return 'hewn_rock' if cave or under_rock else 'dressed_stone'
        return None
    if material not in ('stone', 'rock'):
        return material
    if dressed and not rough:
        return 'dressed_stone'
    if cave:
        if hewn and not rough:
            return 'hewn_rock'
        return 'living_rock' if material == 'rock' or rough else 'hewn_rock'
    if under_rock and NATURAL_RX.search(text):
        return 'living_rock'
    if rough:
        return 'rough_stone'
    if hewn or under_rock:
        return 'hewn_rock' if material == 'rock' else 'dressed_stone'
    if material == 'rock' and not NAMED_ROCK.search(text):
        return 'rough_stone'
    return 'dressed_stone'


def floor_kind(text, cave=False):
    """The floor kind the words name; in a cave plain stone is the cave's rock, not flags somebody laid."""
    kind = first_named(text, FLOOR_RX)
    if cave and kind == 'flagstones' and not re.search(r'flag|pav|slab|tile|hewn|steps|polished|laid|worked', text):
        return 'rock'
    return kind


def has_walls(room, reading):
    """MMapper's terrain first (a hard fact), then the reading's indoors and sky."""
    if room_sky.covered(room_sky.of_room(room)):
        return True
    v = reading.get('verdicts') or {}
    indoors, sky = v.get('indoors'), v.get('sky')
    if isinstance(indoors, list) and indoors and indoors[0] is True and (len(indoors) < 2 or indoors[1] != 'guess'):
        return True
    return isinstance(sky, list) and bool(sky) and sky[0] in ('roofed', 'under_rock') and \
        (len(sky) < 2 or sky[1] != 'guess')


def in_cave(room, reading):
    if room['terrain'] in CAVES:
        return True
    v = reading.get('verdicts') or {}
    land = v.get('landform')
    if isinstance(land, list) and bool(land) and land[0] in ('cave', 'cavern', 'tunnel', 'mine', 'burrow'):
        return True
    return natural_cave(room, reading) is not None


# A natural cave the map calls INDOORS (FIX.482; the user, 2026-11-13, of 17827 A Small Cave, paved and walled like a house:
# "this is a cave, not an indoors building"). MMapper's INDOORS says only that the room is under a roof or under rock; which
# of the two, its words say. It is a cave by any of these, the strongest first:
#   name      its name names a natural cave (CAVE_NAME: cave, cavern, grotto, crack, cleft, fissure, crevice, den, lair, burrow)
#   reading   its reading's `place.kind` is one (CAVE_KINDS), stated or implied
#   dug       its name names a tunnel (DUG_NAME) and no builder is quoted (`provenance.built_by` stated or implied, other than
#             natural or unknown): a tunnel is built only where its words say who dug it; or its reading's `place.kind` is a
#             tunnel, a mine, a passage or a shaft (DUG_KINDS) its reading says nobody built (`built_by` natural, quoted)
# unless its own words (name and description) say it was built or cut by hand (BUILT_CAVE: hewn, carved, masonry, paved,
# planks, a dwarven mine, dwarves who dug it, a sewer, blocks of stone, rock carved out ...), or its name names a building and no cave (BUILDING_NAME: a Basement, a Ruined Prison, Ippo's Barrack
# stand in a cave system and are rooms of it). Such a room is rock (plan()): walls of living rock, the natural family, a floor
# of rock, no roof of boards; MapOverlay.resolve() makes its masonry natural (MaterialRule.masonry_of()), so its faces are the
# cave kit's (KitFace.of()), its ceiling the rock (RoomCeiling.kind_of()) and its paved floor rock (RoomMaterials.dress_floor()).
# Exits still decide passage; nothing here opens or closes a side. tools/room_record_checks.py counts a cave drawn built.
CAVE_NAME = re.compile(r'\b(?:caves?|caverns?|grottos?|grottoes|cracks?|clefts?|fissures?|crevices?|crevasses?|dens?|lairs?|'
                       r'burrows?)\b', re.I)
DUG_NAME = re.compile(r'\btunnels?\b', re.I)
CAVE_KINDS = {'cave', 'cavern', 'grotto', 'den', 'lair', 'burrow', 'crevice', 'cleft', 'fissure', 'crack'}
DUG_KINDS = {'tunnel', 'mine', 'passage', 'shaft'}
NO_BUILDER = {'natural', 'unknown', 'beasts', 'animals', 'none', ''}
BUILT_CAVE = re.compile(r'\b(?:hewn|hewed|chisel+ed(?! by water)|masonry|mortar(?:ed)?|bricks?|brickwork|stonework|ashlar|paved|'
                        r'paving|flagstones?|flagged|tiled|(?<!naturally )built|constructed|panell?ed|planks?|floorboards|'
                        r'sewers?|blocks? of stone|stone blocks?|'
                        r'dwarven (?:mine|halls?|work|tunnels?|roads?|passages?|delvings?|masonry|stone|doors?|gates?)|'
                        r'(?:dwarves|dwarfs) (?:used|built|dug|delved|carved|hewed|mined|worked|made)|'
                        r'(?:carved|cut|hewn) from|(?:carved|cut|dug) (?:out )?(?:of|into|in) (?:the )?(?:solid |living )?(?:rock|stone)\b'
                        r'(?! (?:mountain )?wall))', re.I)
WATER_SHAPED = re.compile(r'\b(?:mou?lded|worn|carved|smoothe?d|shaped|eroded|hollowed|polished|formed)\b[^.]{0,30}?\bby '
                          r'(?:(?:the|a) )?(?:[a-z]+ )?(?:water|river|sea|stream|flow|current|waves)\b|'
                          r'\bwater[- ](?:worn|polished|carved|smoothed|mou?lded)\b', re.I)
CAVE_EVIDENCE = ('name "', 'place ')     # natural_cave()'s evidence: what the rule alone says
TENT_EVIDENCE = 'a tent: '
BUILDING_NAME = re.compile(r'\b(?:house|home|hut|cottage|cabin|barn|stables?|inn|tavern|lodge|shed|tent|halls?|towers?|castle|'
                           r'farm\w*|mill|shop|store|smithy|forge|kitchen|bedroom|church|temple|shrine|barracks?|guardhouse|'
                           r'outpost|porch|courtyard|dwelling|building|cellar|basement|rooms?|prison|loft|office|sheepfold|'
                           r'mathom-house)\b', re.I)


def natural_cave(room, reading=None):
    """(basis, evidence) where room `room` (rr.load()'s: name, desc, terrain) of terrain INDOORS is a natural cave by its name
    or its reading (`reading`, rr-6's, or None) and its words say nothing built (the comment above), else None."""
    if room.get('terrain') != 'INDOORS':
        return None
    name, desc = room.get('name') or '', room.get('desc') or ''
    if BUILT_CAVE.search(name) or BUILT_CAVE.search(desc):
        return None
    if CAVE_NAME.search(name):
        return 'desc', 'name "%s"' % name
    if BUILDING_NAME.search(name):
        return None
    feats = (reading or {}).get('features') or []
    said_by = [text_of(f[2]).split(' ')[0] for f in feats if f[0] == 'provenance' and f[1] == 'built_by' and len(f) > 3
               and f[3] in QUOTED]
    builder = any(who not in NO_BUILDER for who in said_by)
    for f in feats:
        if f[0] != 'place' or f[1] != 'kind' or len(f) < 4 or f[3] not in QUOTED:
            continue
        kind = text_of(f[2])
        if kind in CAVE_KINDS or (kind in DUG_KINDS and 'natural' in said_by and not builder):
            return f[3], 'place %s%s' % (kind, ' "%s"' % clip(f[4]) if len(f) > 4 and f[4] else '')
    if DUG_NAME.search(name) and not builder:
        return 'desc', 'name "%s"' % name
    return None
    name, desc = room.get('name') or '', room.get('desc') or ''
    if BUILT_CAVE.search(name) or BUILT_CAVE.search(desc):
        return None
    m = CAVE_NAME.search(name)
    if m:
        return 'desc', 'name "%s"' % name
    if BUILDING_NAME.search(name):
        return None
    feats = (reading or {}).get('features') or []
    built_by = next((text_of(f[2]) for f in feats if f[0] == 'provenance' and f[1] == 'built_by'), '')
    for f in feats:
        if f[0] != 'place' or f[1] != 'kind' or len(f) < 4 or f[3] not in QUOTED:
            continue
        kind = text_of(f[2])
        if kind in CAVE_KINDS or (kind in DUG_KINDS and built_by == 'natural'):
            return f[3], 'place %s%s' % (kind, ' "%s"' % clip(f[4]) if len(f) > 4 and f[4] else '')
    return None


def water_shaped(room):
    name, desc = room.get('name') or '', ' '.join((room.get('desc') or '').split())
    return bool(WATER_SHAPED.search(desc)) and not (BUILT_CAVE.search(name) or BUILT_CAVE.search(desc))


def rows(reading, group, field):
    for row in reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 4 and row[0] == group and row[1] == field:
            yield row[2], row[3], str(row[4]) if len(row) > 4 else ''


ORDER = {'stated': 0, 'desc': 1, 'implied': 2, 'lore': 3, 'context': 4, 'guess': 5}


def clip(text):
    return text if len(text) <= QUOTE_MOST else text[:QUOTE_MOST - 3].rstrip() + '...'


def said(value, quote):
    """What the evidence shows: the reader's value and, where it says more, its quote (quotes are a few words)."""
    text = clip(text_of(value).strip())
    quote = clip(quote.replace('\n', ' ').strip())
    if not quote or quote.lower() == text:
        return '"%s"' % (quote or text)
    return '%s: "%s"' % (text, quote) if text else '"%s"' % quote


def names_a_floor(context):
    return bool(FLOORISH_RX.search(context)) and not re.search(r'\bwalls?\b', context)


def of_the_floor_or_roof(room, quote):
    said = ' '.join(quote.lower().split()).strip(' .')
    words = ' '.join(room.get('desc', '').lower().split())
    at = words.find(said) if said else -1
    if at < 0 or re.search(r'\bwalls?\b', said):
        return False
    lead = words[:at].split('. ')[-1]
    return bool(FLOOR_OR_ROOF_OF.search(lead)) and not re.search(r'\bwalls?\b', lead)


def walls_named(room):
    """(kind material, match) where an indoor room's words name its walls as one of timber, earth or stone, else None."""
    if room['terrain'] != 'INDOORS':
        return None
    hits = [(material, word_lists.walls_said(material, room['desc'])) for material in ('wood', 'earth', 'stone')]
    named = [(material, m) for material, m in hits if m]
    return named[0] if len(named) == 1 else None


def walls_of(room, reading, count):
    """(kind, basis, evidence, tone) of the room's walls from its reading and words, or None."""
    walled, cave = has_walls(room, reading), in_cave(room, reading)
    sky = (reading.get('verdicts') or {}).get('sky')
    under = isinstance(sky, list) and bool(sky) and sky[0] == 'under_rock'
    found = []
    for value, basis, quote in rows(reading, 'built', 'walls_inside'):
        kind = wall_kind(house_quoted(text_of(value), quote.lower()), cave, quote.lower(), under)
        if kind:
            found.append((kind, basis, said(value, quote), tone_of(text_of(value) + ' ' + quote.lower())))
    for value, basis, quote in rows(reading, 'built', 'material'):
        context = quote.lower()
        text = house_quoted(text_of(value), context)
        if names_a_floor(context) or of_the_floor_or_roof(room, context):
            count['walls: a material of the floor (taken for the floor)'] += 1
            continue
        if NOT_WALLS_RX.search(context) and not re.search(r'\bwalls?\b', context):
            count['walls: a material of something else (a bridge, a statue, a door)'] += 1
            continue
        if not walled and not WALLISH_RX.search(context):
            count['walls: a material outdoors with no wall or building named'] += 1
            continue
        named = first_named(text, MATERIAL_RX) is not None
        kind = wall_kind(text if named else text + ' ' + context, cave, context, under)
        if kind:
            found.append((kind, basis, said(value, quote), tone_of(text + ' ' + context)))
    if walled:
        for m in DESC_WALLS.finditer(room['desc'].lower().replace('\n', ' ')):
            phrase = m.group(0)
            if first_named(phrase, MATERIAL_RX) is None or NOT_WALLS_RX.search(phrase):
                continue
            kind = wall_kind(phrase, cave, '', under)
            if kind:
                found.append((kind, 'desc', '"%s"' % phrase.strip(), tone_of(phrase)))
                break
    if INSIDE_TREE_RX.search(room['name']) and any(FAMILY_OF_WORD.get(f[0], 'stone') == 'stone' or f[0] in ('dressed_stone', 'rough_stone', 'hewn_rock') for f in found):
        found = [('living_wood', 'desc', 'name "%s"' % room['name'], None)]
    found.sort(key=lambda f: ORDER.get(f[1], 6))
    named = walls_named(room)
    cave_said = natural_cave(room, reading)
    tent = walled and not cave and in_a_tent([(room['name'], room['desc'])])
    for kind, basis, evidence, tone in found:
        if tent and basis in ('guess', 'context'):
            continue
        if room['terrain'] in CAVES and kind in NOT_IN_CAVES:
            count['walls: %s in a cave (the terrain says rock)' % kind] += 1
            continue
        if cave_said and kind in NOT_IN_CAVES and not re.search(r'\bwalls?\b', evidence):
            # a natural cave's wood its words do not call its walls is a door or a prop (FIX.482: 5134 "ancient oak, bound in")
            count['walls: %s of a natural cave the map calls INDOORS, no wall named' % kind] += 1
            continue
        if cave_said and kind == 'hewn_rock':
            # smooth, polished or dug walls of a natural cave whose words name no hand that cut them: its own rock (FIX.482)
            count['walls: hewn rock of a natural cave the map calls INDOORS, no word of cutting: living rock'] += 1
            kind = 'living_rock'
        if kind == 'hewn_rock' and water_shaped(room):
            count['walls: hewn rock the words say water shaped: living rock'] += 1
            kind = 'living_rock'
        quote = evidence.partition('"')[2].lower()
        if named and MATERIAL_OF_WALLS.get(kind, named[0]) != named[0] and not re.search(r'\bwalls?\b', quote):
            phrase = named[1].group(0).lower()
            count['walls: the words name the walls another material than the reading'] += 1
            return ('timber' if named[0] == 'wood' else wall_kind(phrase, cave, '', under)), 'desc', '"%s"' % phrase, tone_of(phrase)
        return kind, basis, evidence, tone
    # A natural cave the map calls INDOORS whose words name no walls of their own: the living rock (natural_cave(), FIX.482).
    if cave_said:
        count['walls: living rock of a natural cave the map calls INDOORS'] += 1
        return 'living_rock', cave_said[0], cave_said[1], None
    if tent:
        return 'hide', 'implied', '%s"%s"' % (TENT_EVIDENCE, room['name']), None
    if room['terrain'] == 'INDOORS':
        for kind, material in (('timber', 'wood'), ('earth', 'earth')):
            m = word_lists.walls_said(material, room['desc'])
            if m:
                return kind, 'desc', '"%s"' % m.group(0).lower(), tone_of(m.group(0).lower())
    return None


def street(room, reading):
    """Whether the room is a town's street: terrain CITY with no walls (has_walls())."""
    return room['terrain'] == 'CITY' and not has_walls(room, reading)


def street_floor(room, kind, value, evidence):
    """(kind, evidence) of a town street's floor as its words say (STREET_GROUND, broken), or None for no floor."""
    words = room['desc'].lower().replace('\n', ' ')
    under = UNDER_MUD_RX.search(words)
    broken = BROKEN_RX.search(words) if kind in STONE_STREET else None
    if broken or under:
        return 'broken', '"%s"' % (broken or under).group(0)
    if kind in BUILT_FLOORS or kind in STREET_GROUND:
        return kind, evidence
    return None


def floor_of(room, reading, count):
    """(kind, basis, evidence) of the room's floor, or None; a terrain's own floor is not written."""
    walled, cave = has_walls(room, reading), in_cave(room, reading)
    on_street = street(room, reading)
    found = []
    for field in ('floor_material', 'floor'):
        for value, basis, quote in rows(reading, 'built', field):
            kind = floor_kind(text_of(value), cave)
            if kind:
                found.append((kind, basis, said(value, quote), value))
    for value, basis, quote in rows(reading, 'built', 'material'):
        if names_a_floor(quote.lower()):
            kind = floor_kind(text_of(value), cave)
            if kind:
                found.append((kind, basis, said(value, quote), value))
    ground = (reading.get('verdicts') or {}).get('ground')
    if isinstance(ground, list) and ground:
        kind = floor_kind(text_of(ground[0]), cave)
        if kind:
            found.append((kind, ground[1] if len(ground) > 1 else 'guess',
                          'ground ' + said(ground[0], str(ground[2]) if len(ground) > 2 else ''), ground[0]))
    if walled:
        for m in DESC_FLOOR.finditer(room['desc'].lower().replace('\n', ' ')):
            kind = floor_kind(m.group(0), cave)
            if kind:
                found.append((kind, 'desc', '"%s"' % m.group(0).strip()))
                break
    found = [f if len(f) == 4 else f + (f[0],) for f in found]
    found.sort(key=lambda f: ORDER.get(f[1], 6))
    for kind, basis, evidence, value in found:
        if kind == 'rock' and GRAVEL_RX.search(text_of(value) + ' ' + evidence.lower()):
            kind = 'gravel'
        if on_street:
            laid = street_floor(room, kind, value, evidence)
            if laid is None:
                count['floor: no floor of its own on a street (%s)' % kind] += 1
                continue
            if laid[0] != kind:
                count['floor: a street\'s %s read as %s' % (kind, laid[0])] += 1
            return laid[0], 'desc' if laid[0] == 'broken' and kind != 'broken' else basis, laid[1]
        if cave and kind == 'rock' and room['terrain'] != 'INDOORS':
            count['floor: rock in a cave (the terrain\'s own)'] += 1
            return None
        if not walled and room['terrain'] in WATER_TERRAINS and kind in BED_GROUND:
            count['floor: the bed under a water room (%s)' % kind] += 1
            return kind, basis, evidence
        if not walled and kind not in BUILT_FLOORS:
            count['floor: natural ground outdoors (the terrain\'s own)'] += 1
            return None
        return kind, basis, evidence
    # A natural cave the map calls INDOORS, whose own floor would be the paving (FIX.482): rock where its words name no floor.
    cave_said = natural_cave(room, reading)
    if cave_said:
        count['floor: rock of a natural cave the map calls INDOORS'] += 1
        return 'rock', cave_said[0], cave_said[1]
    return None


def rug_of(room, floor):
    """The quote of a rug the room's words name (RUG_WORDS), or None: the floor `floor` (floor_of()) must be a carpet the
    reader quoted (stated or implied), and the quote must be in the room's name, description or contents."""
    kind, basis, evidence = floor
    if kind != 'carpet' or basis not in QUOTED:
        return None
    found = re.search(r'"([^"]*)"\s*$', evidence)
    quote = found.group(1).strip() if found else ''
    if quote.endswith('...'):
        quote = quote[:-3].rstrip()
    low = ' '.join(quote.lower().split())
    words = ' '.join(' '.join((room.get('name', ''), room.get('desc', ''), room.get('contents', ''))).lower().split())
    if not low or not RUG_RX.search(low) or NOT_A_RUG.search(low) or low not in words:
        return None
    return clip(quote)


def culture_of(reading):
    for value, basis, quote in rows(reading, 'provenance', 'built_by'):
        who = value.get('who') if isinstance(value, dict) else value
        culture = CULTURE_OF.get(str(who or ''))
        if culture and basis in CULTURE_BASES:
            what = value.get('what') if isinstance(value, dict) else ''
            return culture, basis, quote, str(what or '')
    return None


def state_of(reading):
    for value, basis, quote in rows(reading, 'provenance', 'state'):
        state = STATE_OF.get(str(value or ''))
        if state and basis in QUOTED:
            return (state, basis, quote) if state in STATES else None
    return None


def built_something(reading):
    return any(isinstance(row, list) and row and row[0] == 'built' for row in reading.get('features') or [])


def keep_guess(kind, family_of_region, area_majority):
    """A guessed kind stays only where the region's masonry or the area's quoted majority agrees with it."""
    return (family_of_region and STONE_WALLS.get(kind) == family_of_region) or area_majority == kind


def legend_spaces(path=None):
    path = path or os.path.join(rr.ROOT, 'data', 'overlays', 'layout_hand.json')
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as handle:
        spaces = json.load(handle).get('spaces') or {}
    out = {}
    for name, rec in spaces.items():
        if isinstance(rec, dict) and rec.get('family') == 'legend':
            for key in rec.get('rooms') or ():
                out[str(key)] = name
    return out


def plan(mm, index, readings, region_masonry=None, area_region=None, place_masonry=None, legend_of=None):
    """(rooms, report): the layer's rooms by overlay key, and what was left out."""
    region_masonry = region_masonry or {}
    area_region = area_region or {}
    place_masonry = place_masonry or {}
    legend_of = legend_of or {}
    key_of = {i: k for k, i in index.items()}
    count = collections.Counter()
    walls, floors, extra, walled = {}, {}, {}, {}
    current = {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        if r.get('text_hash') != rr.text_hash(mm, i):
            count['reading not current'] += 1
            continue
        current[i] = r
        room = mm[i]
        walled[i] = has_walls(room, r)
        w = walls_of(room, r, count)
        if w:
            walls[i] = w
        f = floor_of(room, r, count)
        if f:
            floors[i] = f
    # A natural cave by its name alone, with no current reading (FIX.482): its name is the strongest word there is.
    for i, room in mm.items():
        if i in current or i not in key_of:
            continue
        cave_said = natural_cave(room)
        if cave_said:
            count['a natural cave by its name, no current reading'] += 1
            walls[i] = ('living_rock',) + cave_said + (None,)
            floors[i] = ('rock',) + cave_said
    # The natural caves the map calls INDOORS (FIX.482): the rock only the rule gives them is no vote on what their area builds
    # and no building's walls for a room beside them (rule_made()).
    caves = {i for i in set(walls) | set(floors) if natural_cave(mm[i], current.get(i)) is not None}

    def tent_made(i):
        return str(walls[i][2]).startswith(TENT_EVIDENCE)

    def rule_made(i):
        return tent_made(i) or (i in caves and str(walls[i][2]).startswith(CAVE_EVIDENCE))
    # The area's quoted majority, for guesses.
    votes = collections.defaultdict(collections.Counter)
    for table, field in ((walls, 'walls'), (floors, 'floor')):
        for i, found in table.items():
            # (what only the rule says, and a cave's rock floor, which was its own before FIX.482, are no votes)
            if i in caves and (str(found[2]).startswith(CAVE_EVIDENCE) or field == 'floor' and found[0] == 'rock'):
                continue
            if field == 'walls' and tent_made(i):
                continue
            if found[1] != 'guess' and not (field == 'floor' and found[0] in STREET_KINDS and street(mm[i], current[i])) \
                    and not (field == 'floor' and found[0] in BED_GROUND and mm[i]['terrain'] in WATER_TERRAINS):
                votes[(field, mm[i].get('area', ''))][found[0]] += 1

    def majority(field, area):
        c = votes.get((field, area))
        if not c or sum(c.values()) < 5:
            return None
        kind, n = c.most_common(1)[0]
        return kind if n >= 0.6 * sum(c.values()) else None

    for table, field in ((walls, 'walls'), (floors, 'floor')):
        for i in list(table):
            if table[i][1] in ('guess', 'context'):
                area = mm[i].get('area', '')
                family = region_masonry.get(area_region.get(area, ''), '')
                if keep_guess(table[i][0], family if field == 'walls' else '', majority(field, area)):
                    table[i] = table[i][:1] + ('region',) + table[i][2:]
                else:
                    del table[i]
                    count['%s: a guess no region or area agrees with' % field] += 1
    # A natural cave whose only floor was a guess the area did not keep: its rock, never the paving (FIX.482: 17827).
    for i in sorted(caves - set(floors)):
        floors[i] = ('rock',) + natural_cave(mm[i], current.get(i))
        count['floor: rock of a natural cave the map calls INDOORS (its guess dropped)'] += 1
    def trapdoor(above, below):
        return mm[above]['terrain'] == 'INDOORS' and mm[below]['terrain'] in CAVES

    def building_walk(i, table, stated):
        seen, frontier, step, hit = {i}, [i], 0, None
        home = mm[i].get('area') or ''
        origin_legend = legend_of.get(key_of.get(i))
        while frontier and step < BUILDING_STEPS and hit is None:
            step += 1
            nxt = []
            for at in frontier:
                for d in rr.exit_dirs(mm[at]):
                    for t in mm[at]['exs'][d]:
                        if t in seen or t not in mm or not walled.get(t):
                            continue
                        if legend_of and legend_of.get(key_of.get(t)) != origin_legend:
                            continue
                        if d == 'd' and CELLAR_NAME.search(mm[t].get('name') or ''):
                            continue
                        if d in ('u', 'd') and trapdoor(*((at, t) if d == 'd' else (t, at))):
                            continue
                        theirs = mm[t].get('area') or ''
                        if theirs and home and theirs != home:
                            continue
                        home = home or theirs
                        seen.add(t)
                        nxt.append(t)
            kinds = collections.Counter(table[t][0] for t in nxt if t in table and stated(t))
            if kinds:
                kind = kinds.most_common(1)[0][0]
                hit = (kind, min(t for t in nxt if t in table and table[t][0] == kind and stated(t)), step)
            frontier = nxt
        if hit and key_of.get(i) in place_masonry:
            hit = None
        return hit

    def walled_room(i, r):
        return walled.get(i) and mm[i]['terrain'] not in CAVES and not in_cave(mm[i], r)

    def says(hit, table):
        kind, src, step = hit
        return (kind, 'building', 'as %s, %d step%s away, %s' % (mm[src]['name'], step, '' if step == 1 else 's', table[src][2]))

    filled, filled_floors = {}, {}
    for i, r in current.items():
        if i in walls or not walled_room(i, r):
            continue
        hit = building_walk(i, walls, lambda t: walls[t][1] != 'region' and not rule_made(t))
        if hit:
            filled[i] = says(hit, walls) + (walls[hit[1]][3],)
    walls.update(filled)
    for i, r in current.items():
        culture = culture_of(r)
        if i in floors or not culture or culture[0] != 'dwarven' or mm[i]['terrain'] not in WORK_FLOOR_TERRAINS:
            continue
        builtish = i in walls and walls[i][0] != 'living_rock' or built_something(r)
        kind = hall_kind(mm[i], floor_words())
        if builtish and kind is not None and kind.get('floor'):
            floors[i] = (kind['floor'], 'implied', 'a dwarven %s room (data/vocab/dwarven_floor_words.json)' % kind['look'])
    for i, r in current.items():
        if i in floors or mm[i]['terrain'] not in BUILDING_FLOOR_TERRAINS or not walled_room(i, r):
            continue
        hit = building_walk(i, floors, lambda t: floors[t][0] in STRUCTURAL_FLOORS and floors[t][1] not in ('region', 'guess')
                            and t not in caves and not street(mm[t], current[t]))
        if hit:
            filled_floors[i] = says(hit, floors)
    floors.update(filled_floors)
    for i, r in current.items():
        if i in floors or i not in walls or walls[i][0] != 'timber' or walls[i][1] == 'region' or rule_made(i):
            continue
        if mm[i]['terrain'] not in BUILDING_FLOOR_TERRAINS or not walled_room(i, r):
            continue
        floors[i] = ('planks', 'implied', 'a timber building (walls %s (%s) %s)' % (walls[i][0], walls[i][1], walls[i][2]))
    road_floors(mm, current, floors, count)
    for i, r in current.items():
        culture, state = culture_of(r), state_of(r)
        builtish = i in walls and walls[i][0] != 'living_rock' or (i in floors and floors[i][0] in BUILT_FLOORS) \
            or built_something(r)
        if not builtish:
            if culture or state:
                count['culture or state on a room with nothing built'] += 1
            continue
        extra[i] = (culture, state)
    words = room_words()
    roofs = {i: roof for i, roof in roof_plan(mm, current, walls, words).items() if natural_cave(mm[i], current.get(i)) is None}
    rooms = {}
    kinds = {f: collections.Counter() for f in ('walls', 'floor', 'family', 'tone', 'culture', 'state', 'roof', 'roof_stone', 'how')}
    for i in sorted(set(walls) | set(floors) | {i for i, e in extra.items() if e[0] or e[1]} | set(roofs)):
        entry, how, evidence = {}, {}, []
        if i in walls:
            kind, basis, quote, tone = walls[i]
            entry['walls'] = kind
            how['walls'] = basis
            if kind in STONE_WALLS:
                entry['family'] = STONE_WALLS[kind]
                if tone:
                    entry['tone'] = tone
            evidence.append('walls %s (%s) %s' % (kind, basis, quote))
        if i in floors:
            kind, basis, quote = floors[i]
            entry['floor'] = kind
            how['floor'] = basis
            evidence.append('floor %s (%s) %s' % (kind, basis, quote))
            rug = rug_of(mm[i], floors[i])
            if rug:
                entry['rug'] = rug
        culture, state = extra.get(i, (None, None))
        if culture:
            entry['culture'] = culture[0]
            how['culture'] = culture[1]
            if culture[0] == 'dwarven' and mm[i]['terrain'] not in OPEN_TERRAINS:
                look = floor_look(mm[i], floor_words())
                if look:
                    entry['floor_look'] = look
            evidence.append('built by %s%s (%s) "%s"' % (culture[0], ', ' + clip(culture[3]) if culture[3] else '',
                                                        culture[1], clip(culture[2])))
        if state:
            entry['state'] = state[0]
            how['state'] = state[1]
            evidence.append('%s (%s) "%s"' % (state[0], state[1], clip(state[2])))
        if i in roofs:
            kind, basis, why = roofs[i]
            entry['roof'] = kind
            how['roof'] = basis
            evidence.append('roof %s (%s, %s)' % (kind, basis, why))
            if basis == 'named':
                stone = roof_stone(joined_words(mm[i]), words)
                if stone:
                    entry['roof_stone'] = stone
                    evidence.append('roof stone %s (its own words)' % stone)
        if not entry:
            continue
        entry['how'] = how
        entry['evidence'] = EVIDENCE + '; '.join(e.replace('\n', ' ') for e in evidence)
        rooms[key_of[i]] = {'materials': entry}
        for f in ('walls', 'floor', 'family', 'tone', 'culture', 'state', 'roof', 'roof_stone'):
            if f in entry:
                kinds[f][entry[f]] += 1
        for f, b in how.items():
            kinds['how'][f + ' ' + b] += 1
    report = collections.OrderedDict()
    report['counts'] = dict(sorted(count.items()))
    for f, c in kinds.items():
        report[f] = dict(c.most_common())
    report['places'] = places_of(mm, index, rooms)
    report['rooms written'] = len(rooms)
    return rooms, report


def floor_words(_cache=[]):
    if not _cache:
        _cache.append(json.load(open(DWARVEN_FLOOR_WORDS, encoding='utf-8')))
    return _cache[0]


# The terrains under the open sky, where no hall floor is laid (FIX.738: "Outside a Dwarven Home" took the homes' floor).
OPEN_TERRAINS = ('FIELD', 'FOREST', 'HILLS', 'MOUNTAINS', 'BRUSH', 'WATER', 'SHALLOW', 'RAPIDS', 'UNDERWATER')
# Where a work room's kind floor is written (FIX.738): the terrains whose floor bake/rooms/room_floors.py lays.
WORK_FLOOR_TERRAINS = vocab.terrain("town")


def hall_kind(room, words):
    """FEAT.420: the hall kind a dwarven room's words name (data/vocab/dwarven_floor_words.json `kinds`, first match wins), or None."""
    name = set(re.findall(r"[a-z]+", str(room.get('name') or '').lower()))
    desc = ' '.join(str(room.get('desc') or '').lower().split())
    for kind in words.get('kinds', []):
        if name & set(kind['name_words']) or any(p in desc for p in kind['desc_phrases']):
            return kind
    return None


def floor_look(room, words):
    """FEAT.313: the look of a dwarven room's own floor, a hall kind (FEAT.420), `grand` (the great halls) or `common`, from its name's and description's words
    (data/vocab/dwarven_floor_words.json). A kind that names a `floor` (FIX.738, the work rooms) has no look: its floor is a material."""
    name = set(re.findall(r"[a-z]+", str(room.get('name') or '').lower()))
    desc = ' '.join(str(room.get('desc') or '').lower().split())
    # FEAT.420: a hall kind the words name (a shrine, a market avenue, the Hall of Rubies, the homes), first match wins.
    kind = hall_kind(room, words)
    if kind is not None:
        return None if kind.get('floor') else kind['look']
    if name & set(words['name_words']) or any(p in desc for p in words['desc_phrases']):
        return 'grand'
    return 'common'


def roads_of(mm):
    """[[room]]: a town's roads, the rooms of terrain CITY joined by exits (either way) that bear one name."""
    city = {i for i, r in mm.items() if r['terrain'] == 'CITY'}
    joined = collections.defaultdict(set)
    for i in city:
        for d in rr.exit_dirs(mm[i]):
            for t in mm[i]['exs'][d]:
                if t in city and t != i and mm[t]['name'] == mm[i]['name']:
                    joined[i].add(t)
                    joined[t].add(i)
    seen, roads = set(), []
    for i in sorted(city):
        if i in seen or not joined[i]:
            continue
        comp, todo = [], [i]
        seen.add(i)
        while todo:
            at = todo.pop()
            comp.append(at)
            for t in sorted(joined[at] - seen):
                seen.add(t)
                todo.append(t)
        roads.append((sorted(comp), joined))
    return roads


def road_floors(mm, current, floors, count):
    """One road, one look (FEAT.248; the user at 117089 Old East Road in Bree, 2026-11-12: four road looks at one
    crossing). The street floor was read room by room, so one road "paved with large stones" came out flagstones in
    one room and cobbles in the next, and a room whose words name no floor fell to its town's streets (Bree's earth)
    in the middle of a paved road. Along each road (roads_of()):
      - its paved rooms (STONE_STREET: flagstones, cobbles) take the road's paving: the kind most of them are read as,
        the more stated on a tie, then flagstones;
      - a street room whose words name no floor takes the nearest floor its road's rooms name (the road's paving where
        two at one distance differ) -- the area's `streets` stays for roads whose words say nothing.
    Earth, sand and broken paving stay where the words say so: there the road's look changes, at the room whose words
    change it (and the road ribbon blends across that side). Rewritten rooms get the basis 'road'."""
    for comp, joined in roads_of(mm):
        on_street = [i for i in comp if not has_walls(mm[i], current.get(i, {}))]
        paved = [i for i in on_street if i in floors and floors[i][0] in STONE_STREET]
        stated = [i for i in on_street if i in floors]
        if not stated:
            continue
        votes = collections.Counter(floors[i][0] for i in paved)
        plain = collections.Counter(floors[i][0] for i in paved if floors[i][1] == 'stated')
        paving = min(votes, key=lambda k: (-votes[k], -plain[k], k != 'flagstones', k)) if votes else None
        why = '%d of %d paved rooms of %s' % (votes[paving], len(paved), mm[comp[0]]['name']) if paving else ''
        for i in paved:
            if floors[i][0] != paving:
                count['floor: a road\'s %s read as its road\'s %s' % (floors[i][0], paving)] += 1
                floors[i] = (paving, 'road', 'as its road, %s (was %s: %s)' % (why, floors[i][0], floors[i][2]))
        named = {i: floors[i][0] for i in stated}
        for i in on_street:
            if i in floors:
                continue
            seen, frontier, hit = {i}, [i], []
            while frontier and not hit:
                nxt = []
                for at in frontier:
                    for t in sorted(joined[at] - seen):
                        seen.add(t)
                        nxt.append(t)
                hit = sorted(t for t in nxt if t in named)
                frontier = nxt
            kinds = {named[t] for t in hit}
            kind = kinds.pop() if len(kinds) == 1 else (paving or sorted(kinds)[0])
            src = min(t for t in hit if named[t] == kind) if kind in named.values() and any(named[t] == kind for t in hit) \
                else min(hit)
            count['floor: a silent room of a road takes its road\'s floor'] += 1
            floors[i] = (kind, 'road', 'as its road, %s %d' % (mm[src]['name'], src))


def room_words():
    """The roof's word lists of data/vocab/roof_words.json (the lists RoomCeiling read until ARCH.26), compiled."""
    with open(ROOF_WORDS, encoding='utf-8') as handle:
        table = json.load(handle)
    return {name: re.compile(table[name]) for name in ('TIMBER_WORDS', 'STONE_WORDS', 'STONE_OVER', 'STONE_GONE', 'SLATE_OVER', 'SLATE_DARK', 'STONE_BUILT', 'WOOD_BUILT')}


def joined_words(room):
    """A room's words as RoomWords.joined() makes them: lower case, whitespace collapsed, the name and the description
    joined by " . " (a seam no list matches across)."""
    norm = lambda text: re.sub(r'\s+', ' ', (text or '').lower()).strip()
    return norm(norm(room.get('name', '')) + ' . ' + norm(room.get('desc', '')))


def roof_score(text, words):
    """What words say a room is built of: 2 where they say its roof is stone (STONE_WORDS) and -2 where timber
    (TIMBER_WORDS), else 1 where they say the building is stone (STONE_BUILT) and -1 where wood (WOOD_BUILT), and 0
    where they say nothing, or both."""
    if not text:
        return 0
    timber = words['TIMBER_WORDS'].search(text) is not None
    stone = words['STONE_WORDS'].search(text) is not None
    if timber != stone:
        return -2 if timber else 2
    if not timber:
        built_stone = words['STONE_BUILT'].search(text) is not None
        built_wood = words['WOOD_BUILT'].search(text) is not None
        if built_stone != built_wood:
            return 1 if built_stone else -1
    return 0


def stone_overhead_sentences(text, words):
    """The sentences that put stone overhead (STONE_OVER), leaving out any that say that roof is gone (STONE_GONE)."""
    return [said for said in re.split('[.;!?]', text)
            if words['STONE_OVER'].search(said) and not words['STONE_GONE'].search(said)]


def stone_overhead(text, words):
    """Whether a sentence puts stone overhead (STONE_OVER), one that says that roof is gone apart (STONE_GONE)."""
    return bool(stone_overhead_sentences(text, words))


def roof_stone(text, words):
    """Which specific overhead stone a STONE_OVER sentence names: dark_slate, slate, or ""."""
    sents = stone_overhead_sentences(text, words)
    if not any(words['SLATE_OVER'].search(said) for said in sents):
        return ''
    return 'dark_slate' if any(words['SLATE_DARK'].search(said) for said in sents) else 'slate'


def roof_said(text, words):
    """What words say of a roof itself, as RoomCeiling's kind_of() read them: timber where they name beams, rafters,
    thatch (TIMBER_WORDS; first, even beside a vault), else stone where they name a vault, a stone ceiling (STONE_WORDS)
    or put stone overhead (stone_overhead()), else ""."""
    if words['TIMBER_WORDS'].search(text):
        return 'timber'
    return 'stone' if words['STONE_WORDS'].search(text) or stone_overhead(text, words) else ''


def enclosed(room, reading):
    """Whether a room is a building's (a stand-in for MapBuildings.encloses(), which reads the drawn sky): INDOORS, or
    its reading says it is indoors or roofed."""
    if room['terrain'] == 'INDOORS':
        return True
    v = (reading or {}).get('verdicts') or {}
    return (v.get('indoors') or [None])[0] is True or (v.get('sky') or [None])[0] == 'roofed'


def roof_plan(mm, current, walls, words=None):
    """{room: (roof, how, why)}: what a room's roof is built of, for RoomCeiling (ARCH.26; it walked the building and the
    area at run time until then). By the first that says:

      desc      the room's own words about its roof (roof_said(): TIMBER_WORDS, then STONE_WORDS): strong, it wins over
                a stone masonry
      named     a desc stone roof whose words put the stone overhead (STONE_OVER): "the granite ceiling", not granite walls
      stated    else its reading's quoted `built roof` / `built ceiling` row, by the same words: strong
      implied   else its own words about the building (roof_score() 1 or -1: STONE_BUILT, WOOD_BUILT), or walls of wood
                (WOOD_WALLS, quoted)
      building  else the rooms of its building (rooms joined through exits that are a building's, enclosed(), ROOF_ASKED
                of them), each one's roof_score() weighed by 1 / steps squared, where they say clearly (a sum of 1)
      region    else stone where its area's INDOORS rooms say stone clearly more often than wood (AREA_STONE, AREA_LEAN)

    A room none of these speaks for is not written: RoomCeiling gives it timber, as before. The roof is read only under
    a roofed sky, so a cave's entry is harmless (a cave drawn roofed by its reading, `look_sky`, takes it)."""
    words = words or room_words()
    own = {}
    out = {}
    for i, room in mm.items():
        text = joined_words(room)
        said = roof_said(text, words)
        score = roof_score(text, words)
        if score:
            own[i] = score
        if said:
            named = said == 'stone' and stone_overhead(text, words)
            out[i] = (said, 'named' if named else 'desc', 'its own words')
            continue
        if i in current:
            for value, quoted, quote in list(rows(current[i], 'built', 'roof')) + list(rows(current[i], 'built', 'ceiling')):
                said = roof_said(text_of(value) + ' . ' + quote.lower(), words) if quoted in QUOTED else ''
                if said:
                    out[i] = (said, 'stated', 'its reading')
                    break
            if i in out:
                continue
        if score:
            out[i] = ('stone' if score > 0 else 'timber', 'implied', 'its own words')
        elif i in walls and walls[i][0] in WOOD_WALLS and walls[i][1] in QUOTED:
            out[i] = ('timber', 'implied', 'its walls')
    # The rooms of its building, nearest first, and the area's lean, for the rest.
    area_votes = collections.defaultdict(lambda: [0, 0])
    for i, score in own.items():
        if mm[i]['terrain'] == 'INDOORS':
            area_votes[mm[i].get('area', '')][0 if score > 0 else 1] += 1
    for i, room in mm.items():
        if i in out:
            continue
        said, asked, steps, queue = 0.0, 0, {i: 0}, [i]
        while queue and asked < ROOF_ASKED:
            at = queue.pop(0)
            for d in rr.exit_dirs(mm[at]):
                for t in mm[at]['exs'][d]:
                    if t in steps or t not in mm or asked >= ROOF_ASKED:
                        continue
                    steps[t] = steps[at] + 1
                    if not enclosed(mm[t], current.get(t)):
                        continue
                    queue.append(t)
                    said += own.get(t, 0) / float(steps[t] * steps[t])
                    asked += 1
        if abs(said) >= 1.0:
            out[i] = ('stone' if said > 0 else 'timber', 'building', 'the rooms of its building')
            continue
        stone, wood = area_votes.get(room.get('area', ''), (0, 0)) if room.get('area') else (0, 0)
        if stone >= AREA_STONE and stone >= wood * AREA_LEAN:
            out[i] = ('stone', 'region', 'its area: %d rooms say stone, %d wood' % (stone, wood))
    return out


def places_of(mm, index, rooms):
    """Per field and kind, how many places hold it: rooms of that kind joined through their exits within one area."""
    out = {}
    for field in ('walls', 'floor', 'culture', 'state'):
        of = {index[k]: e['materials'][field] for k, e in rooms.items() if field in e['materials']}
        seen, places = set(), collections.Counter()
        for start in sorted(of):
            if start in seen:
                continue
            seen.add(start)
            queue = [start]
            while queue:
                at = queue.pop()
                for d in rr.exit_dirs(mm[at]):
                    for t in mm[at]['exs'][d]:
                        if t not in seen and of.get(t) == of[start] and mm[t].get('area') == mm[start].get('area'):
                            seen.add(t)
                            queue.append(t)
            places[of[start]] += 1
        out[field] = dict(places.most_common())
    return out


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_materials.py (TODO Y.21) from the room readings\' built '
            'materials, inner walls, floors and grounds, provenance and the rooms\' own words: per room `materials` '
            '{walls, floor, family, tone, culture, state, rug, roof, how, evidence} in a closed vocabulary '
            '(docs/readings-proposals/materials.md). Loaded since step 2 (OverlaySchema.READINGS_MATERIALS_LAYER, '
            'MaterialRule): family and culture into masonry, the walls\' and floors\' looks, rug props. Never edit by '
            'hand: run the tool again.',
            'Rooms written: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    mm = room_sky.stamp(rr.load(a.map))
    _, index = rr.by_key(mm)
    regions = json.load(open(REGIONS, encoding='utf-8'))
    masonry = {name: str(p['masonry']) for name, p in regions.get('regions', {}).items()
               if isinstance(p, dict) and 'masonry' in p}
    area_region = {area: str(p.get('region', '')) for area, p in regions.get('areas', {}).items() if isinstance(p, dict)}
    places = {}
    if os.path.exists(PLACES):
        places = json.load(open(PLACES, encoding='utf-8')).get('rooms', {})
    stated = {key: str(row['masonry']) for key, row in places.items() if isinstance(row, dict) and row.get('masonry')}
    rooms, report = plan(mm, index, rr.stored_readings([a.readings]), masonry, area_region, stated,
                         legend_spaces())
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
