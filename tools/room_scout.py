#!/usr/bin/env python3
"""Zone scouting for the room reading (TODO R.5): pick a zone, follow its progress, and merge the scouting record
with MMapper's export into the readers' batches. docs/current/map-knowledge.md, "Zone scouting" is the design and the player's guide.

The record is user://scout/<zone slug>.jsonl (the game's user folder, ADR 0183), written by Indemma's ZoneScout (src/runtime/session/zone_scout.gd)
while the player walks the zone: one JSON object a line, the last line of a room's key winning.

  zones     every area of the export with its size and what makes it a good or a hard first zone; --suggest ranks
            the small, safe, varied ones (doors, ways up and down, no deathtraps, few aggressive creatures)
  progress  a zone's rooms in the export against the record: visited, exits looked at, what is left
  prepare   the readers' batches for a zone (tools/room_reading.py's records, walked breadth-first and cut in
            batches), each room with its `scout` block and each exit with what looking along it showed

Usage:
  python3 tools/room_scout.py zones --map=$(tools/store_paths.py map) [--suggest]
  python3 tools/room_scout.py progress --map=... --zone=Bree [--scout=<user folder>/scout/bree.jsonl]
  python3 tools/room_scout.py prepare --map=... --zone=Bree [--scout=...] --out-dir=/tmp/bree [--count=20]

`prepare` needs tools/room_reading.py (R.5's tool, landed with docs/current/map-knowledge.md, "Room readings").
"""
import argparse
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))  # the project, for the package bake
import vocab_directions as ways  # noqa: E402
from bake.shared import exit_rule  # noqa: E402
from capture_review import user_folder  # noqa: E402
SCOUT_DIR = os.path.join(user_folder(), 'scout')
DIRS = ways.directions()
LETTER = ways.letters()
WORD = {v: k for k, v in LETTER.items()}


def slug(area):
    """As tools/room_reading.py's slug(), and ZoneScout.slug()."""
    return re.sub(r'[^a-z0-9]+', '-', (area or 'no-area').lower().replace('the ', '', 1)).strip('-')


def reading():
    try:
        from bake.inputs import room_reading
    except ImportError:
        sys.exit('room_scout.py: tools/room_reading.py is missing (R.5\'s tool, docs/current/map-knowledge.md, "Room readings"); land it first')
    return room_reading


def load_map(path):
    """The export, as tools/room_reading.py loads it (its load() when present, a minimal reader otherwise)."""
    try:
        from bake.inputs import room_reading
        return room_reading.load(path)
    except ImportError:
        pass
    from bake.shared import mapxml
    rooms = {}
    for r in mapxml.rooms_of(path):
        exs, xf, dflags, door = {}, {}, {}, {}
        for e in r.exits:
            d = LETTER.get(e.dir, '?')
            exs[d] = [int(v) for v in e.to if (v or '').strip().isdigit()]
            xf[d] = {(f or '').strip() for f in e.flags}
            dflags[d] = sorted((f or '').strip() for f in e.doorflags)
            if e.doorname:
                door[d] = e.doorname
        rooms[int(r.id)] = dict(
            name=r.name, desc=r.desc, area=r.area, server=r.server, terrain=r.terrain,
            mob=[(f or '').strip() for f in r.mobflags],
            load=[(f or '').strip() for f in r.loadflags],
            flags={'light': r.light} if r.light else {}, exs=exs, xf=xf, door=door, dflags=dflags)
    return rooms


def exit_dirs(room):
    return [d for d in 'neswud' if d in room['exs'] and exit_rule.is_exit(room['xf'].get(d, ()))]


def read_scout(path):
    """The record: key -> the room's last line."""
    rooms = {}
    if not path or not os.path.exists(path):
        return rooms
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
            except ValueError:
                continue
            if isinstance(obj, dict) and obj.get('key'):
                rooms[obj['key']] = obj
    return rooms


def zone_rooms(mm, zone):
    """The export's rooms of the zone: MMapper's area, the same way ZoneScout matches MUME's (slug)."""
    want = slug(zone)
    return sorted(i for i, r in mm.items() if r['area'] and slug(r['area']) == want)


def scout_path(a):
    return a.scout or os.path.join(SCOUT_DIR, slug(a.zone) + '.jsonl')


