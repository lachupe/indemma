"""Step 6 of land_compile (FEAT.227 round R1): `trench` objects, the canyon bodies (storage-notes canyons/canyon-design-2026-11-12.md
section 1, Fable C1-C5). A canyon is one thing per chain of rooms: it goes DOWN into the land (bake/land/landform_field.py canyon_sinks()
sinks its members' floors; the plain round it stays put), its walls are abrupt faces (drawn by bake/planes/abrupt_face.py from round R2).

members  outdoor rooms whose name names a canyon form (the lexicon's `canyon_forms`: crevice, crevasse, fissure, cleft, gully, gulch,
         ravine, gorge, canyon, defile, chasm, abyss, rift), unless the landform is a rim or a wall (a "Canyon Trail" on the cliff top is
         the rim, "A Very Deep Crevice" on a ledge of the wall a perch, "Grasslands near a Crevice" the land beside it: the lexicon's
         canyon_words `beside`, unless the reading calls the room itself a ravine or gorge); and outdoor rooms the reading calls ravine or gorge; a gully
         verdict only beside a named member (the gully verdicts are often brooks). Indoor rooms never.
floors   the fall cells: deathtrap members, the deathtraps a member or rim reads `--` toward, and deathtraps touching those (fall cells
         join by touching, 8 neighbours at one z: the Trollshaws chasm is one body, not five).
chain    members joined over exits (either way, so a one-way drop joins too), fall cells joined by touching a chain room's cell: one body.
rims     rim-landform rooms (cliff_top, gorge_rim) joined in runs, kept when a run touches a chain by an exit, a `--` rise or a cell beside
         a fall cell, or names a canyon form; each run goes to the body it touches (lowest index). `rim_sides`: {rim: [letters toward it]}.
axis     the chain's walk tree, centre to centre: [[a, b]] over exits between chain rooms, fall cells joined through their cells.
ends     chain rooms with at most one chain neighbour: `open` when an exit leads out of the chain (to its rim too: a way out), else closed.
rooms    per chain room (str id): `depth` (units the floor sinks under its rim: feet from the words x FOOT, else the class of its form,
         x DEEP for deep words, x SHALLOW for shallow ones, at most DEPTH_MOST; a fall cell at least FALL_LEAST, uncapped), `depth_by`,
         `bed_half` (units, the bed's half width: the form's class, narrow x NARROW, wide x WIDE), `walls` {letter: "wall" | "exit" |
         "along" | "water" (water across, or a hand open-water side) | "none"} (a verdict-only member is walled only beside different land or with a cliff or narrow word, else its
         closed sides are "none": a sunk bed, no walls), `overhang`, `material` (the land reading's rock family, else rock), `fall` (a fall cell),
         `bank` (the user's CU2, 2026-11-12: a brook-like gully, a gully member whose room is water or whose words name a brook, is walled
         low whatever its verdict: "rock", low rock walls, where its words are rocky or a room round it is HILLS or MOUNTAINS; else
         "earth", low earth banks in the fields; its depth at most BROOK_DEPTH; None for any other member).
depth_m  highest rim h_rel minus the lowest floor (else member) h_rel (the reading's own heights; kept for land_report's check).
bridges  the decks (the settle's bridges and decks) touching the chain or spanning it; `spans` {deck: [members under it]} (the solve keeps
         each a deck's clearance under it: landform_field.canyon_sinks()), `banks` {deck: [the rooms it walks onto]} (it stands at them).
falls    a fall cell in no chain is no body (FIX.493, the user, 2026-11-13: "The death trap is just an EXIT, no need to draw stuff as
         a whole room behind it. If there is a DROP in height right after room edge in that direction - this is enough!"), nor is a
         chain whose members are all deathtraps: a deathtrap draws no bed, no walls, no plate; the room stepping into it owns the drop
         (bake/side_plan/side_facts.py death_facts()). A deathtrap stays a fall cell of a chain that has rooms of its own (the Canyon 6587).
crossing `crossing` of a member's row: the rooms outside the body a walked path goes on to (FIX.1400, ADR 0451), where the path comes in
         and leaves again: two or more ways of its own, or one each in a body of exactly two rooms that walk to each other. A way is a
         compass exit open both ways, no climb, to a dry room on the land. A river member, a fall cell, a one-way drop is none. The
         solve (landform_field.canyon_sinks()) and the planes (canyon_planes) read it.
gorge    a memberless body (gorges()): a deck spanning no member whose words name a cut or a river under it is a gorge of its own,
         its axis across the span (bake/surface/canyon_gorge.py: the surface places it, the planes draw its walls, the river runs on its bed).
"""
import collections
import re

