#!/usr/bin/env python3
"""The ways readings as a layer over a Pandora layout (TODO MAPEDIT.17 and Moria; the user, 2026-10-08: "Pandora is
NOT perfect, apply what the reader says. I will manually fix again, if I wont like it").

  tools/readings_ways.py [--fixes=data/world/readings/cloud/moria-ways/fixes.json] [--review=.../review.jsonl]
                         [--only=U006,C018] [--out=data/overlays/readings_ways.json] [--dry] [--report]

Reads the cloud session's reviewed fixes (data/world/readings/cloud/moria-ways/: fixes.json, the moves the simulation
reconciled, simulate_fixes.py; review.jsonl, the reviewer's sentence with the reader's quote) and data/overlays/
pandora.json, and writes data/overlays/readings_ways.json: a GENERATED layer (never edited by hand: run the tool
again) that MapOverlay.DEFAULTS lays right over the Pandora layer. For every room a fix moves it holds the room's
whole `position` and `elevation`, so a line here replaces Pandora's for that room and nothing else; a line is undone
by taking its fix out of the run (--skip=ITEM, or deleting the room's entry and running again) and the whole layer by
emptying its `rooms`. pandora.json is not rewritten and no hand line is made.

A move of fixes.json is in Pandora's numbers (x, y in cells, z in half-storeys). It is applied as a DIFFERENCE to
where the Pandora layer stands the room today (the placer moved some rooms off Pandora's own cell): the cell by the
move's x and y, the height by its z, a half-storey 2.3 units. A room Pandora does not place carries the client's
numbers in the fix (`client_to`: x, y, the height in half-storeys from the main floor) and takes them as they are.
A room Pandora had no place for and the fix gives one (`pandora_from` null) takes it through the layout's own shift
between the two (the median over the rooms both place: 203 cells, 128 cells, 98 half-storeys in Moria).
Where two fixes move one room the later one stands, as the simulation applies them.

A fix that, laid alone, tears more walked ways than it mends is laid as a GROUP since 2026-10-09 (the user: "All the
fixes by the reader seem to make complete sense"): each room it moves with every room joined to it by whole ways,
by one shift (grouped(); fixes that name each other together); where the group would be the rest of the place, the
fix AS WRITTEN, its ways to the rest long. It is held only where a room would share a cell or keep no whole way,
or where a hand entry with the user's words placed the room (HANDS). --no-group holds them all, as before. What
"tears" means: a way is whole where its two rooms touch on one storey, or for a way up or down stand in one cell on two
storeys. Such a fix moves one room of a group to where the text puts it and leaves the group behind; drawn, the
room stands alone in the dark. It wants the reader's or a hand's word on the rest of the group.

A fix whose own move would leave a room alone may have its moves DERIVED (data/world/readings/cloud/moria-ways/
fixes-derived.json, --derived; the coordinator, 2026-10-09): a worker wrote, from the fix's prose and the rooms' texts,
the cell, height and storey of every room the prose implies, in the frame's own numbers. Such an entry replaces the
fixes it names; each line's evidence starts DERIVED, carries the fix's sentence and is not the reader's own move;
--skip-derived=ITEM takes one out. The tool refuses (exit 1) a derived move into a cell another room holds or one
that leaves its room without a whole way (lonely(): along the ground on one storey, touching across the side the
exit names; up or down on two storeys, the rectangles touching or one over the other).

Then the slopes along the ground (slopes.jsonl, summary_slopes.py), on the layout with the fixes laid: a run the text
makes climb 2 units or more and the layout holds flat, the wrong way or too little takes the text's heights about its
own mean, heights only. A room a fix moved keeps the fix's height; where the slope wants it a half-storey or more
elsewhere that is printed as a CONFLICT. Since 2026-10-09 a run whose best row is not
stated or implied with a quote is left out, and a run hangs from the end that meets a room the layer does not move
(both ends: from the harder one, a bridge deck, a door, a level hall's floor, the other end stepping, scaled down
where that step would be over a storey; flat only between two bridge decks; neither: about its own mean).
A slope's room stays on its storey, its floor at most two
storeys off it (the schema's limit): a way along the ground between two storeys would be drawn as a jump. --no-slopes writes the fixes alone.

The storey a room is written on: its own while its floor stays within two storeys of it (OverlaySchema: elevation
9.2 at the most), as the placer writes a room "on the storey of the rooms it is joined to along the ground, its floor
off that storey's"; else the storey most of its level neighbours stand on that can hold it; else the storey of its
height itself or the one over or under it. Of these the first on which its cell is free: the layout keeps one room a
cell and storey, whatever their floors. A room no such storey has room for is written on the first and said
(SHARED CELL).

Exit 0; 1 when a fix names a room the Pandora layer does not place or a line would not pass the schema.
"""
import argparse
import collections
import json
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
WAYS = os.path.join(ROOT, 'data', 'world', 'readings', 'cloud', 'moria-ways')
HALF = 2.3                 # a half-storey in units
MOST = 9.2                 # OverlaySchema: an elevation's largest
LEVEL = ('north', 'south', 'east', 'west')


def height(entry):
    """A room's height in half-storeys from the frame's ground storey, as the layer stands it."""
    return entry['position']['at'][2] * 2 + (entry.get('elevation') or 0.0) / HALF


