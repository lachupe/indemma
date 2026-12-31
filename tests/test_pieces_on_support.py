# guards: bake/side_pieces/support.py, bake/side_pieces/side_pieces.py, tools/pieces_hang.py
"""Nothing hangs (FIX.792): every side piece of a bake folder stands on the support surface (bake/side_pieces/support.py: the drawn land) or on a piece of its
side that does (tools/pieces_hang.py).
The check `support` of release step 7sy holds each bake to it; here is the support surface's own reading.
On 2026-12-02 (main 272b8c6a9) 57,760 pieces hung on 3,284 sides, 36,184 of them more than 1.5 over their ground."""
import json
import os
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

from bake.shared import fineio, land_codecs
from bake.side_pieces import support
from tools import pieces_hang


class SupportSurface(unittest.TestCase):
    def test_no_floor_is_a_ground_of_its_own(self):
        # a built floor the land holds over its outline, a deck drawn as a strip its way keeps clear: reading either's level as ground stood
        # pieces under the land or over the river's banks (FIX.792); the support is the drawn land, one reading
        for name in ("Support", "drawn_plates", "plate_at", "DRAWN_KINDS"):
            self.assertFalse(hasattr(support, name), name)


def small_world(folder, per=4, wide=2, deep=2):
    rows, cols = deep * per, wide * per
    codec, _sha, _n = fineio.write_fine(os.path.join(folder, "height_fine.bin"), np.full((rows, cols), 10.0, np.float32))
    with open(os.path.join(folder, "cuts.bin"), "wb") as handle:
        handle.write(zlib.compress(np.zeros((rows, cols), np.uint8).tobytes()))
    runs = np.array([[0, 0, cols, 1]], np.int32)
    heights = np.full(cols, 9.5, np.float16)
    with open(os.path.join(folder, "water_sheet.bin"), "wb") as handle:
        handle.write(zlib.compress(land_codecs.encode_sheet(runs, heights)))
    world = {"box": {"west": 0, "north": 0}, "height_fine": {"width": cols, "height": rows, "points_per_cell": per, "codec": codec},
             "surface": {"cuts": {"file": "cuts.bin", "width": cols, "height": rows, **land_codecs.cuts_spec()},
                         "water_sheet": {"file": "water_sheet.bin", "runs_count": 1, "points": cols, **land_codecs.water_sheet_spec()}}}
    with open(os.path.join(folder, "world.json"), "w") as handle:
        json.dump(world, handle)


class AFolderWithoutItsLandIsBroken(unittest.TestCase):
    def test_the_whole_land_reads(self):
        with tempfile.TemporaryDirectory() as folder:
            small_world(folder)
            ground = support.of_folder(folder)
            self.assertIsNotNone(ground.cuts)
            self.assertIsNotNone(ground.sheet)

    def test_each_named_file_missing_raises_rather_than_reading_as_none(self):
        for name in ("cuts.bin", "water_sheet.bin"):
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                small_world(folder)
                os.remove(os.path.join(folder, name))
                with self.assertRaises(FileNotFoundError):
                    support.of_folder(folder)

    def test_a_world_that_names_no_cuts_or_sheet_raises(self):
        for name in ("cuts", "water_sheet"):
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                small_world(folder)
                with open(os.path.join(folder, "world.json")) as handle:
                    world = json.load(handle)
                del world["surface"][name]
                with open(os.path.join(folder, "world.json"), "w") as handle:
                    json.dump(world, handle)
                with self.assertRaises(KeyError):
                    support.of_folder(folder)


class AWallStandsOnTheWallBelowIt(unittest.TestCase):
    def left(self, **upper):
        rows = [dict(edge=1, x=0.0, y=0.0, z=10.0, w=4.0, h=5.0, yaw=0.0, kit=True), dict(dict(edge=2, x=1.0, y=0.0, z=14.6, w=4.0, h=4.0, yaw=0.0, kit=True), **upper)]
        c = {k: np.array([r[k] for r in rows]) for k in rows[0]}
        c.update(frame=np.zeros(2, int), storey=np.zeros(2, int), canopy=np.zeros(2, bool))
        with mock.patch.object(pieces_hang, "pieces_over", return_value=(2, np.array([1]), c, np.array([0.0, 4.6]))):
            return pieces_hang.hanging("folder")[1].tolist()

    def test_a_kit_wall_on_the_line_of_a_standing_one_of_another_room_stands(self):
        self.assertEqual(self.left(), [])
        self.assertEqual(self.left(yaw=np.pi), [])

    def test_a_wall_beside_across_or_clear_above_it_hangs_and_so_does_a_loose_piece(self):
        for upper in (dict(y=2.0), dict(yaw=np.pi / 2.0), dict(z=17.0), dict(x=5.0), dict(kit=False)):
            with self.subTest(upper):
                self.assertEqual(self.left(**upper), [1])


if __name__ == "__main__":
    unittest.main()
