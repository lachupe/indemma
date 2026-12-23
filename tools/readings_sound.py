#!/usr/bin/env python3
import argparse
import collections
import glob
import gzip
import hashlib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402
from bake.shared import map_seed  # noqa: E402
ROOT = store_paths.ROOT
READINGS = 'data/world/readings'
OUT = 'data/audio/room_sounds.json.gz'
CATALOGUE = 'data/audio/sound_catalogue.json'
GROUPS = 'data/world/readings/groups/groups.jsonl.gz'
SEED = 'data/map'
SOUNDING = ('sound', 'water_motion', 'wind', 'creatures', 'fire')
WATER_WORDS = (('rapid', 'pt.rapids'), ('torrent', 'pt.rapids'), ('trickl', 'pt.trickle'), ('spring', 'pt.trickle'),
               ('fountain', 'pt.trickle'), ('stream', 'pt.stream'), ('river', 'pt.stream'), ('brook', 'pt.stream'),
               ('creek', 'pt.stream'), ('lapping', 'pt.lapping'), ('waves', 'pt.lapping'), ('surf', 'pt.lapping'))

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

SOURCES = {
    'waterfall': 'pt.waterfall', 'birds': 'pt.birds', 'insects': 'pt.insects', 'frogs': 'pt.frogs',
    'frogs and insects': 'pt.frogs', 'swamp noises': 'pt.frogs', 'voices': 'pt.voices', 'laughter': 'pt.tavern',
    'creaking': 'pt.creaking', 'rustling': 'pt.rustling', 'forge': 'pt.forge', 'mining': 'pt.mining',
    'picks': 'pt.mining', 'axe': 'pt.woodcutting', 'bells': 'pt.bells', 'bats': 'pt.bats', 'wings': 'pt.wings',
    'echoes': 'pt.echoes', 'echo': 'pt.echoes', 'strange echoes': 'pt.echoes', 'drips': 'pt.drips',
    'rumbling': 'pt.rumble', 'rockfall': 'pt.rockfall', 'rocks falling': 'pt.rockfall', 'falling rocks': 'pt.rockfall',
    'scree': 'pt.rockfall', 'sheep': 'pt.sheep', 'animals': 'pt.animals', 'wildlife': 'pt.animals',
    'creatures': 'pt.animals', 'scratching': 'pt.scratching', 'squeaks': 'pt.squeaks', 'squeaking': 'pt.squeaks',
    'chittering': 'pt.squeaks', 'footsteps': 'pt.footsteps_far', 'shuffling': 'pt.footsteps_far',
    'marching': 'pt.marching', 'screeching': 'pt.screech', 'screeches': 'pt.screech', 'hissing': 'pt.hiss',
    'bubbling': 'pt.bubbling', 'gurgling': 'pt.bubbling', 'chains': 'pt.chains', 'fire': 'pt.fire',
    'torches': 'pt.torch', 'snoring': 'pt.snoring', 'humming': 'pt.hum', 'whispers and clicking': 'pt.whispers',
    'unsettling sounds': 'pt.whispers', 'wind': 'pt.wind_gust',
}
HOWLERS = ('wolf', 'wolves', 'warg', 'baying', 'growl')
PLACES = {'mill': 'pt.creaking', 'windmill': 'pt.creaking'}
SAME_SOUND = {'place.smithy': 'pt.forge', 'place.inn': 'pt.tavern'}
FIRES = ('fire', 'hearth', 'brazier')
COLD = ('cold', 'dead', 'ash', 'ashes', 'old', 'burnt', 'charred', 'remains', 'extinguished')
LEFT = {'abandoned', 'ruined', 'ruin', 'ruins', 'deserted', 'forsaken', 'burnt', 'collapsed', 'empty', 'old',
        'ancient', 'former', 'forgotten', 'derelict', 'destroyed'}
