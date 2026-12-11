#!/usr/bin/env python3
"""Checks the cloud room heights' readings (TASK.md in data/world/readings/cloud/) against the map: nothing is taken on trust.

    python3 tools/readings_cloud/check_heights.py [FILE.jsonl ...]     default: readings/*.jsonl in data/world/readings/cloud/

The map is --map=, else store_paths.map_path(). Exit 0 and a last line ending `passed`, or exit 1 with every problem and the
hall it is in. A record is one line of JSON, one hall:

  hall          the hall's id in candidates.tsv
  rooms         the keys of ALL the hall's rooms, as find_candidates.py groups them
  ceiling       crawl | low | ordinary | high | very_high | out_of_sight | open
  height_m      a number only where the text gives one, converted to metres; else null
  height_words  the text's own words for that number, verbatim from a room of the hall; "" where height_m is null
  span          hall: the verdict holds for every room of the hall;  room: only for the rooms listed in `at`
  at            the keys the verdict holds for (span room); left out or [] for span hall
  others        rooms of the hall whose text says something else: [{"rooms": [...], "ceiling": ..., "basis": ...,
                "quotes": [...]}]; a hall with `others` has a doubt that says so
  width         the text's own statement of how wide the room is, in a few words, or ""; never a number of yours
  basis         stated | implied | none.  none: the text says nothing of the room's height (the word matched
                something else); then `ceiling` is ordinary and `why` says what the match was about
  quotes        [{"room": key, "text": "..."}]: verbatim, at least three words, from that room's name, description,
                contents or note; the room is one of the hall's or one way from it (a neighbour that describes it)
  doubts        sentences; [] where there is none
  reader        the model that read it

What is checked: the hall and its rooms; the vocabulary; every quote a verbatim substring of its room's text
(whitespace folded); for stated and implied at least one quote that is not from a room's NAME alone (a name is no
evidence of a height); a told height's words in a room of the hall and its metres inside the verdict's band (BANDS);
`at` and `others` inside the hall and apart; a doubt where rooms disagree; a hall read once.
"""
import argparse
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import find_candidates as fc  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402

VERDICTS = ('crawl', 'low', 'ordinary', 'high', 'very_high', 'out_of_sight', 'open')
BASES = ('stated', 'implied', 'none')
# The verdict a told height belongs to, in metres from (inclusive) to (exclusive). A man is 1.8; a storey 4.6.
BANDS = {'crawl': (0.0, 1.5), 'low': (1.5, 2.4), 'ordinary': (2.4, 4.5), 'high': (4.5, 9.0), 'very_high': (9.0, 1000.0)}


def fold(text):
    return ' '.join((text or '').replace('’', "'").split()).lower()


def body_text(world, i):
    r = world.mm[i]
    return fold('\n'.join(p for p in (r['desc'], r['contents'], r['note']) if p))


def quote_problems(world, allowed, quotes, where):
    """The problems of a list of quotes, and whether one of them is from a room's own words (not its name)."""
    problems, own = [], False
    if not isinstance(quotes, list):
        return ['%s: quotes is not a list' % where], False
    for q in quotes:
        if not isinstance(q, dict) or not isinstance(q.get('room'), str) or not isinstance(q.get('text'), str):
            problems.append('%s: a quote is not {"room": key, "text": words}' % where)
            continue
        i = world.index.get(q['room'])
        if i is None:
            problems.append('%s: quote room %s is not a room of the map' % (where, q['room']))
            continue
        if i not in allowed:
            problems.append('%s: quote room %s is neither in the hall nor one way from it' % (where, q['room']))
        text = fold(q['text'])
        if len(text.split()) < 3:
            problems.append('%s: quote "%s" is under three words' % (where, q['text']))
        elif text in body_text(world, i):
            own = True
        elif text in fold(world.mm[i]['name']):
            pass
        else:
            problems.append('%s: quote "%s" is not in the text of %s (%d %s)' % (where, q['text'], q['room'], i, world.mm[i]['name']))
    return problems, own


def verdict_problems(world, allowed, part, where):
    problems = []
    if part.get('ceiling') not in VERDICTS:
        problems.append('%s: ceiling "%s" is not one of %s' % (where, part.get('ceiling'), ' '.join(VERDICTS)))
    if part.get('basis') not in BASES:
        problems.append('%s: basis "%s" is not one of %s' % (where, part.get('basis'), ' '.join(BASES)))
    found, own = quote_problems(world, allowed, part.get('quotes', []), where)
    problems += found
    if part.get('basis') == 'none':
        if part.get('ceiling') != 'ordinary':
            problems.append('%s: basis none goes with ceiling ordinary, the text says nothing of the height' % where)
        if not str(part.get('why', '')).strip():
            problems.append('%s: basis none wants `why`: what the matched words were about' % where)
    elif part.get('basis') in BASES and not own:
        problems.append('%s: basis %s wants a quote from a room\'s description (a name alone is no evidence)' % (where, part.get('basis')))
    return problems


