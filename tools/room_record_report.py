"""The whole-map review pages of tools/room_record.py (plan: fable-room-record-2026-11-12.md, section 4).

    python3 tools/room_record.py report [--area=X] [--date=YYYY-MM-DD]

Reads the records `build` wrote and writes, into <knowledge>/census/room-records-<date>/ (MUME_KNOWLEDGE as discover.py):
  <area>.md   four tables, each ranked by score and capped: Generic (drawn with a stand-in), Missing (read, nothing drawn),
              Disagree (drawn against the reading), Standout (a notice worth more than 60 and nothing unique drawn)
  index.md    per-area counts
  kinds.md    per discovered kind: how many items, in how many rooms drawn / generic / missing, the best quotes, its decision
A row is in game terms: room name, MMapper id, what the words say (the quote and the room's own full strings), what is drawn,
and the kind's state in data/vocab/kind_decisions.json ("undecided" while the file lists none).

Kinds come from data/world/discovery/discovered_strings.json.gz (every string -> kind), else from the strings listed in
discovered_kinds.json. A string filed _amount or _look is how much / what it looks like: it rides on its item as `amount` /
`look` and is never a kind row. Deterministic: no clock, sorted rows.
"""
import collections
import glob
import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import discover  # noqa: E402

ROW_CAP = 40                # rows a table shows per area
KIND_CAP = 400              # kinds kept on kinds.md
STANDOUT_WORTH = 60         # a room's notice worth must exceed this; worth = 2 x the record's score (the lc-2 notice row is not read yet)
QUOTE_MAX = 150
STATE_TABLES = (('generic', 'Generic: drawn with a stand-in'), ('missing', 'Missing: read, nothing drawn'),
                ('disagree', 'Disagree: drawn against the reading'))
# Nothing read is left out (the user, 11-12: "do not drop data because nothing can draw it right now"): every row that is
# not drawn lands in a table. A builder and a state are drawn through the wall kit and the material (Numenorean stone,
# dwarven hewn rock, a ruined wall), so a real one the materials do not carry is a real Missing row. The rows that say nothing to draw today (no
# builder: "natural", "unknown"; no change: "untouched"; 37k of the 53k culture rows on 11-12) get their own table.
NOTHING_TO_DRAW = {'provenance.built_by': ('natural', 'unknown'), 'provenance.state': ('untouched',)}


def says_nothing(item):
    field, _, value = item['what'].partition(':')
    words = value.split()
    return bool(words) and words[0] in NOTHING_TO_DRAW.get(field.strip(), ())


def is_builder(item):
    """A real builder the materials do not carry ("numenorean", "dwarven", "mannish_dunlending"): its own table, so the
    user sees where a people's wall kit should stand and does not, instead of losing it under the props."""
    return item['what'].startswith('provenance.built_by:') and not says_nothing(item)
UNIQUE_GROUPS = ('place', 'objects')    # a drawn item here (or a hand / landmark one) is a piece of its own
NOT_KINDS = ('_amount', '_look', '_unplaced', '_unassigned')


def load_file(path):
    opener = gzip.open if path.endswith('.gz') else open
    with opener(path, 'rt', encoding='utf-8') as handle:
        return json.load(handle)


def load_decisions(path):
    if not os.path.exists(path):
        return {}
    return load_file(path).get('kinds') or {}


def load_index(readings):
    """{normalised string: kind}: the full strings file, else the strings listed in discovered_kinds.json."""
    full = os.path.join(readings, 'discovered_strings.json.gz')
    if os.path.exists(full):
        return load_file(full)
    kinds = load_file(os.path.join(readings, 'discovered_kinds.json'))
    return {norm: kind for kind, row in sorted(kinds.items()) for norm, _n in row.get('strings', [])}


def load_records(folder, only=None):
    """{area: [record]} in file order (build sorts rooms by key)."""
    out = {}
    for path in sorted(glob.glob(os.path.join(folder, '*.jsonl.gz'))):
        area = os.path.basename(path)[:-len('.jsonl.gz')]
        if only and area != only:
            continue
        with gzip.open(path, 'rt', encoding='utf-8') as handle:
            out[area] = [json.loads(line) for line in handle if line.strip()]
    return out


def clip(text, size=QUOTE_MAX):
    text = ' '.join(str(text).split())
    return text if len(text) <= size else text[:size - 1] + '...'


def cell(text, size=QUOTE_MAX):
    return clip(text, size).replace('|', '/')


def drawn_text(drawn):
    value = drawn.get('value')
    value = ' '.join(json.dumps(value, sort_keys=True, ensure_ascii=False).strip('"').split()) if value not in (None, '') else ''
    state = {'generic': 'stand-in', 'missing': 'nothing', 'disagree': 'against the reading'}.get(drawn['state'], drawn['state'])
    return clip('%s %s%s' % (state, value, ' (%s)' % drawn['by'] if drawn.get('by') else '')).strip()


