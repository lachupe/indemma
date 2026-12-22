"""One set of selected substitutes serves the census and the room panel."""
import json
from pathlib import Path
import sys
import unittest
from tempfile import TemporaryDirectory
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / 'tools'), str(ROOT / 'tests')]

import room_fallbacks as fb
import room_notes
import room_record
from test_room_record import made_up


class Fallbacks(unittest.TestCase):
    def test_primary_and_secondary_space_use_their_own_face(self):
        src = made_up()
        src.keys = {rid: f'mume:{rid}' for rid in src.mm}
        src.instances = {'fort': {'type': 'fort'}, 'city': {'type': 'city'}}
        portal = {'face': 'b', 'space': 'fort', 'piece': 'house', 'by': 'front',
                  'spaces': [{'face': 'a', 'space': 'city', 'by': 'front'}],
                  'by_space': {'city': {'piece': 'arch'}}}
        edge = {'a': '1', 'b': '2', 'dir_a': 'east', 'dir_b': 'west', 'key': '1:east|2:west', 'portal': portal}
        src.edges_by_room['1'] = [{'edge': edge, 'dir': 'east'}]
        record = room_record.build_record(src, 1, 'mume:1')
        self.assertEqual(fb.census([record, record])['portal_arch'], 1)
        self.assertEqual(fb.census([record])['town_house'], 0)
        self.assertEqual(room_notes.room_entry(record)['d'][0], 'arch east (fallback for city)')
        self.assertNotIn('fallback', str(room_notes.room_entry(record).get('m')))
        self.assertEqual(list(room_record.fallback_records(src))[0]['fallbacks'], record['fallbacks'])

    def test_explicit_choices_and_unknowns(self):
        front = dict(piece='hut', by='front')
        fort = dict(type='fort')
        self.assertEqual(fb.portal_choice(front, fort)[0], 'town_house')
        self.assertIsNone(fb.portal_choice(front, {}))
        self.assertIsNone(fb.portal_choice(front, dict(type='hut')))
        for change in (dict(by='hand'), dict(model='own.glb'), dict(entrance_piece='tower'), dict(by='rule')):
            self.assertIsNone(fb.portal_choice(dict(front, **change), fort))
        fit = dict(front, entrance_piece='large_inn', entrance_fallback='no single storey')
        self.assertEqual(fb.portal_choice(fit, {})[0], 'storeys')
        self.assertEqual(fb.portal_choice(dict(front, piece='ship'), fort)[0], 'icon')

    def test_named_door_and_natural_interior_share_existing_checks(self):
        src = made_up()
        src.mm[1].update(name='A Natural Cave', terrain='INDOORS', desc='A natural cave.')
        src.edges_by_room['1'] = [{'dir': 'west', 'edge': {'a': '1', 'key': '1:west', 'kit_a': {'family': 'worked'}}}]
        src.doors['1:west'] = dict(named='gate', leaf='slab')
        record = room_record.build_record(src, 1, 'mume:1')
        self.assertEqual({r['kind'] for r in record['fallbacks']}, {'slab', 'interior'})
        src.layers['places'] = {'mume:1': {'masonry': 'hewn'}}
        src.doors['1:west']['named'] = 'stone gate'
        self.assertEqual(room_record.build_record(src, 1, 'mume:1')['fallbacks'], [])

    def test_partial_census_and_new_fallback_cannot_lower_file(self):
        with TemporaryDirectory() as folder, patch.object(fb, 'LIMITS', Path(folder) / 'limits.json'):
            old = dict.fromkeys(fb.KINDS, 0)
            old['icon'] = 1
            fb.LIMITS.write_text(json.dumps(old))
            record = {'id': 1, 'fallbacks': []}
            with self.assertRaises(ValueError):
                fb.report([record], {1, 2}, lower=True)
            record['fallbacks'] = [{'kind': 'slab', 'slot': 'door'}]
            with self.assertRaises(ValueError):
                fb.report([record], {1}, lower=True)
            self.assertEqual(json.loads(fb.LIMITS.read_text()), old)
            record['fallbacks'] = []
            fb.report([record], {1}, lower=True)
            self.assertEqual(json.loads(fb.LIMITS.read_text())['icon'], 0)

    def test_only_complete_nonincreasing_counts_can_lower(self):
        limits = json.loads(fb.LIMITS.read_text())
        self.assertEqual(fb.increases(dict.fromkeys(fb.KINDS, 0), limits), {})
        self.assertEqual(fb.increases(dict(limits, icon=limits['icon'] + 1), limits), {'icon': 1})
        with self.assertRaises(ValueError):
            fb.increases({}, limits)
        with self.assertRaises(ValueError):
            fb.census([])
