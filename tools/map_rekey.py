#!/usr/bin/env python3
"""Rewrite the repository's room keys for a new export of the same map (taking in a new MMapper map).

Files name rooms by portable keys (docs/current/map-layout.md, "Room keys"; bake/keys.py): `mume:<server id>`, else
`fp:<fingerprint>`, else `local:<export sha256>:<map id>`. A new export of the same rooms can change a room's key:
a room MUME gave an id since is `mume:` now, a room whose look-alike gained an id is keyed by its own fingerprint, and
every `local:` key names the old file's hash, which the new file does not resolve (a key a map cannot resolve is kept
silently, so those lines would just stop applying). This works out each room's key in both exports with the bake's own
rules and rewrites every stored key that changed, in the git-tracked text files of data/, src/, tests/ and tools/.

It refuses a pair of exports whose rooms differ (a room gone, or another name or description): only the same map grown
(more server ids or areas, rooms added, blank rooms filled, as a merge of another player's map does) is rekeyed by id
here; anything else needs a matching of its own.

    python3 tools/map_rekey.py --old OLD.xml --new NEW.xml            # the report: keys that change, and where
    python3 tools/map_rekey.py --old OLD.xml --new NEW.xml --write    # rewrite the files
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from bake import keys  # noqa: E402

# A stored key: a server id, a fingerprint (12 hex) or an overlay-local key (export sha256 and map id), not part of a
# longer token. Only keys in the table change, so a `mume:` key is rewritten only where the new export moved that id
# to another room (a server id fixed from the official map): the line follows its room, in one pass, so swaps hold.
KEY = re.compile(r'(?<![0-9a-zA-Z])(?:mume:\d+|fp:[0-9a-f]{12}|local:[0-9a-f]{64}:\d+)(?![0-9a-zA-Z])')
FOLDERS = ('data/', 'src/', 'tests/', 'tools/')
SUFFIXES = ('.json', '.jsonl', '.tsv', '.gd', '.py', '.txt', '.cfg', '.tres', '.tscn')   # (.tsv, .jsonl: the place-apply tables and the cloud
# readings, missed by the rekey of 2026-11-25: their keys no longer met the accept list's)


def same_rooms(old_mm, new_mm):
    """The ids whose room differs between the exports: gone from the new one, or another name or description. A room
    only the new export has (a merge added it) and a room the old one left blank (no name) and the new one fills are
    the same map grown, not a different one."""
    differ = sorted(set(old_mm) - set(new_mm))
    differ += sorted(i for i in set(old_mm) & set(new_mm) if old_mm[i]['name']
                     and (old_mm[i]['name'], old_mm[i]['desc']) != (new_mm[i]['name'], new_mm[i]['desc']))
    return differ


def key_changes(old_mm, old_hash, new_mm, new_hash):
    """{old key: new key} for every room whose portable key changes between the exports."""
    old_keys, new_keys = keys.overlay_keys(old_mm, old_hash), keys.overlay_keys(new_mm, new_hash)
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


# Gzipped text stores keyed by room (the room readings data/world/readings/<area>.jsonl.gz, their sides, readings_land.json.gz):
# read and written through gzip, written back with no name and mtime 0 so a rewrite is byte-stable.
GZ_SUFFIXES = ('.json.gz', '.jsonl.gz')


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


# The record of a finished rekey: the new export's sha256. A table can map a key onto another key of the table (a server id that
# moved to another room: a swap), so a second pass over rekeyed files would swap them back; the record makes a second run with the
# same export write nothing. A merge that brings lines under the old keys is rekeyed again with --again (FEAT, 2026-11-26: the
# 2026-11-25 intake rewrote 22 files twice).
STATE = 'data/world/rekey_state.json'


def rekey_tree(root, table, new_hash, write, again=False, report=None):
    """Rewrite (or, without `write`, count) the keys of `table` in the tracked files under `root`: (counts, files written).
    (None, []) when the record says this export is done and `again` is not given: nothing is read or written."""
    state = os.path.join(root, STATE)
    if write and not again and os.path.exists(state):
        with open(state, encoding='utf-8') as handle:
            if json.load(handle).get('new_sha256') == new_hash:
                return None, []
    total, written = collections.Counter(), []
    for name in tracked_files(root):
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
        with open(state, 'w', encoding='utf-8', newline='') as handle:
            json.dump({'new_sha256': new_hash}, handle)
            handle.write('\n')
    return total, written


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--old', required=True, help='the export the files are keyed for (the current map)')
    ap.add_argument('--new', required=True, help='the new export of the same map')
    ap.add_argument('--write', action='store_true', help='rewrite the files (default: report only)')
    ap.add_argument('--again', action='store_true', help='rewrite even where this export is already recorded as done')
    ap.add_argument('--root', default=ROOT)
    a = ap.parse_args(argv)
    from bake.pandora_survey import load_mmapper
    old_mm, new_mm = load_mmapper(a.old), load_mmapper(a.new)
    differ = same_rooms(old_mm, new_mm)
    if differ:
        print(f'map_rekey: the exports differ in {len(differ)} rooms (first ids {differ[:10]}); refused', file=sys.stderr)
        return 1
    table = key_changes(old_mm, keys.file_hash(a.old, 'sha256'), new_mm, keys.file_hash(a.new, 'sha256'))
    kinds = collections.Counter((o.split(':')[0], n.split(':')[0]) for o, n in table.items())
    print(f'rooms whose key changes: {len(table)} ' + ', '.join(f'{o}->{n} {c}' for (o, n), c in sorted(kinds.items())))
    new_hash = keys.file_hash(a.new, 'sha256')
    total, written = rekey_tree(a.root, table, new_hash, a.write, a.again, report=lambda line: print(line))
    if total is None:
        print(f'map_rekey: already rekeyed for this export ({new_hash[:12]}, {STATE}); 0 files written '
              '(--again rewrites anyway, for lines a merge brought in under the old keys)')
        return 0
    verb = 'rewritten' if a.write else 'to rewrite (--write)'
    print(f'references {verb}: {sum(total.values())} ' + ', '.join(f'{o}->{n} {c}' for (o, n), c in sorted(total.items())))
    return 0


if __name__ == '__main__':
    sys.exit(main())
