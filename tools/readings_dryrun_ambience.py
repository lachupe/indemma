#!/usr/bin/env python3
"""Dry run, a proposal of docs/current/map-knowledge.md, "The generated layers": the ambience rows (fog, particles, sound, wind, light look,
ground cover) gathered into places, bridging gaps of --gap rooms, ("zones") in one area, as the proposal applies them. Nothing is written but the
tables.

The rows cluster by place (readings-analysis: neighbours share them 3 to 16 times more often than chance), so the
proposal applies them per place, not per room: rooms with a row of one channel (fog, sound ...) are joined through
their exits into places, a place of one room borrows nothing, and each place gets one setting a channel: its
commonest value, its share of the place's rooms, and the effect the client would build (a fog volume over the place's
outline, an emitter, an ambient sound loop, a wind strength, a light tint, a ground cover decal set).

Readability over atmosphere (the user's rule): fog is capped so that it never hides the map (the proposed density is
a ceiling, light 0.15 and thick 0.3 of the global fog's range); a light look never darkens below the sky's own floor.

  python3 tools/readings_dryrun_ambience.py [--area=old-forest] [--gap=1]
writes <storage>/readings-proposals/dryrun-ambience.tsv (one line a place and channel) and dryrun-ambience.json.
"""
import collections

import readings_dryrun_common as c

CHANNELS = {
    # channel: (group, name, the effect the client would build, what system it needs)
    'fog': ('ambience', 'fog', 'FogVolume over the place outline (height fog if where=ground/over_water)',
            'per-place FogVolume (Forward+) / a fog card set (Compatibility)'),
    'particles': ('ambience', 'particles', 'GPUParticles3D emitter per room of the place (drips, spray, leaves)',
                  'a place emitter pool, culled by distance'),
    'sound': ('ambience', 'sound', 'a looped AudioStreamPlayer3D at the place centre (side: offset toward it)',
              'NEW: audio bus, sound bank, player pool'),
    'wind': ('ambience', 'wind', 'wind strength uniform for the place (sway, drift, particles)',
             'NEW: a wind uniform in the foliage and grass shaders'),
    'light': ('light', 'look', 'tint / fill multiplier for the place, a lamp per named source',
              'RoomLamp tint per room, a place colour grade'),
    'cover': ('ground', 'cover', 'ground cover decal set (snow, mud, leaves, puddles, ash)',
              'ground_cover.gd per room, today weather only'),
}
FOG_CAP = {'light': 0.15, 'thick': 0.3}


def value_of(channel, v):
    if isinstance(v, dict):
        for k in ('kind', 'source', 'quality', 'cover'):
            if k in v and isinstance(v[k], str):
                extra = ''
                if channel == 'fog':
                    extra = '/%s/%s' % (v.get('density', '?'), v.get('where', '?'))
                if channel == 'sound':
                    extra = '/%s' % v.get('loudness', '?')
                if channel == 'light':
                    extra = ''.join('/%s=%s' % (s, v[s]) for s in ('source', 'tint') if v.get(s))
                return v[k] + extra
        return str(v)[:30]
    return str(v)


def main():
    ap = c.args(__doc__, 'old-forest')
    ap.add_argument('--gap', type=int, default=1, help='rooms without the row a place may bridge (0: touching only)')
    a = ap.parse_args()
    w = c.World(a)
    ids = w.rooms()
    rows, summary_ch = [], {}
    for ch, (group, name, effect, system) in CHANNELS.items():
        have = {}
        for i in ids:
            vals = [value_of(ch, r[2]) for r in w.features(i, group, name) if r[3] in c.QUOTED]
            if vals:
                have[i] = vals
        # a place: the rooms with the row, joined through exits across at most --gap rooms without it
        grown = set(have)
        for _ in range(a.gap):
            grown |= {t for i in grown for t in w.near[i] if t in w.read and w.area.get(t) == a.area}
        places = [[i for i in comp if i in have] for comp in w.places(grown)]
        places = [p for p in places if p]
        places.sort(key=lambda p: (-len(p), p[0]))
        single = 0
        for comp in places:
            words = collections.Counter(v for i in comp for v in have[i])
            top, n = words.most_common(1)[0]
            if len(comp) == 1:
                single += 1
            xs = [w.at(i)[0] for i in comp]
            ys = [w.at(i)[1] for i in comp]
            setting = top
            if ch == 'fog':
                dens = top.split('/')[1] if '/' in top else 'light'
                setting = '%s, density ceiling %.2f' % (top, FOG_CAP.get(dens, 0.15))
            # the rooms around the place that would get the setting faded in (neighbours without the row)
            rim = {t for i in comp for t in w.near[i] if t in w.read and t not in have and w.area.get(t) == a.area}
            rows.append([ch, w.place_name(comp), len(comp), len(rim), setting, '%d/%d' % (n, sum(words.values())),
                         ', '.join('%s %d' % kv for kv in words.most_common(4)), '%d..%d, %d..%d' % (
                             min(xs), max(xs), min(ys), max(ys)), effect, system,
                         ' '.join(str(i) for i in comp[:12]) + (' ...' if len(comp) > 12 else '')])
        summary_ch[ch] = {'rooms with a quoted row': len(have), 'places': len(places),
                          'places of 2+ rooms': len(places) - single, 'single rooms': single,
                          'rooms in places of 2+': sum(len(p) for p in places if len(p) > 1)}
    rows.sort(key=lambda r: (r[0], -r[2]))
    summary = {'area': a.area, 'rooms': len(ids), 'channels': summary_ch}
    c.write(a, 'dryrun-ambience', rows, ['channel', 'place', 'rooms', 'rim rooms (faded in)', 'setting',
                                         'share of rows', 'values', 'x, y extent', 'effect', 'system needed', 'room ids'],
            summary)


if __name__ == '__main__':
    main()
