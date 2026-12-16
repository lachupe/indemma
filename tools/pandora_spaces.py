#!/usr/bin/env python3
"""The client's local spaces inside an area's mask, held against the user's 2015 Pandora map: an inventory
(docs/current/map-knowledge.md, "The Pandora map"). It answers, space by space, where Pandora has 3D shape that MMapper's sheet
lacks, before any of them is made an area of its own for tools/pandora_place.py.

  tools/pandora_spaces.py --area=misty-block --spaces=FILE [--md=FILE] [--json=FILE] [--layouts=DIR]
  tools/pandora_spaces.py --hold=creaking-stream,angmar-mound --spaces=FILE
  tools/pandora_spaces.py --selftest

`--hold` is the rule of the layout regression of 2026-10-02 as a check before a placement is made (hold()): a placed
area must be one whole space of the client's, anchored where the client anchors it, or rooms outside the area move.

`--spaces` is the client's own list (tools/found.gd bake-input --out=FILE; tools/spaces.gd rooms until R.4's landing 8): which spaces there are, the rooms each holds and the
room of the frame outside it is anchored at. The list says no room's place INSIDE its space, so the tool lays each
space out as the client does, in Python (client_layout(): LayoutPlacement.lay_out() and Storeys.storey_misfit(),
storey_level() and free_offset() ported, and lay_out_perch() for a perch): the rooms joined along the ground are a
storey, the entrance's storey keeps MMapper's cells, a storey a way up or down reaches stands over or under the room
the way leaves, and one that does not fit keeps MMapper's cells on the level its ways give it. That is a FORECAST of
the client's layout: the order the client walks the rooms in is the map file's, a hand's position or a layer over
the rules is not read, and nothing here was held against the client's real layout. `today` below is that forecast.

For each space three layouts are measured by the game's own test for "an exit drawn as a line" (ExitLines.jump() as
pandora_place.Placement.line()):

  today      the client's layout, forecast
  verbatim   Pandora's coordinates as they are (the placer with `pieces: verbatim` and no rule against lines)
  placed     the placer's rules (`pieces: beside`, `lines: none`: stretch, pull, a space inside)
  whole      the same in whole cells (`cells: "whole"`, `stretch: "any"`: the placer's rule 13, no room under a cell
             and no stair half a cell off its foot)

`verdict` (verdict()) says each space against Pandora in a word: `identical` (the placer's rules stand every room
where the client does today), `identical in whole cells` (they do once Pandora's half cells are drawn as whole ones:
Pandora's layout IS the client's there, and no area is made), `differs` (an area places it: docs/current/map-knowledge.md, "The Pandora map"),
`no pair`. Lines are not the measure (the user, 2026-10-02: "pandora provides layout. even if there are no
lines"). The rooms a smaller space inside a space holds (the goblin caves under the slopes) are left out of the space's
layout: `--found` names the found layer that says which (held_rooms()).

and the row says: the rooms, how many pair with Pandora at high and at medium, the storeys (the client's levels,
MMapper's z, Pandora's storeys), the exit ends drawn as a line in each layout, the ways up and down (stacked over
each other, slanted, a ramp, laid flat on one level, or a line), the ways in, and `gain`: what Pandora would improve
(storeys MMapper and the client lay flat, lines removed, ways up or down that become a stair). The table is sorted
by it. `--layouts=DIR` writes each space's three layouts as JSON for tools/pandora_spaces_show.py.
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
import pandora_place as pp  # noqa: E402
from bake.shared.keys import room_key
from bake.shared import exit_rule  # noqa: E402
from bake.shared import found_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
SIX = 'neswud'
OPEN = ('FOREST', 'FIELD', 'HILLS', 'MOUNTAINS', 'ROAD', 'BRUSH', 'WATER', 'SHALLOWWATER', 'SHALLOW', 'RAPIDS', 'SWAMP')
LEVELS = (0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8, -8)


# --- The client's local layout, ported ------------------------------------------------------------------------

def an_exit(mm, room, d):
    """Whether the client reads the exit as an EXIT (MapCatalogue.finish_exit(): every exit of MMapper's file
    but one flagged NO_EXIT)."""
    return exit_rule.is_exit(mm[room].get('xf', {}).get(d) or ())


def entrance_of(mm, anchor, members):
    """The member the anchor leads to, else the member that leads to the anchor, else the first member."""
    inside = set(members)
    if anchor in mm:
        for d in SIX:
            for target in mm[anchor]['exs'].get(d, ()):
                if target in inside:
                    return target
    for m in members:
        if any(anchor in targets for targets in mm[m]['exs'].values()):
            return m
    return members[0] if members else None


def client_layout(mm, members, entrance, perch=False):
    """Where the client stands each room of a space in the space's own frame: ({room: (x, y, level)}, the storeys
    it could not stack [{rooms, reason, level}], how many storeys). LayoutPlacement.lay_out() and lay_out_perch()."""
    cell_of = lambda m: (mm[m]['x'], mm[m]['y'], mm[m]['z'])
    if perch:
        base = cell_of(entrance)
        others = [m for m in members if m != entrance]
        toward = (1, 0)
        if others:
            dx, dy = mm[others[0]]['x'] - base[0], mm[others[0]]['y'] - base[1]
            if abs(dy) > abs(dx):
                toward = (0, 1 if dy > 0 else -1)
            elif dx:
                toward = (1 if dx > 0 else -1, 0)
        cells = {entrance: base}
        for i, m in enumerate(others):
            cells[m] = (base[0] + toward[0] * (i + 1), base[1] + toward[1] * (i + 1), base[2])
        return cells, [], 1
    own = set(members)
    level_links, ways = collections.defaultdict(list), []
    for room in members:
        for d, targets in mm[room]['exs'].items():
            if not an_exit(mm, room, d):
                continue
            for target in targets:
                if target not in own or target == room:
                    continue
                if d in pp.STEP:
                    level_links[room].append(target)
                    level_links[target].append(room)
                elif d in pp.RISE:
                    ways.append((room, target, pp.RISE[d]))
    storey_of, storeys = {}, []
    for room in [entrance] + list(members):
        if room in storey_of:
            continue
        index, group, head = len(storeys), [room], 0
        storey_of[room] = index
        while head < len(group):
            for other in level_links.get(group[head], ()):
                if other not in storey_of:
                    storey_of[other] = index
                    group.append(other)
            head += 1
        storeys.append(group)
    joins = collections.defaultdict(list)
    for way in ways:
        low, high = storey_of[way[0]], storey_of[way[1]]
        if low != high:
            joins[low].append(way)
            joins[high].append(way)
    cells, taken, placed, fallbacks = {}, {}, set(), []
    add = lambda cell, offset: (cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2])

    def put(index, offset):
        placed.add(index)
        for room in storeys[index]:
            cell = add(cell_of(room), offset)
            cells[room] = cell
            taken.setdefault(cell, room)

    def misfit(storey, offset, joined):
        mine = set(storey)
        for room in storey:
            cell = add(cell_of(room), offset)
            if cell in taken:
                return '%s would stand in the cell of %s' % (mm[room]['name'], mm[taken[cell]]['name'])
        for a, b, rise in joined:
            if a in mine and b in cells:
                from_cell, to_cell = add(cell_of(a), offset), cells[b]
            elif b in mine and a in cells:
                from_cell, to_cell = cells[a], add(cell_of(b), offset)
            else:
                continue
            if to_cell != (from_cell[0], from_cell[1], from_cell[2] + rise):
                return 'the way %s from %s does not come out %s it' % ('up' if rise > 0 else 'down', mm[a]['name'], 'over' if rise > 0 else 'under')
        return ''

    def level_for(storey, joined, first):
        mine, votes = set(storey), collections.OrderedDict([(first, 0)])
        for a, b, rise in joined:
            if a in mine and b not in mine and b in cells:
                level = cells[b][2] - rise - mm[a]['z']
            elif b in mine and a not in mine and a in cells:
                level = cells[a][2] + rise - mm[b]['z']
            else:
                continue
            votes[level] = votes.get(level, 0) + 1
        best = first
        for level, n in votes.items():
            if n > votes[best]:
                best = level
        return best

    def free_offset(storey, level=0):
        for step in LEVELS:
            if all(add(cell_of(room), (0, 0, level + step)) not in taken for room in storey):
                return (0, 0, level + step)
        return (0, 0, level + 9)

    def stack_from(start):
        queue, head = [start], 0
        while head < len(queue):
            here = queue[head]
            head += 1
            for a, b, rise in joins.get(here, ()):
                nxt = storey_of[b] if storey_of[a] == here else storey_of[a]
                if nxt in placed:
                    continue
                if storey_of[a] == here:
                    offset = tuple(p - q for p, q in zip((cells[a][0], cells[a][1], cells[a][2] + rise), cell_of(b)))
                else:
                    offset = tuple(p - q for p, q in zip((cells[b][0], cells[b][1], cells[b][2] - rise), cell_of(a)))
                reason = misfit(storeys[nxt], offset, joins.get(nxt, ()))
                if not reason:
                    put(nxt, offset)
                else:
                    fallback = free_offset(storeys[nxt], level_for(storeys[nxt], joins.get(nxt, ()), offset[2]))
                    put(nxt, fallback)
                    fallbacks.append({'rooms': list(storeys[nxt]), 'reason': reason, 'level': fallback[2]})
                queue.append(nxt)

    put(0, (0, 0, 0))
    stack_from(0)
    for index in range(len(storeys)):
        if index in placed:
            continue
        put(index, free_offset(storeys[index]))
        fallbacks.append({'rooms': list(storeys[index]), 'reason': "no way inside the space joins it to the entrance's storey"})
        stack_from(index)
    return cells, fallbacks, len(storeys)


# --- A layout measured --------------------------------------------------------------------------------------------

def shape(mm, members, cells):
    """A layout of whole cells as a pandora_place.Placement, for its tests (line(), drawn()): every room its cell."""
    p = object.__new__(pp.Placement)
    p.mm, p.members, p.inside = mm, list(members), set(members)
    p.point = {m: (float(cells[m][0]), float(cells[m][1]), int(cells[m][2])) for m in members}
    p.rect = {m: (float(cells[m][0]), float(cells[m][1]), 1.0, 1.0) for m in members}
    p.elevation = {m: 0.0 for m in members}
    p.frame, p.ways = {}, []
    for a in members:
        for d, targets in sorted(mm[a]['exs'].items()):
            if d not in pp.STEP and d not in pp.RISE:
                continue
            for b in targets:
                if b in p.inside and b != a:
                    p.ways.append((a, d, b))
    return p


def way_kind(p, a, d, b):
    """A way up or down as a layout draws it: stacked (the next storey, the same cell), slanted (the next storey, a
    cell aside), ramp (one storey, the room beside raised half a storey), flat (one storey, within a step's reach:
    no stair, the two rooms side by side or apart on one floor), crossing (into the space inside), else line."""
    if p.frame.get(a) != p.frame.get(b):
        return 'crossing'
    ca, cb = pp.centre_cell(*p.rect[a][:2]), pp.centre_cell(*p.rect[b][:2])
    aside = max(abs(cb[0] - ca[0]), abs(cb[1] - ca[1]))
    rise = p.point[b][2] - p.point[a][2]
    if rise == pp.RISE[d]:
        return 'stacked' if aside == 0 else 'slanted' if aside <= 1 else 'line'
    if rise == 0 and aside <= pp.STEP_REACH:
        return 'ramp' if (p.elevation.get(b, 0.0) - p.elevation.get(a, 0.0)) * pp.RISE[d] > pp.EPS else 'flat'
    return 'line'


def measure(p):
    """What a layout comes to: the storeys used, the exit ends drawn as a line, the ways up and down by kind, the
    cells two rooms share."""
    lines = [(a, d, b) for a, d, b in p.ways if p.drawn(a, d) and p.line(a, d, b)]
    ways = collections.Counter(way_kind(p, a, d, b) for a, d, b in p.ways if d in pp.RISE)
    storeys = sorted({p.point[m][2] for m in p.members if m not in p.frame})
    inner = sorted({p.point[m][2] for m in p.members if m in p.frame})
    seen, shared = {}, 0
    for m in p.members:
        spot = (p.frame.get(m), round(p.rect[m][0], 3), round(p.rect[m][1], 3), p.point[m][2])
        shared += spot in seen
        seen[spot] = m
    return {'storeys': len(storeys) + len(inner), 'storey_range': [storeys[0], storeys[-1]] if storeys else [0, 0],
            'lines': len(lines), 'line_pairs': len({frozenset((a, b)) for a, d, b in lines}),
            'line_list': lines, 'ways': dict(sorted(ways.items())), 'shared': shared,
            'level_exits': sum(1 for a, d, b in p.ways if d in pp.STEP)}


def ways_in(mm, members):
    """Every exit across the space's edge, each pair of rooms once: (the room outside, the direction from it, the
    room inside), or the direction out with a leading '<' where only the way out exists."""
    inside, rows, seen = set(members), [], set()
    for room, entry in mm.items():
        if room in inside:
            continue
        for d, targets in entry['exs'].items():
            for target in targets:
                if target in inside and (room, target) not in seen:
                    seen.add((room, target))
                    rows.append((room, d, target))
    for m in members:
        for d, targets in mm[m]['exs'].items():
            for target in targets:
                if target not in inside and (target, m) not in seen:
                    seen.add((target, m))
                    rows.append((target, '<' + d, m))
    return rows


def placement_of(mm, members, pairs, entrance, pieces, lines, **more):
    try:
        return pp.Placement(mm, members, pairs, 2.3, None, None, entrance, pieces, (), (), lines, 3, **more)
    except Exception as error:      # a space with no room Pandora places: nothing to say
        return error


def layout_rows(p, mm, keys):
    """A layout as JSON for the schematic maps: every room's centre, size, storey, frame and exits inside."""
    rooms = {}
    for m in p.members:
        x, y, w, h = p.rect[m]
        rooms[keys[m]] = {'name': mm[m]['name'], 'at': [x, y, p.point[m][2]], 'dims': [w, h], 'terrain': mm[m].get('terrain', ''),
                          'frame': 'inside' if m in p.frame else '', 'elevation': p.elevation.get(m, 0.0),
                          'by': (getattr(p, 'how', {}).get(m) or {}).get('by', ''),
                          'exits': [[d, keys[b], bool(p.drawn(m, d) and p.line(m, d, b)), way_kind(p, m, d, b) if d in pp.RISE else '']
                                    for a, d, b in p.ways if a == m]}
    return rooms


