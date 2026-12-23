import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_sound as rs  # noqa: E402

CATALOGUE = os.path.join(ROOT, 'data', 'audio', 'sound_catalogue.json')


def reading(key, name='A Room', summary='', indoors=False, landform='', features=()):
    return {'key': key, 'name': name, 'summary': summary,
            'verdicts': {'indoors': [indoors, 'context'], 'landform': [landform, 'stated'] if landform else None},
            'features': [list(f) for f in features]}


class ReadingsSound(unittest.TestCase):
    def test_rules(self):
        self.assertEqual(rs.bed_of(reading('a', indoors=True, features=[('place', 'kind', 'mine', 'stated')])), 'bed.mine')
        self.assertEqual(rs.bed_of(reading('b', name='The Prancing Pony Inn', indoors=True)), 'bed.inn')
        self.assertEqual(rs.bed_of(reading('c', indoors=True)), 'bed.indoors')
        self.assertEqual(rs.bed_of(reading('d', landform='marsh')), 'bed.marsh')
        self.assertEqual(rs.bed_of(reading('e', features=[('vegetation', 'trees', 'oak', 'stated')])), 'bed.forest')
        self.assertEqual(rs.bed_of(reading('f', features=[('vegetation', 'trees', 'oak', 'stated'),
                                                          ('senses', 'mood', 'sinister', 'stated')])), 'bed.forest_dark')
        self.assertEqual(rs.bed_of(reading('g', landform='summit')), 'bed.mountain')
        self.assertEqual(rs.bed_of(reading('h')), 'bed.field')

    def test_one_sound_is_heard_once(self):
        smithy = [('place', 'kind', 'smithy', 'stated')]
        with tempfile.TemporaryDirectory() as root:
            folder = os.path.join(root, rs.READINGS)
            os.makedirs(folder)
            with gzip.open(os.path.join(folder, 'a.jsonl.gz'), 'wt') as fh:
                for made in (reading('mume:1', features=smithy + [('ambience', 'sound', {'source': 'forge', 'side': 'south', 'loudness': 'loud'}, 'stated')]),
                             reading('mume:2', features=smithy)):
                    fh.write(json.dumps(made) + '\n')
            made = rs.table(rs.reading_files(root))
        self.assertEqual([row[0] for row in made['points']['mume:1']], ['pt.forge'])
        self.assertEqual(made['places'], {'mume:2': 'place.smithy'})

    def test_table(self):
        with tempfile.TemporaryDirectory() as root:
            folder = os.path.join(root, rs.READINGS)
            os.makedirs(folder)
            for area, lines in (('a', [reading('mume:1', indoors=True), reading('mume:2', landform='marsh')]),
                                ('b', [reading('mume:2', indoors=True), reading('mm:3')])):
                with gzip.open(os.path.join(folder, area + '.jsonl.gz'), 'wt') as fh:
                    fh.write(''.join(json.dumps(r) + '\n' for r in lines))
            made = rs.table(rs.reading_files(root))
        self.assertEqual(made['rooms'], {'mume:1': 'bed.indoors', 'mume:2': 'bed.marsh', 'mm:3': 'bed.field'})
        self.assertEqual(made['inputs']['read_twice'], 1)
        self.assertEqual(made['inputs']['files'], 2)
        self.assertIn('sha256', made['inputs'])

    def test_every_bed_in_catalogue(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            catalogue = json.load(fh)
        with gzip.open(os.path.join(ROOT, rs.OUT), 'rt', encoding='utf-8') as fh:
            shipped = json.load(fh)
        self.assertEqual(rs.unknown_beds(shipped, catalogue), [])
        self.assertEqual(rs.unknown_beds({'rooms': {}, 'terrain': rs.TERRAIN, 'default': rs.DEFAULT}, catalogue), [])

    def test_fallbacks_end(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        for sid, entry in sounds.items():
            seen = set()
            at = sid
            while at and at in sounds and not sounds[at].get('files'):
                self.assertNotIn(at, seen, sid + ': its fallbacks go round')
                seen.add(at)
                at = sounds[at].get('fallback', '')
            if at:
                self.assertIn(at, sounds, sid + ': falls back to an id the catalogue lacks')
            for name in entry.get('files') or [] if sid.startswith(('bed.', 'weather.', 'pt.')) else []:
                self.assertTrue(name.endswith('.ogg'), sid + ': a bed or weather file is Ogg Vorbis')

    def test_points(self):
        sound = lambda source, side, loud='faint': ('ambience', 'sound', {'source': source, 'side': side, 'loudness': loud}, 'stated')
        self.assertEqual(rs.points_of(reading('a', features=[sound('forge', 'south', 'loud')])), [['pt.forge', 'south', 'loud']])
        self.assertEqual(rs.points_of(reading('b', features=[sound('water', 'north'), ('water', 'current', 'fast', 'stated')])),
                         [['pt.stream_fast', 'north', 'faint']])
        self.assertEqual(rs.points_of(reading('c', features=[('water', 'kind', 'river', 'stated'),
                                                             ('water', 'where', 'beside_east', 'stated')])),
                         [['pt.stream', 'east', 'faint']])
        self.assertEqual(rs.points_of(reading('d', features=[sound('bells', 'overhead')])), [['pt.bells', 'above', 'faint']])
        self.assertEqual(rs.points_of(reading('e', features=[sound('birds', 'everywhere')])), [['pt.birds', 'around', 'faint']])
        self.assertEqual(rs.points_of(reading('f', summary='Wolves bay in the hills.', features=[sound('howling', 'west')])),
                         [['pt.wolves', 'west', 'faint']])
        self.assertEqual(rs.points_of(reading('g', summary='The wind moans.', features=[sound('howling', 'west')])),
                         [['pt.wind_howl', 'west', 'faint']])
        self.assertEqual(rs.points_of(reading('h', features=[('place', 'kind', 'mill', 'stated')])), [['pt.creaking', 'around', 'faint']])
        self.assertEqual(rs.points_of(reading('h2', features=[('place', 'kind', 'smithy', 'stated')])), [])
        self.assertEqual(rs.points_of(reading('i', features=[sound('forge', 'east'), ('place', 'kind', 'smithy', 'stated')])),
                         [['pt.forge', 'east', 'faint']])
        self.assertEqual(rs.points_of(reading('j', features=[sound('chanting', 'north')])), [])

    def test_the_place_a_room_is(self):
        kind = lambda k: [('place', 'kind', k, 'stated')]  # noqa: E731
        self.assertEqual(rs.place_of(reading('a', features=kind('smithy'))), 'place.smithy')
        self.assertEqual(rs.place_of(reading('b', name="Burk's Forge")), 'place.smithy')
        self.assertEqual(rs.place_of(reading('c', name='The Prancing Pony Inn')), 'place.inn')
        self.assertEqual(rs.place_of(reading('d', name="Tavern's Kitchen")), 'place.kitchen')
        self.assertEqual(rs.place_of(reading('e', name='Slave Pen')), 'place.pen')
        self.assertEqual(rs.place_of(reading('f', name='Pig Pen')), '')
        self.assertEqual(rs.place_of(reading('g', name='Troll Lair')), 'place.den')
        self.assertEqual(rs.place_of(reading('h', name="Spider's Lair")), '')
        self.assertEqual(rs.place_of(reading('i', name='Within a Massive Hornet Nest')), 'place.nest')
        self.assertEqual(rs.place_of(reading('j', name='An Eagle Nest')), '')
        self.assertEqual(rs.place_of(reading('k', name='A Dark Temple')), 'place.temple')
        self.assertEqual(rs.place_of(reading('l', features=kind('shop'))), 'place.shop')
        self.assertEqual(rs.place_of(reading('m', features=kind('street'))), 'place.street')
        self.assertEqual(rs.place_of(reading('n', name='A Quiet Meadow', features=kind('wilderness'))), '')

    def test_more_places_by_their_words(self):
        kind = lambda k: [('place', 'kind', k, 'stated')]  # noqa: E731
        self.assertEqual(rs.place_of(reading('a', name='The Stables')), 'place.stable')
        lived = [('provenance', 'state', 'lived_in', 'stated')]
        left = [('provenance', 'state', 'neglected', 'stated')]
        self.assertEqual(rs.place_of(reading('b', features=kind('guardroom') + lived), area='bree'), 'place.barracks')
        self.assertEqual(rs.place_of(reading('b2', features=kind('guardroom') + left), area='bree'), '')
        self.assertEqual(rs.place_of(reading('b3', features=kind('guardroom') + lived), area='moria'), '')
        self.assertEqual(rs.place_of(reading('b4', features=kind('guardroom')), area='bree'), '')
        dwarven = [('provenance', 'used_by', 'dwarven', 'stated')]
        self.assertEqual(rs.place_of(reading('b5', features=kind('barracks') + lived + dwarven), area='lhun-valley'), 'place.barracks')
        self.assertEqual(rs.place_of(reading('b6', features=kind('barracks') + left + dwarven), area='lhun-valley'), '')
        self.assertEqual(rs.place_of(reading('c', name='The Guild of Mystics')), 'place.guild')
        self.assertEqual(rs.place_of(reading('d', name='Fish Quay')), 'place.docks')
        self.assertEqual(rs.place_of(reading('e', name='The Cemetery')), 'place.graveyard')
        self.assertEqual(rs.place_of(reading('f', name='Guild Street', features=kind('street'))), 'place.street')
        self.assertEqual(rs.place_of(reading('g', name='Warg Kennels', features=kind('stable'))), 'place.den')
        self.assertEqual(rs.place_of(reading('h', name='Inn Stables')), 'place.inn')

    def test_flags_are_the_second_source(self):
        inside = lambda key, name='A Room': reading(key, name=name, indoors=True)  # noqa: E731
        self.assertEqual(rs.place_of(inside('a'), frozenset({'RENT'})), 'place.inn')
        self.assertEqual(rs.place_of(inside('b'), frozenset({'FOOD_SHOP', 'AGGRESSIVE_MOB'})), 'place.shop')
        self.assertEqual(rs.place_of(inside('c'), frozenset({'PET_SHOP'})), 'place.stable')
        self.assertEqual(rs.place_of(inside('d', 'Hall of the Arcane'), frozenset({'MAGE_GUILD'})), 'place.guild')
        self.assertEqual(rs.place_of(inside('d2', 'Battle Training Cave'), frozenset({'WARRIOR_GUILD'})), 'place.guild')
        self.assertEqual(rs.place_of(inside('d3', 'Master Bedroom'), frozenset({'MAGE_GUILD'})), '')
        self.assertEqual(rs.place_of(inside('d4', 'Zirakzigil'), frozenset({'SCOUT_GUILD'})), '')
        self.assertEqual(rs.place_of(reading('e', 'A Landing'), frozenset({'FERRY'})), 'place.docks')
        self.assertEqual(rs.place_of(reading('e2', 'Landing in the Forest'), frozenset({'FERRY'})), 'place.docks')
        self.assertEqual(rs.place_of(reading('e3', 'Forest of Oaks'), frozenset({'FERRY'})), '')
        self.assertEqual(rs.place_of(reading('e4', 'Road to Standelf'), frozenset({'FERRY'})), '')
        self.assertEqual(rs.place_of(reading('e5', 'Road to the Landing'), frozenset({'FERRY'})), '')
        self.assertEqual(rs.place_of(reading('f', 'Hall of the Arcane'), frozenset({'RANGER_GUILD'})), '')
        self.assertEqual(rs.place_of(reading('g'), frozenset({'SHOP'})), '')
        self.assertEqual(rs.place_of(inside('h', "Burk's Forge"), frozenset({'WEAPON_SHOP'})), 'place.smithy')
        self.assertEqual(rs.place_of(inside('i', 'Ruined Hall'), frozenset({'RENT'})), '')
        self.assertEqual(rs.place_of(inside('j'), frozenset({'AGGRESSIVE_MOB', 'HERB'})), '')

    def test_neighbour_prepositions_do_not_name_this_room(self):
        self.assertEqual(rs.place_of(reading('a', name='Trail by the Barracks')), '')
        self.assertEqual(rs.place_of(reading('b', name='Trail by the Stables')), '')
        self.assertEqual(rs.place_of(reading('c', name='East of a Cemetery')), '')
        self.assertEqual(rs.place_of(reading('d', name='Near a Dock')), '')
        self.assertEqual(rs.place_of(reading('e', name='Tunnel under the Cemetery')), '')
        self.assertEqual(rs.place_of(reading('f', name='Viewing Platform over the Quay')), '')
        self.assertEqual(rs.place_of(reading('g', name='Fields near a Tavern')), '')
        self.assertEqual(rs.place_of(reading('h', name='Outside the Lair')), '')
        self.assertEqual(rs.place_of(reading('i', name='The Barracks', features=[('provenance', 'state', 'lived_in', 'stated')]),
                                     area='bree'), 'place.barracks')
        self.assertEqual(rs.place_of(reading('j', name='The Cemetery')), 'place.graveyard')
        self.assertEqual(rs.place_of(reading('k', name='Inn of the Prancing Pony')), 'place.inn')
        self.assertEqual(rs.place_of(reading('l', name='The Guild of Mystics')), 'place.guild')
        self.assertEqual(rs.place_of(reading('m', name='Stables of the River Inn')), 'place.stable')

    def test_shipped_place_flags_match_map(self):
        with gzip.open(os.path.join(ROOT, rs.OUT), 'rt', encoding='utf-8') as fh:
            shipped = json.load(fh)
        flags = rs.room_flags(os.path.join(ROOT, rs.SEED))
        self.assertEqual(shipped['inputs'].get('place_flags_sha256'), rs.place_flags_sha256(flags))

    def test_flags_reach_the_table(self):
        with tempfile.TemporaryDirectory() as root:
            folder = os.path.join(root, rs.READINGS)
            os.makedirs(folder)
            with gzip.open(os.path.join(folder, 'a.jsonl.gz'), 'wt') as fh:
                for made in (reading('mume:1', indoors=True), reading('mume:2', indoors=True)):
                    fh.write(json.dumps(made) + '\n')
            seed = os.path.join(root, 'seed')
            os.makedirs(os.path.join(seed, 'rooms'))
            with open(os.path.join(seed, 'map.txt'), 'w') as fh:
                fh.write('')
            with open(os.path.join(seed, 'rooms', '000.txt'), 'w') as fh:
                fh.write('room mume:1\nid 1\nname A Room\ncoord 0 0 0\nmobflag RENT\n\nroom mume:2\nid 2\nname A Room\ncoord 1 0 0\n')
            made = rs.table(rs.reading_files(root), seed=seed)
            plain = rs.table(rs.reading_files(root))
        self.assertEqual(made['places'], {'mume:1': 'place.inn'})
        self.assertIn('place_flags_sha256', made['inputs'])
        self.assertEqual(plain['places'], {})

    def test_a_place_left_behind_is_silent(self):
        self.assertEqual(rs.place_of(reading('a', name='Ruined Smithy')), '')
        self.assertEqual(rs.place_of(reading('b', name='The Forsaken Inn')), '')
        self.assertEqual(rs.place_of(reading('c', name='The Forge', features=[('provenance', 'state', 'abandoned', 'stated')])), '')

    def test_a_camp_sounds_of_its_fire(self):
        camp = [('place', 'kind', 'camp', 'stated')]
        lit = dict(reading('a', features=camp), props=[{'kind': 'fire', 'what': 'a small camp fire'}])
        cold = dict(reading('b', features=camp), props=[{'kind': 'fire pit', 'what': 'cold ashes of a fire'}])
        self.assertEqual(rs.place_of(lit), 'place.camp')
        self.assertEqual(rs.place_of(cold), '')
        self.assertEqual(rs.place_of(reading('c', features=camp)), '')

    def test_group_effects_and_bed(self):
        group = {'id': 'g', 'members': ['mm:1', 'mm:2'], 'rims': [],
                 'effects': [{'room': 'mm:1', 'kind': 'sound', 'what': 'bats squeaking in the dark', 'where': 'here',
                              'source': 'stated'},
                             {'room': 'mm:2', 'kind': 'water_motion', 'what': 'water dripping from the roof', 'where': 'here',
                              'source': 'stated'},
                             {'room': 'mm:2', 'kind': 'light', 'what': 'a faint glow', 'where': 'here', 'source': 'stated'}],
                 'profile': {'bed': [{'kind': 'sound', 'what': 'a distant rushing stream', 'where': 'throughout'}]}}
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, 'groups.jsonl.gz')
            with gzip.open(path, 'wt', encoding='utf-8') as f:
                f.write(json.dumps(group) + '\n')
            points = rs.group_points(path)
        self.assertEqual(points['mm:1'], [['pt.bats', rs.AROUND, rs.LOUD], ['pt.stream', rs.AROUND, rs.FAINT]])
        self.assertEqual(points['mm:2'], [['pt.stream', rs.AROUND, rs.FAINT]])

    def test_drawn_sources_never_in_the_table(self):
        drawn = ('waterfall', 'drips', 'fire', 'torches')
        made = reading('k', features=[('ambience', 'sound', {'source': s, 'side': 'north', 'loudness': 'loud'}, 'stated')
                                      for s in drawn] + [('water', 'feature', 'waterfall', 'stated')])
        self.assertEqual(rs.points_of(made), [])
        self.assertEqual(rs.points_of(reading('l', features=[('water', 'kind', 'lava', 'stated')])), [])

    def test_point_entries(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        for sid, entry in sounds.items():
            if not sid.startswith('pt.'):
                continue
            self.assertIn(entry.get('emitter'), ('nearest', 'calls'), sid)
            self.assertEqual(entry['emitter'] == 'nearest', bool(entry.get('loop')), sid + ': a loop sits at its nearest source')
            self.assertEqual(entry.get('bus'), 'ambience', sid)
            self.assertGreater(entry.get('unit_size', 0), 0, sid)
            self.assertGreaterEqual(entry.get('max_distance', 0), entry['unit_size'], sid)
            if entry['emitter'] == 'calls':
                low, high = entry['interval_s']
                self.assertTrue(0 < low <= high, sid)


if __name__ == '__main__':
    unittest.main()
