#!/usr/bin/env python3
"""Discovery of kinds (the reading-v2 recheck, 2b): what is named in the rooms, grouped into kinds, counted.

Step (2) of the discovery plan, with no new reading: every rr-6 `props` row (its `what`) and every free `features`
value of the categories vegetation, built, life, senses and story is collected, normalised (lower case, no articles or
punctuation, plural to singular) and counted by that string. One cheap model batch (Haiku 5.5, a Message Batches job
through tools/claude_batch.py) names the kind of each distinct string, in lists of 200. `merge` turns the answers into
data/world/discovery/discovered_kinds.json (long tail kept: a kind seen once stays a row), discovered_strings.json.gz (every string -> its kind) and a text report
per area. A string the model filed under `none` is routed by a rule on its words to _amount, _look or _unplaced (placement()).
The user then decides each kind by hand in data/vocab/kind_decisions.json (its `_comment` field gives the row format).

The run folder (default <storage>/discover-1, a claude_batch.py RUN):
  collected.json   what `collect` found: {"strings": {normalised: {...}}, "prop_kinds": {...}, "names": {...}}
  system.txt       the prompt (indemma-knowledge/prompts/discover-1/system.md) + the KNOWN KINDS seed list
  in/dNNN.txt      one request: 200 numbered strings; requests.jsonl, job.json, batches.json (the strings of each)
  first-200.txt    request d001 as plain text, for checking by eye before anything is sent
  out/dNNN.txt     the answers (claude_batch.py fetch)

How the batches share "the list so far": a batch runs all its requests at once, so they cannot see each other's new
kinds. Every request carries the same SEED list instead: the client's prop kinds (data/props/rules.json) plus every
kind the reader of rr-6 already coined in `props` rows at least 3 times (tree, nest, roots, skeleton ...). A new kind a
request makes is reused inside that request; `merge` unifies the same name across requests. Two requests may name one
thing two ways (a synonym): the report lists new kinds by count so those are merged by hand or by one second pass.

Usage:
  python3 tools/discover.py collect [--run=DIR]
  python3 tools/discover.py batch   [--run=DIR]            # builds the run; prints the dry run, sends nothing
  python3 tools/discover.py submit  [--run=DIR] [--yes]    # refuses over $1; without --yes only the estimate
  python3 tools/discover.py merge   [--run=DIR] [--date=YYYY-MM-DD]
(wait / fetch: python3 tools/claude_batch.py wait RUN)
"""
import argparse
import collections
import datetime
import glob
import gzip
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tools'))
from bake.shared import paths  # noqa: E402

ROOT = paths.ROOT

READINGS = os.path.join(ROOT, 'data', 'world', 'readings')
DISCOVERY = os.path.join(ROOT, 'data', 'world', 'discovery')   # not under readings/: the props layer digests every file there
OUT_JSON = os.path.join(DISCOVERY, 'discovered_kinds.json')
STRINGS_JSON = os.path.join(DISCOVERY, 'discovered_strings.json.gz')   # every string -> its kind (the kinds file lists 40)
RULES = os.path.join(ROOT, 'data', 'props', 'rules.json')
MODEL = 'claude-haiku-5-5'
CATEGORIES = ('vegetation', 'built', 'life', 'senses', 'story')
BATCH_SIZE = 200
MAX_DOLLARS = 1.0            # submit refuses above this estimate
SEED_MIN_COUNT = 3           # a reader-coined prop kind joins the seed list at this many rows
ENUM_MAX = 25                # a features field with this few distinct values is a fixed vocabulary, not free text
STRING_MAX = 120             # characters of a string sent to the model
ROOM_EXAMPLES = 10
AREA_EXAMPLES = 3
STRING_ROWS = 40             # strings kept per kind in discovered_kinds.json
OUT_TOKENS_PER_REQUEST = 2600
MAX_TOKENS = 12000             # Haiku 5.5 thinks by default: 4000 cut 73 of 219 discover-1 answers short
SKIP_FIELDS = {('senses', 'mood'), ('vegetation', 'mood'), ('vegetation', 'density'), ('vegetation', 'age'),
               ('built', 'ceiling'), ('life', 'activity')}   # adjectives, not things
