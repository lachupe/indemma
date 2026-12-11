"""One more reading source of the props bake (FEAT.126, FIX.349): the fixture lines of the map's room contents.
data/items/room_objects.json holds the lines that name a thing which stays (class fixture) and, under also_props, the ones that can be taken and are
drawn as well (a skeleton); data/props/contents_kinds.json maps their nouns to registry keys. Split out of props_bake.py, which may not grow."""
import json
import os
import sys

from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
import props_registry as pr  # noqa: E402

# Areas whose lines are not drawn: Valinor is the Ainur's land, closed to players (the user, 2026-11-03).
EXCLUDED_AREAS = ('Valinor',)

INPUTS = ('data/items/room_objects.json', 'data/props/contents_kinds.json')


def load_contents():
    """The fixture lines and the nouns' kinds fill() reads: {'lines': {line: [class, noun, kind]}, 'kinds': {noun: registry key}}."""
    out = {'lines': {}, 'kinds': {}, 'also': {}}
    for rel, field in (('data/items/room_objects.json', 'lines'), ('data/items/room_objects.json', 'also'), ('data/props/contents_kinds.json', 'kinds')):
        path = os.path.join(rr.ROOT, rel)
        if os.path.exists(path):
            with open(path, encoding='utf-8') as f:
                out[field] = json.load(f).get('also_props' if field == 'also' else field, {})
    return out




def seen_roofed(ctx):
    return bool(ctx['seen'].get('roofed'))


def fill(self, ctx, read, kind_of, item_name):
    """`self` is the Baker. One more reading source (FEAT.126, FIX.349): the room's contents lines that name a thing which stays (the fixture lines
    of data/items/room_objects.json, sorted from the map's contents) draw the registry kind they name, where the room has none
    of it yet; `origin: words` with the line as evidence. A read room only (Q3), a registry that draws the kind (a `none`
    row is the registry's decision), nothing a hand layer suppresses, no frontage kind, no bridge, no tree under a roof, and no room of an excluded area."""
    if not read or not self.contents['lines'] or ctx['room'].get('area') in EXCLUDED_AREAS:
        return
    bake = sys.modules[type(self).__module__]   # the Baker's module holds the placement sets
    roofed = room_sky.covered(room_sky.of_room(ctx['room'])) or seen_roofed(ctx)
    also = self.contents.get('also', {})   # things that can be taken and are drawn as well (a skeleton)
    r, seen = ctx['r'], ctx['seen']
    have = {kind_of(it['prop']) for it in r.items}
    for line in (ctx['room'].get('contents') or '').split('\n'):
        line = line.strip()
        entry = self.contents['lines'].get(line) or (['item'] + list(also[line]) if line in also else None)
        if not entry or entry[0] not in ('fixture', 'item'):
            continue
        noun, said = str(entry[1]), str(entry[2])
        key = ''
        for candidate in (self.contents['kinds'].get(noun, ''), noun.replace(' ', '_'), said):
            if candidate and candidate in self.reg:
                end = pr.final(self.reg, candidate)
                if end is not None and end.get('decision') == 'draw':
                    key = candidate
                    break
        if not key:
            continue
        end = self.row_of(key)
        drawn = pr.drawn_kinds(end)
        if len(drawn) != 1 or drawn[0] not in self.kinds:
            continue
        kind, look = drawn[0], ''
        if kind in ('corpse', 'bones'):   # a skeleton the contents name looks as the readings' words do (corpse_look)
            kind, look = bake.corpse_look(kind, {'kind': noun, 'what': line}, ctx['key'])
        if kind in have or kind in seen.get('suppress', ()) or kind in bake.FRONTAGE_KINDS + ('bridge',) or \
                (kind in bake.UNDER_A_ROOF_NOT and roofed):
            continue   # frontage() places a hut or house; bridges come from the catalogue; no tree under a roof
        have.add(kind)
        self.contents_filled[kind] += 1
        self.words['filled'][kind] += 1
        r.items.append({'_read': read, 'prop': item_name(kind, look, ''), 'origin': 'words', 'builder': end['builder'],
                        'source': 'words', 'rule': 'contents',
                        'evidence': 'contents: %s' % line})
