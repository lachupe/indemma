#!/usr/bin/env python3
"""Model write-ups for mobs and items: what model fits each, and a brief to make one (look, size, colours, culture,
a picture prompt for Meshy or Tripo), written by Claude through the Batch API (tools/claude_batch.py). This tool
does the mechanical parts round the writing, never the writing itself:

  prepare  writes a run folder for tools/claude_batch.py (--run=DIR): the prompt (data/model_writeups/prompt_<kind>.md,
           with the client's archetypes or weapon kits filled in) as the cached system prompt, and the records in
           groups of --group (15), one JSON object a line: for mobs, data/mobs/mobs.json with where they are met
           (data/mobs/zone_models.json), what the client draws today (`git show docs-archive-2026-10-21:docs/model-coverage-mobs.md`, the hand model,
           data/mobs/notables.json); for items, data/items/items.json joined with data/items/item_stats.json and who
           carries them (the mobs' mumedb gear). Items are those a figure shows (weapons, shields, armour, helms,
           cloaks, lights, instruments) unless --all. Records with a stored write-up of the current prompt are left
           out (--redo keeps them in). --keys=FILE takes only the keys listed.
  store    checks every answer of the run and adds every line that passes as a brief of its thing in the things
           database (data/things/mob|item/<slug>.json, docs/current/assets-and-models.md, "The things database"; made when missing): the answer with its `why`
           and `quote`, the exact input record, the prompt's version (frozen in data/model_writeups/prompts/), the
           model, effort, run and request, and the lore card's and painting's hashes.
           A line fails on: an unknown key, a value outside its list, a quote that is not a verbatim part of the
           record's own text (whitespace and case folded), a prompt over 600 characters. The keys that failed or
           never came are written to DIR/again.txt (send them again with claude_batch.py submit --only after
           `prepare --keys=DIR/again.txt` into a new folder) and the reasons to DIR/problems.txt.
  stats    counts of the stored write-ups by fit, route or kit, culture.

Usage:
  python3 tools/model_writeup.py prepare --kind=mobs --run=<storage>/writeups/mobs-1 [--group=15] [--all] [--keys=FILE]
  python3 tools/claude_batch.py estimate <storage>/writeups/mobs-1
  python3 tools/claude_batch.py submit <storage>/writeups/mobs-1 --limit=2 --yes     (a pilot)
  python3 tools/claude_batch.py wait <storage>/writeups/mobs-1
  python3 tools/model_writeup.py store --kind=mobs --run=<storage>/writeups/mobs-1
"""
import argparse
import collections
import datetime
import hashlib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
from thingsdb import core  # noqa: E402

ROOT = store_paths.ROOT
DATA = os.path.join(ROOT, 'data')
OUT = os.path.join(DATA, 'model_writeups')
PROMPTS = os.path.join(OUT, 'prompts')          # every prompt version exactly as sent, frozen: <version>.txt
LORE = os.path.join(DATA, 'world', 'readings', 'lore')
ZONES = os.path.join(ROOT, 'tools', 'meshy', 'zones.json')   # Freyja's paintings read into words, per zone
PROMPT_LIMIT = 600
GROUP = 15
OUT_TOKENS = {'mobs': 420, 'items': 380}    # an answer line, guessed from the schema; thinking comes on top

ENUMS = {
    'mobs': {'fit': ('keep', 'variant', 'new'), 'route': ('pack', 'meshy', 'tripo'),
             'build': ('slight', 'lean', 'average', 'stocky', 'heavy', 'huge'),
             'age': ('young', 'adult', 'old', 'ancient', 'ageless'), 'basis': ('stated', 'implied', 'guess')},
    'items': {'category': ('weapon', 'shield', 'armour', 'helm', 'cloak', 'clothing', 'jewel', 'light', 'instrument',
                           'container', 'tool', 'other'),
              'fit': ('kit', 'new'), 'shown': ('in hand', 'on back', 'at belt', 'worn', 'not shown'),
              'condition': ('new', 'used', 'worn', 'battered', 'ancient'), 'basis': ('stated', 'implied', 'guess')},
}
# Items a figure shows: their stats' type, slot or identified type says weapon, shield, armour or worn gear.
SHOWN_TYPE = re.compile(r'weapon|missile|armour|armor|shield|buckler|chain|plate|leather|light|instrument|sheath|charging', re.I)
SHOWN_SLOT = ('Shields', 'Bucklers', 'Head', 'Body', 'About body', 'Arms', 'Legs', 'Hands', 'Feet', 'Held')


