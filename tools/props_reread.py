#!/usr/bin/env python3
"""The props reread (FEAT.126 stage 4): closed-field answers per drawable prop, archway exit, catch-all and guard-dropped
prop of a room, from the room's words (prompt rr-7, indemma-knowledge/prompts/props-reread-rr7-2026-10-31.md).

The run itself is `tools/claude_batch.py` over a run folder (Message Batches API); the room selection (scope.json) and the
run-folder builder came from the stage-4 worker's scripts (storage/feat126-2026-10-31/stage4: scope.py, render.py). This
tool owns what lands in the repo: the closed vocabularies, the check of every answer, and the merge of the batch outputs
into data/props/readings_rr7.jsonl.gz. The props bake reads its `amount` (tools/props_bake.py); the rest waits for the next stage.

  python3 tools/props_reread.py merge RUN [RUN ...] --scope=scope.json [--out=data/props/readings_rr7.jsonl.gz] [--missing=FILE]
      parses RUN/out/*.txt, checks each answer against the vocabularies, writes the layer; --missing lists the rooms
      with no valid answer for every item (one key a line) for a retry run
  python3 tools/props_reread.py add RUN [RUN ...] --scope=scope.json [--out=FILE] [--missing=FILE] [--date=D]
      the rows reread (2026-11-01, storage/feat126-2026-10-31/rows: scope.py, mkrun.py): adds the runs' answers for
      items the layer does not answer yet into the layer in place; touched rooms gain the reader stamp's `rows`
  python3 tools/props_reread.py check [FILE]   validates a written layer (default data/props/readings_rr7.jsonl.gz)
  python3 tools/props_reread.py amounts RUN [RUN ...] [--model=M] [--date=D] [--out=FILE]
      the amount reread (FEAT.126 amounts, prompt rr-7-amount: the run folder's system.md, built by
      storage/feat126-2026-10-31/amounts/mkamount.py): writes each answered item's `amount` into the layer in place

Layer line: {"key": ..., "reader": {"model", "prompt": "rr-7", "date"}, "items": {"<id>": {"asked": [kind, quote] of the
reading item the answer is about (bake/props/reread_match.py matches it by those, never by the id alone), "kind", "material", "make",
"size", "state", "n", "place", "fixed", "verdict", "note", and "amount" (one|few|many|covers) where the amount reread
answered an item with n 0}}}; the rows reread adds "rows": {"model", "prompt": "rr-7", "date"} to "reader" of a room
it added items to; the amount reread adds "amount": {"model", "prompt": "rr-7-amount", "date"} to "reader". Item ids: pN (the reading's props[N]), fN (features[N]),
x:<dir> (an exit).
"""
import collections
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.keys import room_key
from bake.shared.paths import ROOT  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402
from bake.inputs.room_reading import READINGS, stored_readings  # noqa: E402
from bake.props.reread_match import asked_of  # noqa: E402
RULES = os.path.join(ROOT, 'data', 'props', 'rules.json')
OUT = os.path.join(ROOT, 'data', 'props', 'readings_rr7.jsonl.gz')

FIELDS = ('kind', 'material', 'make', 'size', 'state', 'n', 'place', 'fixed', 'verdict', 'note')
EXTRA_KINDS = ('crowd', 'loose', 'system', 'none')
MATERIAL = ('dressed_stone', 'rough_stone', 'living_rock', 'marble', 'brick', 'timber', 'living_wood', 'wicker', 'iron',
            'bronze', 'bone', 'earth', 'crystal', 'ice', 'cloth', 'unknown')
MAKE = ('built', 'carved', 'natural', 'grown', 'unknown')
SIZE = ('small', 'normal', 'large', 'massive')
STATE = ('whole', 'worn', 'ruined', 'broken')
PLACE = ('north', 'northeast', 'east', 'southeast', 'south', 'southwest', 'west', 'northwest', 'centre', 'walls', 'around',
         'far', 'unknown')
FIXED = ('fixed', 'loose')
VERDICT = ('right', 'mismap')
# What a model writes that the vocabulary does not have, mapped before the check (the trial: Sonnet wrote `doorway`).
KIND_FIX = {'doorway': 'archway', 'opening': 'archway', 'portal': 'archway', 'arch_ring': 'archway'}
ID_OK = ('p', 'f', 'x:')


