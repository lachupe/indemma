"""The bake's B7 speedups give the same bytes as the code they replaced (docs/tasks/optimize/B7.md): the planes stage's world files kept
in memory between tiles and flushed once (planes_faces.keep_world/flush_world), box_radii kept per size, and the Arda cache's key and
copies (bake/arda_cache.py); the planes tiles side by side (FEAT.107, planes_faces_stage.tiles_side_by_side). The whole bake's proof is bake/baseline.sh check fast|full; these are the small cases."""
import inspect
import json
import os
import random
import shutil
import sys
import tempfile
import unittest
import zlib
from unittest import mock

import numpy as np
from PIL import Image

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ["PYTHONHASHSEED"] = os.environ.get("PYTHONHASHSEED"), "0"
from bake import planes_faces as pf  # noqa: E402
if _seed is None:
    del os.environ["PYTHONHASHSEED"]
else:
    os.environ["PYTHONHASHSEED"] = _seed
from bake import arda, arda_cache, shapefile, warp  # noqa: E402


def a_world(folder):
    """A tiny world folder with the files write_world() reads and writes."""
    from compression import zstd
    fine = np.arange(12, dtype="<f2").reshape(3, 4)
    paint = np.zeros((2, 2, 4), np.uint8)
    meta = {"height_fine": {"file": "height_fine.bin", "width": 4, "height": 3, "codec": "zstd", "bytes": 1},
            "surface": {"paint": {"classes": {"file": "paint_classes.bin", "bytes": 1}}}}
    open(os.path.join(folder, "height_fine.bin"), "wb").write(zstd.compress(fine.tobytes()))
    open(os.path.join(folder, "paint_classes.bin"), "wb").write(zlib.compress(paint.tobytes(), 6))
    open(os.path.join(folder, "water.json"), "w").write(json.dumps({"reaches": [], "rooms": {}}))
    open(os.path.join(folder, "water.bin"), "wb").write(zlib.compress(np.zeros((0, 4), "<i4").tobytes(), 6))
    open(os.path.join(folder, "world.json"), "w").write(json.dumps(meta, indent=1))


def a_context(folder):
    """The planes stage's context over a world folder, nothing kept yet."""
    from bake.planes_context import PlanesContext, WorldKeep
    return PlanesContext(folder, folder, folder, "", WorldKeep(folder))


def write_like_a_tile(pc, step):
    """What write_world() does with the files, in small: read today's, change them, put them back."""
    keep, folder = pc.keep, pc.world
    meta = pf.world_json(keep, "world.json")
    fine = np.frombuffer(pf.world_raw(keep, "height_fine.bin", "zstd"), "<f2").reshape(3, 4).copy()
    paint = np.frombuffer(pf.world_raw(keep, "paint_classes.bin", "zlib"), np.uint8).reshape(2, 2, 4).copy()
    fine += np.float16(step)
    paint[0, 0, 0] = step
    pf._put_raw(keep, folder, "paint_classes.bin", paint.tobytes(), "zlib")
    meta["surface"]["paint"]["classes"]["bytes"] = (meta["surface"]["paint"]["classes"].get("bytes") if keep.data is not None
                                                    else os.path.getsize(os.path.join(folder, "paint_classes.bin")))
    pf._put_raw(keep, folder, "height_fine.bin", fine.tobytes(), "zstd")
    meta["height_fine"]["bytes"] = (meta["height_fine"].get("bytes") if keep.data is not None
                                    else os.path.getsize(os.path.join(folder, "height_fine.bin")))
    pf._put_json(keep, folder, "water.json", {"reaches": [{"id": 1, "level": 0.1 * step}], "rooms": {}})
    pf._put_json(keep, folder, "world.json", meta, indent=1)


class KeptWorld(unittest.TestCase):
    def run_tiles(self, kept):
        folder = tempfile.mkdtemp()
        self.addCleanup(lambda: __import__("shutil").rmtree(folder, ignore_errors=True))
        a_world(folder)
        pc = a_context(folder)
        if kept:
            pc.start_keep()
        for step in (1, 2, 3):
            write_like_a_tile(pc, step)
        if kept:
            pf.flush_world(pc.keep)
        self.assertIsNone(pc.keep.data)
        return {name: open(os.path.join(folder, name), "rb").read() for name in sorted(os.listdir(folder))}

    def test_kept_tiles_leave_the_same_bytes_as_tiles_written_each_time(self):
        self.assertEqual(self.run_tiles(True), self.run_tiles(False))

    def test_load_today_reads_the_kept_files(self):
        folder = tempfile.mkdtemp()
        a_world(folder)
        pc = a_context(folder)
        pc.start_keep()
        write_like_a_tile(pc, 5)
        fine, doc, levels, runs = pf.load_today(pc.keep)
        self.assertEqual(float(fine[0, 0]), 5.0)
        self.assertEqual(doc["reaches"][0]["level"], 0.5)
        pc.keep.stop()
        self.assertEqual(float(pf.load_today(pc.keep)[0][0, 0]), 0.0)    # nothing flushed: the disk as it was


