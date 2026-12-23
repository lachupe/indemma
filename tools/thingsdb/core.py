"""The things database (docs/current/assets-and-models.md, "The things database"): one record for every thing the project makes a model or a picture for (a
mob, an item, a prop, a building, a wall module, a player character, a creature), in data/things/<family>/<slug>.json,
one pretty-printed file each so that parallel sessions only meet on the same thing.

A record keeps the whole chain, so that a thing can be made again from what it was made from and every choice can
be read back and improved: `subject` (what it is and where its game record is), `briefs` (the written look, its
`why` and `quote`, the exact input and the prompt version: tools/model_writeup.py), `prompts` (the picture and
model prompts tools/meshy/prompt.py built), `pictures` (img.py ids and sha256), `jobs` (Meshy and Tripo task ids
and credits), `models` (each model made, its file and its verdict). The lists are history: appended, never
rewritten. The current state is `active` (pointers into the lists), `decision` (a person's word: not needed,
covered by a pack) and `status`, which is derived from the rest and checked (`check`).

A model's row also says what the model really shows, so that it is found whatever its file is called (ADR 0540):
`shows` (plain words), `names` (the ordinary names somebody would search), `source` (its job, a path under keep/),
`picture` (a picture library id, or a path under keep/), `judged_by` (JUDGED) and, on an earlier take or a duplicate,
`take_of` (the source of the better one). A model whose files were deleted keeps its row with the verdict `deleted`, `deleted`
(the day and whose word) and `was` (the folder it had) in place of `source`, so that nothing points at a folder that is gone. describe() writes them; what uses the model is worked out, never written here
(tools/thingsdb/made.py).

One owner for every fact that can change: pictures are img.py's records (a thing holds the id and the sha),
installed files and licences are data/asset-provenance.json's, the model the game draws is mobs.json's or
items.json's `model`; the model verdict is the thing's. Absolute paths never go into a record (tests/test_store_paths.py).
"""
import json
import os
import re
import unicodedata

import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))  # the project, for the package bake
from bake.shared.paths import ROOT  # noqa: E402 (tools/ is on the path where this package is imported)
THINGS = os.path.join(ROOT, 'data', 'things')
FAMILIES = ('mob', 'item', 'prop', 'building', 'module', 'character', 'creature')
STATUSES = ('wanted', 'briefed', 'pictured', 'modelled', 'accepted', 'installed', 'not-needed', 'pack-covered', 'placeholder', 'rejected', 'deleted')
# 'placeholder': drawn by a procedural stand-in until a model replaces it (FEAT.124, the user, 2026-10-27: "a procedural
# something-that-looks-alike ... and already reminds me to replace it"); `things.py placeholders` lists them.
DECISIONS = (None, 'not-needed', 'pack-covered', 'placeholder')
VERDICTS = ('candidate', 'accepted', 'rejected', 'deleted')
JUDGED = ('render', 'source picture', 'texture', 'file name only')
STORES = ('meshy/', 'tripo/', 'tripo-studio/', 'hi3d/')
# Where a family's game record lives: `subject.db` names it, `subject.key` is its key there.
GAME_DBS = {'data/mobs/mobs.json': 'mobs', 'data/items/items.json': 'items', 'data/items/item_stats.json': 'items'}


def slug(text):
    """A file name for a key: accents dropped, lower case, every run of other characters one dash."""
    text = unicodedata.normalize('NFKD', text or '').encode('ascii', 'ignore').decode('ascii').lower()
    return re.sub(r'[^a-z0-9]+', '-', text).strip('-') or 'thing'


def path_of(thing_id, root=None):
    root = root or THINGS
    family, name = thing_id.split(':', 1)
    if family not in FAMILIES:
        raise ValueError('%s: no family %r (%s)' % (thing_id, family, ', '.join(FAMILIES)))
    return os.path.join(root, family, name + '.json')


def load(thing_id, root=None):
    root = root or THINGS
    path = path_of(thing_id, root)
    if not os.path.exists(path):
        return None
    with open(path, encoding='utf-8') as handle:
        return json.load(handle)


def save(record, root=None):
    """Writes a record the same way every time (sorted keys, one space indent, a trailing newline), only when it
    changed; its status derived first. Returns True when the file changed."""
    root = root or THINGS
    record['status'] = derived_status(record)
    text = json.dumps(record, ensure_ascii=False, indent=1, sort_keys=True) + '\n'
    path = path_of(record['id'], root)
    if os.path.exists(path):
        with open(path, encoding='utf-8') as handle:
            if handle.read() == text:
                return False
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as handle:
        handle.write(text)
    os.replace(tmp, path)
    return True


def records(family=None, root=None):
    """Every record (of one family), by id."""
    root = root or THINGS
    out = {}
    for fam in ([family] if family else FAMILIES):
        folder = os.path.join(root, fam)
        if not os.path.isdir(folder):
            continue
        for name in sorted(os.listdir(folder)):
            if name.endswith('.json'):
                with open(os.path.join(folder, name), encoding='utf-8') as handle:
                    record = json.load(handle)
                out[record['id']] = record
    return out