def item_kinds(item, index):
    """(kinds, amounts, looks, strings) of an item's own strings: a kind where the string is listed, never a kind for _amount / _look."""
    kinds, amounts, looks, strings = [], [], [], []
    for text in item.get('raw') or []:
        strings.append(text)
        kind = index.get(discover.normalise(text))
        if kind == '_amount':
            amounts.append(text)
        elif kind == '_look':
            looks.append(text)
        elif kind and kind not in NOT_KINDS and kind not in kinds:
            kinds.append(kind)
    return kinds, amounts, looks, strings


def decision_of(kinds, decisions):
    """'undecided' or the state(s) of the item's kinds in kind_decisions.json."""
    states = sorted({(decisions.get(k) or {}).get('state') or 'undecided' for k in kinds})
    return '/'.join(states) if states else 'undecided'


def item_row(rec, group, item, index, decisions, score):
    kinds, amounts, looks, strings = item_kinds(item, index)
    return {'name': rec['name'], 'id': rec['id'], 'what': item['what'], 'quote': item.get('quote') or '', 'strings': strings,
            'kinds': kinds, 'amount': amounts + ([str(item['amount'])] if item.get('amount') not in (None, '') else []),
            'look': looks, 'drawn': drawn_text(item['drawn']), 'decision': decision_of(kinds, decisions), 'group': group,
            'score': score}


def has_unique_drawn(rec):
    for group, items in rec['groups'].items():
        for item in items:
            if item['drawn']['state'] == 'drawn' and (group in UNIQUE_GROUPS or item['source'].startswith('hand')):
                return True
    return False


def notice_item(rec):
    notice = rec.get('notice')
    if not notice:
        return None
    for item in rec['groups'].get(notice['group'], []):
        if item['what'] == notice['what'] and item['source'] == notice['source']:
            return item
    return None


def worth(rec):
    return round(2 * rec['score'], 1)


def tables_of(records, index, decisions, kind_counts=None):
    """{'generic': rows, 'missing': rows, 'disagree': rows, 'standout': rows}, each ranked by score, then by how common the
    row's kind is map-wide (`kind_counts`, discovered_kinds.json counts), then in this area, then room and what."""
    import room_record
    out = {name: [] for name, _title in STATE_TABLES}
    out['standout'] = []
    out['builder'] = []
    out['quiet'] = []
    out['parked'] = []
    for rec in records:
        for group, items in sorted(rec['groups'].items()):
            for item in items:
                state = item['drawn']['state']
                if state == 'missing' and group == 'culture' and says_nothing(item):
                    out['quiet'].append(item_row(rec, group, item, index, decisions, room_record.item_score(item)))
                    continue
                if state == 'missing' and group == 'culture' and is_builder(item):
                    out['builder'].append(item_row(rec, group, item, index, decisions, room_record.item_score(item)))
                    continue
                if state == 'parked':
                    out['parked'].append(item_row(rec, group, item, index, decisions, room_record.item_score(item)))
                    continue
                if state in out:
                    out[state].append(item_row(rec, group, item, index, decisions, room_record.item_score(item)))
        top = notice_item(rec)
        if top and worth(rec) > STANDOUT_WORTH and not has_unique_drawn(rec):
            out['standout'].append(item_row(rec, rec['notice']['group'], top, index, decisions, worth(rec)))
    kind_counts = kind_counts or {}
    here = collections.Counter(k for rows in out.values() for r in rows for k in r['kinds'])

    def weight(r, counts):
        return max([counts.get(k, 0) for k in r['kinds']] or [0])
    for rows in out.values():
        rows.sort(key=lambda r: (-r['score'], -weight(r, kind_counts), -weight(r, here), r['name'], r['id'], r['what']))
    return out


def what_text(row):
    parts = [row['what']]
    own = [s for s in row['strings'] if s and s not in row['what']]
    if own:
        parts.append('as read: ' + '; '.join(own))
    return '; '.join(parts)


def table_md(title, rows, standout=False):
    lines = ['## %s (%d)' % (title, len(rows)), '']
    if not rows:
        return lines + ['None.', '']
    lines += ['| room | id | what the words say | quote | kind | amount | look | drawn | decision |',
              '|---|---|---|---|---|---|---|---|---|']
    for row in rows[:ROW_CAP]:
        drawn = row['drawn'] if not standout else 'nothing unique drawn; notice worth %s' % row['score']
        lines.append('| %s | %d | %s | %s | %s | %s | %s | %s | %s |' % (
            cell(row['name'], 50), row['id'], cell(what_text(row), 200), cell(row['quote']), cell(', '.join(row['kinds']) or '-'),
            cell(', '.join(row['amount']) or '-', 60), cell(', '.join(row['look']) or '-', 60), cell(drawn), row['decision']))
    if len(rows) > ROW_CAP:
        lines.append('')
        lines.append('%d more not shown.' % (len(rows) - ROW_CAP))
    return lines + ['']