WEBBED = {'spider', 'spiders', 'web', 'webs', 'webbed'}
LEFT_STATES = {'ruined', 'abandoned', 'derelict', 'destroyed', 'decayed', 'overgrown'}
PLACE_KINDS = (
    ('place.smithy', {'smithy', 'forge'}, ('smithy', 'smith', 'blacksmith', 'forge', 'weaponsmith', 'armourer')),
    ('place.kitchen', {'kitchen', 'bakery'}, ('kitchen', 'kitchens', 'bakery', 'cookhouse')),
    ('place.inn', {'inn', 'tavern'}, INN + ('taproom',)),
    ('place.pen', {'prison', 'jail', 'cell', 'dungeon'},
     ('prison', 'jail', 'gaol', 'cell', 'cells', 'dungeon', 'dungeons', 'slave', 'slaves')),
    ('place.nest', {'hive'}, ('hive', 'hornet', 'hornets', 'wasp', 'wasps', 'bees')),
    ('place.den', {'den', 'lair', 'kennel'}, ('den', 'lair', 'kennel', 'kennels')),
    ('place.temple', {'temple', 'chapel'}, ('temple', 'chapel', 'shrine', 'sanctuary', 'church', 'altar')),
    ('place.shop', {'shop'}, ('shop',)),
    ('place.street', {'street', 'square', 'market'}, ('market', 'marketplace')),
    ('place.stable', {'stable'}, ('stable', 'stables')),
    ('place.barracks', {'barracks', 'guardroom', 'guard_room', 'guardhouse', 'guard_house', 'guard_rest', 'guard_station'},
     ('barracks', 'guardroom', 'guardhouse', 'garrison')),
    ('place.guild', {'guild', 'guild_hall', 'guild_entrance'}, ('guild', 'guildhall')),
    ('place.docks', {'quay', 'pier', 'dock', 'docks', 'harbour', 'jetty', 'wharf'},
     ('quay', 'pier', 'dock', 'docks', 'wharf', 'harbour', 'harbor', 'jetty')),
    ('place.graveyard', {'graveyard', 'cemetery', 'burial_ground'}, ('graveyard', 'cemetery', 'churchyard')),
)
CITIES = frozenset({'bree', 'fornost', 'grey-havens', 'blue-mountains'})
LIVED_IN = {'lived_in', 'thriving'}
GUILD_WORDS = frozenset({'hall', 'guild', 'guildhall', 'training', 'academy', 'school', 'barracks', 'lodge'})
FERRY_WORDS = frozenset({'water', 'landing', 'quay', 'dock', 'docks', 'pier', 'wharf', 'ferry',
                         'harbour', 'harbor', 'port', 'jetty', 'boathouse', 'slipway'})
NEIGHBOUR_PREPS = frozenset({
    'by', 'near', 'of', 'under', 'over', 'beside', 'outside', 'before', 'behind',
    'above', 'below', 'beyond', 'toward', 'towards', 'facing', 'opposite', 'around',
    'past', 'to', 'from', 'across', 'along', 'beneath',
})
FLAG_PLACES = (
    ('place.inn', {'RENT'}, True, frozenset()),
    ('place.shop', {'SHOP', 'FOOD_SHOP', 'WEAPON_SHOP', 'ARMOUR_SHOP'}, True, frozenset()),
    ('place.stable', {'STABLE', 'PET_SHOP'}, True, frozenset()),
    ('place.guild', {'GUILD', 'SCOUT_GUILD', 'MAGE_GUILD', 'CLERIC_GUILD', 'WARRIOR_GUILD', 'RANGER_GUILD'}, True,
     GUILD_WORDS),
    ('place.docks', {'FERRY'}, False, FERRY_WORDS),
)
PLACE_FLAGS = frozenset().union(*(by_flag for _, by_flag, _, _ in FLAG_PLACES))
DRAWN = {'pt.waterfall', 'pt.drips', 'pt.spray', 'pt.fire', 'pt.torch', 'pt.lava', 'pt.leaves'}
COMPASS = ('north', 'south', 'east', 'west', 'northeast', 'northwest', 'southeast', 'southwest')
ABOVE = ('above', 'up', 'overhead')
BELOW = ('below', 'down')
AROUND = 'around'
LOUD = 'loud'
FAINT = 'faint'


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


def own_words(name):
    words = []
    for word_of in re.findall(r"[a-z]+", name.lower()):
        if word_of in NEIGHBOUR_PREPS:
            break
        words.append(word_of)
    return set(words)


