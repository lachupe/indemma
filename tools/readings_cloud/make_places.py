#!/usr/bin/env python3
"""The work list of the cloud place readings (TASK.md in data/world/readings/cloud/), and where a run stands in it.

    python3 tools/readings_cloud/make_places.py            writes places.tsv in data/world/readings/cloud/ (40 s)
    python3 tools/readings_cloud/make_places.py --next     the first place of places.tsv not read yet
    python3 tools/readings_cloud/make_places.py --next=5   the first five
    python3 tools/readings_cloud/make_places.py --next --tier=W   the next of one tier
    python3 tools/readings_cloud/make_places.py --state    how many of each tier are read

The map is --map=, else store_paths.map_path(). No Godot: the spaces are data/overlays/found.json's, the sizes are what
tools/place_reading.py's `plan` counts.

What is read. A place is read when a reading of its space is stored in data/world/readings/places/ in ANY of three
places: the working tree, origin/main, origin/cloud/place-readings (the two refs as last fetched, read with `git
ls-tree`; a ref that is not there is skipped). So a session that starts from main does not read again what the cloud
branch already holds, and the other way round. `git fetch origin` first.

The list is stable. Written again, it keeps every place it listed before, read or not, with its number: only a place
read before the list existed is left out. (The first run read tiers A, B and C by these numbers; PROGRESS.md names
them.)

The order (the `tier` column), and inside a tier the areas of the ledger's hand-work queue first
(docs/tasks/layout-ledger/LEDGER.md, "The hand-work queue"), then the areas with the most unread places, and inside an
area the small places before the large:
  A  a way up or down between its own rooms, at most ONE_PASS rooms: the ways a reading can lay along the ground
  B  as A, more than ONE_PASS rooms and fewer than LARGE: the four that the first run read in parts of thirty rooms
  C  two rooms or more, no way up or down inside: a reading gives skies and stone, no layout
  W  LARGE rooms or more: read WHOLE and written in sittings (TASK.md, "A large place"). The trial first (TRIAL, the
     Troll Warrens), then the places with the most ways up or down inside, since those ways are what a reading lays
     along the ground; among equals the smaller first
  X  Moria alone (MORIA): not this task (TASK.md, "Moria")
Single rooms are left out: there is nothing to arrange (the design, section 8).
"""
import argparse
import collections
import csv
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
import place_reading as pr  # noqa: E402

TSV = os.path.join(ROOT, 'data', 'world', 'readings', 'cloud', 'place-readings', 'places.tsv')
ONE_PASS = 60
LARGE = 88
TRIAL = 'patch:mume:5398320'        # the Troll Warrens: 160 rooms, 53 ways: large enough to need sittings, small enough to check by hand
import space_ids  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import found_layer  # noqa: E402
MORIA = space_ids.rekeyed('patch:mume:1399634')    # its id before FEAT.83's rekey
REFS = ('origin/main', 'origin/cloud/place-readings')
# The areas of the ledger's hand-work queue, in the queue's order (its pieces 1 to 20), then the two the ledger
# names for the reading job itself (B.6 (7)).
QUEUE = ['the Barrow-downs', 'the Old Forest', 'Moria', 'the Ettenmoors', 'the Misty Mountains', 'the Old Forest Road',
         '(none)', 'the Old East Road', 'Dunland', 'the Shire', 'Fornost', 'Rivendell', 'Valinor', 'Dol Guldur',
         'Tharbad', 'Emyn-nu-Fuin', 'the Trollshaws', 'the Lhun Valley', 'the Northern Anduin Vale',
         'the Road to Grey Havens', 'the Grey Havens', 'the Road to Tharbad']
TIERS = 'ABCWX'
COLUMNS = ['order', 'tier', 'space', 'place', 'name', 'area', 'rooms', 'ways_inside', 'characters', 'tokens_in', 'why']


def read_spaces(rows=()):
    """The spaces with a stored reading: the working tree's, and for the list's rows those of REFS too."""
    done = {rec['space'] for _, rec in pr.stored_places()}
    by_place = {r['place']: r['space'] for r in rows}
    for ref in REFS:
        got = subprocess.run(['git', '-C', ROOT, 'ls-tree', '-r', '--name-only', ref, 'data/world/readings/places/'],
                             capture_output=True, text=True)
        if got.returncode:
            continue
        for path in got.stdout.split():
            name = os.path.basename(path)
            if name.endswith('.json') and name[:-5] in by_place:
                done.add(by_place[name[:-5]])
    return done


def place_name(name, space):
    """A place's name: its space's name and number (mine-entrance-6255226 is cave:mume:6255226)."""
    return '%s-%s' % (re.sub(r'[^a-z0-9]+', '-', name.lower()).strip('-'), space.rsplit(':', 1)[1])