# A free field's value that is only a word one of SKIP_FIELDS uses ("ancient", "sparse", "busy"), or "none", names no
# thing either and is not sent.
NOT_THINGS = {'none', 'no', 'unknown'}
ARTICLES = {'a', 'an', 'the', 'some', 'its', 'their', 'his', 'her'}


# --- Normalising ------------------------------------------------------------------------------------------------

def singular(word):
    if len(word) <= 3 or word.endswith(('ss', 'us', 'is', 'ous')):
        return word
    if word.endswith('ies') and len(word) > 4:
        return word[:-3] + 'y'
    if word.endswith(('ches', 'shes', 'xes', 'zes', 'sses')):
        return word[:-2]
    if word.endswith('ves') and len(word) > 4:
        return word[:-3] + 'f'
    if word.endswith('s'):
        return word[:-1]
    return word


def normalise(text):
    """Lower case, punctuation to spaces, articles dropped, every word to its singular: 'The Red Brick Houses.' ->
    'red brick house'. Hyphens split words ('long-handled' -> 'long handled')."""
    words = re.sub(r"[^a-z0-9]+", ' ', str(text).lower().replace("'", '')).split()
    return ' '.join(singular(w) for w in words if w not in ARTICLES)


def kind_name(text):
    """A model's kind as a key: lower case, snake_case, singular last word."""
    words = re.sub(r"[^a-z0-9]+", ' ', str(text).lower()).split()
    if words:
        words[-1] = singular(words[-1])
    return '_'.join(words)


# --- Collecting -------------------------------------------------------------------------------------------------

def value_strings(value):
    """The free strings in a features value: a string, a list of strings, or dicts naming a thing (who / what / name)."""
    if isinstance(value, str):
        yield value
    elif isinstance(value, (list, tuple)):
        for item in value:
            yield from value_strings(item)
    elif isinstance(value, dict):
        for field in ('what', 'who', 'name'):
            if isinstance(value.get(field), str):
                yield value[field]
                break


def area_files(folder=READINGS):
    return sorted(glob.glob(os.path.join(folder, '*.jsonl.gz')))


def read_rows(path):
    with gzip.open(path, 'rt', encoding='utf-8') as handle:
        for line in handle:
            if line.strip():
                yield json.loads(line)


def raw_rows(folder=READINGS):
    """(area, row) for every stored reading, areas in name order, rows in file order."""
    for path in area_files(folder):
        area = os.path.basename(path)[:-len('.jsonl.gz')]
        for row in read_rows(path):
            yield area, row