def place_of(reading, flags=frozenset(), area=''):
    kinds = {word(v) for k, v in rows(reading) if k == 'place.kind'}
    name = reading.get('name', '')
    all_named = set(re.findall(r"[a-z]+", name.lower()))
    named = own_words(name)
    state = {word(v) for k, v in rows(reading) if k == 'provenance.state'}
    users = {word(v) for k, v in rows(reading) if k == 'provenance.used_by'}
    if all_named & LEFT or state & LEFT_STATES:
        return ''
    for sound, by_kind, by_name in PLACE_KINDS:
        if sound == 'place.barracks' and not ((area in CITIES or 'dwarven' in users) and state & LIVED_IN):
            continue
        if (kinds & by_kind or named & set(by_name)) and not (sound == 'place.den' and all_named & WEBBED):
            return sound
    if 'camp' in kinds and any(burning(prop) for prop in reading.get('props') or []):
        return 'place.camp'
    inside = verdict(reading, 'indoors') is True
    for sound, by_flag, roofed, need in FLAG_PLACES:
        if flags & by_flag and (inside or not roofed) and (not need or named & need):
            return sound
    return ''


def room_flags(folder):
    if not folder or not map_seed.is_seed(folder):
        return {}
    return {room.key: frozenset(room.all('loadflag') + room.all('mobflag')) for room in map_seed.read_cached(folder).rooms}


def place_flags_sha256(flags):
    placed = sorted((key, sorted(held & PLACE_FLAGS)) for key, held in flags.items() if held & PLACE_FLAGS)
    return hashlib.sha256(json.dumps(placed).encode()).hexdigest()


def burning(prop):
    if not isinstance(prop, dict):
        return False
    said = set(re.findall(r"[a-z]+", (str(prop.get('kind', '')) + ' ' + str(prop.get('what', ''))).lower()))
    return bool(said & set(FIRES)) and not said & set(COLD)


def side_of(said):
    said = said.replace('beside_', '').replace('north_', 'north').replace('south_', 'south')
    if said in COMPASS:
        return said
    if said in ABOVE:
        return 'above'
    if said in BELOW:
        return 'below'
    return AROUND


def water_of(features):
    kinds = {word(v, 'kind') for k, v in features if k == 'water.kind'}
    current = {word(v) for k, v in features if k == 'water.current'}
    feats = {word(v) for k, v in features if k == 'water.feature'}
    if 'waterfall' in feats or 'waterfall' in kinds:
        return 'pt.waterfall'
    if feats & {'rapids', 'whirlpool'} or 'torrent' in current or 'rapids' in kinds:
        return 'pt.rapids'
    if kinds & {'spring', 'fountain', 'well', 'trickle', 'rivulet', 'rivulets'}:
        return 'pt.trickle'
    if 'lava' in kinds:
        return 'pt.lava'
    if 'fast' in current:
        return 'pt.stream_fast'
    if kinds & {'river', 'stream', 'brook', 'creek', 'tributary', 'channel'}:
        return 'pt.stream'
    if kinds & {'lake', 'pond', 'pool', 'pools', 'sea', 'gulf'}:
        return 'pt.lapping'
    return ''


def points_of(reading):
    features = list(rows(reading))
    said = (reading.get('name', '') + ' ' + reading.get('summary', '')).lower()
    found = {}

    def add(sid, side, loud):
        if sid and sid not in DRAWN and sid not in found:
            found[sid] = [sid, side, loud]
    for key, value in features:
        if key != 'ambience.sound':
            continue
        source = word(value, 'source')
        side = side_of(word(value, 'side'))
        loud = LOUD if word(value, 'loudness') == LOUD else FAINT
        if source == 'water':
            add(water_of(features) or 'pt.stream', side, loud)
        elif source == 'howling':
            add('pt.wolves' if any(w in said for w in HOWLERS) else 'pt.wind_howl', side, loud)
        else:
            add(SOURCES.get(source, ''), side, loud)
    if not any(k == 'ambience.sound' and word(v, 'source') == 'water' for k, v in features):
        where = [word(v) for k, v in features if k == 'water.where']
        add(water_of(features), side_of(where[0] if where else ''), FAINT)
    for key, value in features:
        if key == 'place.kind':
            add(PLACES.get(word(value), ''), AROUND, FAINT)
    return list(found.values())


def heard_in(text, kind):
    text = text.lower()
    found = []
    for word_of, sid in SOURCES.items():
        m = re.search(r'\b' + re.escape(word_of), text)
        if m and not (sid == 'pt.wind_gust' and 'howl' in text):
            found.append((m.start(), -len(word_of), sid))
    if found:
        return min(found)[2]
    if 'howl' in text:
        return 'pt.wolves' if any(w in text for w in HOWLERS) else 'pt.wind_howl'
    for word_of, sid in WATER_WORDS:
        if word_of in text:
            return sid
    if kind == 'wind':
        return 'pt.wind_gust'
    return ''