class WindowCommit(unittest.TestCase):
    """BAKE.10: a tile's commit patches only its window. water_verdict.sheet_beds() over a part of the grid that begins on its blocks
    lowers the same points as over the whole grid; a kept write_world() that fails puts the live world back (planes_faces._Undo)."""

    def test_sheet_beds_on_a_part_of_the_grid(self):
        from bake import water_verdict as wv
        rng = np.random.default_rng(3)
        rows, columns = 700, 900
        final = np.zeros((rows, columns), np.int32)
        final[300:420, 520:640] = 1
        final[300:420, 560:640] = 2                       # two reaches side by side, a step between them
        final[330:350, 600:615] = 3                       # a third, under a fall
        doc = {"reaches": [{"id": 1, "level": 10.0}, {"id": 2, "level": 9.0}, {"id": 3, "level": 4.0}],
               "steps": [{"upper": 1, "lower": 2, "drop": 1.0, "lip": [[559, 350]], "foot": [[560, 350]]},
                         {"upper": 2, "lower": 3, "drop": 5.0, "named": True, "lip": [[599, 340]], "foot": [[600, 340], [601, 341]]}]}
        land = np.float16(rng.uniform(2.0, 12.0, (rows, columns)).astype(np.float16)).astype(np.float32)
        whole = land.copy()
        n_whole = wv.sheet_beds(whole, final, doc)
        T, P = wv.TILE, wv.TILE_PAD
        y0, x0 = (300 - P) // T * T, (520 - P) // T * T
        y1, x1 = 420 + P, 640 + P
        part = land.copy()
        n_part = wv.sheet_beds(part[y0:y1, x0:x1], final[y0:y1, x0:x1], doc, origin=(y0, x0))
        self.assertGreater(n_whole, 0)
        self.assertEqual(n_part, n_whole)
        self.assertEqual(part.tobytes(), whole.tobytes())

    def test_live_files_flush_as_files_written_whole(self):
        """A live array patched in place and a live document read but never written (kept, BAKE.10) leave the same bytes as the land
        read, changed and put back whole: flush_world() hashes and sizes the live land; water.json, read only, stays as it was."""
        import hashlib
        import shutil
        def run(kept):
            folder = tempfile.mkdtemp()
            self.addCleanup(lambda: shutil.rmtree(folder, ignore_errors=True))
            a_world(folder)
            os.utime(os.path.join(folder, "water.json"), (1, 1))
            pc = a_context(folder)
            keep = pc.keep
            if kept:
                pc.start_keep()
                meta = pf._live_json(keep, "world.json")
                spec = meta["height_fine"]
                fine = pf._live_array(keep, spec["file"], spec["codec"], "<f2", (spec["height"], spec["width"]))
                self.assertIs(pf.load_today(keep, live=True)[0], fine)
                self.assertIsNot(pf.load_today(keep)[0], fine)                  # not live: a copy a tile may change
                pf._live_json(keep, "water.json")                                  # read, never written
                fine[1, 1:3] = np.float16(7.5)
                keep.codec[spec["file"]] = "zstd"
                keep.written.update((spec["file"], "world.json"))
                pf.flush_world(keep)
            else:
                meta = pf.world_json(keep, "world.json")
                fine = pf.load_today(keep)[0]
                fine[1, 1:3] = np.float16(7.5)
                raw = fine.tobytes()
                pf._put_raw(keep, folder, "height_fine.bin", raw, "zstd")
                meta["height_fine"]["sha256"] = hashlib.sha256(raw).hexdigest()
                meta["height_fine"]["bytes"] = os.path.getsize(os.path.join(folder, "height_fine.bin"))
                pf._put_json(keep, folder, "world.json", meta, indent=1)
            self.assertIsNone(keep.data)
            self.assertEqual(os.stat(os.path.join(folder, "water.json")).st_mtime, 1)
            return {name: open(os.path.join(folder, name), "rb").read() for name in sorted(os.listdir(folder))}
        self.assertEqual(run(True), run(False))

    def test_a_failed_patch_puts_the_live_world_back(self):
        fine = np.arange(64, dtype="<f2").reshape(8, 8)
        classes = np.zeros((2, 2, 4), np.uint8)
        meta = {"height_fine": {"codec": "zstd", "bytes": 3}}
        heights = {"rooms": {"1": {"floor": 1.0, "sides": "FFFF"}}, "fixed": {}}
        doc = {"reaches": [{"id": 1}], "rooms": {"1": 1}, "steps": [{"upper": 1}]}
        before = [fine.tobytes(), classes.tobytes(), json.dumps([meta, heights, doc])]
        undo = pf._Undo({"T000": {"win": (2, 6, 1, 5)}}, fine)
        undo.whole(classes)
        undo.entry(doc, "steps", list)
        undo.entry(doc, "rooms", dict)
        undo.length(doc["reaches"])
        for rid in ("1", "2"):
            undo.entry(heights["rooms"], rid)
            undo.entry(heights["fixed"], rid)
        undo.entry(meta["height_fine"], "codec")
        fine[2:6, 1:5] = 0
        classes[1, 1, 2] = 200
        doc["steps"] = [st for st in doc["steps"] if False] + [{"upper": 2}]
        doc["rooms"]["2"] = 2
        doc["reaches"].append({"id": 2})
        heights["rooms"]["1"]["floor"] = 3.5
        heights["fixed"].setdefault("2", {"kind": "bridge"})["floor"] = 2.0
        meta["height_fine"]["codec"] = "zlib"
        undo.restore()
        self.assertEqual([fine.tobytes(), classes.tobytes(), json.dumps([meta, heights, doc])], before)


class BoxRadii(unittest.TestCase):
    def test_kept_radii_are_the_made_ones(self):
        for hx, hy in ((3.0, 3.0), (7.5, 2.25), (0.5, 9.0), (2.0, 2.0)):
            self.assertEqual(pf.box_radii(hx, hy), pf.box_radii_made(hx, hy))
            self.assertEqual(pf.box_radii(hx, hy), pf.box_radii_made(hx, hy))     # the second from the memo


