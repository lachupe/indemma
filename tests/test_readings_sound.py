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
            for name in entry.get('files') or [] if sid.startswith(('bed.', 'weather.')) else []:
                self.assertTrue(name.endswith('.ogg'), sid + ': a bed or weather file is Ogg Vorbis')


if __name__ == '__main__':
    unittest.main()
