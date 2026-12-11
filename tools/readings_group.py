#!/usr/bin/env python3
"""The group reading gr-1 (FEAT.225; prompt indemma-knowledge/prompts/group-reading-gr1-2026-12-08.md): a group of connected
rooms read together through the Batch API, for the relations between them, what lies around them, what happens there and
what their surroundings make likely. Groups come from bake/surface/land_compile.py's objects (trench, hill, patch, fall) and from
a place_by_hand file's spaces (a zone's heart and its instances, with the open rooms beside them).

  python3 tools/readings_group.py prepare RUN --compiled=landform_groups.json [--kinds=trench,hill,patch,fall]
                                          [--per-kind=10] [--min=2] [--max=25] [--hand=FILE] [--model=M] [--effort=E]
  python3 tools/readings_group.py check RUN
  python3 tools/readings_group.py merge RUN [RUN ...] [--out=data/world/readings/groups] [--date=D]
      writes OUT/groups.jsonl.gz (one checked group a line, effects folded per room and kind, with the reader and the
      members' text hash) and OUT/index.json (room key -> [[group id, role], ...])
      writes RUN/report.json, RUN/checked/<id>.json (the rows that passed) and RUN/missing.txt (requests to send again)
  python3 tools/readings_group.py rollup RUN [--groups=OUT/groups.jsonl.gz]
      one request per place read in parts (`space:id#N`): the parts' profiles in, one profile for the whole out (prompt
      group-rollup-gr1-2026-12-09.md); checked and merged like a group, stored under the bare space id with its `parts`,
      so merge takes the reading's run and the roll-up's run together

The run itself: python3 tools/claude_batch.py estimate|submit|wait RUN.
"""
import argparse
import datetime
import gzip
import glob
import hashlib
import json
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import claude_batch  # noqa: E402

PROMPT = os.path.join(store_paths.sibling_checkout('indemma-knowledge'), 'prompts', 'group-reading-gr1-2026-12-08.md')
PROMPT_NAME = 'gr-1'
ROLLUP_PROMPT = os.path.join(os.path.dirname(PROMPT), 'group-rollup-gr1-2026-12-09.md')
ROLLUP_NAME = 'gr-1-rollup'
MODEL = 'claude-sonnet-5-5'
CONFS = (0.9, 0.7, 0.4, 0.2)
RELS = ('above', 'below', 'level', 'wall_between', 'opens_to', 'overlooks', 'leads_into', 'same_feature')
AROUND_KINDS = ('canyon', 'cliff', 'ravine', 'hill', 'mountain', 'ridge', 'plain', 'forest', 'wood_edge', 'marsh', 'river',
                'stream', 'lake', 'sea', 'waterfall', 'road', 'path', 'town', 'village', 'building', 'wall', 'ruin', 'cave',
                'bridge', 'field', 'other')
HAPPENING_KINDS = ('people', 'work', 'animals', 'birds', 'insects', 'water', 'wind', 'weather', 'fire', 'smoke', 'light', 'sound',
                   'smell', 'danger', 'other')
EFFECT_KINDS = ('sound', 'particles', 'mist', 'smoke', 'fire', 'light', 'water_motion', 'wind', 'weather', 'creatures')
DIRS = ('n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw', 'up', 'down', 'all', 'unknown')
QUOTE_WORDS = (2, 15)
NEIGHBOUR_TEXT = 320
OUT_PER_ROOM = 260
QUESTIONS = {
    'trench': [('depth', 'How deep is it, in the words (feet, storeys, "far below")? Name the rooms that say so.'),
               ('sides', 'For each member, which sides are sheer walls and which are slopes or open?'),
               ('opens', 'Where does it open, at which end, and onto what?'),
               ('runs', 'Which way does it run, and is it one canyon or two meeting?'),
               ('rock', 'What rock or earth are its walls?')],
    'hill': [('crest', 'Where does the crest or summit run, and which rooms are highest?'),
             ('steep', 'Which flank is steep, which is gentle?'),
             ('shape', 'Is it one hill, a ridge, a tor or rolling downs?')],
    'patch': [('edge', 'Where does the wood end, toward which sides, and how dense is each edge?'),
              ('trees', 'Which trees, how old and how tall, and what grows under them?'),
              ('clearings', 'Are there clearings, paths or water inside it?')],
    'fall': [('drop', 'On which side does the water fall, from where to where, and how high?'),
             ('pool', 'What is at the bottom: a pool, rapids, a gorge?')],
    'instance': [('whole', 'Describe this place as one: what it is, how it is laid out, and where it changes along its length.'),
                 ('ways', 'Where are its entrances and exits to the outside, and how do its parts connect (shafts, stairs, narrows)?')],
    'heart': [('placement', 'For each canyon, ravine or fissure among the members: which outside rooms does it lie below, open onto '
                            'or run beside, on which side, and what do the rims see of it?'),
              ('size', 'For each such feature: how deep, how long and which way it runs, in the words.'),
              ('layout', 'How do the instances and the open rooms sit against each other as one landscape?')],
}