def a_shapefile(folder, name, shapes):
    """A polyline layer ME-GIS-style: `shapes` is [(TYPE, NAME, [(x, y), ...])]; read_dbf() and read_shp() read it back."""
    import struct
    fields = [("TYPE", 12), ("NAME", 24)]
    head = bytearray(32)
    struct.pack_into("<I", head, 4, len(shapes))
    header_length = 32 + 32 * len(fields) + 1
    record_length = 1 + sum(size for _, size in fields)
    struct.pack_into("<HH", head, 8, header_length, record_length)
    body = bytes(head)
    for field, size in fields:
        descriptor = bytearray(32)
        descriptor[:len(field)] = field.encode()
        descriptor[11] = ord("C")
        descriptor[16] = size
        body += bytes(descriptor)
    body += b"\x0d"
    for kind, label, _ in shapes:
        body += b" " + kind.encode().ljust(12) + label.encode().ljust(24)
    with open(os.path.join(folder, name + ".dbf"), "wb") as handle:
        handle.write(body)
    out = bytearray(100)
    for number, (_, _, points) in enumerate(shapes):
        record = struct.pack("<i4d2i", 3, 0.0, 0.0, 0.0, 0.0, 1, len(points)) + struct.pack("<i", 0)
        record += b"".join(struct.pack("<2d", x, y) for x, y in points)
        out += struct.pack(">II", number + 1, len(record) // 2) + record
    with open(os.path.join(folder, name + ".shp"), "wb") as handle:
        handle.write(bytes(out))


def a_recipe():
    """A recipe with the parts the Arda cache reads: two named places, a river word, a road rule, a coast."""
    return {"box": {"west": 0, "east": 9, "south": 0, "north": 9, "ground_texels_per_room": 2},
            "fit": {"stiffness": {"town": 1.0}, "passes_km": [40], "curve_cell": 2, "curve_cap": 9}, "river_skip": "^Nothing$",
            "named": [{"name": "Bree", "kind": "town", "mume": {"room_name": "Bree"}, "arda": {"at": [1000.0, 2000.0]}}],
            "rivers": {"Anduin": "Anduin"}, "roads": [{"arda": "Great East Road", "areas": ["road"]}], "coast": {"sea": [3]},
            "palette": {"road": "c80a0a"}, "heights": {"texels_per_room": 4, "sea_value": 15, "height_curve": [[0, 0.0], [10, 5.0]]},
            "facts": {"keep": 1}}


def some_rooms():
    room = lambda name, terrain, x, area: {"name": name, "terrain": terrain, "x": x, "y": 0, "z": 0, "area": area, "desc": "x"}
    return {"1": room("Bree", "CITY", 0, "bree"), "2": room("The Anduin", "WATER", 1, "river"), "3": room("Open Sea", "WATER", 2, "sea"),
            "4": room("The Road", "ROAD", 3, "road"), "5": room("A field", "FIELD", 4, "far")}


class ArdaCache(unittest.TestCase):
    def inputs(self, folder):
        dem = os.path.join(folder, "dem.jpg")
        open(dem, "wb").write(b"dem")
        os.makedirs(os.path.join(folder, "gis"), exist_ok=True)
        open(os.path.join(folder, "gis", "Rivers.shp"), "wb").write(b"rivers")
        return dem, os.path.join(folder, "gis")

    def test_the_key_follows_what_make_reads(self):
        with tempfile.TemporaryDirectory() as folder:
            dem, gis = self.inputs(folder)
            rooms, recipe = some_rooms(), a_recipe()
            key = arda_cache.key_of(rooms, recipe, dem, gis)
            self.assertEqual(key, arda_cache.key_of(some_rooms(), a_recipe(), dem, gis))
            # not read: the facts, the heights but the texels

            tuned = dict(recipe, facts={"keep": 2}, heights=dict(recipe["heights"], sea_value=16, height_curve=[[0, 1.0]]))
            self.assertEqual(key, arda_cache.key_of(rooms, tuned, dem, gis))
            # read: where any room stands (the far rivers keep off the rooms' cells), but not its name or its level
            moved = dict(rooms, **{"5": dict(rooms["5"], x=40, y=7, z=-1)})
            self.assertNotEqual(key, arda_cache.key_of(moved, recipe, dem, gis))
            renamed = dict(rooms, **{"5": dict(rooms["5"], name="Other", z=-1)})
            self.assertEqual(key, arda_cache.key_of(renamed, recipe, dem, gis))
            # read: a named place's, a river room's, a road room's, a room of the coast's cell; the texels; the box; the fit
            for room_id in ("1", "2", "3", "4"):
                self.assertNotEqual(key, arda_cache.key_of(dict(rooms, **{room_id: dict(rooms[room_id], x=20)}), recipe, dem, gis), room_id)
            self.assertNotEqual(key, arda_cache.key_of(rooms, dict(recipe, heights=dict(recipe["heights"], texels_per_room=5)), dem, gis))
            self.assertNotEqual(key, arda_cache.key_of(rooms, dict(recipe, box=dict(recipe["box"], west=1)), dem, gis))
            self.assertNotEqual(key, arda_cache.key_of(rooms, dict(recipe, fit=dict(recipe["fit"], passes_km=[25])), dem, gis))
            self.assertNotEqual(key, arda_cache.key_of(rooms, recipe, dem, gis, margin=25))
            # the pictures read the files and the palette, no room: a moved named place keeps their key, a new palette makes new ones
            pictures = arda_cache.key_pictures(recipe, dem, gis)
            self.assertEqual(pictures, arda_cache.key_pictures(recipe, dem, gis))
            self.assertNotEqual(pictures, arda_cache.key_pictures(dict(recipe, palette={"road": "000000"}), dem, gis))
            open(os.path.join(gis, "Rivers.shp"), "wb").write(b"other rivers")
            self.assertNotEqual(pictures, arda_cache.key_pictures(recipe, dem, gis))
            self.assertNotEqual(key, arda_cache.key_of(rooms, recipe, dem, gis))

    def test_a_hit_hands_a_fresh_copy_back_and_a_moved_room_keeps_the_pictures(self):
        made = {"masks": [np.zeros(3)], "grid": [1.0, 2.0]}
        calls = []

        def make_pictures(*_args):
            calls.append("pictures")
            return {"dem": 1}

        def make(*_args):
            calls.append("warp")
            return dict(made)
        with tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"MUME_CACHE": folder}), \
                mock.patch.object(arda_cache, "make", make), mock.patch.object(arda_cache, "make_pictures", make_pictures), \
                mock.patch.object(arda_cache, "key_pictures", lambda *a: "p" * 64):
            keys = iter(["a" * 64, "a" * 64, "a" * 64, "b" * 64])
            with mock.patch.object(arda_cache, "key_of", lambda *a: next(keys)):
                arda_cache._MEMORY.clear()
                first, source = arda_cache.prepared({}, {}, "", "", 24)
                self.assertEqual(source, "made")
                first["masks"][0][0] = 5.0                  # a caller paints its copy
                second, source = arda_cache.prepared({}, {}, "", "", 24)
                self.assertEqual(source, "memory")
                self.assertEqual(second["masks"][0][0], 0.0)
                arda_cache._MEMORY.clear()
                third, source = arda_cache.prepared({}, {}, "", "", 24)
                self.assertEqual(source, "disk")
                self.assertEqual(third["grid"], [1.0, 2.0])
                arda_cache._MEMORY.clear()
                fourth, source = arda_cache.prepared({}, {}, "", "", 24)          # another warp over the same pictures
                self.assertEqual(source, "made")
            self.assertEqual(calls, ["pictures", "warp", "warp"])

    def test_the_fit_shuffles_on_a_local_random(self):
        curve = list(range(40))
        old = list(curve)
        random.seed(7)
        random.shuffle(old)
        new = list(curve)
        random.Random(7).shuffle(new)
        self.assertEqual(new, old)                      # the same permutation as the global seed gave
        self.assertNotIn("random.seed", inspect.getsource(warp))
        self.assertNotIn("getstate", inspect.getsource(arda_cache))


class ShapefilesOnce(unittest.TestCase):
    def test_a_layer_is_parsed_once_per_process_and_version(self):
        with tempfile.TemporaryDirectory() as folder:
            a_shapefile(folder, "Rivers", [("River", "Anduin", [(0.0, 0.0), (5.0, 5.0)]), ("Stream", "Brook", [(1.0, 1.0), (2.0, 3.0), (3.0, 3.0)])])
            shapefile.layer.cache_clear()
            first = shapefile.layer(folder, "Rivers")
            self.assertEqual([row["NAME"] for row, _ in first], ["Anduin", "Brook"])
            self.assertEqual(first[1][1], [[(1.0, 1.0), (2.0, 3.0), (3.0, 3.0)]])
            for prefix in ("A", "B", "Anduin", "Z"):
                warp.named_lines(folder, "Rivers", prefix)
            self.assertEqual(shapefile.layer.cache_info().misses, 1)
            a_shapefile(folder, "Rivers", [("River", "Isen", [(0.0, 0.0), (9.0, 9.0)])])
            os.utime(os.path.join(folder, "Rivers.dbf"), (1, 1))
            self.assertEqual([row["NAME"] for row, _ in shapefile.layer(folder, "Rivers")], ["Isen"])
            self.assertEqual(shapefile.layer.cache_info().misses, 2)


