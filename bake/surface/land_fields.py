#!/usr/bin/env python3
"""The fields lc-2 and lc-3 added to the land reading (prompt indemma-knowledge/prompts/land-canyons-lc3-*.md) and their
checks: name_facts (the 0.95 tier: the NAME says it), notice, props (amount and look words), trees, enclosure, ceiling_m,
floor (lc-3: with its material), builder, road (lc-3), way_in and an accent's size (lc-3). Each check takes the readings_land.Room (its text, name, exits, `quote` rule and `drop`) and the reader's raw value and
returns the checked value (None or empty when the answer is discarded); a row that fails keeps the room's other answers.
Closed lists are copied from the prompt. Standard library only."""
import re

NAME_CONF = 0.95
FLOOR = ('built_plane', 'deck', 'ground')
DENSITY = ('none', 'scattered', 'open', 'thick', 'impenetrable')
AGE = ('young', 'mature', 'old', 'ancient', 'unknown')
CANOPY = ('open', 'broken', 'closed', 'unknown')
EDGE = ('begins', 'ends')
ENCLOSURE = ('trees', 'rock', 'walls', 'hedge')
WORTH = ('unique', 'kit', 'none')
WAY_IN = ('walk', 'door', 'gate', 'stairs', 'climb', 'crawl', 'squeeze', 'drop', 'unknown')
NAME_KEYS = ('form', 'floor', 'trees')
SIDES = 'nesw'
MAX_PROPS = 8
PROP_QUOTE_WORDS = 25   # a prop's quote runs to the end of its sentence, so the look words ("showing a hideous black dragon") stay
NOUN = re.compile(r"^[a-z][a-z' -]*$")

# lc-3. A floor's material: the bake's floor names (tools/readings_materials.py FLOORS) plus mud and filth (census D).
# A material other than unknown needs its word in the floor's quote, else it is `unknown` (counted floor_material_word_miss).
FLOOR_MATERIAL_WORDS = {
    'flagstones': r'flag|pav|slab|dressed|stone|brick|carefully laid|laid with|cut\b', 'cobbles': r'cobble', 'tiles': r'tile|tiling|mosaic|tessellat|checker|brick|panel', 'marble': r'marble|polished|porphyr',
    'planks': r'plank|board|wood|timber|\boak|shack|quay|deck', 'earth': r'earth|dirt|dust|soil|clay|loam|dug|stamp|beaten|trodden|packed', 'rushes': r'rush|straw|hay|reed|leaves|dry grass',
    'carpet': r'rug|carpet|fur|\bmats?\b|tapestr|pelt|skins?\b|velvet|blanket|cloth', 'rock': r'rock|stone|hewn|cave|granite|basalt', 'sand': r'sand|gravel|pebbl|grit|crushed|beach',
    'broken': r'broken|crack|heav|rubble|uneven|crumbl|shatter|debris|fallen|decay', 'mud': r'mud|slime|puddle|muck|wet|mire|damp|sogg|mush|silt|murky', 'filth': r'bone|refuse|dung|filth|offal|garbage|trash|waste|litter|dropping|remains|stink'}
FLOOR_MATERIAL = tuple(FLOOR_MATERIAL_WORDS) + ('unknown',)
# Who built the place (people names of tools/place_culture.py, CULTURE_OF). A people needs its word in the quote.
BUILDER_WORDS = {
    'elven': r'\belf|\belves|elven|elvish|eldar|noldor|sindar|silvan|galadhrim', 'dwarven': r'dwar|khazad|naugrim',
    'mannish': r'\bm[ae]n\b|mannish|human|bree|rohirrim|dunland|dunlend|beorn|woodm[ae]n|hillm[ae]n',
    'numenorean': r'n[uú]men|d[uú]nedain|arnor|gondor', 'hobbit': r'hobbit|halfling', 'orcish': r'\borc|goblin|uruk',
    'trollish': r'troll'}
