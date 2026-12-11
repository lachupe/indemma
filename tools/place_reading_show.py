#!/usr/bin/env python3
"""One sheet a place for a place reading (docs/tasks/place-readings/DESIGN.md): what the text says, and the place's
layout three times, TODAY (the client's own layout, tools/pandora_spaces.py's port of it) | PANDORA PLACED (the
draft's layer) | PROPOSED (the layer the reading yields: `tools/place_reading.py propose`).

  tools/place_reading_show.py --spaces=FILE --sheet=sheets.json --out=DIR [--today=DUMP.json]
  tools/place_reading_show.py --spaces=data/overlays/found.json --sheet=sheets.json --text [--json=FILE] --today=DUMP.json

`--text` draws nothing and needs no matplotlib: for each sheet it prints the reading in a line, each layout in the
numbers a sheet carries, every room the PROPOSED layout stands elsewhere than TODAY (and than PANDORA PLACED) with
how far, the heights' range, and the rooms the reading puts under another sky than the client draws today. With a
`--today` dump that says where the rooms stand (tools/place_reading_today.gd) TODAY is the game's own layout, held
headless with the shipped layers; without it, the Python forecast of it. In a `--text` sheet `draft` and `proposed`
may be left out (a place the reading proposes no layout for). `--spaces` may be the found layer itself
(data/overlays/found.json): its `bake` section is the client's list.

`sheets.json` is a list of {"space": the client's id, "place": the reading's name (data/world/readings/places/<place>.json),
"draft": the draft's layer, "proposed": the proposal's layer, "file", "title", "changes": [sentences drawn under the
text], "outside": what was held about the rooms outside (a sentence)}. `--spaces` is the client's own list
(tools/found.gd bake-input --out=FILE); `--today` a dump of the client's layout (the sky it gives each room today).

NOT the game's picture: no Godot is run. A SCHEMATIC, built on tools/pandora_spaces_show.py: each layout is drawn as
PLANS, one a storey, the top storey first, all on the same columns, so that a room drawn under another in the next
plan stands under it. A room is a square with its number (the same in all three), filled by what is over it: in TODAY
and PANDORA PLACED the sky the client gives it today, in PROPOSED the reading's setting. A small figure under the
number is the room's height off its storey, in units (a storey is 4.6). Ways up and down: a black triangle in both
rooms for a stair to the room over or under (or a cell aside); a thick arrow from the lower room to the higher for a
way ALONG the ground between two rooms side by side (a ledge or a slope the walker climbs), and that is where the
reading's bearing shows; grey dots for a way laid flat; red dashes for a level exit whose rooms do not touch; blue
dashes for a way to a far storey.
"""
import argparse
import collections
import json
import os
import sys
import textwrap

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
import pandora_place as pp  # noqa: E402
import pandora_spaces as ps  # noqa: E402
import pandora_spaces_show as show  # noqa: E402
import place_reading as pr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
INK, MUTED, SURFACE = show.INK, show.MUTED, show.SURFACE
# What is over a room, by entity, in the validated categorical order (water, rock, sky, walled sky, roof); rock is
# hatched as well, so that the two commonest are told apart without colour.
COLOUR = {'water': '#2a78d6', 'under_rock': '#eb6834', 'outdoor_slope': '#1baf7a', 'outdoor_level': '#1baf7a',
          'ravine': '#eda100', 'pit': '#eda100', 'indoors': '#e87ba4'}
SKY_SETTING = {'open': 'outdoor_level', 'underground': 'under_rock', 'roofed': 'indoors'}
LEGEND = [('outdoor_level', 'under the open sky (a slope, a ledge, a path, a summit)'), ('ravine', 'under the sky between rock walls (a ravine, a pit)'),
          ('under_rock', 'under rock or earth'), ('indoors', 'under a built roof'), ('water', 'water under the sky')]
HATCH = {'under_rock': '////'}
GAP = 1.5                       # cells between two storeys' plans


def way_rows(p):
    """Every way up or down once: (lower, upper, kind), kind as tools/pandora_spaces.way_kind() has it, and `stub`
    for a way to a far storey."""
    rows, seen = [], set()
    for a, d, b in p.ways:
        if d not in pp.RISE or frozenset((a, b)) in seen:
            continue
        seen.add(frozenset((a, b)))
        lower, upper = (a, b) if d == 'u' else (b, a)
        kind = ps.way_kind(p, a, d, b)
        if kind == 'line' and p.drawn(a, d) and p.stub(a, d, b):
            kind = 'stub'
        rows.append((lower, upper, kind))
    return rows


