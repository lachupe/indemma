#!/usr/bin/env python3
"""FIX.915, run once: the overlay's old room keys (by content, `fp:`, or by a map file's hash, `local:`) become `mm:<map id>`.

Kept beside tools/map_rekey.py as the record of the migration and for a checkout that still holds the old form (an ignored,
generated file such as data/world/reading_targets.json, or a branch made before FIX.915): run it again there, it is idempotent.

The old forms: `fp:<fingerprint>`, a room's content (its words, its exits, its neighbours' names: an edit of any renamed it), and for
the few rooms alike to another even so `local:<sha256 of the map file>:<map id>` (or a salt in place of the hash,
`local:reading:<map id>`, made by the readings' tools): any edit of the map file changed its hash and turned every such line off. MMapper keeps a room's map id across saves and exports of one map (its ExternalRoomId), so
each old key is rewritten to the key the current key maker gives its room in the current map (bake/shared/keys.py overlay_keys():
`mm:<map id>`, or `mume:` for a room that gained a server id since); an `fp:` key is found by old_resolver() (here only)
and one that names no room today already is left and counted. A map id the current map lacks stops the
run. Only stores of keys are rewritten (json, jsonl, tsv, their .gz), never code. `--lineage` writes data/world/map_lineage.json: anchors {map id: server id} the client and the bake check a map against
(MapCatalogue.check_lineage(), bake/shared/keys.py lineage()).

    python3 tools/fix915_rekey.py                       # report: the keys found, by file, and what each becomes
    python3 tools/fix915_rekey.py --write --lineage     # rewrite the tracked files and write the lineage record
    python3 tools/fix915_rekey.py --write data/world/reading_targets.json   # also an ignored file named on the line
"""
from __future__ import annotations

import argparse
import hashlib
import collections
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, 'tools'))

import map_rekey  # noqa: E402
from bake.shared import keys, paths  # noqa: E402
from bake.shared import map_seed  # noqa: E402
from bake.inputs.pandora_survey import load_mmapper  # noqa: E402

# The old forms: `local:` then a 64-hex export hash or a lower-case salt, then the map id; and `fp:` and a fingerprint. Not part
# of a longer token.
OLD = re.compile(r'(?<![0-9a-zA-Z_])(?:local:(?:[0-9a-f]{64}|[a-z]+):(\d+)(?![0-9])|fp:[0-9a-f]{12}(?![0-9a-zA-Z]))')
# Stores of keys, not code: a test's or a tool's made-up `fp:` key stays as written.
STORES = ('.json', '.jsonl', '.tsv', '.txt', '.cfg', '.json.gz', '.jsonl.gz')
ANCHORS = 64