def exits_left(record):
    left = []
    for d in DIRS:
        e = (record.get('exits') or {}).get(d) or {}
        if e.get('listed') and ('look' not in e or e.get('look_uncertain')):
            left.append(d)
    return left


# -- zones ------------------------------------------------------------------------------------------------------------

def area_stats(mm):
    stats = collections.defaultdict(collections.Counter)
    for r in mm.values():
        c = stats[r['area'] or '']
        c['rooms'] += 1
        if (r['flags'] or {}).get('light') == 'DARK':
            c['dark'] += 1
        if 'DEATHTRAP' in r['load'] or r['terrain'] == 'DEATHTRAP':
            c['deathtraps'] += 1
        if 'AGGRESSIVE_MOB' in r['mob']:
            c['aggressive'] += 1
        for flag in ('SHOP', 'RENT', 'GUILD', 'QUEST_MOB', 'ELITE_MOB', 'SUPER_MOB'):
            c[flag.lower()] += flag in r['mob']
        for d in exit_dirs(r):
            c['exits'] += 1
            c['updown'] += d in 'ud'
            c['doors'] += 'DOOR' in r['xf'].get(d, ())
            c['hidden'] += 'HIDDEN' in r['dflags'].get(d, [])
            c['climb'] += 'CLIMB' in r['xf'].get(d, ())
    return stats


def first_zone_score(c):
    """Small, varied and safe: 15 to 80 rooms, doors and ways up or down to look at, no deathtraps, few aggressive
    creatures. None for a zone that is no first zone."""
    if not 15 <= c['rooms'] <= 80 or c['deathtraps'] or c['doors'] < 2 or c['updown'] < 2:
        return None
    aggressive = c['aggressive'] / c['rooms']
    if aggressive > 0.15 or c['super_mob']:
        return None
    return round(c['doors'] + c['updown'] + 0.5 * c['climb'] + 0.5 * c['hidden'] - 40 * aggressive
                 - abs(c['rooms'] - 40) / 10.0, 1)


def cmd_zones(a):
    mm = load_map(a.map)
    stats = area_stats(mm)
    rows = sorted(stats.items(), key=lambda kv: kv[1]['rooms'])
    if a.suggest:
        ranked = [(first_zone_score(c), area, c) for area, c in rows if area and first_zone_score(c) is not None]
        rows = [(area, c) for _, area, c in sorted(ranked, key=lambda t: -t[0])]
    print('%-34s %5s %5s %5s %4s %4s %4s %4s %4s %4s' % ('area (slug)', 'rooms', 'exits', 'doors', 'u/d', 'hid', 'dark',
                                                        'aggr', 'dt', 'shop'))
    for area, c in rows:
        print('%-34s %5d %5d %5d %4d %4d %4d %4d %4d %4d' % (
            ('%s (%s)' % (area, slug(area)) if area else '(no area)')[:34], c['rooms'], c['exits'], c['doors'],
            c['updown'], c['hidden'], c['dark'], c['aggressive'], c['deathtraps'], c['shop'] + c['rent']))
    return 0


# -- progress ---------------------------------------------------------------------------------------------------------

def cmd_progress(a):
    mm = load_map(a.map)
    ids = zone_rooms(mm, a.zone)
    rec = read_scout(scout_path(a))
    by_server = {('mume:' + mm[i]['server']): i for i in ids if mm[i]['server']}
    seen = [k for k in rec if k in by_server]
    listed = looked = uncertain = 0
    for k in rec:
        for d, e in (rec[k].get('exits') or {}).items():
            if e.get('listed'):
                listed += 1
                if 'look' in e:
                    uncertain += bool(e.get('look_uncertain'))
                    looked += not e.get('look_uncertain')
    print('%s: %d rooms in the export (%d with MUME\'s id), %d recorded; %d of %d listed exits looked at, %d only '
          'uncertainly. Record: %s' % (a.zone, len(ids), len(by_server), len(seen), looked, listed, uncertain,
                                      scout_path(a)))
    outside = sorted(k for k in rec if k not in by_server)
    if outside:
        print('recorded but not in the export\'s zone (new rooms, or another area in the export): %d: %s' % (
            len(outside), ', '.join('%s %s' % (k, rec[k].get('name', '')) for k in outside[:a.show])))
    unseen = [i for i in ids if ('mume:' + mm[i]['server']) not in rec]
    print('not visited: %d%s' % (len(unseen), ': ' + '; '.join('%s (%s)' % (mm[i]['name'], mm[i]['server'] or 'no id')
                                                            for i in unseen[:a.show]) if unseen else ''))
    left = [(k, exits_left(rec[k])) for k in sorted(rec) if exits_left(rec[k])]
    print('exits left in %d rooms%s' % (len(left), ': ' + '; '.join('%s: %s' % (rec[k].get('name', k), ' '.join(d))
                                                                     for k, d in left[:a.show]) if left else ''))
    return 0


