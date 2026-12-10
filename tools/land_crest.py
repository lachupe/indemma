"""Step 8 of land_compile (FEAT.227 Ridges A; design: storage-notes canyons/canyon-design-2026-11-12.md section Ridges; Fable R4-R6, R10):
`crest`, `saddle` and `vantage` objects. Compile only: nothing here moves land (Ridges B lays them).

crest    one per hill body whose rooms say a crest (the lexicon's crest_words `names` in the name, a ridge or crest landform, or the
         `knife` words): `line` the body's ridge axis (land_hills ridge_line), else the longest exit path through its crest rooms; a body
         whose crest rooms make no line of two is `lone` (counted, never forced: R4). Per line room (`rooms`): `half` (units the strip
         reaches past the walk tube: knife or narrow 0, plain HALF_PLAIN, broad HALF_BROAD), `angle` (degrees of the faces: sheer
         SHEER, knife or narrow KNIFE, broad BROAD, else None: the hill rule), `sides` {letter: "along" | "face" | "rise" | "gentle" | "open"}
         (a face only where the words say the land falls that way, or falls on both hands; a rise where they say it climbs; gentle where the
         shared side's words, this room's or the room's across, read a gentle slope (sd-2 `gentle_slope`): never a face there, whatever
         else falls; open: the words say nothing, logged), `material` {letter: grass | stone | rock}. `axis` the bearing (degrees, 0 east, 90 north, MMapper cells) from
         the line's first room to its last; `walked` the line's segments joined by an exit.
saddle   one per pass chain (outdoor rooms named a pass, or whose reading's place kind is a mountain pass, joined by exits) with a top:
         the room whose words say `top` (highest point, saddle, col), else a summit landform. `seat` from the top's own side words: "cut"
         (the land rises on two opposite hands), "crest" (it falls on two opposite hands), "shelf" (it rises on one hand or two that meet: a
         one-sided cut, Fable R10 at 15266), else "open" (the words say neither). `crossing`: the chain room nearest the top by exits whose
         words say the road goes `over` a ridge (15270 for the Redhorn), else the top itself.
vantage  rooms whose words say a `drop` (counted only, Fable R5): `strong` when a neighbour within 2 cells stands 2 storeys lower by h_rel.
"""
import collections
import math

import land_hills
import land_world
from land_world import LETTER_OF, features, form, is_outdoor, verdict
from bake.shared import lexicon  # noqa: E402 (land_world puts the project on the path)

CREST_LANDFORMS = ('ridge',)       # land_world.form() words
HALF_PLAIN, HALF_BROAD = 4.0, 6.0        # units past the walk tube (R4: plain ridge 8 wide, broad 12)
SHEER, KNIFE, BROAD = 84.0, 74.0, 52.0   # face degrees (R4: sheer 84, narrow/knife 70-78, broad 45-60)
STEP = {'n': (0, 1), 'e': (1, 0), 's': (0, -1), 'w': (-1, 0)}
OPPOSITE = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e'}
DIAGONAL = {'northeast': 'ne', 'northwest': 'nw', 'southeast': 'se', 'southwest': 'sw'}
from bake.shared.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; metres (land_heights.STOREY_FALLBACK_M), for the vantage count)
PASS_KINDS = ('mountain_pass',)
GENTLE_KINDS = ('gentle_slope',)         # sd-2 side kinds that say the side slopes gently: a crest never stands a face there


def text_of(room):
    """The words a crest or a pass is read from: the name, the reading's summary, its verdict and feature quotes and values, the side quotes."""
    rd = room.reading or {}
    parts = [room.name or '', rd.get('summary') or '']
    for entry in (rd.get('verdicts') or {}).values():
        parts += [str(v) for v in entry[2:] if isinstance(v, str)]
    for row in rd.get('features') or ():
        parts += [str(v) for v in row[2:] if isinstance(v, (str, int, float)) and not isinstance(v, bool)]
    for side in room.sides or ():
        parts.append(side.get('quote') or '')
    return ' '.join(parts)


def says(group, text):
    return bool(lexicon.crest_word(group).search(text or ''))


def is_crest_room(room, text):
    return says('names', room.name) or form(room) in CREST_LANDFORMS or says('knife', text)


def _letters(side):
    """The compass letters a side word names ("north" -> n, "northwest" -> n and w)."""
    side = (side or '').lower()
    if side in LETTER_OF:
        return [LETTER_OF[side]] if LETTER_OF[side] in STEP else []
    return list(DIAGONAL.get(side, ''))


def side_senses(room):
    """{letter: set of "down" / "up"}: what the room's side words and rises say the land does toward each compass side."""
    out = collections.defaultdict(set)
    for side in room.sides or ():
        sense = side.get('sense') or ('down' if side.get('kind') in ('drop', 'cliff', 'gorge') else None)
        if sense in ('down', 'up'):
            for letter in _letters(side.get('side')):
                out[letter].add(sense)
    for row in (room.reading or {}).get('rises') or ():
        for letter in _letters(row[0]):
            if row[1] in ('-', '--'):
                out[letter].add('down')
            elif row[1] in ('+', '++'):
                out[letter].add('up')
    for row in features(room, 'relief', 'drop'):
        for word in str(row[2]).replace(',', ' ').split():
            for letter in _letters(word):
                out[letter].add('down')
    return out