def fold(text):
    return ' '.join(str(text or '').replace('’', "'").split()).lower()


# --- The prompts ----------------------------------------------------------------------------------------------

def prompt_file(kind):
    return os.path.join(OUT, 'prompt_%s.md' % kind)


def prompt_version(kind):
    with open(prompt_file(kind), encoding='utf-8') as handle:
        found = re.search(r'\(([a-z]{2}-\d+)\)', handle.readline())
    if not found:
        raise SystemExit('%s: no version in its first line' % prompt_file(kind))
    return found.group(1)


def prompt_text(kind):
    with open(prompt_file(kind), encoding='utf-8') as handle:
        text = handle.read().split('\n---\n', 1)[1].strip()
    if kind == 'mobs':
        archetypes = sorted(store_paths.read_json(os.path.join(DATA, 'creature_catalogue.json'))['archetypes'])
        return text.replace('{{ARCHETYPES}}', ', '.join(archetypes))
    kits = sorted(store_paths.read_json(os.path.join(DATA, 'weapons.json'))['kits'])
    return text.replace('{{KITS}}', ', '.join(kits))


def frozen_prompt(kind):
    """The prompt as sent, kept in PROMPTS/<version>.txt: written on first use; a different text under the same
    version is refused (bump the version in the prompt's heading), so every stored write-up's prompt can be read back."""
    version, text = prompt_version(kind), prompt_text(kind)
    path = os.path.join(PROMPTS, '%s.txt' % version)
    if os.path.exists(path):
        with open(path, encoding='utf-8') as handle:
            if handle.read() != text + '\n':
                raise SystemExit('%s differs from the prompt now sent under %s (or the archetypes or kits changed): bump '
                                 'the version in %s' % (path, version, prompt_file(kind)))
    else:
        os.makedirs(PROMPTS, exist_ok=True)
        with open(path, 'w', encoding='utf-8') as handle:
            handle.write(text + '\n')
    return version, text


def allowed(kind):
    if kind == 'mobs':
        return {'archetype': set(store_paths.read_json(os.path.join(DATA, 'creature_catalogue.json'))['archetypes'])}
    return {'kit': set(store_paths.read_json(os.path.join(DATA, 'weapons.json'))['kits']) | {''}}


# --- The records ----------------------------------------------------------------------------------------------

def coverage_rows():
    """model-coverage-mobs.md's table (tools/model_coverage.gd writes it to <storage>/reports/model-coverage/):
    mob -> what the client draws today (archetype, model, how)."""
    rows = {}
    path = os.path.join(store_paths.reports('model-coverage', create=False), 'model-coverage-mobs.md')
    if not os.path.exists(path):
        return rows
    section = ''
    with open(path, encoding='utf-8') as handle:
        for line in handle:
            if line.startswith('## '):
                section = line[3:].split('(')[0].strip()
            cells = [c.strip() for c in line.strip().strip('|').split('|')]
            if len(cells) >= 4 and line.startswith('| ') and cells[0] not in ('mob', '---'):
                rows[cells[0]] = {'class': section, 'archetype': cells[1], 'model': cells[2], 'how': cells[3],
                                  'smob': bool(len(cells) > 4 and 'smob' in cells[4])}
    return rows


def zone_slug(zone):
    """An area's name as the lore cards and zones.json file it: lowercase, no leading "the ", dashes."""
    return re.sub(r'[^a-z0-9]+', '-', re.sub(r'^the ', '', (zone or '').lower())).strip('-')


