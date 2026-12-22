"""Model substitutions shared by the room panel and the per-piece census."""
import collections
import json
from pathlib import Path

import room_record_checks as chk

KINDS = ('slab', 'portal_arch', 'town_house', 'interior', 'icon', 'storeys')
SETTLEMENTS = {'town', 'village', 'city', 'ruin', 'ruins'}
SPECIAL = SETTLEMENTS | {'tower', 'temple', 'chapel', 'castle', 'fort', 'keep', 'tent', 'bridge', 'ship', 'mine', 'cave'}
LIMITS = Path(__file__).resolve().parents[1] / 'tests' / 'room_fallbacks.json'


def portal_choice(portal, reading):
    """Report a conflict with the place itself, never a guess from an absent model."""
    piece = portal.get('piece')
    if portal.get('by') == 'hand' or portal.get('model') or portal.get('hand_front') or not piece:
        return None
    if portal.get('entrance_piece'):
        if portal.get('entrance_fallback'):
            return 'storeys', portal['entrance_piece'], portal['entrance_fallback']
        return None
    if portal.get('by') != 'front':
        return None
    wanted = reading.get('type')
    if not wanted:
        return None
    if piece in ('arch', 'portal') and wanted in SETTLEMENTS:
        return 'portal_arch', piece, wanted
    if piece in ('hut', 'house') and wanted in SPECIAL:
        return 'town_house', piece, wanted
    if piece in ('tower', 'town', 'village', 'ship') and wanted in SPECIAL and piece != wanted:
        if piece in ('town', 'village') and wanted in SETTLEMENTS:
            return None
        return 'icon', piece, wanted
    return None


def placements(ctx, reading, cave):
    found = {}

    def add(slot, kind, drawn, wanted, direction=''):
        found[slot] = dict(slot=slot, kind=kind, drawn=drawn, wanted=wanted, direction=direction)

    if cave and chk.cave_state(ctx)['state'] == 'disagree':
        add('room:' + ctx.id, 'interior', 'worked walls', 'natural cave')
    exits = (reading or {}).get('exits') or {}
    for row in ctx.edge_rows:
        edge, direction = row['edge'], row['dir']
        door = ctx.src.doors.get(ctx.id + ':' + direction) or {}
        if door.get('leaf') == 'slab' and not door.get('walled'):
            said = (exits.get(direction) or {}).get('door')
            if isinstance(said, list) and said:
                said = said[0]
            verdict = chk.exit_door(ctx, direction, said if isinstance(said, dict) else {})
            if verdict['state'] == 'disagree':
                add('door:' + edge['key'], 'slab', 'slab', verdict['value'].split('→')[0], direction)
        main = edge.get('portal') or {}
        if not main:
            continue
        for entry in [main] + list(main.get('spaces') or ()):
            face = entry.get('face', 'a')
            if str(edge.get(face)) != ctx.id or edge.get('dir_' + face) != direction:
                continue
            space = entry['space']
            portal = entry if entry is main else dict(entry, **main.get('by_space', {}).get(space, {}))
            choice = portal_choice(portal, ctx.src.instances.get(space, {}))
            if choice:
                add('portal:' + edge['key'] + ':' + space, *choice, direction)
    return [found[key] for key in sorted(found)]


def census(records):
    seen = collections.defaultdict(set)
    rooms = 0
    for record in records:
        rooms += 1
        for item in record['fallbacks']:
            if item['kind'] not in KINDS:
                raise ValueError('unknown fallback kind: ' + item['kind'])
            seen[item['kind']].add(item['slot'])
    if not rooms:
        raise ValueError('no rooms in fallback census')
    return {kind: len(seen[kind]) for kind in KINDS}


def increases(counts, limits):
    if set(counts) != set(KINDS) or set(limits) != set(KINDS):
        raise ValueError('incomplete fallback census or ceilings')
    return {kind: n - limits[kind] for kind, n in counts.items() if n > limits[kind]}


def report(records, room_ids, lower=False):
    seen = set()

    def full_map():
        for record in records:
            if record['id'] in seen:
                raise ValueError('duplicate room in fallback census')
            seen.add(record['id'])
            yield record

    counts = census(full_map())
    if seen != set(room_ids):
        raise ValueError('incomplete map in fallback census')
    limits = json.loads(LIMITS.read_text())
    rises = increases(counts, limits)
    if lower:
        if rises:
            raise ValueError('fallback counts rose: %s' % rises)
        LIMITS.write_text(json.dumps(counts, indent=2) + '\n')
    return {'counts': counts, 'above_ceiling': rises}