def counts(p, ledges=0):
    """A layout in numbers: storeys, the ways up and down by kind, level exits drawn as a line, rooms under a cell."""
    kinds = collections.Counter(kind for _, _, kind in way_rows(p))
    lines = [(a, d, b) for a, d, b in p.ways if p.drawn(a, d) and p.line(a, d, b) and d in pp.STEP]
    return {'storeys': len({p.point[m][2] for m in p.members}), 'stacked': kinds['stacked'], 'slanted': kinds['slanted'],
            'slope': kinds['ramp'], 'ledges': ledges, 'flat': kinds['flat'],
            'far': len({frozenset((a, b)) for a, d, b in p.stubs()}) + kinds['line'],
            'lines': len(lines), 'cut': sum(1 for m in p.members if p.rect[m][2] < 1 - pp.EPS or p.rect[m][3] < 1 - pp.EPS),
            'over': stacked_open(p)}


def stacked_open(p, open_rooms=None):
    """How many rooms stand in the cell of another room on another storey (one over the other)."""
    cells = collections.defaultdict(list)
    for m in p.members:
        cells[pp.centre_cell(*p.rect[m][:2])].append(m)
    return sum(len(ms) for ms in cells.values() if len(ms) > 1)


def draw_plans(ax, p, number, fill, bounds, entered, marked=()):
    """The layout as plans, the top storey first, on the same columns. `fill` {room: setting}."""
    import matplotlib.pyplot as plt
    from matplotlib.patches import FancyArrowPatch
    storeys = sorted({p.point[m][2] for m in p.members}, reverse=True)
    (x0, x1), _ = bounds
    base, top = {}, 0.0
    for s in storeys:
        ys = [v for m in p.members if p.point[m][2] == s for v in (p.rect[m][1] - p.rect[m][3] / 2, p.rect[m][1] + p.rect[m][3] / 2)]
        base[s] = top - max(ys)                 # y drawn = y + base[s]
        ax.text(x0 - 0.2, top + 0.25, 'storey %+d' % s if s else 'storey 0', fontsize=7.5, color=MUTED, ha='left', va='bottom')
        ax.plot([x0 - 0.2, x1 + 0.2], [top + 0.15, top + 0.15], color=(0, 0, 0, 0.12), linewidth=0.6)
        top -= (max(ys) - min(ys)) + GAP
    at = lambda m: (p.rect[m][0], p.rect[m][1] + base[p.point[m][2]])
    for m in p.members:
        x, y = at(m)
        w, h = p.rect[m][2:]
        setting = fill.get(m, 'outdoor_level')
        ax.add_patch(plt.Rectangle((x - w / 2 + 0.05, y - h / 2 + 0.05), w - 0.1, h - 0.1, facecolor=COLOUR[setting], alpha=0.55,
                                   edgecolor=INK if m in marked else SURFACE, linewidth=1.8 if m in marked else 0.8,
                                   hatch=HATCH.get(setting), zorder=2))
        ax.text(x, y + 0.08, str(number[m]), fontsize=7.5, color=INK, ha='center', va='center', zorder=6, weight='bold')
        lift = p.elevation.get(m, 0.0)
        if abs(lift) > 0.01:
            ax.text(x, y - 0.27, '%+.1f' % lift, fontsize=5.6, color=INK, ha='center', va='center', zorder=6)
    for lower, upper, kind in way_rows(p):
        (ax_, ay), (bx, by) = at(lower), at(upper)
        if kind in ('stacked', 'slanted'):
            ax.plot([ax_ + 0.3], [ay + 0.3], marker='^', color=INK, markersize=4.5, linestyle='none', zorder=7)
            ax.plot([bx + 0.3], [by + 0.3], marker='v', color=INK, markersize=4.5, linestyle='none', zorder=7)
            ax.plot([ax_ + 0.3, bx + 0.3], [ay + 0.3, by + 0.3], color=(0, 0, 0, 0.35), linewidth=0.7, linestyle=(0, (1, 2)), zorder=3)
        elif kind == 'ramp':
            ax.add_patch(FancyArrowPatch((ax_, ay - 0.02), (bx, by - 0.02), arrowstyle='-|>', mutation_scale=11, color=INK, linewidth=2.2,
                                         shrinkA=7, shrinkB=7, zorder=5))
        elif kind == 'flat':
            ax.plot([ax_, bx], [ay, by], color=show.FLAT_INK, linewidth=2.4, linestyle=(0, (1, 1.3)), zorder=4)
        else:
            ax.plot([ax_, bx], [ay, by], color=show.STUB_INK, linewidth=1.3, linestyle=(0, (3, 2)), zorder=4)
    for a, d, b in p.ways:
        if d in pp.STEP and p.drawn(a, d) and p.stub(a, d, b):
            (ax_, ay), (bx, by) = at(a), at(b)
            ax.plot([ax_, bx], [ay, by], color=show.STUB_INK, linewidth=1.3, linestyle=(0, (3, 2)), zorder=4)
        if d in pp.STEP and p.drawn(a, d) and p.line(a, d, b):
            (ax_, ay), (bx, by) = at(a), at(b)
            ax.plot([ax_, bx], [ay - 0.12, by - 0.12], color=show.LINE_INK, linewidth=1.5, linestyle=(0, (4, 2)), zorder=4)
    for m in entered:
        x, y = at(m)
        ax.plot([x - 0.3], [y + 0.3], marker='D', color=INK, markersize=4, linestyle='none', zorder=7)
    ax.set_xlim(x0 - 0.4, x1 + 0.4)
    ax.set_ylim(top + GAP - 0.4, 1.0)
    ax.set_aspect('equal', adjustable='box', anchor='N')
    ax.axis('off')
    return -(top + GAP - 0.4) + 1.0     # the plans' height in cells


