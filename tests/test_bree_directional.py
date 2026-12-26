import json
from pathlib import Path
import unittest
from unittest.mock import patch

import numpy as np

from bake.edges import kit_face
from bake.edges.step import kit_table
from bake.layout_py.overlay_check import patch_error
from bake.room_rules import wall_packs
from bake.room_rules.room_facts.catalogue import SIDES
from bake.side_pieces import side_kits as sk
from tests.test_edges_doors import world
from tests.test_side_kits import ground_of, laid, way_map
from tools.doorway_openings import measure
from tools.house_lab import checks
from tools.house_lab.bree_crowns import Ground, clear_tall_ways
from tools.house_lab.tall_board_gate import OUT

ROOT = Path(__file__).resolve().parents[1]


def data(file):
    return json.loads((ROOT / 'data' / file).read_text())


class BreeDirectional(unittest.TestCase):
    def test_room_face_uses_the_room_words_and_its_directional_kit(self):
        rows = data('overlays/layout_hand.json')['rooms']
        for key, wanted in [('mume:4956618', {'north': 'bree_stone_blind', **dict.fromkeys(('east', 'west', 'south'), 'finish_yellow_board')}),
                            ('mume:7504729', {**dict.fromkeys(('east', 'west'), 'finish_stall'), **dict.fromkeys(('north', 'south'), 'bree_board_blind')})]:
            hand = rows[key]
            self.assertEqual(patch_error(hand), '')
            fields = {'masonry': 'worked', **hand}
            step = world({'1': {}}, [], terrain='INDOORS', hand={'1': fields})
            with patch.object(step, 'resolve', return_value=fields), patch.object(wall_packs, 'available', return_value=True), \
                    patch.object(kit_face.boundary, 'boundary', return_value={'kind': 'stone'}):
                for side, kit in wanted.items():
                    face = kit_face.room_face(step, '1', SIDES.index(side), False)
                    self.assertEqual(face['kit'], kit)
                    self.assertTrue(face[kit_face.STANDS]['hand'])

    def test_tall_gate_is_measured_and_the_normal_open_way_lays_it_without_leaves(self):
        opening = measure(str(OUT))
        asked = data('overlays/layout_hand.json')['rooms']['mume:7504729']['doorway_kits']['south']
        doorway = kit_face.in_stated_kit(asked)
        self.assertEqual(opening, doorway['opening'])
        self.assertGreaterEqual(opening['height'], 5.95)
        self.assertLess(opening['height'], 6.096)
        self.assertGreater(opening['width'], 2.9)
        rooms, edges = way_map(door=False, kit='bree_board_blind', file=doorway['file'])
        rooms['h']['floor'] = 10.6
        edges[0]['doorway'] = doorway
        with patch.dict(sk.TABLE, kit_table(), clear=True):
            _, result = laid(rooms, edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        gates = [p for p in result['pieces'][edges[0]['key']] if p.role == 'kit_door']
        self.assertEqual(len(gates), 1)
        self.assertGreater(gates[0].h, opening['height'])
        self.assertEqual(result['entrances'][edges[0]['key']][-1]['opening'], [opening['width'], opening['height']])
        self.assertFalse(any(result['failures'].values()))

    def test_cross_storey_cut_reaches_only_the_way_face(self):
        box = {'key': 's1/south/block', 'part': 'wall', 'shape': 'box', 'role': 'exterior', 'layer': 'walls',
               'origin': [0., 5., 8.], 'size': [8., 4., 1.], 'material': 'plank', 'yaw': 0., 'pitch': 0.}
        other = dict(box, key='s1/north/block', origin=[0., 5., -8.])
        ways = {'r': {'south': {'at': [0., -8.], 'width': 3., 'height': 6.}}}
        cut = clear_tall_ways([box, other], (Ground(0, 0, 1, 1),), ['r'], ways)
        self.assertIn(other, cut)
        opening = ([-1.5, 0., 7.], [1.5, 6., 9.])
        self.assertTrue(all(not checks.overlap(checks.aabb(row), opening) for row in cut))
        self.assertEqual(sum(np.prod(row['size']) for row in cut if row != other), 8 * 4 - 3 * 3)

    def test_stable_crown_has_a_clear_south_entrance_beneath_the_lintel(self):
        crown = data('house_kit/bree_crowns.json')['crowns']['117613']
        gate = measure(str(OUT))
        half, high = gate['width'] / 2, gate['height']
        opening = ([-half, 0., 7.0], [half, high, 9.1])
        for row in crown['miniature_ground'] + crown['placements']:
            bounds = checks.aabb(row)
            if bounds:
                self.assertEqual(checks.overlap(bounds, opening), 0.0, row['key'])
        self.assertNotIn('south', crown['frames']['117613'])
        self.assertTrue(any(row['key'].endswith('/lintel') and row['origin'][1] > high and row['material'] == 'timber' for row in crown['placements']))


if __name__ == '__main__':
    unittest.main()
