#!/usr/bin/env python3
import argparse
import collections
import glob
import gzip
import hashlib
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
READINGS = 'data/world/readings'
OUT = 'data/audio/room_sounds.json.gz'
CATALOGUE = 'data/audio/sound_catalogue.json'

TERRAIN = {
    'FIELD': 'bed.field',
    'ROAD': 'bed.field',
    'BRUSH': 'bed.field',
    'FOREST': 'bed.forest',
    'HILLS': 'bed.hills',
    'MOUNTAINS': 'bed.mountain',
    'CITY': 'bed.town',
    'CAVERN': 'bed.cave',
    'TUNNEL': 'bed.cave',
    'INDOORS': 'bed.indoors',
    'WATER': 'bed.shore',
    'SHALLOW': 'bed.shore',
    'RAPIDS': 'bed.shore',
    'UNDERWATER': '',
}
DEFAULT = 'bed.field'

DEAD = ('dead tree', 'dead trees', 'burnt', 'charred', 'withered', 'blighted', 'leafless', 'scorched', 'dead forest')
INN = ('inn', 'tavern', 'pub', 'alehouse')
DARK_MOODS = {'eerie', 'oppressive', 'threatened', 'menacing', 'hostile', 'sinister', 'ominous'}
HIGH = ('summit', 'pass', 'cliff_top', 'ledge', 'ridge', 'crest', 'plateau')
SLOPES = ('hillside', 'slope', 'hollow', 'gully', 'ravine', 'valley_floor')
INSIDE = {'room_in_house', 'hall', 'shop', 'cellar', 'tower', 'shrine', 'corridor'}


def rows(reading):
    for row in reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 3:
            yield row[0] + '.' + row[1], row[2]


def word(value, *keys):
    if isinstance(value, dict):
        for key in keys:
            if isinstance(value.get(key), str):
                return value[key].lower()
        return ''
    return str(value).lower()


def verdict(reading, name):
    found = (reading.get('verdicts') or {}).get(name)
    return found[0] if isinstance(found, list) and found else found


def bed_of(reading):
    features = list(rows(reading))
    place = {word(v) for k, v in features if k == 'place.kind'}
    mood = {word(v) for k, v in features if k == 'senses.mood'}
    growth = {k: word(v) for k, v in features if k.startswith('vegetation.')}
    wind = {word(v, 'kind') for k, v in features if k == 'ambience.wind'}
    cover = {word(v, 'kind') for k, v in features if k == 'ground.cover'}
    text = (reading.get('name', '') + ' ' + reading.get('summary', '')).lower()
    words = text.split()
    landform, ground = str(verdict(reading, 'landform')), str(verdict(reading, 'ground'))
    if verdict(reading, 'indoors') is True or place & INSIDE:
        if 'mine' in place:
            return 'bed.mine'
        if 'tomb' in place or 'crypt' in text or 'barrow' in text:
            return 'bed.tomb'
        if landform == 'cave' or place & {'cave', 'tunnel', 'passage'}:
            return 'bed.cave'
        if any(w in words for w in INN):
            return 'bed.inn'
        return 'bed.indoors'
    if 'mine' in place:
        return 'bed.mine'
    if 'tomb' in place:
        return 'bed.tomb'
    if landform in ('cave', 'tunnel') or place & {'cave', 'tunnel'}:
        return 'bed.cave'
    if landform == 'marsh' or ground == 'marsh' or place & {'marsh', 'bog', 'swamp'}:
        return 'bed.marsh'
    if landform == 'shore' or 'sea' in words or 'surf' in text:
        return 'bed.shore'
    if landform == 'built' or place & {'street', 'square', 'yard', 'market'}:
        return 'bed.town'
    if 'ruin' in place:
        return 'bed.ruin'
    if 'snow' in cover or 'ice' in cover:
        return 'bed.snow'
    if landform in HIGH or wind & {'strong', 'gale'}:
        return 'bed.mountain'
    wooded = growth.get('vegetation.density') in ('thick', 'sparse', 'impenetrable') or \
        growth.get('vegetation.trees') not in (None, '', 'none')
    if wooded:
        if any(w in text for w in DEAD):
            return 'bed.forest_dead'
        if mood & DARK_MOODS or growth.get('vegetation.mood') in ('hostile', 'watchful') or \
                growth.get('vegetation.age') == 'ancient':
            return 'bed.forest_dark'
        if growth.get('vegetation.trees') == 'mallorn' or 'flet' in place:
            return 'bed.forest_elven'
        return 'bed.forest'
    if any(w in text for w in DEAD):
        return 'bed.wasteland'
    if landform in SLOPES:
        return 'bed.hills'
    return 'bed.field'


def reading_files(root):
    return sorted(glob.glob(os.path.join(root, READINGS, '*.jsonl.gz')))


def table(paths):
    rooms = {}
    twice = []
    digest = hashlib.sha256()
    for path in paths:
        with open(path, 'rb') as raw:
            digest.update(raw.read())
        with gzip.open(path, 'rt', encoding='utf-8') as lines:
            for line in lines:
                reading = json.loads(line)
                key = reading['key']
                if key in rooms:
                    twice.append(key)
                    continue
                rooms[key] = bed_of(reading)
    inputs = {'readings': READINGS, 'files': len(paths), 'sha256': digest.hexdigest(), 'rooms': len(rooms),
              'read_twice': len(twice)}
    return {'inputs': inputs, 'default': DEFAULT, 'terrain': dict(TERRAIN), 'rooms': dict(sorted(rooms.items()))}


def unknown_beds(made, catalogue):
    named = set(made['rooms'].values()) | set(made['terrain'].values()) | {made['default']}
    return sorted(b for b in named if b and b not in catalogue['sounds'])


def write(path, made):
    text = json.dumps(made, ensure_ascii=False, sort_keys=True, separators=(',', ':')) + '\n'
    with open(path, 'wb') as raw:
        with gzip.GzipFile(fileobj=raw, mode='wb', mtime=0) as packed:
            packed.write(text.encode('utf-8'))


def main(argv=None):
    parser = argparse.ArgumentParser(description='The ambience bed of each read room (FEAT.530): writes '
                                     + OUT + ' from ' + READINGS + '; the client picks room > Space > terrain.')
    parser.add_argument('--root', default=ROOT)
    parser.add_argument('--out', default=None)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args(argv)
    paths = reading_files(args.root)
    if not paths:
        print('no readings under ' + os.path.join(args.root, READINGS), file=sys.stderr)
        return 2
    made = table(paths)
    with open(os.path.join(args.root, CATALOGUE), encoding='utf-8') as fh:
        missing = unknown_beds(made, json.load(fh))
    if missing:
        print('beds not in the catalogue: ' + ', '.join(missing), file=sys.stderr)
        return 1
    counts = collections.Counter(made['rooms'].values())
    print(json.dumps({'inputs': made['inputs'], 'beds': dict(counts.most_common())}, indent=1))
    if not args.dry_run:
        write(args.out or os.path.join(args.root, OUT), made)
    return 0


if __name__ == '__main__':
    sys.exit(main())
