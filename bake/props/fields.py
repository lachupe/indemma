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
COLD_FIRE = (r'ash(?:es|en)?\b|cold\b|remains? of|remnants?\b|burnt (?:patch|logs|earth)|burned (?:earth|patch)|long[- ](?:gone|dormant|ago)|'
             r'dormant|recent fire\b|abandoned|ready to be lit|old (?:camp[- ]?fire|fire pit|fire site|fire\b|coals|sooty)|residues?\b|'
             r'traces\b|charred|moss(?:y)?\b|blackened fire (?:circle|ring)s?')
HOLDER = r'(?:lamp)?(?:sconce|bracket|holder|support)s?'
BARE_HOLDER = r'empty\b.*\b%s|%s\b.*\bempty|mount\b.*\bto use' % (HOLDER, HOLDER)
OLD_CAMP = r'old (?:fire ?places?|place for)'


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


def put_out(kind, p):
    """The words say this light or fire does not burn now."""
    if kind not in LIGHT_KINDS + FIRE_KINDS:
        return False
    what = str(p.get('what', '')).lower()
    words = '%s %s' % (what, str(p.get('e', '')).lower())
    if re.search(r'\b(?:%s)' % PUT_OUT, words):
        return True
    if kind not in FIRE_KINDS or re.search(r'\b(?:%s)' % BURNING, words):
        return False
    return bool(re.search(r'\b(?:%s)' % COLD_FIRE, words) or (kind == 'campfire' and re.search(r'\b%s' % OLD_CAMP, what)))


def item_fields(p, kind=''):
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
    elif fields.get('state') not in ('ruined', 'broken') and put_out(kind, p):
        fields['state'] = 'out'
    return fields