class OneRasterise(unittest.TestCase):
    SIZE = 200

    def pictures(self, road):
        with open(os.path.join(ROOT, "data", "world", "bake.json")) as handle:
            palette = dict(json.load(handle)["palette"], road=road)
        dem = Image.new("L", (self.SIZE, self.SIZE), 100)
        return dem, arda.rasterise(dem, self.gis, self.SIZE), palette

    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.gis = self.folder.name
        a_shapefile(self.gis, "Roads", [("PRIMARY", "Great East Road", [(100000.0, 1900000.0), (900000.0, 1500000.0)]),
                                        ("TERTIARY", "Lane", [(100000.0, 1800000.0), (900000.0, 1800000.0)]),
                                        ("SECONDARY", "Old Road", [(200000.0, 1100000.0), (700000.0, 1200000.0)])])
        a_shapefile(self.gis, "Rivers", [("River", "Anduin", [(500000.0, 1900000.0), (500000.0, 1000000.0)])])
        for name in ("Forests", "Wetlands02", "Lakes"):
            a_shapefile(self.gis, name, [("x", name, [(1000000.0, 1000000.0), (1500000.0, 1000000.0), (1500000.0, 1500000.0), (1000000.0, 1500000.0)])])

    def test_the_ground_draws_the_roads_the_mask_says(self):
        dem, rasters, palette = self.pictures("c80a0a")
        _, _, _, roads = arda.arda_classes(rasters)
        self.assertIs(roads, rasters["roads"])
        self.assertGreater(sum(1 for v in roads.getdata() if v), 100)
        other = arda.arda_pictures(dem, rasters, dict(palette, road="0ac8c8"), self.SIZE)
        ground = arda.arda_pictures(dem, rasters, palette, self.SIZE)
        differs = [a != b for a, b in zip(ground.getdata(), other.getdata())]
        self.assertEqual(differs, [v == 255 for v in roads.getdata()])     # exactly the road pixels take the road colour
        pixels = roads.load()                                              # the tertiary lane (y 1.8e6) is no road, the primary is 2 wide
        self.assertEqual([pixels[x, int((arda.DEM_TOP - 1800000.0) / (arda.DEM_EXTENT / self.SIZE))] for x in (60, 90)], [0, 0])
        self.assertEqual(arda.road_width({"TYPE": "PRIMARY"}), 2)
        self.assertEqual(arda.road_width({"TYPE": "TERTIARY"}), 0)

    def test_the_classes_are_what_the_rivers_and_lakes_leave(self):
        _, rasters, _ = self.pictures("c80a0a")
        forest, marsh, water, _ = arda.arda_classes(rasters)
        values = set(water.getdata())
        self.assertEqual(values, {0, 255})                        # lakes 255, no sea; the rivers are drawn on the box's grid (arda_rivers.py)
        self.assertEqual(set(forest.getdata()), {0, 255})
        self.assertEqual(rasters["lakes"].tobytes(), forest.tobytes())    # the same polygon, the sea's pixels taken out


class HeightsOfIsLiftOf(unittest.TestCase):
    def curve_recipe(self):
        with open(os.path.join(ROOT, "data", "world", "bake.json")) as handle:
            return {"heights": json.load(handle)["heights"]}

    def test_the_same_doubles_texel_by_texel(self):
        recipe = self.curve_recipe()
        curve, sea = recipe["heights"]["height_curve"], recipe["heights"]["sea_value"]
        rng = np.random.default_rng(5)
        values = rng.uniform(0.0, 255.0, (40, 60)).astype(np.float32)
        values[0, :4] = (0.0, float(sea), curve[0][0] + sea, curve[-1][0] + sea)
        level = Image.fromarray(values, "F")
        heights = arda.heights_of(level, recipe)
        self.assertEqual(heights.shape, (40, 60))
        pixels = level.load()
        expected = [arda.lift_of(max(0.0, pixels[i, j] - sea), curve) for j in range(40) for i in range(60)]
        self.assertEqual(heights.ravel().tolist(), expected)
        self.assertEqual(expected[3], arda.lift_of(curve[-1][0], curve))

    def test_relief_read_reads_the_level_the_bake_does(self):
        import relief_read
        import world_bake
        recipe = dict(a_recipe(), heights=self.curve_recipe()["heights"], sources={"dem": {"path": "dem.jpg"}, "gis": {"path": "gis"}})
        level = Image.fromarray(np.random.default_rng(2).uniform(0.0, 255.0, (8, 6)).astype(np.float32), "F")
        calls = []

        def prepared(cells, fitted, dem, gis, margin):
            calls.append((cells, fitted, dem, gis, margin))
            return {"level": level}, "made"
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(arda_cache, "prepared", prepared), \
                mock.patch.object(world_bake, "read_map", lambda path: some_rooms()), \
                mock.patch.object(world_bake, "client_spaces", lambda *a: ({}, {"1": (3, 4, 0)}, {})), \
                mock.patch.object(world_bake, "read_hand_summits", lambda: []):
            path = os.path.join(folder, "bake.json")
            with open(path, "w") as handle:
                json.dump(recipe, handle)
            grid, box, texels = relief_read.bake_heightmap("map.xml", "/arda", None, path)
        self.assertEqual(calls[0][2:], ("/arda/dem.jpg", "/arda/gis", 24))
        self.assertEqual(texels, recipe["heights"]["texels_per_room"])
        pixels, sea, curve = level.load(), recipe["heights"]["sea_value"], recipe["heights"]["height_curve"]
        bake = np.array([arda.lift_of(max(0.0, pixels[i, j] - sea), curve) for j in range(8) for i in range(6)], np.float32).reshape(8, 6)
        self.assertTrue(np.array_equal(grid, bake))
        self.assertEqual(grid.dtype, np.float32)


class PlanesTilesCoverTheBlock(unittest.TestCase):
    """FIX.316 PS-2: planes_faces_stage.tiles_of() puts every room of the block in exactly one tile, the block's cells inclusive on every
    side, also when the span is a multiple of the tile size (its east column and south row were in no tile)."""

    def test_every_room_in_one_tile(self):
        import planes_faces_stage as pfs
        for block, size in (((0, 35, 0, 35), 35), ((400, 505, -180, -20), 35), ((0, 200, -120, 0), 35), ((3, 10, -7, 7), 7)):
            X0, X1, Y0, Y1 = block
            centres = [(x, y) for x in range(X0, X1 + 1) for y in range(Y0, Y1 + 1)]
            tiles = pfs.tiles_of({"specs": [{"rect": [x - 0.5, y - 0.5, 1, 1]} for x, y in centres]}, block, size)
            self.assertEqual(sum(n for _cells, n in tiles), len(centres), "block %s: every room once" % (block,))
            for (x0, x1, y0, y1), _n in tiles:
                self.assertTrue(X0 <= x0 <= x1 <= X1 and Y0 <= y0 <= y1 <= Y1, "block %s: a tile inside it" % (block,))


class TilesSideBySide(unittest.TestCase):
    """The tiles in several processes commit the same world as the loop: each tile solved on what the tiles before it within reach left."""

    def run_tiles(self, jobs):
        import planes_faces_stage as pfs
        tiles = pfs.tiles_of({"specs": [{"rect": [x, y, 1, 1]} for x in range(0, 200, 7) for y in range(-120, 0, 9)]}, (0, 200, -120, 0), 35)
        world = {}                                  # tile -> what its solve read and made
        order = []

        def seen(k):
            # what the tile reads: the tiles near it already written (a fake region solve)
            x0, x1, y0, y1 = tiles[k][0]
            return sorted((j, v) for j, v in world.items() if tiles[j][0][0] < x1 + 20 and tiles[j][0][1] > x0 - 20
                          and tiles[j][0][2] < y1 + 20 and tiles[j][0][3] > y0 - 20)

        def solve(k):
            return ("failed", "tile %d failed" % k, "", None) if k == 5 else ("solved", None, {"made": hash(str(seen(k)))}, None)

        def commit(k, outcome, _t, solved=None):
            # the tile's own seconds, from its process, apart from its wait for the tiles before it (BAKE.10)
            assert jobs == 1 or isinstance(solved, float), solved
            order.append(k)
            if outcome[0] == "solved":
                world[k] = outcome[2]["made"]
        if jobs == 1:
            for k in range(len(tiles)):
                commit(k, solve(k), 0)
        else:
            pfs.tiles_side_by_side(tiles, jobs, solve, commit, 10)
        return tiles, order, world

    def test_same_world_as_the_loop(self):
        import planes_faces_stage as pfs
        tiles, order, world = self.run_tiles(1)
        self.assertGreater(len(tiles), 12)
        for jobs in (2, 5):
            _tiles, order_n, world_n = self.run_tiles(jobs)
            self.assertEqual(sorted(order_n), list(range(len(tiles))))
            self.assertEqual(world_n, world)
            # every tile committed after the tiles near it that come before it (BAKE.10b: the others in any order)
            at = {k: n for n, k in enumerate(order_n)}
            for k in range(len(tiles)):
                for j in range(k):
                    a, b = tiles[j][0], tiles[k][0]
                    if max(a[0] - b[1], b[0] - a[1]) - 1 < 20 and max(a[2] - b[3], b[2] - a[3]) - 1 < 20:
                        self.assertLess(at[j], at[k], (j, k))
        self.assertTrue(pfs)

    def test_a_lost_process_stops_the_stage(self):
        import planes_faces_stage as pfs
        tiles = [((x, x + 34, -34, 0), 1) for x in range(0, 140, 35)]
        with self.assertRaises(RuntimeError):
            pfs.tiles_side_by_side(tiles, 2, lambda k: os._exit(3) if k == 2 else ("solved", None, {}, None), lambda *a: None, 10)


