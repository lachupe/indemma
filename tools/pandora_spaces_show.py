#!/usr/bin/env python3
"""Schematic pictures of a client space TODAY | PANDORA (docs/current/map-knowledge.md, "The Pandora map"): one sheet a space, the
space from above (every room a slab at its cell and storey) and its side section seen from the south, each for the
client's layout today (tools/pandora_spaces.py's forecast of it) and for the layout the Pandora placer makes.

  tools/pandora_spaces_show.py --spaces=FILE --out=DIR --sheet=sheets.json

`sheets.json` is a list of {"space": the client's id, "file": the picture's name, "title", "verdict": a word or two
drawn before the reason ("PLACED", "THE SAME IN WHOLE CELLS", ...), "why": one or two sentences drawn under the title,
"fixture": a layer written by tools/pandora_place.py (optional: the PANDORA side is then that layer's rooms, as they
would land), "pandora": "verbatim" (optional, without a fixture: the PANDORA side is Pandora's coordinates as they
are, rooms cut where it draws them nearer than a cell; else the placer's rules run with their defaults, `pieces:
beside`, `lines: none`)}. The rooms a space inside the space holds (the found layer, `--found`) are left out: they
stand in that space's frame.

NOT the game's picture: no Godot is run. Storeys are drawn 1.6 cells apart so that the stack reads (in the game a
storey is 4.6 units against a cell of 16). Every room carries a number, the same in both halves, and the key under
the picture names them. Lines: black, a way up or down that is a stair (to the room over or under, or a cell aside);
grey dots, a way up or down the layout lays flat (the two rooms on one level: no stair is drawn); red dashes with an
arrow head, a level exit whose rooms do not touch (FarWays.line(): a doorway and its words, a line with the setting
ticked); blue dashes, a way to another storey whose rooms do not stand over each other (FarWays.stub(): the room's own
stair or doorway and its words, no line). A triangle marks a room a way in enters.
"""
import argparse
import json
import os
import sys
import textwrap

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
import pandora_place as pp  # noqa: E402
import pandora_spaces as ps  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
STOREY_GAP = 1.6
INK, MUTED, SURFACE = '#1f1f1c', '#6b6a63', '#faf9f5'
LINE_INK, STAIR_INK, FLAT_INK, STUB_INK = '#b3261e', '#1f1f1c', '#8a8880', '#2f5fa8'
# One hue, light to dark: the top storey light, the deepest dark.
RAMP = ['#c3dbf0', '#a3c9e8', '#7fb3dc', '#5b9bcd', '#3d82ba', '#2569a4', '#144d88', '#0a3263']


def shade(storey, low, high):
    if high == low:
        return RAMP[2]
    return RAMP[round((high - storey) / (high - low) * (len(RAMP) - 1))]


def from_fixture(mm, keys, members, path, area=None):
    """The rooms of a layer the placer wrote, as a layout to measure and draw."""
    with open(path, encoding='utf-8') as handle:
        layer = json.load(handle)
    cells = {m: (0, 0, 0) for m in members}
    p = ps.shape(mm, members, cells)
    for m in members:
        row = layer['rooms'][keys[m]]
        x, y, s = row['position']['at']
        w, h = row.get('size', {}).get('cells', [1.0, 1.0])
        p.point[m], p.rect[m] = (float(x), float(y), int(s)), (float(x), float(y), float(w), float(h))
        p.elevation[m] = float(row.get('elevation', 0.0))
        if row['position'].get('frame', '').endswith(':inside'):
            p.frame[m] = 'nested'
    p.how = {m: {'by': 'pandora' if '~' not in layer['rooms'][keys[m]]['position'].get('evidence', '') else 'interpolated'} for m in members}
    return p


def numbered(today, mm):
    """The rooms' numbers: top storey first, then north to south, west to east, as the client stands them today."""
    order = sorted(today.members, key=lambda m: (-today.point[m][2], -today.point[m][1], today.point[m][0], m))
    return {m: i + 1 for i, m in enumerate(order)}


def height(p, m):
    return p.point[m][2] * STOREY_GAP + p.elevation.get(m, 0.0) / 4.6 * STOREY_GAP