def survey(mm, keys, pair_of, space, entry, with_layouts=False, held=()):
    """One space's row. `held`: the rooms the space names that a smaller space inside it holds (held_rooms()): they
    stand in that space's frame, and are no rooms of this one's layout."""
    held = set(held) & {int(r) for r in entry['rooms']}
    members = [int(r) for r in entry['rooms'] if int(r) not in held]
    anchor = pp.front_anchor(entry)
    entrance = entrance_of(mm, anchor, members)
    cells, fallbacks, _ = client_layout(mm, members, entrance, entry.get('rule') == 'perch')
    today = shape(mm, members, cells)
    pairs = {m: pair_of[keys[m]] for m in members if keys[m] in pair_of}
    conf = collections.Counter(pairs[m].get('conf') for m in pairs)
    open_air = sum(1 for m in members if mm[m].get('terrain') in OPEN)
    row = {'space': space, 'kind': entry.get('family', ''), 'rule': entry.get('rule', ''), 'display': entry.get('display', ''),
           'rooms': len(members), 'held': len(held), 'high': conf['high'], 'medium': conf['medium'], 'unpaired': len(members) - conf['high'] - conf['medium'],
           'open_air': open_air, 'terrain': dict(collections.Counter(mm[m].get('terrain', '') for m in members).most_common()),
           'areas': dict(collections.Counter(mm[m].get('area', '') for m in members).most_common()),
           'anchor': keys.get(anchor), 'anchor_name': mm[anchor]['name'] if anchor in mm else '',
           'entrance': keys.get(entrance), 'entrance_name': mm[entrance]['name'],
           'mm_levels': len({mm[m]['z'] for m in members}), 'fallbacks': len(fallbacks),
           'names': [n for n, _ in collections.Counter(mm[m]['name'] for m in members).most_common(4)],
           'ways_in': [{'from': keys[a], 'from_name': mm[a]['name'], 'exit': d, 'to': keys[b], 'to_name': mm[b]['name']}
                       for a, d, b in ways_in(mm, members)],
           'today': measure(today)}
    layouts = {'today': today}
    pd_z = sorted({pairs[m]['pd_at'][2] for m in pairs if pairs[m].get('conf') == 'high'})
    row['pd_z'] = pd_z
    if conf['high']:
        # `whole`: the placer's rule 13 (no room under a cell: the squeezed rooms stood a step apart, any room made
        # longer to close the gaps). Where it stands every room as the client does today, Pandora's layout drawn in
        # whole cells IS today's layout, and there is nothing to place.
        for name, pieces, lines, more in (('verbatim', 'verbatim', None, {}), ('placed', 'beside', 'none', {}),
                                          ('whole', 'beside', 'none', {'cells': 'whole', 'stretch': 'any'})):
            p = placement_of(mm, members, pairs, entrance, pieces, lines, **more)
            if isinstance(p, Exception):
                row[name] = {'error': str(p)}
                continue
            row[name] = measure(p)
            row[name]['by_pandora'] = sum(1 for m in members if p.how[m]['by'] == 'pandora')
            row[name]['sized'] = sum(1 for m in members if p.rect[m][2] < 1 - pp.EPS or p.rect[m][3] < 1 - pp.EPS)
            row[name]['stretched'] = len(p.stretched)
            row[name]['nested'] = len(p.nested['rooms']) if p.nested else 0
            row[name]['moved_pieces'] = sum(1 for piece in p.pieces if piece['moved'])
            row[name]['raised'] = sum(1 for m in members if p.elevation.get(m, 0.0) > pp.EPS)
            row[name]['differs'] = differs(today, p)
            row[name]['stubs'] = len(p.stubs())
            layouts[name] = p
    row['verdict'] = verdict(row)
    for name in ('today', 'verbatim', 'placed', 'whole'):
        if name in row and 'line_list' in row[name]:
            row[name]['line_list'] = ['%s %s %s' % (mm[a]['name'], d, mm[b]['name']) for a, d, b in row[name]['line_list']]
    row['gain'] = gain(row)
    if with_layouts:
        row['layouts'] = {name: layout_rows(p, mm, keys) for name, p in layouts.items()}
    return row