def by_subject(family, db, root=None):
    """{subject key: id} of a family's records whose game record is in `db`."""
    root = root or THINGS
    return {r['subject']['key']: tid for tid, r in records(family, root).items()
            if isinstance(r.get('subject'), dict) and r['subject'].get('db') == db and 'key' in r['subject']}


def mint(family, key, taken):
    """A new id for a key: its slug, and -2, -3 ... when another thing has it. Minted once, never recomputed: the
    key may be renamed later (the old one goes to `aliases`), the id stays."""
    base = '%s:%s' % (family, slug(key))
    tid, n = base, 1
    while tid in taken:
        n += 1
        tid = '%s-%d' % (base, n)
    return tid


def new_record(thing_id, subject):
    return {'id': thing_id, 'family': thing_id.split(':', 1)[0], 'aliases': [], 'subject': subject, 'decision': None,
            'briefs': [], 'prompts': [], 'pictures': [], 'jobs': [], 'models': [], 'active': {}, 'status': 'wanted'}


def derived_status(record):
    if record.get('decision'):
        return record['decision']
    models = record.get('models', [])
    if any(m.get('verdict') == 'accepted' and m.get('installed') for m in models):
        return 'installed'
    if any(m.get('verdict') == 'accepted' for m in models):
        return 'accepted'
    if any(m.get('verdict') not in ('rejected', 'deleted') for m in models):
        return 'modelled'
    if models and all(m.get('verdict') == 'deleted' for m in models):
        return 'deleted'
    if record.get('pictures'):
        return 'pictured'
    if record.get('briefs'):
        return 'briefed'
    return 'rejected' if models else 'wanted'


def active_brief(record):
    briefs = record.get('briefs', [])
    index = record.get('active', {}).get('brief')
    if index is None or not 0 <= index < len(briefs):
        return briefs[-1] if briefs else None
    return briefs[index]


def add_brief(record, brief):
    """Appends a brief and makes it the active one, unless the newest brief is the same answer to the same input
    (a store run twice). Returns True when the record gained one."""
    briefs = record.setdefault('briefs', [])
    if briefs:
        last = briefs[-1]
        same = ('run', 'request', 'input_hash')
        if all(last.get('provenance', {}).get(k) == brief.get('provenance', {}).get(k) for k in same):
            return False
    briefs.append(brief)
    record.setdefault('active', {})['brief'] = len(briefs) - 1
    return True


def installed_file(row):
    """The installed file of a model row, as a repository path; '' when it is not installed."""
    place = row.get('installed')
    if not isinstance(place, dict):
        return ''
    path = str(place.get('asset') or place.get('path') or '')
    return path[len('res://'):] if path.startswith('res://') else path


def search_names(words):
    """The names as they are kept: lower case, single spaces, each once, in the order given."""
    clean = (' '.join(str(w).split()).lower() for w in words)
    return list(dict.fromkeys(w for w in clean if w))


def owner(known, asset, source):
    """(record, row) of the model with this installed file, else of the one made by this job; (None, None) when new."""
    for record in known.values():
        for row in record.get('models', []):
            if asset and installed_file(row) == asset:
                return record, row
    for record in known.values():
        for row in record.get('models', []):
            if source and source in made_by(row) and (not asset or not installed_file(row)):
                return record, row
    return None, None


def made_by(row):
    """The job paths a model row names as its maker: its `source`, the folder it `was`, or the older `job` with or without its store."""
    job = str(row.get('job') or '').strip('/')
    job = job.split('/', 1)[1] if job.startswith(('keep/', 'storage/')) else job
    return {p for p in (row.get('source'), row.get('was'), *((job, *(s + job for s in STORES)) if job else ())) if p}


def describe(known, shows, names, source='', asset='', family='creature', thing='', take_of='', **facts):
    """Records what a made model shows in the record that has it, else in `thing`, in the record of the better take, or in
    a new one named after its first name. `known` is records(); returns the changed record, which the caller saves. The same
    asset installed from another job keeps the old row, as an earlier take of the new one. A `why` a row has stays: a new one
    goes into its `note`."""
    names, asset = search_names(names), asset.removeprefix('res://')
    if not str(shows).strip() or not names:
        raise ValueError('a made model needs plain words for what it shows and at least one search name')
    record, row = owner(known, asset, source)
    if row is not None and asset and source and made_by(row) and source not in made_by(row) and installed_file(row) == asset:
        old = {k: v for k, v in row.items() if k != 'installed'}
        old['take_of'] = source
        record['models'].insert(record['models'].index(row), old)
        for key in ('md5', 'bytes', 'job', 'file', 'task', 'when', 'why', 'picture', 'judged_by', 'take_of', 'note'):
            row.pop(key, None)
    if row is None:
        better = owner(known, '', take_of)[0] or owner(known, '', source)[0]
        record = known.get(thing) or better
        if record is None:
            tid = mint(family, names[0], known)
            record = known[tid] = new_record(tid, {})
        row = {'verdict': 'accepted' if asset else 'candidate'}
        record.setdefault('models', []).append(row)
    row.update({'shows': ' '.join(str(shows).split()), 'names': names})
    if facts.get('why') and row.get('why') not in (None, '', facts['why']):
        facts['note'] = facts.pop('why')
    row.update({k: v for k, v in dict(facts, source=source, take_of=take_of).items() if v})
    if asset and installed_file(row) != asset:
        row['installed'] = {'asset': asset}
    if row.get('verdict') == 'deleted':
        row['was'] = row.pop('source', '') or row.get('was', '')
    return record