def sheet(mm, keys, dump, said, out, held=None, today_sky=None):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    from matplotlib.lines import Line2D
    from matplotlib.patches import Patch
    entry = dump['spaces'][said['space']]
    inside = (held or {}).get(said['space'], set())
    members = [int(r) for r in entry['rooms'] if int(r) not in inside]
    entrance = ps.entrance_of(mm, pp.front_anchor(entry), members)
    cells, _, _ = ps.client_layout(mm, members, entrance, entry.get('rule') == 'perch')
    today = ps.shape(mm, members, cells)
    draft = show.from_fixture(mm, keys, members, os.path.join(ROOT, said['draft']))
    proposed = show.from_fixture(mm, keys, members, os.path.join(ROOT, said['proposed']))
    with open(os.path.join(ROOT, said['proposed']), encoding='utf-8') as handle:
        layer = json.load(handle)
    ledges = sum(1 for m in members if 'climb' in layer['rooms'][keys[m]])
    reading = store_paths.read_json(os.path.join(pr.PLACES, '%s.json' % said['place']))
    by_key = {k: i for i, k in keys.items()}
    setting = {by_key[row['key']]: row['setting'] for row in reading['rooms']}
    sky = {m: SKY_SETTING[(today_sky or {}).get(keys[m], pr.SKY[setting[m]])] for m in members}
    differs = {m for m in members if SKY_SETTING[pr.SKY[setting[m]]] != sky[m]}
    number = show.numbered(today, mm)
    entered = sorted({b for a, d, b in ps.ways_in(mm, members)})
    panels = [(today, "TODAY: the client's own layout", sky, counts(today)),
              (draft, 'PANDORA PLACED: the draft', sky, counts(draft)),
              (proposed, 'PROPOSED: from the place reading', setting, counts(proposed, ledges))]
    wide = max(max(p.rect[m][0] + p.rect[m][2] / 2 for m in members) - min(p.rect[m][0] - p.rect[m][2] / 2 for m in members) for p, _, _, _ in panels)
    fig = plt.figure(figsize=(25, 15), dpi=120, facecolor=SURFACE)
    fig.text(0.012, 0.975, said['title'], fontsize=17, color=INK, ha='left', va='top', weight='bold')
    # --- the text column
    wrap = lambda text, width=64: '\n'.join(textwrap.wrap(text, width))
    tally = collections.Counter(row['setting'] for row in reading['rooms'])
    made = collections.Counter(row['made'] for row in reading['rooms'] if row['setting'] in ('under_rock', 'indoors'))
    lines = ['WHAT THE TEXT SAYS (place reading %s)' % reading['prompt'], '', wrap(reading['summary']), '',
             'Kind: %s.  Levels: %s%s.' % (reading['kind'], reading['levels']['arrangement'],
                                           ', the ground rising to the %s' % reading['levels']['direction'] if reading['levels']['direction'] else ''),
             'Rooms: ' + wrap(', '.join('%d %s' % (n, s.replace('_', ' ')) for s, n in tally.most_common())
                              + ('; of those under rock %s' % ', '.join('%d %s' % (n, s) for s, n in made.most_common()) if made else ''), 56).replace('\n', '\n   '),
             '', 'THE WAYS UP AND DOWN, AS READ']
    name = {row['key']: row['name'] for row in reading['rooms']}
    for way in reading['ways']:
        how = {'over': 'straight over', 'fall': 'a fall', 'along': 'along the ground'}[way['run']]
        if way['run'] == 'along' and way['bearing']:
            how += ', %s (%s)' % (way['bearing'], {'text': 'the text', 'passage': "the passage's line", 'map': "MMapper's sheet"}[way['bearing_by']])
        elif way['run'] == 'along':
            how += ', no bearing said'
        lines.append(wrap('%d %s %s to %d: %s; "%s"' % (number[by_key[way['from']]], name[way['from']], way['exit'], number[by_key[way['to']]], how, way['quote']), 64)
                     .replace('\n', '\n   '))
    lines += ['', 'WHAT CHANGES']
    lines += [wrap('- ' + text, 64).replace('\n', '\n  ') for text in said.get('changes', [])]
    lines += ['', 'DOUBTS (the reading\'s own)']
    lines += [wrap('- ' + text, 64).replace('\n', '\n  ') for text in reading['doubts'][:4]]
    fig.text(0.012, 0.94, '\n'.join(lines), fontsize=9.2, color=INK, ha='left', va='top', linespacing=1.32, family='DejaVu Sans')
    # --- the three layouts
    left, width = 0.275, 0.235
    for column, (p, label, fill, got) in enumerate(panels):
        xs = [v for m in members for v in (p.rect[m][0] - p.rect[m][2] / 2, p.rect[m][0] + p.rect[m][2] / 2)]
        cx = (min(xs) + max(xs)) / 2
        bounds = ((cx - wide / 2, cx + wide / 2), None)
        ax = fig.add_axes([left + column * (width + 0.006), 0.2, width, 0.66], facecolor=SURFACE)
        draw_plans(ax, p, number, fill, bounds, entered, differs if column == 2 else ())
        fig.text(left + column * (width + 0.006), 0.94, label, fontsize=12, color=INK, ha='left', va='top', weight='bold')
        rows = ['%d storey%s; %d rooms stand over or under another' % (got['storeys'], '' if got['storeys'] == 1 else 's', got['over']),
                'ways up and down: %d a stair over its foot, %d a stair that leans,' % (got['stacked'], got['slanted']),
                '   %d walked along the ground%s, %d laid flat, %d to a far storey' % (
                    got['slope'], ' (%d said a ledge)' % got['ledges'] if got['ledges'] else '', got['flat'], got['far']),
                'level exits whose rooms do not touch: %d;  rooms under a cell: %d' % (got['lines'], got['cut'])]
        fig.text(left + column * (width + 0.006), 0.918, '\n'.join(rows), fontsize=8.6, color=INK, ha='left', va='top', linespacing=1.35)
    fig.text(left, 0.868, said.get('outside', ''), fontsize=8.6, color=MUTED, ha='left', va='top')
    # --- the legend and the key
    handles = [Patch(facecolor=COLOUR[s], alpha=0.55, hatch=HATCH.get(s), edgecolor=SURFACE, label=text) for s, text in LEGEND
               if any(v in (s, 'outdoor_slope' if s == 'outdoor_level' else s, 'pit' if s == 'ravine' else s) for fill in (sky, setting) for v in fill.values())]
    handles += [Patch(facecolor='none', edgecolor=INK, linewidth=1.8, label='PROPOSED: the reading says another sky than the client draws today'),
                Line2D([0], [0], color=INK, marker='^', markersize=5, linestyle='none', label='a stair up, to the room over it (a triangle in both rooms)'),
                Line2D([0], [0], color=INK, linewidth=2.2, marker='>', markersize=6, label='a way ALONG the ground, from the lower room up to the higher'),
                Line2D([0], [0], color=show.FLAT_INK, linewidth=2.2, linestyle=(0, (1, 1.3)), label='a way up or down laid flat: no stair, no slope'),
                Line2D([0], [0], color=show.LINE_INK, linewidth=1.5, linestyle=(0, (4, 2)), label='a level exit whose rooms do not touch'),
                Line2D([0], [0], color=show.STUB_INK, linewidth=1.3, linestyle=(0, (3, 2)), label='a way to a far storey: a stair or doorway and its words'),
                Line2D([0], [0], color=INK, marker='D', markersize=4, linestyle='none', label='a room a way in enters')]
    fig.legend(handles=handles, loc='lower left', bbox_to_anchor=(left - 0.004, 0.105), ncol=3, fontsize=8.6, frameon=False, labelcolor=INK)
    names = ['%d %s: %s%s' % (number[m], mm[m]['name'], setting[m].replace('_', ' '), ' *' if m in differs else '') for m in sorted(members, key=lambda m: number[m])]
    columns = 5 if len(names) > 12 else 3
    per = -(-len(names) // columns)
    for column in range(columns):
        fig.text(0.012 + column * (0.976 / columns), 0.098, '\n'.join(names[column * per:(column + 1) * per]), fontsize=8.2, color=INK, ha='left', va='top', linespacing=1.3)
    fig.text(0.012, 0.012, wrap('A SCHEMATIC drawn in Python (tools/place_reading_show.py), not the game\'s picture. Each layout is drawn as plans, one a storey, the top '
                                'storey first, on the same columns. A small figure under a room\'s number is its height off its storey in units (a storey is 4.6). '
                                'Colours: TODAY and PANDORA PLACED the sky the client gives the room today; PROPOSED the reading\'s setting; * in the key: the two differ.', 250),
             fontsize=8, color=MUTED, ha='left', va='bottom')
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, said['file'])
    fig.savefig(path, facecolor=SURFACE)
    plt.close(fig)
    return path, [got for _, _, _, got in panels]


