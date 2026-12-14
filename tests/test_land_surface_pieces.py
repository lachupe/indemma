import os
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path[:0] = [ROOT, TESTS]
import test_layout_land_input as land_test  # noqa: E402
from bake import bake_store_driver  # noqa: E402
from bake.layout import land_layout  # noqa: E402
from bake.layout_py import land_input, world_surface as ws  # noqa: E402
from bake.shared import game_file, godot_variant, land_surface_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402


class LandSurfacePieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.folder = os.path.join(self.tmp.name, "land")
        os.makedirs(self.folder)
        self.store_path = os.path.join(self.tmp.name, "pieces.sqlite")
        ws.pack_cached.cache_clear()

    def test_owner_is_a_declared_recipe_writer(self):
        self.assertTrue(bake_store_driver.recipe_writer(land_surface_pieces.BY))

    def test_put_folder_and_open_store_round_trip(self):
        Store(self.store_path).close()
        with self.assertRaises(LookupError):
            land_surface_pieces.open_store("land", self.store_path)
        for name in land_surface_pieces.LAND_FILES:
            path = os.path.join(self.folder, name)
            if name.endswith(".var"):
                game_file.write_file(path, godot_variant.file_bytes({"schema": 1, "name": name}))
            else:
                with open(path, "wb") as handle:
                    handle.write(b"raw-" + name.encode("ascii"))
        count, changed = land_surface_pieces.put_folder(self.store_path, "land", self.folder)
        self.assertEqual((count, changed), (len(land_surface_pieces.LAND_FILES), len(land_surface_pieces.LAND_FILES)))
        _, changed_again = land_surface_pieces.put_folder(self.store_path, "land", self.folder)
        self.assertEqual(changed_again, 0)
        surf = land_surface_pieces.open_store("land", self.store_path)
        self.assertEqual(surf.keys(), sorted(land_surface_pieces.LAND_FILES))
        self.assertTrue(surf.has_pack("world.json"))
        self.assertEqual(surf.read_var("world.json"), {"schema": 1, "name": "world.var"})
        self.assertEqual(surf.read_bytes("height.bin"), b"raw-height.bin")
        with self.assertRaises(FileNotFoundError):
            surf.read_bytes("missing.bin")

    def test_put_folder_raises_when_required_file_is_missing(self):
        with self.assertRaises(FileNotFoundError):
            land_surface_pieces.put_folder(self.store_path, "land", self.folder)

    def test_world_surface_and_land_layout_match_between_folder_and_store(self):
        heights = {"rooms": {"5": {"floor": 3, "land": True}}, "fixed": {"5": {"floor": 3.0}}, "spaces": {"space:a": {"level": 1.5}}}
        water = ([{"id": 1, "level": 0.5}, {"id": 2, "level": 2.5}], [[0, 0, 1, 2]])
        folder = land_test.made_land(os.path.join(self.tmp.name, "real_land"), owned=[(3, 1), (0, -1)], water=water, heights=heights)
        land_surface_pieces.put_folder(self.store_path, "land", folder)
        store_surf = land_surface_pieces.open_store("land", self.store_path)
        from_disk = ws.WorldSurface.of_folder(folder, require_heights=True)
        from_store = ws.WorldSurface.of_store(store_surf, require_heights=True)
        self.assertEqual(from_store.owned, from_disk.owned)
        self.assertEqual(from_store.plates, from_disk.plates)
        self.assertEqual(from_store.room_heights, from_disk.room_heights)
        self.assertEqual(from_store.room_fixed, from_disk.room_fixed)
        self.assertEqual(from_store.space_heights, from_disk.space_heights)
        self.assertEqual(from_store.water_rooms, from_disk.water_rooms)
        self.assertEqual(from_store.water_chunks, from_disk.water_chunks)
        self.assertEqual(from_store.fine.data, from_disk.fine.data)
        self.assertEqual(from_store.cuts.data, from_disk.cuts.data)
        self.assertEqual(from_store.sea_mask.data, from_disk.sea_mask.data)
        self.assertTrue(from_store.sea_mask_current)
        inputs = land_input.of_step("6w", store_surf, edges={"sides": {}, "doors": {}}, people={}, front={})
        self.assertIs(inputs.story.data["rooms"], inputs.surface.room_heights)
        self.assertEqual(inputs.folder, "")
        disk_land = land_layout.Land(folder)
        store_land = land_layout.Land(store_surf)
        self.assertEqual(store_land.box, disk_land.box)
        self.assertEqual(store_land.fixed, disk_land.fixed)
        self.assertEqual(store_land.water_rooms, disk_land.water_rooms)
        self.assertEqual(store_land.at(0.0, 0.0), disk_land.at(0.0, 0.0))
        self.assertFalse(store_land.ledges_shipped)
        self.assertEqual(
            {k: type(v) for k, v in store_land.box.items()},
            {k: type(v) for k, v in disk_land.box.items()},
        )
        self.assertTrue(all(type(v) is int for v in store_land.box.values()))
        self.assertEqual(
            {k: type(v) for k, v in store_land.fixed["5"].items()},
            {k: type(v) for k, v in disk_land.fixed["5"].items()},
        )
        from bake.shared.world_io import WorldFolder
        disk_wf = WorldFolder(folder).load("heights.json")
        store_wf = WorldFolder("", surface=store_surf).load("heights.json")
        self.assertEqual(store_wf, disk_wf)
        self.assertIs(type(disk_wf["fixed"]["5"]["floor"]), int)
        self.assertIs(type(store_wf["fixed"]["5"]["floor"]), int)

    def test_godot_json_normalisation_matches_parse_json(self):
        import json
        from bake.layout_py import godot_values as gv
        sample = {"schema": 1, "flag": True, "sides": {"rows": {"1:e": {"a": 1, "at": [0, 1.5], "closed": False}}}}
        parsed = gv.parse_json(json.dumps(sample))
        converted = gv.as_godot_json(sample)
        self.assertEqual(converted, parsed)
        self.assertIs(type(converted["schema"]), float)
        self.assertIs(type(converted["flag"]), bool)
        self.assertIs(type(converted["sides"]["rows"]["1:e"]["a"]), float)
        self.assertIs(type(converted["sides"]["rows"]["1:e"]["at"][0]), float)
        self.assertIs(type(converted["sides"]["rows"]["1:e"]["closed"]), bool)
        out = land_input.edge_table({"sides": {"schema": 2, "rows": {}}, "doors": {"1:e": {"width": 2, "open": True}}})
        self.assertIs(type(out["sides"]["schema"]), float)
        self.assertIs(type(out["doors"]["1:e"]["width"]), float)
        self.assertIs(type(out["doors"]["1:e"]["open"]), bool)

    def test_ground_land_uses_land_cells_and_side_banks_and_refuses_missing_pieces(self):
        folder = land_test.made_land(os.path.join(self.tmp.name, "land_facts"))
        surface = ws.WorldSurface.of_folder(folder)
        gl = ws.GroundLand.of_surface(surface)
        self.assertIs(gl.land_cells, surface.land_cells)
        self.assertIs(gl.side_banks, surface.side_banks)
        self.assertFalse(hasattr(gl, "cells"))
        self.assertFalse(hasattr(gl, "banks"))
        gl_sampler = ws.GroundLand.of_sampler(surface.sampler())
        self.assertIs(gl_sampler.land_cells, surface.land_cells)
        self.assertIs(gl_sampler.side_banks, surface.side_banks)
        missing_cells = ws.WorldSurface.of_folder(folder)
        missing_cells.land_cells = None
        with self.assertRaises(ws.NoLand):
            ws.GroundLand.of_surface(missing_cells)
        with self.assertRaises(ws.NoLand):
            ws.GroundLand.of_sampler(missing_cells.sampler())
        missing_banks = ws.WorldSurface.of_folder(folder)
        missing_banks.side_banks = None
        with self.assertRaises(ws.NoLand):
            ws.GroundLand.of_surface(missing_banks)
        with self.assertRaises(ws.NoLand):
            ws.GroundLand.of_sampler(missing_banks.sampler())


if __name__ == "__main__":
    unittest.main()