def kinds():
    with open(RULES, encoding='utf-8') as f:
        return set(json.load(f)['kinds']) | set(EXTRA_KINDS)


def problems(answer, vocab=None):
    """The problems of one answer array (ten fields, kind ... note): [] when it is a valid closed answer."""
    vocab = vocab or kinds()
    if not isinstance(answer, list) or len(answer) != len(FIELDS):
        return ['not an array of %d' % len(FIELDS)]
    kind, material, make, size, state, n, place, fixed, verdict, note = answer
    out = []
    for name, value, allowed in (('kind', kind, vocab), ('material', material, MATERIAL), ('make', make, MAKE),
                                 ('size', size, SIZE), ('state', state, STATE), ('place', place, PLACE),
                                 ('fixed', fixed, FIXED), ('verdict', verdict, VERDICT)):
        if value not in allowed:
            out.append('%s %r' % (name, value))
    if not isinstance(n, int) or isinstance(n, bool) or n < 0:
        out.append('n %r' % (n,))
    if not isinstance(note, str) or len(note.split()) > 14:
        out.append('note')
    return out


def normalise(answer):
    """The answer with a near-miss kind mapped (KIND_FIX) and a numeric string count read; the rest untouched."""
    if isinstance(answer, list) and len(answer) == len(FIELDS):
        answer = list(answer)
        answer[0] = KIND_FIX.get(answer[0], answer[0])
        if isinstance(answer[5], str) and answer[5].isdigit():
            answer[5] = int(answer[5])
    return answer


def item_dict(answer):
    return dict(zip(FIELDS, answer))


def parse_run(run):
    """{room key: {item id: answer array}} from RUN/out/*.txt (one JSON line a room; any other line is skipped) and
    the count of lines that were not valid JSON."""
    rooms, bad = {}, 0
    out = os.path.join(run, 'out')
    for name in sorted(os.listdir(out)) if os.path.isdir(out) else ():
        if not name.endswith('.txt'):
            continue
        with open(os.path.join(out, name), encoding='utf-8') as f:
            for line in f:
                line = line.strip()
                if not line.startswith('{'):
                    continue
                try:
                    d = json.loads(line)
                    rooms[d['k']] = d['i']
                except (ValueError, KeyError, TypeError):
                    bad += 1
    return rooms, bad


def answers(runs, wanted):
    """({room key: {item id: valid answer}}, bad JSON lines) of the runs for the rooms and items of `wanted` (a scope's
    room_items); a later run's valid answer replaces an earlier one's."""
    vocab = kinds()
    got, bad_lines = {}, 0
    for run in runs:
        rooms, bad = parse_run(run)
        bad_lines += bad
        for key, items in rooms.items():
            if key not in wanted or not isinstance(items, dict):
                continue
            ok = {}
            for item in wanted[key]:
                answer = normalise(items.get(item['id']))
                if answer is not None and not problems(answer, vocab):
                    ok[item['id']] = answer
            got.setdefault(key, {}).update(ok)
    return got, bad_lines


def items_of(key, have, readings):
    """The layer items of the room `key`'s answers `have`, each with `asked`, what it was asked about ([kind, quote] of the
    item of `readings[key]`); an answer whose item the reading does not hold is left out, the bake could apply it to nothing."""
    asked = asked_of(readings.get(key, {}))
    return {i: dict(item_dict(a), asked=asked[i]) for i, a in have.items() if i in asked}


