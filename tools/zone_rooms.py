#!/usr/bin/env python3
"""A zone's rooms as curator cards (skill indemma-curate-rooms): each room's words, its key, what it draws today and the
hand lines it already has, in one file a curator reads as a book before dressing the zone.

    python3 tools/zone_rooms.py --area "the Blue Mountains" [--out DIR] [--json]
    python3 tools/zone_rooms.py --rooms 22,25,113426            map ids, any area
    python3 tools/zone_rooms.py --areas                          every area and its room count

Reads the store's current map (bake/paths.py map_path), the baked props (data/overlays/props.json.gz) and the readings
overlay (data/overlays/readings.json). Writes DIR/cards.md (one card a room) and DIR/rooms.json (the same, for scripts),
default under storage/ (bake/paths.py storage(): remade by a command, never committed). Map ids are the export's own
(the numbers capture views use); keys are the overlays' (mume:<server id>, else fp:<fingerprint>).
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake import keys, paths  # noqa: E402
from bake.pandora_survey import load_mmapper  # noqa: E402
ROOT = paths.ROOT


def slug(text):
    return re.sub(r'[^a-z0-9]+', '-', text.lower()).strip('-') or 'zone'


def prop_names(entries):
    out = []
    for entry in entries or []:
        out.append(entry['prop'] if isinstance(entry, dict) else str(entry))
    return out


def card(room):
    lines = [f"## {room['id']} {room['name']}  ({room['key']})", '']
    lines.append(room['desc'].strip() or '(no description)')
    if room['contents']:
        lines += ['', 'Contents: ' + room['contents'].strip().replace('\n', ' / ')]
    lines += ['', f"Exits: {room['exits']}", f"Draws today: {', '.join(room['baked']) or 'nothing'}"]
    if room['hand']:
        lines.append('Hand: ' + json.dumps(room['hand'], ensure_ascii=False))
    lines += ['', '- What is this place:', '- What the words name, missing:', '- Ours (no word names it):',
              '- Edits:', '']
    return '\n'.join(lines)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--area', help="the map's area name, as MMapper exports it")
    ap.add_argument('--rooms', help='comma-separated map ids')
    ap.add_argument('--areas', action='store_true', help='list every area and its room count')
    ap.add_argument('--out', help='output folder (default storage/zones/<area>)')
    ap.add_argument('--map', default=None, help='a map export (default the store\'s current map)')
    ap.add_argument('--json', action='store_true', help='print rooms.json to stdout instead of writing files')
    a = ap.parse_args(argv)
    path = a.map or paths.map_path()
    mm = load_mmapper(path)
    if a.areas:
        for area, n in collections.Counter(r.get('area') or '?' for r in mm.values()).most_common():
            print(f'{n:6d}  {area}')
        return 0
    if not a.area and not a.rooms:
        ap.error('give --area or --rooms (or --areas to list them)')
    wanted = set(a.rooms.split(',')) if a.rooms else None
    room_keys = keys.overlay_keys(mm, keys.file_hash(path, 'sha256'))
    baked = json.load(gzip.open(os.path.join(ROOT, 'data/overlays/props.json.gz')))['rooms']
    readings = json.load(open(os.path.join(ROOT, 'data/overlays/readings.json'), encoding='utf-8'))['rooms']
    rooms = []
    for i, r in mm.items():
        if wanted is not None and str(i) not in wanted:
            continue
        if wanted is None and (r.get('area') or '') != a.area:
            continue
        key = room_keys.get(i, '')
        hand = {k: v for k, v in readings.get(key, {}).items() if k in ('add', 'hand', 'remove', 'suppress', 'place')}
        rooms.append({'id': str(i), 'key': key, 'name': r.get('name') or '', 'area': r.get('area') or '',
                      'desc': r.get('desc') or '', 'contents': r.get('contents') or '', 'exits': r.get('ex', ''),
                      'baked': prop_names(baked.get(key, {}).get('baked_props')), 'hand': hand})
    rooms.sort(key=lambda x: int(x['id']) if x['id'].isdigit() else 0)
    if a.json:
        json.dump(rooms, sys.stdout, indent=1, ensure_ascii=False)
        return 0
    out = a.out or os.path.join(paths.storage(), 'zones', slug(a.area or 'rooms'))
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, 'rooms.json'), 'w', encoding='utf-8') as f:
        json.dump(rooms, f, indent=1, ensure_ascii=False)
    with open(os.path.join(out, 'cards.md'), 'w', encoding='utf-8') as f:
        f.write(f"# {a.area or 'Rooms'}: {len(rooms)} rooms (map {os.path.basename(path)})\n\n")
        f.write('\n'.join(card(room) for room in rooms))
    print(f'{len(rooms)} rooms -> {out}/cards.md, rooms.json')
    return 0


if __name__ == '__main__':
    sys.exit(main())
