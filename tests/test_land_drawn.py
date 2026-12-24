# tier: fast
import json
import os
import re
import sys
import tempfile
import unittest
import zlib
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tests"))
import numpy as np  # noqa: E402
import test_land_bind  # noqa: E402
from bake.far import far_geometry as geo, far_levels as fl, far_levels_file as flf, land_drawn, land_shown  # noqa: E402
from bake.shared import code_ran, manifest, pool_size, store as store_mod  # noqa: E402
from bake.land_inputs import land_inputs  # noqa: E402
from bake.surface import cover_field, land_table  # noqa: E402
from far_draw_fake import Drawer, built  # noqa: E402
from test_cover_field import made_up  # noqa: E402
from test_far_levels import BOX, World  # noqa: E402

SIDE = 32
NONE = land_drawn.NO_ID


def word(first, second, ratio=1.0):
    packed = first | second << land_drawn.ID_BITS | int(round((ratio - 0.5) * 2.0 * land_drawn.RATIO_STEPS)) << land_drawn.RATIO_AT
    return [land_drawn.WORD_FLOOR + (packed >> (land_drawn.WORD_BITS * k) & 127) for k in range(3)]


def painted(height=SIDE, side=SIDE):
    held = np.zeros((land_drawn.PASSES, height, side, 4), np.uint8)
    held[1, ..., :3], held[1, ..., 3] = word(NONE, NONE), 255
    return held


def reduced(held, tone_texel=2):
    return land_drawn.reduce(held.tobytes(), held.shape[2], tone_texel)


