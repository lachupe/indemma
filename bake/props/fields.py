"""The closed fields of a baked prop (FEAT.126, DESIGN 3.2): material, make, size and state. A first pass reads them from
the reading's own words (closed_fields); the props reread's answer (tools/props_amounts.py with_reread, `_fields`) wins
over it where it answered (item_fields). The props bake (tools/props_bake.py) writes them into the layer's items."""
import re

MATERIALS = ('dressed_stone', 'rough_stone', 'living_rock', 'marble', 'brick', 'timber', 'living_wood', 'wicker', 'iron',
             'bronze', 'bone', 'earth', 'crystal', 'ice', 'cloth', 'unknown')
MAKES = ('built', 'carved', 'natural', 'grown', 'unknown')
SIZES = ('small', 'normal', 'large', 'massive')
STATES = ('whole', 'worn', 'ruined', 'broken', 'out', 'empty')
DEFAULT_FIELDS = ('unknown', 'normal', 'whole')


MATERIAL_WORDS = (
    ('living_wood', r'living (?:tree|wood)|grown|growing|intertwin\w*|woven (?:branch|bough|tree)\w*|stooped trees?'),
    ('marble', r'marble|alabaster'),
    ('dressed_stone', r'dressed|hewn|cut stone|ashlar|masonry|worked stone|stone-?built|stonework|carved (?:stone|from stone)'),
    ('living_rock', r'natural (?:rock|stone|arch)\w*|living rock|rock formation|formed (?:from|by) (?:the )?(?:natural |living )?(?:rock|stone)|bedrock|cave wall'),
    ('rough_stone', r'stones?\b|granite|rock\b|rocks\b|boulders?|flint|slate|limestone|rubble|basalt|sandstone'),
    ('brick', r'brick'),
    ('timber', r'wood\w*|timber|oak\b|planks?|logs?\b|beams?|pine\b|lumber'),
    ('wicker', r'wicker|reeds?\b|willow|basket'),
    ('iron', r'iron|steel|chain'),
    ('bronze', r'bronze|brass|copper'),
    ('bone', r'bones?\b|skulls?|skelet\w*|ivory'),
    ('earth', r'earth\w*|dirt|mud\b|clay|turf|sod\b|soil'),
    ('crystal', r'crystal\w*|glass|gem\w*'),
    ('ice', r'ice\b|icy|frozen|frost\w*'),
    ('cloth', r'cloth|silk|canvas|hides?\b|fur\b|furs\b|tapestr\w*|wool\w*|linen|leather|cotton|velvet'))
MAKE_WORDS = (('natural', r'natural\w*|formed by|weathered into|eroded|growing'),
              ('carved', r'carved|hewn|chiselled|chiseled|sculpt\w*|engraved'),
              ('grown', r'grown|intertwin\w*|woven|living (?:tree|wood)'),
              ('built', r'built|constructed|erected|made of|set up|raised|forged|stacked'))
SIZE_WORDS = (('massive', r'massive|colossal|enormous|gigantic|towering|immense|monumental'),
              ('large', r'great|huge|large|big|tall|vast|broad'),
              ('small', r'small|little|tiny|low\b|slender|narrow|short'))
STATE_WORDS = (('ruined', r'ruin\w*|crumbl\w*|collaps\w*|tumbled'),
               ('broken', r'broken|shattered|cracked|smashed|splintered|toppled'),
               ('worn', r'worn|weathered|old\b|ancient|mossy|moss-?covered|overgrown|rusty|rusted|decayed'))
LIGHT_KINDS = ('torch', 'lamp', 'wall_lantern', 'candle_stand', 'stone_bowl_lamp', 'gem_chandelier', 'chandelier')
FIRE_KINDS = ('campfire', 'hearth', 'brazier')
PUT_OUT = (r'burnt[- ]out|burned[- ]out|unlit(?! or\b)|unlighted|guttered|extinguished|snuffed|gone out|died out|not lit|unused|'
           r'long[- ]cold|dark (?:lantern|lamp)|discarded|evaporated|rusted (?:lantern|lamp)')
