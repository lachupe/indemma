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
from bake import cover_field as cf, far_levels as fl, far_levels_file as flf, land_table, manifest  # noqa: E402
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


class Drawer:
    def __init__(self):
        self.calls = []

    def __call__(self, window, todo):
        self.calls.append(list(todo))
        out = {}
        for key in todo:
            level = fl.LEVELS[key[0]]
            side = flf.side_of(level)
            cover = np.frombuffer(fl.cover_pictures(window, key), np.uint8).reshape(cf.LAYERS, side, side, 4)
            out[key] = np.concatenate([cover[k % cf.LAYERS] for k in range(level["passes"])]).tobytes()
        return out, "test driver"


class FarLevels(unittest.TestCase):
    def setUp(self):
        from bake import store as store_mod
        self.tmp = tempfile.TemporaryDirectory()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        self.levels = fl.LEVELS
        fl.LEVELS = SMALL
        self.window = made_up(31, 70, 54, -23, -9)

    def tearDown(self):
        fl.LEVELS = self.levels
        self.tmp.cleanup()

    def build(self, window, draw):
        return fl.build(window, {}, all_land(), draw, store=self.store, say=lambda line: None)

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
        got = np.frombuffer(fl.cover_pictures(self.window, key), np.uint8).reshape(cf.LAYERS, side, side, 4)
        middle = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[1] * fl.span_of(level)
        rows = (np.arange(side) - level["apron"] + 0.5) * level["texel"] + key[2] * fl.span_of(level)
        want = cf.at_points(self.window, np.full(side, middle[3]), rows, land_table.FAR_FADE)
        self.assertTrue(np.array_equal(got[:, :, 3, :].transpose(1, 0, 2).reshape(side, cf.BYTES), want))

    def test_a_warm_run_starts_no_drawing_and_an_edit_redraws_only_the_tiles_its_window_reaches(self):
        draw = Drawer()
        first = self.build(self.window, draw)
        self.assertEqual(len(draw.calls), 1)
        self.assertEqual(sorted(first), sorted(fl.tiles_of(all_land())))
        again = Drawer()
        self.assertEqual(self.build(self.window, again), first)
        self.assertEqual(again.calls, [])
        edited = cf.Window(self.window.base.copy(), self.window.accent, self.window.region, self.window.left, self.window.top)
        edited.base[30, 40] = edited.base[30, 40] ^ 1
        once = Drawer()
        self.build(edited, once)
        self.assertEqual(len(once.calls), 1)
        self.assertLess(len(once.calls[0]), len(fl.tiles_of(all_land())))

    def test_the_packed_tiles_read_back_through_the_format(self):
        blobs = self.build(self.window, Drawer())
        with tempfile.TemporaryDirectory() as folder:
            flf.write(folder, SMALL, blobs)
            self.assertEqual(sorted(flf.read(folder)[1]), sorted(blobs))
            for key, blob in blobs.items():
                self.assertEqual(len(flf.passes_of(SMALL[key[0]], blob)), SMALL[key[0]]["passes"])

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
        self.assertIn("bake.far_packed", manifest.STEP_CODE["far_levels"].stop)
        self.assertEqual(manifest.STEP_CODE["far_packed"].python, ("bake.far_packed",))


class Rules(unittest.TestCase):
    def test_the_drawn_tiles_are_terminal(self):
        readers = []
        for path in glob.glob(os.path.join(ROOT, "bake", "**", "*.py"), recursive=True):
            rel = os.path.relpath(path, ROOT)
            if rel in ("bake/far_levels.py", "bake/far_packed.py"):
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
        text = open(os.path.join(ROOT, "bake", "far_levels.py"), encoding="utf-8").read()
        named = set(re.findall(r'"([\w.]+\.(?:bin|json|gz))"', text))
        self.assertEqual(sorted(named - set(fl.FILE_READS) - {"jobs.json", "driver.json"}), [])
        self.assertNotIn("read_bytes(", text.replace("self.world.read_bytes(name)", ""))

    def test_a_file_outside_the_table_is_refused(self):
        handed = fl.Handed.__new__(fl.Handed)
        with self.assertRaises(KeyError):
            handed.named("paint.bin")

    def test_every_part_is_a_declared_output(self):
        for index in range(flf.PARTS):
            self.assertEqual(manifest.OUTPUTS[flf.PART_NAME % index], ("world", True))


if __name__ == "__main__":
    unittest.main()