def today_layout(mm, keys, members, rooms):
    """TODAY as the game's own layout has it, from a dump (tools/place_reading_today.gd): each room's centre, size,
    storey and elevation in the space's frame. None where the dump lacks a room or says no place."""
    if not rooms or any(keys[m] not in rooms or 'at' not in rooms[keys[m]] for m in members):
        return None
    p = ps.shape(mm, members, {m: (0, 0, 0) for m in members})
    for m in members:
        row = rooms[keys[m]]
        (x, y), (w, h) = row['at'], row.get('size', [1.0, 1.0])
        p.point[m], p.rect[m] = (float(x), float(y), int(row.get('storey', 0))), (float(x), float(y), float(w), float(h))
        p.elevation[m] = float(row.get('elevation', 0.0))
    return p


def moved(a, b):
    """The rooms layout `b` stands elsewhere than layout `a`, the two laid over each other where most rooms agree
    (a frame's origin, its storeys' numbers and its zero of heights are free): [(room, cells east, cells north,
    storeys, units up)]. A room counts when its centre, its storey, its size or its height is another.""" 
    offsets = collections.Counter((round(b.point[m][0] - a.point[m][0], 3), round(b.point[m][1] - a.point[m][1], 3), b.point[m][2] - a.point[m][2])
                                  for m in b.members)
    ox, oy, oz = min(offsets, key=lambda o: (-offsets[o], o))
    height = lambda p, m: p.point[m][2] * 4.6 + p.elevation.get(m, 0.0)
    lifts = collections.Counter(round(height(b, m) - height(a, m), 1) for m in b.members)
    lift = min(lifts, key=lambda v: (-lifts[v], v))         # a storey numbered anew lifts every room alike: no move
    rows = []
    for m in b.members:
        dx, dy, dz = b.point[m][0] - a.point[m][0] - ox, b.point[m][1] - a.point[m][1] - oy, b.point[m][2] - a.point[m][2] - oz
        up = height(b, m) - height(a, m) - lift
        cut = abs(b.rect[m][2] - a.rect[m][2]) > 0.01 or abs(b.rect[m][3] - a.rect[m][3]) > 0.01
        if abs(dx) > 0.01 or abs(dy) > 0.01 or dz or cut or abs(up) > 0.05:
            rows.append((m, round(dx, 2), round(dy, 2), dz, round(up, 1) + 0.0))
    return rows