def differs(today, p):
    """How many rooms a layout stands elsewhere than the client does today, the two laid over each other where most
    rooms agree (a frame's origin is free): a room counts when its centre is another cell's, its storey another, or
    it is no longer a whole cell."""
    offsets = collections.Counter()
    for m in p.members:
        if m in p.frame:
            continue
        x, y, w, h = p.rect[m]
        offsets[(round(x - today.point[m][0], 3), round(y - today.point[m][1], 3), p.point[m][2] - today.point[m][2])] += 1
    if not offsets:
        return len(p.members)
    best = min(offsets, key=lambda o: (-offsets[o], o))
    same = 0
    for m in p.members:
        x, y, w, h = p.rect[m]
        at = (round(x - today.point[m][0], 3), round(y - today.point[m][1], 3), p.point[m][2] - today.point[m][2])
        same += m not in p.frame and at == best and abs(w - 1) < pp.EPS and abs(h - 1) < pp.EPS
    return len(p.members) - same


def verdict(row):
    """A space against Pandora in a word: `no pair` (Pandora has none of its rooms), `identical` (the placer's rules
    stand every room where the client does today, and raise none), `identical in whole cells` (they do once the
    rooms Pandora squeezes under a cell are stood a step apart: the placer's rule 13), else `differs`."""
    placed, whole = row.get('placed'), row.get('whole')
    if not placed or 'error' in placed:
        return 'no pair'
    if placed['differs'] == 0 and placed['raised'] == 0:
        return 'identical'
    if whole and 'error' not in whole and whole['differs'] == 0 and whole['raised'] == 0 and whole['stretched'] == 0:
        return 'identical in whole cells'
    return 'differs'