BUILDER = tuple(BUILDER_WORDS) + ('natural', 'unknown')
# A road's surface: FEAT.248's kinds (country ways from ground.path) plus cobbles, sand, mud (census C). A surface other
# than unknown needs its word in the quote: the ROAD terrain is no evidence of dirt (census surprise 6).
ROAD_WORDS = {
    'dirt': r'dirt|earth|dust|soil', 'grassy': r'grass|turf|green|overgrown|weed', 'paved': r'pav|flag|slab|stone', 'cobbles': r'cobble',
    'broken': r'broken|crack|crumbl|gaps?\b|heav|missing', 'white_stone': r'white', 'stony': r'ston|rock|boulder',
    'gravel': r'gravel|pebbl|shingle', 'rutted': r'\bruts?\b|rutted|cart.track|furrow', 'sand': r'sand', 'mud': r'mud|mire|bog|puddle|wet'}
ROAD_SURFACE = tuple(ROAD_WORDS) + ('unknown',)
ROAD_CONDITION = ('kept', 'worn', 'overgrown', 'ruined', 'unknown')
MAX_VERGE = 4
# An accent's size. `whole` needs a covering word in its quote or a word of the room's NAME in it; else it is `patches`
# (census surprise 3: "rock covered with moss" and "path covered with weeds" are not a field of them).
SIZE = ('whole', 'patches', 'few')
WHOLE_WORDS = re.compile(r'cover|carpet|field|\bsea of|mass|thick|overgrown|everywhere|full of|filled|blanket|choked|smother|dense|'
                         r'grown over|abound|abundan|all over|throughout|\bfill|\bwhole\b|only plant|dominat|teem', re.I)
# lc-3 `form` and `rock` (prompt sections 2 and 4), the closed lists.
FORM = ('hilltop', 'hillside', 'ridge', 'downs', 'pass', 'plateau', 'ledge', 'cliff_top', 'cliff_foot', 'valley_floor', 'trench_floor',
        'trench_rim', 'gully', 'hollow', 'flat', 'slope', 'riverbank', 'shore', 'unknown')
ROCK_FAMILY = ('granite', 'limestone', 'chalk', 'sandstone', 'dark_rock', 'slate_shale', 'clay', 'earth_bank', 'peat', 'ice', 'grey_rock',
               'unknown')
# rr-6 `landform` verdict -> the lc-3 form: the merge's `earlier` fill (readings_land.earlier_fill()) and, for a room the land reading
# never read, land_world.form_row()'s fallback; only a verdict of these bases counts, at this confidence.
EARLIER_FORM = {'valley_floor': 'valley_floor', 'hillside': 'hillside', 'slope': 'slope', 'hollow': 'hollow', 'gully': 'gully',
                'cliff_foot': 'cliff_foot', 'cliff_top': 'cliff_top', 'summit': 'hilltop', 'ridge': 'ridge', 'crest': 'ridge',
                'plateau': 'plateau', 'ledge': 'ledge', 'pass': 'pass', 'ravine': 'trench_floor', 'gorge': 'trench_floor',
                'chasm': 'trench_floor', 'canyon': 'trench_floor', 'plain': 'flat', 'riverbank': 'riverbank', 'shore': 'shore',
                'mound': 'hilltop', 'downland': 'downs', 'moor': 'downs'}
EARLIER_BASIS = {'stated': 0.7, 'implied': 0.4}
NAME_STOP = ('amid', 'among', 'near', 'with', 'field', 'path', 'road', 'trail', 'the', 'and', 'small', 'large', 'great')


def name_names(name, quote):
    """True when a word of the room's NAME (singular, four letters or more, not a place word) is in the quote: "Amid the
    Roses" names "rose bushes", "Stinging Nettles" names "nettles"."""
    low = quote.lower()
    for word in re.findall(r'[a-z]+', name.lower()):
        stem = word[:-1] if word.endswith('s') else word
        if len(stem) >= 4 and stem not in NAME_STOP and stem in low:
            return True
    return False


