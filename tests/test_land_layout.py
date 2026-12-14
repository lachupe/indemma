"""The ways' land read (ways port W5): the land stage's layout, put by the way step as its own pieces (land.baked_*), read by
bake/layout/land_layout.py the way the layout's GroundChoice answers on that land; the land folder's plates, fixed rooms, reaches and courses.

    python3 -m unittest tests.test_land_layout
"""
import ast
import json
import math
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import baked_layout, land_layout  # noqa: E402
from bake.shared import land_surface_pieces, plate_rim  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import land_ways  # noqa: E402


def obj(cls, **fields):
    return {"#": "o", "c": cls, "id": 0, "v": fields}


def state(grounds, centres=None, sizes=None, realised=None, frame_of=None, local=None, elevation=None):
    v2 = lambda pair: {"#": "v2", "v": list(pair)}
    return {
        "room_ids": sorted(grounds),
        "catalogue": {},
        "meta": {},
        "room_rows": {},
        "layout": {
            "grounds": grounds,
            "rects": obj("RoomRects", centres={k: v2(c) for k, c in (centres or {}).items()}, sizes={k: v2(s) for k, s in (sizes or {}).items()},
                         realised=dict(realised or {}), scales={}, authored={}),
            "frames": obj("LayoutFrames", frame_of=dict(frame_of or {})),
            "places": obj("RoomPlaces", local={k: {"#": "v3i", "v": list(c)} for k, c in (local or {}).items()}),
            "land": obj("LandState", elevation=dict(elevation or {}), under={}, border_ways={"1:up": {"to": "2"}}),
        },
    }


class FlatLand:
    def __init__(self, height=0.0, plates=None, fixed=None, water=None):
        self.height, self.plates, self.fixed, self.water_rooms = height, plates or {}, fixed or {}, water or {}

    def at(self, x, z):
        return self.height + x * 0.01