class OutOfOrderCommit(unittest.TestCase):
    """BAKE.10b's rule: tiles that commit out of tile order (once the tiles near them before them are committed), the reaches' ids,
    the steps and the dicts' keys put back by bake/tile_order.CommitOrder, leave the world the commits in tile order leave."""

    COLS = 6

    def tiles(self):
        # two rows of tiles 35 cells wide: a tile's neighbours (within 2 * reach = 20 cells) are the tiles beside it only
        return [((c * 35, c * 35 + 34, -35 * r - 34, -35 * r), 1) for r in range(2) for c in range(self.COLS)]

    def world(self):
        return {"water": {"reaches": [{"id": 1, "level": 0.5}], "steps": [{"upper": 1, "lower": 1, "lip": [], "foot": []}],
                          "rooms": {"r0": 1}},
                "fixed": {"old": {"kind": "bridge"}}, "seen": {}, "land": [0.0] * 2 * self.COLS, "runs": [[0, 0, 1, 1]]}

    def solve(self, w, k, tiles):
        """A fake region solve: it reads only the tiles near it (their land and their rooms' water levels, by reach id)."""
        import time
        if k % self.COLS in (2, 3) and k < self.COLS:
            time.sleep(0.4)                     # slow tiles in the first row: the second row's west tiles commit before them
        x0 = tiles[k][0][0]
        near = [(j, v) for j, v in enumerate(w["land"]) if abs(tiles[j][0][0] - x0) <= 35 and abs(tiles[j][0][2] - tiles[k][0][2]) <= 35]
        levels = {q: w["water"]["reaches"][i - 1]["level"] for q, i in w["water"]["rooms"].items()}
        read = round(sum(v for _k, v in near) + sum(levels.get("t%d_%d" % (j, 0), 0.0) for j in range(len(tiles))
                                                    if abs(tiles[j][0][0] - x0) <= 35 and tiles[j][0][2] == tiles[k][0][2]), 6)
        return ("solved", None, {"read": read, "reaches": 1 + k % 3}, None)

    def commit(self, w, k, res, tiles):
        """What write_world() does that the order of the commits moves: reaches appended (ids len + 1, ...), their steps, the
        water rooms, the runs; new keys into dicts; and the land in the tile's own window."""
        doc = w["water"]
        base = len(doc["reaches"])
        for n in range(res["reaches"]):
            doc["reaches"].append({"id": base + n + 1, "level": round(res["read"] + n + k, 6), "rooms": ["t%d_%d" % (k, n)]})
            doc["rooms"]["t%d_%d" % (k, n)] = base + n + 1
            w["runs"].append([10 + k, n, 1, base + n + 1])
        if res["reaches"] > 1:
            doc["steps"].append({"upper": base + 1, "lower": base + 2, "lip": [[k, 0]], "foot": [[k, 1]]})
        if k % 2:
            w["fixed"].setdefault("b%d" % k, {"kind": "bridge"})["floor"] = res["read"]
        # (a key two tiles write is a room of both windows: the tiles are neighbours, here the next one in the row)
        w["seen"].update({"s%d" % k: k, "s%d" % (k + 1): k} if (k + 1) % self.COLS else {"s%d" % k: k})
        w["land"][k] = res["read"] + 1          # (the land: a raster, its points the tile's own window)
        w["runs"].sort()

    def run_world(self, jobs):
        import numpy as np
        import planes_faces_stage as pfs
        from bake.tile_order import CommitOrder
        tiles = self.tiles()
        w = self.world()
        seq = []
        order = CommitOrder(lambda: w["water"], {"rooms": lambda: w["water"]["rooms"], "fixed": lambda: w["fixed"],
                                                 "seen": lambda: w["seen"]})

        def commit(k, outcome, _t, _solved=None):
            seq.append(k)
            order.before(k)
            self.commit(w, k, outcome[2], tiles)
            order.after(k)
        if jobs == 1:
            for k in range(len(tiles)):
                commit(k, self.solve(w, k, tiles), 0)
        else:
            pfs.tiles_side_by_side(tiles, jobs, lambda k: self.solve(w, k, tiles), commit, 10)
        runs, _moved = order.finish(np.array(w["runs"], np.int64))
        w["runs"] = sorted(runs.tolist())
        return seq, w

    def test_out_of_order_commits_renumbered_are_the_loops(self):
        import json
        seq1, w1 = self.run_world(1)
        seqn, wn = self.run_world(6)
        self.assertEqual(seq1, list(range(len(seq1))))
        self.assertNotEqual(seqn, sorted(seqn), "the slow tiles should have let others commit first")
        # the same documents, to the order of the lists and of the dicts' keys (json.dumps without sort_keys)
        self.assertEqual(json.dumps(wn), json.dumps(w1))

    def test_in_order_leaves_nothing_to_do(self):
        from bake.tile_order import CommitOrder
        doc = {"reaches": [], "steps": [], "rooms": {}}
        order = CommitOrder(lambda: doc, {})
        for k in range(3):
            order.before(k)
            doc["reaches"].append({"id": len(doc["reaches"]) + 1})
            order.after(k)
        self.assertEqual(order.finish(None), (None, False))


