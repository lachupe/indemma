#!/usr/bin/env python3
"""The prop-kind registry (FEAT.126 stages 0-1): the one loader of data/props/registry.json.

The registry has a row for every kind the stored readings (data/world/readings) can name: a prop's kind, `row:<category>.<sub>`
for the prop-naming feature rows, `exit:<kind>` for exit kinds, and every client kind of data/props/rules.json. Each row is
one decision (draw, alias, system, crowd, loose, skip, reread, none, undecided); the file's _comment says what each means.
tests/test_props_registry.py fails on any reading kind with no row. Nothing at run time reads the registry yet.

  python3 -m bake.props.registry            the decision counts, the reading kinds with no row and the problems
"""
import collections
import json
import os
import re

from bake.inputs import room_reading as rr  # noqa: E402

REGISTRY = os.path.join(rr.ROOT, 'data', 'props', 'registry.json')
RULES = os.path.join(rr.ROOT, 'data', 'props', 'rules.json')
DECISIONS = ('draw', 'alias', 'system', 'crowd', 'loose', 'skip', 'reread', 'none', 'undecided')
BUILDERS = ('props', 'opening', 'frontage', 'rug', 'dressing', 'ceiling')
ROW_CATEGORIES = ('vegetation', 'forage', 'built')
EXTRA_ROWS = (('life', 'signs_of_life'), ('relief', 'boulders'), ('relief', 'rock'))


def norm(name):
    return str(name).strip().lower().replace(' ', '_').replace('-', '_')


def load(path=REGISTRY):
    with open(path, encoding='utf-8') as f:
        return json.load(f)['kinds']


def flag_sets(path=REGISTRY):
    """{'mob:FLAG' | 'load:FLAG': set} -- the furniture set the bake adds for a game flag (tools/props_bake.py)."""
    with open(path, encoding='utf-8') as f:
        return {k: v for k, v in json.load(f).get('flag_sets', {}).items() if not k.startswith('_')}


def set_problems(sets, reg, client):
    """A flag set's kinds must be drawn rows of the registry and kinds of rules.json; 2-4 items a room."""
    bad = []
    for flag, spec in sets.items():
        if not re.match(r'^(mob|load):[A-Z_]+$', flag):
            bad.append('%s: not mob:FLAG or load:FLAG' % flag)
        lists = [spec['kinds']] if 'kinds' in spec else [spec.get('indoor') or [], spec.get('outdoor') or []]
        for slots in lists:
            if len(slots) > 4:
                bad.append('%s: %d items, a set is at most 4' % (flag, len(slots)))
            for slot in slots:
                for name in (slot if isinstance(slot, list) else [slot]):
                    kind = name.split(':', 1)[0]
                    row = reg.get(kind)
                    if kind not in client or row is None or row.get('decision') != 'draw' or row.get('builder') != 'props':
                        bad.append('%s: %r is not a drawn props kind' % (flag, name))
        if not spec.get('why'):
            bad.append('%s: no why' % flag)
    return bad


def client_kinds(path=RULES):
    with open(path, encoding='utf-8') as f:
        return set(json.load(f)['kinds'])


def reading_kinds(readings):
    """{registry key: count} of what readings (key -> stored reading) can name: prop kinds, prop-naming rows, exit kinds."""
    out = collections.Counter()
    for r in readings.values():
        for p in r.get('props') or []:
            if isinstance(p, dict):
                out[norm(p.get('kind', ''))] += 1
        for f in r.get('features') or []:
            if len(f) > 1 and (f[0] in ROW_CATEGORIES or (f[0], f[1]) in EXTRA_ROWS):
                out['row:%s.%s' % (f[0], f[1])] += 1
        for e in (r.get('exits') or {}).values():
            if isinstance(e, dict) and isinstance(e.get('kind'), list) and e['kind']:
                out['exit:' + norm(e['kind'][0])] += 1
    return out


def stored():
    return rr.stored_readings([rr.READINGS])


def final(reg, key, seen=()):
    """The row an alias chain ends in (None when it loops or ends nowhere)."""
    row = reg.get(key)
    if row is None or key in seen:
        return None
    return final(reg, row['to'], seen + (key,)) if row['decision'] == 'alias' else row


def drawn_kinds(row):
    return [row['kind']] if 'kind' in row else list(row.get('kinds') or [])


def worded_kind(row, text):
    """The client kind of the row's `by_word` ({client kind: pattern}) the words `text` name first, '' where they name none."""
    return next((kind for kind, words in row.get('by_word', {}).items() if re.search(r'\b(?:%s)\b' % words, text)), '')


def harvested(row, answer):
    """Whether the reread's `answer` row is the goods (`goods`) of what the reading's `row` says grows (`grows`): the plant is drawn."""
    return bool(row.get('grows') and answer and answer.get('goods'))


def problems(reg, client):
    """Rule violations of the registry itself (not of any reading)."""
    bad = []
    for key, row in reg.items():
        d = row.get('decision')
        if d not in DECISIONS:
            bad.append('%s: decision %r' % (key, d))
        elif d == 'draw':
            kinds = drawn_kinds(row)
            if not kinds or any(k not in client for k in kinds):
                bad.append('%s: draw names %r, not a kind of rules.json' % (key, kinds))
            for k in row.get('by_word', {}):
                if k not in client:
                    bad.append('%s: by_word names %r, not a kind of rules.json' % (key, k))
            if row.get('builder') not in BUILDERS:
                bad.append('%s: draw with builder %r' % (key, row.get('builder')))
        elif d == 'alias':
            end = final(reg, row.get('to', ''))
            if end is None or end['decision'] != 'draw':
                bad.append('%s: alias to %r does not end in a draw' % (key, row.get('to')))
        elif d in ('system',) and not row.get('owner'):
            bad.append('%s: system with no owner' % key)
        elif d in ('crowd', 'loose', 'skip', 'reread', 'system', 'none') and not row.get('why'):
            bad.append('%s: %s with no reason' % (key, d))
        if d == 'none' and not (row.get('sort') and row.get('queue')):
            bad.append('%s: none with no sort or queue' % key)
    return bad


if __name__ == '__main__':
    reg = load()
    counts = collections.Counter(r['decision'] for r in reg.values())
    print('rows', len(reg), dict(counts))
    missing = [k for k in reading_kinds(stored()) if k not in reg]
    print('reading kinds with no row:', len(missing), missing[:20])
    for line in problems(reg, client_kinds()) + set_problems(flag_sets(), reg, client_kinds()):
        print('PROBLEM', line)
