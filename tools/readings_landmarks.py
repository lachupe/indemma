#!/usr/bin/env python3
"""The readings' views as landmark candidates, for the person who fits data/landmarks.json (TODO Y.14;
docs/readings-proposals/the-rest.md, views). Data only: nothing in the game reads the output.

From the quoted (`stated`, `implied`) rows `["view", direction, what, basis, quote]` of the stored readings
(data/world/readings), the views that NAME a place (a capitalised name: "the Misty Mountains", "Weathertop", "the
Gulf of Lhun"; "a dark forest" or "hills" are left out) are grouped by name. For each name: how many rooms see it, from
which areas, the commonest directions, two quotes, and where it lies by the rooms' sight lines: each viewing room
(MMapper's x, y) looks along its compass direction, and the point nearest to all those rays (least squares) is the
estimate, with the mean distance from the rays as its spread. A direction of `far`, `up`, `down` or none gives no ray.
Each name is matched against data/landmarks.json's ids and names: known landmarks are listed as such, the rest are
candidates.

Writes <storage>/readings-proposals/landmark-candidates.json (every name) and landmark-candidates.md (the candidates
seen from at least MIN_ROOMS rooms, by rooms).

  python3 tools/readings_landmarks.py [--map=$MUME_MAP] [--out-dir=<storage>/readings-proposals]
"""
import argparse
import collections
import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402

LANDMARKS = os.path.join(rr.ROOT, 'data', 'landmarks.json')
from bake.shared import paths as store_paths  # noqa: E402

OUT_DIR = store_paths.readings_proposals()
QUOTED = ('stated', 'implied')
MIN_ROOMS = 3
# MMapper's grid: x grows east, y grows north.
BEARINGS = {'north': (0, 1), 'south': (0, -1), 'east': (1, 0), 'west': (-1, 0), 'northeast': (1, 1),
            'northwest': (-1, 1), 'southeast': (1, -1), 'southwest': (-1, -1)}
ARTICLES = re.compile(r'^(?:the|a|an)\s+')


def named(what):
    """The place's name, normalised (lower case, no leading article), or '' when the view names no place."""
    text = str(what).strip()
    if not re.search(r'(?:^|\s)(?:the\s+)?[A-Z][a-z]', text):
        return ''
    words = text.split()
    # A capital at the start alone ("A long valley") is not a name: a capital must follow the first word too.
    if not any(w[:1].isupper() for w in words[1:]) and not (words and words[0][:1].isupper()
                                                           and not ARTICLES.match(text.lower())):
        return ''
    return ARTICLES.sub('', text.lower()).strip(' .,;')


def bearing(direction):
    d = str(direction).lower().replace('-', '').replace(' ', '')
    v = BEARINGS.get(d)
    if v is None:
        return None
    n = math.hypot(*v)
    return (v[0] / n, v[1] / n)


def nearest_point(rays):
    """The least-squares point nearest to the rays [(x, y, dx, dy)] and the mean distance from them, or None."""
    if len(rays) < 2:
        return None
    a11 = a12 = a22 = b1 = b2 = 0.0
    for x, y, dx, dy in rays:
        # Projection onto the ray's normal: (I - d d^T).
        m11, m12, m22 = 1 - dx * dx, -dx * dy, 1 - dy * dy
        a11 += m11; a12 += m12; a22 += m22
        b1 += m11 * x + m12 * y; b2 += m12 * x + m22 * y
    det = a11 * a22 - a12 * a12
    if abs(det) < 1e-6:
        return None
    px, py = (a22 * b1 - a12 * b2) / det, (a11 * b2 - a12 * b1) / det
    spread = sum(abs((px - x) * dy - (py - y) * dx) for x, y, dx, dy in rays) / len(rays)
    return round(px, 1), round(py, 1), round(spread, 1)


def known_names(path):
    data = json.load(open(path, encoding='utf-8'))
    out = {}
    for mark in data.get('landmarks', []):
        for name in [mark.get('id', ''), mark.get('name', '')] + re.findall(r'\(([^)]*)\)', mark.get('name', '')):
            key = ARTICLES.sub('', str(name).lower().replace('_', ' ')).strip()
            key = re.sub(r'\s*\(.*\)', '', key)
            if key:
                out[key] = mark.get('id', '')
    return out