def gentle_letters(room):
    """The compass letters whose sd-2 side rows on this room read a gentle slope (GENTLE_KINDS)."""
    return {letter for side in room.sides or () if side.get('kind') in GENTLE_KINDS and side.get('where', 'here') in ('here', None)
            for letter in _letters(side.get('side'))}


def _gentle_sides(room, rooms, layout):
    """The letters of `room` whose shared side reads a gentle slope: its own words, or the words of a room across (one the drawn
    `layout` puts against that side) on its side toward this room."""
    out = set(gentle_letters(room))
    for letter in STEP:
        if any(OPPOSITE[letter] in gentle_letters(rooms[j]) for j in layout.beside(room.id, letter) if j in rooms):
            out.add(letter)
    return out


def _material(text, room):
    if says('grass', text):
        return 'grass'
    if says('stone', text) or verdict(room, 'ground') in ('rock', 'gravel', 'stone'):
        return 'stone'
    return 'rock'


def cross_section(room, text, along, gentle=()):
    """(half, angle, sides, material) of a line room (see the module text); `gentle` the letters whose words read a gentle slope."""
    sheer, knife, broad = says('sheer', text), says('knife', text) or says('narrow', text), says('broad', text)
    half = 0.0 if knife else HALF_BROAD if broad else HALF_PLAIN
    angle = SHEER if sheer else KNIFE if knife else BROAD if broad else None
    senses, both = side_senses(room), says('both', text)
    sides, material = {}, {}
    for letter in STEP:
        if letter in along:
            sides[letter] = 'along'
        elif letter in gentle:
            sides[letter] = 'gentle'
        elif 'down' in senses[letter] or (both and letter not in room.exs):
            sides[letter] = 'face'
        elif 'up' in senses[letter]:
            sides[letter] = 'rise'
        else:
            sides[letter] = 'open'
        material[letter] = _material(' '.join(s.get('quote') or '' for s in room.sides or () if letter in _letters(s.get('side'))) or text, room)
    return half, angle, sides, material


def _path(rooms, nodes):
    """The longest exit path through `nodes` (two sweeps, as land_hills.ridge_line)."""
    adjacent = {i: [b for ts in rooms[i].exs.values() for b in ts if b in nodes] for i in nodes}
    best = []
    for start in sorted(nodes):
        far, _ = land_hills._sweep(start, adjacent)
        _, path = land_hills._sweep(far, adjacent)
        if len(path) > len(best):
            best = path
    return best[::-1] if best[:1] > best[-1:] else best


def bearing(a, b):
    return round(math.degrees(math.atan2(b.y - a.y, b.x - a.x)) % 360.0, 1)


def crests(rooms, hills, h_rel, not_crest=(), layout=None):
    """[{"body", "line", "axis", "rooms", "walked", "lone"}] for the hill bodies that say a crest (see the module text). `rooms` stand
    on their drawn cells and `layout` is the drawn layout (land_world.drawn(), read_drawn(); by default the rooms' own cells): a member's
    `at` and the rooms across its sides are where the client draws them, never MMapper's cells (route A, 2026-11-29). `not_crest`
    (room ids, land_hand.json's `not_crest`, bake/inputs/hand_readers.py read_land_extras(); MAPEDIT.1307): rooms the hand says are no crest room,
    whatever their words: no line room, no lone crest, so no knife faces."""
    never = {str(i) for i in not_crest or ()}
    out = []
    layout = layout if layout is not None else land_world.layout_of(rooms)
    for n, hill in enumerate(hills):
        texts = {i: text_of(rooms[i]) for i in hill['members']}
        crest = {i for i in hill['members'] if str(i) not in never and is_crest_room(rooms[i], texts[i])}
        if not crest:
            continue
        line = hill['ridge'] if len(hill['ridge']) >= 2 and crest & set(hill['ridge']) else _path(rooms, crest)
        line = [i for i in line if str(i) not in never]       # (the hill's ridge line may run through a room the hand took out)
        if len(line) < 2:
            out.append({'body': n, 'line': [], 'lone': sorted(crest), 'axis': None, 'rooms': {}, 'walked': []})
            continue
        on = set(line)
        per = {}
        for k, i in enumerate(line):
            room = rooms[i]
            near = {line[j] for j in (k - 1, k + 1) if 0 <= j < len(line)}
            along = [l for l, ts in room.exs.items() if l in STEP and any(t in near for t in ts)]
            half, angle, sides, material = cross_section(room, texts[i], along, _gentle_sides(room, rooms, layout))
            per[str(i)] = {'half': half, 'angle': angle, 'sides': sides, 'material': material, 'floor': h_rel.get(i, 0.0),
                           'at': [room.x, room.y] if room.x is not None else None}
        ends = [rooms[line[0]], rooms[line[-1]]]
        axis = bearing(*ends) if all(r.x is not None for r in ends) else None
        walked = [[a, b] for a, b in zip(line, line[1:]) if any(b in ts for ts in rooms[a].exs.values())]
        out.append({'body': n, 'line': line, 'lone': sorted(crest - on), 'axis': axis, 'rooms': per, 'walked': walked})
    return out


