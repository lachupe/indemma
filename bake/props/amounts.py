"""The amounts of the props reread (FEAT.126 amounts) as the props bake (tools/props_bake.py) takes them: rr-7's count
`n` is 0 both for a mass (littered, strewn, heaps, rows of) and for no number given; the amount reread
(tools/props_reread.py amounts) answers one, few, many or covers for those items, and the bake writes the layer's word
into the item (`amount`, amount_word(): one, few, many or littered, FEAT.306 step 2b), which the client stands as several
pieces on its one amount scale (src/runtime/rooms/prop_amounts.gd, PiecePlacer.of_words()).

with_reread() is the whole rr-7 answer as the bake takes it (FEAT.126 stage 4b): its kind and verdict decide the item
(`_reread`), its closed fields ride on it (`_fields`), its count and place fill `n` and `where`; a littered mass the
reread counted no number for keeps no count of the first reading's."""
import gzip
import json
import os
import re

from bake.shared import code_ran
from bake.shared.paths import ROOT

RR7 = os.path.join(ROOT, 'data', 'props', 'readings_rr7.jsonl.gz')
AMOUNT_RANK = {'one': 0, 'few': 1, 'many': 2, 'littered': 3}
AMOUNT_WORDS = os.path.join(ROOT, 'data', 'props', 'amount_words.json')


@code_ran.memo()
def amount_words():
    with open(AMOUNT_WORDS, encoding='utf-8') as handle:
        return json.load(handle)


@code_ran.memo()
def littered_words():
    """The words of amount_words.json that say a mass lies littered, longest first."""
    return tuple(sorted(amount_words()['littered'], key=len, reverse=True))


LITTERED = re.compile(r'\b(?:%s)\b' % '|'.join(re.escape(w) for w in littered_words()))


def norm(text):
    return re.sub(r'[^a-z0-9]+', ' ', (text or '').lower()).strip()


def load_rr7(path=RR7):
    """{room key: {item id: rr-7 item}} of the props reread; the file must exist."""
    with gzip.open(path, 'rt', encoding='utf-8') as f:
        return {d['key']: d['items'] for d in map(json.loads, f)}


def amount_word(p, said):
    """The layer's amount of the reading prop or row `p` from the reread's answer `said` (None where it gave none it knows):
    `covers` (the floor covered, buried) is littered, and so is `many` where `p`'s own words (its quote `e` and what it is)
    say one of LITTERED; else the reread's word."""
    amount = said.get('amount')
    if amount == 'covers' or (amount == 'many' and LITTERED.search(norm('%s %s' % (p.get('e', ''), p.get('what', ''))))):
        return 'littered'
    return amount if amount in AMOUNT_RANK else None


def with_amount(p, said):
    """The reading prop or row `p` with the layer's `amount` (amount_word()) and whether the reread called it the same thing
    as another item (`_same`, its note "same as pN"), from `said`, its rr-7 item (None: `p` as it is)."""
    if not said:
        return p
    out = dict(p)
    if amount_word(p, said):
        out['amount'] = amount_word(p, said)
    if 'same as' in str(said.get('note', '')).lower():
        out['_same'] = True
    return out


def part_only(kind, thing, words):
    """Whether `words` (norm()ed) name a part of a counted `kind` and no whole one: `thing` is the pattern of its names."""
    part = amount_words()['parts'].get(kind)
    return bool(part) and re.search(r'\b(?:%s)\b' % part, words) is not None and re.search(r'\b(?:%s)' % thing, words) is None


def only_there(thing, words):
    """Whether `words` (norm()ed) say of the thing no more than that it is there, old or worn: "an old bench"."""
    worn = '|'.join(amount_words()['worn'])
    return re.search(r'\b(?:a|an|the) (?:(?:%s) )*(?:%s)s?\b' % (worn, thing), words) is not None


def one_thing(thing, mine, theirs, contents):
    """Whether two mentions, one the room's object line and one its description (`contents`: the object lines, norm()ed),
    use the same name for a thing and the description tells nothing that would set a second one apart."""
    in_lines = [any(words in line for line in contents) for words in (mine, theirs)]
    names = [{m.group(0) for m in re.finditer(r'\b(?:%s)\w*' % thing, words)} for words in (mine, theirs)]
    if in_lines[0] == in_lines[1] or not names[0] & names[1]:
        return False
    described = theirs if in_lines[0] else mine
    return only_there(thing, described)


