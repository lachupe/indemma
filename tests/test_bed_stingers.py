import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOGUE = os.path.join(ROOT, 'data', 'audio', 'sound_catalogue.json')
WHEN = ('any', 'day', 'night')
WEATHER = ('any', 'dry', 'wet')
SEASONS = {'winter', 'spring', 'summer', 'autumn'}
FIELDS = ('sound', 'every_s', 'gap_s', 'near', 'far', 'span_s')


def playable(sounds, sid):
    seen = set()
    while sid in sounds and sid not in seen:
        if sounds[sid].get('files'):
            return sid
        seen.add(sid)
        sid = sounds[sid].get('fallback', '')
    return ''


class BedStingers(unittest.TestCase):
    def test_rows_can_sound(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        for bed, entry in sounds.items():
            rows = entry.get('stingers')
            if rows is None:
                continue
            self.assertTrue(bed.startswith('bed.'), bed + ': only a bed has stingers')
            for index, row in enumerate(rows):
                name = '%s stinger %d' % (bed, index)
                with self.subTest(row=name):
                    missing = [field for field in FIELDS if field not in row]
                    self.assertFalse(missing, '%s: lacks %s' % (name, ', '.join(missing)))
                    sid = row['sound']
                    self.assertTrue(sid.startswith('pt.') and sid in sounds, name + ': a point sound of the catalogue')
                    heard = playable(sounds, sid)
                    self.assertTrue(heard, name + ': it has a file, its own or its fallback\'s')
                    self.assertEqual(sounds[sid].get('bus'), 'ambience', name)
                    self.assertGreater(row['gap_s'], 0.0, name)
                    self.assertGreater(row['every_s'], row['gap_s'], name + ': the mean wait is longer than the gap')
                    self.assertTrue(0.0 < row['near'] < row['far'] < sounds[sid]['max_distance'],
                                    name + ': placed within the sound\'s reach')
                    self.assertIn(row.get('when', 'any'), WHEN, name)
                    self.assertIn(row.get('weather', 'any'), WEATHER, name)
                    self.assertTrue(set(row.get('seasons', [])) <= SEASONS, name + ': seasons by WorldClock\'s names')
                    if sounds[heard].get('loop'):
                        self.assertGreater(row['span_s'], 0.0, name + ': a looped file is heard for a span')
                    else:
                        self.assertGreaterEqual(row['span_s'], 0.0, name)


if __name__ == '__main__':
    unittest.main()