def moved(fixes, rooms, skip=(), shift=(0.0, 0.0, 0.0)):
    """{key: {'at': (x, y), 'h': half-storeys, 'items': [...], 'was': (x, y, h)}} after every move, in the file's
    order, and the problems found."""
    out, problems = {}, []
    for fix in fixes:
        if fix['item'] in skip:
            continue
        for move in fix['moves']:
            key = move['room']
            if key not in rooms:
                problems.append('%s: %s (%s) is not placed by the Pandora layer' % (fix['item'], key, move.get('name')))
                continue
            entry = rooms[key]
            x, y, _ = entry['position']['at']
            start = (x, y, height(entry))
            if move.get('pandora_from') is not None and move.get('pandora_to') is not None:
                a, b = move['pandora_from'], move['pandora_to']
                now = (x + b[0] - a[0], y + b[1] - a[1], start[2] + b[2] - a[2])
            elif move.get('client_to') is not None:
                now = tuple(move['client_to'][:3])
            elif move.get('pandora_to') is not None:
                # A room Pandora has no place for, given one: Pandora's numbers into the frame's by the layout's shift.
                b = move['pandora_to']
                now = (b[0] + shift[0], b[1] + shift[1], b[2] + shift[2])
            else:
                problems.append('%s: the move of %s gives no place' % (fix['item'], key))
                continue
            was = out.get(key, {}).get('was', start)
            items = out.get(key, {}).get('items', []) + [fix['item']]
            out[key] = {'at': (round(now[0], 3), round(now[1], 3)), 'h': round(now[2], 3), 'items': items, 'was': was,
                        'name': move.get('name', '')}
    return out, problems


def rect_of(entry, at=None):
    """(x0, y0, x1, y1) of a room: its cell's square round `at`, or the rectangle of its `size`."""
    x, y = (at if at is not None else entry['position']['at'])[:2]
    w, h = (entry.get('size') or {}).get('cells', [1.0, 1.0])[:2]
    return (x - w / 2.0, y - h / 2.0, x + w / 2.0, y + h / 2.0)


def overlap(a, b):
    return min(a[2], b[2]) - max(a[0], b[0]) > 0.01 and min(a[3], b[3]) - max(a[1], b[1]) > 0.01


