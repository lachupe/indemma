"""Filter frozen contents for the props bake and turn classified fixtures into props."""
from functools import cache
import json
import os
import re
import sys

from bake.inputs import room_reading as rr
from bake.inputs import sky as room_sky
from bake.props import registry as pr

EXCLUDED_AREAS = ('Valinor',)

INPUTS = ('data/items/room_objects.json', 'data/props/contents_kinds.json')


def load_contents():
    """The fixture lines and the nouns' kinds fill() reads: {'lines': {line: [class, noun, kind]}, 'kinds': {noun: registry key}}."""
    out = {'lines': {}, 'also_props': {}, 'kinds': {}}
    for rel, fields in zip(INPUTS, (('lines', 'also_props'), ('kinds',))):
        path = os.path.join(rr.ROOT, rel)
        if os.path.exists(path):
            with open(path, encoding='utf-8') as f:
                data = json.load(f)
                out.update({field: data.get(field, {}) for field in fields})
    return out


@cache
def contents_patterns():
    with open(os.path.join(rr.ROOT, 'data/props/rules.json'), encoding='utf-8') as handle:
        policy = json.load(handle)['frozen_contents']
    return re.compile(policy['dropped']), re.compile(policy['fixed']), re.compile('|'.join(policy['unfixed']))


def eligible_lines(contents, object_lines, portable_lines=()):
    dropped, fixed, unfixed = contents_patterns()
    for raw in contents.splitlines():
        line = raw.strip()
        if not line or line in portable_lines:
            continue
        words = ' '.join(line.lower().split())
        if not dropped.search(words) and (
                object_lines.get(line, ('',))[0] in ('fixture', 'feature')
                or fixed.search(words) or not unfixed.search(words)):
            yield line


def drawn_lines(contents, eligible, also):
    picked = set(eligible)
    for raw in contents.splitlines():
        line = raw.strip()
        if line in picked or line in also:
            yield line


def seen_roofed(ctx):
    return bool(ctx['seen'].get('roofed'))


def fill(self, ctx, read, kind_of, item_name):
    if not read or not self.contents['lines'] or ctx['room'].get('area') in EXCLUDED_AREAS:
        return
    bake = sys.modules[type(self).__module__]
    roofed = room_sky.covered(room_sky.of_room(ctx['room'])) or seen_roofed(ctx)
    r, seen = ctx['r'], ctx['seen']
    have = {kind_of(it['prop']) for it in r.items}
    also = self.contents.get('also_props', {})
    for line in drawn_lines(ctx['room'].get('contents') or '', ctx['contents_lines'], also):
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
        if kind in ('corpse', 'bones'):
            kind, look = bake.corpse_look(kind, {'kind': noun, 'what': line}, ctx['key'])
        if kind in have or kind in seen.get('suppress', ()) or kind in bake.FRONTAGE_KINDS + ('bridge',) or \
                (kind in bake.UNDER_A_ROOF_NOT and roofed):
            continue
        have.add(kind)
        self.contents_filled[kind] += 1
        self.words['filled'][kind] += 1
        r.items.append({'_read': read, 'prop': item_name(kind, look, ''), 'origin': 'words', 'builder': end['builder'],
                        'source': 'words', 'rule': 'contents',
                        'evidence': 'contents: %s' % line})