def add(runs, scope, model, date, path=OUT, missing_path=None, readings=None):
    """Adds the runs' answers to the layer at `path` in place (the rows reread, 2026-11-01: feature rows the bake drew
    that rr-7's scope left out). An item the layer already answers keeps its answer; a room that had a record gains the
    reader stamp's `rows` ({model, prompt rr-7, date}); a room with none gets a record of its own. Returns a report."""
    wanted = scope['room_items']
    got, bad_lines = answers(runs, wanted)
    rep = collections.Counter(bad_lines=bad_lines)
    stamp = {'model': model, 'prompt': 'rr-7', 'date': date}
    readings = stored_readings([READINGS]) if readings is None else readings
    lines = {}
    if os.path.exists(path):
        with gzip.open(path, 'rt', encoding='utf-8') as f:
            for line in f:
                d = json.loads(line)
                lines[d['key']] = d
    missing = []
    for key in sorted(wanted):
        have = got.get(key, {})
        if len(have) < len(wanted[key]):
            missing.append(key)
            rep['items_missing'] += len(wanted[key]) - len(have)
        if not have:
            continue
        d = lines.get(key)
        if d is None:
            lines[key] = {'key': key, 'reader': dict(stamp), 'items': items_of(key, have, readings)}
            rep['rooms_new'] += 1
        else:
            new = {i: a for i, a in have.items() if i not in d['items']}
            if not new:
                continue
            d['items'].update(items_of(key, new, readings))
            d['reader']['rows'] = dict(stamp)
            rep['rooms_added_to'] += 1
        rep['items'] += len(have)
    rep['rooms_incomplete'] = len(missing)
    with gzip_writer(path, 'wt') as f:
        for key in sorted(lines):
            f.write(json.dumps(lines[key], ensure_ascii=False, sort_keys=True) + '\n')
    if missing_path:
        with open(missing_path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(missing) + '\n')
    return dict(rep)


def merge(runs, scope, model, date, out_path=OUT, missing_path=None, readings=None):
    """Writes the layer from the runs (a later run's valid room answer replaces an earlier one's invalid or missing one).
    Returns a report dict."""
    wanted = scope['room_items']
    got, bad_lines = answers(runs, wanted)
    rep = collections.Counter(bad_lines=bad_lines)
    readings = stored_readings([READINGS]) if readings is None else readings
    missing = []
    lines = []
    for key in sorted(wanted):
        ids = [i['id'] for i in wanted[key]]
        have = got.get(key, {})
        short = [i for i in ids if i not in have]
        if short:
            missing.append(key)
            rep['items_missing'] += len(short)
        rep['items'] += len(have)
        if have:
            lines.append({'key': key, 'reader': {'model': model, 'prompt': 'rr-7', 'date': date},
                          'items': items_of(key, {i: have[i] for i in ids if i in have}, readings)})
    rep['rooms'] = len(lines)
    rep['rooms_incomplete'] = len(missing)
    with gzip_writer(out_path, 'wt') as f:
        for line in lines:
            f.write(json.dumps(line, ensure_ascii=False, sort_keys=True) + '\n')
    if missing_path:
        with open(missing_path, 'w', encoding='utf-8') as f:
            f.write('\n'.join(missing) + '\n')
    return dict(rep)


def check(path=OUT):
    """The problems of a written layer: [(key, id, problem)]."""
    vocab = kinds()
    out = []
    with gzip.open(path, 'rt', encoding='utf-8') as f:
        for line in f:
            d = json.loads(line)
            for i, item in d['items'].items():
                if not i.startswith(ID_OK):
                    out.append((d['key'], i, 'item id'))
                for p in problems([item.get(k) for k in FIELDS], vocab):
                    out.append((d['key'], i, p))
                if not item.get('asked'):
                    out.append((d['key'], i, 'no asked'))
                if 'amount' in item and (item['amount'] not in AMOUNTS or item.get('n') != 0):
                    out.append((d['key'], i, 'amount %r with n %r' % (item['amount'], item.get('n'))))
    return out


# -- the amount reread (FEAT.126 amounts) ---------------------------------------------------------------------------
# rr-7's `n` is 0 both for "a mass" (littered, strewn, heaps, rows of) and for "no number given". A second small reread
# (prompt rr-7-amount, the run folder's system.md) answers, for every item with n == 0 whose kind
# the registry draws, how many the words mean: one, few (2-4), many (5+, littered, strewn, heaps, rows of) or covers (the
# floor covered). It is written into the item as `amount` (n kept); the record's reader stamp gains `amount`.
AMOUNTS = ('one', 'few', 'many', 'covers')