class Reduce(unittest.TestCase):
    def test_the_tone_is_the_mean_in_linear_light(self):
        held = painted()
        held[0, :, ::2, :3] = 255
        self.assertTrue((reduced(held).tone[..., :3] == 188).all())

    def test_one_colour_comes_back_as_itself(self):
        for value in range(256):
            held = painted()
            held[0, ..., :3] = value
            self.assertTrue((reduced(held).tone[..., :3] == value).all(), value)

    def test_a_lone_material_is_one_id_with_the_whole_texel(self):
        held = painted()
        held[1, ..., :3] = word(5, NONE)
        made = reduced(held)
        self.assertEqual(made.ids, [5])
        self.assertTrue((made.shares == 255).all())

    def test_ratio_one_gives_one_id_though_the_word_names_two(self):
        held = painted()
        held[1, ..., :3] = word(9, 4, 1.0)
        self.assertEqual(reduced(held).ids, [9])

    def test_a_ratio_shares_the_texel_between_its_two_ids(self):
        held = painted()
        held[1, ..., :3] = word(9, 4, 0.5 + 16 / 62.0)
        made = reduced(held)
        self.assertEqual(made.ids, [4, 9])
        self.assertTrue(np.array_equal(made.shares[:, 0, 0], [62, 193]))

    def test_the_shares_of_a_texel_sum_to_what_is_covered(self):
        rng = np.random.default_rng(7)
        held = painted()
        covered = rng.random((SIDE, SIDE)) < 0.7
        for y, x in np.argwhere(covered):
            first, second = rng.choice(28, 2, replace=False)
            held[1, y, x, :3] = word(int(first), int(second), rng.uniform(0.5, 1.0))
        made = reduced(held)
        part = covered.reshape(SIDE // 4, 4, SIDE // 4, 4).mean((1, 3))
        self.assertTrue(np.array_equal(made.shares.astype(int).sum(0), np.floor(part * 255 + 0.5).astype(int)))
        self.assertEqual(made.ids, sorted(made.ids))

    def test_every_channel_lands_in_its_own_place(self):
        held = painted(height=16)
        for at, value in enumerate((10, 20, 30, 40)):
            held[2, ..., at] = value
        held[0, ..., 3] = 50
        for at, value in enumerate((60, 70, 80, 90)):
            held[3, ..., at] = value
        made = reduced(held)
        self.assertEqual(made.facts.shape, (4, 8, 4))
        self.assertEqual(made.tone.shape, (2, 4, 4))
        self.assertEqual(made.marks.shape, (2, 4, 4))
        self.assertEqual(made.facts[0, 0].tolist(), [10, 20, 30, 40])
        self.assertEqual(int(made.tone[0, 0, 3]), 60)
        self.assertEqual(made.marks[0, 0].tolist(), [70, 90, 50, 80])

    def test_the_tone_may_be_kept_at_one_unit(self):
        self.assertEqual(reduced(painted(), 1).tone.shape, (8, 8, 4))

    def test_a_picture_cut_short_is_refused(self):
        with self.assertRaises(ValueError):
            land_drawn.reduce(painted().tobytes()[:-4], SIDE, 2)

    def test_a_piece_reads_back_as_it_was_packed(self):
        rng = np.random.default_rng(3)
        for tone_texel in (1, 2):
            held = rng.integers(0, 256, (land_drawn.PASSES, 16, SIDE, 4), np.uint8)
            made = reduced(held, tone_texel)
            back = land_drawn.unpack(land_drawn.pack(made))
            self.assertEqual((back.ids, back.tone_texel), (made.ids, tone_texel))
            for name in ("shares", "facts", "tone", "marks"):
                self.assertTrue(np.array_equal(getattr(back, name), getattr(made, name)), name)


class Resume(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        rows = {} if land_drawn.STEP in manifest.STEP_CODE else {land_drawn.STEP: manifest.StepCode(("bake.far.land_drawn",), (), (), (), ())}
        for patch in (mock.patch.dict(os.environ, {pool_size.ENV: "1"}), mock.patch.dict(manifest.STEP_CODE, rows),
                      mock.patch.object(fl, "PLACE", geo.level(land_drawn.TEXEL, 64, land_drawn.PASSES, 16)),
                      mock.patch.object(fl, "LEVELS", (flf.level(64, 8, 2, 4),))):
            patch.start()
            self.addCleanup(patch.stop)
        self.world = World(made_up(31, 70, 54, -23, -9))
        self.world.arrays["classes"][0][..., :3] = 0
        self.cuts = np.zeros(tuple(8 * n for n in (BOX["north"] - BOX["south"] + 1, BOX["east"] - BOX["west"] + 1)), np.uint8)

    def near(self, world):
        classes = world.arrays["classes"][0]
        rng = np.random.default_rng(2)
        shape = tuple(8 * n for n in (BOX["north"] - BOX["south"] + 1, BOX["east"] - BOX["west"] + 1))
        points = land_shown.Points(BOX, rng.random(shape).astype(np.float16), self.cuts, rng.integers(0, 256, shape + (2,), np.uint8),
                                   np.full(shape, land_shown.DRY, np.float32))
        feet = [land_shown.Footprint("space:a", (1.0, -9.0, 1.0, 1.0), "FOREST"), land_shown.Footprint("space:b", (9.0, -9.0, 1.0, 1.0), "FIELD")]
        reads = world.reads()
        return reads, fl.NearLand(reads, points, classes, feet, BOX, [(4, 6), (20, 6), (36, 6)])

    def draw(self, world, drawer):
        reads, near = self.near(world)
        return built(reads, drawer, store=self.store, say=lambda line: None, near=near)

    def kept(self):
        reader = self.store.reader()
        return {kind: reader.all_bytes(kind) for kind in (land_drawn.STEP + ".tile", land_drawn.MINI, land_drawn.MINI_BOX)}

    def near_keys(self, drawer):
        return [key for key in drawer.calls[0] if isinstance(key, str)] if drawer.calls else []

    def test_one_run_draws_the_far_tiles_then_the_near_then_the_changed_miniatures(self):
        drawer = Drawer()
        self.draw(self.world, drawer)
        self.assertEqual(len(drawer.calls), 1)
        kinds = [isinstance(key, str) for key in drawer.calls[0]]
        self.assertEqual(kinds, sorted(kinds))
        self.assertEqual(self.near_keys(drawer), ["4_6", "20_6", "36_6", "space:a"])
        kept = self.kept()
        self.assertEqual(set(kept[land_drawn.STEP + ".tile"]), {"4_6", "20_6", "36_6"})
        self.assertEqual(sorted(kept[land_drawn.MINI]), ["space:a"])
        self.assertEqual(sorted(kept[land_drawn.MINI_BOX]), ["space:a"])
        self.assertEqual(land_drawn.unpack(kept[land_drawn.STEP + ".tile"]["4_6"]).facts.shape, (24, 24, 4))
        again = Drawer()
        self.draw(self.world, again)
        self.assertEqual(again.calls, [])

    def test_a_stopped_run_keeps_its_finished_tiles(self):
        far = len(fl.tiles_of(self.world.reads().land))
        for stop, left in ((far + 2, ["36_6", "space:a"]), (1, ["space:a"])):
            with self.assertRaises(RuntimeError):
                self.draw(self.world, Drawer(most=stop))
            rest = Drawer(most=0)
            with self.assertRaises(RuntimeError):
                self.draw(self.world, rest)
            self.assertEqual(rest.calls, [left])
        self.draw(self.world, Drawer())
        kept = self.kept()
        self.store = store_mod.Store(os.path.join(self.tmp.name, "cold.sqlite"))
        self.draw(self.world, Drawer())
        self.assertEqual(self.kept(), kept)

    def test_only_the_tiles_over_a_changed_input_are_drawn_again(self):
        self.draw(self.world, Drawer())
        after = self.world.copy()
        after.cell("fields.roads", 20, -6)[...] ^= 1
        drawer = Drawer()
        self.draw(after, drawer)
        self.assertEqual(self.near_keys(drawer), ["20_6"])

    def test_only_the_near_tiles_over_a_changed_cut_are_drawn_again(self):
        self.draw(self.world, Drawer())
        self.cuts[8 * (BOX["north"] + 6), 8 * (20 - BOX["west"])] = 1
        drawer = Drawer()
        self.draw(self.world, drawer)
        self.assertEqual(drawer.calls, [["20_6"]])

    def test_a_near_tile_is_handed_the_fields_own_grass(self):
        _, near = self.near(self.world)
        corner, units = fl.tile_place((20, 6))
        side = geo.side_of(fl.PLACE)
        cells = fl.near_window(corner, units)[2]
        raw = zlib.decompress(near.given(corner, units))
        self.assertEqual(len(raw), side * side * 4 * 6 + (8 * cells) ** 2 * 15)
        grass = np.frombuffer(raw, np.uint8)[side * side * 4 * 5:side * side * 4 * 6].reshape(-1, 4)
        along = (np.arange(side) + 0.5) * fl.PLACE["texel"]
        east, south = np.meshgrid(corner[0] + along, corner[1] + along)
        want = cover_field.at_points(self.world.window, east, south, land_table.NEAR_FADE)[:, cover_field.GRASS_AT:cover_field.GRASS_AT + 4]
        self.assertTrue(want.any())
        self.assertTrue(np.array_equal(grass, want))

    def test_the_code_that_reduced_a_miniature_is_the_tiles_own_too(self):
        self.draw(self.world, Drawer())
        for step in (land_drawn.STEP, land_drawn.MINI):
            state = self.store.db.execute("SELECT code FROM step WHERE name=?", (step,)).fetchone()[0]
            recorded = code_ran.load(self.store.reader(), step, state.partition("|")[0])
            for name in ("land_drawn.py", "cover_field.py"):
                self.assertTrue(any(path.endswith(name) for path in recorded), "%s %s" % (step, name))

    def test_a_miniature_that_changes_no_class_is_not_drawn_and_its_old_piece_goes(self):
        self.draw(self.world, Drawer())
        reads, near = self.near(self.world)
        near.minis = []
        built(reads, Drawer(), store=self.store, say=lambda line: None, near=near)
        self.assertEqual(self.kept()[land_drawn.MINI], {})


class Drawing:
    def __init__(self, jobs, driver):
        self.jobs, self.stopped, self.most = jobs, False, 0
        with open(os.path.join(jobs, "jobs.json"), encoding="utf-8") as handle:
            self.left = json.load(handle)["tiles"]
        with open(os.path.join(jobs, "driver.json"), "w", encoding="utf-8") as handle:
            json.dump({"driver": driver}, handle)

    def poll(self):
        self.stopped = os.path.exists(os.path.join(self.jobs, "stop"))
        if self.stopped or not self.left:
            return 1 if self.stopped else 0
        self.most = max(self.most, sum(name.startswith("cover_") for name in os.listdir(self.jobs)))
        name = self.left[0]["name"]
        if os.path.exists(os.path.join(self.jobs, "cover_%s.bin" % name)):
            fl.publish(os.path.join(self.jobs, "drawn_%s.bin" % name), name.encode())
            self.left.pop(0)
        return None

    def wait(self, timeout=None):
        return self.poll()


class Handover(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.kept, self.runs = [], []
        for patch in (mock.patch.dict(os.environ, {pool_size.ENV: "1"}), mock.patch.object(fl, "machine_allows", lambda: True),
                      mock.patch.object(fl, "link_handed", lambda source, jobs: None), mock.patch.object(fl, "POLL_S", 0.0),
                      mock.patch.object(fl.keyed_table, "hand", lambda parts: None), mock.patch.object(fl.keyed_table, "godot_parts", lambda *a: [])):
            patch.start()
            self.addCleanup(patch.stop)

    def run_on(self, driver, size=None):
        def start(command, cwd=None, env=None):
            self.runs.append(Drawing(next(part.split("=", 1)[1] for part in command if part.startswith("--jobs=")), driver))
            return self.runs[-1]
        rows = [fl.Row(n, "row_%d" % n, {"name": "row_%d" % n}, size or len("row_%d" % n), lambda: b"given", bytes.upper, self.kept.append) for n in range(30)]
        feed = fl.Feed(os.path.join(self.tmp.name, "jobs"), rows, "planned")
        with mock.patch.object(fl.subprocess, "Popen", start):
            return feed, fl.GodotDraw(self.tmp.name, {}, lambda line: None)(feed)

    def test_every_row_is_given_kept_and_cleared_while_the_drawing_runs(self):
        feed, (driver, failure) = self.run_on("planned")
        feed.take()
        self.assertEqual((driver, failure, feed.left), ("planned", "", []))
        self.assertEqual(self.kept, [b"ROW_%d" % n for n in range(30)])
        self.assertLessEqual(self.runs[0].most, fl.AHEAD)
        self.assertEqual([name for name in os.listdir(feed.folder) if name.startswith(("cover_", "drawn_"))], [])

    def test_a_drawing_on_another_driver_is_stopped_and_nothing_of_it_kept(self):
        feed, (driver, failure) = self.run_on("other")
        self.assertTrue(self.runs[0].stopped)
        self.assertEqual((driver, self.kept, len(feed.left)), ("other", [], 30))
        self.assertTrue(failure)

    def test_a_picture_of_the_wrong_size_stops_the_drawing(self):
        feed, (_, failure) = self.run_on("planned", size=1)
        self.assertTrue(self.runs[0].stopped)
        self.assertTrue(failure)
        self.assertEqual(self.kept, [])


def number(rel, name):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return float(re.search(r"^const %s: \w+ = ([\d.]+)" % name, handle.read(), re.M).group(1))


class Rows(unittest.TestCase):
    def test_the_near_points_stand_as_far_apart_as_the_rings_the_live_painter_draws_on(self):
        finest = number("src/runtime/world/land_rings.gd", "FINEST")
        self.assertEqual(fl.CELL / number("src/shared/map/world_surface.gd", "FINE_PER_CELL"), finest)
        self.assertEqual(fl.CELL / land_shown.POINTS, finest)
        self.assertGreaterEqual(finest, fl.PLACE["texel"])

    def test_every_input_of_the_place_painter_is_bound_pinned_or_left(self):
        known = (test_land_bind.binder_names() | set(land_inputs.PALETTE) | set(land_table.FAR_UNBOUND) | {"bake_pass"}
                 | set().union(land_table.BAKE_SET, land_table.FAR_SET, land_table.PLACE_SET, land_table.FAR_GLOBALS, land_table.PLACE_GLOBALS))
        self.assertEqual(sorted(test_land_bind.producer_uniforms("bake/land_painter/land_tone.gdshader") - known), [])

    def test_the_near_window_holds_three_cells_round_every_tile(self):
        for key in ((23, 4), (-3, -7), (0, 0)):
            corner, units = fl.tile_place(key)
            left, top, cells = fl.near_window(corner, units)
            self.assertEqual(cells, 23)
            for first, at in ((left, corner[0]), (top, corner[1])):
                self.assertGreaterEqual(at - (first * fl.CELL - fl.CELL / 2), 3 * fl.CELL)
                self.assertGreaterEqual((first + cells) * fl.CELL - fl.CELL / 2 - (at + units[0]), 3 * fl.CELL)


if __name__ == "__main__":
    unittest.main()
