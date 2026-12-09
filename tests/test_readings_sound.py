# reads: world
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
        self.assertEqual(rs.points_of(reading('h', features=[('place', 'kind', 'smithy', 'stated')])), [['pt.forge', 'around', 'faint']])
        self.assertEqual(rs.points_of(reading('i', features=[sound('forge', 'east'), ('place', 'kind', 'smithy', 'stated')])),
                         [['pt.forge', 'east', 'faint']])
        self.assertEqual(rs.points_of(reading('j', features=[sound('chanting', 'north')])), [])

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
