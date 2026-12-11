#!/usr/bin/env python3
"""Rewrite the repository's room keys for a new export of the same map (taking in a new MMapper map).

Files name rooms by portable keys (docs/current/map-layout.md, "Room keys"; bake/shared/keys.py): `mume:<server id>`, else
`mm:<map id>` (FIX.915, ADR 0255). A new export of the same rooms can change a room's key: a room MUME gave an id since
is `mume:` now (its `mm:` key still names its room, MapCatalogue.room_of_key(), but is rewritten to the room's key here). This works out each room's key in both exports with the bake's own
rules and rewrites every stored key that changed, in the git-tracked text files of data/, src/, tests/ and tools/.

It refuses a pair of exports whose rooms differ (a room gone, or another name or description): only the same map grown
(more server ids or areas, rooms added, blank rooms filled, as a merge of another player's map does) is rekeyed by id
here; anything else needs a matching of its own.

    python3 tools/map_rekey.py --old OLD_MAP --new NEW_MAP
    python3 tools/map_rekey.py --old OLD_MAP --new NEW_MAP --write
"""
from __future__ import annotations

import argparse
import collections
import gzip
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared import keys, paths  # noqa: E402

ROOT = paths.ROOT
KEY = re.compile(r'(?<![0-9a-zA-Z_])(?:mume:\d+|mm:\d+)(?![0-9a-zA-Z])')
FOLDERS = ('data/', 'src/', 'tests/', 'tools/')
SUFFIXES = ('.json', '.jsonl', '.tsv', '.gd', '.py', '.txt', '.cfg', '.tres', '.tscn')
GZ_SUFFIXES = ('.json.gz', '.jsonl.gz')
STATE = 'data/world/rekey_state.json'


def same_rooms(old_mm, new_mm):
    """The ids whose room differs between the exports: gone from the new one, or another name or description. A room
    only the new export has (a merge added it) and a room the old one left blank (no name) and the new one fills are
    the same map grown, not a different one."""
    differ = sorted(set(old_mm) - set(new_mm))
    differ += sorted(i for i in set(old_mm) & set(new_mm) if old_mm[i]['name']
                     and (old_mm[i]['name'], old_mm[i]['desc']) != (new_mm[i]['name'], new_mm[i]['desc']))
    return differ


def key_changes(old_mm, new_mm):
    """{old key: new key} for every room whose portable key changes between the exports."""
    old_keys, new_keys = keys.overlay_keys(old_mm), keys.overlay_keys(new_mm)
    return {old_keys[i]: new_keys[i] for i in old_keys if old_keys[i] != new_keys[i]}


def rewrite_text(text, table):
    """`text` with every key of `table` replaced, and how many were: (new text, {(old kind, new kind): count})."""
    counts = collections.Counter()

    def swap(match):
        old = match.group(0)
        new = table.get(old)
        if new is None:
            return old
        counts[(old.split(':')[0], new.split(':')[0])] += 1
        return new
    return KEY.sub(swap, text), counts


def tracked_files(root):
    names = subprocess.run(['git', 'ls-files'], cwd=root, capture_output=True, text=True, check=True).stdout.split('\n')
    return [n for n in names if n.startswith(FOLDERS) and (n.endswith(SUFFIXES) or n.endswith(GZ_SUFFIXES))]


def read_text(path):
    if path.endswith(GZ_SUFFIXES):
        with gzip.open(path, 'rt', encoding='utf-8') as handle:
            return handle.read()
    with open(path, encoding='utf-8') as handle:
        return handle.read()


def write_text(path, text):
    if path.endswith(GZ_SUFFIXES):
        with open(path, 'wb') as raw:
            with gzip.GzipFile(filename='', mode='wb', fileobj=raw, mtime=0) as handle:
                handle.write(text.encode('utf-8'))
        return
    with open(path, 'w', encoding='utf-8', newline='') as handle:
        handle.write(text)


def rekey_tree(root, table, write, again=False, report=None):
    """Rewrite (or, without `write`, count) the keys of `table` in the tracked files under `root`: (counts, files written).
    Return (None, []) when the same transition was already applied and `again` is false."""
    if not table:
        return collections.Counter(), []
    state = os.path.join(root, STATE)
    if write and not again and os.path.exists(state):
        record = paths.read_json(state)
        if not isinstance(record.get('changes'), dict):
            raise SystemExit(f'map_rekey: {STATE} does not record the last key changes. '
                             'Verify that the files still use the old keys before using --again.')
        if record['changes'] == table:
            return None, []
    total, written = collections.Counter(), []
    for name in tracked_files(root):
        if name == STATE:
            continue
        path = os.path.join(root, name)
        try:
            text = read_text(path)
        except (OSError, UnicodeDecodeError, EOFError, gzip.BadGzipFile):
            continue
        new_text, counts = rewrite_text(text, table)
        if not counts:
            continue
        total += counts
        if report:
            report(f'  {name}: {sum(counts.values())}')
        if write and new_text != text:
            write_text(path, new_text)
            written.append(name)
    if write:
        os.makedirs(os.path.dirname(state), exist_ok=True)
        paths.write_json(state, {'changes': table}, sort_keys=True)
    return total, written


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--old', required=True, help='the export the files are keyed for (the current map)')
    ap.add_argument('--new', required=True, help='the new export of the same map')
    ap.add_argument('--write', action='store_true', help='rewrite the files (default: report only)')
    ap.add_argument('--again', action='store_true', help='rewrite even where these key changes are already recorded as done')
    ap.add_argument('--root', default=ROOT)
    a = ap.parse_args(argv)
    from bake.inputs.pandora_survey import load_mmapper
    old_mm, new_mm = load_mmapper(a.old), load_mmapper(a.new)
    differ = same_rooms(old_mm, new_mm)
    if differ:
        print(f'map_rekey: the exports differ in {len(differ)} rooms (first ids {differ[:10]}); refused', file=sys.stderr)
        return 1
    table = key_changes(old_mm, new_mm)
    kinds = collections.Counter((o.split(':')[0], n.split(':')[0]) for o, n in table.items())
    print(f'rooms whose key changes: {len(table)} ' + ', '.join(f'{o}->{n} {c}' for (o, n), c in sorted(kinds.items())))
    total, _ = rekey_tree(a.root, table, a.write, a.again, report=print)
    if total is None:
        print(f'map_rekey: these key changes are already recorded in {STATE}; 0 files written '
              '(--again rewrites anyway, for lines a merge brought in under the old keys)')
        return 0
    verb = 'rewritten' if a.write else 'to rewrite (--write)'
    print(f'references {verb}: {sum(total.values())} ' + ', '.join(f'{o}->{n} {c}' for (o, n), c in sorted(total.items())))
    return 0


if __name__ == '__main__':
    sys.exit(main())