def number(x):
    return isinstance(x, (int, float)) and not isinstance(x, bool)


def noun(s, max_words):
    return isinstance(s, str) and bool(NOUN.match(s.strip().lower())) and 1 <= len(s.split()) <= max_words


def looks(room, value):
    """A prop's look: one or up to 3 phrases of the text's own words (colour, emblem, picture, material, state), each kept
    when found, as a list, or None. Look words are never dropped for shape: a single string is a list of one."""
    phrases = [value] if isinstance(value, str) else value if isinstance(value, list) else []
    kept = [v for v in (verbatim(room, 'props.look', p, 6) for p in phrases[:3]) if v]
    return kept or None


QUANTITY = re.compile(r"\b(\d+|a few|few|several|many|some|single|one|two|three|four|five|six|seven|eight|nine|ten|twelve|dozens?"
                      r"|hundreds|thousands|scores|numerous|countless|littered|strewn|scattered|lots|pair|couple|handful|lone|piles?|heaps?"
                      r"|rows?|groups?|clusters?|a number of)\b")


def quantity(room, value):
    """A prop's amount is how many, never how big: "huge" and "large" (r3: 115249, Old Castle Gate) are look words, dropped here."""
    if value is None or QUANTITY.search(value.lower()):
        return value
    room.drop('props.amount', 'not_quantity')
    return None


def verbatim(room, field, value, max_words):
    """A quantity or look the text says in its own words: kept when found in the room's words (case folded), else None
    with the discard recorded (the row it belongs to stays)."""
    if value is None or value == '':
        return None
    if not isinstance(value, str) or not 1 <= len(value.split()) <= max_words:
        room.drop(field, 'verbatim_shape')
        return None
    if ' '.join(value.split()).lower() not in room.text.lower():
        room.drop(field, 'verbatim_not_found')
        return None
    return ' '.join(value.split())


def check_name_facts(room, nf, forms):
    """{form|floor|trees: [value, conf, quote]}: the quote must be in the room's NAME (1 to 10 words); conf 0.95 is the
    tier of a name the description does not contradict. A name word that the description contradicts is simply not written."""
    out = {}
    lists = {'form': forms, 'floor': FLOOR, 'trees': DENSITY}
    for key, row in nf.items() if isinstance(nf, dict) else ():
        field = 'name_facts.%s' % key
        if key not in NAME_KEYS:
            room.drop(field, 'vocabulary')
            continue
        if not (isinstance(row, list) and len(row) == 3 and row[0] in lists[key] and number(row[1])):
            room.drop(field, 'vocabulary')
            continue
        if row[2] is None or row[2] == '':
            room.drop(field, 'quote_missing')
            continue
        got = room.quote(field, row[1], row[2], allow95=True, text=room.name, min_words=1)
        if got and got[1]:
            out[key] = [row[0], got[0], got[1]]
    return out


def check_notice(room, row):
    """[what (2 to 6 own words), kind_hint (a noun, 1 to 3 words), worth, conf, quote] or None."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 5 and row[2] in WORTH and number(row[3])):
        room.drop('notice', 'vocabulary')
        return None
    what, hint = row[0], row[1]
    if not (isinstance(what, str) and 2 <= len(what.split()) <= 6 and noun(hint, 3)):
        room.drop('notice', 'shape')
        return None
    got = room.quote('notice', row[3], row[4], max_words=PROP_QUOTE_WORDS)
    return [what.strip(), hint.strip().lower(), row[2], got[0], got[1]] if got else None


def check_props(room, rows):
    """[[kind, amount, look, conf, quote], ...]: objects the room names; amount and look are the text's own words."""
    if rows is None:
        return []
    if not isinstance(rows, list):
        room.drop('props', 'shape')
        return []
    out = []
    for row in rows[:MAX_PROPS]:
        if not (isinstance(row, list) and len(row) == 5 and noun(row[0], 3) and number(row[3])):
            room.drop('props', 'vocabulary')
            continue
        got = room.quote('props', row[3], row[4], max_words=PROP_QUOTE_WORDS)
        if not got:
            continue
        out.append([row[0].strip().lower(), quantity(room, verbatim(room, 'props.amount', row[1], 4)), looks(room, row[2]),
                    got[0], got[1]])
    if len(rows) > MAX_PROPS:
        room.drop('props', 'too_many')
    return out


