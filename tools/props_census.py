#!/usr/bin/env python3
# ticket: FEAT.28
"""How many rooms of a map draw each prop kind, and what draws it (FEAT.28's census).

Reads the full props dump of tests/props_seeding_smoke.gd (every room's props under the shipped layers):

    tools/godot_slot.sh ./run.sh --headless --script tests/props_seeding_smoke.gd -- --map=$(tools/store_paths.py map) --dump
    tools/props_census.py "<user data>/props_dump.txt" [--built] [--markdown]

One row per kind (its appearance and side stripped): rooms holding it, items, what its pieces are (BUILT: a
RoomObjectView shape; M: a model installed by tools/meshy_kit/install.py; K: a pack piece of NatureKit; town: the
EmacEArt piece), the appearances most drawn and three example room ids. `--built` keeps the kinds with a built piece
or a pack piece only (the candidates for a model).
"""
import argparse, collections, json, os, re

import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('dump')
    ap.add_argument('--built', action='store_true', help='only kinds drawn by a built shape or a pack piece')
    ap.add_argument('--markdown', action='store_true')
    a = ap.parse_args()
    kinds = json.load(open(os.path.join(ROOT, 'data/props/rules.json')))['kinds']
    imported = json.load(open(os.path.join(ROOT, 'data/props/imported_pieces.json')))['pieces']
    rooms, items = collections.Counter(), collections.Counter()
    looks, examples = collections.defaultdict(collections.Counter), collections.defaultdict(list)
    for line in open(a.dump, encoding='utf-8'):
        parts = line.rstrip('\n').split('\t')
        if len(parts) < 2:
            continue
        here = set()
        for name in json.loads(parts[1]):
            kind = re.split('[:@]', name)[0]
            here.add(kind)
            items[kind] += 1
            if ':' in name:
                looks[kind][name.split(':')[1].split('@')[0]] += 1
        for kind in here:
            rooms[kind] += 1
            if len(examples[kind]) < 3:
                examples[kind].append(parts[0])

    def source(piece):
        if 'procedural' in piece:
            return 'BUILT:' + piece['procedural']
        town = 'town:%s/' % piece['town'] if 'town' in piece else ''
        names = [piece.get('piece', '')] + [n for n in (m['piece'] if isinstance(m, dict) else m for m in piece.get('any', [])) if n != piece.get('piece')]
        return town + '+'.join(('M:' if n in imported else 'K:') + n for n in names if n)

    if a.markdown:
        print('| kind | rooms | items | drawn by | looks | examples |\n|---|---|---|---|---|---|')
    for kind, count in rooms.most_common():
        spec = kinds.get(kind)
        drawn = '?' if spec is None else ', '.join(source(p) for p in spec.get('pieces', []))
        if a.built and not ('BUILT:' in drawn or 'K:' in drawn and 'M:' not in drawn):
            continue
        row = [kind, str(count), str(items[kind]), drawn, str(dict(looks[kind].most_common(4))), ' '.join(examples[kind])]
        print('| ' + ' | '.join(row) + ' |' if a.markdown else '\t'.join(row))


if __name__ == '__main__':
    main()
