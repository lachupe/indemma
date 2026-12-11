#!/usr/bin/env python3
"""The instances table (FEAT.224 R1, the FEAT.224 entrances plan, "R1 design"): per space (every
space of found.json and layout_hand.json with a way in: a portal way, a climb, a stair, a way down), its TYPE, every
ENTRANCE (room outside, side, kind, what it is set into, facing, door, group) and the RECIPE the bake lays it with
(RECIPES: what each changes in the land, edges, sides and props steps). A rule pass decides the rows the names, icons,
kinds and the stored room readings (rr-6) make obvious; a reading (prompt in indemma-knowledge,
prompts/instances-in1-2026-11-10.md) the rest. Nothing in the game reads this tool's output; the bake will read the
merged table. The gather and the rule pass live in bake/planes/instance_rules.py (the bake's site step, bake/planes/sites.py, runs them);
this tool keeps the reading's prepare, check and show.

  python3 tools/readings_instances.py gather OUT [--world=data/world] [--map=M]
      OUT (JSON): one record per space with its rooms' names and readings, its `members` (room ids) and, per way in,
      both rooms' words, the door's name and flags, the room outside's other exits and closed sides, the bake's portal
      fields. Spaces a hand rejected are left out; a way out of a child space into its parent is the child's, not an
      entrance of the parent. The group reading (reading v2, prompt gri-N) is tools/readings_instances_group.py.
  python3 tools/readings_instances.py rules GATHERED OUT
      OUT (JSON): the rule pass, a row per space, with `doubt` where a reading must decide. Prints the census.
  python3 tools/readings_instances.py prepare GATHERED RUN [--rules=FILE] [--spaces=FILE] [--prompt=FILE]
                                              [--model=claude-sonnet-5-5] [--effort=low] [--group=4]
      a run folder for tools/claude_batch.py: the doubtful spaces (or those --spaces lists), --group a request.
  python3 tools/readings_instances.py check GATHERED RUN [--rules=FILE] --out=TABLE
      checks every answer (closed vocabularies, quotes verbatim in the place's own words, a row per entrance, no cave
      mouth set into open ground; HIDDEN from the map) and writes TABLE: the rule rows, the valid reading rows over them.
  python3 tools/readings_instances.py show TABLE [--gathered=G] [--spaces=FILE]
      the rows in game terms (the pilot table), Markdown.

The row: {"space", "name", "type", "variant", "culture", "type_by" (rule|reading), "conf", "recipe", "icon" (the
type's generic symbol when the space has none), "entrances": [{"way" (edge key), "room" (outside room id), "side" (n e
s w u d of the outside room), "kind", "set_into", "facing" (from inside out), "door" (none, leaf, hidden), "leaf",
"frame", "size", "closed_side" (true: an opening in a closed side; false: free-standing), "group" (entrances of one
building share it)}], "land", "notes", "doubt": [...], "reader"}.
"""
import argparse
import collections
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402

from bake.planes.instance_rules import *  # noqa: E402,F401,F403  (the rule pass and its vocabularies, moved to the bake)
from bake.planes.instance_rules import ROOT  # noqa: E402
from bake.inputs.instance_types import TYPES  # noqa: E402

DEFAULT_PROMPT = os.path.join(store_paths.sibling_checkout('indemma-knowledge'), 'prompts', 'instances-in1-2026-11-10.md')
PROMPT_NAME = 'in-1'
MODEL = 'claude-sonnet-5-5'
OUT_PER_SPACE = 260          # an answer line, measured on the pilot

# --- prepare, check, show -------------------------------------------------------------------------------------------

def split_prompt(text):
    m = re.search(r'\bin-\d+\b', text.split('\n', 1)[0])
    body = text.split('\n---\n', 1)
    if not m or len(body) != 2:
        raise SystemExit('the prompt needs its version (in-N) in the heading and a --- line before the reader\'s part')
    return m.group(0), body[1].lstrip('\n')