class Noise(unittest.TestCase):
    """FEAT.107: value_noise() in uint32 gives the floats of _lattice() on int64; the mountains' noises made once (mountain.noises()) are
    the ones build() made each time."""

    @staticmethod
    def int64_noise(px, py):
        from bake.noise import _lattice
        fx, fy = np.floor(px), np.floor(py)
        i, j = fx.astype(np.int64), fy.astype(np.int64)
        tx, ty = px - fx, py - fy
        tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
        a, b = _lattice(i, j), _lattice(i + 1, j)
        c, d = _lattice(i, j + 1), _lattice(i + 1, j + 1)
        top = a + (b - a) * tx
        return top + ((c + (d - c) * tx) - top) * ty

    def test_the_same_floats(self):
        from bake.noise import value_noise
        rng = np.random.default_rng(7)
        for scale in (1.0, 300.0, 1e5, 3e6):
            x, y = rng.uniform(-scale, scale, 20000), rng.uniform(-scale, scale, 20000)
            for px, py in ((x, y), (x[None, :200], y[:150, None]), (np.round(x), y), (x.astype(np.float32), y)):
                self.assertEqual(value_noise(px, py).tobytes(), self.int64_noise(px, py).tobytes())
        for v in (3.7, -2.2, 0.0, 1e5 + 0.5):
            self.assertEqual(np.asarray(value_noise(v, v + 2)).tobytes(), np.asarray(self.int64_noise(v, v + 2)).tobytes())

    def test_mountain_noises_kept(self):
        from bake import mountain as m
        box = {"west": -3, "east": 40, "south": -30, "north": 2}
        made = m.noises(box, 37, 53, 11, 17)
        xm, zm = m._units(box, 37, 53, m.MID, 11, 17)
        wx, wz = m.warp(xm, zm)
        self.assertEqual(made["ridged"].tobytes(), m.ridged(xm + wx, zm + wz).tobytes())
        self.assertEqual(made["crags"].tobytes(), m.crags(xm, zm).tobytes())
        self.assertEqual(made["spires"].tobytes(), m.spires(xm, zm).tobytes())
        self.assertIs(m.noises(dict(box), 37, 53, 11, 17), made)
        with self.assertRaises(ValueError):
            made["crags"][0, 0] = 1.0                   # kept read only: no pass changes what the next reads


class SurfaceResume(unittest.TestCase):
    """FEAT.107: surface_bake.build() with --surface-resume: stage 1 (no ledges) keeps the state before the notch, stage 2 (the ledges)
    reads it back and makes the same surface as a build of stage 2's inputs from the start; other inputs miss the key."""

    @staticmethod
    def inputs(ledges, land=32.0):
        from bake import surface_bake as sb

        def room(i, x, y, terrain, f, exits=()):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF", "name": "room"}
        box = {"west": 0, "east": 15, "south": 0, "north": 9}
        rooms = [room("1", 4, 5, "MOUNTAINS", 30.0, [("east", ["2"], [])]), room("2", 5, 5, "MOUNTAINS", 36.0, [("west", ["1"], [])]),
                 room("3", 6, 5, "FIELD", 31.0), room("4", 4, 4, "FIELD", 29.0), room("5", 9, 6, "WATER", 25.0)]
        made = sb.synthetic(box, rooms, land=land)
        made["ledges"] = ledges
        return made

    def test_the_key_does_not_hold_the_worker_count(self):
        import inspect
        from bake import surface_resume
        self.assertNotIn("workers", inspect.signature(surface_resume.key_of).parameters)
        inputs = self.inputs([])
        self.assertEqual(surface_resume.key_of(inputs, "quick", None), surface_resume.key_of(dict(inputs), "quick", None))
        self.assertNotEqual(surface_resume.key_of(inputs, "quick", None), surface_resume.key_of(inputs, "release", None))

    def test_a_reordered_restore_gives_the_same_key(self):
        """FIX.341: the miniatures came in `spaces` order, which a snapshot restore changes; an equal dict in another order missed."""
        from bake import surface_resume
        spaces = {"7": {"rooms": ["30", "10"]}, "2": {"rooms": ["20", "5"]}}
        restored = {"2": {"rooms": ["5", "20"]}, "7": {"rooms": ["10", "30"]}}
        self.assertEqual(surface_resume.miniatures_of(spaces), {"5": "2", "10": "7", "20": "2", "30": "7"})
        first, second = self.inputs([]), self.inputs([])
        first["miniatures"], second["miniatures"] = surface_resume.miniatures_of(spaces), surface_resume.miniatures_of(restored)
        self.assertEqual(surface_resume.key_of(first, "release", None), surface_resume.key_of(second, "release", None))
        self.assertEqual(surface_resume.parts_of(first, "release", None), surface_resume.parts_of(second, "release", None))

    def test_a_miss_names_the_parts(self):
        import tempfile
        from bake import surface_resume
        inputs = self.inputs([])
        parts = surface_resume.parts_of(inputs, "quick", None)
        said = []
        with tempfile.TemporaryDirectory() as folder:
            surface_resume.save(folder, surface_resume.key_of_parts(parts), {"x": 1}, parts)
            other = dict(inputs, sea_level=-123.0)
            moved = surface_resume.parts_of(other, "quick", None)
            self.assertIsNone(surface_resume.load(folder, surface_resume.key_of_parts(moved), moved, said.append))
        self.assertTrue(said and "sea_level" in said[0], said)

    def test_stage_two_read_back(self):
        import pickle
        from bake import surface_bake as sb
        quiet = lambda m: None
        ledges = [{"course": [[72.0, 30.0, -82.0], [74.0, 31.0, -84.0], [77.0, 32.5, -84.0], [80.0, 34.0, -84.0], [82.0, 36.0, -86.0]]}]
        whole = pickle.dumps(sb.build(self.inputs(ledges), "quick", 2, quiet)["fine"])
        with tempfile.TemporaryDirectory() as folder:
            said = []
            first = sb.build(self.inputs([]), "quick", 2, said.append, resume=folder)
            self.assertTrue(any("kept for stage 2" in m for m in said))
            self.assertNotEqual(pickle.dumps(first["fine"]), whole)          # the notch cuts: the ledges count after the state
            said.clear()
            again = sb.build(self.inputs(ledges), "quick", 2, said.append, resume=folder)
            self.assertTrue(any("read back" in m for m in said))
            self.assertEqual(pickle.dumps(again["fine"]), whole)
            said.clear()
            sb.build(self.inputs(ledges, land=33.0), "quick", 2, said.append, resume=folder)
            self.assertFalse(any("read back" in m for m in said))


class SurfaceWorkers(unittest.TestCase):
    """BAKE.9: the surface's bytes do not depend on the number of processes (ctx.pmap chunks differently for each n): 700 rooms over
    80 x 60 cells, quick and release, one process and four."""

    @staticmethod
    def inputs():
        import random
        from bake import surface_bake as sb
        rnd = random.Random(3)
        box = {"west": 0, "east": 80, "south": 0, "north": 60}
        seen, rooms = set(), []
        for i in range(1, 700):
            x, y = rnd.randrange(0, 80), rnd.randrange(0, 60)
            terrain, f = rnd.choice(["MOUNTAINS", "FIELD", "HILLS", "WATER", "FOREST"]), 20 + rnd.random() * 40
            if (x, y) not in seen:
                seen.add((x, y))
                rooms.append({"id": str(i), "x": x, "y": y, "terrain": terrain, "f": f, "exits": [], "sides": "FFFF", "name": "room"})
        made = sb.synthetic(box, rooms, land=32.0)
        made["ledges"] = []
        return made

    def test_one_process_and_four_leave_the_same_bytes(self):
        import pickle
        from bake import surface_bake as sb
        for mode in ("quick", "release"):
            made = {}
            for workers in (1, 4):
                built = sb.build(self.inputs(), mode, workers, lambda m: None)
                made[workers] = pickle.dumps({k: built[k] for k in ("fine", "cuts", "rock", "owned")})
            self.assertEqual(made[1], made[4], mode)