def held_rooms(found, keys):
    """The rooms each space of the client names that a smaller space inside it holds, from the found layer
    (data/overlays/found.json: the rooms of every space whose `parent`, or its parent's, is the space): {space:
    {room}}. The client's list for the bake names every room of a space of the world, those of the spaces nested in
    it too; a hand's entry may stand a space the rules nest in the world, and its rooms are then not in the outer
    one's list (survey() counts only the rooms a space lists)."""
    by_key = {k: i for i, k in keys.items()}
    spaces = (found or {}).get('spaces', {})
    out = collections.defaultdict(set)
    for space, entry in spaces.items():
        rooms = {by_key[k] for k in entry.get('rooms', []) if k in by_key}
        up, seen = entry.get('parent', ''), {space}
        while up and up in spaces and up not in seen:
            out[up] |= rooms
            seen.add(up)
            up = spaces[up].get('parent', '')
    return dict(out)


def stairs(ways):
    return ways.get('stacked', 0) + ways.get('slanted', 0) + ways.get('ramp', 0)


def gain(row):
    """What Pandora would improve, as numbers: the storeys it draws over the client's, the lines it takes away, the
    ways up and down that become a stair (stacked, slanted or a ramp) and are flat or a line today. `score` sorts."""
    today, placed = row['today'], row.get('placed')
    if not placed or 'error' in placed:
        return {'storeys': 0, 'lines': 0, 'stairs': 0, 'score': 0}
    out = {'storeys': placed['storeys'] - today['storeys'], 'lines': today['lines'] - placed['lines'],
           'stairs': stairs(placed['ways']) - stairs(today['ways'])}
    out['score'] = 3 * max(out['storeys'], 0) + 2 * out['lines'] + out['stairs']
    return out


