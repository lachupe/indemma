import json
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np

from bake.edges.step import kit_table
from bake.layout_py.overlay_check import patch_error
from bake.room_rules import wall_kits
from bake.room_rules.room_facts.presentation import SIDES, hand_rail
from bake.side_pieces import side_kits as sk
from tests.test_art_walls import glb_triangles, surface
from tests.test_battlements import fort, laid
from tests.test_side_kits import closed, stone
from tools.house_lab.havens_lookouts import OUT, glass_roof

ROOT = Path(__file__).resolve().parents[1]


def data(file):
    return json.loads((ROOT / 'data' / file).read_text())


class Lookouts(unittest.TestCase):
    def test_pierced_walls_keep_a_breast_and_lintel_with_a_true_opening(self):
        for name, height, sight, clearance in (("bay-guard-slit", 4.15, 2.0, .15), ("bay-lantern", 4.15, 2.0, 1.6),
                                                ("archer-barricade", 1.0, .65, .14)):
            with self.subTest(name=name):
                triangles = glb_triangles(str(OUT / (name + '.glb')))
                z = triangles[:, :, 2]
                np.testing.assert_allclose([z.min(), z.max()], [-.6, 0] if name.startswith("bay-") else [-.21, .21], atol=1e-6)
                self.assertGreater(np.linalg.norm(np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0]), axis=1).min(), 0)
                for x in (-clearance, 0, clearance):
                    self.assertTrue(np.isnan(surface(triangles, x, sight)))
                    self.assertFalse(np.isnan(surface(triangles, x, .15)))
                    self.assertFalse(np.isnan(surface(triangles, x, height - .08)))
                self.assertFalse(np.isnan(surface(triangles, clearance + .22, sight)))

    def test_room_wall_kit_lays_the_open_bay_and_not_a_plain_field_wall(self):
        for kit, part in (("havens_guard", "bay-guard-slit"), ("havens_lantern", "bay-lantern")):
            world, edges = fort(name="Observation Post", storey=1, sky="roofed")
            world['rooms']['w']['terrain'] = 'CITY'
            edges = [dict(edge, kit_a=stone(cause='building', kit=kit, roofed=True, built=True)) for edge in edges]
            with patch.dict(sk.TABLE, kit_table(), clear=True):
                result = laid(world, edges)
            self.assertTrue(wall_kits.windowed(kit))
            for pieces in result['pieces'].values():
                self.assertTrue(pieces)
                self.assertTrue(all(piece.mesh.startswith('kit:house_parts/havens_harbour/' + part) for piece in pieces))
            self.assertFalse(any(result['failures'].values()))

    def test_directional_barricade_uses_the_pierced_crest_and_keeps_other_faces(self):
        fields = data('overlays/layout_hand.json')['rooms']['mume:10465783']
        self.assertEqual(patch_error(fields), '')
        east = SIDES.index('east')
        self.assertEqual(hand_rail(fields, east), 'havens_barricade')
        self.assertFalse(any(hand_rail(fields, side) for side in range(4) if side != east))
        world, _ = fort(name='Atop the City Wall', storey=1)
        face = stone(kit='havens_wall')
        edges = [closed('w', 'east', kit_a=dict(face, low=1.0, crest=hand_rail(fields, east))),
                 closed('w', 'north', kit_a=dict(face, low=1.6))]
        with patch.dict(sk.TABLE, kit_table(), clear=True):
            result = laid(world, edges)
        pieces = result['pieces']['w:east|']
        self.assertTrue(pieces)
        self.assertTrue(all(piece.mesh == 'kit:house_parts/havens_harbour/archer-barricade' and piece.h <= 1.0 for piece in pieces))
        self.assertTrue(result['pieces']['w:north|'])
        self.assertTrue(all(piece.mesh != 'kit:house_parts/havens_harbour/archer-barricade' for piece in result['pieces']['w:north|']))
        self.assertFalse(any(result['failures'].values()))

    def test_glass_roof_covers_the_room_with_disjoint_supported_clear_panes(self):
        plan = glass_roof({'size': [1.5, 1.0], 'wall_top': 4.15})
        panes = [row for row in plan['placements'] if row['material'] == 'clear_glass']
        frame = [row for row in plan['placements'] if row['part'] == 'glass_frame']
        self.assertTrue(plan['clear_ceiling'])
        self.assertGreater(sum(row['size'][0] * row['size'][2] for row in panes), 24 * 16 * .8)
        for pane in panes:
            x, _, z = pane['origin']
            w, _, d = pane['size']
            for a in (x - w / 2, x + w / 2):
                self.assertTrue(any(abs(a - f['origin'][0]) <= f['size'][0] / 2 + 1e-5 and abs(z - f['origin'][2]) < f['size'][2] / 2 for f in frame))
            for a in (z - d / 2, z + d / 2):
                self.assertTrue(any(abs(a - f['origin'][2]) <= f['size'][2] / 2 + 1e-5 and abs(x - f['origin'][0]) < f['size'][0] / 2 for f in frame))
        self.assertLess(data('house_kit/materials.json')['materials']['clear_glass']['alpha'], .3)
        shipped = data('house_kit/elven_roofs.json')['roofs']['1704']
        rows = shipped["placements"]
        self.assertEqual(rows, glass_roof(shipped)["placements"])
        self.assertEqual(len({row["key"] for row in rows}), len(rows))
        grid = [round(span * 8) for span in shipped["size"]]
        centres = {(row["origin"][0], row["origin"][2]) for row in rows if row["part"] == "glass_pane"}
        self.assertEqual(len(centres), grid[0] * grid[1])
        self.assertTrue(shipped['clear_ceiling'])
        self.assertEqual({row['material'] for row in shipped['placements']}, {'clear_glass', 'carved_wood'})


if __name__ == '__main__':
    unittest.main()