def check(world, halls, record):
    """The problems of one record: a list of sentences, empty when it holds."""
    hall = record.get('hall')
    where = str(hall)
    if hall not in halls:
        return ['%s: no such hall in the list' % where]
    members = halls[hall]
    keys = [world.keys[i] for i in members]
    problems = []
    if not isinstance(record.get('rooms'), list) or sorted(record['rooms']) != sorted(keys):
        problems.append('%s: rooms are not the hall\'s %d rooms (%s)' % (where, len(keys), ' '.join(sorted(keys))))
    allowed = set(members) | {t for i in members for t in world.near[i]}
    problems += verdict_problems(world, allowed, record, where)
    height, words = record.get('height_m'), record.get('height_words', '')
    if height is None:
        if words:
            problems.append('%s: height_words without height_m' % where)
    elif isinstance(height, bool) or not isinstance(height, (int, float)) or not 0.2 <= height <= 500:
        problems.append('%s: height_m %r is not a number of metres' % (where, height))
    else:
        if not words or not any(fold(words) in body_text(world, i) for i in members):
            problems.append('%s: height_words "%s" are not in the text of a room of the hall' % (where, words))
        band = BANDS.get(record.get('ceiling'))
        if band and not band[0] <= height < band[1]:
            problems.append('%s: %.1f m is not %s (%.1f to %.1f m)' % (where, height, record.get('ceiling'), band[0], band[1]))
    span, at = record.get('span'), record.get('at') or []
    if span not in ('hall', 'room'):
        problems.append('%s: span "%s" is not hall or room' % (where, span))
    if span == 'room' and (not at or not set(at) <= set(keys)):
        problems.append('%s: span room wants `at`, keys of the hall' % where)
    if span == 'hall' and at:
        problems.append('%s: span hall has no `at`' % where)
    others = record.get('others') or []
    if not isinstance(others, list):
        problems.append('%s: others is not a list' % where)
        others = []
    taken = set(at)
    for n, part in enumerate(others):
        if not isinstance(part, dict) or not isinstance(part.get('rooms'), list) or not part['rooms'] or not set(part['rooms']) <= set(keys):
            problems.append('%s: others[%d] wants rooms, keys of the hall' % (where, n))
            continue
        if taken & set(part['rooms']):
            problems.append('%s: others[%d] names a room twice' % (where, n))
        taken |= set(part['rooms'])
        problems += verdict_problems(world, allowed, part, '%s others[%d]' % (where, n))
    if others and span == 'hall':
        problems.append('%s: rooms that disagree (others) and span hall: the verdict holds for `at` only, span room' % where)
    doubts = record.get('doubts')
    if not isinstance(doubts, list) or not all(isinstance(d, str) and d.strip() for d in doubts):
        problems.append('%s: doubts is not a list of sentences' % where)
    elif others and not doubts:
        problems.append('%s: rooms of the hall disagree (others) and no doubt says so' % where)
    if not isinstance(record.get('width', ''), str):
        problems.append('%s: width is not text' % where)
    if not str(record.get('reader', '')).strip():
        problems.append('%s: no reader' % where)
    return problems


def records_of(paths):
    """(file, line number, record or None, error) for every line of the files."""
    for path in paths:
        with open(path, encoding='utf-8') as handle:
            for n, line in enumerate(handle, 1):
                if not line.strip():
                    continue
                try:
                    yield path, n, json.loads(line), ''
                except ValueError as error:
                    yield path, n, None, str(error)


def check_files(world, halls, paths, areas=True):
    problems, seen, count = [], {}, 0
    for path, n, record, error in records_of(paths):
        at = '%s:%d' % (os.path.basename(path), n)
        if record is None or not isinstance(record, dict):
            problems.append('%s: not a JSON object (%s)' % (at, error))
            continue
        count += 1
        found = check(world, halls, record)
        hall = record.get('hall')
        if hall in seen:
            found.append('%s: read twice (%s and %s)' % (hall, seen[hall], at))
        seen[hall] = at
        if areas and hall in halls:
            want = fc.rr.slug(fc.hall_area(world, halls[hall])) + '.jsonl'
            if os.path.basename(path) != want:
                found.append('%s: belongs in %s, not %s' % (hall, want, os.path.basename(path)))
        problems += ['%s: %s' % (at, p) for p in found]
    return problems, count


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--any-file', action='store_true', help='do not hold a record to its area\'s file name')
    ap.add_argument('files', nargs='*')
    a = ap.parse_args(argv)
    if not a.map:
        ap.error('--map, or a map in the store')
    paths = a.files or sorted(glob.glob(os.path.join(fc.READINGS, '*.jsonl')))
    world = fc.World(a.map)
    _, stats = fc.build(world)
    problems, count = check_files(world, stats['halls'], paths, areas=not a.any_file)
    for p in problems:
        print(p)
    print('%d records in %d files: %s' % (count, len(paths), '%d problems' % len(problems) if problems else 'passed'))
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