def _is_pass(room):
    name = (room.name or '').lower().replace(',', ' ').split()
    kinds = [row[2] for row in features(room, 'place', 'kind')]
    return 'pass' in name or form(room) == 'pass' or any(k in PASS_KINDS for k in kinds)


def seat_of(room):
    """The pass top's seat from its own side words (see the module text): cut, crest, shelf or open."""
    senses = side_senses(room)
    up = {l for l in STEP if 'up' in senses[l] and l not in room.exs}
    down = {l for l in STEP if 'down' in senses[l] and l not in room.exs}
    if any(OPPOSITE[l] in up for l in up):
        return 'cut'
    if any(OPPOSITE[l] in down for l in down):
        return 'crest'
    return 'shelf' if up else 'open'


def _distances(rooms, start, inside):
    seen, queue = {start: 0}, collections.deque([start])
    while queue:
        a = queue.popleft()
        for b in sorted(t for ts in rooms[a].exs.values() for t in ts):
            if b in inside and b not in seen:
                seen[b] = seen[a] + 1
                queue.append(b)
    return seen


def saddles(rooms):
    """[{"chain" (first room), "rooms" (count), "members" (the chain's room ids, sorted), "top", "seat", "crossing", "up", "down"}] per pass chain with a top."""
    members = {i for i, r in rooms.items() if is_outdoor(r) and _is_pass(r)}
    adjacent = {i: [b for ts in rooms[i].exs.values() for b in ts if b in members] for i in members}
    seen, out = set(), []
    for start in sorted(members):
        if start in seen:
            continue
        chain = set(land_hills._sweep(start, adjacent)[1]) | {start}
        stack = [start]
        while stack:
            for b in adjacent[stack.pop()]:
                if b not in chain:
                    chain.add(b)
                    stack.append(b)
        seen |= chain
        texts = {i: text_of(rooms[i]) for i in chain}
        tops = sorted(i for i in chain if says('top', texts[i])) or sorted(i for i in chain if form(rooms[i]) == 'hilltop')
        if not tops:
            continue
        top = tops[0]
        far = _distances(rooms, top, chain)
        over = sorted((far[i], i) for i in chain if i in far and says('over', texts[i]))
        senses = side_senses(rooms[top])
        out.append({'chain': min(chain), 'rooms': len(chain), 'members': sorted(chain), 'top': top, 'seat': seat_of(rooms[top]),
                    'crossing': over[0][1] if over else top, 'up': sorted(l for l in STEP if 'up' in senses[l]),
                    'down': sorted(l for l in STEP if 'down' in senses[l])})
    return out


def vantages(rooms, h_rel, layout=None):
    """{"words": rooms whose words say a drop, "strong": those with a neighbour within 2 cells 2 storeys lower by h_rel}: cells of the
    drawn `layout` (crests())."""
    layout = layout if layout is not None else land_world.layout_of(rooms)
    words, strong = [], []
    for i, r in sorted(rooms.items()):
        if not is_outdoor(r) or not says('drop', text_of(r)):
            continue
        words.append(i)
        if r.x is None:
            continue
        own = h_rel.get(i, 0.0)
        near = [j for dx in range(-2, 3) for dy in range(-2, 3) for j in layout.at_cell(r.x + dx, r.y + dy, r.z, layout.frame(i)) if j != i]
        if any(h_rel.get(j, 0.0) <= own - 2 * STOREY for j in near):
            strong.append(i)
    return {'words': words, 'strong': strong}


def census(crest_objects, saddle_objects, vantage):
    """land_compile's `counts.crest`."""
    sides = [k for c in crest_objects for r in c['rooms'].values() for k in r['sides'].values()]
    sharp = sum(1 for c in crest_objects for r in c['rooms'].values() for k in r['sides'].values() if k == 'face' and (r['angle'] or 0) >= 70)
    rims = sum(1 for c in crest_objects for r in c['rooms'].values() if list(r['sides'].values()).count('face') == 1)
    seats = collections.Counter(s['seat'] for s in saddle_objects)
    return {'crests': sum(1 for c in crest_objects if c['line']), 'lone': sum(1 for c in crest_objects if not c['line']),
            'members': sum(len(c['line']) for c in crest_objects), 'faces': sides.count('face'), 'sharp_faces': sharp,
            'open_sides': sides.count('open'), 'rims': rims, 'saddles': len(saddle_objects),
            'seats': dict(sorted(seats.items())), 'vantage_words': len(vantage['words']), 'vantage_strong': len(vantage['strong'])}