def inventory(mm, keys, match, area, dump, with_layouts=False, inside=None):
    """Every space of the client's list that holds a room of the area: [row], the best gain first. `inside`:
    held_rooms()."""
    by_key = {k: i for i, k in keys.items()}
    mask = {by_key[k] for k in match['areas'][area]['mask'] if k in by_key}
    rows = []
    for space, entry in sorted(dump.get('spaces', {}).items()):
        members = [int(r) for r in entry.get('rooms', [])]
        held = sum(1 for m in members if m in mask)
        if not held:
            continue
        row = survey(mm, keys, match['rooms'], space, entry, with_layouts, (inside or {}).get(space, ()))
        row['outside_the_area'] = len(members) - held
        rows.append(row)
    rows.sort(key=lambda r: (-r['gain']['score'], -r['rooms'], r['space']))
    return rows


def hold(name, cfg, area, dump, keys, by_key=None):
    """Whether placing an area would leave every room outside it where it stands (the regression of 2026-10-02: the
    Troll Warrens' entry took 58 rooms out of a client space of 234, that space was anchored anew, and its other 167
    rooms, none of them the area's, moved 55 to 65 units). The problems, [] for none: the area's `place.space` must be
    a space of the client's list; that space must hold exactly the area's rooms and its `place.also` (a room left
    behind in it would be laid out anew round a new entry; a room taken from ANOTHER space leaves that one to be
    anchored anew, unless the area says it leaves that space, `place.leaves`: the placer then writes it
    `layout: named` and the client lays it out with every room it names, docs/current/map-knowledge.md, "The Pandora map"); and the
    anchor said must be the room the client anchors the space at. `place.held` (the rooms a space inside it holds)
    count as the space's: the client's list names them with it."""
    by_key = by_key or {k: i for i, k in keys.items()}
    said = cfg.get('place', {})
    space = said.get('space')
    if not space:
        return ['%s: no place.space: a space of its own would take its rooms out of the spaces the client has them in' % name]
    entry = dump.get('spaces', {}).get(space)
    if entry is None:
        return ["%s: the client's list has no space %s" % (name, space)]
    wanted = {by_key[k] for k in area['mask'] if k in by_key} | {by_key[k] for k in said.get('also', []) + said.get('held', []) if k in by_key}
    there = {int(r) for r in entry.get('rooms', [])}
    problems = []
    home = {}
    for other, row in dump.get('spaces', {}).items():
        for r in row.get('rooms', []):
            home.setdefault(int(r), other)
    leaves = {row if isinstance(row, str) else row.get('space') for row in said.get('leaves', [])}   # ids, or {"space", "inside"}
    for m in sorted(wanted - there):
        if home.get(m) in leaves:
            continue        # said: that space is written `layout: named` and keeps its rooms where they stand
        problems.append("%s: %s is not a room of %s today (%s): taking it leaves that space to be laid out anew" % (
            name, keys[m], space, home.get(m, 'a room of the world')))
    for m in sorted(there - wanted):
        problems.append("%s: %s is a room of %s that the area does not name: it would be left behind" % (name, keys[m], space))
    anchor = said.get('anchor')
    ways = {row['id']: row for row in area.get('anchors', []) + area.get('checks', [])}
    at = anchor['room'] if isinstance(anchor, dict) else ways.get(anchor, {}).get('from')
    mine = keys.get(pp.front_anchor(entry))
    if at != mine:
        problems.append("%s: the area anchors %s at %s, the client at %s: the frame would be anchored anew" % (name, space, at, mine))
    return problems