def storeys(changes, rooms, exits):
    """The storey each moved room is written on (the module's header has the rule), and the rooms no storey that
    can hold them has room for."""
    frame = {}
    for key in changes:
        frame.setdefault(rooms[key]['position'].get('frame', ''), None)
    held = collections.defaultdict(list)         # storey -> [(rect, key)] of the rooms that stay
    for key, entry in rooms.items():
        if key not in changes and entry['position'].get('frame', '') in frame:
            held[entry['position']['at'][2]].append((rect_of(entry), key))

    def storey_now(key):
        return rooms[key]['position']['at'][2] if key in rooms else None

    chosen, crowded = {}, []
    # The slopes' rooms first (they stay in their cells), then the fixes' rooms into what is free.
    for key, change in sorted(changes.items(), key=lambda kv: (kv[1].get('storey') is None, not kv[1].get('slope'), kv[0])):
        own = storey_now(key)
        if change.get('storey') is not None:          # a group's or a derived room: its storey is given
            chosen[key] = change['storey']
            mine = rect_of(rooms[key], change['at'])
            taken = sorted(other for rect, other in held[change['storey']] if overlap(mine, rect))
            if taken and change.get('derived'):
                crowded.append((key, change['storey'], taken))
            held[change['storey']].append((mine, key))
            continue
        if change.get('slope'):
            # A slope along the ground never leaves its storey: a way along the ground between two storeys is drawn
            # as a jump. Its floor is held within what a storey can carry; the order stays, the amount gives.
            limit = MOST / HALF
            held_h = max(2 * own - limit, min(2 * own + limit, change['h']))
            if abs(held_h - change['h']) > 1e-6:
                change['held'] = round((change['h'] - held_h) * HALF, 2)
                change['h'] = held_h
            chosen[key] = own
            held[own].append((rect_of(rooms[key]), key))
            continue
        fits = lambda s: abs(change['h'] - 2 * s) * HALF <= MOST + 1e-6  # noqa: E731
        mine = rect_of(rooms[key], change['at'])
        free = lambda s: not any(overlap(mine, rect) for rect, _ in held[s])  # noqa: E731
        beside = collections.Counter()
        for direction, other in exits.get(key, {}).items():
            if direction in LEVEL and other in rooms and other not in changes and fits(storey_now(other)):
                beside[storey_now(other)] += 1
        natural = int(change['h'] // 2)
        wanted = ([own] if fits(own) else []) + [s for s, _ in sorted(beside.items(), key=lambda kv: (-kv[1], abs(change['h'] - 2 * kv[0])))] \
            + [natural, natural + 1, natural - 1]
        wanted = [s for s in dict.fromkeys(wanted) if fits(s)]
        pick = next((s for s in wanted if free(s)), None)
        if pick is None:
            pick = wanted[0]
            crowded.append((key, pick, sorted(other for rect, other in held[pick] if overlap(mine, rect))))
        chosen[key] = pick
        held[pick].append((mine, key))
    return chosen, crowded


def beside(a, b, direction):
    """Whether two rooms stand as a walked way wants them: along the ground on one storey in cells that touch, or for
    a way up or down in one cell (half a cell aside at the most) on different storeys. a, b: (x, y, storey)."""
    aside = abs(a[0] - b[0]) + abs(a[1] - b[1])
    if direction in LEVEL:
        return a[2] == b[2] and aside <= 2.0
    return a[2] != b[2] and aside <= 1.0


def torn_by(fixes, rooms, exits, skip=(), shift=(0.0, 0.0, 0.0)):
    """{item: (ways it mends, ways it tears, [the torn ways])}: each fix laid ALONE over the Pandora layer, its rooms on
    the storeys storeys() gives them, and every way of its moved rooms asked before and after (beside())."""
    out = {}
    back = collections.defaultdict(dict)
    for key, ways in exits.items():
        for direction, other in ways.items():
            back[other][key] = direction
    for item in dict.fromkeys(f['item'] for f in fixes):
        if item in skip:
            continue
        mine = [f for f in fixes if f['item'] == item]
        changes, _ = moved(mine, rooms, (), shift)
        if not changes:
            continue
        chosen, _ = storeys(changes, rooms, exits)
        at = lambda k, new: ((changes[k]['at'][0], changes[k]['at'][1], chosen[k]) if new and k in changes  # noqa: E731
                             else tuple(rooms[k]['position']['at']))
        mended, torn, which = 0, 0, []
        seen = set()
        for key in changes:
            pairs = [(key, other, d) for d, other in exits.get(key, {}).items()] + [(other, key, d) for other, d in back.get(key, {}).items()]
            for a_, b_, d in pairs:
                if a_ not in rooms or b_ not in rooms or frozenset((a_, b_)) in seen:
                    continue
                seen.add(frozenset((a_, b_)))
                was, now = beside(at(a_, False), at(b_, False), d), beside(at(a_, True), at(b_, True), d)
                if now and not was:
                    mended += 1
                elif was and not now:
                    torn += 1
                    which.append('%s %s %s' % (a_, d, b_))
        out[item] = (mended, torn, which)
    return out


# Fixes that name each other are laid as one: the Sloping Passage, Miners' Resting Place and the stair cluster; the
# underwater tunnels.
TOGETHER = (('U021', 'U026', 'C028'), ('C020', 'C026'))
# A room a hand entry with the user's words placed is not moved: U055's Hidden Stair is in the user's Endless Stair.
HANDS = ('U055',)
GROUP_MOST = 40            # rooms: a group larger than this is the rest of the place, not a group


def grouped(items, fixes, rooms, exits, shift=(0.0, 0.0, 0.0)):
    """A held fix (or several that name each other) laid as a GROUP: each room it moves goes with every room joined
    to it by ways that are whole today (beside()), the fix's own way and the ways between two rooms it moves
    differently left out, all by the same shift, storeys and all. Returns ({key: change}, '') where that tears no
    way that was whole, puts no room in a cell another holds and leaves no moved room without a whole way; else
    ({}, why)."""
    mine = [f for f in fixes if f['item'] in items]
    changes, problems = moved(mine, rooms, (), shift)
    if problems or not changes:
        return {}, '; '.join(problems) or 'no move'
    frame = rooms[next(iter(changes))]['position'].get('frame', '')
    inside = {k for k, e in rooms.items() if e['position'].get('frame', '') == frame}
    at = lambda k: tuple(rooms[k]['position']['at'])  # noqa: E731
    ways = set()
    for a_, out in exits.items():
        for d, b_ in out.items():
            if a_ in inside and b_ in inside and a_ != b_:
                ways.add((a_, b_, d))
    delta = {k: (round(c['at'][0] - at(k)[0], 3), round(c['at'][1] - at(k)[1], 3), round(c['h'] - height(rooms[k]), 3)) for k, c in changes.items()}
    own = {frozenset((f['from'], f['to'])) for f in mine}
    whole = collections.defaultdict(set)
    for a_, b_, d in ways:
        if not beside(at(a_), at(b_), d) or frozenset((a_, b_)) in own:
            continue
        if a_ in delta and b_ in delta and delta[a_] != delta[b_]:
            continue
        whole[a_].add(b_)
        whole[b_].add(a_)
    group = {}
    for start in sorted(delta):
        stack, seen = [start], {start}
        while stack:
            k = stack.pop()
            for other in whole[k]:
                if other in seen:
                    continue
                if other in delta and delta[other] != delta[start]:
                    return {}, '%s and %s are joined by whole ways and moved differently' % (start, other)
                seen.add(other)
                stack.append(other)
            if len(seen) > GROUP_MOST:
                return {}, 'the group of %s (%s) is over %d rooms: the rest of the place hangs on it' % (start, changes[start].get('name', ''), GROUP_MOST)
        for k in seen:
            if k in group and group[k] != delta[start]:
                return {}, '%s belongs to two groups moved differently' % k
            group[k] = delta[start]
    staying = collections.defaultdict(list)
    for k in inside - set(group):
        staying[at(k)[2]].append((rect_of(rooms[k]), k))
    by_delta = collections.defaultdict(list)
    for k, d in group.items():
        by_delta[d].append(k)
    out = {}
    for d, members in sorted(by_delta.items()):
        dx, dy, dh = d
        picked = None
        for ds in dict.fromkeys([0, int(dh // 2), int(-(-dh // 2))]):
            lift = (dh - 2 * ds) * HALF
            if any(abs((rooms[k].get('elevation') or 0.0) + lift) > MOST + 1e-6 for k in members):
                continue
            if any(overlap(rect_of(rooms[k], (at(k)[0] + dx, at(k)[1] + dy)), rect) for k in members for rect, _ in staying[at(k)[2] + ds]):
                continue
            picked = ds
            break
        if picked is None:
            return {}, 'no storey holds the group of %d rooms (%s): a cell is taken or a floor would stand over two storeys off' % (
                len(members), ', '.join(sorted(members)[:3]))
        for k in members:
            h = height(rooms[k]) + dh
            names = changes.get(k, {})
            out[k] = {'at': (round(at(k)[0] + dx, 3), round(at(k)[1] + dy, 3)), 'h': round(h, 3), 'storey': at(k)[2] + picked,
                      'items': names.get('items') or sorted(items), 'was': (at(k)[0], at(k)[1], height(rooms[k])),
                      'name': names.get('name', ''), 'group': k not in changes}
    # two groups of one fix in one cell
    cells = collections.defaultdict(list)
    for k, c in out.items():
        cells[c['storey']].append((rect_of(rooms[k], c['at']), k))
    for storey, rects in cells.items():
        for n, (rect, k) in enumerate(rects):
            if any(overlap(rect, other) for other, _ in rects[n + 1:]):
                return {}, 'two rooms of the group come to one cell (%s)' % k
    now = lambda k: (out[k]['at'][0], out[k]['at'][1], out[k]['storey']) if k in out else at(k)  # noqa: E731
    torn = sorted('%s %s %s' % (a_, d, b_) for a_, b_, d in ways
                  if (a_ in out or b_ in out) and beside(at(a_), at(b_), d) and not beside(now(a_), now(b_), d))
    for k in changes:
        if not any(beside(now(a_), now(b_), d) for a_, b_, d in ways if k in (a_, b_)):
            return {}, '%s (%s) would stand alone: no way of it is whole' % (k, changes[k].get('name', ''))
    return out, ('%d ways become long: %s' % (len(torn), '; '.join(torn[:4])) if torn else '')


def touching(a, b, direction=None):
    """Whether two rectangles touch: across the side `direction` of `a` (north is +y, east +x) with a shared stretch
    of that side, or, with no direction, touch or overlap at all (a way up or down)."""
    gap_x = max(a[0], b[0]) - min(a[2], b[2])
    gap_y = max(a[1], b[1]) - min(a[3], b[3])
    if direction is None:
        return gap_x <= 0.01 and gap_y <= 0.01
    if direction in ('east', 'west'):
        across = (b[0] - a[2]) if direction == 'east' else (a[0] - b[2])
        return abs(across) <= 0.01 and gap_y < -0.01
    across = (b[1] - a[3]) if direction == 'north' else (a[1] - b[3])
    return abs(across) <= 0.01 and gap_x < -0.01


def derived(entries, rooms, skip=()):
    """The moves of fixes-derived.json: {key: change} with the frame's own numbers and the storey, as written there.
    A derived move is NOT the reader's: a worker wrote it from the fix's prose and the rooms' texts where the
    reader's own move left a room without a whole way; each carries the fix's sentence and says so in its evidence."""
    out, problems = {}, []
    for entry in entries:
        if entry['item'] in skip:
            continue
        for move in entry['moves']:
            key = move['room']
            if key not in rooms:
                problems.append('%s (derived): %s is not placed by the Pandora layer' % (entry['item'], key))
                continue
            at = rooms[key]['position']['at']
            x, y, h = move['to']
            out[key] = {'at': (x, y), 'h': h, 'storey': move['storey'], 'items': [entry['item']], 'name': move.get('name', ''),
                        'was': (at[0], at[1], height(rooms[key])),
                        'derived': 'DERIVED %s (%s, %s; not the reader\'s own move, undo with --skip-derived=%s): the fix says "%s"; laid as: %s' % (
                            entry['item'], entry.get('by', ''), entry.get('fixes', entry['item']), entry['item'], move['sentence'], move['laid'])}
    return out, problems


def lonely(keys, changes, rooms, exits):
    """The rooms of `keys` no way of which is whole on the layout with `changes` laid: a way along the ground wants
    its two rooms on one storey, touching across the side the exit names; a way up or down two storeys and
    rectangles that touch or lie over each other."""
    def spot(k):
        if k in changes:
            return rect_of(rooms[k], changes[k]['at']), changes[k]['on']
        return rect_of(rooms[k]), rooms[k]['position']['at'][2]

    def whole(a_, b_, d):
        (ra, sa), (rb, sb) = spot(a_), spot(b_)
        if d in LEVEL:
            return sa == sb and touching(ra, rb, d)
        return sa != sb and touching(ra, rb)
    out = []
    for k in keys:
        ways = [(k, o, d) for d, o in exits.get(k, {}).items() if o in rooms] + \
               [(o, k, d) for o, out_ in exits.items() if o in rooms for d, t in out_.items() if t == k]
        if not any(whole(*w) for w in ways):
            out.append(k)
    return out


def layer(fixes, review, pandora, exits, skip=(), shift=(0.0, 0.0, 0.0), slopes=None, groups=None):
    rooms = pandora['rooms']
    changes, problems = moved(fixes, rooms, skip, shift)
    changes.update(groups or {})
    sloped = slopes(rooms, changes) if slopes else ({}, [], {})
    for key, slope in sloped[0].items():
        x, y, _ = rooms[key]['position']['at']
        changes[key] = {'at': (x, y), 'h': slope['h'], 'items': [], 'was': (x, y, slope['was']), 'name': '', 'slope': slope}
    chosen, crowded = storeys(changes, rooms, exits)
    notes = ['%s (%s) shares its cell on storey %d with %s' % (key, changes[key]['name'], storey, ', '.join(others)) for key, storey, others in crowded]
    sentence = {}
    for row in review:
        sentence.setdefault(row['item'], []).append(row)
    by_item = {}
    for fix in fixes:
        by_item.setdefault(fix['item'], []).append(fix)
    out = {}
    for key, change in sorted(changes.items()):
        entry = rooms[key]
        storey = chosen[key]
        elevation = round((change['h'] - 2 * storey) * HALF, 3)
        if abs(elevation) > MOST + 1e-6:
            problems.append('%s: the floor would stand %.1f off storey %d' % (key, elevation, storey))
            continue
        why = []
        if change.get('slope'):
            q = change['slope']['quote']
            said = '"%s" (%s: %s %s, %s %s %s)' % (q['quote'], q['basis'], q['change'], q['how'], q['from'], q['exit'], q['to']) if isinstance(q, dict) else str(q)
            why.append('slope %s (%s today): %s' % (change['slope']['run'], change['slope']['kind'], said))
            if change['slope'].get('scaled'):
                why.append('the run scaled to %d%% of the text\'s climb, so that its free end steps a storey at the most off the room it joins' % round(change['slope']['scaled'] * 100))
        if change.get('derived'):
            why.append(change['derived'])
        for item in (() if change.get('derived') else dict.fromkeys(change['items'])):
            for fix in by_item[item]:
                if change.get('group'):
                    why.append('%s (%s %s %s), moved with the room the fix names, as one group, so that no walked way of it is torn. Fix: %s' % (item, fix['from'], fix['exit'], fix['to'], fix['fix']))
                    break
                if any(m['room'] == key for m in fix['moves']):
                    rows = [r for r in sentence.get(item, []) if r['from'] == fix['from'] and r['to'] == fix['to']] or sentence.get(item, [])
                    said = rows[0]['sentence'] if rows else ''
                    why.append('%s (%s %s %s): %s Fix: %s' % (item, fix['from'], fix['exit'], fix['to'], said, fix['fix']))
        x, y, h = change['was']
        position = {'at': [change['at'][0], change['at'][1], storey], 'origin': 'reading',
                    'was': list(entry['position']['at']),
                    'evidence': 'readings:moria-ways: ' + ' | '.join(why) + ' [from (%g, %g) at %+.1f to (%g, %g) at %+.1f, '
                                'units over the main floor; Pandora\'s line: %s]' % (
                                    x, y, h * HALF, change['at'][0], change['at'][1], change['h'] * HALF,
                                    entry['position'].get('evidence', ''))}
        if entry['position'].get('frame'):
            position['frame'] = entry['position']['frame']
        out[key] = {'position': position, 'elevation': elevation if abs(elevation) > 1e-9 else None}
    for key in changes:
        changes[key]['on'] = chosen[key]
    return out, changes, problems, notes, sloped


def slope_changes(map_path, rooms, changes, ways=WAYS, exits=None):
    """The slopes after the fixes (docs/tasks/cloud-moria-ways/SLOPES.md, tools/readings_cloud/summary_slopes.py): for every run the text
    makes climb and the layout, with the fixes laid, still holds flat, the wrong way or too little, each room's height
    as the text's steps give it about the run's own mean (as summary_slopes.proposed()), or, where a fix stands rooms
    of the run, hung from those. A room a fix moved keeps the fix's height: the fix is a reviewed sentence about that room, a slope's amount a grade (gentle 1, steep 2, stair
    3 units a pair). Returns ({key: {'h', 'run', 'quote', 'was'}}, the conflicts, the counts)."""
    sys.path.insert(0, os.path.join(HERE, 'readings_cloud'))
    import summary_slopes as ss
    mm, keys, data, stamps, _, _, _, _ = ss.mi.inputs(map_path)
    items = ss.mi.read_json(ss.mi.ITEMS)
    runs = ss.ms.build(data, ss.mi.read_json(ss.mi.REGIONS), ss.ms.taken_of(items))
    texts = {row['key']: ss.pr.room_text(row) for row in data['rooms']}
    problems, rows, totals = ss.cs.check(runs, texts, ss.cs.records_of(ss.cs.ANSWERS))
    if problems:
        raise SystemExit('%d problems in the slopes\' answers: run check_slopes.py first' % len(problems))
    where = {}
    for key, w in items['where'].items():
        where[key] = dict(w)
        if key in rooms:
            h = changes[key]['h'] if key in changes else height(rooms[key])
            where[key]['client'] = [0, 0, h, 0]
    out, conflicts, counts = {}, [], collections.Counter()
    joined = collections.defaultdict(set)       # the rooms a room is joined to along the ground, either way
    for a_, ways_ in (exits or {}).items():
        for d, b_ in ways_.items():
            if d in LEVEL and a_ in rooms and b_ in rooms and a_ != b_:
                joined[a_].add(b_)
                joined[b_].add(a_)
    left_out, flat = [], []
    # The hard ends: the bridge decks (a room with a span prop in a shipped layer) and the doors of the map.
    decks = set()
    overlays = os.path.join(ROOT, 'data', 'overlays')
    for name in sorted(os.listdir(overlays)):
        if name.endswith('.json') and name != 'readings_ways.json':
            with open(os.path.join(overlays, name), encoding='utf-8') as handle:
                try:
                    layer_rooms = json.load(handle).get('rooms', {})
                except (ValueError, AttributeError):
                    continue
            decks |= {k for k, v in layer_rooms.items() if k in rooms and '"bridge' in json.dumps(v)}
    letters = {'n': 'north', 's': 'south', 'e': 'east', 'w': 'west'}
    doors = {frozenset((keys[i], keys[t])) for i, room in mm.items() if i in keys for d, flags in room.get('xf', {}).items()
             if d in letters and 'DOOR' in flags for t in room['exs'].get(d, []) if t in keys}
    for e in ss.evaluate(runs, rows, totals, where):
        kind = e['vs_client'][0]
        counts['runs: ' + (kind or 'the text climbs under 2')] += 1
        if kind not in ('flat', 'wrong way', 'too little'):
            continue
        quote = ss.best_quote(rows.get(e['run']['run'], []))
        # A run nobody's words carry is left out (2026-10-09, bridges_ground_smoke: R008 lifted a causeway's head off
        # the crossing it joins on "the water here is swirling eastward", R086 lowered a pool with no quote at all):
        # its best row must be stated or implied of a way, with the quote.
        if quote is None or quote.get('basis') not in ('stated', 'implied'):
            counts['runs left out: no quote, or its basis is context'] += 1
            left_out.append(e['run']['run'])
            continue
        # Where a fix stands rooms of the run, the text's heights hang from those rooms (the mean of the fixed ones);
        # else from the run's own mean, as SLOPES.md proposes.
        known = [i for i, h in enumerate(e['client']) if h is not None]
        pinned = [i for i in known if e['run']['rooms'][i] in changes]
        # An end that meets a room the layer does not move: one such end and the run hangs from it. Both (the
        # coordinator, 2026-10-09: the run keeps the reader's slope): it hangs from the end where a step would hurt
        # most -- a bridge deck, then a door, then a room on a level hall's floor (two or more unmoved rooms level
        # with it), then the end with more unmoved rooms -- and the other end steps; the client draws two indoor rooms
        # on different heights that a way joins as one slope. Flat only where both ends are bridge decks. Where the
        # step left at the free end would be over a storey the run is scaled down to fit, and its lines say so. A
        # fix's rooms come first.
        run_rooms = e['run']['rooms']
        inside = set(run_rooms)

        def unmoved(i):
            k = run_rooms[i]
            return [o for o in joined[k] if o not in inside and o not in changes and o not in out
                    and rooms[o]['position']['at'][2] == rooms[k]['position']['at'][2]]

        def hard(i):
            k = run_rooms[i]
            others = unmoved(i)
            level = sum(1 for o in others if abs(height(rooms[o]) * HALF - e['client'][i]) < 0.1)
            return (3 if k in decks else 0, 1 if any(frozenset((k, o)) in doors for o in others) else 0, 1 if level >= 2 else 0, len(others))
        meets = list(dict.fromkeys(i for i in ((known[0], known[-1]) if known else ()) if unmoved(i)))
        scaled = None
        if pinned:
            counts['runs hung from a fix\'s rooms'] += 1
            shift = sum(e['client'][i] - e['text'][i] for i in pinned) / len(pinned)
            wanted = [h + shift for h in e['text']]
        elif len(meets) == 2:
            if all(run_rooms[i] in decks for i in meets):
                counts['runs between two bridge decks, left as they stand'] += 1
                flat.append(e['run']['run'])
                continue
            anchor, free = sorted(meets, key=hard, reverse=True)
            beside_free = [height(rooms[o]) * HALF for o in unmoved(free)]
            factor = 1.0
            while factor > 0.0:
                wanted = [e['client'][anchor] + (h - e['text'][anchor]) * factor for h in e['text']]
                if min(abs(wanted[free] - h) for h in beside_free) <= 2 * HALF + 1e-6:
                    break
                factor = round(factor - 0.05, 2)
            if factor <= 0.0:
                counts['runs held at both ends that no scale fits, left as they stand'] += 1
                flat.append(e['run']['run'])
                continue
            counts['runs held at both ends, hung from the harder end'] += 1
            if factor < 1.0:
                counts['of them scaled down so the free end steps a storey at the most'] += 1
                scaled = factor
        elif len(meets) == 1:
            counts['runs hung from the end that meets an unmoved room'] += 1
            shift = e['client'][meets[0]] - e['text'][meets[0]]
            wanted = [h + shift for h in e['text']]
        else:
            counts['runs hung about their own mean'] += 1
            shift = sum(e['client'][i] - e['text'][i] for i in known) / len(known)
            wanted = [h + shift for h in e['text']]
        for key, now, want in zip(e['run']['rooms'], e['client'], wanted):
            if now is None or want is None or key not in rooms:
                continue
            if key in changes:
                if abs(want - now) >= HALF:
                    conflicts.append((e['run']['run'], key, changes[key]['name'], round(now, 1), round(want, 1), changes[key]['items']))
                continue
            if abs(want - now) < 0.25:
                counts['rooms the slope leaves where they stand'] += 1
                continue
            if key in out:
                counts['rooms of two runs (the first kept)'] += 1
                continue
            out[key] = {'h': round(want / HALF, 3), 'run': e['run']['run'], 'kind': kind, 'quote': quote, 'was': round(now / HALF, 3)}
            if scaled is not None:
                out[key]['scaled'] = scaled
    if left_out:
        counts['left out: ' + ' '.join(left_out)] = len(left_out)
    if flat:
        counts['left as they stand: ' + ' '.join(flat)] = len(flat)
    return out, conflicts, dict(counts)


def exits_of(map_path):
    """{key: {direction: key}} for the map's rooms, by the overlay's keys; {} without a map."""
    if not map_path or not os.path.exists(map_path):
        return {}
    sys.path.insert(0, HERE)
    import pandora_match as pm
    mm = pm.load_mmapper(map_path)
    keys = pm.overlay_keys(mm, pm.file_hash(map_path, 'sha256'))
    full = {'n': 'north', 's': 'south', 'e': 'east', 'w': 'west', 'u': 'up', 'd': 'down'}
    return {keys[i]: {full[d]: keys[t[0]] for d, t in room['exs'].items() if d in full and len(t) == 1 and t[0] in keys}
            for i, room in mm.items()}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--fixes', default=os.path.join(WAYS, 'fixes.json'))
    ap.add_argument('--items', default=os.path.join(WAYS, 'items.json'),
                    help='the positions the readers saw (`where`): the shift between Pandora\'s numbers and the frame\'s')
    ap.add_argument('--more', nargs='*', default=[os.path.join(WAYS, 'fixes-lava.json')],
                    help='files of fixes that replace the same fixes of --fixes where those have no move (the lava pools)')
    ap.add_argument('--derived', default=os.path.join(WAYS, 'fixes-derived.json'),
                    help='moves a worker derived from the prose of fixes whose own move leaves a room alone; they replace those fixes')
    ap.add_argument('--skip-derived', default='', help='derived entries left out, by item, with commas (their fixes are judged as before)')
    ap.add_argument('--review', default=os.path.join(WAYS, 'review.jsonl'))
    ap.add_argument('--pandora', default=os.path.join(ROOT, 'data', 'overlays', 'pandora.json'))
    ap.add_argument('--map', default=None, help="the MMapper XML map, for the level neighbours (default: map.conf's)")
    ap.add_argument('--out', default=os.path.join(ROOT, 'data', 'overlays', 'readings_ways.json'))
    ap.add_argument('--only', default='', help='the fixes to apply, by item, with commas (default: all)')
    ap.add_argument('--skip', default='', help='fixes left out, by item, with commas')
    ap.add_argument('--no-group', dest='group', action='store_false',
                    help='hold the fixes that tear more walked ways than they mend, as before 2026-10-09 (default: lay them as groups, or as written)')
    ap.add_argument('--tearing', action='store_true', help='also the fixes that tear more walked ways than they mend (held by default, and listed)')
    ap.add_argument('--no-slopes', action='store_true', help='the fixes alone, without the slopes along the ground')
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('--report', action='store_true')
    a = ap.parse_args(argv)
    with open(a.fixes, encoding='utf-8') as handle:
        fixes = json.load(handle)
    for path in a.more:
        with open(path, encoding='utf-8') as handle:
            more = json.load(handle)
        fixes = [f for f in fixes if not (not f['moves'] and any(f['item'] == m['item'] and f['from'] == m['from'] and f['to'] == m['to'] for m in more))] + more
    with open(a.review, encoding='utf-8') as handle:
        review = [json.loads(line) for line in handle if line.strip()]
    with open(a.pandora, encoding='utf-8') as handle:
        pandora = json.load(handle)
    only = {w for w in a.only.split(',') if w}
    skip = {w for w in a.skip.split(',') if w} | ({f['item'] for f in fixes} - only if only else set())
    entries = []
    if a.derived and os.path.exists(a.derived):
        with open(a.derived, encoding='utf-8') as handle:
            entries = [e for e in json.load(handle)['entries'] if e['item'] not in {w for w in a.skip_derived.split(',') if w}
                       and not (only and not set(e['replaces']) & only) and not set(e['replaces']) & {w for w in a.skip.split(',') if w}]
    replaced = {item for e in entries for item in e['replaces']}
    skip |= replaced
    if not a.map:
        sys.path.insert(0, HERE)
        import world_bake
        a.map = world_bake.default_map()
    with open(a.items, encoding='utf-8') as handle:
        where = json.load(handle)['where']
    both = [v for v in where.values() if v.get('pandora') and v.get('client')]
    shift = tuple(statistics.median(v['client'][n] - v['pandora'][n] for v in both) for n in range(3))
    exits = exits_of(a.map)
    judged = torn_by(fixes, pandora['rooms'], exits, skip, shift)
    held = sorted(item for item, (mended, torn, _) in judged.items() if torn > mended) if not a.tearing else []
    groups, group_lines = {}, []
    if a.group:
        rooms_ = pandora['rooms']
        clusters = [c for c in TOGETHER if any(i in held for i in c)] + [(i,) for i in held if not any(i in c for c in TOGETHER)]
        for cluster in clusters:
            name = ', '.join(cluster)
            if any(i in HANDS for i in cluster):
                group_lines.append('KEPT %s: a room a hand entry with the user\'s words placed is not moved' % name)
                continue
            got, said = grouped(cluster, fixes, rooms_, exits, shift)
            if got:
                groups.update(got)
                held = [i for i in held if i not in cluster]
                group_lines.append('GROUP %s: %d rooms move together (%d the fix names, %d with them)%s' % (
                    name, len(got), sum(1 for c in got.values() if not c['group']), sum(1 for c in got.values() if c['group']),
                    '; ' + said if said else ''))
                continue
            # As written: the rooms the fix names alone, the ways to the rest long. Kept where each room finds a free
            # cell and keeps a whole way; else held.
            mine = [f for f in fixes if f['item'] in cluster]
            changes_, _ = moved(mine, rooms_, (), shift)
            chosen_, crowded_ = storeys(changes_, rooms_, exits)
            spot = lambda k: (changes_[k]['at'][0], changes_[k]['at'][1], chosen_[k]) if k in changes_ else tuple(rooms_[k]['position']['at'])  # noqa: E731
            alone = [k for k in changes_ if not any(
                beside(spot(k), spot(o), d) for d, o in exits.get(k, {}).items() if o in rooms_) and not any(
                beside(spot(o), spot(k), d) for o, ways_ in exits.items() if o in rooms_ for d, t in ways_.items() if t == k)]
            if crowded_ or alone:
                group_lines.append('HELD %s: as a group, %s; as written, %s' % (name, said, '; '.join(
                    ['%s shares a cell' % k for k, _, _ in crowded_] + ['%s (%s) stands alone, no way of it whole' % (k, changes_[k]['name']) for k in alone])))
                continue
            held = [i for i in held if i not in cluster]
            group_lines.append('AS WRITTEN %s: %d rooms, their ways to the rest long (as a group: %s)' % (name, len(changes_), said))
    skip |= set(held)
    mine_, derived_problems = derived(entries, pandora['rooms'])
    groups.update(mine_)
    for e in entries:
        group_lines.append('DERIVED %s (replaces %s): %d rooms, moves a worker wrote from the prose, not the reader\'s own' % (
            e['item'], ', '.join(e['replaces']) or 'no fix', len(e['moves'])))
    slopes = (lambda rooms_, changes_: slope_changes(a.map, rooms_, changes_, exits=exits)) if not a.no_slopes else None
    rooms, changes, problems, notes, sloped = layer(fixes, review, pandora, exits, skip, shift, slopes, groups)
    problems += derived_problems
    problems += ['%s (%s), a derived move, would stand alone: no way of it is whole' % (k, changes[k]['name'])
                 for k in lonely(sorted(mine_), changes, pandora['rooms'], exits)]
    problems += ['a derived move: ' + line for line in notes if any(k in line.split(' ')[0] for k in mine_)]
    taken = sorted({item for change in changes.values() for item in change['items']})
    by_fix = sum(1 for c in changes.values() if c['items'])
    data = {
        '_comment': [
            'GENERATED by tools/readings_ways.py from the ways readings of data/world/readings/cloud/moria-ways/ (fixes.json, '
            'review.jsonl). Never edit by hand: run the tool again (--skip=ITEM leaves a fix out). A SHIPPED layer '
            '(MapOverlay.DEFAULTS) right over the Pandora layer: each room here replaces Pandora\'s position and '
            'elevation for that room, with the reviewer\'s sentence and the fix as its evidence; pandora.json is as '
            'the placer wrote it.',
            'The user, 2026-10-08: "Pandora is NOT perfect, apply what the reader says. I will manually fix again, if '
            'I wont like it."',
            'Rooms: %d; %d from %d fixes (%s); %d from the slopes along the ground (SLOPES.md), their heights only.' % (
                len(rooms), by_fix, len(taken), ', '.join(taken), len(rooms) - by_fix),
            'The fixes that tear walked ways (the user, 2026-10-09: "All the fixes by the reader seem to make complete sense"): %s.' % (' | '.join(group_lines) or 'none'),
            'Held, not applied (each tears more walked ways than it mends; --tearing lays them too): %s.' % (
                ', '.join('%s (mends %d, tears %d)' % (item, judged[item][0], judged[item][1]) for item in held) or 'none')],
        'schema': pandora.get('schema', 3), 'world': pandora.get('world', 'mume'), 'terrain': {}, 'regions': {}, 'areas': {},
        'spaces': {}, 'rooms': rooms}
    print('%d rooms: %d from %d fixes (%d fixes without a move), %d from the slopes of %d runs; %d problems' % (
        len(rooms), by_fix, len(taken), sum(1 for f in fixes if not f['moves'] and f['item'] not in skip),
        len(rooms) - by_fix, len({c['slope']['run'] for c in changes.values() if c.get('slope')}), len(problems)))
    for item in held:
        print('  HELD %s: mends %d ways, tears %d (%s)' % (item, judged[item][0], judged[item][1], '; '.join(judged[item][2][:4])))
    for line in group_lines:
        print('  ' + line)
    if sloped[2]:
        print('  slopes: ' + '; '.join('%s %d' % kv for kv in sorted(sloped[2].items())))
    for run, key, name, now, want, items_ in sloped[1]:
        print('  CONFLICT (the fix kept): run %s wants %s (%s) at %+.1f, the fix %s stands it at %+.1f' % (run, key, name, want, ','.join(items_), now))
    for line in problems:
        print('  PROBLEM: ' + line)
    for line in notes:
        print('  SHARED CELL: ' + line)
    held = [c for c in changes.values() if c.get('held')]
    if held:
        print('  slope rooms held at two storeys off their own storey: %d (the text asks %.1f more at the most)' % (len(held), max(abs(c['held']) for c in held)))
    if a.report:
        for key, entry in rooms.items():
            was = pandora['rooms'][key]
            print('  %-16s %-34s %s %+.1f -> %s %+.1f  (%s)' % (
                key, changes[key]['name'][:34], was['position']['at'], was.get('elevation') or 0.0,
                entry['position']['at'], entry['elevation'] or 0.0, ','.join(changes[key]['items']) or changes[key]['slope']['run']))
    if not a.dry and not problems:
        with open(a.out, 'w', encoding='utf-8') as handle:
            json.dump(data, handle, indent=1, ensure_ascii=False, sort_keys=True)
            handle.write('\n')
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