from bake.room_rules.room_facts import death_kind
from bake.surface.land_world import LETTER_OF, feature_value, features, form as land_form, is_outdoor, rock as land_rock, verdict
from bake.surface import canyon_gorge
from bake.shared import lexicon, vocab
from bake.inputs import sky as room_sky  # noqa: E402
from bake.shared.grid import STEEP_MIN  # noqa: E402

CANYON_FORMS = lexicon.CANYON_FORMS
# the room's land shape (land_world.form(): the land reading lc-3, FEAT.289) that makes it a member, a rim, or never a bed
MEMBER_LANDFORMS = ('trench_floor',)
BESIDE_LANDFORMS = ('gully',)                   # a form member only beside a named one
RIM_LANDFORMS = ('cliff_top', 'trench_rim')
NOT_BED = RIM_LANDFORMS + ('ledge',)            # on the rim or on the wall, never the bed
# the rock family of the room's faces (land_world.rock(): lc-3 `rock`) that is earth, not rock: a brook's banks, a canyon's earth walls
EARTH_ROCKS = ('clay', 'earth_bank', 'peat')
WATER_TERRAINS = tuple(vocab.terrain('water_and_under'))
STEP = {'n': (0, 1), 'e': (1, 0), 's': (0, -1), 'w': (-1, 0)}
AROUND = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
# The depth by class (units; the design's C3, the user's "canyons need not be deep otherwise"): a crevice or a gully a storey, a
# ravine 6, a gorge or a canyon 10; deep x1.3, shallow x0.6, at most DEPTH_MOST. A deathtrap's drop is deep: at least FALL_LEAST
# (three storeys), whatever the words.
DEPTH_CLASS = {'crevice': STEEP_MIN, 'gully': STEEP_MIN, 'ravine': 6.0, 'gorge': 10.0, 'canyon': 10.0}
DEEP, SHALLOW = 1.3, 0.6
DEPTH_MOST = 19.0
FALL_LEAST = 3 * STEEP_MIN
FOOT = 0.3                      # units a foot (bake/side_plan/side_facts.py FOOT: the user, "fifty feet" is 15)
# The bed's half width by class (units; the design's P1 "a slot about 4 units wide", P2 "a canyon floor about 12 units wide").
HALF_CLASS = {'crevice': 2.0, 'gully': 2.5, 'ravine': 3.5, 'gorge': 5.0, 'canyon': 6.0}
NARROW, WIDE, HALF_LEAST = 0.6, 1.5, 1.5
BROOK_DEPTH = STEEP_MIN / 2.0   # a brook-like gully's low walls or banks (CU2): half a storey
ROCKY_TERRAINS = ('HILLS', 'MOUNTAINS')
FEET = re.compile(r"\b([a-z]+(?:[- ][a-z]+)?|\d+)[- \n](feet|foot|ft|yards?)\b", re.I)
WORD_ROWS = (('relief', 'cliff'), ('relief', 'cliff_height'), ('relief', 'drop'), ('relief', 'slope'), ('place', 'scale'),
             ('place', 'enclosure'), ('place', 'shape'))


def _named(facts, i):
    return any(f in CANYON_FORMS for f in (facts.get(i) or {}).get('forms', ()))


def _beside(room):
    """Whether the name puts the room by its canyon, not in it ("Grasslands near a Crevice", "Canyon Trail", "Edge of the Gorge")."""
    return bool(lexicon.canyon_word('beside').search(room.name or ''))


def _form(facts, room):
    """The canyon class of a member: its name's form (the first of CANYON_FORMS it names), else a gully by its land shape, else the
    deepest kind its land reading's side rows give a cut (canyon, ravine), else a ravine."""
    named = [f for f in CANYON_FORMS if f in (facts.get(room.id) or {}).get('forms', ())]
    if named:
        return min(named, key=lambda f: -DEPTH_CLASS[f])      # "Gorge Gully": the deeper class
    if land_form(room) == 'gully':
        return 'gully'
    kinds = {v[1] for v in ((room.land or {}).get('sides') or {}).values() if isinstance(v, list) and len(v) > 1}
    return 'canyon' if 'canyon' in kinds else 'ravine'