def ways_text(ways):
    return ', '.join('%d %s' % (n, k) for k, n in ways.items()) or '-'


def markdown(rows):
    head = ['#', 'Space (the client\'s id)', 'What it is', 'Kind', 'Rooms', 'Paired high / medium', 'Levels: client / MMapper z / Pandora',
            'Exit ends drawn as a line: today / Pandora as it is / placed', 'Ways up and down today', 'Ways up and down placed', 'Rooms elsewhere than today: Pandora as it is / placed / in whole cells (raised half a storey)',
            'Rooms Pandora cuts under a cell', 'Against Pandora', 'Ways in', 'Gain']
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    for i, r in enumerate(rows, 1):
        v, p, w = r.get('verbatim', {}), r.get('placed', {}), r.get('whole', {})
        ok = bool(p) and 'error' not in p
        ins = collections.Counter(w['exit'].lstrip('<') for w in r['ways_in'])
        out.append('| ' + ' | '.join(str(c) for c in [
            i, '`%s`' % r['space'], '%s (from %s)' % (', '.join(r['names'][:3]), r['anchor_name']),
            '%s%s' % (r['kind'], ', open air %d' % r['open_air'] if r['open_air'] else ''),
            '%d%s' % (r['rooms'], ' (and %d in a space inside)' % r['held'] if r.get('held') else ''), '%d / %d' % (r['high'], r['medium']),
            '%d / %d / %s' % (r['today']['storeys'], r['mm_levels'], p['storeys'] if ok else '-'),
            '%d / %s / %s' % (r['today']['lines'], v.get('lines', '-') if 'error' not in v else '-', p['lines'] if ok else '-'),
            ways_text(r['today']['ways']), ways_text(p['ways']) if ok else '-',
            '%s / %d / %s (%d)' % (v.get('differs', '-'), p['differs'], w.get('differs', '-'), p['raised']) if ok else '-',
            v.get('sized', '-') if ok else '-', r.get('verdict', ''),
            ', '.join('%d %s' % (n, pp.SIDE.get(d, d)) for d, n in sorted(ins.items())),
            '%+d storeys, %+d lines gone, %+d stairs' % (r['gain']['storeys'], r['gain']['lines'], r['gain']['stairs']) if ok else 'no pair']) + ' |')
    return '\n'.join(out) + '\n'


# --- Self-test --------------------------------------------------------------------------------------------------------

def synthetic():
    """A cave of two floors MMapper draws flat, side by side, joined by a way down: 1 - 2 on the upper floor, 3 - 4
    on the lower, 2 down to 3; MMapper draws 3 four cells east of 2 on one level. Pandora draws 3 under 2."""
    def room(name, x, y, exits, z=0, terrain='CAVERN'):
        return {'name': name, 'desc': '', 'area': '', 'terrain': terrain, 'x': x, 'y': y, 'z': z, 'exs': exits, 'xf': {}}
    mm = {0: room('Trail', 0, 0, {'e': [1]}, terrain='MOUNTAINS'),
          1: room('Cave Mouth', 1, 0, {'w': [0], 'e': [2]}), 2: room('Shaft Head', 2, 0, {'w': [1], 'd': [3]}),
          3: room('Shaft Foot', 6, 0, {'u': [2], 'e': [4]}), 4: room('Deep Hall', 7, 0, {'w': [3]})}
    keys = {i: room_key(i, str(i)) for i in mm}
    at = {1: (2, 0, 0), 2: (4, 0, 0), 3: (4, 0, -2), 4: (6, 0, -2)}
    pairs = {keys[i]: {'pd': 100 + i, 'conf': 'high', 'method': 'seed', 'pd_at': list(at[i])} for i in at}
    dump = {'spaces': {'cave:mume:0': {'front': '0 north', 'rooms': ['1', '2', '3', '4'], 'rule': 'cave'}}}
    return mm, keys, {'rooms': pairs, 'areas': {'t': {'mask': [keys[i] for i in mm]}}}, dump


