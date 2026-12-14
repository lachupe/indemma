"""The land layout's one reader of a land step's folder (bake/layout_py/world_surface.py, land_input.py): WorldSurface.load_file's rules
on a made-up land folder.

    python3 -m pytest -q tests/test_layout_land_input.py
"""
import json
import math
import os
import sys
import tempfile
import unittest
import zlib

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from bake.land_fixture import TEXELS, write_land  # noqa: E402
from bake.layout_py import godot_values as gv  # noqa: E402
from bake.layout_py import land_input  # noqa: E402
from bake.layout_py import world_surface as ws  # noqa: E402
from bake.shared import godot_variant  # noqa: E402

BOX = (0, 69, -1, 1)


def made_land(folder, owned=(), water=None, steps=(), heights=None, land=None, front=None, shell=False, massifs=True, ledges=False, sea_mask=True):
    import hashlib
    west, east, south, north = BOX
    wide, deep = east - west + 1, north - south + 1
    write_land(folder, BOX, heights=land)
    meta = json.load(open(os.path.join(folder, "world.json")))
    coarse = np.zeros((deep * TEXELS, wide * TEXELS), "<f2")
    with open(os.path.join(folder, "height.bin"), "wb") as handle:
        handle.write(zlib.compress(coarse.tobytes()))
    meta["height"] = {"file": "height.bin", "width": wide * TEXELS, "height": deep * TEXELS, "texels_per_room": TEXELS, "detail_baked": True}
    bits = np.zeros(deep * wide, np.uint8)
    for x, y in owned:
        bits[(north - y) * wide + (x - west)] = 1
    with open(os.path.join(folder, "surface_mask.bin"), "wb") as handle:
        handle.write(zlib.compress(np.packbits(bits, bitorder="little").tobytes()))
    fine_w, fine_h = wide * ws.FINE_PER_CELL, deep * ws.FINE_PER_CELL
    with open(os.path.join(folder, "cuts.bin"), "wb") as handle:
        handle.write(zlib.compress(np.zeros((fine_h, fine_w), np.uint8).tobytes()))
    with open(os.path.join(folder, "faces.bin"), "wb") as handle:
        handle.write(zlib.compress(np.zeros((deep * TEXELS, wide * TEXELS, 2), np.uint8).tobytes()))
    meta["surface"] = dict(
        meta["surface"],
        mask={"file": "surface_mask.bin", "width": wide, "height": deep},
        cuts={"file": "cuts.bin", "width": fine_w, "height": fine_h, "format": "R8"},
        faces={"file": "faces.bin", "width": wide * TEXELS, "height": deep * TEXELS, "format": "RG8"},
    )
    if sea_mask:
        with open(os.path.join(folder, "sea_mask.bin"), "wb") as handle:
            handle.write(zlib.compress(np.zeros((deep * TEXELS, wide * TEXELS), np.uint8).tobytes()))
        cls_sha = hashlib.sha256(open(os.path.join(folder, "classes.bin"), "rb").read()).hexdigest()
        json.dump({"file": "sea_mask.bin", "width": wide * TEXELS, "height": deep * TEXELS, "classes_sha256": cls_sha},
                  open(os.path.join(folder, "sea_mask.json"), "w"))
    if water is not None:
        reaches, runs = water
        doc = {"reaches": reaches, "rooms": {"7": 2}, "steps": list(steps), "decks": {"9": 3}, "waded": ["7"], "falls": []}
        json.dump(doc, open(os.path.join(folder, "water.json"), "w"))
        with open(os.path.join(folder, "water.bin"), "wb") as handle:
            handle.write(zlib.compress(np.array(runs, "<i4").tobytes()))
        meta["surface"]["water"] = {"file": "water.json", "runs": "water.bin", "runs_count": len(runs)}
        pts = sum(int(run[2]) for run in runs)
        sheet_bytes = np.array(runs, "<i4").tobytes() + np.zeros(pts, "<f2").tobytes()
        with open(os.path.join(folder, "water_sheet.bin"), "wb") as handle:
            handle.write(zlib.compress(sheet_bytes))
        meta["surface"]["water_sheet"] = {"file": "water_sheet.bin", "runs_count": len(runs), "points": pts}
    else:
        doc = {"reaches": [], "rooms": {}, "steps": [], "decks": {}, "waded": [], "falls": []}
        json.dump(doc, open(os.path.join(folder, "water.json"), "w"))
        meta["surface"]["water"] = {"file": "water.json", "runs": "water.bin", "runs_count": 0}
    if heights is not False:
        json.dump({"rooms": {}, "fixed": {}, "spaces": {}} if heights is None else heights, open(os.path.join(folder, "heights.json"), "w"))
    if massifs:
        json.dump({"rooms": {}}, open(os.path.join(folder, "massifs.json"), "w"))
    if ledges:
        json.dump({"ledges": []}, open(os.path.join(folder, "ledges.json"), "w"))
        meta["ledges"] = {"file": "ledges.json", "count": 0}
    if shell:
        open(os.path.join(folder, land_input.CAVE_SHELL), "wb").close()
    json.dump(meta, open(os.path.join(folder, "world.json"), "w"))
    godot_variant.twin_all(folder, skip=("side_banks.json",))
    return folder