def collect(mm, index, readings, known):
    seen = collections.defaultdict(lambda: {'rooms': set(), 'areas': collections.Counter(), 'directions':
                                            collections.Counter(), 'quotes': [], 'rays': []})
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[0] == 'view' and row[3] in QUOTED):
                continue
            name = named(row[2])
            if not name:
                continue
            entry = seen[name]
            if i in entry['rooms']:
                continue
            entry['rooms'].add(i)
            entry['areas'][rr.area_of(mm, i) or '(none)'] += 1
            entry['directions'][str(row[1])] += 1
            if len(entry['quotes']) < 2:
                entry['quotes'].append('%s: "%s"' % (mm[i]['name'], row[4] if len(row) > 4 else ''))
            b = bearing(row[1])
            if b is not None:
                at = mm[i].get('at') or [0, 0, 0]
                entry['rays'].append((float(at[0]), float(at[1]), b[0], b[1]))
    out = []
    for name, e in seen.items():
        guess = nearest_point(e['rays'])
        # A part of a known landmark ("the peaks of Ered Luin") is that landmark; a way named after one ("the road
        # to Fornost") is not.
        way = re.search(r'\b(?:road|trail|path|way|lane|bridge)\b', name)
        match = known.get(name) or ('' if way else next((v for k, v in known.items() if k and (k in name or name in k)), ''))
        out.append({'name': name, 'rooms': len(e['rooms']), 'known': match,
                    'areas': dict(e['areas'].most_common(4)), 'directions': dict(e['directions'].most_common(3)),
                    'estimate': {'x': guess[0], 'y': guess[1], 'spread': guess[2]} if guess else None,
                    'quotes': e['quotes']})
    out.sort(key=lambda c: (-c['rooms'], c['name']))
    return out


def markdown(candidates):
    lines = ['# Landmark candidates from the room readings (TODO Y.14, generated)', '',
             'Generated by tools/readings_landmarks.py from the readings\' quoted views that name a place. "Known" '
             'names a data/landmarks.json landmark the name matches; the rest are candidates for a person to fit. '
             'The estimate is MMapper (x, y), the point nearest to the viewing rooms\' sight lines, with the mean '
             'distance from them as its spread: a hint, not a position. Seen from at least %d rooms.' % MIN_ROOMS, '',
             '| Name | Rooms | Known | Areas | Looking | Estimate (x, y; spread) | A quote |',
             '| --- | ---: | --- | --- | --- | --- | --- |']
    for c in candidates:
        if c['rooms'] < MIN_ROOMS:
            continue
        est = c['estimate']
        lines.append('| %s | %d | %s | %s | %s | %s | %s |' % (
            c['name'], c['rooms'], c['known'] or '', ', '.join('%s %d' % kv for kv in c['areas'].items()),
            ', '.join('%s %d' % kv for kv in c['directions'].items()),
            '%s, %s; %s' % (est['x'], est['y'], est['spread']) if est else '',
            c['quotes'][0].replace('|', '/') if c['quotes'] else ''))
    return '\n'.join(lines) + '\n'


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out-dir', default=OUT_DIR)
    a = ap.parse_args()
    os.makedirs(a.out_dir, exist_ok=True)
    mm = rr.load(a.map)
    _, index = rr.by_key(mm)
    candidates = collect(mm, index, rr.stored_readings([a.readings]), known_names(LANDMARKS))
    with open(os.path.join(a.out_dir, 'landmark-candidates.json'), 'w', encoding='utf-8') as f:
        json.dump(candidates, f, ensure_ascii=False, indent=1)
        f.write('\n')
    with open(os.path.join(a.out_dir, 'landmark-candidates.md'), 'w', encoding='utf-8') as f:
        f.write(markdown(candidates))
    listed = [c for c in candidates if c['rooms'] >= MIN_ROOMS]
    print('%d named views, %d seen from %d+ rooms (%d known landmarks, %d candidates)'
          % (len(candidates), len(listed), MIN_ROOMS, sum(1 for c in listed if c['known']),
             sum(1 for c in listed if not c['known'])))


if __name__ == '__main__':
    main()