def selftest():
    failures = []

    def expect(condition, text):
        if not condition:
            failures.append(text)
            print('FAILED: %s' % text)

    mm, keys, match, dump = synthetic()
    cells, fallbacks, storeys = client_layout(mm, [1, 2, 3, 4], 1)
    expect(cells[3] == (2, 0, -1) and cells[4] == (3, 0, -1), 'the client stacks the lower floor under the shaft head: %s' % cells)
    expect(storeys == 2 and not fallbacks, 'two storeys, both stacked')
    # A floor that does not fit under its way: a room of the upper floor's cell column is taken on the level below.
    mm2 = json.loads(json.dumps(mm), object_hook=lambda d: {int(k) if k.lstrip('-').isdigit() else k: v for k, v in d.items()})
    mm2[5] = dict(mm[4], name='Side Pit', x=3, y=0, z=0, exs={'u': [1], 'e': [6]})
    mm2[6] = dict(mm[4], name='Pit End', x=4, y=0, z=0, exs={'w': [5]})
    mm2[1]['exs']['d'] = [5]
    cells2, fallbacks2, _ = client_layout(mm2, [1, 2, 3, 4, 5, 6], 1)
    expect(len(fallbacks2) == 1, 'one of the two lower floors cannot stand under its way and falls back: %s' % fallbacks2)
    expect(len(set(cells2.values())) == 6, 'no two rooms in one cell after a fallback: %s' % cells2)
    perch, _, _ = client_layout(mm, [1, 3], 1, perch=True)
    expect(perch == {1: (1, 0, 0), 3: (2, 0, 0)}, 'a perch stands in a row beside its foot: %s' % perch)
    rows = inventory(mm, keys, match, 't', dump, True)
    expect(len(rows) == 1 and rows[0]['rooms'] == 4 and rows[0]['high'] == 4, 'one space of four rooms, all paired')
    row = rows[0]
    expect(row['today']['storeys'] == 2 and row['today']['lines'] == 0 and row['today']['ways'] == {'stacked': 2},
           'today the shaft is stacked and no exit is a line: %s' % row['today'])
    expect(row['placed']['storeys'] == 2 and row['placed']['lines'] == 0, 'placed: two storeys, no line: %s' % row['placed'])
    expect(row['gain']['score'] == 0, 'Pandora gains nothing where the client already stacks: %s' % row['gain'])
    expect(row['placed']['differs'] == 0, 'and no room stands elsewhere than today: %s' % row['placed']['differs'])
    expect(row['entrance'] == 'mume:1' and [w['exit'] for w in row['ways_in']] == ['e'], 'entered east from the trail: %s' % row['ways_in'])
    expect(row['open_air'] == 0 and row['mm_levels'] == 1, "under rock, and flat on MMapper's sheet")
    # The same cave with the way down flagged no exit for the client: MMapper's flat sheet stays, and Pandora gains.
    mm[2]['xf'] = {'d': [exit_rule.NO_EXIT]}
    mm[3]['xf'] = {'u': [exit_rule.NO_EXIT]}
    flat = inventory(mm, keys, match, 't', dump)[0]
    expect(flat['today']['storeys'] == 1 and flat['placed']['storeys'] == 2 and flat['gain']['storeys'] == 1,
           'a floor the client lays flat is a storey in Pandora: %s' % flat['gain'])
    expect(flat['placed']['differs'] == 2, 'two rooms then stand elsewhere than today: %s' % flat['placed']['differs'])
    expect('| 1 |' in markdown(rows), 'the table has the row')
    area = {'mask': ['mume:1', 'mume:2', 'mume:3', 'mume:4'], 'anchors': [{'id': 'A', 'from': 'mume:0', 'exit': 'e', 'room': 'mume:1'}]}
    cfg = {'place': {'space': 'cave:mume:0', 'anchor': 'A'}}
    expect(hold('t', cfg, area, dump, keys) == [], 'an area that is its space whole, anchored where the client anchors it, holds')
    short = dict(area, mask=['mume:1', 'mume:2'])
    expect(len(hold('t', cfg, short, dump, keys)) == 2, 'two rooms of the space the area does not name are left behind')
    wide = dict(area, mask=area['mask'] + ['mume:0'])
    expect(len(hold('t', cfg, wide, dump, keys)) == 1, 'a room of the world taken into the space is said')
    expect(len(hold('t', {'place': {'space': 'cave:mume:0', 'anchor': {'room': 'mume:4', 'exit': 'w', 'to': 'mume:3'}}}, area, dump, keys)) == 1,
           "another anchor than the client's is said")
    expect(len(hold('t', {'place': {}}, area, dump, keys)) == 1 and len(hold('t', {'place': {'space': 'cave:none'}}, area, dump, keys)) == 1,
           'no space, or one the client lacks, is said')
    p = shape(mm, [1, 2, 3, 4], {1: (1, 0, 0), 2: (2, 0, 0), 3: (6, 0, 0), 4: (7, 0, 0)})
    expect(way_kind(p, 2, 'd', 3) == 'line' and way_kind(p, 3, 'u', 2) == 'line', 'a way down four cells aside on one level is a line')
    p = shape(mm, [1, 2, 3, 4], {1: (1, 0, 0), 2: (2, 0, 0), 3: (3, 0, 0), 4: (4, 0, 0)})
    expect(way_kind(p, 2, 'd', 3) == 'flat', 'a way down to the room beside on one level is laid flat')
    p = shape(mm, [1, 2, 3, 4], {1: (1, 0, 0), 2: (2, 0, 0), 3: (3, 0, -1), 4: (4, 0, -1)})
    expect(way_kind(p, 2, 'd', 3) == 'slanted', 'a way down to the next level a cell aside is a stair that leans')
    print('selftest: %s' % ('FAILED (%d)' % len(failures) if failures else 'passed'))
    return failures


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path(),
                    help='the MMapper export; MUME_MAP names it for a machine')
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--area')
    ap.add_argument('--spaces', help="the client's own list (tools/spaces.gd rooms)")
    ap.add_argument('--md', help='write the table as Markdown')
    ap.add_argument('--json', help='write the rows as JSON')
    ap.add_argument('--layouts', help="write each space's three layouts as JSON into this folder")
    ap.add_argument('--found', default=found_layer.PATH,
                    help="the found layer: which rooms of a space a smaller space inside it holds")
    ap.add_argument('--hold', help="areas, with commas: check that placing each leaves every room outside it where it stands (exit 1 where not)")
    ap.add_argument('--selftest', action='store_true')
    a = ap.parse_args(argv)
    if a.selftest:
        return 1 if selftest() else 0
    if a.hold and a.spaces:
        match, configs, mm, keys = pp.load(a)
        with open(a.spaces, encoding='utf-8') as handle:
            dump = json.load(handle)
        failed = 0
        for name in a.hold.split(','):
            if name not in configs or name not in match['areas']:
                print('no area %r in the areas or in the match' % name, file=sys.stderr)
                failed += 1
                continue
            problems = hold(name, configs[name], match['areas'][name], dump, keys)
            failed += bool(problems)
            print('%s: %s' % (name, 'holds: its space %s is the area whole (%d rooms), anchored where the client anchors it' % (
                configs[name]['place']['space'], len(match['areas'][name]['mask'])) if not problems else 'does NOT hold'))
            for line in problems:
                print('  ' + line)
        return 1 if failed else 0
    if not a.area or not a.spaces:
        ap.error('name an area with --area=<name> and the client\'s list with --spaces=FILE')
    match, configs, mm, keys = pp.load(a)
    if a.area not in match['areas']:
        print('no area %r in the match' % a.area, file=sys.stderr)
        return 1
    with open(a.spaces, encoding='utf-8') as handle:
        dump = json.load(handle)
    found = None
    if a.found and os.path.exists(a.found):
        found = found_layer.load(a.found)
    rows = inventory(mm, keys, match, a.area, dump, bool(a.layouts), held_rooms(found, keys))
    if a.layouts:
        os.makedirs(a.layouts, exist_ok=True)
        for row in rows:
            with open(os.path.join(a.layouts, row['space'].replace(':', '_') + '.json'), 'w', encoding='utf-8') as handle:
                json.dump({'space': row['space'], 'layouts': row.pop('layouts')}, handle, sort_keys=True)
    text = markdown(rows)
    if a.md:
        with open(a.md, 'w', encoding='utf-8') as handle:
            handle.write(text)
    if a.json:
        with open(a.json, 'w', encoding='utf-8') as handle:
            json.dump(rows, handle, indent=1, sort_keys=True)
    print(text)
    print('%d spaces, %d rooms (and %d in spaces inside them); %d exit ends drawn as a line today, %d placed' % (
        len(rows), sum(r['rooms'] for r in rows), sum(r.get('held', 0) for r in rows), sum(r['today']['lines'] for r in rows),
        sum(r.get('placed', r['today']).get('lines', 0) for r in rows)))
    tally = collections.Counter(r['verdict'] for r in rows)
    print('against Pandora: %s' % ', '.join('%d %s (%d rooms)' % (n, word, sum(r['rooms'] for r in rows if r['verdict'] == word))
                                            for word, n in sorted(tally.items())))
    return 0


if __name__ == '__main__':
    sys.exit(main())