def group_points(path):
    points = {}

    def add(key, sid, loud):
        if sid and sid not in DRAWN:
            rows_of = points.setdefault(key, [])
            if all(row[0] != sid for row in rows_of):
                rows_of.append([sid, AROUND, loud])
    with gzip.open(path, 'rt', encoding='utf-8') as lines:
        for line in lines:
            group = json.loads(line)
            for row in group.get('effects') or []:
                if row.get('kind') in SOUNDING:
                    loud = LOUD if row.get('where') == 'here' and row.get('source') == 'stated' else FAINT
                    add(row.get('room'), heard_in(row.get('what') or '', row.get('kind')), loud)
            for row in (group.get('profile') or {}).get('bed') or []:
                if not isinstance(row, dict) or row.get('kind') not in SOUNDING:
                    continue
                sid = heard_in(row.get('what') or '', row.get('kind'))
                rooms = group['members'] if row.get('where') == 'throughout' else row.get('rooms') or []
                for key in rooms:
                    if key in group['members']:
                        add(key, sid, FAINT)
    return points


def reading_files(root):
    return sorted(glob.glob(os.path.join(root, READINGS, '*.jsonl.gz')))


def table(paths, groups=None, seed=None):
    flags = room_flags(seed)
    rooms = {}
    points = {}
    places = {}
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
                heard = points_of(reading)
                if heard:
                    points[key] = heard
                place = place_of(reading, flags.get(key, frozenset()), os.path.basename(path).split('.')[0])
                if place:
                    places[key] = place
    inputs = {'readings': READINGS, 'files': len(paths), 'sha256': digest.hexdigest(), 'rooms': len(rooms),
              'read_twice': len(twice)}
    if flags:
        inputs['place_flags_sha256'] = place_flags_sha256(flags)
    if groups and os.path.exists(groups):
        with open(groups, 'rb') as raw:
            inputs['groups_sha256'] = hashlib.sha256(raw.read()).hexdigest()
        for key, heard in group_points(groups).items():
            have = points.setdefault(key, [])
            for row in heard:
                if all(old[0] != row[0] for old in have):
                    have.append(row)
    places = {key: place for key, place in places.items()
              if all(row[0] != SAME_SOUND.get(place) for row in points.get(key, []))}
    return {'inputs': inputs, 'default': DEFAULT, 'terrain': dict(TERRAIN), 'rooms': dict(sorted(rooms.items())),
            'points': dict(sorted(points.items())), 'places': dict(sorted(places.items()))}


def unknown_beds(made, catalogue):
    named = set(made['rooms'].values()) | set(made['terrain'].values()) | {made['default']}
    named |= {row[0] for heard in made.get('points', {}).values() for row in heard}
    named |= set(made.get('places', {}).values())
    return sorted(b for b in named if b and b not in catalogue['sounds'])


def write(path, made):
    text = json.dumps(made, ensure_ascii=False, sort_keys=True, separators=(',', ':')) + '\n'
    with gzip_writer(path, 'wt') as packed:
        packed.write(text)


def main(argv=None):
    parser = argparse.ArgumentParser(description='The ambience bed of each read room (FEAT.530) and the sounds '
                                     'its words name, with their side (FEAT.531): writes ' + OUT + ' from ' + READINGS
                                     + '; the client picks the bed room > Space > terrain.')
    parser.add_argument('--root', default=ROOT)
    parser.add_argument('--out', default=None)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args(argv)
    paths = reading_files(args.root)
    if not paths:
        print('no readings under ' + os.path.join(args.root, READINGS), file=sys.stderr)
        return 2
    made = table(paths, os.path.join(args.root, GROUPS), os.path.join(args.root, SEED))
    with open(os.path.join(args.root, CATALOGUE), encoding='utf-8') as fh:
        missing = unknown_beds(made, json.load(fh))
    if missing:
        print('sounds not in the catalogue: ' + ', '.join(missing), file=sys.stderr)
        return 1
    counts = collections.Counter(made['rooms'].values())
    heard = collections.Counter(row[0] for rows_of in made['points'].values() for row in rows_of)
    print(json.dumps({'inputs': made['inputs'], 'beds': dict(counts.most_common()),
                      'points': dict(heard.most_common()), 'rooms_with_points': len(made['points'])}, indent=1))
    if not args.dry_run:
        write(args.out or os.path.join(args.root, OUT), made)
    return 0


if __name__ == '__main__':
    sys.exit(main())
