import json
import struct
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

import numpy as np

from bake.layout_py import overlay_check
from bake.room_rules.room_facts import presentation
from bake.room_rules.side_records import boundary
from bake.shared.grid import CELL_UNITS
from tools.house_lab import havens_ferry, part_mesh


class DockedFerry(unittest.TestCase):
    def test_sail_is_closed_fits_its_deck_and_leaves_boarding_space(self):
        path = havens_ferry.MODEL
        with tempfile.TemporaryDirectory() as folder:
            rebuilt = Path(folder) / path.name
            havens_ferry.write(rebuilt)
            self.assertEqual(path.read_bytes(), rebuilt.read_bytes())
        raw = path.read_bytes()
        length = struct.unpack_from("<I", raw, 12)[0]
        doc, blob = json.loads(raw[20:20 + length]), raw[28 + length:]
        primitive, = doc['meshes'][0]['primitives']

        def triples(index, dtype):
            view = doc['bufferViews'][doc['accessors'][index]['bufferView']]
            return np.frombuffer(blob, dtype, count=view['byteLength'] // 4, offset=view['byteOffset']).reshape(-1, 3)

        mesh = [{'vertices': triples(primitive['attributes']['POSITION'], '<f4'),
                 'normals': triples(primitive['attributes']['NORMAL'], '<f4'),
                 'triangles': triples(primitive['indices'], '<u4')}]
        self.assertEqual(part_mesh.turned_away(mesh), 0)
        self.assertEqual(part_mesh.open_edges(mesh), 0)
        low, high = part_mesh.bounds(mesh)
        catalogue = json.loads((havens_ferry.ROOT / 'data/props/imported_pieces.json').read_text())['pieces']
        entries = json.loads((havens_ferry.ROOT / 'data/overlays/readings.json').read_text())['rooms']
        placements = [(entry, item) for entry in entries.values() for item in entry.get('hand', [])
                      if 'havens_furled_sail' in item.get('pieces', [])]
        self.assertTrue(placements)
        row = catalogue['havens_furled_sail']
        np.testing.assert_allclose(high - low, [row['width'], row['height'], row['depth']], atol=0.001)
        points = np.concatenate([s['vertices'] for s in mesh])
        for entry, item in placements:
            self.assertEqual(overlay_check.exact_hand_error(item), '')
            self.assertEqual(entry['waterfront']['kind'], 'vessel')
            self.assertAlmostEqual(item['height'], row['height'])
            self.assertAlmostEqual(low[1], 0.0)
            x, z = item['at']
            self.assertLess(abs(x) + row['width'] / 2, CELL_UNITS / 2)
            self.assertLess(abs(z) + row['depth'] / 2, CELL_UNITS / 2)
            lower = points[points[:, 1] < 2.4]
            self.assertTrue(np.all(lower[:, 0] + x < -1.5))

    def test_wharf_edges_face_only_open_water_and_keep_land_routes(self):
        front = {'kind': 'quay', 'deck': 'planks', 'water_sides': ['south', 'east']}
        world = SimpleNamespace(resolve=lambda _: {'waterfront': front}, sky=SimpleNamespace(indoor=lambda _: False),
                                floors=SimpleNamespace(water_terrain=lambda _: 'CITY'),
                                catalogue=SimpleNamespace(field=lambda *_: 'CITY'))
        self.assertTrue(overlay_check.valid_waterfront(front))
        self.assertTrue(presentation.wharf(world, 'dock'))
        self.assertFalse(presentation.waterfront_deck(world, 'dock'))
        with patch.object(boundary, 'boundary', return_value={'kind': 'none', 'opening': False}) as edge:
            self.assertEqual(boundary.quay_sides(world, 'dock'), [2, 3])
            edge.return_value['opening'] = True
            self.assertEqual(boundary.quay_sides(world, 'dock'), [])