def collect(folder=READINGS):
    """{'strings': {normalised: entry}, 'prop_kinds': {kind: n}, 'names': {room key: name}}, sorted by count."""
    rows = list(raw_rows(folder))
    distinct = collections.defaultdict(set)          # (category, field) -> values seen
    for _area, row in rows:
        for feat in row.get('features') or []:
            if len(feat) > 2 and feat[0] in CATEGORIES:
                distinct[(feat[0], feat[1])].update(normalise(s) for s in value_strings(feat[2]))
    free = {cf for cf, values in distinct.items() if len(values) > ENUM_MAX and cf not in SKIP_FIELDS}
    not_things = NOT_THINGS | {v for cf in SKIP_FIELDS for v in distinct.get(cf, ())}
    strings = {}
    prop_kinds = collections.Counter()
    names = {}

    def add(text, area, row, source):
        norm = normalise(text)
        if not norm:
            return
        entry = strings.setdefault(norm, {'count': 0, 'rooms': [], 'areas': {}, 'area_rooms': {}, 'originals': {},
                                          'sources': {}})
        entry['count'] += 1
        entry['areas'][area] = entry['areas'].get(area, 0) + 1
        entry['sources'][source] = entry['sources'].get(source, 0) + 1
        orig = str(text).strip()
        if orig in entry['originals'] or len(entry['originals']) < 5:
            entry['originals'][orig] = entry['originals'].get(orig, 0) + 1
        key = row.get('key')
        if key and key not in entry['rooms'] and len(entry['rooms']) < ROOM_EXAMPLES:
            entry['rooms'].append(key)
        mine = entry['area_rooms'].setdefault(area, [])
        if key and key not in mine and len(mine) < AREA_EXAMPLES:
            mine.append(key)

    for area, row in rows:
        for prop in row.get('props') or []:
            if isinstance(prop, dict) and isinstance(prop.get('what'), str):
                add(prop['what'], area, row, 'props')
                prop_kinds[kind_name(prop.get('kind', ''))] += 1
        for feat in row.get('features') or []:
            if len(feat) > 2 and (feat[0], feat[1]) in free:
                for text in value_strings(feat[2]):
                    if normalise(text) not in not_things:
                        add(text, area, row, 'features')
    for entry in strings.values():
        for key in set(entry['rooms']) | {k for ks in entry['area_rooms'].values() for k in ks}:
            names[key] = None
    for _area, row in rows:
        if row.get('key') in names:
            names[row['key']] = row.get('name')
    ordered = dict(sorted(strings.items(), key=lambda kv: (-kv[1]['count'], kv[0])))
    return {'strings': ordered, 'prop_kinds': dict(sorted(prop_kinds.items(), key=lambda kv: (-kv[1], kv[0]))),
            'names': dict(sorted(names.items()))}


# --- The run: seed list, requests, estimate -------------------------------------------------------------------------

def knowledge_dir():
    return os.environ.get('MUME_KNOWLEDGE') or paths.sibling_checkout('indemma-knowledge')


def default_run():
    return os.path.join(paths.storage(), 'discover-1')


def client_kinds():
    with open(RULES, encoding='utf-8') as handle:
        return set(json.load(handle)['kinds'])


def seed_kinds(collected):
    kinds = {kind_name(k) for k in client_kinds() if not k.startswith('urgent_')}   # urgent_*: hand-queued pieces
    kinds |= {k for k, n in collected['prop_kinds'].items() if n >= SEED_MIN_COUNT and k}
    kinds.discard('')
    return sorted(kinds)


def request_lines(strings):
    return '\n'.join('%d\t%s' % (i, s[:STRING_MAX]) for i, s in enumerate(strings, 1)) + '\n'


def batches_of(collected, size=BATCH_SIZE):
    keys = list(collected['strings'])             # already by count, then name
    return [keys[i:i + size] for i in range(0, len(keys), size)]