def reader_record(rec, rule):
    """A place as the reader gets it: the gathered words, the map's guess and the rule's, every entrance."""
    out = {k: rec[k] for k in ('space', 'name', 'rooms', 'storeys', 'names', 'place_kinds', 'materials', 'built_by',
                               'state') if rec.get(k)}
    out['map'] = {k: rec[k] for k in ('kind', 'icon', 'family', 'display') if rec.get(k)}
    out['rule'] = {'type': rule['type'], 'variant': rule['variant'], 'recipe': rule['recipe'],
                   'entrances': [[e['kind'], e['set_into']] for e in rule['entrances']]}
    ents = []
    for e in rec['entrances']:
        row = {k: e[k] for k in ('way', 'side', 'way_kind', 'door', 'door_flags', 'exit_flags') if e.get(k)}
        row['outside'] = {k: v for k, v in e['outside'].items() if k not in ('id', 'at')}
        row['inside'] = {k: v for k, v in e['inside'].items() if k not in ('id', 'at', 'relief', 'landform')}
        if e.get('others'):
            row['others'] = e['others']
        ents.append(row)
    out['entrances'] = ents
    return out


def cmd_prepare(a):
    gathered = {r['space']: r for r in store_paths.read_json(a.gathered)}
    rules = {r['space']: r for r in (store_paths.read_json(a.rules) if a.rules else
                                     [rule_row(r) for r in gathered.values()])}
    if a.spaces:
        with open(a.spaces, encoding='utf-8') as handle:
            want = [w.split('#')[0].strip() for w in handle if w.split('#')[0].strip()]
    else:
        want = [s for s, r in sorted(rules.items()) if r['doubt']]
    missing = [s for s in want if s not in gathered]
    if missing:
        raise SystemExit('not gathered: %s' % ', '.join(missing))
    with open(a.prompt, encoding='utf-8') as handle:
        version, system = split_prompt(handle.read())
    os.makedirs(os.path.join(a.run, 'in'), exist_ok=True)
    with open(os.path.join(a.run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(system)
    requests, manifest = [], {}
    for k in range(0, len(want), a.group):
        rid = 'inst-%04d' % (k // a.group + 1)
        lines = [json.dumps(reader_record(gathered[s], rules[s]), ensure_ascii=False) for s in want[k:k + a.group]]
        with open(os.path.join(a.run, 'in', rid + '.txt'), 'w', encoding='utf-8') as handle:
            handle.write('\n'.join(lines) + '\n')
        requests.append({'id': rid, 'file': 'in/%s.txt' % rid})
        manifest[rid] = want[k:k + a.group]
    with open(os.path.join(a.run, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(json.dumps(r) + '\n' for r in requests))
    store_paths.write_json(os.path.join(a.run, 'manifest.json'), manifest)
    store_paths.write_json(os.path.join(a.run, 'job.json'), {
        'model': a.model, 'effort': a.effort, 'max_tokens': 6000, 'system_file': 'system.txt',
        'out_tokens': OUT_PER_SPACE * a.group, 'prompt': version,
        'note': 'FEAT.224 instances reading %s: %d places' % (version, len(want))})
    print('%s: %d places in %d requests (prompt %s)' % (a.run, len(want), len(requests), version))


def place_text(rec):
    parts = [rec['name']] + rec['names']
    for e in rec['entrances']:
        for room in (e['outside'], e['inside']):
            parts += [room['name'], room['text']]
    return fold(' '.join(parts))


def snap(conf):
    """A reader's confidence on the scale (0.9, 0.7, 0.4, 0.2): readers write 0.8 or 0.5 as well."""
    if not isinstance(conf, (int, float)) or isinstance(conf, bool):
        return 0.2
    return 0.9 if conf >= 0.85 else 0.7 if conf >= 0.6 else 0.4 if conf >= 0.35 else 0.2


def check_quote(text, quote):
    q = fold(quote).strip(' .,;:!?"\'')
    return bool(q) and len(q.split()) <= 14 and q in text


def check_line(rec, answer):
    """(the checked row or None, problems)."""
    problems = []
    if answer.get('type') not in TYPES:
        return None, ['type %r' % answer.get('type')]
    text = place_text(rec)
    conf = snap(answer.get('conf'))
    if conf > 0.2 and not check_quote(text, answer.get('quote', '')):
        problems.append('type quote not verbatim: %r' % answer.get('quote'))
        conf = 0.2
    variant = answer.get('variant') or ''
    if variant and variant not in VARIANTS.get(answer['type'], ()):
        problems.append('variant %r' % variant)
        variant = ''
    culture = answer.get('culture') or ''
    if culture not in CULTURES:
        problems.append('culture %r' % culture)
        culture = ''
    recipe = answer.get('recipe')
    if recipe not in RECIPES or recipe == 'landmark_building':
        problems.append('recipe %r' % recipe)
        recipe = None
    ents = answer.get('entrances') or []
    by_way = {e.get('way'): e for e in ents if isinstance(e, dict)}
    rows = []
    for e in rec['entrances']:
        got = by_way.get(e['way'])
        if not got:
            problems.append('no row for %s' % e['way'])
            rows.append(None)
            continue
        bad = [f for f, vocab in (('kind', KINDS), ('set_into', SET_INTO), ('door', DOORS), ('leaf', LEAVES),
                                  ('size', SIZES)) if got.get(f, '') not in vocab]
        if bad or not isinstance(got.get('closed_side'), bool) or not isinstance(got.get('group'), int):
            problems.append('%s: vocabulary %s' % (e['way'], ','.join(bad) or 'closed_side/group'))
            rows.append(None)
            continue
        if got['kind'] == 'cave_mouth' and got['set_into'] in ('open', 'building', 'wall'):
            problems.append('%s: a cave mouth set into %s' % (e['way'], got['set_into']))
            rows.append(None)
            continue
        econf = snap(got.get('conf'))
        if econf > 0.2 and not check_quote(text, got.get('quote', '')):
            problems.append('%s: quote not verbatim' % e['way'])
            econf = 0.2
        hidden = 'HIDDEN' in e['door_flags'] or 'HIDDEN' in e['exit_flags'] or e['way_kind'] == 'hidden'
        door = 'hidden' if hidden else got['door'] if got['door'] != 'hidden' else 'leaf'
        rows.append({'way': e['way'], 'room': e['outside']['id'], 'side': e['side'],
                     'facing': OPPOSITE[e['side']] if e['side'] in 'nesw' else ('up' if e['side'] == 'd' else 'down'),
                     'kind': got['kind'], 'set_into': got['set_into'], 'door': door, 'leaf': got['leaf'],
                     'size': got['size'], 'closed_side': got['closed_side'], 'group': got['group'], 'conf': econf,
                     'quote': got.get('quote', '')})
    return {'type': answer['type'], 'variant': variant, 'culture': culture, 'conf': conf,
            'quote': answer.get('quote', ''), 'recipe': recipe, 'entrances': rows,
            'land': clip(answer.get('land', ''), 220), 'notes': clip(answer.get('notes', ''), 220)}, problems


def parse_lines(text):
    out = []
    for line in text.splitlines():
        line = line.strip().strip('`')
        if line.startswith('{'):
            try:
                out.append(json.loads(line))
            except ValueError:
                pass
    return out


def cmd_check(a):
    gathered = {r['space']: r for r in store_paths.read_json(a.gathered)}
    rules = {r['space']: r for r in (store_paths.read_json(a.rules) if a.rules else
                                     [rule_row(r) for r in gathered.values()])}
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    manifest = store_paths.read_json(os.path.join(a.run, 'manifest.json'))
    table, report, usage = dict(rules), {}, collections.Counter()
    again = []
    for rid, spaces in sorted(manifest.items()):
        path = os.path.join(a.run, 'out', rid + '.txt')
        if not os.path.exists(path):
            again.append(rid)
            continue
        meta = store_paths.read_json(os.path.join(a.run, 'out', rid + '.meta.json'), missing_ok=True, default={})
        for k, v in (meta.get('usage') or {}).items():
            if isinstance(v, int):
                usage[k] += v
        with open(path, encoding='utf-8') as handle:
            answers = {x.get('space'): x for x in parse_lines(handle.read())}
        for space in spaces:
            if space not in answers:
                report[space] = ['no answer']
                again.append(rid)
                continue
            row, problems = check_line(gathered[space], answers[space])
            report[space] = problems
            if not row:
                continue
            merged = dict(rules[space])
            merged.update({'type': row['type'], 'variant': row['variant'], 'culture': row['culture'] or merged['culture'],
                           'type_by': 'reading', 'conf': row['conf'], 'quote': row['quote'], 'land': row['land'],
                           'notes': row['notes'], 'reader': {'model': job['model'], 'prompt': job.get('prompt', PROMPT_NAME),
                                                             'run': os.path.basename(os.path.normpath(a.run)),
                                                             'request': rid}})
            merged['entrances'] = [r if r else dict(old, conf=0.2) for r, old in zip(row['entrances'], rules[space]['entrances'])]
            merged['recipe'] = row['recipe'] or recipe_of(row['type'], merged['entrances'])
            merged['icon'] = rules[space]['icon'] if not rules[space]['icon_generic'] else ICON_OF.get(row['type'], 'waymark')
            merged['rule'] = {'type': rules[space]['type'], 'recipe': rules[space]['recipe']}
            merged['doubt'] = problems
            table[space] = merged
    store_paths.write_json(a.out, {'schema': 1, 'prompt': job.get('prompt', PROMPT_NAME), 'model': job['model'],
                                   'rows': [table[s] for s in sorted(table)]})
    read = [s for s in report if not report[s] or report[s] != ['no answer']]
    print('read %d places; problems in %d; requests to send again: %s' % (
        len(read), sum(1 for s in read if report[s]), ', '.join(sorted(set(again))) or 'none'))
    for s, problems in sorted(report.items()):
        if problems:
            print('  %s: %s' % (s, '; '.join(problems)))
    if usage:
        print('usage: %s' % dict(usage))


SIDE_WORD = {'n': 'north', 'e': 'east', 's': 'south', 'w': 'west', 'u': 'up', 'd': 'down'}


def cmd_show(a):
    table = store_paths.read_json(a.table)
    rows = table['rows'] if isinstance(table, dict) else table
    gathered = {r['space']: r for r in store_paths.read_json(a.gathered)} if a.gathered else {}
    if a.spaces:
        with open(a.spaces, encoding='utf-8') as handle:
            want = [w.split('#')[0].strip() for w in handle if w.split('#')[0].strip()]
        by = {r['space']: r for r in rows}
        rows = [by[s] for s in want if s in by]
    for r in rows:
        g = gathered.get(r['space'], {})
        ents = g.get('entrances', [{}] * len(r['entrances']))
        title = '%s (%s%s, %d rooms)' % (r['name'], r['type'], '/' + r['variant'] if r.get('variant') else '', r['rooms'])
        print('### %s\n' % title)
        print('- Recipe **%s** (by %s, conf %s; rule said %s): %s' % (
            r['recipe'], r['type_by'], r['conf'], (r.get('rule') or {}).get('type', r['type']),
            RECIPES.get(r['recipe'], '')))
        for e, ge in zip(r['entrances'], ents):
            out_room = ge.get('outside', {})
            print('- Entrance %d: from %s %s (%s), %s side: %s set into %s, door %s%s, %s, %s side%s' % (
                e['group'], out_room.get('id', e['room']), out_room.get('name', ''), out_room.get('terrain', ''),
                SIDE_WORD.get(e['side'], e['side']), e['kind'], e['set_into'], e['door'],
                ' (%s)' % e['leaf'] if e.get('leaf') else '', e['size'],
                'closed' if e['closed_side'] else 'free-standing',
                '; "%s"' % e['quote'] if e.get('quote') else ''))
        if r.get('land'):
            print('- Land: %s' % r['land'])
        if r.get('notes'):
            print('- Reader: %s' % r['notes'])
        if r.get('doubt'):
            print('- Doubt: %s' % '; '.join(r['doubt']))
        print()


def cmd_gather(a):
    rows = gather(a.world, a.map)
    store_paths.write_json(a.out, rows)
    print('%s: %d spaces, %d entrances' % (a.out, len(rows), sum(len(r['entrances']) for r in rows)))


def cmd_rules(a):
    rows = [rule_row(r) for r in store_paths.read_json(a.gathered)]
    store_paths.write_json(a.out, rows)
    census(rows)


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest='cmd', required=True)
    g = sub.add_parser('gather')
    g.add_argument('out')
    g.add_argument('--world', default=os.path.join(ROOT, 'data', 'world'))
    g.add_argument('--map', default=store_paths.map_path())
    r = sub.add_parser('rules')
    r.add_argument('gathered')
    r.add_argument('out')
    q = sub.add_parser('prepare')
    q.add_argument('gathered')
    q.add_argument('run')
    q.add_argument('--rules')
    q.add_argument('--spaces')
    q.add_argument('--prompt', default=DEFAULT_PROMPT)
    q.add_argument('--model', default=MODEL)
    q.add_argument('--effort', default='low')
    q.add_argument('--group', type=int, default=4)
    c = sub.add_parser('check')
    c.add_argument('gathered')
    c.add_argument('run')
    c.add_argument('--rules')
    c.add_argument('--out', required=True)
    s = sub.add_parser('show')
    s.add_argument('table')
    s.add_argument('--gathered')
    s.add_argument('--spaces')
    a = p.parse_args(argv)
    {'gather': cmd_gather, 'rules': cmd_rules, 'prepare': cmd_prepare, 'check': cmd_check, 'show': cmd_show}[a.cmd](a)


if __name__ == '__main__':
    main()