class Reader(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        ws.pack_cached.cache_clear()

    def land(self, **kw):
        return ws.WorldSurface.of_folder(made_land(os.path.join(self.tmp.name, "land"), **kw))

    def test_a_cell_is_owned_by_its_bit_rows_north_to_south_least_bit_first(self):
        surface = self.land(owned=[(3, 1), (0, -1), (69, 0)])
        self.assertEqual(surface.owned_cells, 3)
        self.assertTrue(surface.owns(3, 1) and surface.owns(0, -1) and surface.owns(69, 0))
        self.assertFalse(surface.owns(3, 0) or surface.owns(70, 0) or surface.owns(1, 1))

    def test_nothing_owned_reads_off_ownership_and_keeps_strict_cuts(self):
        surface = self.land()
        self.assertEqual((surface.owned, surface.owned_source, surface.plates), (b"", "off", {}))
        self.assertIsNotNone(surface.cuts)

    def test_reach_levels_and_flows_are_float32_rooms_are_ints(self):
        surface = self.land(owned=[(0, 0)], water=([{"id": 1, "level": 0.1, "flow": [0.3, 0.0]}, {"id": 2, "level": 2.5}], [[0, 0, 1, 2]]))
        self.assertEqual(surface.water_levels[1], float(np.float32(0.1)))
        self.assertEqual(surface.water_flows[1].x, float(np.float32(0.3)))
        self.assertEqual(surface.water_rooms, {"7": 2})
        self.assertIs(type(surface.water_rooms["7"]), int)
        self.assertEqual(surface.water_decks, {"9": 3.0})
        self.assertEqual(surface.water_level_of("7"), 2.5)
        self.assertTrue(math.isnan(surface.water_level_of("8")))

    def test_a_run_is_cut_at_the_chunk_columns(self):
        surface = self.land(owned=[(0, 0)], water=([{"id": 1, "level": 1.0}], [[5, 60, 10, 1]]))
        self.assertEqual(surface.water_chunks, {gv.Vector2i(0, 0): [5, 60, 4, 1], gv.Vector2i(1, 0): [5, 64, 6, 1]})
        self.assertEqual((surface.reach_at(63, 5), surface.reach_at(69, 5), surface.reach_at(70, 5)), (1, 1, 0))

    def test_a_fall_parts_two_reaches_a_plain_step_joins_them(self):
        steps = [{"upper": 1, "lower": 2}, {"upper": 2, "lower": 3, "fall": True}]
        surface = self.land(owned=[(0, 0)], water=([{"id": n, "level": 1.0} for n in (1, 2, 3)], [[0, 0, 1, 1]]), steps=steps)
        group, parted = surface._sheet_group, surface._sheet_parted
        self.assertTrue(ws.sheet_joined(1, 2, group, parted))
        self.assertFalse(ws.sheet_joined(2, 3, group, parted))

    def test_the_story_is_the_surfaces_heights_document_shared(self):
        heights = {"rooms": {"5": {"floor": 3, "land": True}}, "fixed": {}, "spaces": {"space:a": {"level": 1.5}}}
        folder = made_land(os.path.join(self.tmp.name, "land"), owned=[(0, 0)], heights=heights, shell=True, ledges=True)
        inputs = land_input.of_step("8", folder, people={}, front={})
        self.assertIs(inputs.story.data["rooms"], inputs.surface.room_heights)
        self.assertEqual(inputs.surface.room_heights["5"]["floor"], 3.0)
        self.assertEqual(inputs.surface.space_heights, {"space:a": {"level": 1.5}})
        self.assertTrue(inputs.shell)
        self.assertIsNone(land_input.of_step("6e", folder, people={}, front={}).story)
        self.assertFalse(land_input.of_step("6e", folder, people={}, front={}).shell)
        self.assertFalse(land_input.of_step("8", folder, heights_on=False, people={}, front={}).story.loaded)
        self.assertIsNone(inputs.ends)
        self.assertEqual(inputs.front, {})

    def test_missing_required_release_inputs_raise_no_land(self):
        from types import SimpleNamespace
        from bake.layout_py import layout_load
        heights = {"rooms": {"5": {"floor": 3, "land": True}}, "fixed": {}, "spaces": {}}
        no_heights = made_land(os.path.join(self.tmp.name, "no_heights"), owned=[(0, 0)], heights=False, shell=True, ledges=True)
        with self.assertRaises(ws.NoLand):
            land_input.of_step("8", no_heights, people={}, front={})
        ok_land = made_land(os.path.join(self.tmp.name, "ok_land"), owned=[(0, 0)], heights=heights, shell=True)
        with self.assertRaises(ws.NoLand):
            land_input.of_step("6e", ok_land, people={})
        with self.assertRaises(ws.NoLand):
            land_input.of_step("6e", ok_land, front={})
        no_shell = made_land(os.path.join(self.tmp.name, "no_shell"), owned=[(0, 0)], heights=heights, shell=False, ledges=True)
        with self.assertRaises(ws.NoLand):
            land_input.of_step("8s", no_shell, people={}, front={})
        self.assertFalse(land_input.of_step("6e", no_shell, people={}, front={}).shell)
        bad_surface = SimpleNamespace(loaded=True, fits=lambda _c, _l: False)
        with self.assertRaises(ws.NoLand):
            layout_load.take_land(None, None, SimpleNamespace(surface=bad_surface, folder=no_shell, story=None))

    def test_a_folder_without_a_world_is_no_land(self):
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(self.tmp.name)

    def test_missing_or_corrupt_cuts_water_and_6e_heights_raise_no_land(self):
        heights = {"rooms": {"5": {"floor": 3, "land": True}}, "fixed": {}, "spaces": {}}
        no_heights = made_land(os.path.join(self.tmp.name, "e_no_heights"), owned=[(0, 0)], heights=False)
        with self.assertRaises(ws.NoLand):
            land_input.of_step("6e", no_heights, people={}, front={})
        empty_heights = made_land(os.path.join(self.tmp.name, "e_empty_heights"), owned=[(0, 0)], heights={"rooms": {}, "fixed": {}, "spaces": {}})
        with self.assertRaises(ws.NoLand):
            land_input.of_step("6e", empty_heights, people={}, front={})
        bad_cuts = made_land(os.path.join(self.tmp.name, "bad_cuts"), owned=[(0, 0)], heights=heights, front={})
        meta = json.load(open(os.path.join(bad_cuts, "world.json")))
        meta["surface"]["cuts"] = {"file": "missing_cuts.bin", "width": 560, "height": 24, "format": "R8"}
        json.dump(meta, open(os.path.join(bad_cuts, "world.json"), "w"))
        godot_variant.twin_all(bad_cuts, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(bad_cuts)
        bad_water = made_land(os.path.join(self.tmp.name, "bad_water"), owned=[(0, 0)],
                              water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        os.remove(os.path.join(bad_water, "water.json"))
        os.remove(godot_variant.twin_path(os.path.join(bad_water, "water.json")))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(bad_water)
        short_water = made_land(os.path.join(self.tmp.name, "short_water"), owned=[(0, 0)],
                                water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        with open(os.path.join(short_water, "water.bin"), "wb") as handle:
            handle.write(zlib.compress(b"short"))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(short_water)
        bad_sheet = made_land(os.path.join(self.tmp.name, "bad_sheet"), owned=[(0, 0)],
                              water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        meta = json.load(open(os.path.join(bad_sheet, "world.json")))
        meta["surface"]["water_sheet"] = {"file": "missing_sheet.bin", "runs_count": 1, "points": 1}
        json.dump(meta, open(os.path.join(bad_sheet, "world.json"), "w"))
        godot_variant.twin_all(bad_sheet, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(bad_sheet)
        empty_owned_cuts = made_land(os.path.join(self.tmp.name, "empty_owned_cuts"), owned=(), heights=heights, front={})
        meta = json.load(open(os.path.join(empty_owned_cuts, "world.json")))
        meta["surface"]["cuts"] = {"file": "missing_cuts.bin", "width": 560, "height": 24, "format": "R8"}
        json.dump(meta, open(os.path.join(empty_owned_cuts, "world.json"), "w"))
        godot_variant.twin_all(empty_owned_cuts, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(empty_owned_cuts)
        empty_water = made_land(os.path.join(self.tmp.name, "empty_water"), owned=[(0, 0)],
                                water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        json.dump({}, open(os.path.join(empty_water, "water.json"), "w"))
        godot_variant.twin_all(empty_water, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(empty_water)
        no_sheet = made_land(os.path.join(self.tmp.name, "no_sheet"), owned=[(0, 0)],
                             water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        meta = json.load(open(os.path.join(no_sheet, "world.json")))
        del meta["surface"]["water_sheet"]
        json.dump(meta, open(os.path.join(no_sheet, "world.json"), "w"))
        godot_variant.twin_all(no_sheet, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_sheet)

    def test_strict_declared_sections_refuse_missing_or_malformed_inputs(self):
        from bake.shared import game_file
        heights = {"rooms": {"5": {"floor": 3, "land": True}}, "fixed": {}, "spaces": {}}
        no_runs_count = made_land(os.path.join(self.tmp.name, "no_runs_count"), owned=[(0, 0)],
                                  water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        meta = json.load(open(os.path.join(no_runs_count, "world.json")))
        del meta["surface"]["water"]["runs_count"]
        json.dump(meta, open(os.path.join(no_runs_count, "world.json"), "w"))
        godot_variant.twin_all(no_runs_count, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_runs_count)
        zero_sheet = made_land(os.path.join(self.tmp.name, "zero_sheet"), owned=[(0, 0)],
                               water=([{"id": 1, "level": 1.0}], [[0, 0, 1, 1]]), heights=heights, front={})
        bad_runs = np.array([[0, 0, 0, 1]], "<i4").tobytes() + np.zeros(1, "<f2").tobytes()
        with open(os.path.join(zero_sheet, "water_sheet.bin"), "wb") as handle:
            handle.write(zlib.compress(bad_runs))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(zero_sheet)
        bad_mask = made_land(os.path.join(self.tmp.name, "bad_mask"), owned=[(0, 0)], heights=heights, front={})
        with open(os.path.join(bad_mask, "surface_mask.bin"), "wb") as handle:
            handle.write(zlib.compress(b"\x01"))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(bad_mask)
        bad_mask_meta = made_land(os.path.join(self.tmp.name, "bad_mask_meta"), owned=[(0, 0)], heights=heights, front={})
        meta = json.load(open(os.path.join(bad_mask_meta, "world.json")))
        meta["surface"]["mask"]["width"] = 1
        json.dump(meta, open(os.path.join(bad_mask_meta, "world.json"), "w"))
        godot_variant.twin_all(bad_mask_meta, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(bad_mask_meta)
        no_plates = made_land(os.path.join(self.tmp.name, "no_plates"), owned=[(0, 0)], heights=heights, front={})
        json.dump({"borders": {"banks": {}}}, open(os.path.join(no_plates, "surface.json"), "w"))
        godot_variant.twin_all(no_plates, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_plates)
        no_banks = made_land(os.path.join(self.tmp.name, "no_banks"), owned=[(0, 0)], heights=heights, front={})
        game_file.write_file(os.path.join(no_banks, "side_banks.var"),
                             godot_variant.file_bytes({"format": "rows", "version": 1, "head": {}, "defaults": {}, "tables": {}}))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_banks)
        no_fixed = made_land(os.path.join(self.tmp.name, "no_fixed"), owned=[(0, 0)],
                             heights={"rooms": {"5": {"floor": 3}}, "spaces": {}}, front={})
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_fixed)
        no_massifs = made_land(os.path.join(self.tmp.name, "no_massifs"), owned=[(0, 0)], heights=heights, massifs=False)
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            land_input.of_step("6e", no_massifs, people={}, front={})
        no_ledges = made_land(os.path.join(self.tmp.name, "no_ledges"), owned=[(0, 0)], heights=heights, shell=True, ledges=False)
        ws.pack_cached.cache_clear()
        self.assertFalse(land_input.of_step("6e", no_ledges, people={}, front={}).surface.ledges_shipped)
        with self.assertRaises(ws.NoLand):
            land_input.of_step("8", no_ledges, people={}, front={})
        for missing_key in ("mask", "document", "water", "cuts", "faces"):
            folder = made_land(os.path.join(self.tmp.name, "omit_" + missing_key), owned=[(0, 0)], heights=heights)
            meta = json.load(open(os.path.join(folder, "world.json")))
            del meta["surface"][missing_key]
            json.dump(meta, open(os.path.join(folder, "world.json"), "w"))
            godot_variant.twin_all(folder, skip=("side_banks.json",))
            ws.pack_cached.cache_clear()
            with self.assertRaises(ws.NoLand, msg=missing_key):
                ws.WorldSurface.of_folder(folder)
        no_sockets = made_land(os.path.join(self.tmp.name, "no_sockets"), owned=[(0, 0)], heights=heights)
        json.dump({"plates": {}}, open(os.path.join(no_sockets, "surface.json"), "w"))
        godot_variant.twin_all(no_sockets, skip=("side_banks.json",))
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_sockets)
        no_sea_mask = made_land(os.path.join(self.tmp.name, "no_sea_mask"), owned=[(0, 0)], heights=heights, sea_mask=False)
        ws.pack_cached.cache_clear()
        with self.assertRaises(ws.NoLand):
            ws.WorldSurface.of_folder(no_sea_mask)

    def test_no_silent_default_gets_on_declared_land_inputs(self):
        import ast
        root = os.path.dirname(TESTS)

        def is_empty_default(node):
            if isinstance(node, (ast.Dict, ast.List, ast.Tuple)):
                return len(node.keys) == 0 if isinstance(node, ast.Dict) else len(node.elts) == 0
            if isinstance(node, ast.Constant):
                return node.value in (0, 0.0, "", b"", False)
            return False

        def offending(path, only_funcs=None):
            tree = ast.parse(open(path, encoding="utf-8").read(), filename=path)
            scopes = [tree] if only_funcs is None else [
                n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef) and n.name in only_funcs
            ]
            bad = []
            for scope in scopes:
                for node in ast.walk(scope):
                    if not (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "get"):
                        continue
                    if isinstance(node.func.value, ast.Attribute) and node.func.value.attr == "environ":
                        continue
                    if len(node.args) >= 2 and is_empty_default(node.args[1]):
                        bad.append("%s:%d" % (os.path.relpath(path, root), node.lineno))
            return bad

        ws_path = os.path.join(root, "bake", "layout_py", "world_surface.py")
        self.assertEqual(offending(ws_path), [])
        self.assertEqual(offending(os.path.join(root, "bake", "ways", "placed_ways.py"),
                                   {"check_records", "ours", "__init__", "room_ways", "front_of", "recorded"}), [])
        tree = ast.parse(open(ws_path, encoding="utf-8").read(), filename=ws_path)
        guards = []
        used_optional = False
        for node in ast.walk(tree):
            if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "section_optional":
                used_optional = True
            if isinstance(node, ast.Compare) and any(isinstance(op, (ast.In, ast.NotIn)) for op in node.ops):
                if isinstance(node.left, ast.Constant) and node.left.value in ws.REQUIRED_SECTIONS:
                    guards.append("%s:%d(%s)" % (os.path.relpath(ws_path, root), node.lineno, node.left.value))
        self.assertEqual(ws.OPTIONAL_BEFORE_STAGE, frozenset(("ledges",)))
        self.assertTrue(used_optional)
        self.assertEqual(guards, [])


if __name__ == "__main__":
    unittest.main()