BURNING = r'smoulder|smok(?:e|ing|y)|glow|ember|roar|burning|burns\b|blaz|flam|crackl|sputter'
COLD_FIRE = r'ash(?:es|en)?\b|cold\b|remains? of|remnants?\b'
FIRE_PIT = r'fire[- ]?(?:pit|circle|ring)s?\b|(?:ring|circle)s? of|stone (?:ring|circle)|scorched area'
BUILT_FIRE = r'fire ?place|chimney|oven|stove|mantel|hearth|forge|grate|brazier'
ONE_FIRE = r"(?:camp[- ]?)?fire(?!s? ?(?:pit|place|site|ring|circle|wood))s?\b(?!')"
SMOKE_NOW = (r'smoking\b|smoky\b|(?:thick|filled) with (?:\w+ )?smoke|(?:plume|wisp|column|pall|cloud)s? of (?:\w+ )*?smoke|rising smoke|'
             r'smoke\b[^,.;:]*?\b(?:rises?|rising|curls?|curling|billows?|billowing|drift(?:s|ing)?|fills?|pours?|wafts?|hangs?)\b')
SAID_BURNING = (r'burning|burns\b|(?<!-)flam|crackl|glow|ember|' + SMOKE_NOW + r'|smo?ulder|warm|blaz|roar|sputter|flicker|sizzl|'
                r'heat(?:s|ing)?\b|cook(?:s|ing)?\b(?! (?:pots?|equipment|supplies|pit|utensils|facilit|fire)\w*)|roast(?:s|ing)?\b(?! pit)|'
                r'bonfire|lit by|fire[- ]?light|light of [^,.;:]*\b(?:pyre|fires?)\b|(?:hang|swing)\w* over|'
                r'(?:central|their) ' + ONE_FIRE + r'|fire (?:dominates|in the (?:cent|midd))|around the ' + ONE_FIRE)
NOT_NOW = (r'\b(?:could|would|might|used to|ready to be|where one can)\b[^,.;:]*|\bwas \w+ing\b|\bspit for \w+|'
           r'\bto (?:keep|light|build|start|make|cook|roast)\b[^,.;:]*|\b(?:remains?|remnants?|traces) of\b[^,.;:]*|'
           r'\bno (?:flames?|smoke|fires?)\b[^,.;:]*|\b(?:cold|dead) (?:embers|ashes|coals)')
LAID = (r'\blaid\b(?! (?:out|down|with))|(?:ready|yet) to be (?:lit|used)|'
        r'fires? (?:(?:has been|have been|is|was) )?assembled\b|assembled (?:camp[- ]?)?fire')
SPENT = (r'\b(?:old|former|recent|abandoned|remains?|remnants?|residues?|traces|ash\w*|cold|dead|burnt|burned|charred|scorch\w*|'
         r'blackened|soot\w*)\b')
PLACE_WORD = r'\b(?:rings?|ringing|circles?|stones?|rocks?|pit|site|place|spot|area|ground|patch|hole)\b'
SPENT_HERE = (r'(?:(?:remains|remnants|residues?|traces) of|\b(?:old|abandoned))\b[^,.;:]*fires?\b|'
              r'(?<!is )(?<!are )(?<!be )(?<!been )(?<!being )(?<!was )(?<!were )\bused to\b[^,.;:]*fires?\b|' + LAID)
FIRE_NAMED = r'fire|flame|pyre|embers|coals|hearth'
OTHER_LIGHT = r'torch|lamp|lantern|candle|brazier'
HOLDER = r'(?:lamp)?(?:sconce|bracket|holder|support)s?'
BARE_HOLDER = r'empty\b.*\b%s|%s\b.*\bempty|mount\b.*\bto use' % (HOLDER, HOLDER)