def fold(text):
    return ' '.join((text or '').lower().split())


def neighbours_of(mm, ids):
    out = []
    seen = set(ids)
    for i in ids:
        for d in rr.exit_dirs(mm[i]):
            for t in mm[i]['exs'][d]:
                if t in mm and t not in seen and not rr.blank(mm[t]):
                    seen.add(t)
                    out.append(t)
    return out


def record(mm, keys, readings, i, role):
    rec = rr.record(mm, keys, i, lean=True)
    rec.pop('contents', None)
    rec.pop('text_hash', None)
    rec['role'] = role
    rec['at'] = mm[i]['at']
    if role == 'neighbour':
        rec['description'] = (rec.get('description') or '')[:NEIGHBOUR_TEXT]
        rec.pop('exits', None)
    reading = readings.get(keys[i]) or {}
    hints = {}
    if reading.get('summary'):
        hints['summary'] = reading['summary']
    verdicts = reading.get('verdicts') or {}
    for name in ('landform', 'elevation', 'pos'):
        if verdicts.get(name):
            hints[name] = verdicts[name]
    if reading.get('rises'):
        hints['rises'] = reading['rises'][:6]
    if hints:
        rec['hints'] = hints
    return rec


def parts_of(mm, rooms, high, overlap=3):
    rooms = walk_order(mm, [r for r in rooms if r in mm])
    if len(rooms) <= high:
        return [rooms]
    step, out = high - overlap, []
    for start in range(0, len(rooms), step):
        out.append(rooms[start:start + high])
        if start + high >= len(rooms):
            break
    return out


def compiled_groups(mm, compiled, kinds, per_kind, low, high, rng):
    out = []
    for kind in kinds:
        objects = compiled.get(kind) or []
        chosen = []
        for n, obj in enumerate(objects):
            members = obj.get('members') or obj.get('rooms') or []
            rims = obj.get('rims') or []
            if kind == 'fall':
                members = [r for r in (obj.get('top'), obj.get('bottom')) if r is not None] or members
            if len(members) >= low:
                rims_ids = [int(r) for r in rims if isinstance(r, int)]
                for part in parts_of(mm, [int(m) for m in members], high):
                    chosen.append((None, kind, part, rims_ids if len(part) == len(members) else []))
        rng.shuffle(chosen)
        out.extend(chosen[:per_kind])
    return out


def stable_id(kind, keys_of_members):
    digest = hashlib.sha1('\n'.join(sorted(keys_of_members)).encode('utf-8')).hexdigest()[:10]
    return '%s-%s' % (kind, digest)


def text_hash(mm, ids):
    joined = '\n'.join('%s\n%s' % (mm[i]['name'], mm[i]['desc']) for i in sorted(ids))
    return hashlib.sha1(joined.encode('utf-8')).hexdigest()[:12]


def walk_order(mm, rooms):
    inside = set(rooms)
    order, seen = [], set()
    for start in rooms:
        if start in seen:
            continue
        queue = [start]
        seen.add(start)
        while queue:
            i = queue.pop(0)
            order.append(i)
            for d in rr.exit_dirs(mm[i]):
                for t in mm[i]['exs'][d]:
                    if t in inside and t not in seen:
                        seen.add(t)
                        queue.append(t)
    return order


def resolve(value, index):
    text = str(value)
    if text.startswith('map:'):
        return int(text.split(':', 1)[1])
    return index.get(text)


def space_groups(path, mm, index, high, overlap=3, only=None):
    with open(path, encoding='utf-8') as f:
        spaces = json.load(f).get('spaces') or {}
    out = []
    for sid, space in spaces.items():
        if not isinstance(space, dict) or space.get('display') != 'instance' or (only and sid not in only):
            continue
        rooms = [resolve(r, index) for r in space.get('rooms') or []]
        rooms = walk_order(mm, [r for r in rooms if r in mm])
        if not rooms:
            continue
        if len(rooms) <= high:
            out.append((sid, 'instance', rooms, []))
            continue
        step = high - overlap
        for part, start in enumerate(range(0, len(rooms), step)):
            chunk = rooms[start:start + high]
            out.append(('%s#%d' % (sid, part + 1), 'instance', chunk, []))
            if start + high >= len(rooms):
                break
    return out