def area_page(area, records, tables):
    lines = ['# %s: what the words say against what is drawn' % area, '',
             '%d rooms. Each table is ranked by score (words that name something x how sure the reading is x how badly it is drawn); '
             'at most %d rows. "kind" is the discovered kind of the string; "decision" is its state in data/vocab/kind_decisions.json.' % (
                 len(records), ROW_CAP), '']
    for state, title in STATE_TABLES:
        lines += table_md(title, tables[state])
    lines += table_md('Built by a people, walls without their kit: the reading names the builder, the materials do not carry it',
                      tables['builder'])
    lines += table_md('Read, nothing to draw today: no builder named, or the place is untouched (kept for later use)',
                      tables['quiet'])
    lines += table_md('Parked: read, no bake step reads it yet (story, views, lore, who used a place, its age)', tables['parked'])
    lines += table_md('Standout, no unique piece: notice worth more than %d, nothing unique drawn' % STANDOUT_WORTH,
                      tables['standout'], True)
    return '\n'.join(lines)


def kind_stats(by_area, index, decisions, discovered):
    """{kind: {items, rooms: {state: set of room keys}, quotes}} over every item whose string is listed."""
    import room_record
    stats = {}
    for records in by_area.values():
        for rec in records:
            for items in rec['groups'].values():
                for item in items:
                    kinds, _a, _l, _s = item_kinds(item, index)
                    for kind in kinds:
                        row = stats.setdefault(kind, {'items': 0, 'rooms': collections.defaultdict(set), 'quotes': {}})
                        row['items'] += 1
                        row['rooms'][item['drawn']['state']].add(rec['key'])
                        quote = (item.get('quote') or '').strip()
                        if quote:
                            score = room_record.item_score(item)
                            if quote not in row['quotes'] or score > row['quotes'][quote]:
                                row['quotes'][quote] = score
    for kind, row in stats.items():
        row['discovered'] = (discovered.get(kind) or {}).get('count', 0)
        row['decision'] = (decisions.get(kind) or {}).get('state') or 'undecided'
        row['best'] = [q for q, _s in sorted(row['quotes'].items(), key=lambda t: (-t[1], t[0]))[:3]]
    return stats


def kinds_page(stats):
    ordered = sorted(stats.items(), key=lambda kv: (-kv[1]['items'], kv[0]))
    lines = ['# Discovered kinds: what the rooms name, and how each is drawn', '',
             '%d kinds with an item in the records; the %d most used are shown. "items" counts record items naming the kind, '
             '"discovered" its rows in the discovery run. Rooms are counted once per state. Strings the model filed under none '
             '(amounts and looks) are not kinds and are not here.' % (len(ordered), min(len(ordered), KIND_CAP)), '',
             '| kind | items | discovered | rooms drawn | rooms generic | rooms missing | 3 best quotes | decision |',
             '|---|---|---|---|---|---|---|---|']
    for kind, row in ordered[:KIND_CAP]:
        rooms = row['rooms']
        lines.append('| %s | %d | %d | %d | %d | %d | %s | %s |' % (
            kind, row['items'], row['discovered'], len(rooms.get('drawn', ())), len(rooms.get('generic', ())),
            len(rooms.get('missing', ())), cell(' / '.join('"%s"' % clip(q, 70) for q in row['best']) or '-', 260), row['decision']))
    if len(ordered) > KIND_CAP:
        lines += ['', '%d more kinds not shown.' % (len(ordered) - KIND_CAP)]
    return '\n'.join(lines + [''])


def index_page(date, counts):
    total = collections.Counter()
    for row in counts.values():
        total.update(row)
    lines = ['# Room records %s: the whole-map review list' % date, '',
             'One page per area (generic, missing, disagree, builder, nothing-to-draw, parked and standout tables), and [kinds](kinds.md) for the user\'s decisions.', '',
             '| area | rooms | generic | missing | disagree | builder | quiet | parked | standout |',
             '|---|---|---|---|---|---|---|---|---|']
    cols = ('rooms', 'generic', 'missing', 'disagree', 'builder', 'quiet', 'parked', 'standout')
    for area, row in sorted(counts.items()):
        lines.append('| [%s](%s.md) | ' % (area, area) + ' | '.join(str(row[k]) for k in cols) + ' |')
    lines.append('| total | ' + ' | '.join(str(total[k]) for k in cols) + ' |')
    return '\n'.join(lines + [''])


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8') as handle:
        handle.write(text)


def report(records_dir, readings, decisions_path, out_dir, date, only=None):
    """Writes the pages; returns {area: {rooms, generic, missing, disagree, standout}}."""
    index = load_index(readings)
    decisions = load_decisions(decisions_path)
    discovered = load_file(os.path.join(readings, 'discovered_kinds.json'))
    by_area = load_records(records_dir, only)
    counts = {}
    for area, records in by_area.items():
        tables = tables_of(records, index, decisions, {k: (v or {}).get('count', 0) for k, v in discovered.items()})
        write(os.path.join(out_dir, area + '.md'), area_page(area, records, tables))
        counts[area] = dict({k: len(v) for k, v in tables.items()}, rooms=len(records))
    if not only:
        write(os.path.join(out_dir, 'index.md'), index_page(date, counts))
        write(os.path.join(out_dir, 'kinds.md'), kinds_page(kind_stats(by_area, index, decisions, discovered)))
    return counts