def exits_drawn(p):
    """(a, b, kind) for every exit worth a line: 'line' each end the game draws so, 'stub' each pair once (a way to
    another storey whose rooms do not stand over each other), 'stair' and 'flat' each pair once."""
    rows, seen = [], set()
    for a, d, b in p.ways:
        if p.drawn(a, d) and p.line(a, d, b):
            rows.append((a, b, 'line'))
        elif p.drawn(a, d) and p.stub(a, d, b):
            if frozenset((a, b)) not in seen:
                rows.append((a, b, 'stub'))
            seen.add(frozenset((a, b)))
        elif d in pp.RISE and frozenset((a, b)) not in seen:
            kind = ps.way_kind(p, a, d, b)
            if kind in ('stacked', 'slanted', 'ramp'):
                rows.append((a, b, 'stair'))
            elif kind == 'flat':
                rows.append((a, b, 'flat'))
            seen.add(frozenset((a, b)))
    return rows


def summary(p, label):
    got = ps.measure(p)
    ways = got['ways']
    stairs = ways.get('stacked', 0) + ways.get('slanted', 0) + ways.get('ramp', 0)
    under = sum(1 for m in p.members if p.rect[m][2] < 1 - pp.EPS or p.rect[m][3] < 1 - pp.EPS)
    return ('%s\n%d rooms on %d storey%s, %d under a cell.  Ways up and down: %d a stair, %d laid flat.\n'
            'Level exits whose rooms do not touch: %d.  Ways to a far storey (a stair and its words): %d.' % (
                label, len(p.members), got['storeys'], '' if got['storeys'] == 1 else 's', under, stairs, ways.get('flat', 0), got['lines'], len(p.stubs())))


def draw_above(ax, p, number, bounds, storeys, entered):
    from mpl_toolkits.mplot3d.art3d import Poly3DCollection
    low, high = storeys
    small = len(p.members) <= 16
    ax.computed_zorder = False      # the lines and the numbers over the slabs, whatever the eye's distance
    slabs, faces = [], []
    for m in p.members:
        x, y, w, h = p.rect[m]
        z = height(p, m)
        slabs.append([(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)])
        faces.append(shade(p.point[m][2], low, high))
    ax.add_collection3d(Poly3DCollection(slabs, facecolors=faces, edgecolors='#44515e', linewidths=0.5, alpha=0.95, zorder=1))
    for a, b, kind in exits_drawn(p):
        xs, ys, zs = zip((p.rect[a][0], p.rect[a][1], height(p, a) + 0.03), (p.rect[b][0], p.rect[b][1], height(p, b) + 0.03))
        if kind == 'line':
            ax.plot(xs, ys, zs, color=LINE_INK, linewidth=1.8, linestyle=(0, (4, 2)), zorder=6)
            ax.plot([xs[1]], [ys[1]], [zs[1]], marker='o', color=LINE_INK, markersize=4, linestyle='none', zorder=7)
        elif kind == 'stub':
            ax.plot(xs, ys, zs, color=STUB_INK, linewidth=1.4, linestyle=(0, (3, 2)), zorder=5)
        elif kind == 'stair':
            ax.plot(xs, ys, zs, color=STAIR_INK, linewidth=1.6, zorder=5)
        else:
            ax.plot(xs, ys, zs, color=FLAT_INK, linewidth=2.6, linestyle=(0, (1, 1.2)), zorder=5)
    for m in p.members:
        x, y = p.rect[m][:2]
        ax.text(x, y, height(p, m) + 0.08, str(number[m]), fontsize=7.5 if small else 6, color=INK, ha='center', va='center', zorder=9,
                bbox={'facecolor': SURFACE, 'edgecolor': 'none', 'alpha': 0.75, 'pad': 0.4 if small else 0.15, 'boxstyle': 'round'})
    for m in entered:
        x, y = p.rect[m][:2]
        ax.plot([x], [y], [height(p, m) + 0.55], marker='v', color=INK, markersize=7, linestyle='none', zorder=8)
    (x0, x1), (y0, y1) = bounds
    ax.set_xlim(x0, x1)
    ax.set_ylim(y0, y1)
    ax.set_zlim(low * STOREY_GAP - 0.4, high * STOREY_GAP + 1.4)
    ax.set_box_aspect((x1 - x0, y1 - y0, (high - low) * STOREY_GAP + 1.8), zoom=1.3 if small else 1.15)
    ax.view_init(elev=38, azim=-66)
    ax.set_zticks([s * STOREY_GAP for s in range(low, high + 1)])
    ax.set_zticklabels([str(s) for s in range(low, high + 1)], fontsize=6.5, color=MUTED)
    ax.set_xticks(range(int(x0) + 1, int(x1) + 1))
    ax.set_yticks(range(int(y0) + 1, int(y1) + 1))
    ax.tick_params(axis='x', labelsize=5.5, colors=MUTED, pad=-3)
    ax.tick_params(axis='y', labelsize=5.5, colors=MUTED, pad=-3)
    ax.set_xlabel('east (cells)', fontsize=7, color=MUTED, labelpad=-6)
    ax.set_ylabel('north (cells)', fontsize=7, color=MUTED, labelpad=-6)
    ax.set_zlabel('storey', fontsize=7, color=MUTED, labelpad=-8)
    for axis in (ax.xaxis, ax.yaxis, ax.zaxis):
        axis.set_pane_color((1, 1, 1, 0))
        axis._axinfo['grid']['color'] = (0, 0, 0, 0.06)