def _outdoor(room):
    if room.reading:
        return is_outdoor(room)
    return not room_sky.covered(room_sky.of_room({'sky': room.sky, 'terrain': room.terrain or ''}))


def _undrawn(room):
    return death_kind.undrawn(verdict(room, 'deathtrap'), room.name, room.desc)


def _down_targets(room):
    """Rooms the room reads `--` toward over an exit."""
    out = []
    for row in (room.reading or {}).get('rises') or ():
        letter = LETTER_OF.get(row[0])
        if letter and row[1] == '--':
            out += room.exs.get(letter, ())
    return out


def _components(nodes, adjacent):
    seen, out = set(), []
    for start in sorted(nodes):
        if start in seen:
            continue
        comp, stack = [], [start]
        seen.add(start)
        while stack:
            a = stack.pop()
            comp.append(a)
            for b in sorted(adjacent.get(a, ())):
                if b in nodes and b not in seen:
                    seen.add(b)
                    stack.append(b)
        out.append(sorted(comp))
    return sorted(out, key=lambda c: c[0])


def words_of(room):
    """The room's words a canyon's depth, width and overhang are read from: its name, the reading's summary and its relief and place rows
    (values and quotes)."""
    parts = [room.name or '', (room.reading or {}).get('summary') or '']
    for category, key in WORD_ROWS:
        for row in features(room, category, key):
            parts += [str(v) for v in row[2:] if isinstance(v, (str, int, float)) and not isinstance(v, bool)]
    return ' '.join(parts)


def feet_of(text):
    """The largest number of feet (or yards) the words quote, in feet, or None."""
    from bake.side_plan.side_facts import word_number
    best = None
    for m in FEET.finditer(text or ''):
        n = word_number(m.group(1).replace('\n', ' '))
        if n:
            n *= 3 if m.group(2).lower().startswith('yard') else 1
            best = n if best is None else max(best, n)
    return best


def depth_of(room, form, fall):
    """(units, why): how far the member's floor sinks under its rim."""
    text = words_of(room)
    feet = feet_of(text)
    if feet:
        depth, why = feet * FOOT, '%d feet' % feet
    else:
        depth, why = DEPTH_CLASS[form], form
        if lexicon.canyon_word('deep').search(text) or feature_value(room, 'relief', 'cliff_height') in ('high', 'immense'):
            depth, why = depth * DEEP, why + ', deep'
        elif lexicon.canyon_word('shallow').search(text):
            depth, why = depth * SHALLOW, why + ', shallow'
    if fall:
        return round(max(FALL_LEAST, depth), 2), why + ', a fall (at least %g)' % FALL_LEAST
    return round(min(DEPTH_MOST, depth), 2), why + (', capped' if depth > DEPTH_MOST else '')


def half_of(room, form):
    text = words_of(room)
    half = HALF_CLASS[form]
    if lexicon.canyon_word('narrow').search(text):
        half *= NARROW
    elif lexicon.canyon_word('wide').search(text):
        half *= WIDE
    return round(max(HALF_LEAST, half), 2)


def bank_of(room, form, rooms, at):
    """The user's CU2: "rock" | "earth" for a brook-like gully (a gully member whose room is water or whose words name a brook), by its
    rock: the land reading's rock family where it read one (EARTH_ROCKS earth, any other rock), else rock where its words are rocky or a
    room beside it (an exit's or a grid neighbour's) is hills or mountains; else earth. None for any other member."""
    text = words_of(room)
    if form != 'gully' or not (room.terrain in WATER_TERRAINS or lexicon.canyon_word('brook').search(text)):
        return None
    near = {t for ts in room.exs.values() for t in ts}
    if room.x is not None:
        near |= {i for dx, dy in AROUND for i in at.get((room.x + dx, room.y + dy, room.z), ())}
    read = land_rock(room)
    if read:
        return 'earth' if read in EARTH_ROCKS else 'rock'
    rocky = lexicon.canyon_word('rocky').search(text) or any(rooms[i].terrain in ROCKY_TERRAINS for i in near if i in rooms)
    return 'rock' if rocky else 'earth'