def first_of(table, text, default):
    return next((name for name, pattern in table if re.search(r'\b(?:%s)' % pattern, text)), default)


def closed_fields(p):
    """material, make, size and state of a reading prop by a first pass over its own words (what, where, quote); a field
    at its default (unknown, unknown, normal, whole) is left out of the item to keep the layer small."""
    text = ' '.join(str(p.get(f, '')) for f in ('what', 'where', 'e')).lower()
    text = re.sub(r'[^a-z0-9\- ]+', ' ', text)
    fields = {'material': first_of(MATERIAL_WORDS, text, 'unknown'), 'make': first_of(MAKE_WORDS, text, 'unknown'),
              'size': first_of(SIZE_WORDS, text, 'normal'), 'state': first_of(STATE_WORDS, text, 'whole')}
    return {k: v for k, v in fields.items() if v not in DEFAULT_FIELDS}


def bare_holder(kind, p):
    """The words name what would hold a light and say nothing is in it: the holder is drawn with nothing in it."""
    return kind in LIGHT_KINDS and bool(re.search(r'\b(?:%s)\b' % BARE_HOLDER, str(p.get('what', '')).lower()))


def camp_fire(kind, what):
    """A fire made on the ground in the open: nobody keeps it burning between two visits, as a hearth or a lamp is kept."""
    return kind == 'campfire' or (kind == 'hearth' and bool(re.search(r'\b(?:%s)' % FIRE_PIT, what))
                                  and not re.search(r'\b(?:%s)' % BUILT_FIRE, what))


def said_burning(text):
    return bool(re.search(r'\b(?:%s)' % SAID_BURNING, re.sub(NOT_NOW, ' ', text)))


def names_fire(what):
    head = re.split(r',|\b(?:in|on|of|by|near|with|at|beside|under|around|for)\b', what)[0].strip()
    return bool(re.search(r'fires?$', head)) and not re.search(PLACE_WORD, head) and not re.search(SPENT, what)


def fire_sentences(room):
    return [s for text in room for s in re.split(r'[.!?]', ' '.join(text.lower().split()))
            if re.search(FIRE_NAMED, s) and not re.search(OTHER_LIGHT, s)]


def put_out(kind, p, room=()):
    """This light or fire does not burn now. A lamp, torch, hearth or brazier burns unless the words call it out; a camp
    fire or fire pit burns only where its own words, else the room's text (`room`), say so."""
    if kind not in LIGHT_KINDS + FIRE_KINDS:
        return False
    what = str(p.get('what', '')).lower()
    words = '%s %s' % (what, str(p.get('e', '')).lower())
    if re.search(r'\b(?:%s)' % PUT_OUT, words):
        return True
    if camp_fire(kind, what):
        said = fire_sentences(room)
        if re.search(LAID, words) or any(re.search(r'\b(?:%s)' % PUT_OUT, s) for s in said): return True
        if said_burning(words) or any(said_burning(s) for s in said): return False
        return not names_fire(what) or any(re.search(SPENT_HERE, s) for s in said)
    if kind not in FIRE_KINDS or re.search(r'\b(?:%s)' % BURNING, words):
        return False
    return bool(re.search(r'\b(?:%s)' % COLD_FIRE, words))


def item_fields(p, kind='', room=()):
    """The fields a drawn item carries: the first pass, then the reread's (`_fields`) over it; a field at its default is
    left out, also where the reread's default clears the first pass's word. A light the words call out keeps no state that
    burns (data/props/rules.json unlit_states), whatever the reread answered, and an empty holder is `empty`."""
    fields = closed_fields(p)
    for field, value in p.get('_fields', {}).items():
        fields.pop(field, None)
        if value not in DEFAULT_FIELDS:
            fields[field] = value
    if bare_holder(kind, p):
        fields['state'] = 'empty'
    elif fields.get('state') not in ('ruined', 'broken') and put_out(kind, p, room):
        fields['state'] = 'out'
    return fields