class StampResume(unittest.TestCase):
    """BAKE.4: fine_stage() with --surface-resume hands the surface the same whether the stamp is made (a miss) or read back (a hit):
    the same `solved` (the rooms of the sea's water, the mountains' field, ...), the same arguments and the same return, for every key
    the later stages read; fine_stamp() reads only STAMP_READS of `solved` and never writes it; a set's order is no part of the key;
    the mountains' field is its own cached step."""

    @staticmethod
    def inputs():
        box = {"west": 0, "east": 15, "south": 0, "north": 9}
        texels = 2
        width, rows = (box["east"] - box["west"] + 1) * texels, (box["north"] - box["south"] + 1) * texels

        def room(x, y, terrain, exits=()):
            return {"x": x, "y": y, "z": 0, "terrain": terrain, "name": "room", "desc": "", "exits": list(exits), "area": "Misty Mountains"}
        rooms = {"1": room(4, 5, "MOUNTAINS", [("east", ["2"], [])]), "2": room(5, 5, "MOUNTAINS", [("west", ["1"], []), ("east", ["3"], [])]),
                 "3": room(6, 5, "FIELD", [("west", ["2"], [])]), "4": room(4, 4, "FIELD"), "5": room(9, 6, "WATER"), "6": room(10, 6, "WATER"),
                 "7": room(12, 2, "FIELD")}
        yy, xx = np.mgrid[0:rows, 0:width]
        surface = (20.0 + 15.0 * np.exp(-((xx - 10) ** 2 + (yy - 8) ** 2) / 30.0)).astype(np.float32).reshape(-1)
        water = np.zeros((rows, width), np.float32)
        water[6:10, 18:22] = 1.0
        solved = {"hand": True, "mode": "quick", "workers": 1, "resume": None, "land_extras": {"lakes": []}, "sea_rooms": ["5"], "sea_level": 20.0,
                  "statements": os.devnull, "statement_edges": [], "unions": [], "steps": [], "entrances": [], "falls": [], "ledges": [], "land_rooms": {}}
        return [rooms, {i: 25.0 for i in rooms}, {}, surface, water, {"7"}, {}, box, texels, width, rows, 1.0, None, None], solved

    @staticmethod
    def reordered(members):
        """A set of `members` that iterates otherwise than set(members) (as one read back from a pickle may)."""
        junk = ["junk%d" % i for i in range(512)]
        made = set(junk)
        made.update(sorted(members, reverse=True))
        made.difference_update(junk)
        return made

    def run_stage(self, folder, in_spaces=None):
        from bake import fine_stage as fs
        from bake import surface_resume
        args, solved = self.inputs()
        if in_spaces is not None:
            args[5] = in_spaces
        solved["resume"] = folder
        handed, said = [], []
        stub = lambda solved_, *rest: handed.append(surface_resume._pickled([dict(solved_), list(rest)])) or {"fine": rest[-2]}
        with mock.patch.object(fs, "surface_stage", stub), mock.patch("bake.common.log", said.append), \
                mock.patch.dict(os.environ, {"MUME_BAKE_MOUNTAIN_CACHE": "off"}):
            out = fs.fine_stage(*args, solved)
        return handed, surface_resume._pickled([solved, list(out)]), said

    def test_a_hit_hands_the_surface_what_a_miss_does(self):
        with tempfile.TemporaryDirectory() as folder:
            missed, after_miss, said = self.run_stage(folder)
            self.assertFalse(any("read back" in m for m in said))
            hit, after_hit, said = self.run_stage(folder)
            self.assertTrue(any("rooms stamped and the mountains' field read back" in m for m in said))
            self.assertEqual(len(hit), 1)
            self.assertEqual(hit, missed)                  # surface_stage() called with the same solved and arguments
            self.assertEqual(after_hit, after_miss)        # solved after the stage and its return
        args, solved = self.inputs()
        from bake import fine_stage as fs
        with mock.patch.object(fs, "surface_stage", lambda solved_, *rest: {"fine": rest[-2]}), mock.patch("bake.common.log", lambda m: None), \
                mock.patch.dict(os.environ, {"MUME_BAKE_MOUNTAIN_CACHE": "off"}):
            fs.fine_stage(*args, solved)
        self.assertEqual(solved.get("sea_water"), ["5"])   # the case tested is one with sea water to lose

    def test_a_set_read_back_otherwise_ordered_still_hits(self):
        members = {"7"} | {"x%d" % i for i in range(40)}
        again = self.reordered(members)
        self.assertEqual(again, members)
        self.assertNotEqual(list(again), list(set(members)))
        with tempfile.TemporaryDirectory() as folder:
            missed, _, _ = self.run_stage(folder, set(members))
            hit, _, said = self.run_stage(folder, again)
            self.assertTrue(any("read back" in m for m in said))
            self.assertEqual(hit, missed)
            _, _, said = self.run_stage(folder, members | {"4"})
            self.assertTrue(any("value in_spaces" in m for m in said), said)     # a miss names the part that changed

    def test_fine_stamp_reads_only_its_keys_and_writes_none(self):
        from bake import fine_stage as fs
        args, plain = self.inputs()
        read = set()

        class Recording(dict):
            def get(self, key, default=None):
                read.add(key)
                return dict.get(self, key, default)

            def __getitem__(self, key):
                read.add(key)
                return dict.__getitem__(self, key)

            def __contains__(self, key):
                read.add(key)
                return dict.__contains__(self, key)
        solved = Recording(plain)
        before = dict(solved)
        with mock.patch("bake.common.log", lambda m: None), mock.patch.dict(os.environ, {"MUME_BAKE_MOUNTAIN_CACHE": "off"}):
            state = fs.fine_stamp(*args, solved)
        self.assertEqual(dict(solved), before)
        self.assertLessEqual(read, set(fs.STAMP_READS))
        self.assertEqual(sorted(state["solved"]), ["mountain", "sea_water", "water_held"])

    def test_the_mountains_field_cached(self):
        import pickle
        from bake import mountain
        box = {"west": 0, "east": 15, "south": 0, "north": 9}
        yy, xx = np.mgrid[0:20, 0:32]
        coarse = (20.0 + 15.0 * np.exp(-((xx - 10) ** 2 + (yy - 8) ** 2) / 30.0)).astype(np.float32)
        rooms = [((3.5, 4.5, 1.0, 1.0), "MOUNTAINS", 30.0), ((4.5, 4.5, 1.0, 1.0), "MOUNTAINS", 31.0), ((5.5, 4.5, 1.0, 1.0), "FIELD", 28.0)]
        walks = [((4.0, 5.0), (5.0, 5.0))]
        made, report = mountain.MountainField.build(box, coarse, None, rooms, 2, say=lambda m: None, walks=walks)
        with tempfile.TemporaryDirectory() as folder:
            said = []
            first = mountain.cached_build(box, coarse, None, rooms, 2, say=said.append, walks=walks, folder=folder)
            self.assertTrue(any("field kept" in m for m in said))
            said.clear()
            again = mountain.cached_build(box, coarse, None, rooms, 2, say=said.append, walks=walks, folder=folder)
            self.assertTrue(any("field read back" in m for m in said))
            for field, rep in (first, again):
                self.assertEqual(pickle.dumps(field.state()), pickle.dumps(made.state()))
                self.assertEqual(set(rep), set(report))
            self.assertEqual(pickle.dumps(again[1]), pickle.dumps(first[1]))
            said.clear()
            mountain.cached_build(box, coarse + 1.0, None, rooms, 2, say=said.append, walks=walks, folder=folder)
            self.assertTrue(any("value coarse" in m and "value rooms" not in m for m in said), said)