def draw_side(ax, p, number, bounds, storeys, entered):
    import matplotlib.pyplot as plt
    low, high = storeys
    ax.set_facecolor(SURFACE)
    lift = lambda m: p.point[m][2] + p.elevation.get(m, 0.0) / 4.6
    # Rooms one behind another on a storey share a bar: their numbers are stacked over it, the northmost on top.
    stacks = {}
    for m in sorted(p.members, key=lambda m: p.rect[m][1]):
        x, y, w, h = p.rect[m]
        ax.add_patch(plt.Rectangle((x - w / 2 + 0.04, lift(m) - 0.13), w - 0.08, 0.26, facecolor=shade(p.point[m][2], low, high),
                                   edgecolor='#44515e', linewidth=0.5, zorder=2))
        stacks.setdefault((round(x * 2) / 2, round(lift(m), 2)), []).append(m)
    for (x, s), rooms in stacks.items():
        ax.text(x, s + 0.17, ' '.join(str(number[m]) for m in rooms) if len(rooms) < 3 else '%d-%d' % (min(number[m] for m in rooms), max(number[m] for m in rooms))
                if max(number[m] for m in rooms) - min(number[m] for m in rooms) == len(rooms) - 1 else ','.join(str(number[m]) for m in rooms),
                fontsize=6.5, color=INK, ha='center', va='bottom', zorder=6,
                bbox={'facecolor': SURFACE, 'edgecolor': 'none', 'alpha': 0.7, 'pad': 0.3, 'boxstyle': 'round'})
    for a, b, kind in exits_drawn(p):
        xs, ys = (p.rect[a][0], p.rect[b][0]), (lift(a), lift(b))
        if xs[0] == xs[1] and ys[0] == ys[1]:
            continue        # one behind the other on one level: nothing to see from the side
        if kind == 'line':
            ax.annotate('', xy=(xs[1], ys[1]), xytext=(xs[0], ys[0]), zorder=5,
                        arrowprops={'arrowstyle': '->', 'color': LINE_INK, 'linewidth': 1.6, 'linestyle': (0, (4, 2)), 'shrinkA': 3, 'shrinkB': 3})
        elif kind == 'stub':
            ax.plot(xs, ys, color=STUB_INK, linewidth=1.4, linestyle=(0, (3, 2)), zorder=4)
        elif kind == 'stair':
            ax.plot(xs, ys, color=STAIR_INK, linewidth=1.5, zorder=4)
        else:
            ax.plot(xs, [ys[0] - 0.2, ys[1] - 0.2], color=FLAT_INK, linewidth=1.8, linestyle=(0, (1, 1.5)), zorder=4)
    for m in entered:
        ax.plot([p.rect[m][0]], [lift(m) + 0.42], marker='v', color=INK, markersize=7, linestyle='none', zorder=7)
    ax.set_xlim(*bounds[0])
    ax.set_ylim(low - 0.7, high + 0.9)
    ax.set_yticks(range(low, high + 1))
    ax.tick_params(labelsize=7, colors=MUTED)
    ax.grid(axis='y', color=(0, 0, 0, 0.08), linewidth=0.6)
    ax.set_xlabel('east (cells): the side section, seen from the south', fontsize=7.5, color=MUTED)
    ax.set_ylabel('storey', fontsize=7.5, color=MUTED)
    for side in ('top', 'right'):
        ax.spines[side].set_visible(False)
    for side in ('left', 'bottom'):
        ax.spines[side].set_color((0, 0, 0, 0.25))