def merge_count(same, p, category, kind, thing, contents):
    """What a merged reading prop or row adds to the item it rides on (`same`): the larger amount, and, where both are
    reading props the reread did not call the same thing, their counts added ("a statue by the door ... another statue
    in the corner": two statues stay two). A count is 1 where none was given; an amount above one wins over counts."""
    amount = p.get('amount')
    if AMOUNT_RANK.get(amount, 0) > AMOUNT_RANK.get(same.get('amount', 'one'), 0):
        same['amount'] = amount
    n = p.get('n')
    if p.get('_older'):
        if isinstance(n, int) and not same.get('amount') and not amount and n > max(1, same.get('n', 1)):
            same['n'] = min(99, n)
        return
    if category != 'prop' or same.get('source') != 'prop' or p.get('_same') or same.get('amount') or amount:
        return
    said = re.search(r'"([^"]*)"', str(same.get('evidence', '')))
    mine, theirs = norm(str(p.get('e', ''))), norm(said.group(1)) if said else ''
    if mine and theirs and (mine in theirs or theirs in mine):
        return
    if part_only(kind, thing, mine):
        return
    n = int(n) if isinstance(n, (int, float)) and not isinstance(n, bool) and 1 <= n <= 99 else 1
    if theirs and part_only(kind, thing, theirs) and not same.get('_whole'):
        same['_whole'] = True
        same.pop('n', None)
        if n > 1:
            same['n'] = n
        return
    if n == 1 and same.get('n', 1) == 1 and one_thing(thing, mine, theirs, contents):
        return
    same['n'] = min(99, int(same.get('n', 1)) + n)


REREAD_NOT_PROPS = ('crowd', 'loose', 'system', 'none')
CLOSED_FIELDS = ('material', 'make', 'size', 'state')
COMPASS = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest')
SIDE_WORD = re.compile(r'\b(?:north|south|east|west)', re.I)


def reread_where(where, place):
    """The reading's `where` with the reread's place carried: the place alone where the reading said nowhere ('' or
    'here'), the reading's words plus a compass side where they name no side, the reading's words otherwise. A view
    (`far`) and `unknown` add nothing."""
    where = str(where or '').strip()
    if place not in COMPASS + ('centre', 'walls', 'around'):
        return where
    if where.lower() in ('', 'here'):
        return place
    if place in COMPASS and not SIDE_WORD.search(where):
        return where + ', ' + place
    return where


def with_reread(p, said, exit=False):
    if not said:
        return p
    out = with_amount(p, said)
    if out is p:
        out = dict(p)
    out['_fields'] = {f: said[f] for f in CLOSED_FIELDS if isinstance(said.get(f), str)}
    if exit:
        return out
    out['_reread'] = said
    n = said.get('n')
    if isinstance(n, int) and not isinstance(n, bool) and 1 <= n <= 99:
        out['n'] = n
    elif out.get('amount') == 'littered':
        out.pop('n', None)
    out['where'] = reread_where(out.get('where', ''), said.get('place'))
    return out


REREAD_TALLIES = ('items it decided, by category', 're-kinded (reading key -> reread kind)', 'mismap, by its kind',
                  'not a prop, by outcome', 'seen far off (its place far), by kind',
                  'goods read off a growing plant: the plant kept, by reading key')


def plant_of(p):
    """The reading prop or row `p` whose reread answered the fruit gathered from it, as the plant that bears it: the registry decides its
    kind; the count, the amount, the size and the state are the fruit's and go, the place and what it is made of stay."""
    out = {k: v for k, v in p.items() if k not in ('_reread', 'n', 'amount')}
    out['_fields'] = dict(p.get('_fields', {}), size='normal', state='whole')
    return out


def reread_decision(said, row_of, tally, category, regkey, end):
    """(why, row, kind) of a reading item the reread answered (`said`): why is the outcome's reason when it is not drawn
    -- the reread's non-prop kind (crowd, loose, system, none), its kind's registry decision when that is not draw, or
    mismap (verdict) -- else '' with the registry row and the client kind to draw it as. `row_of` resolves a registry
    key (aliases followed); `tally` ({name: Counter}) counts the report's REREAD_TALLIES."""
    tally[REREAD_TALLIES[0]][category] += 1
    kind = str(said['kind']).strip().lower().replace(' ', '_').replace('-', '_')
    if kind in REREAD_NOT_PROPS:
        tally[REREAD_TALLIES[3]][kind] += 1
        return kind, None, kind
    row = row_of(kind)
    if row['decision'] != 'draw':
        tally[REREAD_TALLIES[3]][row['decision']] += 1
        return row['decision'], None, kind
    if said.get('verdict') == 'mismap':
        tally[REREAD_TALLIES[2]][kind] += 1
        return 'mismap', None, kind
    if row is not end:
        tally[REREAD_TALLIES[1]]['%s -> %s' % (regkey, kind)] += 1
    return '', row, kind