def build_run(run, collected, prompt_file):
    with open(prompt_file, encoding='utf-8') as handle:
        prompt = handle.read().rstrip('\n')
    seed = seed_kinds(collected)
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(prompt + '\n' + ', '.join(seed) + '\n')
    lists = batches_of(collected)
    requests, mapping = [], {}
    for n, strings in enumerate(lists, 1):
        rid = 'd%03d' % n
        with open(os.path.join(run, 'in', rid + '.txt'), 'w', encoding='utf-8') as handle:
            handle.write(request_lines(strings))
        requests.append({'id': rid, 'file': 'in/%s.txt' % rid, 'max_tokens': MAX_TOKENS})
        mapping[rid] = strings
    with open(os.path.join(run, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        for request in requests:
            handle.write(json.dumps(request) + '\n')
    paths.write_json(os.path.join(run, 'job.json'), {
        'model': MODEL, 'max_tokens': MAX_TOKENS, 'system_file': 'system.txt', 'out_tokens': OUT_TOKENS_PER_REQUEST,
        'note': 'discover-1: name the kind of each string, lists of %d' % BATCH_SIZE})
    paths.write_json(os.path.join(run, 'batches.json'), mapping)
    if lists:
        with open(os.path.join(run, 'first-200.txt'), 'w', encoding='utf-8') as handle:
            handle.write(request_lines(lists[0]))
    return seed, len(requests)


def estimate_run(run):
    import claude_batch
    job, system, requests, _state = claude_batch.load_run(run)
    return (len(requests),) + claude_batch.estimate(run, job, system, requests)


# --- Amounts and looks that leaked out of free fields ---------------------------------------------------------------
# The model files strings like "few", "waist high" or "lush green" under `none`: no thing is named, only how much or what
# it looks like. A rule on the words, not a list of strings: a string made only of quantity words, numbers and measure
# words is an AMOUNT; one made only of adjectives (colours, sizes, textures, conditions, adjective endings) is a LOOK;
# anything else stays unplaced. Neither is ever a kind.
NUMBER_WORDS = set('one two three four five six seven eight nine ten eleven twelve dozen score hundred thousand '
                   'half double single pair couple'.split())
QUANTITY_WORDS = set('few several many some most numerous plenty countless lot lots handful bunch cluster clump tuft '
                     'patch patches row scattered occasional sparse dense more less little much enough '
                     'abundant profuse sporadic isolated solitary lone varied variety'.split())
MEASURE_WORDS = set('foot feet ft inch inches yard yards high deep tall wide long knee waist chest ankle shoulder head '
                    'thigh hip'.split())
FILLER_WORDS = set('and very of almost quite rather somewhat fairly extremely mostly mainly or but with a also too '
                   'only just not so as to than'.split())
LOOK_WORDS = set('green yellow brown grey gray purple orange lavender pink violet crimson white black red blue golden silver pale dark bright light deep lush '
                 'short tall long low high big small large huge tiny great little tremendous massive enormous giant '
                 'smooth rough coarse soft hard firm tough wet dry bare plain wild old ancient young new fresh dead '
                 'living healthy withered dried burnt twisted bent tangled trampled stunted broken mixed fertile '
                 'rich strong heavy thin slender graceful lovely pretty fine straight crooked deciduous evergreen '
                 'thick thin sinuous true sharp thorny spiny mossy grassy leafy woody shady sunny'.split())
LOOK_ENDINGS = ('y', 'ed', 'en', 'ish', 'ful', 'less', 'ous', 'ive', 'er')


def is_look_word(word):
    return word in LOOK_WORDS or (len(word) > 4 and word.endswith(LOOK_ENDINGS) and not word.endswith('ier'))


def placement(norm):
    """'amount', 'look' or None for a normalised string the model filed under `none`."""
    words = [w for w in norm.split() if w not in FILLER_WORDS]
    if not words:
        return None
    if all(w.isdigit() or w in NUMBER_WORDS or w in QUANTITY_WORDS or w in MEASURE_WORDS or is_look_word(w) for w in words):
        if any(w.isdigit() or w in NUMBER_WORDS or w in QUANTITY_WORDS for w in words):
            return 'amount'
        if all(w in MEASURE_WORDS or is_look_word(w) for w in words):
            return 'look'
    return None


def kind_of(norm, kind):
    """The merged key for a string: a model's `none` becomes _amount / _look / _unplaced (not kinds, kept apart)."""
    if kind != 'none':
        return kind
    return {'amount': '_amount', 'look': '_look'}.get(placement(norm), '_unplaced')


# --- Merging ----------------------------------------------------------------------------------------------------

ANSWER_LINE = re.compile(r'^\s*(\d+)\s*[\t:.)\-]+\s*(.+?)\s*$')


def parse_answer(text):
    """{number: kind} from 'N<TAB>kind' lines (a ':' or '.' after N is tolerated)."""
    out = {}
    for line in text.splitlines():
        match = ANSWER_LINE.match(line)
        if match:
            kind = kind_name(match.group(2))
            if kind:
                out[int(match.group(1))] = kind
    return out


def merge(collected, mapping, answers, seed):
    """{kind: {count, rooms, strings, areas, ...}} sorted by count; strings the model left out go to `_unassigned`."""
    kinds = {}
    seed = set(seed)
    for rid in sorted(mapping):
        got = parse_answer(answers.get(rid, ''))
        for number, norm in enumerate(mapping[rid], 1):
            info = collected['strings'][norm]
            kind = kind_of(norm, got.get(number, '_unassigned'))
            row = kinds.setdefault(kind, {'count': 0, 'n_strings': 0, 'in_client_or_seed': kind in seed, 'rooms': [],
                                          'strings': [], 'areas': {}, '_area_rooms': {}})
            row['count'] += info['count']
            row['n_strings'] += 1
            row['strings'].append([norm, info['count']])
            for area, n in info['areas'].items():
                row['areas'][area] = row['areas'].get(area, 0) + n
            for area, keys in info['area_rooms'].items():
                mine = row['_area_rooms'].setdefault(area, [])
                for key in keys:
                    if key not in mine and len(mine) < AREA_EXAMPLES:
                        mine.append(key)
            for key in info['rooms']:
                if key not in row['rooms'] and len(row['rooms']) < ROOM_EXAMPLES:
                    row['rooms'].append(key)
    for row in kinds.values():
        row['strings'] = sorted(row['strings'], key=lambda s: (-s[1], s[0]))
        row['areas'] = dict(sorted(row['areas'].items(), key=lambda kv: (-kv[1], kv[0])))
    return dict(sorted(kinds.items(), key=lambda kv: (-kv[1]['count'], kv[0])))


def public(kinds):
    """The rows for discovered_kinds.json: no private fields, STRING_ROWS strings a kind (the whole list is string_index)."""
    return {k: dict({f: v for f, v in row.items() if not f.startswith('_')}, strings=row['strings'][:STRING_ROWS])
            for k, row in kinds.items()}


def string_index(kinds):
    """{normalised string: kind} for every string; _amount / _look / _unplaced stand for the `none` strings."""
    return {norm: kind for kind, row in sorted(kinds.items()) for norm, _n in row['strings']}


def reports(kinds, names):
    """{area: text}: per area, the kinds by their count there, with example strings and rooms by name."""
    by_area = collections.defaultdict(list)
    for kind, row in kinds.items():
        for area, n in row['areas'].items():
            by_area[area].append((n, kind, row))
    out = {}
    for area in sorted(by_area):
        lines = ['# %s: what the rooms name, by kind' % area, '',
                 'kind (client or seed: known kind; new: a kind the model made), rows here / rows in all, example '
                 'strings, example rooms', '']
        for n, kind, row in sorted(by_area[area], key=lambda t: (-t[0], t[1])):
            examples = [s for s, _ in row['strings'][:3]]
            rooms = ['%s' % (names.get(k) or k) for k in row['_area_rooms'].get(area, [])]
            lines.append('%-28s %-5s %5d / %-6d %s | %s' % (
                kind, 'known' if row['in_client_or_seed'] else 'new', n, row['count'], '; '.join(examples),
                '; '.join(rooms)))
        out[area] = '\n'.join(lines) + '\n'
    return out


# --- Commands ---------------------------------------------------------------------------------------------------

def load_collected(run):
    return paths.read_json(os.path.join(run, 'collected.json'), missing_ok=False)


def cmd_collect(a):
    collected = collect()
    os.makedirs(a.run, exist_ok=True)
    paths.write_json(os.path.join(a.run, 'collected.json'), collected)
    total = sum(e['count'] for e in collected['strings'].values())
    print('%d strings, %d distinct after normalising (%d prop kinds read) -> %s/collected.json' % (
        total, len(collected['strings']), len(collected['prop_kinds']), a.run))
    return 0


def cmd_batch(a):
    collected = load_collected(a.run)
    prompt = os.path.join(knowledge_dir(), 'prompts', 'discover-1', 'system.md')
    seed, count = build_run(a.run, collected, prompt)
    print('run %s: %d requests of up to %d strings; seed list %d kinds (client kinds + reader kinds seen >= %d times)' % (
        a.run, count, BATCH_SIZE, len(seed), SEED_MIN_COUNT))
    return cmd_submit(a, yes=False)


def cmd_submit(a, yes=None):
    import claude_batch
    yes = a.yes if yes is None else yes
    n, tokens_in, tokens_out, dollars = estimate_run(a.run)
    print('%d requests: about %d tokens in, %d out on %s: about $%.2f in a batch (prices of tools/claude_batch.py PRICES: '
          '%s per million in/out, batch half price)' % (n, tokens_in, tokens_out, MODEL, dollars,
                                                         claude_batch.PRICES[MODEL]))
    print('Submit: python3 tools/discover.py submit --run=%s --yes   (refuses above $%.2f)' % (a.run, MAX_DOLLARS))
    if dollars > MAX_DOLLARS:
        print('REFUSED: the estimate is above $%.2f; nothing sent.' % MAX_DOLLARS)
        return 2
    if not yes:
        print('Nothing sent (dry run).')
        return 0
    return claude_batch.cmd_submit(argparse.Namespace(run=a.run, yes=True, limit=0, only=None, redo=False,
                                                      chunk=claude_batch.CHUNK))


def cmd_merge(a):
    collected = load_collected(a.run)
    mapping = paths.read_json(os.path.join(a.run, 'batches.json'))
    seed = [k for k in open(os.path.join(a.run, 'system.txt'), encoding='utf-8').read().splitlines()[-1].split(', ') if k]
    answers = {}
    for rid in mapping:
        path = os.path.join(a.run, 'out', rid + '.txt')
        if os.path.exists(path):
            with open(path, encoding='utf-8') as handle:
                answers[rid] = handle.read()
    missing = sorted(set(mapping) - set(answers))
    kinds = merge(collected, mapping, answers, seed)
    paths.write_json(a.out, public(kinds))
    with open(a.strings_out, 'wb') as raw, gzip.GzipFile(fileobj=raw, mode='wb', mtime=0) as gz:   # mtime 0: same bytes every time
        gz.write(json.dumps(string_index(kinds), sort_keys=True, separators=(',', ':')).encode('utf-8'))
    folder = a.report_dir or os.path.join(knowledge_dir(), 'census', 'discovery-%s' % a.date)
    os.makedirs(folder, exist_ok=True)
    texts = reports(kinds, collected['names'])
    for area, text in texts.items():
        with open(os.path.join(folder, area + '.txt'), 'w', encoding='utf-8') as handle:
            handle.write(text)
    new = [k for k, r in kinds.items() if not r['in_client_or_seed']]
    print('%d kinds (%d new, %d answers missing: %s) -> %s; %d area reports in %s' % (
        len(kinds), len(new), len(missing), ' '.join(missing) or 'none', a.out, len(texts), folder))
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('command', choices=['collect', 'batch', 'submit', 'merge'])
    parser.add_argument('--run', default=None)
    parser.add_argument('--yes', action='store_true')
    parser.add_argument('--date', default=datetime.date.today().isoformat())
    parser.add_argument('--out', default=OUT_JSON)
    parser.add_argument('--strings-out', default=STRINGS_JSON)
    parser.add_argument('--report-dir', default=None)
    a = parser.parse_args(argv)
    a.run = a.run or default_run()
    return {'collect': cmd_collect, 'batch': cmd_batch, 'submit': cmd_submit, 'merge': cmd_merge}[a.command](a)


if __name__ == '__main__':
    sys.exit(main())
