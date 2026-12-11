#!/usr/bin/env python3
"""The hand-back table of the cloud place readings (TASK.md in data/world/readings/cloud/): one row for every place of places.tsv
that has a stored reading, and where the reading and today's layout pull apart, as far as that can be said without
Godot.

    python3 tools/readings_cloud/summary_places.py [--all] [--out=FILE | --out=-]   (default <storage>/reports/readings-cloud/place-readings-SUMMARY.md; - is stdout)

--all takes every stored reading, the earlier runs' too. The map is --map=, else store_paths.map_path().

What "today" is here, and what it is not. The game's own layout of a place (each room's storey and sky as drawn) comes
from tools/place_reading_today.gd, a headless Godot; this script does not run it. It compares with what is in git:
  skies    the reading's rooms under the sky / under rock / under a roof against the counts the found layer holds for
           the space (data/overlays/found.json, `spaces.<id>.skies`: what the client's rules found);
  storeys  how many levels the reading gives against how many levels MMapper's sheet draws the rooms on;
  ways     the ways up or down inside that the reading says run ALONG the ground or are a fall: the client stacks
           every way up or down unless a layer says otherwise, so each is a difference to look at.
A row marked in one of the three is a place for the desktop to dump and look at, not a finding.
"""
import argparse
import collections
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
import place_reading as pr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--out', default=os.path.join(store_paths.reports('readings-cloud', create=False), 'place-readings-SUMMARY.md'))
    a = ap.parse_args()
    if not a.map:
        ap.error('--map, or a map in the store')
    with open(os.path.join(ROOT, 'data', 'world', 'readings', 'cloud', 'place-readings', 'places.tsv'), encoding='utf-8', newline='') as handle:
        order = {r['space']: int(r['order']) for r in csv.DictReader(handle, delimiter='\t')}
    with open(os.path.join(ROOT, 'data', 'overlays', 'found.json'), encoding='utf-8') as handle:
        found = json.load(handle)
    mm = pr.rr.load(a.map)
    _, index = pr.rr.by_key(mm)
    rows, totals = [], collections.Counter()
    for name, rec in pr.stored_places():
        if not a.all and rec['space'] not in order:
            continue
        said = collections.Counter(pr.SKY[r['setting']] for r in rec['rooms'])
        today = found['spaces'].get(rec['space'], {}).get('skies') or {}
        skies = ', '.join('%s %d (found %d)' % (s, said[s], today.get(s, 0)) for s in ('open', 'underground', 'roofed')
                          if said[s] != today.get(s, 0)) if today else 'the found layer has no count'
        levels = len({r['level'] for r in rec['rooms']})
        sheet = len({mm[index[r['key']]]['at'][2] for r in rec['rooms'] if r['key'] in index})
        runs = collections.Counter(w['run'] for w in rec['ways'] if w['exit'] in ('up', 'down'))
        ways = ', '.join('%d %s' % (runs[k], k) for k in ('along', 'fall') if runs[k])
        totals['places'] += 1
        totals['rooms'] += len(rec['rooms'])
        totals['doubts'] += len(rec.get('doubts', []))
        totals['skies'] += bool(today and skies)
        totals['storeys'] += levels != sheet
        totals['ways'] += bool(ways)
        rows.append((order.get(rec['space'], 0), '| %s | %s | %d | %s | %d | %s | %s | %s |' % (
            name, rec['space'], len(rec['rooms']), rec['levels'].get('arrangement', ''), len(rec.get('doubts', [])),
            skies or '-', '%d read, %d on the sheet' % (levels, sheet) if levels != sheet else '-', ways or '-')))
    lines = ['%d places read, %d rooms, %d doubts; the reading differs from what is in git in skies for %d places, in '
             'storeys for %d, in ways for %d.' % (totals['places'], totals['rooms'], totals['doubts'], totals['skies'],
                                                 totals['storeys'], totals['ways']), '',
             '| Place | Space | Rooms | Arrangement | Doubts | Skies: reading (found) | Storeys | Ways not straight over |',
             '|---|---|---:|---|---:|---|---|---|'] + [text for _, text in sorted(rows)]
    text = '\n'.join(lines) + '\n'
    if a.out != '-':
        os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
        with open(a.out, 'w', encoding='utf-8') as handle:
            handle.write(text)
        print(lines[0])
    else:
        sys.stdout.write(text)
    return 0


if __name__ == '__main__':
    sys.exit(main())
