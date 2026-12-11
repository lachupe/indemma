#!/usr/bin/env python3
"""Shared loading for the readings dry runs (docs/current/map-knowledge.md, "The generated layers"): tools/readings_dryrun_<consumer>.py.

Each dry run reads the stored room readings (data/world/readings), the map (MMapper's XML) and, where it compares with
today's rules, the proofreading's joined rule comparison (<store>/readings-runs/proofreading/final/joined.jsonl). It lists
what its consumer would change in ONE area and writes the table under <storage>/readings-proposals/ (or --out-dir). It
never writes data/, the overlays or the readings.

Loading takes about two seconds (the map's XML and 44 gzip files).
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.inputs import room_reading as rr  # noqa: E402
import readings_stats as rs  # noqa: E402

from bake.shared import paths as store_paths  # noqa: E402

OUT_DIR = store_paths.readings_proposals()
JOINED = os.path.join(store_paths.readings_runs(), 'proofreading', 'final', 'joined.jsonl')
ZONE = os.path.join(store_paths.readings_runs(), 'proofreading', 'final', 'zone-all.json')
DISAGREEMENTS = os.path.join(store_paths.reports('proofreading', create=False), 'disagreements.md')   # tools/proofreading_rules.py --doc
QUOTED = ('stated', 'implied')


def args(doc, area):
    ap = argparse.ArgumentParser(description=doc.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--area', default=area, help='an area slug as the readings name it (shire, trollshaws, ...)')
    ap.add_argument('--out-dir', default=OUT_DIR)
    return ap


class World:
    """The map, the readings by MMapper room id, each room's area slug and its neighbours."""

    def __init__(self, a):
        self.mm = rr.load(a.map)
        self.keys, self.index = rr.by_key(self.mm)
        store = rr.stored_readings([a.readings])
        self.read = {self.index[k]: r for k, r in store.items() if k in self.index}
        self.area = {i: rr.slug(rr.area_of(self.mm, i)) for i in self.read}
        self.near = rr.neighbours(self.mm)
        self.slug = a.area

    def rooms(self, slug=None):
        slug = slug or self.slug
        return sorted(i for i in self.read if self.area[i] == slug)

    def rows(self, i):
        return list(rs.rows_of(self.read[i]))

    def features(self, i, group, name=None):
        """The feature rows of one group (and name): [group, name, value, basis, evidence...]."""
        out = []
        for row in self.read[i].get('features') or []:
            if rr.is_row(row) and row[0] == group and (name is None or row[1] == name):
                out.append(row)
        return out

    def verdict(self, i, name):
        f = (self.read[i].get('verdicts') or {}).get(name)
        return f if rr.is_feature(f) else None

    def label(self, i):
        r = self.mm[i]
        return '%s (%d)' % (r['name'], i)

    def at(self, i):
        return self.mm[i]['at']

    def places(self, ids):
        """The rooms joined into places through exits (inside the given set): a list of sorted id lists, largest first."""
        ids = set(ids)
        seen, out = set(), []
        for i in sorted(ids):
            if i in seen:
                continue
            comp, stack = [], [i]
            seen.add(i)
            while stack:
                j = stack.pop()
                comp.append(j)
                for t in self.near[j]:
                    if t in ids and t not in seen:
                        seen.add(t)
                        stack.append(t)
            out.append(sorted(comp))
        out.sort(key=lambda c: (-len(c), c[0]))
        return out

    def place_name(self, comp):
        named = collections.Counter()
        for i in comp:
            for row in self.features(i, 'place', 'named_place'):
                named[str(row[2])] += 1
        if named:
            return named.most_common(1)[0][0]
        return collections.Counter(self.mm[i]['name'] for i in comp).most_common(1)[0][0]


def joined(ids=None):
    """The proofreading's per-room rule and reading comparison, by MMapper id (only the given ids)."""
    out = {}
    if not os.path.exists(JOINED):
        return out
    with open(JOINED, encoding='utf-8') as f:
        for line in f:
            j = json.loads(line)
            if ids is None or j['id'] in ids:
                out[j['id']] = j
    return out


def class_ids():
    """The disagreement classes' ids (A1 = I1, I2, ... on the review page) by the class string as joined writes it."""
    ids = {}
    store_paths.require(DISAGREEMENTS)
    with open(DISAGREEMENTS, encoding='utf-8') as f:
        lines = f.read().split('\n')
    for n, line in enumerate(lines):
        if line.startswith('### ') and ':' in line and line[4:5].isalpha():
            cid = line[4:].split(':')[0].strip()
            for nxt in lines[n + 1:n + 4]:
                if nxt.startswith('`') and nxt.endswith('`'):
                    ids[nxt.strip('`')] = cid
                    break
    return ids


def write(a, name, rows, head, summary, extra=None):
    """rows -> <storage>/readings-proposals/<name>.tsv, summary (+ extra) -> <name>.json; prints the summary."""
    os.makedirs(a.out_dir, exist_ok=True)
    tsv = os.path.join(a.out_dir, name + '.tsv')
    with open(tsv, 'w', encoding='utf-8') as f:
        f.write('\t'.join(head) + '\n')
        for r in rows:
            f.write('\t'.join(str(x).replace('\t', ' ').replace('\n', ' ') for x in r) + '\n')
    doc = {'area': a.area, 'summary': summary}
    if extra:
        doc.update(extra)
    with open(os.path.join(a.out_dir, name + '.json'), 'w', encoding='utf-8') as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
    print(json.dumps(summary, ensure_ascii=False, indent=1))
    print('wrote', tsv, 'and', name + '.json', '(%d rows)' % len(rows))


TODAY = os.path.join(store_paths.readings_runs(), 'proofreading', 'proposals', 'today.json')


def today(path=TODAY):
    """tools/bake_props.gd --dump (FEAT.126 stage 2; the old readings_dryrun_today.gd is gone)'s dump (props, door families, side kinds as the game decides them today), by
    MMapper id; {} when it was not made. Make it with:
      ./run.sh --headless --script tools/bake_props.gd --dump (FEAT.126 stage 2; the old readings_dryrun_today.gd is gone) -- --map=... --rooms=<ids.json> --out=...
    """
    if not os.path.exists(path):
        return {}
    with open(path, encoding='utf-8') as f:
        return {int(k): v for k, v in json.load(f)['rooms'].items()}


def ev(row, start):
    """The first evidence string of a row from index `start` on."""
    return ([e for e in row[start:] if isinstance(e, str)] or [''])[0]


def quote(row_or_feature):
    """The first evidence string of a row or a verdict, shortened."""
    ev = [e for e in row_or_feature if isinstance(e, str)]
    return ev[-1][:60] if ev else ''
