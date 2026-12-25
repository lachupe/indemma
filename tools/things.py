#!/usr/bin/env python3
"""The things database (docs/current/assets-and-models.md, "The things database", tools/thingsdb/core.py): every thing the project makes a model or a picture
for, one file each in data/things/<family>/<slug>.json, with its sources, briefs, prompts, pictures, jobs and models.

  status [--family=F]   counts by family and status
  show ID               one record (ID: mob:barliman-butterbur, item:axe-of-durin ...)
  placeholders          the things drawn by a procedural stand-in (decision "placeholder"): what to replace, and the brief
  check [--family=F]    every record against the rules (core.check) and its game record; exit 1 on a problem
  stale [--family=mob|item]  the things whose active brief was written from another input or prompt than today's
                        (tools/model_writeup.py's records): a list of keys for `model_writeup.py prepare --keys`
  shown FILE.jsonl      records what made models show, one JSON line each: {source, shows, names[, asset, family, thing,
                        take_of, picture, judged_by, verdict, why]} (core.describe); run twice it changes nothing

Usage:
  python3 tools/things.py status
  python3 tools/things.py stale --family=mob > /tmp/keys.txt
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from thingsdb import core  # noqa: E402


def game_keys():
    keys = {}
    for db, field in core.GAME_DBS.items():
        path = os.path.join(core.ROOT, db)
        if os.path.exists(path):
            with open(path, encoding='utf-8') as handle:
                keys[db] = set(json.load(handle).get(field, {}))
    return keys


def cmd_status(a):
    counts = collections.defaultdict(collections.Counter)
    for record in core.records(a.family).values():
        counts[record['family']][record.get('status')] += 1
    for family in core.FAMILIES:
        if counts[family]:
            print('%-10s %5d  %s' % (family, sum(counts[family].values()),
                                     ', '.join('%s %d' % (s, n) for s, n in counts[family].most_common())))
    return 0


def cmd_show(a):
    record = core.load(a.id)
    if record is None:
        print('no thing %s' % a.id)
        return 1
    print(json.dumps(record, ensure_ascii=False, indent=1, sort_keys=True))
    return 0


def cmd_check(a):
    keys, bad, n = game_keys(), 0, 0
    for tid, record in core.records(a.family).items():
        n += 1
        expected = os.path.splitext(os.path.basename(core.path_of(tid)))[0]
        for problem in core.check(record, '%s:%s' % (record['family'], expected), keys):
            print('%s: %s' % (tid, problem))
            bad += 1
    print('%d things, %d problems' % (n, bad))
    return 1 if bad else 0


def cmd_shown(a):
    known, changed = core.records(), {}
    with open(a.id, encoding='utf-8') as handle:
        rows = [json.loads(line) for line in handle if line.strip()]
    for row in rows:
        record = core.describe(known, **row)
        changed[record['id']] = record
    bad = ['%s: %s' % (tid, problem) for tid, record in changed.items() for problem in core.model_problems(record)]
    if bad:
        print('\n'.join(bad))
        return 1
    written = sum(core.save(record) for record in changed.values())
    print('%d models in %d records, %d files written' % (len(rows), len(changed), written))
    return 0


def cmd_placeholders(a):
    found = [r for r in core.records(a.family).values() if r.get('decision') == 'placeholder']
    for record in sorted(found, key=lambda r: r['id']):
        brief = core.active_brief(record) or {}
        print('%s  %s' % (record['id'], brief.get('kit', '')))
        print('    stand-in: %s' % record.get('placeholder', ''))
        print('    brief: %s' % brief.get('brief', '')[:300])
    print('%d placeholders to replace' % len(found))
    return 0


def cmd_stale(a):
    import model_writeup as mw
    kind = {'mob': 'mobs', 'item': 'items'}[a.family]
    records = mw.records_of(kind, True, a.map)
    version = mw.prompt_version(kind)
    for record in core.records(a.family).values():
        brief = core.active_brief(record)
        key = (record['subject'] if isinstance(record['subject'], dict) else {}).get('key')
        if not brief or key not in records:
            continue
        provenance = brief.get('provenance', {})
        if provenance.get('prompt') != version or provenance.get('input_hash') != mw.input_hash(records[key][0]):
            print(key)
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('status', 'show', 'check', 'stale', 'placeholders', 'shown'))
    ap.add_argument('id', nargs='?')
    ap.add_argument('--family', choices=core.FAMILIES)
    ap.add_argument('--map', default=None, help='stale, mobs: the MMapper export (where mobs are met)')
    a = ap.parse_args(argv)
    if a.command == 'show':
        if not a.id:
            ap.error('show: ID')
        return cmd_show(a)
    if a.command == 'shown':
        if not a.id:
            ap.error('shown: FILE.jsonl')
        return cmd_shown(a)
    if a.command == 'stale':
        if a.family not in ('mob', 'item'):
            ap.error('stale: --family=mob or item')
        if a.map is None:
            from bake.shared import paths as store_paths
            a.map = store_paths.map_path()
        return cmd_stale(a)
    return {'status': cmd_status, 'check': cmd_check, 'placeholders': cmd_placeholders}[a.command](a)


if __name__ == '__main__':
    sys.exit(main())