def build(map_path):
    a = argparse.Namespace(map=map_path, found=found_layer.PATH,
                           match=os.path.join(ROOT, 'data', 'world', 'pandora_match.json'))
    mm, keys, index, found, match = pr.loaded(a)
    stored = pr.stored_of(pr.READINGS)
    head = len(pr.prompt_text())
    before = {r['space'] for r in listed()} if os.path.exists(TSV) else set()
    done = {rec['space'] for _, rec in pr.stored_places()} - before
    up, down = pr.rr.DIRS['up'], pr.rr.DIRS['down']
    rows = []
    for space in sorted(found['bake']['spaces']):
        try:
            members = pr.space_rooms(found, space, index)
        except SystemExit:
            continue
        if len(members) < 2 or space in done:
            continue
        inside = set(members)
        ways = sum(1 for i in members for d in (up, down) for t in mm[i]['exs'].get(d, []) if t in inside)
        areas = collections.Counter((mm[i].get('area') or '(none)') for i in members)
        data = pr.bundle(mm, keys, index, found, match, stored, space)
        cards = sum(len(card) for _, card in pr.cards_of(data, os.path.join(pr.READINGS, 'lore')))
        chars = len(json.dumps(data, ensure_ascii=False, indent=1)) + cards + head
        name = found['spaces'][space].get('name', '')
        rooms = len(members)
        tier = 'X' if space == MORIA else ('W' if rooms >= LARGE else ('C' if not ways else ('B' if rooms > ONE_PASS else 'A')))
        rows.append({'tier': tier, 'space': space, 'place': place_name(name, space), 'name': name,
                     'area': areas.most_common(1)[0][0], 'rooms': rooms, 'ways_inside': ways, 'characters': chars,
                     'tokens_in': pr.tokens(chars)})
    for tier in TIERS:
        count = collections.Counter(r['area'] for r in rows if r['tier'] == tier)
        rank = {area: n for n, area in enumerate(QUEUE)}
        for area, _ in count.most_common():
            rank.setdefault(area, len(rank))
        for r in rows:
            if r['tier'] != tier:
                continue
            r['rank'] = rank[r['area']]
            queued = r['area'] in QUEUE
            r['why'] = {
                'A': 'a way up or down inside; %s; one pass' % ("the hand-work queue's area %d" % (r['rank'] + 1) if queued else 'not a queue area'),
                'B': 'a way up or down inside; over %d rooms: read in parts of thirty by the first run' % ONE_PASS,
                'C': 'no way up or down inside: skies and stone only',
                'W': 'read whole, written in sittings; %s' % ('the trial of the method: stop and report after it' if r['space'] == TRIAL
                                                               else '%d ways up or down inside' % r['ways_inside']),
                'X': 'not this task: a skeleton pass, parts by connection with overlap, a joining pass, later'}[tier]
            if tier == 'W':
                r['rank'] = (0, 0) if r['space'] == TRIAL else (1, -r['ways_inside'])
    rows.sort(key=lambda r: (TIERS.index(r['tier']), r['rank'], r['rooms'], r['space']))
    for n, r in enumerate(rows, 1):
        r['order'] = n
    return rows


def listed():
    with open(TSV, encoding='utf-8', newline='') as handle:
        return list(csv.DictReader(handle, delimiter='\t'))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--next', nargs='?', const=1, type=int)
    ap.add_argument('--state', action='store_true')
    ap.add_argument('--tier', default='', help='--next: of this tier only')
    a = ap.parse_args()
    if a.next or a.state:
        rows = listed()
        done = read_spaces(rows)
        if a.state:
            for tier in TIERS:
                of = [r for r in rows if r['tier'] == tier]
                left = [r for r in of if r['space'] not in done]
                print('tier %s: %d of %d read; %d left, about %d tokens in' % (
                    tier, len(of) - len(left), len(of), len(left), sum(int(r['tokens_in']) for r in left)))
            return 0
        left = [r for r in rows if r['space'] not in done and r['tier'] != 'X' and a.tier in ('', r['tier'])][:a.next or 1]
        for r in left:
            print('\t'.join(r[c] for c in ('order', 'tier', 'space', 'place', 'rooms', 'tokens_in')))
        if not left:
            print('nothing left: every place but Moria is read' if not a.tier else 'nothing left in tier %s' % a.tier)
        return 0
    if not a.map:
        ap.error('--map, or a map in the store')
    rows = build(a.map)
    with open(TSV, 'w', encoding='utf-8', newline='') as handle:
        out = csv.DictWriter(handle, COLUMNS, delimiter='\t', extrasaction='ignore', lineterminator='\n')
        out.writeheader()
        out.writerows(rows)
    for tier in TIERS:
        of = [r for r in rows if r['tier'] == tier]
        print('tier %s: %d places, %d rooms, about %d tokens in' % (
            tier, len(of), sum(r['rooms'] for r in of), sum(r['tokens_in'] for r in of)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