def hand_groups(path, mm, index):
    with open(path, encoding='utf-8') as f:
        hand = json.load(f)

    def room_id(value):
        return resolve(value, index)
    open_rooms = [room_id(r['room']) for r in hand.get('rooms') or [] if isinstance(r, dict) and r.get('room')]
    open_rooms = [r for r in open_rooms if r in mm]
    out = []
    for sid, space in (hand.get('spaces') or {}).items():
        rooms = [room_id(r) for r in space.get('rooms') or []]
        rooms = [r for r in rooms if r in mm]
        if rooms:
            out.append((sid, 'heart', rooms, open_rooms))
    return out


def build(mm, keys, readings, groups, run, prompt_path, model, effort):
    with open(prompt_path, encoding='utf-8') as f:
        text = f.read()
    system = text.split('\n---\n', 1)[1].strip() + '\n'
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    manifest, requests = {}, []
    for gid, kind, members, rims in groups:
        members = [m for m in members if m in mm]
        gid = gid or stable_id(kind, [keys[i] for i in members])
        rims = [r for r in rims if r in mm and r not in members]
        rooms = [record(mm, keys, readings, i, 'member') for i in members]
        rooms += [record(mm, keys, readings, i, 'rim') for i in rims]
        outside = [t for t in neighbours_of(mm, members + rims)]
        rooms += [record(mm, keys, readings, i, 'neighbour') for i in outside]
        questions = [{'id': q, 'text': t} for q, t in QUESTIONS[kind]]
        body = {'group': {'id': gid, 'kind': kind, 'rooms': rooms, 'questions': questions}}
        fname = re.sub(r'[^A-Za-z0-9_.-]', '_', gid)
        with open(os.path.join(run, 'in', fname + '.txt'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(body, ensure_ascii=False, separators=(',', ':')) + '\n')
        manifest[gid] = {'kind': kind, 'file': fname, 'text_hash': text_hash(mm, members + rims),
                         'members': [keys[i] for i in members], 'rims': [keys[i] for i in rims],
                         'neighbours': [keys[i] for i in outside]}
        out_tokens = min(12000, 600 + OUT_PER_ROOM * (len(members) + len(rims)))
        requests.append({'id': fname, 'file': 'in/%s.txt' % fname, 'out_tokens': out_tokens, 'max_tokens': 16000})
    note = 'group reading %s, %d groups, tools/readings_group.py prepare' % (PROMPT_NAME, len(requests))
    return write_run(run, system, PROMPT_NAME, manifest, requests, model, effort, note), len(requests)


def cmd_prepare(a):
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    readings = rr.stored_readings([rr.READINGS])
    groups = []
    if a.compiled:
        with open(a.compiled, encoding='utf-8') as f:
            compiled = json.load(f)
        groups += compiled_groups(mm, compiled, a.kinds.split(','), a.per_kind, a.min, a.max, random.Random(a.seed))
    if a.spaces:
        only = set(a.space.split(',')) if a.space else None
        groups += space_groups(a.spaces, mm, index, a.max, only=only)
    for path in a.hand or []:
        groups += hand_groups(path, mm, index)
    (tokens_in, tokens_out, dollars), n = build(mm, keys, readings, groups, a.run, a.prompt, a.model, a.effort)
    print('%d groups into %s; about %d input and %d output tokens, $%.2f at the batch price (%s)'
          % (n, a.run, tokens_in, tokens_out, dollars, a.model))
    return 0


def write_run(run, system, name, manifest, requests, model, effort, note):
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as f:
        f.write(system)
    with open(os.path.join(run, 'requests.jsonl'), 'w', encoding='utf-8') as f:
        for r in requests:
            f.write(json.dumps(r) + '\n')
    with open(os.path.join(run, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump({'prompt': name, 'groups': manifest}, f, ensure_ascii=False, indent=1)
        f.write('\n')
    job = {'model': model, 'effort': effort, 'max_tokens': 16000, 'system_file': 'system.txt', 'out_tokens': 4000, 'note': note}
    with open(os.path.join(run, 'job.json'), 'w', encoding='utf-8') as f:
        json.dump(job, f, indent=1)
        f.write('\n')
    return claude_batch.estimate(run, job, system, requests)


def read_groups(path):
    with gzip.open(path, 'rt', encoding='utf-8') as lines:
        return [json.loads(line) for line in lines]


def parted(groups):
    spaces = {}
    for group in groups:
        gid, mark, number = group['id'].partition('#')
        if mark:
            spaces.setdefault(gid, []).append((int(number), group))
    return {gid: [group for _, group in sorted(parts, key=lambda part: part[0])] for gid, parts in sorted(spaces.items())}


def cmd_rollup(a):
    with open(a.prompt, encoding='utf-8') as f:
        system = f.read().split('\n---\n', 1)[1].strip() + '\n'
    os.makedirs(os.path.join(a.run, 'in'), exist_ok=True)
    manifest, requests = {}, []
    for gid, parts in parted(read_groups(a.groups)).items():
        members = list(dict.fromkeys(key for part in parts for key in part['members']))
        rims = [key for key in dict.fromkeys(key for part in parts for key in part['rims']) if key not in members]
        body = {'place': {'id': gid, 'parts': [{'id': part['id'], 'summary': part.get('summary'), 'rooms': part['members'],
                                                'profile': part.get('profile') or {}} for part in parts]}}
        fname = re.sub(r'[^A-Za-z0-9_.-]', '_', gid)
        with open(os.path.join(a.run, 'in', fname + '.txt'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(body, ensure_ascii=False, separators=(',', ':')) + '\n')
        digest = hashlib.sha1('\n'.join(str(part.get('text_hash')) for part in parts).encode('utf-8')).hexdigest()
        manifest[gid] = {'kind': parts[0]['kind'], 'file': fname, 'text_hash': digest, 'members': members, 'rims': rims,
                         'neighbours': [], 'parts': [part['id'] for part in parts]}
        requests.append({'id': fname, 'file': 'in/%s.txt' % fname, 'out_tokens': 3000, 'max_tokens': 16000})
    note = 'roll-up %s, %d places read in parts, tools/readings_group.py rollup' % (ROLLUP_NAME, len(requests))
    tokens_in, tokens_out, dollars = write_run(a.run, system, ROLLUP_NAME, manifest, requests, a.model, a.effort, note)
    print('%d places into %s; about %d input and %d output tokens, $%.2f at the batch price (%s)'
          % (len(requests), a.run, tokens_in, tokens_out, dollars, a.model))
    return 0


def parse(text):
    text = text.strip()
    text = re.sub(r'^```(?:json)?\s*|\s*```$', '', text)
    start, end = text.find('{'), text.rfind('}')
    return json.loads(text[start:end + 1])


class Checker:
    def __init__(self, texts):
        self.texts = texts
        self.dropped = []

    def quote_ok(self, where, room, quote):
        words = len((quote or '').split())
        if room not in self.texts:
            self.dropped.append((where, 'unknown room %s' % room))
            return False
        if not QUOTE_WORDS[0] <= words <= QUOTE_WORDS[1] or fold(quote) not in self.texts[room]:
            self.dropped.append((where, 'quote not in %s: %s' % (room, quote)))
            return False
        return True

    def conf_ok(self, where, row):
        if row.get('conf') not in CONFS:
            self.dropped.append((where, 'conf %r' % row.get('conf')))
            return False
        return True


def known_rooms(rooms, texts, c, where):
    kept = [r for r in rooms or [] if r in texts]
    for r in rooms or []:
        if r not in texts:
            c.dropped.append((where, 'unknown room %s' % r))
    return kept


def checked_profile(profile, texts, c):
    if not isinstance(profile, dict):
        return {}
    out = dict(profile)
    if isinstance(out.get('material'), dict):
        out['material'] = dict(out['material'], rooms=known_rooms(out['material'].get('rooms'), texts, c, 'profile material'))
    for name in ('things', 'bed', 'creatures', 'parts'):
        rows = []
        for row in out.get(name) or []:
            if isinstance(row, dict):
                row = dict(row, rooms=known_rooms(row.get('rooms'), texts, c, 'profile %s' % name))
                if name == 'things' and row.get('quote') and not c.quote_ok('profile things', row.get('quote_room'), row.get('quote')):
                    continue
                rows.append(row)
        out[name] = rows
    return out


def check_answer(answer, texts):
    c = Checker(texts)
    kept = {'group': answer.get('group'), 'summary': answer.get('summary'), 'answers': {}, 'relations': [], 'around': [],
            'happening': [], 'effects': [], 'fits': [], 'profile': checked_profile(answer.get('profile'), texts, c), 'contradictions': answer.get('contradictions') or []}
    for qid, row in (answer.get('answers') or {}).items():
        if row == 'unknown' or not isinstance(row, dict):
            kept['answers'][qid] = 'unknown'
        elif c.conf_ok('answer ' + qid, row) and c.quote_ok('answer ' + qid, row.get('quote_room'), row.get('quote')):
            kept['answers'][qid] = row
    for row in answer.get('relations') or []:
        where = 'relation %s %s %s' % (row.get('a'), row.get('rel'), row.get('b'))
        if row.get('rel') not in RELS or row.get('a') not in texts or row.get('b') not in texts or row.get('a') == row.get('b'):
            c.dropped.append((where, 'rel or room'))
        elif c.conf_ok(where, row) and c.quote_ok(where, row.get('quote_room'), row.get('quote')):
            kept['relations'].append(row)
    for name, kinds in (('around', AROUND_KINDS), ('happening', HAPPENING_KINDS)):
        for row in answer.get(name) or []:
            where = '%s %s %s' % (name, row.get('room'), row.get('what'))
            if row.get('kind') not in kinds or (name == 'around' and row.get('dir') not in DIRS):
                c.dropped.append((where, 'kind or dir'))
            elif c.conf_ok(where, row) and c.quote_ok(where, row.get('room'), row.get('quote')):
                kept[name].append(row)
    for row in answer.get('effects') or []:
        where = 'effects %s %s' % (row.get('room'), row.get('what'))
        if (row.get('kind') not in EFFECT_KINDS or row.get('when') not in ('loop', 'event')
                or row.get('where') not in ('here', 'next', 'far') or row.get('room') not in texts or not row.get('what')):
            c.dropped.append((where, 'kind, when, where or room'))
        elif row.get('source') == 'stated':
            if c.conf_ok(where, row) and c.quote_ok(where, row.get('room'), row.get('quote')):
                kept['effects'].append(row)
        elif row.get('source') == 'inferred' and row.get('from') in texts:
            kept['effects'].append(row)
        else:
            c.dropped.append((where, 'source or from'))
    for row in answer.get('fits') or []:
        if row.get('room') in texts and row.get('from') in texts and row.get('thing') and row.get('why'):
            kept['fits'].append(row)
        else:
            c.dropped.append(('fits %s' % row.get('thing'), 'room, from, thing or why'))
    return kept, c.dropped


def cmd_check(a):
    mm = rr.load(a.map)
    keys, _ = rr.by_key(mm)
    by_key = {keys[i]: i for i in mm}
    with open(os.path.join(a.run, 'manifest.json'), encoding='utf-8') as f:
        manifest = json.load(f)['groups']
    os.makedirs(os.path.join(a.run, 'checked'), exist_ok=True)
    report, missing = {'groups': {}, 'totals': {}}, []
    totals = report['totals']
    for gid, g in manifest.items():
        path = os.path.join(a.run, 'out', g.get('file', gid) + '.txt')
        if not os.path.exists(path):
            missing.append(g.get('file', gid))
            continue
        texts = {}
        for key in g['members'] + g['rims'] + g['neighbours']:
            i = by_key.get(key)
            if i is not None:
                texts[key] = fold(mm[i]['name'] + ' ' + mm[i]['desc'])
        try:
            with open(path, encoding='utf-8') as f:
                answer = parse(f.read())
        except (ValueError, json.JSONDecodeError) as error:
            report['groups'][gid] = {'error': str(error)}
            missing.append(g.get('file', gid))
            continue
        kept, dropped = check_answer(answer, texts)
        with open(os.path.join(a.run, 'checked', g.get('file', gid) + '.json'), 'w', encoding='utf-8') as f:
            json.dump(kept, f, ensure_ascii=False, indent=1)
            f.write('\n')
        counts = {name: len(kept[name]) for name in ('relations', 'around', 'happening', 'effects', 'fits')}
        counts['answers'] = sum(1 for v in kept['answers'].values() if v != 'unknown')
        counts['dropped'] = len(dropped)
        report['groups'][gid] = {'counts': counts, 'dropped': dropped[:40]}
        for k, v in counts.items():
            totals[k] = totals.get(k, 0) + v
    with open(os.path.join(a.run, 'report.json'), 'w', encoding='utf-8') as f:
        json.dump(report, f, ensure_ascii=False, indent=1)
        f.write('\n')
    with open(os.path.join(a.run, 'missing.txt'), 'w', encoding='utf-8') as f:
        f.write(''.join(m + '\n' for m in missing))
    print('%d groups checked, %d missing; totals %s' % (len(report['groups']), len(missing), json.dumps(totals)))
    return 0


GROUPS_OUT = os.path.join(rr.ROOT, 'data', 'world', 'readings', 'groups')


def fold_effects(rows):
    kept, seen = [], {}
    for row in rows:
        key = (row.get('room'), row.get('kind'), row.get('when'), row.get('where'), fold(row.get('what'))[:24])
        if key in seen:
            continue
        seen[key] = row
        kept.append(row)
    return kept


def merge(runs, out, date, model):
    lines, index = {}, {}
    for run in runs:
        with open(os.path.join(run, 'manifest.json'), encoding='utf-8') as f:
            manifest = json.load(f)
        with open(os.path.join(run, 'job.json'), encoding='utf-8') as f:
            job = json.load(f)
        for gid, g in manifest['groups'].items():
            path = os.path.join(run, 'checked', g.get('file', gid) + '.json')
            if not os.path.exists(path):
                continue
            with open(path, encoding='utf-8') as f:
                kept = json.load(f)
            kept['effects'] = fold_effects(kept.get('effects') or [])
            kept['group'] = gid
            line = {'id': gid, 'kind': g['kind'], 'text_hash': g.get('text_hash'), 'members': g['members'], 'rims': g['rims'],
                    'reader': {'model': job.get('model', model), 'prompt': manifest.get('prompt', PROMPT_NAME), 'date': date}}
            if g.get('parts'):
                line['parts'] = g['parts']
            line.update({k: v for k, v in kept.items() if k != 'group'})
            lines[gid] = line
    for gid, line in lines.items():
        for role in ('members', 'rims'):
            for key in line[role]:
                index.setdefault(key, []).append([gid, role[:-1]])
    os.makedirs(out, exist_ok=True)
    with gzip_writer(os.path.join(out, 'groups.jsonl.gz'), 'wt') as f:
        for gid in sorted(lines):
            f.write(json.dumps(lines[gid], ensure_ascii=False, sort_keys=True, separators=(',', ':')) + '\n')
    with open(os.path.join(out, 'index.json'), 'w', encoding='utf-8') as f:
        json.dump({k: sorted(v) for k, v in sorted(index.items())}, f, ensure_ascii=False, separators=(',', ':'))
        f.write('\n')
    return len(lines), len(index)


def cmd_merge(a):
    groups, rooms = merge(a.runs, a.out, a.date, a.model)
    print('%d groups, %d rooms indexed into %s' % (groups, rooms, a.out))
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = p.add_subparsers(dest='cmd', required=True)
    pp = sub.add_parser('prepare')
    pp.add_argument('run')
    pp.add_argument('--map', default=store_paths.map_path())
    pp.add_argument('--compiled')
    pp.add_argument('--kinds', default='trench,hill,patch,fall')
    pp.add_argument('--per-kind', type=int, default=10)
    pp.add_argument('--min', type=int, default=2)
    pp.add_argument('--max', type=int, default=25)
    pp.add_argument('--hand', action='append')
    pp.add_argument('--spaces')
    pp.add_argument('--space')
    pp.add_argument('--prompt', default=PROMPT)
    pp.add_argument('--model', default=MODEL)
    pp.add_argument('--effort', default='low')
    pp.add_argument('--seed', type=int, default=1208)
    pp.set_defaults(func=cmd_prepare)
    pr = sub.add_parser('rollup')
    pr.add_argument('run')
    pr.add_argument('--groups', default=os.path.join(GROUPS_OUT, 'groups.jsonl.gz'))
    pr.add_argument('--prompt', default=ROLLUP_PROMPT)
    pr.add_argument('--model', default=MODEL)
    pr.add_argument('--effort', default='low')
    pr.set_defaults(func=cmd_rollup)
    pc = sub.add_parser('check')
    pc.add_argument('run')
    pc.add_argument('--map', default=store_paths.map_path())
    pc.set_defaults(func=cmd_check)
    pm = sub.add_parser('merge')
    pm.add_argument('runs', nargs='+')
    pm.add_argument('--out', default=GROUPS_OUT)
    pm.add_argument('--date', default=datetime.date.today().isoformat())
    pm.add_argument('--model', default=MODEL)
    pm.set_defaults(func=cmd_merge)
    a = p.parse_args(argv)
    return a.func(a)


if __name__ == '__main__':
    sys.exit(main())
