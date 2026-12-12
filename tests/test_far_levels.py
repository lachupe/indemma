import glob
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import numpy as np  # noqa: E402
import shader_inputs  # noqa: E402
from bake.surface import cover_field as cf, land_table
from bake.far import far_levels as fl, far_levels_file as flf, far_packed
from bake.shared import manifest  # noqa: E402
from test_cover_field import made_up  # noqa: E402

SMALL = (flf.level(16, 8, 2, 4), flf.level(64, 8, 2, 4))
BOX = {"west": -23, "east": 46, "north": 9, "south": -44}


def all_land(box=BOX):
    return fl.Grid(np.ones((box["north"] - box["south"] + 1, box["east"] - box["west"] + 1), bool), box["west"], -box["north"])


def includes(path):
    found, todo = {path}, [path]
    while todo:
        text = shader_inputs.strip_comments(open(os.path.join(ROOT, todo.pop()), encoding="utf-8").read())
        for rel in re.findall(r'#include\s+"res://([^"]+)"', text):
            if rel not in found:
                found.add(rel)
                todo.append(rel)
    return found


def json_tiles(command):
    import json
    jobs = next(part.split("=", 1)[1] for part in command if part.startswith("--jobs="))
    with open(os.path.join(jobs, "jobs.json")) as handle:
        return len(json.load(handle)["tiles"])


class Drawer:
    def __init__(self, most=None):
        self.calls = []
        self.most = most

    def __call__(self, window, todo):
        self.calls.append(list(todo))
        out = {}
        for key in todo[:self.most]:
            level = fl.LEVELS[key[0]]
            side = flf.side_of(level)
            cover = np.frombuffer(fl.cover_pictures(window, key), np.uint8).reshape(cf.DRAWN_LAYERS, side, side, 4)
            out[key] = np.concatenate([cover[k % cf.DRAWN_LAYERS] for k in range(level["passes"])]).tobytes()
        return out, "test driver", "" if self.most is None else "stopped after %d" % self.most


def tagged_rect(x, y, w=1.0, h=1.0):
    return {"#": "r2", "v": [x - 0.5, y - 0.5, w, h]}


def made_rows():
    rooms = {str(n): {"k": n, "z": 0, "r": tagged_rect(BOX["west"] + 3 + n * 7, BOX["north"] - 2 - n * 5), "tt": [0.5, 0.5, 0.5, 1.0]}
             for n in range(8)}
    rooms["up"] = {"k": 99, "z": 1, "r": tagged_rect(BOX["west"] + 10, BOX["north"] - 10)}
    feet = {"hall": {"cells": [{"#": "v3i", "v": [BOX["west"] + 40, BOX["north"] - 30, 0]}], "kind": 2, "watch": ["0"]}}
    paths = {"0-1": {"from": "0", "to": "1", "cells": [{"#": "v2i", "v": [BOX["west"] + 5, BOX["north"] - 4]}]}}
    return {"rooms": rooms, "feet": feet, "paths": paths, "paths_drawn": True}


def made_water():
    return {"reaches": [{"id": 1, "level": 2.0}, {"id": 2, "level": 1.5}, {"id": 3, "level": 9.0}],
            "steps": [{"upper": 1, "lower": 2, "drop": 0.5}]}


class World:
    def __init__(self, window):
        rng = np.random.default_rng(12)
        cols, rows = BOX["east"] - BOX["west"] + 1, BOX["north"] - BOX["south"] + 1
        self.window = window
        self.height = rng.random((rows * 2, cols * 2)).astype(np.float16)
        self.labels = np.zeros((rows * 4, cols * 4), np.int32)
        self.labels[4:12, 4:40] = 1
        self.labels[180:190, 240:260] = 3
        self.runs = np.array([[5, 4, 30, 1], [6, 8, 4, -2], [185, 250, 6, 3]], np.int32)
        self.values = np.arange(40, dtype=np.float16)
        self.rows = made_rows()
        self.water = made_water()
        self.shared = {"spec.world": "a"}

    def reads(self):
        left, top = BOX["west"], -BOX["north"]
        return fl.Reads(all_land(), self.window, {"height": fl.Grid(self.height, left, top, 2), "water": fl.Grid(self.labels, left, top, 4)},
                        fl.Runs(self.runs, self.values, left, top, 4), fl.Rows(self.rows), fl.Water(self.water), self.shared)