def sheet(mm, keys, pair_of, dump, said, out, held=None):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    from matplotlib.lines import Line2D
    entry = dump['spaces'][said['space']]
    inside = (held or {}).get(said['space'], set())
    members = [int(r) for r in entry['rooms'] if int(r) not in inside]
    anchor = pp.front_anchor(entry)
    entrance = ps.entrance_of(mm, anchor, members)
    cells, fallbacks, _ = ps.client_layout(mm, members, entrance, entry.get('rule') == 'perch')
    today = ps.shape(mm, members, cells)
    pairs = {m: pair_of[keys[m]] for m in members if keys[m] in pair_of}
    label = 'PANDORA: placed by the 2015 map'
    if said.get('fixture'):
        placed = from_fixture(mm, keys, members, os.path.join(ROOT, said['fixture']))
    elif said.get('pandora') == 'verbatim':
        placed = ps.placement_of(mm, members, pairs, entrance, 'verbatim', None)
        label = "PANDORA AS IT DRAWS THEM: the 2015 map's own coordinates"
    else:
        placed = ps.placement_of(mm, members, pairs, entrance, 'beside', 'none')
    number = numbered(today, mm)
    ways_in = ps.ways_in(mm, members)
    entered = sorted({b for a, d, b in ways_in})
    panels = [(today, "TODAY: the client's own layout of MMapper's rooms"), (placed, label)]
    # Each half in its own frame: a frame's origin is free, so the two are drawn to the same scale, not the same cells.
    spans = []
    for p, _ in panels:
        xs = [v for m in p.members for v in (p.rect[m][0] - p.rect[m][2] / 2, p.rect[m][0] + p.rect[m][2] / 2)]
        ys = [v for m in p.members for v in (p.rect[m][1] - p.rect[m][3] / 2, p.rect[m][1] + p.rect[m][3] / 2)]
        ss = [p.point[m][2] for m in p.members]
        spans.append((min(xs), max(xs), min(ys), max(ys), min(ss), max(ss) + (1 if any(p.elevation.get(m, 0) > 0.01 and p.point[m][2] == max(ss) for m in p.members) else 0)))
    wide = max(s[1] - s[0] for s in spans) + 1.2
    deep = max(s[3] - s[2] for s in spans) + 1.2
    tall = max(s[5] - s[4] for s in spans)
    names = ['%d %s%s' % (number[m], mm[m]['name'], '' if m in pairs and pairs[m].get('conf') == 'high' else ' (no sure Pandora room: derived from a neighbour)')
             for m in sorted(members, key=lambda m: number[m])]
    columns = 3 if len(names) > 14 else 2
    per = -(-len(names) // columns)
    key_height = 0.17 * per + 1.25
    fig = plt.figure(figsize=(13.6, 9.6 + key_height), dpi=140, facecolor=SURFACE)
    total = 9.6 + key_height
    top = 1 - 1.5 / total
    grid = fig.add_gridspec(2, 2, left=0.04, right=0.985, top=top - 0.75 / total, bottom=(key_height + 1.05) / total, height_ratios=[1.75, 1.0], hspace=0.16, wspace=0.08)
    for column, ((p, label), span) in enumerate(zip(panels, spans)):
        cx, cy = (span[0] + span[1]) / 2, (span[2] + span[3]) / 2
        bounds = ((cx - wide / 2, cx + wide / 2), (cy - deep / 2, cy + deep / 2))
        storeys = (span[5] - tall, span[5])
        ax = fig.add_subplot(grid[0, column], projection='3d', facecolor=SURFACE)
        draw_above(ax, p, number, bounds, storeys, entered)
        fig.text(0.04 + column * 0.485, top - 0.02 / total, summary(p, label), fontsize=8.6, color=INK, ha='left', va='top', linespacing=1.4,
                 weight='bold' if False else 'normal')
        ax = fig.add_subplot(grid[1, column])
        draw_side(ax, p, number, bounds, storeys, entered)
    fig.text(0.012, 1 - 0.3 / total, said['title'], fontsize=14 if len(said['title']) <= 96 else 11.5, color=INK, ha='left', va='top', weight='bold')
    fig.text(0.012, 1 - 0.66 / total, '\n'.join(textwrap.wrap('%s.  %s' % (said['verdict'], said['why']), 150)),
             fontsize=9.5, color=INK, ha='left', va='top', linespacing=1.35)
    way_words = '; '.join('%s %s into %d %s' % (mm[a]['name'], 'leads ' + pp.SIDE.get(d, d) if not d.startswith('<') else 'is reached ' + pp.SIDE.get(d[1:], d[1:]) + ' out of', number[b], mm[b]['name'])
                          for a, d, b in ways_in).replace(' out of into ', ' from ')
    fig.text(0.012, 0.62 / total, '\n'.join(textwrap.wrap(
        'A SCHEMATIC drawn in Python from the client\'s room list and the placer\'s result, not the game\'s picture (TODAY is the client\'s layout rule '
        'ported to Python). Upper row: from above, looking north; a slab is a room, light = the top storey, dark = the deepest; storeys are drawn %.1f '
        'cells apart so the stack reads. Lower row: the same seen from the south. Ways in: %s.' % (STOREY_GAP, way_words), 190)),
        fontsize=7.6, color=MUTED, ha='left', va='top')
    handles = [Line2D([0], [0], color=STAIR_INK, linewidth=1.6, label='a way up or down that is a stair'),
               Line2D([0], [0], color=FLAT_INK, linewidth=1.8, linestyle=(0, (1, 1.5)), label='a way up or down laid flat: both rooms on one level, no stair'),
               Line2D([0], [0], color=LINE_INK, linewidth=1.8, linestyle=(0, (4, 2)), marker='o', markersize=4, label='a level exit whose rooms do not touch (a line with the setting ticked)'),
               Line2D([0], [0], color=STUB_INK, linewidth=1.4, linestyle=(0, (3, 2)), label='a way to a far storey: a stair or doorway and its words'),
               Line2D([0], [0], color=INK, marker='v', markersize=7, linestyle='none', label='a room a way in enters')]
    fig.legend(handles=handles, loc='lower left', bbox_to_anchor=(0.008, (key_height + 0.1) / total), ncol=3, fontsize=7.6, frameon=False, labelcolor=INK)
    for column in range(columns):
        fig.text(0.012 + column * (0.98 / columns), (key_height + 0.02) / total, '\n'.join(names[column * per:(column + 1) * per]),
                 fontsize=7.6, color=INK, ha='left', va='top', linespacing=1.35)
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, said['file'])
    fig.savefig(path, facecolor=SURFACE)
    plt.close(fig)
    return path


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--match', default=os.path.join(ROOT, 'data/world/pandora_match.json'))
    ap.add_argument('--areas', default=os.path.join(ROOT, 'data/world/pandora_areas.json'))
    ap.add_argument('--spaces', required=True, help="the client's own list (tools/spaces.gd rooms)")
    ap.add_argument('--sheet', required=True, help='the sheets to draw, a JSON list')
    ap.add_argument('--out', required=True)
    ap.add_argument('--found', default=os.path.join(ROOT, 'data/overlays/found.json'),
                    help="the found layer: which rooms of a space a smaller space inside it holds")
    a = ap.parse_args(argv)
    match, configs, mm, keys = pp.load(a)
    with open(a.spaces, encoding='utf-8') as handle:
        dump = json.load(handle)
    held = {}
    if a.found and os.path.exists(a.found):
        with open(a.found, encoding='utf-8') as handle:
            held = ps.held_rooms(json.load(handle), keys)
    with open(a.sheet, encoding='utf-8') as handle:
        sheets = json.load(handle)
    for said in sheets:
        print(sheet(mm, keys, match['rooms'], dump, said, a.out, held))
    return 0


if __name__ == '__main__':
    sys.exit(main())