def _walls(room, chain, rooms, at, verdict_only, bank=None, opens=()):
    """{letter: kind} of the member's four compass sides (see the module text). `opens`: the letters of the room's open-water sides
    (bake/side_plan/open_sides.py hand_open_sides()): its water runs out over them, so they are "water", never a wall (FEAT.289: 6969's east,
    where the River Bruinen leaves its gorge, stood a canyon wall over the river)."""
    text = words_of(room)
    walled = not verdict_only or bank is not None or bool(features(room, 'relief', 'cliff')) or bool(lexicon.canyon_word('narrow').search(text))
    out = {}
    for letter, (dx, dy) in STEP.items():
        targets = room.exs.get(letter) or ()
        if targets:
            out[letter] = 'along' if any(t in chain for t in targets) else 'exit'
            continue
        near = [i for i in at.get((room.x + dx, room.y + dy, room.z), ()) if i != room.id] if room.x is not None else []
        if any(i in chain for i in near):
            out[letter] = 'along'
        elif letter in opens or any(rooms[i].terrain in WATER_TERRAINS for i in near):
            out[letter] = 'water'
        elif near and verdict_only and not walled:
            out[letter] = 'none'
        else:
            out[letter] = 'wall' if walled else 'none'
    return out


def _walked(room):
    return {t for letter in STEP if letter not in room.climbs for t in room.exs.get(letter, ())}


def _dry(room):
    return room.terrain not in WATER_TERRAINS and not verdict(room, 'deathtrap')


def crossings(chain, falls, rooms, surface=None):
    def way(a, b):
        return b in _walked(rooms[a]) and b in rooms and a in _walked(rooms[b])

    inside = set(chain)
    ways = {i: sorted(b for b in _walked(rooms[i]) if b not in inside and way(i, b) and b not in falls and _dry(rooms[b])
                      and (surface is None or str(b) in surface))
            for i in chain if i not in falls and _dry(rooms[i])}
    if len(chain) == 2 and all(ways.get(i) for i in chain) and way(*chain) and len(set().union(*ways.values())) >= 2:
        return ways
    return {i: found for i, found in ways.items() if len(found) >= 2}