def body_names(shows, names, keys=()):
    """The search names of a body about to be installed: those given and the mobs it was made for (a room line is no name).
    ValueError, which says what to give, when it lacks its plain words or a name."""
    if not str(shows or '').strip():
        raise ValueError('say what the body really shows in plain words: --shows "brown trout, side view"')
    found = search_names([*(names or ()), *(k for k in keys if not k.startswith('line:'))])
    if not found:
        raise ValueError('give the ordinary names somebody would search: --names trout,fish')
    return found


def record_body(asset, shows, names, source='', mobs=(), request='', root=None):
    """Records an installed creature body in the thing it was requested as, else in its only mob's record, else in one of
    its own; returns the record's id."""
    known = records(root=root)
    thing = request
    if thing not in known and len(mobs) == 1:
        thing = by_subject('mob', 'data/mobs/mobs.json', root).get(mobs[0], '')
    record = describe(known, shows, names, source=source, asset=asset, thing=thing, verdict='accepted')
    save(record, root)
    return record['id']


def model_problems(record):
    """What is wrong with the made-model facts of a record's rows."""
    problems = []
    for row in record.get('models', []):
        name = row.get('source') or installed_file(row) or row.get('job') or '?'
        told = 'shows' in row or 'names' in row
        if told or record.get('family') == 'creature':
            if not isinstance(row.get('shows'), str) or not row['shows'].strip():
                problems.append('model %s: no words for what it shows' % name)
            names = row.get('names')
            if not isinstance(names, list) or not names or names != search_names(names):
                problems.append('model %s: names is not a list of lower-case names' % name)
        if 'judged_by' in row and row['judged_by'] not in JUDGED:
            problems.append('model %s: judged_by %r' % (name, row['judged_by']))
        for key in ('source', 'take_of'):
            if key in row and not str(row[key]).startswith(STORES):
                problems.append('model %s: %s %r is not a job under keep/' % (name, key, row[key]))
        if row.get('verdict') == 'deleted':
            if not row.get('deleted') or row.get('source') or row.get('installed'):
                problems.append('model %s: a deleted model says when and why in `deleted` and has no source and no installed file' % (row.get('was') or name))
            if 'was' in row and not str(row['was']).startswith(STORES):
                problems.append('model %s: was %r is not a job under keep/' % (name, row['was']))
        if str(row.get('picture', '')).startswith(('../', 'storage/')):
            problems.append('model %s: its picture is in scratch: %s' % (name, row['picture']))
    return problems


ABSOLUTE = re.compile(r'(^|[\s"\'])/(home|Users|tmp|mnt)/')
SILHOUETTE_FILE = re.compile(r'"(?:res://assets/creatures/)?silhouettes/([a-z_]+)\.tscn"')
SILHOUETTE_PREFIX = 'silhouette:'


def check(record, thing_id=None, game_keys=None):
    """The problems of one record: its id and file agree, the lists and values are known ones, the status is the
    derived one, the game record is still there, no machine path."""
    problems = []
    tid = record.get('id', '')
    if thing_id and tid != thing_id:
        problems.append('id %r in the file of %r' % (tid, thing_id))
    family = tid.split(':', 1)[0]
    if family not in FAMILIES or record.get('family') != family:
        problems.append('family %r of %r' % (record.get('family'), tid))
    if record.get('decision') not in DECISIONS:
        problems.append('decision %r' % record.get('decision'))
    if record.get('status') != derived_status(record):
        problems.append('status %r, derived %r' % (record.get('status'), derived_status(record)))
    for model in record.get('models', []):
        if model.get('verdict') not in VERDICTS:
            problems.append('model verdict %r' % model.get('verdict'))
    problems += model_problems(record)
    subject = record.get('subject') or {}
    if not isinstance(subject, dict):       # the schema: {db, key} (where the game record is) or {}; a sentence is a description, not a subject
        problems.append('subject is a %s, not {db, key}: %r' % (type(subject).__name__, str(subject)[:60]))
        subject = {}
    if game_keys is not None and subject.get('db') in GAME_DBS and subject.get('key') not in game_keys.get(subject['db'], ()):
        problems.append('%s has no %r any more (a rename? put the old key in aliases)' % (subject['db'], subject.get('key')))
    text = json.dumps(record, ensure_ascii=False)
    if ABSOLUTE.search(text):
        problems.append('a machine path in the record')
    for shape in sorted(set(SILHOUETTE_FILE.findall(text))):
        problems.append('silhouettes/%s.tscn: a silhouette is named %s%s since PERF.3 (CreatureCatalogue)' % (
            shape, SILHOUETTE_PREFIX, shape))
    return problems
