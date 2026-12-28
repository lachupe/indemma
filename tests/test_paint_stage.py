"""bake/paint/paint_stage.py (BAKE.3 step 2b): paint.bin, paint_ways.bin and corridors.bin made once, after the planes stage, on the final plates and the
final land, on a small made-up map."""
import json
import os
import pickle
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.paint import paint_stage, site_roads, surface_paint  # noqa: E402
from bake.surface import paint_files  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.shared.world_io import WorldFolder, read_raster  # noqa: E402

BOX = {"west": 0, "east": 15, "south": 0, "north": 7}


def room(i, x, y, terrain, f, exits=()):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF"}


class PaintStage(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake.surface import surface_bake as sb
        rooms = [room("1", 4, 4, "FIELD", 10.0, [("east", ["2"], ["EXIT", "ROAD"])]), room("2", 5, 4, "FIELD", 10.0, [("west", ["1"], ["EXIT", "ROAD"])]),
                 room("3", 10, 3, "FOREST", 10.0)]
        cls.inputs = sb.synthetic(BOX, rooms, land=10.0)
        cls.result = sb.build(cls.inputs, "quick", 2, lambda m: None)

    def world(self, root, moved=None):
        """A world folder as the write stage and the planes stage leave it: the surface's files, paint_classes.bin alone, height_fine.bin, heights.json."""
        from bake.surface.surface_io import write_surface
        box, texels = BOX, self.inputs["texels"]
        surface_entry = write_surface(root, self.result, box, texels)
        columns, rows = (box["east"] - box["west"] + 1) * FINE, (box["north"] - box["south"] + 1) * FINE
        meta = {"box": box, "surface": surface_entry,
                "height": {"file": "height.bin", "width": columns // 4, "height": rows // 4, "texels_per_room": 4, "min": 0, "max": 0},
                "height_fine": {"file": "height_fine.bin", "width": columns, "height": rows, "codec": "zstd", "sha256": "", "bytes": 0, "min": 0, "max": 0}}
        folder = WorldFolder(root)
        folder.put_fine(np.asarray(self.result["fine"], np.float32) + 1.0, meta)             # the planes stage let the land up by one
        folder.dump("world.json", meta, indent="\t", ensure_ascii=False)
        folder.dump("heights.json", {"rooms": {"1": {"floor": 11.0}, "2": {"floor": 11.0}, "3": {"floor": 11.0}}, "fixed": {}})
        if moved:
            surface = folder.load("surface.json")
            for rid, c in moved.items():
                surface["plates"][rid]["c"] = c
            folder.dump("surface.json", surface, end="\n", separators=(",", ":"))
        with open(os.path.join(root, "inputs.pkl"), "wb") as handle:
            pickle.dump(self.inputs, handle, protocol=4)

    def test_the_write_stage_writes_the_classes_alone(self):
        with tempfile.TemporaryDirectory() as root:
            self.world(root)
            names = set(os.listdir(root))
            self.assertIn("paint_classes.bin", names)
            self.assertNotIn("paint.bin", names)
            self.assertNotIn("paint_ways.bin", names)
            entry = WorldFolder(root).meta["surface"]["paint"]
            self.assertFalse(entry["written"])
            self.assertIn("classes", entry)
            self.assertNotIn("points", entry)

    def test_the_stage_writes_each_file_once_and_paints_the_moved_plate(self):
        with tempfile.TemporaryDirectory() as root:
            moved = {"3": [10.2, 3.15]}
            self.world(root, moved)
            opened = []

            def hook(event, args):
                if event == "open" and isinstance(args[0], str) and args[0].startswith(root) and args[1] and any(c in str(args[1]) for c in "wax+"):
                    opened.append(os.path.basename(args[0]))
            sys.addaudithook(hook)
            with open(os.path.join(root, "inputs.pkl"), "rb") as handle:
                inputs = pickle.load(handle)
            report = paint_stage.run(root, inputs, {}, say=lambda m: None, workers=2)
            self.assertEqual(sorted(opened), ["corridors.bin", "paint.bin", "paint_ways.bin", "world.json"], "each file opened for writing once")
            self.assertEqual(report["plates_moved"], 1)
            world = WorldFolder(root)
            paint = world.meta["surface"]["paint"]
            self.assertTrue(paint["written"])
            for key in ("points", "classes", "ways"):
                self.assertIn(key, paint)
            points = read_raster(world, paint["points"], np.uint8, 4)
            west, south, east, north = paint["cells"]

            def red(x, y):
                i = int(round((x - west + 0.5) * FINE - 0.5))
                j = int(round((north + 0.5 - y) * FINE - 0.5))
                return int(points[j, i, 0])
            self.assertGreaterEqual(red(10.2, 3.15), 250, "the plate painted as the room's floor where the planes stage put its middle")
            self.assertGreaterEqual(red(4.0, 4.0), 250)
            rows = json.loads(zlib.decompress(world.read_bytes("corridors.bin")))
            self.assertTrue(rows)
            for row in rows:
                self.assertEqual((row[4], row[5]), (11.0, 11.0))
                self.assertTrue(all(abs(z - 11.0) < 0.5 for z in row[8][2::3]), row[8])

    def test_a_release_step_writes_into_its_out_alone_and_its_fields_make_the_same_world_json(self):
        with tempfile.TemporaryDirectory() as root:
            here, there, out = (os.path.join(root, name) for name in ("here", "there", "out"))
            for folder in (here, there, out):
                os.makedirs(folder)
            self.world(here, {"3": [10.2, 3.15]})
            self.world(there, {"3": [10.2, 3.15]})
            with open(os.path.join(here, "inputs.pkl"), "rb") as handle:
                inputs = pickle.load(handle)
            before = {name: open(os.path.join(there, name), "rb").read() for name in os.listdir(there)}
            report = paint_stage.run(there, inputs, {}, say=lambda m: None, workers=2, out=out)
            paint_stage.run(here, inputs, {}, say=lambda m: None, workers=2)
            self.assertEqual({name: open(os.path.join(there, name), "rb").read() for name in os.listdir(there)}, before)
            self.assertEqual(sorted(os.listdir(out)), ["corridors.bin", "paint.bin", "paint_ways.bin"])
            for name in os.listdir(out):
                self.assertEqual(open(os.path.join(out, name), "rb").read(), open(os.path.join(here, name), "rb").read(), name)
            with open(os.path.join(there, "world.json"), encoding="utf-8") as handle:
                merged = paint_files.merge_entry(json.load(handle), json.loads(json.dumps(report["entry"])))
            with open(os.path.join(here, "world.json"), encoding="utf-8") as handle:
                self.assertEqual(json.dumps(merged, indent="\t", ensure_ascii=False), handle.read())

    def test_the_roads_into_the_sites_are_handed_to_the_cover_with_paint_or_without(self):
        bed = "-1"
        road = {"bed": bed, "room": "2", "way": "road", "at": [5.4, 4.0], "out": [1.0, 0.0], "cell": [6, 4], "town": True}
        row = {"room": "2", "cell": [6, 4], "town": True}
        for name, layers in (("painted", surface_paint.paint_layers), ("nothing owned", lambda *_a, **_k: None)):
            with self.subTest(name), tempfile.TemporaryDirectory() as root:
                self.world(root)
                before = WorldFolder(root).meta
                with self.assertRaises(KeyError):
                    paint_files.site_roads(before, None)
                with mock.patch.object(site_roads, "roads_into", return_value={frozenset((bed, "2")): road}), \
                        mock.patch("bake.paint.surface_paint.paint_layers", layers):
                    report = paint_stage.run(root, pickle.loads(pickle.dumps(self.inputs)), {}, say=lambda m: None, workers=2)
                self.assertEqual(paint_files.site_roads(before, report["entry"]), [row])
                self.assertEqual(paint_files.site_roads(WorldFolder(root).meta, None), [row])
                self.assertRaises(KeyError, paint_files.site_roads, before, {})


if __name__ == "__main__":
    unittest.main()