def check_accent_amount(room, value):
    return verbatim(room, 'cover.accents.amount', value, 4)


def edge_of(room, edge):
    out = {}
    for d, how in edge.items() if isinstance(edge, dict) else ():
        if d in tuple(SIDES) and how in EDGE:
            out[d] = how
        else:
            room.drop('trees.edge', 'vocabulary')
    return out


def check_trees(room, row):
    """[density, [species], age, canopy, {side: begins|ends}, conf, quote] or None. A species the text does not name is dropped."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 7 and row[0] in DENSITY and isinstance(row[1], list) and row[2] in AGE
            and row[3] in CANOPY and number(row[5])):
        room.drop('trees', 'vocabulary')
        return None
    got = room.quote('trees', row[5], row[6])
    if not got:
        return None
    species = []
    for s in row[1][:4]:
        if isinstance(s, str) and s.strip() and s.strip().lower() in room.text.lower():
            species.append(s.strip().lower())
        else:
            room.drop('trees.species', 'species_not_found')
    return [row[0], species, row[2], row[3], edge_of(room, row[4]), got[0], got[1]]


def check_enclosure(room, row):
    """[kind, sides ("all" or a list of n e s w), conf, quote] or None."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 4 and row[0] in ENCLOSURE and number(row[2])):
        room.drop('enclosure', 'vocabulary')
        return None
    sides = row[1]
    if isinstance(sides, str) and sides != 'all':
        sides = list(sides)
    if not (sides == 'all' or (isinstance(sides, list) and sides and all(s in tuple(SIDES) for s in sides))):
        room.drop('enclosure', 'vocabulary')
        return None
    got = room.quote('enclosure', row[2], row[3])
    return [row[0], sides if sides == 'all' else sorted(set(sides)), got[0], got[1]] if got else None


def check_ceiling(room, row):
    """[metres, conf, quote] or None: the room's ceiling height in metres (a hall, a cave roof, a canopy)."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 3 and number(row[0]) and 0.5 <= row[0] <= 300 and number(row[1])):
        room.drop('ceiling_m', 'vocabulary')
        return None
    got = room.quote('ceiling_m', row[1], row[2])
    return [float(row[0]), got[0], got[1]] if got else None


def check_floor(room, row):
    """[built_plane|deck|ground, material, conf, quote]: what the character stands on and what it is made of. A material
    whose word is not in the quote is `unknown` (counted)."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 4 and row[0] in FLOOR and row[1] in FLOOR_MATERIAL and number(row[2])):
        room.drop('floor', 'vocabulary')
        return None
    got = room.quote('floor', row[2], row[3], min_words=1)
    if not got:
        return None
    material = row[1]
    if material != 'unknown' and not (got[1] and re.search(FLOOR_MATERIAL_WORDS[material], got[1], re.I)):
        room.counts['floor_material_word_miss'] += 1
        material = 'unknown'
    return [row[0], material, got[0], got[1]]


def check_builder(room, row):
    """[people, conf, quote] or None: who built or carved the place. A people (not natural or unknown) needs its word in the
    quote; a row without one is discarded (the text only names that people)."""
    if row is None:
        return None
    if not (isinstance(row, list) and len(row) == 3 and row[0] in BUILDER and number(row[1])):
        room.drop('builder', 'vocabulary')
        return None
    got = room.quote('builder', row[1], row[2])
    if not got:
        return None
    if row[0] in BUILDER_WORDS and not (got[1] and re.search(BUILDER_WORDS[row[0]], got[1], re.I)):
        room.drop('builder', 'people_word_missing')
        return None
    return [row[0], got[0], got[1]]


