"""The closed fields of a baked prop (FEAT.126, DESIGN 3.2): material, make, size and state. A first pass reads them from
the reading's own words (closed_fields); the props reread's answer (tools/props_amounts.py with_reread, `_fields`) wins
over it where it answered (item_fields). The props bake (tools/props_bake.py) writes them into the layer's items."""
import re

# The closed vocabulary of the reading's fields (DESIGN 3.2); the first pass fills them from words, `unknown` otherwise.
MATERIALS = ('dressed_stone', 'rough_stone', 'living_rock', 'marble', 'brick', 'timber', 'living_wood', 'wicker', 'iron',
             'bronze', 'bone', 'earth', 'crystal', 'ice', 'cloth', 'unknown')
MAKES = ('built', 'carved', 'natural', 'grown', 'unknown')
SIZES = ('small', 'normal', 'large', 'massive')
STATES = ('whole', 'worn', 'ruined', 'broken')
DEFAULT_FIELDS = ('unknown', 'normal', 'whole')


# --- The first pass of the closed fields (script first, stage 4's reread second) ------------------------------------------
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


def item_fields(p):
    """The fields a drawn item carries: the first pass, then the reread's (`_fields`) over it; a field at its default is
    left out, also where the reread's default clears the first pass's word."""
    fields = closed_fields(p)
    for field, value in p.get('_fields', {}).items():
        fields.pop(field, None)
        if value not in DEFAULT_FIELDS:
            fields[field] = value
    return fields