def text_sheet(mm, keys, dump, said, held=None, today_rooms=None):
    """One place as text and as a row for a table: (lines, row)."""
    entry = dump['spaces'][said['space']]
    inside = (held or {}).get(said['space'], set())
    members = [int(r) for r in entry['rooms'] if int(r) not in inside]
    reading = store_paths.read_json(os.path.join(pr.PLACES, '%s.json' % said['place']))
    by_key = {k: i for i, k in keys.items()}
    setting = {by_key[row['key']]: row['setting'] for row in reading['rooms'] if row['key'] in by_key}
    members = [m for m in members if m in setting] or members
    entrance = ps.entrance_of(mm, pp.front_anchor(entry), members)
    today = today_layout(mm, keys, members, today_rooms)
    held_in_game = today is not None
    if today is None:
        cells, _, _ = ps.client_layout(mm, members, entrance, entry.get('rule') == 'perch')
        today = ps.shape(mm, members, cells)
    number = show.numbered(today, mm)
    tally = collections.Counter(row['setting'] for row in reading['rooms'])
    runs = collections.Counter(way['run'] for way in reading['ways'])
    along = [way for way in reading['ways'] if way['run'] == 'along' and way['exit'] in ('up', 'down')]
    name = lambda m: '%d %s' % (number[m], mm[m]['name'])
    lines = ['== %s (%s): %d rooms; %s, %s%s' % (said['place'], said['space'], len(members), reading['kind'], reading['levels']['arrangement'],
                                             ', rising %s' % reading['levels']['direction'] if reading['levels']['direction'] else ''),
             '   rooms: %s' % ', '.join('%d %s' % (n, s) for s, n in tally.most_common()),
             '   ways: %s; up or down along the ground: %d (%s)' % (
                 ', '.join('%d %s' % (n, s) for s, n in runs.most_common()) or 'none', len(along),
                 ', '.join('%s %s by %s' % (way['exit'], way['bearing'] or 'no side', way['bearing_by'] or 'nothing') for way in along) or '-')]
    row = {'place': said['place'], 'space': said['space'], 'rooms': len(members), 'kind': reading['kind'], 'arrangement': reading['levels']['arrangement'],
           'settings': dict(tally), 'ways': dict(runs), 'along': len(along), 'today_held_in_game': held_in_game}
    layouts = [('today', today)]
    for label, field in (('placed', 'draft'), ('proposed', 'proposed')):
        if said.get(field):
            layouts.append((label, show.from_fixture(mm, keys, members, os.path.join(ROOT, said[field]) if not os.path.isabs(said[field]) else said[field])))
    ledges = 0
    if said.get('proposed'):
        with open(said['proposed'] if os.path.isabs(said['proposed']) else os.path.join(ROOT, said['proposed']), encoding='utf-8') as handle:
            layer = json.load(handle)
        ledges = sum(1 for m in members if 'climb' in layer['rooms'][keys[m]])
    for label, p in layouts:
        got = counts(p, ledges if label == 'proposed' else 0)
        heights = [p.point[m][2] * 4.6 + p.elevation.get(m, 0.0) for m in members]
        got['heights'] = [round(min(heights), 1), round(max(heights), 1)]
        got['elevations'] = [round(min(p.elevation.values()), 1), round(max(p.elevation.values()), 1)]
        row[label] = got
        lines.append('   %-8s %d storeys, %d rooms over or under another; ways up/down: %d stair over foot, %d leaning, %d along the ground%s, %d flat, %d far; '
                     'level exits not touching %d; rooms under a cell %d; heights %+.1f..%+.1f%s' % (
                         label + (' (the game)' if label == 'today' and held_in_game else ' (forecast)' if label == 'today' else '') + ':',
                         got['storeys'], got['over'], got['stacked'], got['slanted'], got['slope'], ' (%d a ledge)' % got['ledges'] if got['ledges'] else '',
                         got['flat'], got['far'], got['lines'], got['cut'], got['heights'][0], got['heights'][1],
                         '; an elevation past 9.2' if max(abs(v) for v in got['elevations']) > 9.2 + 0.01 else ''))
    by_label = dict(layouts)
    for label, base in (('proposed', 'today'), ('proposed', 'placed'), ('placed', 'today')):
        if label not in by_label or base not in by_label:
            continue
        rows = moved(by_label[base], by_label[label])
        far = max([max(abs(dx), abs(dy)) for _, dx, dy, _, _ in rows] or [0])
        row['%s_vs_%s' % (label, base)] = {'moved': len(rows), 'far': far, 'rooms': [[keys[m], mm[m]['name'], dx, dy, dz, up] for m, dx, dy, dz, up in rows]}
        lines.append('   %s against %s: %d of %d rooms stand elsewhere%s' % (label, base, len(rows), len(members), ', the farthest %g cells' % far if rows else ''))
        if label == 'proposed' or base == 'today':
            for m, dx, dy, dz, up in sorted(rows, key=lambda r: number[r[0]])[:40]:
                lines.append('      %-34s %+g east, %+g north%s, %+.1f units up' % (name(m), dx, dy, ', %+d storeys' % dz if dz else '', up))
    sky_today = {by_key[k]: v.get('sky') for k, v in (today_rooms or {}).items() if k in by_key and 'sky' in v}
    differs = [(m, sky_today[m], pr.SKY[setting[m]]) for m in members if m in sky_today and m in setting and sky_today[m] != pr.SKY[setting[m]]]
    worked = [m for m in members if m in setting and setting[m] == 'under_rock'
              and next(r['made'] for r in reading['rooms'] if by_key.get(r['key']) == m) != 'natural']
    row['sky_differs'] = [[keys[m], mm[m]['name'], was, now, setting[m]] for m, was, now in differs]
    row['worked'] = len(worked)
    row['sky_known'] = bool(sky_today)
    lines.append('   drawing: %d rooms of worked stone (hewn or built, under rock); %s' % (
        len(worked), 'no sky dump' if not sky_today else '%d rooms under another sky than today%s' % (
            len(differs), ': ' + '; '.join('%s %s -> %s (%s)' % (name(m), was, now, setting[m]) for m, was, now in differs) if differs else '')))
    return lines, row


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path(),
                    help='the MMapper export; MUME_MAP names it for a machine')
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--spaces', required=True, help="the client's own list (tools/found.gd bake-input --out=FILE)")
    ap.add_argument('--sheet', required=True, help='the sheets to draw, a JSON list')
    ap.add_argument('--out')
    ap.add_argument('--text', action='store_true', help='print each sheet as text (no picture, no matplotlib)')
    ap.add_argument('--json', help='--text: write the sheets\' rows as JSON as well')
    ap.add_argument('--today', help="a dump of the client's layout: the sky it gives each room today, and (tools/place_reading_today.gd) where it stands")
    ap.add_argument('--found', default=os.path.join(ROOT, 'data/overlays/found.json'))
    a = ap.parse_args(argv)
    match, configs, mm, keys = pp.load(a)
    with open(a.spaces, encoding='utf-8') as handle:
        dump = json.load(handle)
    dump = dump.get('bake', dump)               # the found layer itself: its `bake` section is the client's list
    if not a.text and not a.out:
        ap.error('--out=DIR for the sheets, or --text')
    held = {}
    if a.found and os.path.exists(a.found):
        with open(a.found, encoding='utf-8') as handle:
            held = ps.held_rooms(json.load(handle), keys)
    with open(a.sheet, encoding='utf-8') as handle:
        sheets = json.load(handle)
    if a.text:
        today = store_paths.read_json(a.today)['spaces'] if a.today else {}
        rows = []
        for said in sheets:
            lines, row = text_sheet(mm, keys, dump, said, held, today.get(said['space'], {}).get('rooms'))
            print('\n'.join(lines))
            rows.append(row)
        if a.json:
            with open(a.json, 'w', encoding='utf-8') as handle:
                json.dump(rows, handle, ensure_ascii=False, indent=1)
                handle.write('\n')
        return 0
    for said in sheets:
        path, numbers = sheet(mm, keys, dump, said, a.out, held, pr.today_of(a.today, said['space']))
        print(path)
        for label, got in zip(('today', 'placed', 'proposed'), numbers):
            print('   %-9s %s' % (label, got))
    return 0


if __name__ == '__main__':
    sys.exit(main())
