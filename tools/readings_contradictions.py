#!/usr/bin/env python3
"""The contradictions report of the group reading gr-1 (FEAT.563 step 2): what the rooms' own words say about heights
and walls, against today's resolved layout and the land's solved heights.

  python3 tools/readings_contradictions.py --layout=LAYOUT.json --land=landform_groups.json --out=REPORT.md
      LAYOUT.json: tools/space_dump.gd --all; landform_groups.json: bake/surface/land_compile.py's objects (its h_rel)

A height relation (above, below; confidence 0.7 or more) is judged where both rooms are drawn in one frame: by storey
when the storeys differ, else outdoors by the solved heights. `reversed` is the drawn order against the words; `flat` is
outdoors within FLAT_M of each other. A wall_between pair is listed when the map joins the two rooms by an open exit.
The reader's own `contradictions` rows are listed as written.
"""
import argparse
import collections
import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402

GROUPS = os.path.join(rr.ROOT, 'data', 'world', 'readings', 'groups', 'groups.jsonl.gz')
CONF = 0.7
FLAT_M = 0.5
REVERSED_M = 1.0


def place_of(frames, mm, a, b):
    for i in (a, b):
        if frames.get(i):
            return frames[i]
    return mm[a]['area'] or 'no area'


def height_rows(groups, mm, index, layout, h_rel):
    rows, counts = {}, collections.Counter()
    for group in groups:
        for rel in group['relations']:
            if rel.get('rel') not in ('above', 'below') or (rel.get('conf') or 0) < CONF:
                continue
            high, low = (rel['a'], rel['b']) if rel['rel'] == 'above' else (rel['b'], rel['a'])
            hi, lo = index.get(high), index.get(low)
            if hi is None or lo is None or str(hi) not in layout or str(lo) not in layout or (hi, lo) in rows:
                counts['not drawn'] += hi is None or lo is None or str(hi) not in layout or str(lo) not in layout
                continue
            first, second = layout[str(hi)], layout[str(lo)]
            if first[0] != second[0]:
                counts['two frames'] += 1
                continue
            verdict, how = 'agrees', ''
            if first[3] != second[3]:
                if first[3] < second[3]:
                    verdict, how = 'reversed', 'storey %d under storey %d' % (first[3], second[3])
            elif not first[0] and str(hi) in h_rel and str(lo) in h_rel:
                gap = h_rel[str(hi)] - h_rel[str(lo)]
                if gap <= -REVERSED_M:
                    verdict, how = 'reversed', 'solved %.1f m lower' % -gap
                elif abs(gap) < FLAT_M:
                    verdict, how = 'flat', 'solved within %.1f m' % abs(gap)
            else:
                verdict = 'one storey'
            counts[verdict] += 1
            if verdict in ('reversed', 'flat'):
                rows[(hi, lo)] = {'verdict': verdict, 'how': how, 'high': hi, 'low': lo, 'quote': rel.get('quote'),
                                  'size': rel.get('size'), 'conf': rel.get('conf'), 'group': group['id'],
                                  'place': place_of({hi: first[0], lo: second[0]}, mm, hi, lo)}
    return list(rows.values()), counts


def wall_rows(groups, mm, index):
    rows = []
    for group in groups:
        for rel in group['relations']:
            if rel.get('rel') != 'wall_between' or (rel.get('conf') or 0) < CONF:
                continue
            a, b = index.get(rel['a']), index.get(rel['b'])
            if a is None or b is None:
                continue
            ways = [d for d, targets in mm[a]['exs'].items() if b in targets and d not in mm[a]['door']]
            if ways:
                rows.append({'a': a, 'b': b, 'ways': ways, 'quote': rel.get('quote'), 'group': group['id'],
                             'place': mm[a]['area'] or 'no area'})
    return rows


def label(mm, keys, i):
    return '%s (%s)' % (mm[i]['name'], keys[i])


def report(groups, mm, keys, index, layout, h_rel):
    heights, counts = height_rows(groups, mm, index, layout, h_rel)
    walls = wall_rows(groups, mm, index)
    stated = [(group['id'], row) for group in groups for row in group.get('contradictions') or []]
    lines = ['# gr-1 against the layout: contradictions', '',
             'Height relations judged: %s.' % ', '.join('%s %d' % item for item in sorted(counts.items())), '',
             '%d reversed, %d flat, %d wall pairs joined by an open exit, %d contradictions the reader named itself.'
             % (sum(r['verdict'] == 'reversed' for r in heights), sum(r['verdict'] == 'flat' for r in heights), len(walls),
                len(stated)), '']
    for verdict, title in (('reversed', 'Drawn the other way round'), ('flat', 'Drawn level where the words say above')):
        by_place = collections.defaultdict(list)
        for row in heights:
            if row['verdict'] == verdict:
                by_place[row['place']].append(row)
        lines += ['## %s' % title, '']
        for place, rows in sorted(by_place.items(), key=lambda item: (-len(item[1]), item[0])):
            lines.append('### %s (%d)' % (place, len(rows)))
            lines.append('')
            for row in sorted(rows, key=lambda r: (-r['conf'], r['high'])):
                size = ', %s' % row['size'] if row['size'] else ''
                lines.append('- %s above %s%s: "%s" — %s (conf %s, %s)' % (
                    label(mm, keys, row['high']), label(mm, keys, row['low']), size, row['quote'], row['how'], row['conf'], row['group']))
            lines.append('')
    lines += ['## A wall in the words, an open exit on the map', '']
    for row in sorted(walls, key=lambda r: (r['place'], r['a'])):
        lines.append('- %s | %s, exit %s: "%s" (%s; %s)' % (label(mm, keys, row['a']), label(mm, keys, row['b']),
                                                           '/'.join(row['ways']), row['quote'], row['place'], row['group']))
    lines += ['', '## Named by the reader', '']
    for gid, row in stated:
        rooms = ', '.join(label(mm, keys, index[key]) for key in row.get('rooms') or [] if key in index)
        lines.append('- %s: %s (%s)' % (rooms or 'no room', row.get('what'), gid))
    return '\n'.join(lines) + '\n', heights, walls, stated


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--layout', required=True)
    p.add_argument('--land', required=True)
    p.add_argument('--groups', default=GROUPS)
    p.add_argument('--map', default=store_paths.map_path())
    p.add_argument('--out', required=True)
    a = p.parse_args(argv)
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    with gzip.open(a.groups, 'rt', encoding='utf-8') as lines:
        groups = [json.loads(line) for line in lines]
    with open(a.layout, encoding='utf-8') as f:
        layout = json.load(f)['rooms']
    with open(a.land, encoding='utf-8') as f:
        h_rel = json.load(f)['h_rel']
    text, heights, walls, stated = report(groups, mm, keys, index, layout, h_rel)
    with open(a.out, 'w', encoding='utf-8') as f:
        f.write(text)
    print('%d height rows, %d wall pairs, %d named; %s' % (len(heights), len(walls), len(stated), a.out))
    return 0


if __name__ == '__main__':
    sys.exit(main())