def lineage_record(mm, name, map_path):
    """{"about", "lineage", "anchors"}: ANCHORS rooms with a server id, spread evenly over the map ids."""
    served = sorted(i for i, room in mm.items() if room.get('server'))
    step = max(1, len(served) // ANCHORS)
    anchors = {str(i): mm[i]['server'] for i in served[::step][:ANCHORS]}
    return {"about": ["FIX.915: the map lineage the `mm:<map id>` room keys of data/ are of. MMapper keeps a room's map id across saves "
                      "and exports of one map (renumbered only by its explicit `_map compact`), so such a key names its room in every "
                      "export of this lineage. A map whose rooms at these map ids carry other server ids (or none) is of another "
                      "lineage: its `mm:` keys name nothing, loudly (MapCatalogue.check_lineage(), bake/shared/keys.py lineage()).",
                      "Made by tools/fix915_rekey.py --lineage from the export named in `made_from`; anchors {map id: server id}."],
            "lineage": name, "made_from": map_seed.file_name(map_path), "anchors": anchors}


def old_fingerprint_keys(mm):
    """{`fp:<fingerprint>`: MMapper id} as the overlay keyed rooms MUME gave no id before FIX.915: the room's own fingerprint where
    no other such room has it, else the one with its neighbours' descriptions counted where that is its alone. Kept here only,
    to read the old keys once (the game and the bake read none: the user, 2026-12-05, "no old ways should stay")."""
    digest = lambda text: hashlib.sha256(text.encode('utf-8')).hexdigest()[:12]
    groups, wider, out = collections.defaultdict(list), collections.defaultdict(list), {}
    for i, room in mm.items():
        if not room.get('server'):
            groups[digest(keys.map_fingerprint_text(mm, i))].append(i)
    for own, ids in groups.items():
        if len(ids) == 1:
            out['fp:' + own] = ids[0]
        else:
            for i in ids:
                wider[digest(keys.map_fingerprint_text(mm, i, True))].append(i)
    for own, ids in wider.items():
        if len(ids) == 1 and own not in groups:
            out['fp:' + own] = ids[0]
    return out


def old_resolver(mm):
    """An old `fp:` key -> the MMapper id it named (old_fingerprint_keys(), else the one room with that own fingerprint), or None."""
    told, own = old_fingerprint_keys(mm), collections.defaultdict(list)
    for i in mm:
        own[hashlib.sha256(keys.map_fingerprint_text(mm, i).encode('utf-8')).hexdigest()[:12]].append(i)

    def resolve(key):
        if key in told:
            return told[key]
        alike = own.get(key[3:], [])
        return alike[0] if len(alike) == 1 else None
    return resolve


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=None)
    ap.add_argument('--write', action='store_true')
    ap.add_argument('--lineage', action='store_true')
    ap.add_argument('--code', action='store_true', help='rewrite the literal keys of real rooms in .py and .gd files too '
                    '(tests and tools naming a room); a made-up key that names no room is left')
    ap.add_argument('--world-overlay', action='store_true', help='rewrite data/world_overlay.json too, the game\'s own overlay: only '
                    'in the main checkout, at landing (AGENTS.md: never from a worktree)')
    ap.add_argument('extra', nargs='*', help='more files to rewrite (ignored ones)')
    a = ap.parse_args()
    map_path = a.map or paths.map_path()
    mm = load_mmapper(map_path)
    canon = keys.overlay_keys(mm)
    resolve = old_resolver(mm)
    # data/world_overlay.json is the game's own overlay (AGENTS.md: never written from a worktree): only with --world-overlay, in
    # the main checkout. tests/ hold made-up keys.
    names = [n for n in map_rekey.tracked_files(ROOT) if n.endswith(STORES) and not n.startswith('tests/')
             and (a.world_overlay or n != 'data/world_overlay.json')]
    if a.code:
        names = [n for n in map_rekey.tracked_files(ROOT) if n.endswith(('.py', '.gd')) and n != 'tools/fix915_rekey.py']
    names += [os.path.relpath(os.path.abspath(p), ROOT) for p in a.extra]
    total, missing, dead = collections.Counter(), [], collections.Counter()
    for name in names:
        path = os.path.join(ROOT, name)
        try:
            text = map_rekey.read_text(path)
        except (OSError, UnicodeDecodeError):
            continue
        if 'local:' not in text and 'fp:' not in text:
            continue
        found = collections.Counter()

        def swap(match):
            if match.group(1) is None:      # fp:
                i = resolve(match.group(0))
                if i is None or (a.code and match.group(0)[3:] in ('0' * 12, '0123456789ab')):
                    dead[name] += 1         # names no room of this map today already: left as written, reported
                    return match.group(0)
            else:
                i = int(match.group(1))
            if i not in canon:
                missing.append('%s: %s' % (name, match.group(0)))
                return match.group(0)
            found[canon[i].split(':')[0]] += 1
            return canon[i]
        out = OLD.sub(swap, text)
        if out == text:
            continue
        total[name] = sum(found.values())
        print('%s: %d keys -> %s' % (name, total[name], dict(found)))
        if name.endswith(('.json', '.json.gz')):
            seen = []
            json.loads(out, object_pairs_hook=lambda pairs: seen.extend(
                k for k, n in collections.Counter(k for k, _ in pairs).items() if n > 1) or dict(pairs))
            if seen:
                sys.exit('%s: two lines would come to name one room: %s (merge them by hand)' % (name, seen))
        if a.write:
            map_rekey.write_text(path, out)
    if dead:
        print('fp: keys naming no room of the map, left as written: %d in %s' % (sum(dead.values()), dict(dead)))
    if missing:
        sys.exit('map ids the current map lacks:\n  ' + '\n  '.join(missing))
    print('%d keys in %d files%s' % (sum(total.values()), len(total), '' if a.write else ' (report only: --write rewrites)'))
    if a.lineage and a.write:
        with open(keys.LINEAGE_FILE, 'w', encoding='utf-8') as handle:
            json.dump(lineage_record(mm, 'nazgum (MMapper map ids since adra 2026-09-20)', map_path), handle, indent=1, sort_keys=False)
            handle.write('\n')
        print('wrote', os.path.relpath(keys.LINEAGE_FILE, ROOT))


if __name__ == '__main__':
    main()
