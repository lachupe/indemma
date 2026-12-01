"""Where a reading's prop stands, for the props bake (tools/props_bake.py): the side or corner its `where` names (where_of()), and
the gateway a way-only kind hangs in (gateway(), hang(); the Old Castle Gate 5048, 2026-11-11: a portcullis read with no side
was drawn nowhere). Such a kind is only ever a way's look, never a thing standing in a room
(RoomProps.WAY_ONLY_KINDS): the bake gives it its side here or decides it hangs in none (a declared outcome, listed in the bake
report as "way-only kinds in no gateway"); props_bake never writes one without a side (BakeError). The bake decides the look."""
import re

SIDES4 = ('north', 'east', 'south', 'west')
SIDE = re.compile(r'\b(north|east|south|west)(?:ern|wards?)?\b', re.I)
# A corner by its two sides, "the south-eastern corner", "north-west", "northeast".
CORNER = re.compile(r'\b(north|south)[- ]?(east|west)(?:ern|wards?)?\b', re.I)
# A place the prop's name cannot say (PropSlots.toward_slots() takes a side or a corner only): by the thing it is
# beside, the back or the front of the room, its middle (kept free for the walkable cross), a corner not named.
UNSAID = re.compile(r'\b(back|rear|front|beside|next to|near|nearby|behind|between|opposite|centre|center|middle|'
                    r'corner|end of|foot of|top of|edge of|entrance|door(?:way)?)\b', re.I)


def where_of(text, sided):
    """(suffix, how) for a reading's `where`: the side or corner the prop's name carries ('' for none) and how its
    place came out -- 'a side', 'a corner', 'no particular place', or 'not expressible: <word>' (placed where its kind
    stands by default, and counted in the report)."""
    text = str(text or '')
    corner = CORNER.search(text)
    if corner and not sided:
        return corner.group(1).lower() + corner.group(2).lower(), 'a corner'
    sides = {m.group(1).lower() for m in SIDE.finditer(CORNER.sub(' ', text))}
    if corner and sided:
        return '', 'not expressible: a corner of a way through'
    if len(sides) == 1:
        return sides.pop(), 'a side'
    if len(sides) > 1:
        return '', 'not expressible: several sides'
    unsaid = UNSAID.search(text)
    if unsaid:
        return '', 'not expressible: ' + unsaid.group(1).lower()
    return '', 'no particular place'


def norm(text):
    return re.sub(r'[^a-z0-9]+', ' ', (text or '').lower()).strip()


# The doorway kinds that are only ever a way's look, never a thing standing in a room (RoomProps.WAY_ONLY_KINDS): a portcullis
# hangs in its gateway or is not drawn. The bake gives every one it writes its side (gateway()); one with no gateway is a
# declared outcome, never an unsided item (BakeError).
WAY_ONLY_KINDS = ('portcullis',)
# A portcullis the words lay down: fallen, shattered, in pieces on the ground. It hangs in no gateway.
FALLEN = re.compile(r'\b(shattered|fallen|lies|lying|on the (?:ground|floor)|in (?:\w+ )?pieces|smashed|torn down)\b', re.I)
# A grate over or under the room: the vertical way's own hatch (its door) is the thing.
OVERHEAD = re.compile(r'\b(ceiling|above|overhead|roof)\b', re.I)
UNDERFOOT = re.compile(r'\b(floor|below|beneath|underfoot|down)\b', re.I)


def gateway(ctx, kind, p, quote, where_side):
    """(side, how) of the way a way-only kind with no side of its own hangs in, or ('', why) where it hangs in none. In order:
    a portcullis the words lay down (FALLEN) hangs nowhere; a side its own `where` names is that side (a way out there or none);
    the reading's own exit whose quote is the prop's quote ("A large iron gate hangs here": the Old Castle Gate's south way);
    a grate in the ceiling or the floor is the up or down way's; the word rules' side; the room's single way out. Up and down
    come back as such: no side hangs them (the caller hands them to that way's hatch)."""
    said = '%s %s' % (p.get('what', ''), p.get('where', ''))
    if FALLEN.search(said):
        return '', 'laid on the ground by its words: hangs in no gateway'
    if where_side:
        return where_side, 'a side'
    q = norm(quote)
    named = []
    for side, e in sorted((ctx['reading'].get('exits') or {}).items()):
        if not isinstance(e, dict):
            continue
        quotes = [norm(str(v[2])) for v in (e.get('kind'), e.get('door')) if isinstance(v, list) and len(v) > 2]
        if q and any(o and (o in q or q in o) for o in quotes):
            named.append(side)
    if len(named) == 1:
        return named[0], 'the exit its quote names'
    where = str(p.get('where', ''))
    if OVERHEAD.search(where):
        return 'up', 'overhead: the up way'
    if UNDERFOOT.search(where):
        return 'down', 'underfoot: the down way'
    word_side = ctx['word_sides'].get(kind, '')
    if word_side:
        return word_side, 'the word rules'
    ways = [s for s in SIDES4 if s in ctx['open']]
    if len(ways) == 1:
        return ways[0], 'the single way out'
    return '', 'no gateway: no way named and %d ways out' % len(ways)


def hang(ctx, kind, p, quote, where_side, no_gateway):
    """(side, how, '') where the way-only kind hangs on a side of the room; ('', how, outcome) where it does not: `placement` for no
    gateway (a side with no way out, a vertical way with no door, words that lay it down), `doorway_elsewhere` for a grate over or
    under the room whose hatch (the up or down way's door) draws it. Each one in no gateway goes on `no_gateway` for the report."""
    side, how = gateway(ctx, kind, p, quote, where_side)
    if side in ('up', 'down'):
        door = 'DOOR' in ((ctx['room'].get('xf') or {}).get(side[0]) or ())
        return '', how, 'doorway_elsewhere' if door else 'placement'
    if side and side not in ctx['open']:
        how = 'no way out %s' % side
        side = ''
    if not side:
        no_gateway.append({'key': ctx['key'], 'kind': kind, 'quote': quote, 'why': how})
        return '', how, 'placement'
    return side, how, ''
