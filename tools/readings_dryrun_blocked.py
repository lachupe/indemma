#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the readings' blocked sides and cliffs as the per-room
`boundaries` override (MapPresentation.boundary(), tools/found_gd/rooms/map_presentation.gd), in one area. Nothing is written
but the table.

For every quoted `["blocked", side, by, basis, quote]` row on a compass side (north, east, south, west):
  - the side today: an exit (the reading is then wrong or describes the land beyond: listed, not applied) or closed,
    and the kind MapPresentation.boundary() gives it today (the Godot word dump of FEAT.126 stage 2 (tools/bake_props.gd, gone with FEAT.606)'s dump when it was made,
    else closed_kind()'s terrain table copied here);
  - the kind the reading's `by` maps to among the four kinds the override knows today (stone, rock, hedge, none),
    and the NEW kind it would want where none fits (cliff, thorns, fence, wood, water);
  - a hand entry in data/overlays/readings.json or spaces.json for the side wins (shown);
  - whether the change shows: the mapped kind differs from today's.
A row on a diagonal side, or on up/down, is counted, not mapped (the override has four sides).

  python3 tools/readings_dryrun_blocked.py [--area=road-to-fornost]
writes <storage>/readings-proposals/dryrun-blocked.tsv and .json.
"""
import collections
import json
import os

import readings_dryrun_common as c
from bake.shared import exit_rule  # noqa: E402  (readings_dryrun_common put the project on the path)

SIDES = {'north': 'n', 'east': 'e', 'south': 's', 'west': 'w'}
# by -> (kind today's override can take, the new kind it would want or '')
MAP = {
    'cliff': ('rock', 'cliff'), 'chasm': ('rock', 'cliff'), 'gorge': ('rock', 'cliff'), 'ravine': ('rock', 'cliff'),
    'rock': ('rock', ''), 'rocks': ('rock', ''), 'boulders': ('rock', ''), 'rubble': ('rock', ''), 'scree': ('rock', ''),
    'mountain': ('rock', ''), 'mountains': ('rock', ''), 'hills': ('rock', ''), 'hill': ('rock', ''),
    'slope': ('rock', ''), 'bank': ('rock', ''), 'ridge': ('rock', ''),
    'wall': ('stone', ''), 'walls': ('stone', ''), 'ruins': ('stone', ''), 'building': ('stone', ''),
    'palisade': ('stone', 'fence'), 'fence': ('hedge', 'fence'),
    'hedge': ('hedge', ''), 'thorns': ('hedge', 'thorns'), 'brambles': ('hedge', 'thorns'), 'brush': ('hedge', ''),
    'bushes': ('hedge', ''), 'thicket': ('hedge', 'thorns'), 'undergrowth': ('hedge', ''),
    'forest': ('hedge', 'wood'), 'trees': ('hedge', 'wood'), 'woods': ('hedge', 'wood'),
    'river': ('none', 'water'), 'water': ('none', 'water'), 'marsh': ('none', 'water'), 'swamp': ('none', 'water'),
    'lake': ('none', 'water'), 'stream': ('none', 'water'),
}
ROCKY = ('HILLS', 'MOUNTAINS', 'TUNNEL', 'CAVERN', 'WATER', 'RAPIDS', 'SHALLOW', 'UNDERWATER')


def closed_kind(room):
    """MapPresentation.closed_kind() by terrain alone (indoors decided by terrain: INDOORS, TUNNEL, CAVERN)."""
    t = room['terrain']
    if t in ('TUNNEL', 'CAVERN'):
        return 'rock'
    if t in ('CITY', 'INDOORS'):
        return 'stone'
    return 'rock' if t in ROCKY else 'hedge'


def main():
    a = c.args(__doc__, 'road-to-fornost').parse_args()
    w = c.World(a)
    hand = {}
    for name in ('readings.json', 'layout_hand.json'):
        path = os.path.join(c.rr.ROOT, 'data', 'overlays', name)
        rooms = json.load(open(path, encoding='utf-8')).get('rooms', {})
        for k, v in rooms.items():
            if isinstance(v, dict) and v.get('boundaries'):
                hand.setdefault(k, {}).update({s: '%s (%s)' % (kind, name) for s, kind in v['boundaries'].items()})
    now = c.today()
    rows, census, by_word, new_kind = [], collections.Counter(), collections.Counter(), collections.Counter()
    for i in w.rooms():
        room = w.mm[i]
        for row in w.features(i, 'blocked'):
            side, by, basis = str(row[1]).lower(), str(row[2]).lower().strip(), row[3]
            if basis not in c.QUOTED:
                census['not quoted: dropped'] += 1
                continue
            ev = ([e for e in row[4:] if isinstance(e, str)] or [''])[0]
            d = SIDES.get(side)
            if not d:
                census['diagonal or vertical side: counted only'] += 1
                continue
            word = by.split()[-1] if by else ''
            kind, want = MAP.get(by, MAP.get(word, ('', '')))
            by_word[by] += 1
            has_exit = d in room['exs'] and exit_rule.is_exit(room['xf'].get(d, ()))
            today = 'exit' if has_exit else closed_kind(room)
            if not has_exit and i in now:
                today = now[i]['sides'][side]['kind']     # the game's own answer (readings_dryrun_today.gd)
            key = w.keys[i]
            if has_exit:
                outcome = 'an exit there: not applied (the land beyond; a relief cue at most)'
            elif side in hand.get(key, {}):
                outcome = 'hand wins: ' + hand[key][side]
            elif not kind:
                outcome = 'by off the map list: needs a word'
            elif kind == today and not want:
                outcome = 'same as today'
            elif kind == today:
                outcome = 'same kind today; the new kind %s would show it' % want
            else:
                outcome = 'changes: %s -> %s' % (today, kind)
            census[outcome.split(':')[0].split(';')[0]] += 1
            if want and not has_exit:
                new_kind[want] += 1
            rows.append([i, key, room['name'], room['terrain'], side, by, basis, ev[:70], today, kind, want, outcome,
                         '%d,%d' % tuple(room['at'][:2])])
    summary = {'area': a.area, 'rooms in the area': len(w.rooms()), 'blocked rows (quoted, compass)': len(rows),
               'rooms with a row': len({r[0] for r in rows}), 'outcome': dict(census),
               'by (top)': dict(by_word.most_common(15)), 'new kinds wanted (closed sides)': dict(new_kind)}
    c.write(a, 'dryrun-blocked', rows, ['id', 'key', 'room', 'terrain', 'side', 'by', 'basis', 'evidence', 'today',
                                        'override kind', 'new kind wanted', 'outcome', 'x,y'], summary)


if __name__ == '__main__':
    main()