def check_road(room, value, covers):
    """{"surface": [surface, condition, conf, quote], "verge": [[cover, "both"|[sides], conf, quote], ...]} or None. A surface
    whose word is not in the quote is `unknown` (counted road_surface_word_miss; conf and quote stay as the condition's
    evidence). `covers`: the base cover list a verge is read from."""
    if value is None:
        return None
    surface = value.get('surface') if isinstance(value, dict) else None
    if not (isinstance(surface, list) and len(surface) == 4 and surface[0] in ROAD_SURFACE and surface[1] in ROAD_CONDITION
            and number(surface[2])):
        room.drop('road', 'vocabulary')
        return None
    got = room.quote('road.surface', surface[2], surface[3])
    if not got:
        return None
    kind = surface[0]
    if kind != 'unknown' and not (got[1] and re.search(ROAD_WORDS[kind], got[1], re.I)):
        room.counts['road_surface_word_miss'] += 1
        kind = 'unknown'
    verge = []
    for row in (value.get('verge') or [])[:MAX_VERGE]:
        sides = row[1] if isinstance(row, list) and len(row) == 4 else None
        if isinstance(sides, str) and sides != 'both':
            sides = list(sides)
        if not (sides is not None and row[0] in covers and row[0] != 'unknown' and number(row[2])
                and (sides == 'both' or (isinstance(sides, list) and sides and all(s in tuple(SIDES) for s in sides)))):
            room.drop('road.verge', 'vocabulary')
            continue
        v = room.quote('road.verge', row[2], row[3])
        if v:
            verge.append([row[0], sides if sides == 'both' else sorted(set(sides)), v[0], v[1]])
    return {'surface': [kind, surface[1], got[0], got[1]], 'verge': verge}


LINE_ACCENTS = ('hedge',)   # a hedge stands in a line along a side, never over the whole room


def accent_size(room, size, quote, kind=None):
    """An accent's size after the rule: `whole` without a covering word in its quote (or a NAME word in it) is `patches`,
    and a line accent (a hedge) or a quote that says the plant lines something is never `whole`; None for a size not in
    the list."""
    if size not in SIZE:
        return None
    if size == 'whole' and (kind in LINE_ACCENTS or (quote and re.search(r'\blin(e|es|ed|ing)\b|border|along', quote, re.I))):
        room.counts['accent_whole_lowered'] += 1
        return 'patches'
    if size == 'whole' and not (quote and (WHOLE_WORDS.search(quote) or name_names(room.name, quote))):
        room.counts['accent_whole_lowered'] += 1
        return 'patches'
    return size


def way_in_required(room):
    """Exits whose far room is a cave, a tunnel or a building, and every way up or down."""
    return [d for d, e in room.exits.items() if e.get('to_terrain') in ('CAVERN', 'TUNNEL', 'INDOORS') or d in ('u', 'd')]


def check_way_in(room, way, letters):
    """{dir: [how, conf, quote]} for the exits that go in (a row is required; missing ones are filled unknown 0.2)."""
    out = {}
    for d, row in way.items() if isinstance(way, dict) else ():
        field = 'way_in.%s' % d
        d = letters.get(d, d)
        if not (isinstance(row, list) and len(row) == 3 and row[0] in WAY_IN and number(row[1])):
            room.drop(field, 'vocabulary')
            continue
        if d not in room.exits:
            room.drop(field, 'no_exit')
            continue
        got = room.quote(field, row[1], row[2])
        if got:
            out[d] = [row[0], got[0], got[1]]
    for d in way_in_required(room):
        if d not in out:
            room.counts['missing_way_in'] += 1
            out[d] = ['unknown', 0.2, None]
    return out