def trenches(rooms, facts, h_rel, bridges=(), surface=None, open_sides=None, not_canyon=()):
    """[{"members", "floors", "rims", "rim_sides", "axis", "ends", "rooms", "depth_m", "bridges"}] ordered by first room. `members`
    includes the floors (the fall cells). `bridges` (the rooms drawn as a bridge or a deck): never a member or a fall cell, whatever its
    words ("Mountain Bridge" over a gorge): a deck spans the canyon, its floor stays at its banks; `bridges` of a body lists the decks
    that touch its chain (an exit or a cell beside), whose clearance the planes keep under them. `surface` (the settle's surface_ids:
    the rooms the bake lays on the land): a member or fall cell is one of them, whatever its reading ("Beneath an Overhang", 107794, a
    cave behind a ravine's mouth read outdoors: no plate, so no bed; None: every room). A fall in no chain, and a chain of deathtraps
    alone, is no body (FIX.493: the step into it is a drop at the room's edge, bake/side_plan/side_facts.py death_facts()). `open_sides` ({room
    id: [side names]}, bake/side_plan/open_sides.py hand_open_sides(); an empty list: every side): a member's open-water side is "water", never a
    wall. `not_canyon` (room ids, land_hand.json's `not_canyon`, bake/inputs/hand_readers.py read_land_extras(); MAPEDIT.1146): rooms the hand says are
    never a member or a fall cell, whatever their words or reading (15267, a cleft on the Redhorn ledge road): out of every body, so the
    sink, the census and the room_land edges never see them as canyon."""
    bridges = {str(b) for b in bridges or ()}
    opens = {str(k): ({s[0] for s in v} if v else set(STEP)) for k, v in (open_sides or {}).items()}
    never = bridges | {str(i) for i in not_canyon or ()}                       # no member, no fall cell (a deck; the hand's list)
    never |= {str(i) for i in rooms if str(i) not in surface} if surface is not None else set()
    at = collections.defaultdict(list)
    for i, r in sorted(rooms.items()):
        if r.x is not None and r.y is not None:
            at[(r.x, r.y, r.z)].append(i)
    adjacent = collections.defaultdict(set)
    for a, room in rooms.items():
        for ts in room.exs.values():
            for b in ts:
                adjacent[a].add(b)
                adjacent[b].add(a)
    rim_kind = {i for i, r in rooms.items() if _outdoor(r) and (land_form(r) in RIM_LANDFORMS
                                                                 or (_named(facts, i) and _beside(r) and land_form(r) not in MEMBER_LANDFORMS))}
    named = {i for i, r in rooms.items() if _named(facts, i) and _outdoor(r) and i not in rim_kind and land_form(r) not in NOT_BED}
    by_verdict = {i for i, r in rooms.items() if i not in named and _outdoor(r) and land_form(r) in MEMBER_LANDFORMS}
    beside = {i for i, r in rooms.items() if i not in named and _outdoor(r) and land_form(r) in BESIDE_LANDFORMS
              and adjacent[i] & named}
    members = {i for i in named | by_verdict | beside if str(i) not in never}
    floors = {i for i in members if _undrawn(rooms[i])}
    for i in sorted(members | rim_kind):
        floors |= {b for b in _down_targets(rooms[i]) if b in rooms and _undrawn(rooms[b]) and str(b) not in never}

    def cells_round(i):
        r = rooms[i]
        return [j for dx, dy in AROUND for j in at.get((r.x + dx, r.y + dy, r.z), ())] if r.x is not None else []
    grown = True
    while grown:                                  # a fall cell's touching deathtraps are the same chasm's cells
        more = {j for i in floors for j in cells_round(i) if j not in floors and _undrawn(rooms[j]) and _outdoor(rooms[j]) and str(j) not in never}
        floors |= more
        grown = bool(more)
    chain_nodes = members | floors
    joined = collections.defaultdict(set)         # exits between chain rooms, and a fall cell's touch
    for a in chain_nodes:
        joined[a] |= adjacent[a] & chain_nodes
        if a in floors:
            for j in cells_round(a):
                if j in chain_nodes:
                    joined[a].add(j)
                    joined[j].add(a)
    # A chain of deathtraps alone is no body: a deathtrap is an exit, never a room drawn behind it (FIX.493).
    chains = [c for c in _components(chain_nodes, joined) if not all(_undrawn(rooms[i]) for i in c)]
    owner = {i: n for n, c in enumerate(chains) for i in c}
    touch = {}
    for i in rim_kind:
        reach = {owner[b] for b in adjacent[i] if b in owner} | {owner[b] for b in _down_targets(rooms[i]) if b in owner}
        reach |= {owner[b] for b in cells_round(i) if b in floors and b in owner}
        if reach:
            touch[i] = min(reach)
    rims = collections.defaultdict(list)
    for run in _components(rim_kind, adjacent):
        near = [touch[i] for i in run if i in touch]
        if near:
            rims[min(near)] += [i for i in run if i in touch or _named(facts, i)]
    out = []
    for n, chain in enumerate(chains):
        inside = set(chain)
        rim = sorted(set(rims.get(n, ())))
        ends = []
        for i in chain:
            if len(joined[i] & inside) <= 1:
                leaving = [b for b in adjacent[i] if b not in inside]
                ends.append({'room': i, 'open': bool(leaving)})
        axis, seen = [], {chain[0]}
        queue = [chain[0]]
        while queue:                              # the walk tree, breadth first from the lowest id
            a = queue.pop(0)
            for b in sorted(joined[a] & inside):
                if b not in seen:
                    seen.add(b)
                    axis.append([a, b])
                    queue.append(b)
        per = {}
        crossed = crossings(chain, floors, rooms, surface)
        for i in chain:
            room, fall = rooms[i], i in floors
            form = _form(facts, room)
            depth, why = depth_of(room, form, fall)
            bank = None if fall else bank_of(room, form, rooms, at)
            if bank is not None and depth > BROOK_DEPTH:
                depth, why = BROOK_DEPTH, why + ', a brook\'s low %s' % ('walls' if bank == 'rock' else 'banks')
            per[str(i)] = {'form': form, 'depth': depth, 'depth_by': why, 'bed_half': half_of(room, form), 'fall': fall,
                           'walls': _walls(room, inside, rooms, at, i in by_verdict or i in beside, bank, opens.get(str(i), ())),
                           'overhang': bool(lexicon.canyon_word('overhang').search(words_of(room))),
                           'material': 'earth' if bank == 'earth' else land_rock(room) or 'rock',
                           'bank': bank}
            if i in crossed:
                per[str(i)]['crossing'] = crossed[i]
        rim_sides = {}
        for i in rim:
            r = rooms[i]
            letters = [l for l, ts in r.exs.items() if l in STEP and any(t in inside for t in ts)]
            if r.x is not None:
                letters += [l for l, (dx, dy) in STEP.items() if l not in letters and any(j in inside for j in at.get((r.x + dx, r.y + dy, r.z), ()))]
            rim_sides[str(i)] = sorted(letters)
        low = [h_rel[i] for i in (sorted(floors & inside) or chain) if i in h_rel]
        high = [h_rel[i] for i in (rim or chain) if i in h_rel]
        decks = sorted({str(b) for i in chain for b in list(adjacent[i]) + cells_round(i) if str(b) in bridges})
        decks = sorted(set(decks) | {d for d in bridges if d not in decks and int(d) in rooms and _spans(rooms, int(d), inside)}, key=int)
        spans = {d: _spans(rooms, int(d), inside) for d in decks}
        out.append({'members': chain, 'floors': sorted(floors & inside), 'rims': rim, 'rim_sides': rim_sides, 'axis': axis, 'ends': ends,
                    'rooms': per, 'depth_m': round(max(high) - min(low), 3) if low and high else 0.0, 'bridges': decks,
                    'spans': {d: s for d, s in spans.items() if s},
                    'banks': {d: sorted(t for l, ts in rooms[int(d)].exs.items() if l in STEP for t in ts) for d, s in spans.items() if s}})
    over = {d for t in out for d in t['spans']}
    return out + gorges(rooms, bridges - over)