def zone_context(zone):
    """(text, sources) for one zone: its lore card and Freyja's painting in words (tools/meshy/zones.json), and
    the painting's file for --paintings."""
    slug = zone_slug(zone)
    parts, sources = ['## Zone: %s' % zone, ''], {'zone': zone}
    card_path = os.path.join(LORE, slug + '.md')
    if os.path.exists(card_path):
        with open(card_path, encoding='utf-8') as handle:
            card = handle.read().strip()
        parts += ['### Lore card', '', card, '']
        with open(card_path, 'rb') as handle:
            raw = handle.read()
        # The git blob id: `git cat-file -p <it>` gives back the exact card the writer read.
        sources['lore'] = {'file': os.path.relpath(card_path, ROOT), 'sha': sha(card),
                           'git_blob': hashlib.sha1(b'blob %d\0' % len(raw) + raw).hexdigest()}
    painting = (store_paths.read_json(ZONES, missing_ok=True, default={}) or {}).get(slug)
    if painting:
        words = {k: painting[k] for k in ('landscape', 'palette', 'mood', 'cultures', 'notes') if painting.get(k)}
        parts += ["### Freyja's painting of the zone, in words (the colour and style reference of the client's zone looks)",
                  '', json.dumps(words, ensure_ascii=False), '']
        sources['painting'] = {'file': painting.get('painting'), 'words_sha': sha(json.dumps(words, sort_keys=True))}
    return '\n'.join(parts), sources