class Stored(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.store = Store(os.path.join(self.folder.name, "pieces.sqlite"))

    def tearDown(self):
        self.store.close()
        self.folder.cleanup()

    def laid(self, made, positions, land=None):
        with self.store.tx() as tx:
            return land_layout.LandLayout.of_store(tx, baked_layout.LAND, land_layout.Land(self.folder.name), positions) if land is None else \
                land_layout.LandLayout(*self._parts(tx), land, positions)

    def _parts(self, tx):
        read = land_layout.LandLayout.of_store(tx, baked_layout.LAND, land_layout.Land(self.folder.name), {})
        return read.rooms, read.grounds, read.fields

    def test_the_land_stage_keeps_its_own_kinds(self):
        world = state({"1": {"f": 9.0}})
        with self.store.tx() as tx:
            baked_layout.put(baked_layout.Staged(tx, baked_layout.WORLD), world, baked_layout.WRITER)
        land_ways.put(self.store, state({"1": {"f": 2.0}, "2": {"f": 3.0}}))
        with self.store.tx() as tx:
            self.assertEqual(tx.get(baked_layout.GROUND, "1"), {"f": 9.0})
            self.assertIsNone(tx.get(baked_layout.GROUND, "2"))
            self.assertEqual(tx.get("land.baked_ground", "1"), {"f": 2.0})
        land_ways.put(self.store, state({"1": {"f": 2.0}}))
        with self.store.tx() as tx:
            self.assertIsNone(tx.get("land.baked_ground", "2"))
            self.assertEqual(tx.get(baked_layout.GROUND, "1"), {"f": 9.0})

    def test_an_unchanged_land_writes_nothing(self):
        made = state({"1": {"f": 2.0}}, centres={"1": (0.5, 0.0)})
        land_ways.put(self.store, made)
        self.assertEqual(land_ways.put(self.store, made)["changed"], 0)

    def test_a_room_is_where_the_layout_drew_it(self):
        land_ways.put(self.store, state({"1": {"f": 1.0}, "2": {"f": 1.0}, "3": {"f": 1.0}}, centres={"2": (4.5, 6.0)}, sizes={"2": (2.0, 1.0)},
                                        realised={"3": "space:hall"}, frame_of={"2": "space:hall", "3": "space:keep"}, local={"2": (4, 6, 1)}))
        laid = self.laid(None, {"1": (7, 8, 2), "2": (0, 0, 0), "3": (1, 1, 0)})
        self.assertEqual(laid.cell_of("1"), (7, 8, 2))
        self.assertEqual(laid.cell_of("2"), (4, 6, 1))
        self.assertEqual(laid.rect_of("1"), (6.5, 7.5, 1.0, 1.0))
        self.assertEqual(laid.rect_of("2"), (3.5, 5.5, 2.0, 1.0))
        self.assertEqual(laid.frame_of("2"), "space:hall")
        self.assertEqual(laid.frame_of("3"), "space:hall")
        self.assertEqual(laid.space_of("3"), "space:keep")
        self.assertEqual(laid.frame_of("1"), land_layout.WORLD)
        self.assertAlmostEqual(laid.scale_of("2"), 1.0)

    def test_the_ground_record_answers_as_the_layout_decided(self):
        land_ways.put(self.store, state({"1": {"f": 2.0, "h": True, "bf": 2.5, "fd": [0.0, 1.5, 0.0, 0.0]}, "2": {"f": 3.0, "g": 1.0, "e": 0.4, "x": True}},
                                        elevation={"2": 0.7}))
        laid = self.laid(None, {"1": (0, 0, 2), "2": (1, 0, 0)})
        self.assertTrue(laid.land_holds("1"))
        self.assertFalse(laid.land_holds("2"))
        self.assertTrue(laid.off_land("2"))
        self.assertEqual(laid.ground_under("1"), 2.0)
        self.assertEqual(laid.ground_under("2"), 1.0)
        self.assertEqual(laid.entrance_lift("2"), 0.4)
        self.assertAlmostEqual(laid.stand_height("1"), 2.0 + 2 * 4.6)
        self.assertEqual(laid.baked_floor("1"), 2.5)
        self.assertTrue(math.isnan(laid.baked_floor("2")))
        self.assertEqual(laid.face_depth("1", 1), 1.5)
        self.assertEqual(laid.face_depth("2", 1), 0.0)
        self.assertEqual(laid.elevation("2"), 0.7)
        self.assertEqual(laid.land_field("border_ways"), {"1:up": {"to": "2"}})

    def test_a_frame_floor_is_the_room_under_the_point(self):
        land_ways.put(self.store, state({"1": {"f": 2.0}, "2": {"f": 5.0}}, frame_of={"1": "space:a", "2": "space:a"}, local={"1": (0, 0, 0), "2": (1, 0, 0)}))
        laid = self.laid(None, {}, FlatLand())
        self.assertEqual(laid.at(1.0 * 16, -0.2 * 16, "space:a"), 5.0)
        self.assertEqual(laid.at(0.1 * 16, 0.0, "space:a"), 2.0)
        self.assertTrue(math.isnan(laid.at(9.0 * 16, 0.0, "space:a")))
        self.assertTrue(math.isnan(laid.at(0.1 * 16, -5.0 * 16, "space:a")))
        self.assertTrue(math.isnan(laid.at(0.1 * 16, 0.0, "space:a", 1)))
        self.assertEqual(laid.at(160.0, 0.0), 1.6)

    def test_an_edge_point_on_the_land_stops_short_of_the_plate_rim(self):
        rim = [2.0] * plate_rim.BEARINGS
        land_ways.put(self.store, state({"1": {"f": 2.0, "h": True}, "2": {"f": 3.0}}, local={"1": (0, 0, 0), "2": (5, 0, 1)}))
        laid = self.laid(None, {}, FlatLand(1.0, plates={"1": {"c": [0.25, 0.0], "rim": rim}}))
        x, y, z = laid.edge_point("1", 2)
        self.assertAlmostEqual(x, 0.25 * 16 + 2.0 - land_layout.RIM_INSET)
        self.assertAlmostEqual(z, 0.0)
        self.assertAlmostEqual(y, 1.0 + x * 0.01)
        x, y, z = laid.edge_point("2", 1)
        self.assertAlmostEqual(x, 80.0)
        self.assertAlmostEqual(z, -(8.0 - land_layout.EDGE_INSET))
        self.assertAlmostEqual(y, 3.0 + 4.6)
        wide = land_layout.LandLayout(laid.rooms, laid.grounds, laid.fields, FlatLand(1.0, plates={"1": {"c": [0.0, 0.0], "rim": [20.0] * plate_rim.BEARINGS}}), {})
        self.assertAlmostEqual(wide.edge_point("1", 2)[0], 8.0 - land_layout.RIM_INSET)
        x, _, z = laid.edge_point("2", 0)
        self.assertAlmostEqual(x, 80.0 - 8.0 + land_layout.EDGE_INSET)

    def test_no_land_layout_is_refused(self):
        with self.store.tx() as tx:
            with self.assertRaises(baked_layout.NotALayout):
                land_layout.LandLayout.of_store(tx, baked_layout.LAND, land_layout.Land(self.folder.name), {})
            with self.assertRaises(baked_layout.NotALayout):
                baked_layout.Staged(tx, "stage-two")


class SampledCells(unittest.TestCase):
    def test_a_fixtures_sampled_land_is_its_cells_bilinear_as_the_godot_sampler_reads_them(self):
        cells = {"box": [0, 1, 0, 1], "rows": [[3.0, 5.0], [1.0, 2.0]]}
        land = land_layout.SampledLand("", cells)
        cell = land_layout.CELL
        self.assertEqual(land.at(0.0, 0.0), 1.0)
        self.assertEqual(land.at(cell, -cell), 5.0)
        self.assertEqual(land.at(cell, 0.0), 2.0)
        self.assertAlmostEqual(land.at(0.5 * cell, 0.0), 1.5)
        self.assertAlmostEqual(land.at(0.5 * cell, -0.5 * cell), (1.0 + 2.0 + 3.0 + 5.0) / 4.0)
        self.assertEqual(land.at(9.0 * cell, -9.0 * cell), 0.0)
        self.assertEqual(land_layout.SampledLand("").at(0.5 * cell, 0.0), 0.0)


class LandFolder(unittest.TestCase):
    def test_the_folder_files_answer_fixed_reaches_plates_and_courses(self):
        with tempfile.TemporaryDirectory() as folder:
            for name, doc in (("heights.json", {"fixed": {"5": {"floor": 1.0}}}), ("water.json", {"rooms": {"6": 3}}),
                              ("surface.json", {"plates": {"7": {"c": [0, 0]}}}), ("ledges.json", {"ledges": [{"rooms": ["9", "8"], "course": [[1, 2, 3]]}]})):
                with open(os.path.join(folder, name), "w") as handle:
                    json.dump(doc, handle)
            land = land_layout.Land(folder)
            laid = land_layout.LandLayout({}, {}, {}, land, {})
            self.assertTrue(laid.is_fixed("5"))
            self.assertFalse(laid.is_fixed("6"))
            self.assertEqual(laid.reach_of("6"), 3)
            self.assertEqual(laid.reach_of("5"), 0)
            self.assertEqual(laid.plate("7"), {"c": [0, 0]})
            self.assertEqual(land.ledges, {"8|9": [(1.0, 2.0, 3.0)]})

    def test_missing_land_packs_refuse_on_disk_and_in_store(self):
        with tempfile.TemporaryDirectory() as folder:
            land = land_layout.Land(folder)
            for prop in ("plates", "fixed", "water_rooms", "water_levels", "ledges", "ledges_shipped"):
                with self.assertRaises(FileNotFoundError, msg=prop):
                    getattr(land, prop)
            with open(os.path.join(folder, "world.json"), "w", encoding="utf-8") as handle:
                json.dump({"schema": 1}, handle)
            stage_one = land_layout.Land(folder)
            self.assertFalse(stage_one.ledges_shipped)
            with self.assertRaises(FileNotFoundError):
                _ = stage_one.ledges
            with open(os.path.join(folder, "world.json"), "w", encoding="utf-8") as handle:
                json.dump({"schema": 1, "ledges": {"file": "ledges.json", "count": 0}}, handle)
            with open(os.path.join(folder, "ledges.json"), "w", encoding="utf-8") as handle:
                json.dump({"schema": 1, "ledges": []}, handle)
            stage_two = land_layout.Land(folder)
            self.assertTrue(stage_two.ledges_shipped)
            self.assertEqual(stage_two.ledges, {})
        empty_surface = land_surface_pieces.StoreSurface("land", {})
        store_land = land_layout.Land(empty_surface)
        for prop in ("plates", "fixed", "water_rooms", "water_levels", "ledges", "ledges_shipped"):
            with self.assertRaises(FileNotFoundError, msg=prop):
                getattr(store_land, prop)


class NoFallback(unittest.TestCase):
    def test_land_json_forbids_fallback_and_missing_pack_probes(self):
        path = os.path.join(ROOT, "bake", "layout", "land_layout.py")
        with open(path, encoding="utf-8") as handle:
            tree = ast.parse(handle.read(), path)
        classes = {node.name: node for node in tree.body if isinstance(node, ast.ClassDef)}
        land_methods = {node.name: node for node in classes["Land"].body if isinstance(node, ast.FunctionDef)}
        json_fn = land_methods["_json"]
        self.assertEqual(len(json_fn.args.args), 2)
        self.assertEqual(json_fn.args.defaults, [])
        self.assertEqual(json_fn.args.kwonlyargs, [])
        self.assertIsNone(json_fn.args.vararg)
        self.assertIsNone(json_fn.args.kwarg)
        sampled_methods = {node.name: node for node in classes["SampledLand"].body if isinstance(node, ast.FunctionDef)}
        self.assertNotIn("_json", sampled_methods)
        for node in ast.walk(classes["Land"]):
            if isinstance(node, ast.Try):
                for handler in node.handlers:
                    if not (handler.body and isinstance(handler.body[-1], ast.Raise)):
                        self.fail("Land must not suppress missing land pack errors (line %d)" % handler.lineno)
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute):
                self.assertNotIn(node.func.attr, ("exists", "isfile", "has_pack"), "Land must not probe for missing packs (line %d)" % node.lineno)

    def test_ground_land_has_single_attribute_names_and_no_getattr_fallback(self):
        path = os.path.join(ROOT, "bake", "layout_py", "world_surface.py")
        with open(path, encoding="utf-8") as handle:
            tree = ast.parse(handle.read(), path)
        classes = {node.name: node for node in tree.body if isinstance(node, ast.ClassDef)}
        ground_land = classes["GroundLand"]
        for node in ast.walk(ground_land):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "getattr":
                self.fail("GroundLand must not hide missing land_cells/side_banks via getattr (line %d)" % node.lineno)
            if isinstance(node, ast.Attribute) and isinstance(node.ctx, ast.Store):
                self.assertNotIn(node.attr, ("cells", "banks"), "GroundLand must use land_cells/side_banks, not %s (line %d)" % (node.attr, node.lineno))


class RimEasing(unittest.TestCase):
    def test_a_bearing_between_two_radii_eases_between_them(self):
        rim = [float(n) for n in range(plate_rim.BEARINGS)]
        step = math.tau / plate_rim.BEARINGS
        self.assertAlmostEqual(plate_rim.radius_toward(rim, 0.0), 0.0)
        self.assertAlmostEqual(plate_rim.radius_toward(rim, step * 2.5), 2.5)
        self.assertAlmostEqual(plate_rim.radius_toward(rim, -step * 0.5), 31.0 * 0.5)
        self.assertAlmostEqual(plate_rim.radius_toward(rim, math.tau + step), 1.0)


if __name__ == "__main__":
    unittest.main()