class StorySweeps(unittest.TestCase):
    """FEAT.107: story_solve()'s sweeps in C (bake/story_sweeps.c) give the Python loop's heights and report, bit for bit, on made-up
    solves with unions, held rooms, caps, free rooms, step limits and a pass limit that stops a round half way."""

    @staticmethod
    def problem(seed):
        rng = random.Random(seed)
        rooms = [str(k) for k in rng.sample(range(1, 4000), 300)]
        base = {r: rng.uniform(-20.0, 60.0) for r in rooms}
        springs = [(a, b, rng.choice((0.5, 1.0, 2.0))) for a, b in (rng.sample(rooms, 2) for _ in range(700))]
        inequalities = [(u, l, rng.uniform(-3.0, 9.0)) for u, l in (rng.sample(rooms, 2) for _ in range(160))]
        inequalities += [(u, l, -rng.uniform(1.0, 4.0), 0.3) for u, l in (rng.sample(rooms, 2) for _ in range(40))]
        unions = [rng.sample(rooms, rng.randint(2, 5)) for _ in range(6)]
        held = set(rng.sample(rooms, 12))
        shifts = {r: rng.uniform(-1.0, 1.0) for r in rng.sample(rooms, 40)}
        free = set(rng.sample(rooms, 10))
        return base, springs, held, inequalities, unions, shifts, free

    def test_the_same_solve(self):
        import pickle
        from bake import native, story
        if shutil.which(os.environ.get("CC") or "cc") is None and shutil.which("gcc") is None:
            self.skipTest("no C compiler: the bake runs the Python loop")
        # a compiler exists: a kernel that does not build is a failure (BAKE.22), with the compiler's own words
        from bake.native_cache import status
        self.assertIsNotNone(native.story_sweeps(), status("story_sweeps"))
        for seed in range(6):
            base, springs, held, inequalities, unions, shifts, free = self.problem(seed)
            for passes in (3000, 7):
                results = []
                for mode in ("off", "on"):
                    with mock.patch.dict(os.environ, {"MUME_BAKE_NATIVE": mode}):
                        solved = story.story_solve(dict(base), springs, 0.22, set(held), list(inequalities), unions, shifts, passes=passes, free=free)
                        self.assertEqual(solved[1]["kernel"], "python" if mode == "off" else "c", solved[1].get("kernel_why"))
                        solved[1].pop("kernel"), solved[1].pop("kernel_why", None)
                        results.append(pickle.dumps(solved))
                self.assertEqual(results[0], results[1], (seed, passes))


class WordCliffLines(unittest.TestCase):
    """word_cliffs' kept lines skip the segments whose box misses the window (BAKE.10): the same masks as every segment drawn."""

    @staticmethod
    def every_segment(corridors, win, box):
        import word_cliffs as wc
        j0, j1, i0, i1 = win
        jj, ii = np.mgrid[j0:j1, i0:i1]
        ex = box["west"] - 0.5 + (ii + 0.5) / wc.FINE
        ny = box["north"] + 0.5 - (jj + 0.5) / wc.FINE
        out = np.zeros(ex.shape, bool)
        for row in corridors:
            reach = max(wc.GRID_KEEP, float(row[2]) / 2.0 / wc.UNIT + 1.0) / wc.FINE
            xs, ys = row[8][0::3], row[8][1::3]
            for (ax, ay), (bx, by) in zip(zip(xs[:-1], ys[:-1]), zip(xs[1:], ys[1:])):
                vx, vy = bx - ax, by - ay
                n2 = vx * vx + vy * vy
                t = np.clip(((ex - ax) * vx + (ny - ay) * vy) / n2, 0.0, 1.0) if n2 > 0 else 0.0
                out |= np.hypot(ex - ax - t * vx, ny - ay - t * vy) <= reach
        return out, ex, ny

    def test_the_same_masks(self):
        import word_cliffs as wc
        rng = random.Random(7)
        box = {"west": -40, "north": 30}
        for _ in range(40):
            j0, i0 = rng.randrange(0, 300), rng.randrange(0, 300)
            win = (j0, j0 + rng.randrange(8, 90), i0, i0 + rng.randrange(8, 90))
            corridors = []
            for _c in range(6):
                flat = []
                x, y = rng.uniform(-40, 10), rng.uniform(-20, 30)
                for _p in range(rng.randrange(1, 12)):
                    flat += [x, y, 0.0]
                    x, y = x + rng.choice((0.0, rng.uniform(-6, 6))), y + rng.uniform(-6, 6)
                corridors.append([0, 0, rng.uniform(1.0, 12.0), 0, 0, 0, 0, 0, flat])
            want, ex, ny = self.every_segment(corridors, win, box)
            self.assertTrue(np.array_equal(wc.corridor_lines(corridors, win, box), want))
            info = {str(k): {"cx": rng.uniform(-40, 10), "cy": rng.uniform(-20, 30), "exits": []} for k in range(12)}
            for k, r in info.items():
                r["exits"] = [(rng.choice(sorted(ms_compass())), [str(rng.randrange(12))], [])]
            got = wc.grid_lines(info, ex, ny)
            all_lines = np.zeros(ex.shape, bool)
            for a, ra in info.items():
                for d, ts, fl in ra["exits"]:
                    for b in ts:
                        rb = info[b]
                        vx, vy = rb["cx"] - ra["cx"], rb["cy"] - ra["cy"]
                        n2 = vx * vx + vy * vy
                        if n2 == 0:
                            continue
                        t = np.clip(((ex - ra["cx"]) * vx + (ny - ra["cy"]) * vy) / n2, 0.0, 1.0)
                        all_lines |= np.hypot(ex - ra["cx"] - t * vx, ny - ra["cy"] - t * vy) * wc.FINE <= wc.GRID_KEEP
            self.assertTrue(np.array_equal(got, all_lines))


def _square_chunk(part):
    return [v * v + 1 for v in part]


class WorkerCountTest(unittest.TestCase):
    """BAKE.9: the surface's whole-map passes (ctx.pmap) hand back the same rows in the same order for any worker count, so the bytes
    cannot depend on the machine's cores; the tuning that shapes a bake lives in bake.json, not in the shell."""

    def test_pmap_is_the_same_for_every_worker_count(self):
        sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
        from bake import ctx
        items = list(range(257))
        want = [v * v + 1 for v in items]
        for workers in (1, 2, 3, 5, 8):
            self.assertEqual(ctx.pmap(_square_chunk, items, workers), want, "workers=%d" % workers)

    def test_chunks_keep_the_order(self):
        sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
        from bake import ctx
        items = list(range(101))
        for n in (1, 2, 7, 16):
            self.assertEqual([v for part in ctx.chunks(items, n) for v in part], items)

    def test_planes_tuning_is_in_the_recipe(self):
        sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
        from bake import grid
        tuning = grid.planes_tuning()
        for key in ("step_stay", "wall_agree", "wall_share", "wall_most", "wall_stay", "wall_walk", "wall_against", "fact_amount"):
            self.assertIn(key, tuning)


def ms_compass():
    import massifs
    return massifs.COMPASS


if __name__ == "__main__":
    unittest.main()