# -- prepare ----------------------------------------------------------------------------------------------------------

SCOUT_FIELDS = ('display', 'seen', 'env', 'time', 'doors', 'visits', 'first_seen', 'last_seen')


def merge_scout(out, scouted, export_desc):
    """Adds the record of one room to its batch record: a `scout` block, and on each exit what looking showed."""
    block = {k: scouted[k] for k in SCOUT_FIELDS if k in scouted}
    now = (scouted.get('description') or '').strip()
    if now and ' '.join(now.split()) != ' '.join((export_desc or '').split()):
        block['description_now'] = now
    if block:
        out['scout'] = block
    exits = out.setdefault('exits', {})
    for d, e in (scouted.get('exits') or {}).items():
        if 'look' not in e:
            continue
        target = exits.setdefault(d, {'to': None, 'listed_by_mume_only': True})
        target['look'] = e['look']
        target['look_kind'] = e.get('look_kind', '')
        if e.get('look_uncertain'):
            target['look_uncertain'] = True
        if e.get('look_door'):
            target['look_door'] = e['look_door']
        if e.get('door') and not target.get('door'):
            target['door'] = e['door']
        if not e.get('listed'):
            target['listed'] = False
    return out


def cmd_prepare(a):
    rr = reading()
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    ids = zone_rooms(mm, a.zone)
    if not ids:
        sys.exit('no room of the export is in the area %r' % a.zone)
    rec = read_scout(scout_path(a))
    # Breadth-first from the zone's best-connected room, within the zone (room_reading's select), then whatever the
    # walk did not reach.
    seed = max(ids, key=lambda i: (len(exit_dirs(mm[i])), -i))
    order = rr.select(mm, keys, seed, len(ids), rr.area_of(mm, seed))
    order += [i for i in ids if i not in set(order)]
    os.makedirs(a.out_dir, exist_ok=True)
    batches, merged = 0, 0
    for start in range(0, len(order), a.count):
        part = order[start:start + a.count]
        records = []
        for i in part:
            out = rr.record(mm, keys, i)
            scouted = rec.get('mume:' + mm[i]['server']) if mm[i]['server'] else None
            if scouted:
                merge_scout(out, scouted, mm[i]['desc'])
                merged += 1
            records.append(out)
        batch = {'schema': rr.SCHEMA, 'zone': a.zone, 'scout': os.path.basename(scout_path(a)),
                 'map': {'file': rr.pm.map_seed.file_name(a.map), 'sha1': rr.pm.file_hash(a.map, 'sha1')}, 'rooms': records}
        batches += 1
        path = os.path.join(a.out_dir, '%s-%03d.json' % (slug(a.zone), batches))
        with open(path, 'w', encoding='utf-8') as f:
            json.dump(batch, f, ensure_ascii=False, indent=1)
    print('%s: %d rooms in %d batches -> %s; %d with a scouting record (%s)' % (
        a.zone, len(order), batches, a.out_dir, merged, scout_path(a)))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    z = sub.add_parser('zones')
    z.add_argument('--map', required=True)
    z.add_argument('--suggest', action='store_true')
    p = sub.add_parser('progress')
    p.add_argument('--map', required=True)
    p.add_argument('--zone', required=True)
    p.add_argument('--scout')
    p.add_argument('--show', type=int, default=15)
    b = sub.add_parser('prepare')
    b.add_argument('--map', required=True)
    b.add_argument('--zone', required=True)
    b.add_argument('--scout')
    b.add_argument('--out-dir', required=True)
    b.add_argument('--count', type=int, default=20)
    a = ap.parse_args(argv)
    return {'zones': cmd_zones, 'progress': cmd_progress, 'prepare': cmd_prepare}[a.cmd](a) or 0


if __name__ == '__main__':
    sys.exit(main())
