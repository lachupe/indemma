import glob
import json
import multiprocessing
import os
import re
import shutil
import sys
import tempfile
import time
import unittest
from concurrent.futures import Future, wait
from concurrent.futures.process import BrokenProcessPool
from functools import partial
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import numpy as np  # noqa: E402
import shader_inputs  # noqa: E402
from bake.surface import cover_field as cf, land_table
from bake.far import far_levels as fl, far_levels_file as flf, far_packed
from bake.shared import keyed_table, manifest, pool_size, tile_pieces  # noqa: E402
from test_cover_field import made_up  # noqa: E402
from far_draw_fake import Drawer, built, given_to, packet  # noqa: E402

SMALL = (flf.level(32, 8, 2, 2), flf.level(64, 8, 2, 2))
BOX = {"west": -23, "east": 46, "north": 9, "south": -44}


def all_land(box=BOX):
    return fl.Grid(np.ones((box["north"] - box["south"] + 1, box["east"] - box["west"] + 1), bool), box["west"], -box["north"])


def includes(path):
    found, todo = {path}, [path]
    while todo:
        with open(os.path.join(ROOT, todo.pop()), encoding="utf-8") as handle:
            text = shader_inputs.strip_comments(handle.read())
        for rel in re.findall(r'#include\s+"res://([^"]+)"', text):
            if rel not in found:
                found.add(rel)
                todo.append(rel)
    return found


class Ended:
    def __init__(self, code):
        self.code = code

    def poll(self):
        return self.code

    def wait(self, timeout=None):
        return self.code


def json_tiles(command):
    import json
    jobs = next(part.split("=", 1)[1] for part in command if part.startswith("--jobs="))
    with open(os.path.join(jobs, "jobs.json")) as handle:
        return len(json.load(handle)["tiles"])


def same_packet(a, b):
    return a[0] == b[0] and a[2] == b[2] and len(a[1]) == len(b[1]) and all(
        n == m and x.dtype == y.dtype and x.shape == y.shape and np.array_equal(x, y) for (n, x), (m, y) in zip(a[1], b[1]))


def tagged_rect(x, y, w=1.0, h=1.0):
    return {"#": "r2", "v": [x - 0.5, y - 0.5, w, h]}


def made_rows():
    rooms = {str(n): {"k": n, "z": 0, "r": tagged_rect(BOX["west"] + 3 + n * 7, BOX["north"] - 2 - n * 5), "tt": [0.5, 0.5, 0.5, 1.0]}
             for n in range(8)}
    rooms["up"] = {"k": 99, "z": 1, "r": tagged_rect(BOX["west"] + 10, BOX["north"] - 10)}
    feet = {"hall": {"cells": [{"#": "v3i", "v": [BOX["west"] + 40, BOX["north"] - 30, 0]}], "kind": 2, "watch": ["0"]}}
    paths = {"0-1": {"from": "0", "to": "1", "cells": [{"#": "v2i", "v": [BOX["west"] + 5, BOX["north"] - 4]}]}}
    return {"rooms": rooms, "feet": feet, "paths": paths, "paths_drawn": True}


class World:
    def __init__(self, window):
        rng = np.random.default_rng(12)
        cols, rows = BOX["east"] - BOX["west"] + 1, BOX["north"] - BOX["south"] + 1
        self.window = window
        self.arrays = {
            "height": (rng.random((rows * 2, cols * 2)).astype(np.float16), 2),
            "classes": (rng.integers(0, 256, (rows * 2, cols * 2, 4), np.uint8), 2),
            "sea": (rng.integers(0, 256, (rows * 2, cols * 2), np.uint8), 2),
            "faces": (rng.integers(0, 256, (rows * 2, cols * 2, 2), np.uint8), 2),
            "land.country": (rng.integers(0, 256, (rows, cols, 4), np.uint8), 1),
            "land.owned": (rng.integers(0, 256, (rows, cols, 4), np.uint8), 1),
        }
        for name in ("grounds", "roads", "offsets", "cover_base", "cover_region"):
            self.arrays["fields." + name] = (rng.integers(0, 256, (rows, cols, 4), np.uint8), 1)
        self.rows = made_rows()
        self.shared = {"box": "a"}

    def copy(self):
        other = World.__new__(World)
        w = self.window
        other.window = cf.Window(w.base.copy(), w.accent.copy(), w.region.copy(), w.left, w.top)
        other.arrays = {name: (array.copy(), per) for name, (array, per) in self.arrays.items()}
        other.rows = json.loads(json.dumps(self.rows))
        other.shared = dict(self.shared)
        return other

    def cell(self, name, x, y):
        array, per = self.arrays[name]
        return array[(BOX["north"] - y) * per:(BOX["north"] - y + 1) * per, (x - BOX["west"]) * per:(x - BOX["west"] + 1) * per]

    def reads(self):
        left, top = BOX["west"], -BOX["north"]
        grids = {name: fl.Grid(array, left, top, per) for name, (array, per) in self.arrays.items()}
        return fl.Reads(all_land(), self.window, grids, fl.Rows(self.rows), self.shared)


PIECES = ("far_levels.tile", "far_levels.tile_in", "far_packed.tile", "far_packed.tile_in")


def workers(count):
    return mock.patch.dict(os.environ, {pool_size.ENV: str(count)})