class FarLevels(unittest.TestCase):
    def setUp(self):
        from bake.shared import store as store_mod
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.levels = fl.LEVELS
        fl.LEVELS = SMALL
        self.window = made_up(31, 70, 54, -23, -9)

    def tearDown(self):
        fl.LEVELS = self.levels
        self.tmp.cleanup()

    def build(self, window, draw):
        return fl.build(World(window).reads(), draw, store=self.store, say=lambda line: None)

    def redrawn(self, world):
        once = Drawer()
        fl.build(world.reads(), once, store=self.store, say=lambda line: None)
        return once.calls[0] if once.calls else []

    def test_tiles_cover_the_box_in_absolute_keys(self):
        e0, e1 = fl.CELL * BOX["west"] - fl.CELL / 2, fl.CELL * (BOX["east"] + 1) - fl.CELL / 2
        s0 = fl.CELL * -BOX["north"] - fl.CELL / 2
        for index, level in enumerate(SMALL):
            span = fl.span_of(level)
            keys = [k for k in fl.tiles_of(all_land()) if k[0] == index]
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
        self.assertLess(len(keys), len(fl.tiles_of(all_land())))

    def test_the_far_cover_is_the_field_at_the_far_fade_on_texel_middles(self):
        key = (0, -1, 0)
        level = SMALL[0]
        side = flf.side_of(level)
        got = np.frombuffer(fl.cover_pictures(self.window, key), np.uint8).reshape(cf.DRAWN_LAYERS, side, side, 4)
        middle = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[1] * fl.span_of(level)
        rows = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[2] * fl.span_of(level)
        want = cf.at_points(self.window, np.full(side, middle[3]), rows, land_table.FAR_FADE)
        self.assertTrue(np.array_equal(got[:, :, 3, :].transpose(1, 0, 2).reshape(side, cf.DRAWN_BYTES), want[:, :cf.DRAWN_BYTES]))

    def test_a_warm_run_starts_no_drawing_and_an_edit_redraws_only_the_tiles_its_window_reaches(self):
        world = World(self.window)
        draw = Drawer()
        first = fl.build(world.reads(), draw, store=self.store, say=lambda line: None)
        self.assertEqual(len(draw.calls), 1)
        self.assertEqual(sorted(first), sorted(fl.tiles_of(all_land())))
        self.assertEqual(self.redrawn(world), [])
        every = len(fl.tiles_of(all_land()))
        edits = {
            "cover": lambda w: w.window.base.__setitem__((30, 40), w.window.base[30, 40] ^ 1),
            "height": lambda w: w.height.__setitem__((60, 70), 7.0),
            "fine water": lambda w: w.labels.__setitem__((100, 100), 2),
            "sheet": lambda w: w.values.__setitem__(slice(0, 1), 3.0),
            "room": lambda w: w.rows["rooms"]["5"].__setitem__("tt", [0.1, 0.2, 0.3, 1.0]),
            "foot": lambda w: w.rows["feet"]["hall"].__setitem__("kind", 3),
            "reach": lambda w: w.water["reaches"][2].__setitem__("level", 9.5),
        }
        for name, edit in edits.items():
            world.window = cf.Window(world.window.base.copy(), world.window.accent, world.window.region, world.window.left, world.window.top)
            world.values = world.values.copy()
            edit(world)
            redrawn = self.redrawn(world)
            self.assertTrue(0 < len(redrawn) < every, "%s: %d of %d tiles" % (name, len(redrawn), every))
        world.rows["rooms"]["new"] = {"k": -1, "z": 0, "r": tagged_rect(BOX["west"] + 60, BOX["north"] - 40)}
        for record in world.rows["rooms"].values():
            record["k"] = record["k"] + 1
        renumbered = self.redrawn(world)
        self.assertTrue(0 < len(renumbered) < every, "a room added renumbers every rank: %d of %d tiles" % (len(renumbered), every))
        world.rows["rooms"]["up"]["tt"] = [0.0, 0.0, 0.0, 1.0]
        self.assertEqual(self.redrawn(world), [], "a room off the ground storey is no input")
        world.shared = {"spec.world": "b"}
        self.assertEqual(len(self.redrawn(world)), every)

    def test_a_harness_that_stops_keeps_what_it_drew_and_the_rerun_draws_the_rest(self):
        world = World(self.window)
        every = fl.tiles_of(all_land())
        with self.assertRaises(RuntimeError) as stopped:
            fl.build(world.reads(), Drawer(most=10), store=self.store, say=lambda line: None)
        self.assertIn("stopped after 10", str(stopped.exception))
        rest = Drawer()
        blobs = fl.build(world.reads(), rest, store=self.store, say=lambda line: None)
        self.assertEqual(sorted(rest.calls[0]), sorted(every[10:]))
        self.assertEqual(sorted(blobs), sorted(every))

    def test_the_packed_tiles_read_back_through_the_format(self):
        blobs = self.build(self.window, Drawer())
        with tempfile.TemporaryDirectory() as folder:
            flf.write(folder, SMALL, blobs)
            self.assertEqual(sorted(flf.read(folder)[1]), sorted(blobs))
            for key, blob in blobs.items():
                self.assertEqual(len(flf.passes_of(SMALL[key[0]], blob)), SMALL[key[0]]["passes"])

    def test_a_new_packing_rule_repacks_every_tile_and_redraws_none(self):
        world = World(self.window)
        first = fl.build(world.reads(), Drawer(), store=self.store, say=lambda line: None)
        rule = far_packed.MIP_RULE
        far_packed.MIP_RULE = rule + " changed"
        packed = []
        pack = far_packed.pack_drawn
        far_packed.pack_drawn = lambda level, raw: packed.append(1) or pack(level, raw)
        try:
            self.assertEqual(self.redrawn(world), [])
            self.assertEqual(len(packed), len(first))
        finally:
            far_packed.MIP_RULE, far_packed.pack_drawn = rule, pack

    def test_the_harness_runs_on_the_table_method_with_time_for_every_tile(self):
        first = self.build(self.window, Drawer())
        edited = cf.Window(self.window.base.copy(), self.window.accent, self.window.region, self.window.left, self.window.top)
        edited.base[30, 40] = edited.base[30, 40] ^ 1
        seen = []
        allows, call = fl.machine_allows, fl.subprocess.call
        fl.machine_allows = lambda: True
        fl.subprocess.call = lambda command, cwd=None, env=None: seen.append((command, env, json_tiles(command))) or 7
        try:
            with self.assertRaises(RuntimeError):
                self.build(edited, fl.godot_draw(self.tmp.name, {}))
        finally:
            fl.machine_allows, fl.subprocess.call = allows, call
        self.assertTrue(first)
        self.assertEqual(len(seen), 1)
        command, env, todo = seen[0]
        self.assertIn("--method=" + land_table.FAR_METHOD, command)
        self.assertGreater(todo, 0)
        self.assertGreaterEqual(int(env["GODOT_SLOT_TIMEOUT"]), fl.harness_seconds(todo))
        self.assertIn("--timeout=%d" % fl.harness_seconds(todo), command)

    def test_a_machine_without_far_tiles_replays_and_fails_only_on_a_tile_to_draw(self):
        first = self.build(self.window, Drawer())
        allows = fl.machine_allows
        fl.machine_allows = lambda: False
        try:
            self.assertEqual(self.build(self.window, fl.godot_draw(self.tmp.name, {})), first)
            edited = cf.Window(self.window.base.copy(), self.window.accent, self.window.region, self.window.left, self.window.top)
            edited.base[30, 40] = edited.base[30, 40] ^ 1
            with self.assertRaises(SystemExit) as failed:
                self.build(edited, fl.godot_draw(self.tmp.name, {}))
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
            if re.search(r"far_levels\.(tile|drawn_by)|TileRecords\(\s*[\"']far_levels[\"']", open(path, encoding="utf-8").read()):
                readers.append(rel)
        self.assertEqual(readers, [])

    def test_the_step_code_holds_every_file_the_producer_opens_and_no_placer_only_file(self):
        row = set(manifest.STEP_CODE["far_levels"].godot)
        producer = includes(manifest.FAR_PRODUCER)
        self.assertEqual(sorted(producer - row), [])
        placer = set()
        for path in glob.glob(os.path.join(ROOT, "src", "runtime", "world", "shaders", "world_terrain_sampled*.gdshader")):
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