def amount_line(line):
    """((room key, item id), amount) of one answer line, or None. The model at times writes the id before the key, or
    a room key `mume:N` as the bare N; both are read."""
    parts = line.split()
    if len(parts) != 3 or parts[2] not in AMOUNTS:
        return None
    key, i = parts[0], parts[1]
    if re.match(r'^[pf]\d+$', key) and not re.match(r'^[pf]\d+$', i):
        key, i = i, key
    if not re.match(r'^[pf]\d+$', i):
        return None
    return (room_key(None, key) if key.isdigit() else key, i), parts[2]


def parse_amounts(run):
    """{(room key, item id): amount} from RUN/out/*.txt (lines `<key> <id> <amount>`; any other line is skipped) and
    the count of lines that did not parse."""
    got, bad = {}, 0
    out = os.path.join(run, 'out')
    for name in sorted(os.listdir(out)) if os.path.isdir(out) else ():
        if not name.endswith('.txt'):
            continue
        with open(os.path.join(out, name), encoding='utf-8') as f:
            for line in f:
                answer = amount_line(line)
                if answer:
                    got[answer[0]] = answer[1]
                elif line.strip():
                    bad += 1
    return got, bad


def write_amounts(runs, model, date, path=OUT):
    """Writes the runs' amounts (a later run's answer replaces an earlier one's) into the layer at `path`, in place:
    `amount` on each answered item whose n is 0, the reader stamp's `amount` on each room that got one. Returns a report."""
    got, rep = {}, collections.Counter()
    for run in runs:
        answers, bad = parse_amounts(run)
        got.update(answers)
        rep['bad_lines'] += bad
    lines = []
    with gzip.open(path, 'rt', encoding='utf-8') as f:
        for line in f:
            d = json.loads(line)
            touched = False
            for i, item in d['items'].items():
                amount = got.get((d['key'], i))
                if amount and item.get('n') == 0:
                    item['amount'] = amount
                    rep[amount] += 1
                    touched = True
            if touched:
                d['reader']['amount'] = {'model': model, 'prompt': 'rr-7-amount', 'date': date}
                rep['rooms'] += 1
            lines.append(d)
    with gzip_writer(path, 'wt') as f:
        for d in lines:
            f.write(json.dumps(d, ensure_ascii=False, sort_keys=True) + '\n')
    return dict(rep)


def main(argv):
    if len(argv) >= 2 and argv[1] == 'check':
        path = argv[2] if len(argv) > 2 else OUT
        bad = check(path)
        print('%d problems in %s' % (len(bad), path))
        for b in bad[:20]:
            print(' ', *b)
        return 1 if bad else 0
    if len(argv) >= 3 and argv[1] == 'add':
        args = {a.split('=', 1)[0].lstrip('-'): a.split('=', 1)[1] for a in argv[2:] if a.startswith('--') and '=' in a}
        runs = [a for a in argv[2:] if not a.startswith('--')]
        with open(args['scope'], encoding='utf-8') as f:
            scope = json.load(f)
        rep = add(runs, scope, args.get('model', 'claude-sonnet-5-5'), args.get('date', '2026-11-01'),
                  args.get('out', OUT), args.get('missing'))
        print(json.dumps(rep, sort_keys=True))
        return 0
    if len(argv) >= 3 and argv[1] == 'merge':
        args = {a.split('=', 1)[0].lstrip('-'): a.split('=', 1)[1] for a in argv[2:] if a.startswith('--') and '=' in a}
        runs = [a for a in argv[2:] if not a.startswith('--')]
        with open(args['scope'], encoding='utf-8') as f:
            scope = json.load(f)
        rep = merge(runs, scope, args.get('model', 'claude-sonnet-5-5'), args.get('date', '2026-10-31'),
                    args.get('out', OUT), args.get('missing'))
        print(json.dumps(rep))
        return 0
    if len(argv) >= 3 and argv[1] == 'amounts':
        args = {a.split('=', 1)[0].lstrip('-'): a.split('=', 1)[1] for a in argv[2:] if a.startswith('--') and '=' in a}
        runs = [a for a in argv[2:] if not a.startswith('--')]
        rep = write_amounts(runs, args.get('model', 'claude-sonnet-5-5'), args.get('date', '2026-10-31'), args.get('out', OUT))
        print(json.dumps(rep, sort_keys=True))
        return 0
    print(__doc__)
    return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv))