class FarLevels(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake.shared import store as store_mod
        cls.levels = fl.LEVELS
        fl.LEVELS = SMALL
        cls.shared_tmp = tempfile.TemporaryDirectory()
        cls.static_codes = {step: manifest.static_code(step) for step in (fl.STEP, "far_packed")}
        cls.step_datas = {step: manifest.step_data(step) for step in (fl.STEP, "far_packed")}
        cls.manifest_patches = [
            mock.patch.object(manifest, "static_code", side_effect=cls.static_codes.__getitem__),
            mock.patch.object(manifest, "step_data", side_effect=cls.step_datas.__getitem__),
        ]
        for patch in cls.manifest_patches:
            patch.start()
        cls.window = made_up(31, 70, 54, -23, -9)
        cls.base_world = World(cls.window)
        cls.base_keys = fl.tiles_of(all_land())
        cls.base_db = os.path.join(cls.shared_tmp.name, "base.sqlite")
        first = Drawer()
        with workers(1):
            base_store = store_mod.Store(cls.base_db)
            try:
                cls.base_blobs = built(cls.base_world.reads(), first, store=base_store, say=lambda line: None)
            finally:
                base_store.close()
            other_store = store_mod.Store(os.path.join(cls.shared_tmp.name, "other.sqlite"))
            try:
                cls.other_blobs = built(cls.base_world.reads(), Drawer(driver="another driver"), store=other_store, say=lambda line: None)
            finally:
                other_store.close()
        cls.base_calls = first.calls
        reads = cls.base_world.reads()
        cls.base_packets = {k: packet(reads, k) for k in cls.base_keys}
        cls.base_win_digests = {k: reads.window(k) for k in cls.base_keys}

    @classmethod
    def tearDownClass(cls):
        for patch in reversed(cls.manifest_patches):
            patch.stop()
        fl.LEVELS = cls.levels
        cls.shared_tmp.cleanup()

    def setUp(self):
        from bake.shared import store as store_mod
        alone = workers(1)
        alone.start()
        self.addCleanup(alone.stop)
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.addCleanup(self.store.close)

    def use_base_store(self):
        from bake.shared import store as store_mod
        self.store.close()
        path = os.path.join(self.tmp.name, "base.sqlite")
        shutil.copyfile(self.base_db, path)
        self.store = store_mod.Store(path)
        self.addCleanup(self.store.close)

    def build(self, window, draw):
        world = self.base_world if window is self.window else World(window)
        return built(world.reads(), draw, store=self.store, say=lambda line: None)

    def redrawn(self, world):
        once = Drawer()
        built(world.reads(), once, store=self.store, say=lambda line: None)
        return once.calls[0] if once.calls else []

    def test_tiles_cover_the_box_in_absolute_keys(self):
        e0, e1 = fl.CELL * BOX["west"] - fl.CELL / 2, fl.CELL * (BOX["east"] + 1) - fl.CELL / 2
        s0 = fl.CELL * -BOX["north"] - fl.CELL / 2
        for index, level in enumerate(SMALL):
            span = fl.span_of(level)
            keys = [k for k in self.base_keys if k[0] == index]
            self.assertEqual(min(k[1] for k in keys), int(np.floor(e0 / span)))
            self.assertEqual(max(k[1] for k in keys), int(np.ceil(e1 / span)) - 1)
            self.assertEqual(min(k[2] for k in keys), int(np.floor(s0 / span)))
            self.assertLess(min(k[2] for k in keys), 0)

    def test_a_tile_of_sea_alone_is_not_drawn(self):
        land = all_land()
        land.array[:] = False
        land.array[20, 30] = True
        keys = fl.tiles_of(land)
        self.assertTrue(keys)
        cell = (BOX["west"] + 30, -BOX["north"] + 20)
        for key in keys:
            c0, c1, r0, r1 = fl.cell_rect(SMALL[key[0]], key[1], key[2], 1)
            self.assertTrue(c0 <= cell[0] < c1 and r0 <= cell[1] < r1)
        self.assertLess(len(keys), len(self.base_keys))

    def test_the_far_cover_is_the_field_at_the_far_fade_on_texel_middles(self):
        key = (0, -1, 0)
        level = SMALL[0]
        side = flf.side_of(level)
        got = np.frombuffer(fl.cover_pictures(self.window, key), np.uint8).reshape(cf.DRAWN_LAYERS, side, side, 4)
        middle = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[1] * fl.span_of(level)
        rows = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[2] * fl.span_of(level)
        want = cf.at_points(self.window, np.full(side, middle[3]), rows, land_table.FAR_FADE)
        self.assertTrue(np.array_equal(got[:, :, 3, :].transpose(1, 0, 2).reshape(side, cf.DRAWN_BYTES), want[:, :cf.DRAWN_BYTES]))

    def packets(self, world, keys, prev=None, prev_win=None):
        reads = world.reads()
        if prev is None:
            return {k: packet(reads, k) for k in keys}, {k: reads.window(k) for k in keys}
        out, wins = {}, {}
        for k in keys:
            wd = reads.window(k)
            wins[k] = wd
            cover = prev[k][0] if prev_win is not None and wd == prev_win[k] else None
            out[k] = packet(reads, k, cover=cover)
        return out, wins

    def noted(self, call, path):
        def run(*args):
            with open(path, "a") as handle:
                handle.write("%d\n" % os.getpid())
            return call(*args)
        return run

    def made_on(self, count):
        from bake.shared import store as store_mod
        store = store_mod.Store(os.path.join(self.tmp.name, "workers-%d.sqlite" % count))
        self.addCleanup(store.close)
        notes = {name: os.path.join(self.tmp.name, "%s-%d" % (name, count)) for name in ("cover", "compressed", "packed")}
        with workers(count), mock.patch.object(fl, "cover_pictures", self.noted(fl.cover_pictures, notes["cover"])), \
                mock.patch.object(fl.TileFiles, "compressed", self.noted(fl.TileFiles.compressed, notes["compressed"])), \
                mock.patch.object(far_packed, "pack_drawn", self.noted(far_packed.pack_drawn, notes["packed"])):
            blobs = built(self.base_world.reads(), Drawer(), store=store, say=lambda line: None)
        makers = {}
        for name, path in notes.items():
            with open(path) as handle:
                makers[name] = [int(line) for line in handle]
        return blobs, {kind: store.reader().all_bytes(kind) for kind in PIECES}, makers

    def test_a_pool_makes_the_tiles_one_worker_makes_and_the_parent_only_hands_out(self):
        count = len(self.base_keys)
        blobs, pieces, alone = self.made_on(1)
        self.assertEqual(len(blobs), count)
        self.assertEqual({name: len(set(pids)) for name, pids in alone.items()}, dict.fromkeys(alone, 1))
        pooled_blobs, pooled_pieces, makers = self.made_on(2)
        self.assertEqual(pooled_blobs, blobs)
        self.assertEqual(pooled_pieces, pieces)
        for name, pids in makers.items():
            self.assertEqual(len(pids), count, name)
            self.assertNotIn(os.getpid(), pids, name)

    def test_a_field_made_to_compare_a_tile_is_the_one_it_is_drawn_with(self):
        self.use_base_store()
        after = self.base_world.copy()
        after.window.base[30, 40] ^= 1
        made, real = [], fl.cover_pictures
        drawer = Drawer()
        with mock.patch.object(fl, "cover_pictures", lambda window, key: made.append(key) or real(window, key)):
            built(after.reads(), drawer, store=self.store, say=lambda line: None)
        self.assertTrue(drawer.calls[0])
        self.assertEqual(sorted(set(drawer.calls[0]) - set(made)), [])
        self.assertEqual(sorted(made), sorted(set(made)))

    def test_every_part_is_logged_with_its_own_seconds_and_only_godot_draws(self):
        clock = [0.0]

        def taking(seconds, call):
            def run(*args):
                clock[0] += seconds
                return call(*args)
            return run

        drawer = Drawer()
        drawer.driver = taking(7000.0, drawer.driver)
        draw = taking(5000.0, drawer)
        draw.driver, draw.drawer = drawer.driver, drawer
        count = len(self.base_keys)
        parts = {"named the driver": 7000.0, "far tiles digested": 3.0 * count, "cover fields": 1.0 * count,
                 "Godot and the card": 5000.0, "compressed": 0.5 * count,
                 "drawn tiles kept": 300.0, "tiles packed": 2.0 * count, "packed tiles kept": 300.0}
        said, timed = [], SimpleNamespace(monotonic=lambda: clock[0])
        with mock.patch.object(fl, "time", timed), mock.patch.object(far_packed, "time", timed), \
                mock.patch.object(fl.Reads, "tile", taking(3.0, fl.Reads.tile)), \
                mock.patch.object(fl, "cover_pictures", taking(1.0, fl.cover_pictures)), \
                mock.patch.object(fl.TileFiles, "compressed", taking(0.5, fl.TileFiles.compressed)), \
                mock.patch.object(tile_pieces.TileRecords, "finish", taking(300.0, tile_pieces.TileRecords.finish)), \
                mock.patch.object(far_packed, "pack_drawn", taking(2.0, far_packed.pack_drawn)):
            built(self.base_world.reads(), draw, store=self.store, say=said.append)
        seconds = {line: float(found.group(1)) for line in said for found in [re.search(r" in ([0-9.]+) s\b", line)] if found}
        for part, want in parts.items():
            self.assertEqual([seconds[line] for line in seconds if part in line], [want], part)
        self.assertEqual(sum(seconds.values()) - parts["compressed"], clock[0], "compressing runs beside the drawing")
        self.assertEqual([seconds[line] for line in seconds if re.search(r"\b(draw|draws|drawing|drew)\b", line)], [5000.0])

    def expected(self, before, after, keys):
        if before is self.base_world:
            a, wins = self.base_packets, self.base_win_digests
        else:
            a, wins = self.packets(before, keys)
        b, _ = self.packets(after, keys, a, wins)
        return sorted(k for k in keys if not same_packet(a[k], b[k]))

    def edits(self, world):
        x, y = BOX["west"] + 3 + 5 * 7, BOX["north"] - 2 - 5 * 5
        tint = lambda w: w.rows["rooms"]["5"].__setitem__("tt", [0.1, 0.2, 0.3, 1.0])
        lost, self.unsampled = self.lost_cover_cell(world)
        return [
            ("a visible room", lambda w: (tint(w), w.cell("fields.grounds", x, y).__setitem__(Ellipsis, 7)), True),
            ("a hidden room", lambda w: w.rows["rooms"]["3"].__setitem__("tt", [0.9, 0.1, 0.1, 1.0]), False),
            ("a tint the raster quantizes away", lambda w: w.rows["rooms"]["4"].__setitem__("tt", [0.5, 0.5, 0.5001, 1.0]), False),
            ("the cover", lambda w: w.window.base.__setitem__((30, 40), w.window.base[30, 40] ^ 1), True),
            ("a cover cell no picture samples", lambda w: w.window.base.__setitem__(lost, w.window.base[lost] ^ 0xFF), None),
            ("a plate", lambda w: w.cell("land.owned", x + 2, y).__setitem__(Ellipsis, 0), True),
            ("a water room", lambda w: w.cell("classes", x - 3, y + 1).__setitem__((Ellipsis, 2), 255), True),
            ("the sea", lambda w: w.cell("sea", x - 3, y + 1).__setitem__(Ellipsis, 255), True),
            ("the heights", lambda w: w.cell("height", x, y - 4).__setitem__(Ellipsis, 7.0), True),
            ("the faces", lambda w: w.cell("faces", x + 9, y).__setitem__(Ellipsis, 3), True),
            ("a road", lambda w: w.cell("fields.roads", x + 1, y).__setitem__(Ellipsis, 48), True),
            ("a room moved", lambda w: (w.cell("fields.grounds", x, y).__setitem__(Ellipsis, 0),
                                        w.cell("fields.grounds", x + 30, y - 20).__setitem__(Ellipsis, 7)), True),
            ("a room deleted", lambda w: (w.rows["rooms"].pop("6"), w.cell("fields.grounds", BOX["west"] + 45, BOX["north"] - 32).__setitem__(Ellipsis, 0)),
             True),
            ("cosmetic fields", lambda w: (w.rows["rooms"]["1"].__setitem__("made", "2026-12-13"), w.rows.__setitem__("dated", "today")), False),
            ("the same value written again", lambda w: w.cell("fields.offsets", x, y).__setitem__(Ellipsis, w.cell("fields.offsets", x, y).copy()), False),
        ]

    def lost_cover_cell(self, world):
        reads = world.reads()
        window = world.window
        for key in self.base_keys:
            c0, c1, r0, r1 = fl.cell_rect(fl.LEVELS[key[0]], key[1], key[2], cf.REACH)
            ring = [(r, c) for c in range(c0, c1) for r in (r0, r1 - 1)] + [(r, c) for r in range(r0, r1) for c in (c0, c1 - 1)]
            before = self.base_packets[key][0] if world is self.base_world else fl.cover_pictures(window, key)
            before_win = reads.window(key)
            for r, c in ring:
                j, i = r - window.top, c - window.left
                if not (0 <= j < window.base.shape[0] and 0 <= i < window.base.shape[1]):
                    continue
                window.base[j, i] ^= 0xFF
                try:
                    if fl.cover_pictures(window, key) == before and reads.window(key) != before_win:
                        return (j, i), key
                finally:
                    window.base[j, i] ^= 0xFF
        self.fail("no cover cell inside a tile's window and outside its pictures")

    def test_an_edit_draws_exactly_the_tiles_whose_shader_inputs_changed_and_incremental_equals_cold(self):
        self.use_base_store()
        world = self.base_world.copy()
        keys = self.base_keys
        self.assertEqual(sorted(self.base_calls[0]), sorted(keys))
        self.assertEqual(self.redrawn(world), [])
        shown, wins = self.base_packets, self.base_win_digests
        for name, edit, visible in self.edits(self.base_world):
            after = world.copy()
            edit(after)
            was = shown
            shown, wins = self.packets(after, keys, was, wins)
            want = sorted(k for k in keys if not same_packet(was[k], shown[k]))
            if visible is None:
                self.assertNotIn(self.unsampled, want, name)
            else:
                self.assertEqual(bool(want), visible, "%s: %d tiles' inputs changed" % (name, len(want)))
            self.assertLess(len(want), len(keys), name)
            self.assertEqual(sorted(self.redrawn(after)), want, name)
            world = after
        incremental = built(world.reads(), Drawer(), store=self.store, say=lambda line: None)
        from bake.shared import store as store_mod
        cold_store = store_mod.Store(os.path.join(self.tmp.name, "cold.sqlite"))
        self.addCleanup(cold_store.close)
        cold = built(world.reads(), Drawer(), store=cold_store, say=lambda line: None)
        self.assertEqual(sorted(incremental), sorted(cold))
        self.assertTrue(all(incremental[k] == cold[k] for k in cold))

    def test_a_stopped_draw_resumes_with_the_tiles_it_did_not_draw(self):
        self.use_base_store()
        after = self.base_world.copy()
        after.arrays["height"][0][:, :] += np.float16(1.0)
        want = self.expected(self.base_world, after, self.base_keys)
        stopped = Drawer(most=3)
        with self.assertRaises(RuntimeError):
            built(after.reads(), stopped, store=self.store, say=lambda line: None)
        self.assertEqual(sorted(stopped.calls[0]), want)
        self.assertEqual(sorted(self.redrawn(after)), sorted(stopped.calls[0][3:]))
        self.assertEqual(self.redrawn(after), [])

    def cold_on(self, world, driver):
        if world is self.base_world and driver == "another driver":
            return self.other_blobs
        from bake.shared import store as store_mod
        cold_store = store_mod.Store(os.path.join(self.tmp.name, "cold-%s.sqlite" % len(driver)))
        self.addCleanup(cold_store.close)
        return built(world.reads(), Drawer(driver=driver), store=cold_store, say=lambda line: None)

    def test_another_driver_at_planning_draws_every_tile_again_though_no_input_changed(self):
        self.use_base_store()
        keys = self.base_keys
        other = Drawer(driver="another driver")
        blobs = built(self.base_world.reads(), other, store=self.store, say=lambda line: None)
        self.assertEqual([sorted(call) for call in other.calls], [sorted(keys)])
        self.assertEqual(blobs, self.cold_on(self.base_world, "another driver"))
        again = Drawer(driver="another driver")
        built(self.base_world.reads(), again, store=self.store, say=lambda line: None)
        self.assertEqual(again.calls, [])

    def planned(self, said):
        return next(line for line in said if line.startswith("far levels plan: "))

    def test_the_plan_on_another_driver_lists_every_tile_and_writes_nothing(self):
        self.use_base_store()
        keys = self.base_keys
        seq = self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
        said = []
        self.assertEqual(built(self.base_world.reads(), Drawer(), store=self.store, say=said.append, plan_only=True), [])
        said = []
        dirty = built(self.base_world.reads(), Drawer(driver="another driver"), store=self.store, say=said.append, plan_only=True)
        self.assertEqual(sorted(dirty), sorted(keys))
        self.assertIn("ctx driver %d" % len(keys), self.planned(said))
        self.assertIn("draws on another driver; the kept tiles were drawn on test driver", "\n".join(said))
        self.assertEqual(self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone(), seq)

    def test_a_failed_draw_that_wrote_every_tile_on_a_new_driver_keeps_no_old_tile_beside_them(self):
        self.use_base_store()

        class Fails(Drawer):
            def __call__(self, feed):
                drew, _ = Drawer.__call__(self, feed)
                return drew, "the harness exited 1"

        with self.assertRaises(RuntimeError) as failed:
            built(self.base_world.reads(), Fails(driver="another driver"), store=self.store, say=lambda line: None)
        self.assertIn("the harness exited 1", str(failed.exception))
        rerun = Drawer(driver="another driver")
        blobs = built(self.base_world.reads(), rerun, store=self.store, say=lambda line: None)
        self.assertEqual(rerun.calls, [])
        self.assertEqual(blobs, self.cold_on(self.base_world, "another driver"))

    def test_a_tile_written_in_part_is_not_kept(self):
        class Cut(Drawer):
            def picture(self, row, given):
                made = Drawer.picture(self, row, given)
                return made[:100] if row.key == self.calls[0][4] else made

        with self.assertRaises(RuntimeError):
            built(self.base_world.reads(), Cut(), store=self.store, say=lambda line: None)
        self.assertEqual(self.redrawn(self.base_world), [self.base_keys[4]])

    def test_a_draw_on_another_driver_than_planned_keeps_none_of_its_tiles(self):
        self.use_base_store()
        keys = self.base_keys
        after = self.base_world.copy()
        after.cell("fields.grounds", BOX["west"] + 10, BOX["north"] - 10)[...] = 1
        want = self.expected(self.base_world, after, keys)
        with self.assertRaises(RuntimeError) as failed:
            built(after.reads(), Drawer(drew="a swapped driver"), store=self.store, say=lambda line: None)
        self.assertIn("drew on a swapped driver, the run was planned on test driver", str(failed.exception))
        self.assertEqual(sorted(self.redrawn(after)), want)
        with self.assertRaises(RuntimeError):
            built(after.reads(), Drawer(driver="another driver", drew="a swapped driver", most=2), store=self.store, say=lambda line: None)
        rerun = Drawer(driver="another driver")
        blobs = built(after.reads(), rerun, store=self.store, say=lambda line: None)
        self.assertEqual(sorted(rerun.calls[0]), sorted(keys))
        self.assertEqual(blobs, self.cold_on(after, "another driver"))

    def test_every_footprint_holds_the_shaders_farthest_read(self):
        shader = {2: {"height": 203.7, "classes": 133.5, "sea": 20, "faces": 17, "land.rock": 27, "land.owned": 10, "fields.grounds": 25.8,
                      "fields.roads": 24, "fields.cover_region": 16},
                  8: {"height": 203.7, "classes": 133.5, "sea": 20, "faces": 23, "land.rock": 27, "land.owned": 16, "fields.grounds": 16,
                      "fields.roads": 24, "fields.cover_region": 16},
                  32: {"height": 203.7, "classes": 293.5, "sea": 44, "faces": 47, "land.rock": 27, "land.owned": 40, "fields.grounds": 16,
                       "fields.roads": 24, "fields.cover_region": 16}}
        unit = fl.CELL / 2
        grids = {name: fl.Grid(np.zeros((1244, 2644) if name in ("classes", "sea") else (622, 1322), np.uint8), 0, 0,
                               2 if name in ("classes", "sea") else 1) for name in ("classes", "sea", "land.rock", "land.owned",
                                                                                     "fields.grounds", "fields.roads", "fields.cover_region")}
        self.assertEqual(unit, 8.0)
        for level in self.levels:
            reach = fl.reaches(level, grids)
            for name, far in shader[int(level["texel"])].items():
                self.assertGreaterEqual(reach[name], far, "%s at texel %d" % (name, level["texel"]))

    def test_the_plan_names_the_changed_parts_and_rooms_and_writes_nothing(self):
        self.use_base_store()
        world = self.base_world.copy()
        x, y = BOX["west"] + 3 + 5 * 7, BOX["north"] - 2 - 5 * 5
        world.rows["rooms"]["5"]["tt"] = [0.1, 0.2, 0.3, 1.0]
        world.cell("fields.grounds", x, y)[...] = 7
        said = []
        seq = self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
        dirty = built(world.reads(), Drawer(), store=self.store, say=said.append, plan_only=True)
        self.assertEqual(self.store.db.execute("SELECT value FROM meta WHERE name='seq'").fetchone(), seq)
        self.assertTrue(dirty)
        self.assertIn("window fields.grounds %d" % len(dirty), self.planned(said))
        lines = [line for line in said if " texel " in line]
        self.assertEqual(len(lines), len(dirty))
        self.assertTrue(all("rooms changed here: 5" in line for line in lines))
        self.assertEqual(sorted(self.redrawn(world)), sorted(dirty))

    def test_only_what_the_draw_binds_keys_a_tile(self):
        handed = fl.Handed.__new__(fl.Handed)
        handed.meta = {"box": dict(BOX), "height": {"detail_baked": True, "file": "height.bin"}, "surface": {}}
        handed.box = handed.meta["box"]
        before = handed.shared()
        handed.meta.update({"made": "2026-12-13", "rooms": 9, "water": {"rooms": [1]}, "height_fine": {"points_per_cell": 4}})
        handed.meta["height"]["sha256"] = "x"
        self.assertEqual(handed.shared(), before)
        handed.box["east"] += 1
        self.assertNotEqual(handed.shared(), before)

    def test_the_draw_records_no_packing_code(self):
        from bake.shared import code_ran
        self.use_base_store()
        state = self.store.db.execute("SELECT code FROM step WHERE name=?", (fl.STEP,)).fetchone()[0]
        recorded = code_ran.load(self.store.reader(), fl.STEP, state.partition("|")[0])
        self.assertTrue(any(path.endswith("far_levels.py") for path in recorded))
        self.assertFalse(any("far_packed" in path for path in recorded))

    def test_a_harness_that_stops_keeps_what_it_drew_and_the_rerun_draws_the_rest(self):
        every = self.base_keys
        with self.assertRaises(RuntimeError) as stopped:
            built(self.base_world.reads(), Drawer(most=10), store=self.store, say=lambda line: None)
        self.assertIn("stopped after 10", str(stopped.exception))
        rest = Drawer()
        blobs = built(self.base_world.reads(), rest, store=self.store, say=lambda line: None)
        self.assertEqual(sorted(rest.calls[0]), sorted(every[10:]))
        self.assertEqual(sorted(blobs), sorted(every))

    def fed(self, folder, given, count=100):
        rows = [fl.Row(n, "row_%d" % n, {}, 1, partial(given, n), lambda raw: raw, lambda data: None) for n in range(count)]
        feed = fl.Feed(folder, rows, "test driver")
        self.addCleanup(feed.close)
        return feed

    def test_every_tile_gets_its_own_input_and_the_workers_stay_busy(self):
        with tempfile.TemporaryDirectory() as folder, workers(3):
            feed = self.fed(folder, lambda n: b"input %d" % n)
            for at, row in enumerate(feed.rows):
                given_to(feed, row)
                with open(feed.cover(row), "rb") as handle:
                    self.assertEqual(handle.read(), b"input %d" % at)
                if row.name in feed.giving:
                    feed.giving[row.name].result(timeout=60)
                feed.give()
                self.assertGreaterEqual(len(feed.given), min(at + 3, len(feed.rows)))
                self.assertLessEqual(len(feed.giving), 3 + fl.SPARE)
                self.assertLessEqual(len(feed.given), at + fl.AHEAD * 3)
                feed.left.remove(row)

    def test_published_inputs_still_occupy_slots_until_the_workers_answer(self):
        with tempfile.TemporaryDirectory() as folder:
            feed = self.fed(folder, lambda n: b"given")
            feed.tasks = mock.Mock(workers=3, give=lambda *args: Future(), value=lambda future: future.result())
            batch = 3 + fl.SPARE
            feed.give()
            for row in feed.rows[:batch]:
                fl.publish(feed.cover(row), b"given")
                feed.left.remove(row)
                feed.give()
                self.assertEqual(len(feed.given), batch)
            for count, row in enumerate(reversed(feed.rows[:batch]), 1):
                feed.giving[row.name].set_result((None, 0.0))
                feed.give()
                self.assertEqual(len(feed.giving), batch)
                self.assertEqual(feed.given, {r.name for r in feed.rows[:batch + count]})

    def test_inputs_are_worked_out_while_tiles_that_have_theirs_are_drawn(self):
        with tempfile.TemporaryDirectory() as folder, workers(3):
            feed = self.fed(folder, lambda n: b"given")
            for row in feed.rows[:60]:
                fl.publish(feed.cover(row), b"kept")
            end = time.monotonic() + 60.0
            while len(feed.given) < fl.AHEAD * 3 and time.monotonic() < end:
                feed.give()
            self.assertEqual(sorted(feed.given), sorted(row.name for row in feed.rows[60:60 + fl.AHEAD * 3]))
            wait(feed.giving.values())
            feed.give()
            self.assertEqual(len(feed.given), fl.AHEAD * 3)

    def test_a_fault_in_an_input_ends_the_drawing(self):
        def fault(n):
            raise ValueError("no such input")
        with tempfile.TemporaryDirectory() as folder, workers(3), self.assertRaisesRegex(ValueError, "no such input"):
            feed = self.fed(folder, fault)
            given_to(feed, feed.rows[0])

    def drawn_with(self, given, draw):
        with tempfile.TemporaryDirectory() as folder, workers(3):
            feed = self.fed(folder, given, 40)
            try:
                fl.draw_rows(draw, feed, lambda line: None)
            finally:
                self.assertEqual(multiprocessing.active_children(), [])

    def test_a_failed_drawing_names_the_fault_of_its_input_and_leaves_no_worker(self):
        def fault(n):
            raise ValueError("no such input")

        def ends_first(feed):
            feed.give()
            wait(feed.giving.values())
            return feed.driver, "the harness exited 1"
        with self.assertRaisesRegex(ValueError, "no such input"):
            self.drawn_with(fault, ends_first)

    def test_a_killed_worker_ends_the_drawing(self):
        def draws(feed):
            for row in feed.rows:
                given_to(feed, row)
        with self.assertRaises(BrokenProcessPool):
            self.drawn_with(lambda n: os._exit(3), draws)

    def test_workers_that_die_with_an_interrupted_drawing_lose_no_drawn_tile(self):
        kept = []

        def interrupted(feed):
            for row in feed.rows[:12]:
                given_to(feed, row)
                fl.publish(feed.drawn(row), b"x")
            for worker in multiprocessing.active_children():
                worker.kill()
                worker.join()
            return feed.driver, "interrupted"
        with tempfile.TemporaryDirectory() as folder, workers(3):
            feed = fl.Feed(folder, [fl.Row(n, "row_%d" % n, {}, 1, lambda: b"given", lambda raw: raw, kept.append) for n in range(40)], "test driver")
            with self.assertRaisesRegex(RuntimeError, r"interrupted.* a rerun draws the 28 left"):
                fl.draw_rows(interrupted, feed, lambda line: None)
        self.assertEqual(kept, [b"x"] * 12)

    def test_a_worker_dying_inside_compression_leaves_the_drawing_for_restart(self):
        entered = multiprocessing.get_context("fork").Event()
        compress = fl.TileFiles.compressed

        def interrupted(files, raw):
            if fl.piece_runner.in_worker():
                entered.set()
                os._exit(3)
            return compress(files, raw)

        said = []
        with mock.patch.object(fl.TileFiles, "compressed", interrupted), self.assertRaisesRegex(RuntimeError, "stopped after 1"):
            built(self.base_world.reads(), Drawer(most=1), store=self.store, say=said.append)
        self.assertTrue(entered.is_set())
        rest = Drawer()
        blobs = built(self.base_world.reads(), rest, store=self.store, say=lambda line: None)
        self.assertEqual(rest.calls, [self.base_keys[1:]])
        self.assertEqual(blobs, self.base_blobs)
        self.assertTrue(any("0 tiles compressed by the workers" in line for line in said))
        self.assertTrue(any("recovered and kept by the parent: 1 in" in line for line in said))

    def test_a_stopped_drawing_leaves_no_worker(self):
        def stops(feed):
            feed.give()
            raise KeyboardInterrupt
        with self.assertRaises(KeyboardInterrupt):
            self.drawn_with(lambda n: time.sleep(0.05) or b"given", stops)

    def test_the_packed_tiles_read_back_through_the_format(self):
        blobs = self.base_blobs
        with tempfile.TemporaryDirectory() as folder:
            flf.write(folder, SMALL, blobs)
            self.assertEqual(sorted(flf.read(folder)[1]), sorted(blobs))
            for key, blob in blobs.items():
                self.assertEqual(len(flf.passes_of(SMALL[key[0]], blob)), SMALL[key[0]]["passes"])

    def test_a_new_packing_rule_repacks_every_tile_and_redraws_none(self):
        self.use_base_store()
        rule = far_packed.MIP_RULE
        far_packed.MIP_RULE = rule + " changed"
        packed = []
        pack = far_packed.pack_drawn
        far_packed.pack_drawn = lambda level, raw: packed.append(1) or pack(level, raw)
        try:
            self.assertEqual(self.redrawn(self.base_world), [])
            self.assertEqual(len(packed), len(self.base_blobs))
        finally:
            far_packed.MIP_RULE, far_packed.pack_drawn = rule, pack

    def harness(self, status, driver="test driver"):
        seen = []

        def start(command, cwd=None, env=None):
            jobs = next(part.split("=", 1)[1] for part in command if part.startswith("--jobs="))
            seen.append((command, env, json_tiles(command)))
            if driver:
                with open(os.path.join(jobs, "driver.json"), "w") as handle:
                    json.dump({"driver": driver}, handle)
            code = 0 if seen[-1][2] == 0 else status
            if code == 0:
                open(os.path.join(env[keyed_table.PARTS_ENV], "%s1.txt" % keyed_table.PARTS_FILE), "w").close()
            return Ended(code)
        return seen, start

    def test_harness_files_survive_recording_then_disappear_and_the_next_draw_replays(self):
        from unittest.mock import patch
        seen, call = self.harness(0)
        folders = []

        def render(command, **kwargs):
            process = call(command, **kwargs)
            jobs = next(part.split("=", 1)[1] for part in command if part.startswith("--jobs="))
            folders.append(jobs)
            with open(os.path.join(jobs, "jobs.json")) as handle:
                for tile in json.load(handle)["tiles"]:
                    with open(os.path.join(jobs, "drawn_%s.bin" % tile["name"]), "wb") as target:
                        target.write(bytes(fl.drawn_bytes(SMALL[tile["level"]])))
            return process

        with patch.object(fl, "machine_allows", return_value=True), patch.object(fl.subprocess, "Popen", render), \
                patch.dict(os.environ, GODOT_SLOT_DIR=os.path.join(self.tmp.name, "slots")):
            first = self.build(self.window, fl.GodotDraw(self.tmp.name, {}))
            self.assertTrue(first)
            self.assertFalse(any(os.path.exists(folder) for folder in folders))
            second = self.build(self.window, fl.GodotDraw(self.tmp.name, {}))
        self.assertEqual(second, first)
        self.assertEqual([todo for _, _, todo in seen], [0, len(first), 0])
        self.assertFalse(any(os.path.exists(folder) for folder in folders))

    def test_the_harness_names_the_driver_first_then_draws_on_the_table_method_with_time_for_every_tile(self):
        self.use_base_store()
        edited = cf.Window(self.window.base.copy(), self.window.accent, self.window.region, self.window.left, self.window.top)
        edited.base[30, 40] = edited.base[30, 40] ^ 1
        seen, call = self.harness(7)
        allows, real = fl.machine_allows, fl.subprocess.Popen
        fl.machine_allows, fl.subprocess.Popen = lambda: True, call
        try:
            with self.assertRaises(RuntimeError):
                self.build(edited, fl.GodotDraw(self.tmp.name, {}))
        finally:
            fl.machine_allows, fl.subprocess.Popen = allows, real
        self.assertTrue(self.base_blobs)
        self.assertEqual([todo for _, _, todo in seen][0], 0)
        self.assertEqual(len(seen), 2)
        command, env, todo = seen[1]
        self.assertIn("--method=" + land_table.FAR_METHOD, command)
        self.assertGreater(todo, 0)
        self.assertGreaterEqual(int(env["GODOT_SLOT_TIMEOUT"]), fl.harness_seconds(todo))
        self.assertIn("--timeout=%d" % fl.harness_seconds(todo), command)

    def test_a_plan_asks_the_harness_for_the_driver_once_and_draws_nothing(self):
        self.use_base_store()
        seen, call = self.harness(0, driver="another driver")
        allows, real = fl.machine_allows, fl.subprocess.Popen
        fl.machine_allows, fl.subprocess.Popen = lambda: True, call
        try:
            dirty = built(self.base_world.reads(), fl.GodotDraw(self.tmp.name, {}), store=self.store, say=lambda line: None, plan_only=True)
        finally:
            fl.machine_allows, fl.subprocess.Popen = allows, real
        self.assertEqual([todo for _, _, todo in seen], [0])
        self.assertEqual(sorted(dirty), sorted(self.base_keys))

    def test_a_harness_that_names_no_driver_stops_the_step_before_it_plans(self):
        seen, call = self.harness(0, driver="")
        allows, real = fl.machine_allows, fl.subprocess.Popen
        fl.machine_allows, fl.subprocess.Popen = lambda: True, call
        try:
            with self.assertRaises(RuntimeError) as failed:
                self.build(self.window, fl.GodotDraw(self.tmp.name, {}))
        finally:
            fl.machine_allows, fl.subprocess.Popen = allows, real
        self.assertIn("no GPU driver", str(failed.exception))
        self.assertEqual(self.store.db.execute("SELECT COUNT(*) FROM step WHERE name=?", (fl.STEP,)).fetchone()[0], 0)

    def test_a_machine_without_far_tiles_refuses_in_one_line_before_it_plans(self):
        self.use_base_store()
        allows = fl.machine_allows
        fl.machine_allows = lambda: False
        try:
            for plan_only in (False, True):
                with self.assertRaises(SystemExit) as failed:
                    built(self.base_world.reads(), fl.GodotDraw(self.tmp.name, {}), store=self.store, say=lambda line: None,
                          plan_only=plan_only)
                self.assertIn(fl.MACHINE_KEY, str(failed.exception))
                self.assertEqual(len(str(failed.exception).splitlines()), 1)
        finally:
            fl.machine_allows = allows

    def test_the_ground_pictures_and_their_import_settings_key_the_far_tiles(self):
        with tempfile.TemporaryDirectory() as project:
            for rel in land_table.GROUND_MAPS.values():
                os.makedirs(os.path.dirname(os.path.join(project, rel)), exist_ok=True)
                for name in (rel, rel + ".import"):
                    with open(os.path.join(project, name), "wb") as handle:
                        handle.write(name.encode())
            sums = fl.picture_sums(project)
            for rel in land_table.GROUND_MAPS.values():
                for name in (rel, rel + ".import"):
                    with open(os.path.join(project, name), "ab") as handle:
                        handle.write(b"x")
                    moved = fl.picture_sums(project)
                    self.assertNotEqual(moved, sums, name)
                    sums = moved
            os.remove(os.path.join(project, next(iter(land_table.GROUND_MAPS.values()))))
            with self.assertRaises(SystemExit):
                fl.picture_sums(project)

    def test_drawing_and_packing_are_two_steps(self):
        self.assertIn("bake.far.far_packed", manifest.STEP_CODE["far_levels"].stop)
        self.assertEqual(manifest.STEP_CODE["far_packed"].python, ("bake.far.far_packed",))


class Rules(unittest.TestCase):
    def test_the_drawn_tiles_are_terminal(self):
        readers = []
        for path in glob.glob(os.path.join(ROOT, "bake", "**", "*.py"), recursive=True):
            rel = os.path.relpath(path, ROOT)
            if rel in ("bake/far/far_levels.py", "bake/far/far_packed.py"):
                continue
            with open(path, encoding="utf-8") as handle:
                if re.search(r"far_levels\.(tile|drawn_by)|TileRecords\(\s*[\"']far_levels[\"']", handle.read()):
                    readers.append(rel)
        self.assertEqual(readers, [])

    def test_the_step_code_holds_every_file_the_producer_opens_and_no_placer_only_file(self):
        row = set(manifest.STEP_CODE["far_levels"].godot)
        producer = includes(manifest.FAR_PRODUCER)
        self.assertEqual(sorted(producer - row), [])
        placer = set()
        for path in glob.glob(os.path.join(ROOT, "src", "runtime", "world", "shaders", "land*.gdshader")):
            placer |= includes(os.path.relpath(path, ROOT))
        self.assertEqual(sorted((placer - producer) & row), [])
        self.assertIn(manifest.FAR_HARNESS, row)

    CLEARED = {"world.json", "height.bin", "classes.bin", "sea_mask.json", "sea_mask.bin", "faces.bin", "water.bin", "water_sheet.bin",
               "cover.bin", "surface_mask.bin", "height_fine.bin", "world.var", "sea_mask.var", "water.var", "water.json"}

    def test_the_far_step_reads_no_file_beyond_the_cleared_table(self):
        self.assertEqual(sorted(set(fl.FILE_READS) - self.CLEARED), [], "a far step file read is a ratchet: move the input to pieces")

    def test_the_undrawn_files_are_handed_when_present_and_never_keyed(self):
        self.assertEqual(sorted(set(fl.LOADED_UNDRAWN) & set(fl.FILE_READS)), [])
        handed = fl.Handed.__new__(fl.Handed)
        for name in fl.LOADED_UNDRAWN:
            with self.assertRaises(KeyError):
                handed.named(name)
        with tempfile.TemporaryDirectory() as release, tempfile.TemporaryDirectory() as jobs:
            open(os.path.join(release, "land_cells.bin"), "wb").close()
            fl.link_handed(release, jobs)
            linked = set(os.listdir(jobs))
            self.assertIn("land_cells.bin", linked)
            self.assertNotIn("cuts.bin", linked)
            self.assertTrue(set(fl.FILE_READS) <= linked)

    def test_a_file_outside_the_table_is_refused(self):
        handed = fl.Handed.__new__(fl.Handed)
        with self.assertRaises(KeyError):
            handed.named("paint.bin")

    def test_the_recipe_declares_every_file_the_step_reads_and_writes(self):
        from bake import recipe
        code = recipe.RELEASE_STEPS["8f"]
        read = {name for source, name in code.reads if source != "store" and (source, name) == recipe.world_file(name)}
        self.assertEqual(sorted((set(fl.FILE_READS) | set(fl.LOADED_UNDRAWN)) - read), [])
        self.assertEqual(sorted(name for name in code.writes if isinstance(name, str)), [flf.PART_NAME % index for index in range(flf.PARTS)])

    def test_the_parts_are_written_into_the_out_folder_alone(self):
        blobs = {(0, 0, 0): b"x" * 64}
        with tempfile.TemporaryDirectory() as folder:
            out = os.path.join(folder, "out")
            fl.export(out, blobs, lambda line: None)
            self.assertEqual(sorted(os.listdir(out)), [flf.PART_NAME % index for index in range(flf.PARTS)])
            self.assertEqual(os.listdir(folder), ["out"])

    def test_the_step_takes_its_input_and_output_folders_by_name(self):
        with self.assertRaises(SystemExit):
            fl.main([])

    def test_every_part_is_a_declared_output(self):
        for index in range(flf.PARTS):
            self.assertEqual(manifest.OUTPUTS[flf.PART_NAME % index], ("world", True))


if __name__ == "__main__":
    unittest.main()
