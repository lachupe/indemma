#!/usr/bin/env python3
"""Scores a land-reading run (readings_land.py, prompt lc-2 or lc-3) against written expectations.

  python3 tools/readings_land.py score --run=RUN --expected=expected.jsonl      (or: python3 tools/lc_score.py RUN expected.jsonl)

expected.jsonl: one line per room {"key", "id", "name", "expected": {field: value}, "why": "..."}. A value is a list of
accepted answers (any one passes), a dict for per-side fields, a [lo, hi] range for ceiling_m, "none" (the field must be
empty) or "any" (the words leave it open: not scored). Fields: form, name_form, cover (the biggest base), accents (any of),
state, sides {dir: [cuts]}, rock, notice (worth), amount (verbatim words), props (every kind named), look (any word),
trees_density, trees_species (all of), trees_age, trees_canopy, trees_edge {dir: [begins|ends]}, enclosure, ceiling_m, floor,
way_in {dir: [hows]}; lc-3: floor_material, builder, road_surface, road_verge (any of), accent_size {accent: [sizes]}. For
floor_material and builder an expected list holding "unknown" also passes when the reader wrote nothing; road_surface needs a
road row ("none": no road row). It scores the CHECKED answers (what merge would keep). Prints, per field, pass / fail counts and the
failing rooms with expected and got. Standard library only."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))


def top_base(a):
    rows = [r for r in a['cover']['base'] if r[0] != 'unknown']
    return max(rows, key=lambda r: r[1])[0] if rows else None


def amounts(a):
    out = [r[1] for r in a['cover']['accents'] if r[1]] + [r[1] for r in a['props'] if r[1]]
    return [x.lower() for x in out]


def trees(a, i):
    t = a.get('trees')
    return t[i] if t else None


def any_in(accepted, values):
    return any(v in accepted for v in values)


def sub(wanted, have):
    return any(w.lower() in h.lower() or h.lower() in w.lower() for h in have for w in wanted)


def per_side(e, got):
    return all(d in got and got[d] in v for d, v in e.items())


# field -> (got(a) -> value, match(e, got) -> bool); `none` is tested by `empty(got)` first
FIELDS = {
    'form': (lambda a: a['form'][0] if 'form' in a else None, lambda e, g: g in e),
    'name_form': (lambda a: a['name_facts']['form'][0] if 'form' in a['name_facts'] else None, lambda e, g: g in e),
    'cover': (top_base, lambda e, g: g in e),
    'accents': (lambda a: [r[0] for r in a['cover']['accents']], lambda e, g: any_in(e, g)),
    'state': (lambda a: a['cover']['state'] if a['cover']['state'] != 'unknown' else None, lambda e, g: g in e),
    'sides': (lambda a: {d: r[0] for d, r in a['sides'].items()}, per_side),
    'rock': (lambda a: a['rock'][0] if 'rock' in a and a['rock'][0] != 'unknown' else None, lambda e, g: g in e),
    'notice': (lambda a: a['notice'][2] if 'notice' in a else None, lambda e, g: g in e),
    'amount': (amounts, lambda e, g: sub(e, g)),
    'props': (lambda a: [r[0] for r in a['props']], lambda e, g: all(sub([w], g) for w in e)),
    'look': (lambda a: [w for r in a['props'] if r[2] for w in (r[2] if isinstance(r[2], list) else [r[2]])],
             lambda e, g: sub(e, g)),
    'trees_density': (lambda a: trees(a, 0) if trees(a, 0) != 'none' else None, lambda e, g: g in e),
    'trees_species': (lambda a: trees(a, 1) or None, lambda e, g: all(sub([w], g) for w in e)),
    'trees_age': (lambda a: trees(a, 2) if trees(a, 2) != 'unknown' else None, lambda e, g: g in e),
    'trees_canopy': (lambda a: trees(a, 3) if trees(a, 3) != 'unknown' else None, lambda e, g: g in e),
    'trees_edge': (lambda a: trees(a, 4) or None, per_side),
    'enclosure': (lambda a: a['enclosure'][0] if 'enclosure' in a else None, lambda e, g: g in e),
    'ceiling_m': (lambda a: a['ceiling_m'][0] if 'ceiling_m' in a else None, lambda e, g: e[0] <= g <= e[1]),
    'floor': (lambda a: a['floor'][0] if 'floor' in a else None, lambda e, g: g in e),
    'way_in': (lambda a: {d: r[0] for d, r in a['way_in'].items() if r[0] != 'unknown'} or None, per_side),
    'floor_material': (lambda a: a['floor'][1] if 'floor' in a and a['floor'][1] != 'unknown' else None, lambda e, g: g in e),
    'builder': (lambda a: a['builder'][0] if a.get('builder') and a['builder'][0] != 'unknown' else None, lambda e, g: g in e),
    'road_surface': (lambda a: a['road']['surface'][0] if a.get('road') else None, lambda e, g: g in e),
    'road_verge': (lambda a: [r[0] for r in a['road']['verge']] if a.get('road') else None, lambda e, g: any_in(e, g)),
    'accent_size': (lambda a: {r[0]: r[2] for r in a['cover']['accents']} or None, per_side),
}
SILENT_IS_UNKNOWN = ('floor_material', 'builder')   # "unknown" expected: nothing written passes too
# a way_in that is expected to be "unknown" passes when the reader wrote unknown or nothing: see judge()


def judge(field, e, a):
    """(verdict 'pass'|'fail'|'skip', got)."""
    if e == 'any' or e is None:
        return 'skip', None
    got = FIELDS[field][0](a)
    if e == 'none':
        return ('pass' if got in (None, [], {}) else 'fail'), got
    if field == 'way_in':
        want = {d: v for d, v in e.items() if 'unknown' not in v}
        loose = {d: v for d, v in e.items() if 'unknown' in v}
        have = {d: r[0] for d, r in a['way_in'].items()}
        ok = per_side(want, have) and all(have.get(d, 'unknown') in v for d, v in loose.items())
        return ('pass' if ok else 'fail'), have
    if field == 'accents':      # an accent the reader listed as a prop instead ("Boulders lie in a circle") is the same thing found
        got = got + [r[0] for r in a['props']]
        return ('pass' if any_in(e, got) or sub(e, got) else 'fail'), got
    if got is None:
        if field in SILENT_IS_UNKNOWN and 'unknown' in e:
            return 'pass', None
        return 'fail', None
    return ('pass' if FIELDS[field][1](e, got) else 'fail'), got


def score(answers, expected):
    """({field: {'pass': n, 'fail': n, 'skip': n}}, [(field, key, name, expected, got, why)], [keys with no answer],
    {unknown field: [keys]}). A field the scorer does not know is listed and skipped, never fatal."""
    table = {f: {'pass': 0, 'fail': 0, 'skip': 0} for f in FIELDS}
    fails, silent, unknown = [], [], {}
    for row in expected:
        a = answers.get(row['key'])
        for field, e in row['expected'].items():
            if field not in FIELDS:
                unknown.setdefault(field, []).append(row['key'])
                continue
            if a is None:
                verdict, got = ('skip', None) if e in ('any', None) else ('fail', 'no answer')
            else:
                verdict, got = judge(field, e, a)
            table[field][verdict] += 1
            if verdict == 'fail':
                fails.append((field, row['key'], row.get('name'), e, got, row.get('why')))
        if a is None:
            silent.append(row['key'])
    return table, fails, silent, unknown


def load_expected(path):
    with open(path, encoding='utf-8') as f:
        return [json.loads(line) for line in f if line.strip()]


def render(table, fails, silent, unknown=None):
    lines = ['%-14s %5s %5s %5s' % ('field', 'pass', 'fail', 'skip')]
    for f, c in table.items():
        if c['pass'] + c['fail']:
            lines.append('%-14s %5d %5d %5d' % (f, c['pass'], c['fail'], c['skip']))
    total_p = sum(c['pass'] for c in table.values())
    total_f = sum(c['fail'] for c in table.values())
    lines.append('%-14s %5d %5d' % ('all scored', total_p, total_f))
    if silent:
        lines.append('no answer: %s' % ', '.join(silent))
    for field, keys in sorted((unknown or {}).items()):
        lines.append('skipped, unknown field %s: %s' % (field, ', '.join(keys)))
    last = None
    for field, key, name, e, got, why in sorted(fails, key=lambda x: (x[0], x[1])):
        if field != last:
            lines.append('\n-- %s' % field)
            last = field
        lines.append('  %s %s: expected %s, got %s' % (key, name or '', json.dumps(e, ensure_ascii=False),
                                                       json.dumps(got, ensure_ascii=False)))
    return '\n'.join(lines)


def run(run_dir, expected_path):
    import readings_land as rl
    result = rl.check_run(run_dir)
    table, fails, silent, unknown = score(result['answers'], load_expected(expected_path))
    print(render(table, fails, silent, unknown))
    return 0


if __name__ == '__main__':
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    sys.exit(run(sys.argv[1], sys.argv[2]))
