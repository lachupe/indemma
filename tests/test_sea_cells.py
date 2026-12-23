import tempfile
import unittest

import numpy as np

from bake.edge_land.land_cells import LandCells
from bake.land.sea import sea_mask
from bake.planes import tile_documents
from bake.planes.planes_faces import load_sea
from bake.shared import sea_cells
from bake.shared.grid import FINE
from bake.shared.world_io import WorldFolder
from bake.side_pieces import frame_land
from bake.planes import side_kinds


BOX = {"west": -2, "east": 0, "south": 3, "north": 5}
PER = 2


class SeaCells(unittest.TestCase):
    def test_any_texel_in_the_cell_counts(self):
        for j, i in np.ndindex(3, 3):
            with self.subTest(texel=(j, i)):
                mask = np.zeros((6, 6), bool)
                mask[j + 3, i + 3] = True
                self.assertTrue(sea_cells.touches_sea(mask, BOX, 3, -1, 4))
                self.assertFalse(sea_cells.touches_sea(mask, BOX, 3, -2, 4))
                self.assertFalse(sea_cells.touches_sea(mask, BOX, 3, -1, 5))

    def test_a_placed_room_uses_the_cell_containing_its_center(self):
        mask = np.zeros((6, 6), bool)
        mask[0, 0] = True
        self.assertTrue(sea_cells.touches_sea(mask, BOX, PER, -1.6, 4.6))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -1.5, 4.6))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -1.6, 4.5))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -2.51, 5))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -2, 5.51))

    def test_a_partial_cell_at_the_mask_boundary_does_not_count(self):
        mask = np.ones((3, 3), bool)
        self.assertTrue(sea_cells.touches_sea(mask, BOX, PER, -2, 5))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -1, 5))
        self.assertFalse(sea_cells.touches_sea(mask, BOX, PER, -2, 4))


class SeaMaskReaders(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.world = WorldFolder(folder.name)
        self.folder = folder.name
        classes = np.zeros((6, 6, 4), np.uint8)
        classes[0, 0, 2] = 255
        classes[2:4, 2:4, 2] = 255
        spec = {"width": 6, "height": 6}
        self.world.dump("world.json", {
            "box": BOX,
            "classes": dict(spec, file="classes.bin", texels_per_room=PER),
            "height": {"texels_per_room": 1},
            "height_fine": {},
        })
        self.world.put_raster("classes.bin", classes, level=1)
        raw = sea_mask(classes.tobytes(), spec["width"], spec["height"])
        self.world.put_raster(sea_cells.MASK_FILE, np.frombuffer(raw, np.uint8), level=1)
        self.world.dump(sea_cells.MASK_META, dict(spec, file=sea_cells.MASK_FILE))

    def test_true_sea_and_land_cell_answers_differ_at_coasts_and_lakes(self):
        land = LandCells(self.world)
        mask = load_sea(self.folder)
        _, _, side_sea = side_kinds.read_water(self.folder)
        for x, y, touches_sea, sea_or_lake in [(-2, 5, True, False), (-1, 4, False, True)]:
            with self.subTest(cell=(x, y)):
                self.assertEqual(sea_cells.touches_sea(mask, BOX, PER, x, y), touches_sea)
                self.assertEqual(side_sea(x, y), touches_sea)
                self.assertEqual(bool(land.sea(x, y)), sea_or_lake)

    def test_planes_join_preserves_existing_coastal_reaches_in_the_painting_tile(self):
        rooms = {
            "coast": {"cx": -1.6, "cy": 4.6},
            "unassigned": {"cx": -2, "cy": 5},
            "lake": {"cx": -1, "cy": 4},
            "off_tile": {"cx": 0, "cy": 5},
        }
        reach = {"rooms": list(rooms), "level": 1.0}
        water = {"reaches": [{"id": 1, "level": 0.0}], "rooms": {"coast": 1, "lake": 1}, "steps": []}
        mask = load_sea(self.folder)
        core = (0, 2 * FINE, 0, 2 * FINE)
        res = {"win": core, "core": core, "game": {"rooms": rooms, "water": {"_reaches": [reach]}}}
        tile_documents.add_reaches(water, {"reaches": tile_documents._reaches(res, np.zeros((core[1], core[3]), int), BOX, mask, PER)})
        self.assertEqual(water["rooms"], {"coast": 1, "unassigned": 2, "lake": 2})

    def test_frame_uses_cell_contact_for_water_kind(self):
        self.world.dump("water.json", {"reaches": [{"kind": "lake", "rooms": ["lake"]}]})
        rooms = {"coast": {"x": -2, "y": 5}, "lake": {"x": -1, "y": 4}}
        self.assertEqual(frame_land.world_kinds(self.folder, rooms, rooms), {"coast": "sea", "lake": "lake"})

    def test_frame_keeps_a_front_toward_contact_and_paints_only_sea_texels(self):
        table = {"frames": {"synthetic": {"rooms": {"room": [-1.5, 4.5]}}}}
        facts = {"room": {"x": -1, "y": 5}}
        ends = [("room", "west", None), ("room", "east", None)]
        fronts = frame_land.sea_fronts(table, "synthetic", facts, self.folder, ends)
        self.assertEqual(fronts["sides"], {"room": ["west"]})
        self.assertTrue(fronts["sea_at"](-1.75, 5.75))
        self.assertFalse(fronts["sea_at"](-1.25, 5.25))