def sha(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()[:12]


def input_hash(record):
    return sha(json.dumps(record, sort_keys=True, ensure_ascii=False))


def map_zones(map_path):
    """A room line (folded) -> {area: rooms}, from the map's room contents (what was seen when each room was
    mapped): where a mob is met, as FEAT.8 found it."""
    if not map_path or not os.path.exists(map_path):
        return {}
    from bake.inputs import room_reading as rr
    mm = rr.load(map_path)
    seen = collections.defaultdict(collections.Counter)
    for i, room in mm.items():
        for line in (room['contents'] or '').splitlines():
            line = fold(re.sub(r'\s*\(.*?\)\s*$', '', line))
            if line:
                seen[line][rr.area_of(mm, i) or 'no area'] += 1
    return seen


def mob_zones(map_path=None):
    zones = collections.defaultdict(set)
    seen = map_zones(map_path)
    if seen:
        db = store_paths.read_json(os.path.join(DATA, 'mobs', 'mobs.json'))
        for key, mob in db['mobs'].items():
            for line in mob.get('room', []):
                for area, _ in seen.get(fold(re.sub(r'\s*\(.*?\)\s*$', '', line)), collections.Counter()).most_common(3):
                    if area != 'no area':
                        zones[key].add(area)
    data = store_paths.read_json(os.path.join(DATA, 'mobs', 'zone_models.json'), missing_ok=True, default={'zones': {}})
    for zone, entry in data['zones'].items():
        for model in entry.get('models', {}).values():
            for mob in model.get('mobs', []):
                zones[mob].add(zone)
    return zones


def notable_of(notables, mob):
    names = {fold(n) for n in mob.get('names', [])}
    for key, entry in notables.items():
        if fold(key) in names or names & {fold(n) for n in entry.get('names', [])}:
            return {k: entry[k] for k in ('title', 'role', 'archetype', 'models', 'height', 'accessories') if k in entry}
    return None


def mob_records(map_path=None):
    db = store_paths.read_json(os.path.join(DATA, 'mobs', 'mobs.json'))
    notables = store_paths.read_json(os.path.join(DATA, 'mobs', 'notables.json'), missing_ok=True, default={'notables': {}})['notables']
    coverage, zones, groups = coverage_rows(), mob_zones(map_path), db.get('aggro_groups', {})
    records = {}
    for key, mob in sorted(db['mobs'].items()):
        src = mob.get('sources', {})
        rec = {'key': key, 'names': mob.get('names', []), 'room': mob.get('room', [])}
        for field in ('race', 'side'):
            if mob.get(field):
                rec[field] = mob[field]
        if mob.get('aggro_group') in groups:
            rec['aggro'] = groups[mob['aggro_group']].get('label')
        if zones.get(key):
            rec['zones'] = sorted(zones[key])
        for entry in src.get('mumedb', [])[:1]:
            rec['mumedb'] = {k: entry[k] for k in ('level', 'sex', 'kind', 'alignment', 'attacks', 'description') if entry.get(k)}
            if entry.get('gear'):
                rec['mumedb']['gear'] = ['%s (%s)' % (g.get('item'), g.get('slot')) for g in entry['gear']]
        wiki = {}
        for name, entries in src.items():
            if name.startswith('wiki') and isinstance(entries, list):
                for entry in entries:
                    for field in ('location', 'loads', 'strategy', 'description'):
                        if entry.get(field) and field not in wiki:
                            wiki[field] = str(entry[field])[:700]
        if wiki:
            rec['wiki'] = wiki
        now = {}
        if key in coverage:
            now = {k: coverage[key][k] for k in ('archetype', 'model', 'how') if coverage[key][k]}
            if coverage[key]['smob']:
                now['smob'] = True
        if mob.get('model'):
            now['how'] = 'hand'
            now.update({k: mob['model'][k] for k in ('archetype', 'model') if mob['model'].get(k)})
        notable = notable_of(notables, mob)
        if notable:
            now['notable'] = notable
        rec['now'] = now
        text = ' '.join([' '.join(rec['names']), ' '.join(rec['room']), rec.get('mumedb', {}).get('description', ''),
                         ' '.join(rec.get('mumedb', {}).get('gear', [])),
                         ' '.join(str(v) for v in wiki.values()), key])
        records[key] = (rec, text)
    return records


def carriers():
    """Item name (folded) -> [mob (race)] from the mobs' mumedb gear."""
    out = collections.defaultdict(list)
    db = store_paths.read_json(os.path.join(DATA, 'mobs', 'mobs.json'))
    for key, mob in db['mobs'].items():
        for entry in mob.get('sources', {}).get('mumedb', []):
            for gear in entry.get('gear', []):
                for name in (gear.get('key'), gear.get('item')):
                    if name:
                        label = '%s (%s)' % (key, mob.get('race') or '?')
                        if label not in out[fold(name)]:
                            out[fold(name)].append(label)
    return out


def item_shown(stats):
    ident = (stats.get('mumedb') or {}).get('identify') or {}
    return bool(SHOWN_TYPE.search(str(stats.get('type') or '')) or SHOWN_TYPE.search(str(ident.get('type') or ''))
                or stats.get('slot') in SHOWN_SLOT)


def item_records(everything=False):
    items = store_paths.read_json(os.path.join(DATA, 'items', 'items.json'))['items']
    stats = store_paths.read_json(os.path.join(DATA, 'items', 'item_stats.json'))['items']
    weapons = store_paths.read_json(os.path.join(DATA, 'weapons.json'))
    carried = carriers()
    records = {}
    for key in sorted(set(items) | set(stats)):
        item, stat = items.get(key, {}), stats.get(key, {})
        description = item.get('description', '')
        if not description or key.startswith('line:') or re.search(r'\bmap\b', key) or description.count('|') > 6:
            continue
        if not everything and not item_shown(stat):
            continue
        rec = {'key': key, 'names': item.get('names') or [stat.get('name', key)], 'keywords': item.get('keywords', []),
               'description': description}
        for field in ('type', 'slot', 'weight', 'damage', 'flags'):
            if stat.get(field):
                rec[field] = stat[field]
        mumedb = stat.get('mumedb') or {}
        if (mumedb.get('identify') or {}).get('type'):
            rec['identify'] = mumedb['identify']['type']
        if mumedb.get('consider'):
            rec['consider'] = mumedb['consider']
        who = carried.get(fold(key)) or carried.get(fold((item.get('names') or [''])[0]))
        if who:
            rec['carried_by'] = who[:8]
        model = (item.get('model') or {}).get('path') or (weapons['models'].get(key) if isinstance(weapons['models'].get(key), str) else '')
        rec['now'] = {'model': model} if model else {}
        records[key] = (rec, ' '.join([' '.join(rec['names']), ' '.join(rec['keywords']), description, key]))
    return records


def records_of(kind, everything=False, map_path=None):
    return mob_records(map_path) if kind == 'mobs' else item_records(everything)


# --- The store ------------------------------------------------------------------------------------------------

FAMILY = {'mobs': 'mob', 'items': 'item'}


def subject_db(kind, key):
    """Where a thing's game record is: mobs.json for a mob; items.json for an item it has, else item_stats.json."""
    if kind == 'mobs':
        return 'data/mobs/mobs.json'
    items = store_paths.read_json(os.path.join(DATA, 'items', 'items.json'))['items']
    return 'data/items/items.json' if key in items else 'data/items/item_stats.json'


def stored(kind):
    """{game key: the active brief} of the things of this kind (data/things/, tools/thingsdb)."""
    out = {}
    for record in core.records(FAMILY[kind]).values():
        brief = core.active_brief(record)
        if brief and record['subject'].get('key'):
            out[record['subject']['key']] = brief
    return out


def check_line(kind, row, records, extra):
    problems = []
    key = row.get('key')
    if key not in records:
        return ['unknown key %r' % key]
    for field, values in ENUMS[kind].items():
        if row.get(field) not in values:
            problems.append('%s %r not in %s' % (field, row.get(field), '|'.join(values)))
    for field, values in extra.items():
        if row.get(field) not in values:
            problems.append('%s %r not a known one' % (field, row.get(field)))
    prompt = row.get('prompt') or ''
    if not prompt or len(prompt) > PROMPT_LIMIT + 40:
        problems.append('prompt of %d characters' % len(prompt))
    for field in ('look', 'why'):
        if not row.get(field):
            problems.append('no %s' % field)
    quote = fold(row.get('quote'))
    if row.get('basis') != 'guess' and not quote:
        problems.append('no quote for basis %s' % row.get('basis'))
    # A quote may leave words out with an ellipsis: every part must then be verbatim.
    parts = [part.strip() for part in re.split(r'\.\.\.|\u2026', quote) if part.strip()]
    if quote and not all(part in fold(records[key][1]) for part in parts):
        problems.append('quote not in the text: %r' % row.get('quote'))
    if kind == 'mobs' and not isinstance(row.get('height_m'), (int, float)):
        problems.append('height_m not a number')
    if kind == 'items' and not (isinstance(row.get('size_m'), list) and len(row['size_m']) == 3):
        problems.append('size_m not [l, w, t]')
    return problems


# --- The commands ---------------------------------------------------------------------------------------------

def cmd_prepare(a):
    records = records_of(a.kind, a.all, a.map)
    keys = sorted(records)
    if a.keys:
        with open(a.keys, encoding='utf-8') as handle:
            wanted = {line.strip() for line in handle if line.strip()}
        keys = [k for k in keys if k in wanted]
    version, text = frozen_prompt(a.kind)
    have = stored(a.kind)
    if not a.redo:
        keys = [k for k in keys if have.get(k, {}).get('provenance', {}).get('prompt') != version
                or have[k]['provenance'].get('input_hash') != input_hash(records[k][0])]
    if a.kind == 'mobs':
        # Grouped by the zone they are met in, so that a request carries the lore and painting of one or two zones.
        keys.sort(key=lambda k: ((records[k][0].get('zones') or ['~'])[0], k))
    run = a.run
    os.makedirs(os.path.join(run, 'in'), exist_ok=True)
    with open(os.path.join(run, 'system.txt'), 'w', encoding='utf-8') as handle:
        handle.write(text + '\n')
    manifest, requests, start = {}, [], 0
    while start < len(keys):
        group = keys[start:start + a.group]
        if a.kind == 'mobs':
            first = (records[group[0]][0].get('zones') or ['~'])[0]
            same = [k for k in group if (records[k][0].get('zones') or ['~'])[0] == first]
            group = same if len(same) >= 5 or len(same) == len(group) else group
        start += len(group)
        rid = '%s-%04d' % (a.kind, len(requests) + 1)
        zones = []
        for k in group:
            for zone in (records[k][0].get('zones') or [])[:1]:
                if zone not in zones:
                    zones.append(zone)
        context, sources, images = [], [], []
        for zone in zones[:3]:
            words, source = zone_context(zone)
            context.append(words)
            sources.append(source)
            painting = (source.get('painting') or {}).get('file')
            if a.paintings and painting and painting_path(painting):
                images.append(painting_path(painting))
        lines = [json.dumps(records[k][0], ensure_ascii=False) for k in group]
        with open(os.path.join(run, 'in', '%s.txt' % rid), 'w', encoding='utf-8') as handle:
            handle.write('\n'.join(context) + ('\n---\n\n' if context else '')
                         + 'Write one JSON line for each of these %d %s, in this order.\n\n' % (len(group), a.kind)
                         + '\n'.join(lines) + '\n')
        manifest[rid] = {'keys': group, 'context': sources}
        request = {'id': rid, 'file': 'in/%s.txt' % rid, 'out_tokens': OUT_TOKENS[a.kind] * len(group)}
        if images:
            request['images'] = images
        requests.append(request)
    with open(os.path.join(run, 'requests.jsonl'), 'w', encoding='utf-8') as handle:
        for request in requests:
            handle.write(json.dumps(request) + '\n')
    with open(os.path.join(run, 'manifest.json'), 'w', encoding='utf-8') as handle:
        json.dump({'kind': a.kind, 'prompt': version, 'inputs': {k: records[k][0] for k in keys}, 'requests': manifest},
                  handle, ensure_ascii=False, indent=1)
        handle.write('\n')
    with open(os.path.join(run, 'job.json'), 'w', encoding='utf-8') as handle:
        json.dump({'model': a.model, 'effort': a.effort, 'max_tokens': 32000, 'system_file': 'system.txt',
                   'note': '%s write-ups %s, tools/model_writeup.py prepare' % (a.kind, version)}, handle, indent=1)
        handle.write('\n')
    print('%d %s in %d requests into %s (%d of %d left out: stored at %s with the same input)%s' % (
        len(keys), a.kind, len(requests), run, len(records) - len(keys), len(records), version,
        '; %d paintings attached' % sum(len(r.get('images', [])) for r in requests) if a.paintings else ''))
    return 0


def painting_path(name):
    """A painting's file: MUME_AREA_IMAGES, the store pack zones (FEAT.439), or MMapper's build beside the checkout."""
    roots = [os.environ.get('MUME_AREA_IMAGES', ''), os.path.join(ROOT, 'assets', 'zones')] + [
        os.path.join(ROOT, '..', 'MMapper', d, 'assets')
        for d in ('build-release', 'build')]
    for root in roots:
        if root and os.path.exists(os.path.join(root, name)):
            return os.path.abspath(os.path.join(root, name))
    return ''


def answer_lines(text):
    rows = []
    for line in text.splitlines():
        line = line.strip().rstrip(',')
        if line.startswith('{') and line.endswith('}'):
            try:
                rows.append(json.loads(line))
            except ValueError:
                pass
    return rows


def cmd_store(a):
    """Every answer that passes its check becomes a brief of its thing (data/things/<family>/<slug>.json, made when
    missing); the rest go to RUN/again.txt and RUN/problems.txt."""
    manifest = store_paths.read_json(os.path.join(a.run, 'manifest.json'))
    job = store_paths.read_json(os.path.join(a.run, 'job.json'))
    kind = manifest['kind']
    family = FAMILY[kind]
    records, extra = records_of(kind, True, a.map), allowed(kind)
    inputs = manifest.get('inputs', {})
    today = datetime.date.today().isoformat()
    ids = {}
    for db in ('data/mobs/mobs.json',) if kind == 'mobs' else ('data/items/items.json', 'data/items/item_stats.json'):
        ids.update({(db, key): tid for key, tid in core.by_subject(family, db).items()})
    taken = set(core.records(family))
    again, problems, kept, changed = [], [], 0, 0
    for rid, entry in sorted(manifest['requests'].items()):
        group = entry['keys']
        path = os.path.join(a.run, 'out', '%s.txt' % rid)
        if not os.path.exists(path):
            again += group
            continue
        with open(path, encoding='utf-8') as handle:
            rows = {row.get('key'): row for row in answer_lines(handle.read())}
        for key in group:
            row = rows.get(key)
            if row is None:
                again.append(key)
                problems.append('%s: no line' % key)
                continue
            found = check_line(kind, row, records, extra)
            if found:
                again.append(key)
                problems += ['%s: %s' % (key, p) for p in found]
                continue
            source = inputs.get(key, records[key][0])
            brief = {k: v for k, v in row.items() if k not in ('key', 'prompt')}
            brief['brief'] = row['prompt']
            brief['v'] = manifest['prompt']
            brief['provenance'] = {'prompt': manifest['prompt'], 'prompt_file': 'data/model_writeups/prompts/%s.txt' % manifest['prompt'],
                                   'writer': job['model'], 'effort': job.get('effort'), 'written_on': today,
                                   'run': os.path.basename(os.path.abspath(a.run)), 'request': rid,
                                   'input_hash': input_hash(source), 'context': entry.get('context', [])}
            brief['input'] = source
            db = subject_db(kind, key)
            tid = ids.get((db, key))
            record = core.load(tid) if tid else None
            if record is None:
                tid = core.mint(family, key, taken)
                taken.add(tid)
                ids[(db, key)] = tid
                record = core.new_record(tid, {'db': db, 'key': key})
            if core.add_brief(record, brief):
                kept += 1
            if core.save(record):
                changed += 1
    with open(os.path.join(a.run, 'again.txt'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(k + '\n' for k in again))
    with open(os.path.join(a.run, 'problems.txt'), 'w', encoding='utf-8') as handle:
        handle.write(''.join(p + '\n' for p in problems))
    print('%d briefs added, %d thing files written under data/things/%s/; %d to write again (again.txt, problems.txt)' % (
        kept, changed, family, len(again)))
    return 0


def cmd_stats(a):
    rows = list(stored(a.kind).values())
    fields = ('fit', 'route', 'archetype', 'culture') if a.kind == 'mobs' else ('fit', 'category', 'kit', 'culture')
    print('%d %s with a brief' % (len(rows), a.kind))
    for field in fields:
        counts = collections.Counter(str(r.get(field)) for r in rows)
        print('  %s: %s' % (field, ', '.join('%s %d' % (v, n) for v, n in counts.most_common(15))))
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('command', choices=('prepare', 'store', 'stats'))
    ap.add_argument('--kind', choices=('mobs', 'items'))
    ap.add_argument('--run')
    ap.add_argument('--group', type=int, default=GROUP)
    ap.add_argument('--all', action='store_true', help='prepare, items: every item, not only those a figure shows')
    ap.add_argument('--keys', help='prepare: only the keys listed in this file')
    ap.add_argument('--redo', action='store_true', help='prepare: also the records with a stored write-up')
    ap.add_argument('--map', default=store_paths.map_path(), help='the MMapper export: where mobs are met (room contents)')
    ap.add_argument('--model', default='claude-opus-5-5')
    ap.add_argument('--effort', default='medium')
    ap.add_argument('--paintings', action='store_true', help="prepare, mobs: attach the zone's painting itself (an image) as well as its words")
    a = ap.parse_args(argv)
    if a.command == 'store':
        if not a.run:
            ap.error('store: --run')
        return cmd_store(a)
    if not a.kind:
        ap.error('--kind')
    if a.command == 'stats':
        return cmd_stats(a)
    if not a.run:
        ap.error('prepare: --run')
    return cmd_prepare(a)


if __name__ == '__main__':
    sys.exit(main())