def _spans(rooms, deck, inside):
    """The members of a body (`inside`) the deck spans: under it, in its own cell on its storey or below (MapLayout stands a deck over
    the room under it; a hand stands the two in one cell on one storey: 115363 Stone Bridge over 115326 Under a Stone Bridge, 115356
    Natural Bridge over 115323 Deep Canyon, MAPEDIT.73 H, whose decks were read as spanning nothing and each made a gorge of its own
    across the canyon). A member it walks onto beside it is its bank, not under its span."""
    d = rooms.get(deck)
    if d is None or d.x is None:
        return []
    return sorted(i for i in inside if (rooms[i].x, rooms[i].y) == (d.x, d.y) and rooms[i].z <= d.z)


def gorges(rooms, decks):
    """The memberless bodies (bake/surface/canyon_gorge.py): a bridge spanning no member whose words name a cut or a river under it is a gorge of
    its own, its axis across the span (the surface places it: canyon_gorge.place()). The body's `gorge`: {deck, river, depth, depth_by,
    reach, along, half}; no members, rims, axis or rooms."""
    out = []
    for d in sorted(decks, key=int):
        room = rooms.get(int(d))
        if room is None:
            continue
        feet = feet_of((room.name or '') + ' ' + (room.desc or ''))
        g = canyon_gorge.gorge_words(room.name, room.desc, [l for l in room.exs if l in 'neswud'], feet * FOOT if feet else None)
        if g is None:
            continue
        g['deck'] = d
        out.append({'members': [], 'floors': [], 'rims': [], 'rim_sides': {}, 'axis': [], 'ends': [], 'rooms': {}, 'depth_m': g['depth'],
                    'bridges': [d], 'spans': {}, 'gorge': g})
    return out


def census(objects):
    """land_compile's `counts.trench_parts`: bodies, members, falls, walled sides, bodies with no walls, rims."""
    walled = sum(1 for t in objects for r in t['rooms'].values() for k in r['walls'].values() if k == 'wall')
    return {'bodies': len(objects), 'members': sum(len(t['members']) for t in objects), 'falls': sum(len(t['floors']) for t in objects),
            'walled_sides': walled, 'no_walls': sum(1 for t in objects if t['members'] and not any(k == 'wall' for r in t['rooms'].values() for k in r['walls'].values())),
            'rims': sum(len(t['rims']) for t in objects), 'chains_2_or_more': sum(1 for t in objects if len(t['members']) >= 2),
            'gorges': sum(1 for t in objects if t.get('gorge')), 'spans': sum(len(t.get('spans') or ()) for t in objects)}
