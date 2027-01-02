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
from far_draw_fake import Drawer, built  # noqa: E402
from test_cover_field import made_up  # noqa: E402
from test_far_levels import BOX, World  # noqa: E402

from bake.far import far_geometry as geo  # noqa: E402
from bake.far import far_levels as fl
from bake.far import far_levels_file as flf
from bake.far import land_drawn, land_shown
from bake.land_inputs import land_inputs  # noqa: E402
from bake.shared import code_ran, manifest, pool_size  # noqa: E402
from bake.shared import store as store_mod
from bake.surface import cover_field, land_table  # noqa: E402

SIDE = 32
NONE = land_drawn.WORD_NONE
UNITS = (SIDE / 4.0, SIDE / 4.0)
MINI_BOX = {"west": -3, "east": 26, "south": -5, "north": 14}


def word(first, second=NONE, ratio=1.0):
    return [land_drawn.WORD_FLOOR + first, land_drawn.WORD_FLOOR + second, land_drawn.WORD_FLOOR + int(round(land_drawn.WORD_STEPS * ratio))]


def passes_of(rooms=True, units=UNITS):
    held = {}
    for row in land_drawn.draws(rooms):
        height, width = int(units[1] / row["texel"]), int(units[0] / row["texel"])
        held[row["name"]] = np.zeros((height, width, 4), np.uint8)
    held["N2"][..., :3] = word(NONE)
    return held


def one(name, passes, units=UNITS, rooms=True):
    row = next(row for row in land_drawn.reduces(units, rooms) if row["name"] == name)
    return land_drawn.reduce_one(row, passes)


class Reduce(unittest.TestCase):
    def test_the_tone_is_the_mean_in_linear_light(self):
        held = passes_of()
        held["N0"][:, ::2, :3] = 255
        self.assertTrue((one("near", held)[..., :3] == 188).all())

    def test_one_colour_comes_back_as_itself(self):
        for value in range(256):
            held = passes_of()
            held["C0"][..., :3] = value
            self.assertTrue((one("far", held)[..., :3] == value).all(), value)

    def test_the_near_tone_is_made_at_half_a_unit_and_the_far_at_one(self):
        held = passes_of()
        self.assertEqual(one("near", held).shape[:2], (int(2 * UNITS[1]), int(2 * UNITS[0])))
        self.assertEqual(one("far", held).shape[:2], (int(UNITS[1]), int(UNITS[0])))

    def test_the_near_tone_is_never_drawn_coarser_than_a_sixteenth(self):
        for rooms in (True, False):
            self.assertEqual({row["name"]: row["texel"] for row in land_drawn.draws(rooms)}["N0"], 0.0625)

    def test_a_lone_material_is_one_id_with_the_whole_texel(self):
        held = passes_of()
        held["N2"][..., :3] = word(5)
        made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)
        self.assertEqual(made.ids, [5])
        self.assertTrue((made.shares == 255).all())

    def test_ratio_one_gives_one_id_though_the_word_names_two(self):
        held = passes_of()
        held["N2"][..., :3] = word(9, 4, 1.0)
        made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)
        self.assertEqual(made.ids, [9])

    def test_a_ratio_shares_the_texel_between_its_two_ids(self):
        held = passes_of()
        held["N2"][..., :3] = word(9, 4, 0.75)
        made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)
        self.assertEqual(made.ids, [4, 9])
        self.assertTrue(np.array_equal(made.shares[:, 0, 0], [64, 191]))

    def test_the_shares_of_a_texel_sum_to_what_is_covered(self):
        rng = np.random.default_rng(7)
        held = passes_of()
        size = held["N2"].shape[0]
        covered = rng.random((size, size)) < 0.7
        for y, x in np.argwhere(covered):
            first, second = rng.choice(28, 2, replace=False)
            held["N2"][y, x, :3] = word(int(first), int(second), rng.uniform(0.5, 1.0))
        pictures = land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True))
        made = land_drawn.drawn_of(pictures, True)
        self.assertTrue(np.array_equal(made.shares.astype(int).sum(0), pictures["covered"][..., 0]))
        self.assertEqual(made.ids, sorted(made.ids))

    def test_an_id_beyond_the_material_rows_stops_the_bake(self):
        held = passes_of()
        held["N2"][..., :3] = word(land_drawn.MATERIAL_ROWS)
        with self.assertRaises(ValueError):
            land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)

    def test_a_turned_crops_id_reaches_the_drawn_tile(self):
        turned = max(land_drawn.MATERIALS)
        held = passes_of()
        held["N2"][..., :3] = word(turned)
        made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)
        self.assertEqual(made.ids, [turned])

    def test_every_crop_and_way_has_a_material_of_its_own(self):
        named = [ids[way] for ids in land_drawn.CROP_IDS for way in range(land_drawn.ROW_WAYS)]
        self.assertLess(max(named), land_drawn.WORD_PICTURES * 4)
        turned = [k for k in set(named) if k >= land_drawn.TURNED_FIRST]
        self.assertEqual(len(turned), len(land_drawn.STRIPED) * (land_drawn.ROW_WAYS - 1))
        self.assertEqual(len({k for k in named if k < land_drawn.MATERIAL_ROWS}), len(land_drawn.CROP_IDS))

    def test_the_owner_of_a_texel_is_the_one_most_samples_name(self):
        held = passes_of()
        held["N0"][..., 3] = 5
        held["N0"][:5, :16, 3] = 2
        got = one("owner", held)
        self.assertEqual(int(got[0, 0, 0]), 5)
        held["N0"][:10, :16, 3] = 2
        self.assertEqual(int(one("owner", held)[0, 0, 0]), 2)

    def test_the_cliff_is_the_colour_of_the_sheer_samples_only(self):
        held = passes_of()
        held["N4"][..., :3] = 200
        held["N4"][:16, :16, :3] = 40
        held["N4"][:16, :16, 3] = 255
        got = one("cliff", held)
        self.assertEqual(got[0, 0, 3], 255)
        self.assertTrue((got[0, 0, :3] == 40).all())
        self.assertEqual(got[3, 3, 3], 0)

    def test_a_sheer_texel_colours_the_texels_round_it_and_nothing_farther(self):
        weight = np.zeros((20, 20), np.uint8)
        weight[10, 10] = 255
        colour = np.full((20, 20, 3), 90, np.uint8)
        far = np.full((20, 20, 3), 7, np.uint8)
        got = land_drawn.cliff_of(colour, weight, far)
        self.assertTrue((got[10, 10 + land_drawn.CLIFF_SPREAD] == 90).all())
        self.assertTrue((got[10, 10 + land_drawn.CLIFF_SPREAD + 1] == 7).all())

    def test_spot_shares_add_by_kind(self):
        held = passes_of()
        held["C4"][..., :] = 0
        held["C4"][..., 0] = 3 * 255 // land_drawn.SPOT_STEPS
        held["C4"][..., 1] = 5 * 255 // land_drawn.SPOT_STEPS
        held["C5"][..., 0] = 100
        held["C5"][..., 1] = 50
        pictures = land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True))
        made = land_drawn.drawn_of(pictures, True)
        self.assertEqual(sorted(made.spots), [3, 5])
        self.assertTrue((made.spots[3] == 100).all() and (made.spots[5] == 50).all())

    def test_a_ratio_of_two_tones_over_the_bare_one(self):
        held = passes_of()
        held["N0"][..., :3] = 100
        held["C7"][..., :3] = 90
        held["C8"][..., :3] = 110
        got = one("crown", held)
        self.assertTrue((np.abs(got[..., 0].astype(int) - round(255 * 20 / 100)) <= 1).all())

    def test_reach_is_how_much_of_the_tone_the_halved_cover_takes_away(self):
        held = passes_of()
        held["C0"][..., :3] = 100
        held["C12"][..., :3] = 75
        held["C6"][..., 0] = 255
        got = one("reach_far", held)
        self.assertTrue((np.abs(got[..., 0].astype(int) - 128) <= 1).all())

    def test_every_channel_lands_in_its_own_place(self):
        held = passes_of()
        held["N3"][..., :] = (10, 20, 30, 40)
        held["C2"][..., :] = (50, 60, 70, 80)
        held["C3"][..., :] = (90, 100, 110, 120)
        held["C6"][..., :] = (255, 130, 0, 255)
        held["N4"][..., 3] = 255
        made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, True)), True)
        self.assertEqual(made.facts[0, 0].tolist(), [10, 20, 30, 40])
        self.assertEqual(made.marks_a[0, 0, [0, 1]].tolist(), [50, 60])
        self.assertEqual(made.marks_b[0, 0].tolist(), [90, 100, 70, 110])
        self.assertEqual(made.told[0, 0, [2, 3]].tolist(), [130, 80])
        self.assertEqual(int(made.stony[0, 0]), 120)
        self.assertTrue((made.sheer == 255).all())
        self.assertEqual(made.near.shape, (int(2 * UNITS[1]), int(2 * UNITS[0]), 3))
        self.assertEqual(made.told.shape[:2], (int(UNITS[1] / 2), int(UNITS[0] / 2)))

    def test_a_tile_without_a_room_has_no_pictures_of_one(self):
        made = land_drawn.drawn_of(land_drawn.reduce_passes(passes_of(False), land_drawn.reduces(UNITS, False)), False)
        self.assertEqual((made.owner, made.near_bare, made.far_bare), (None, None, None))
        self.assertNotIn("N1", {row["name"] for row in land_drawn.draws(False)})

    def test_every_picture_is_made_of_a_draw_whole_blocks_wide(self):
        for rooms in (True, False):
            names = {row["name"] for row in land_drawn.draws(rooms)}
            for row in land_drawn.reduces(UNITS, rooms):
                self.assertTrue({row["source"], row["source_b"], row["reference"], row["state"]} <= names, row["name"])
            self.assertLessEqual(len(names), land_drawn.MAX_DRAWS)

    def test_a_picture_cut_short_is_refused(self):
        plan = land_drawn.reduces(UNITS, True)
        with self.assertRaises(ValueError):
            land_drawn.split(bytes(land_drawn.bytes_of(plan) - 4), plan)

    def test_a_piece_reads_back_as_it_was_packed(self):
        rng = np.random.default_rng(3)
        for rooms in (True, False):
            held = passes_of(rooms)
            for name in ("N0", "C0", "C2", "C3", "N3"):
                held[name][...] = rng.integers(0, 256, held[name].shape, np.uint8)
            held["N0"][..., 3] = rng.integers(0, 10, held["N0"].shape[:2], np.uint8)
            made = land_drawn.drawn_of(land_drawn.reduce_passes(held, land_drawn.reduces(UNITS, rooms)), rooms)
            back = land_drawn.unpack(land_drawn.pack(made))
            self.assertEqual(back.ids, made.ids)
            for name in ("shares", "facts", "near", "far", "cliff", "told", "marks_a", "marks_b", "stony", "sheer"):
                self.assertTrue(np.array_equal(getattr(back, name), getattr(made, name)), name)
            self.assertEqual(back.owner is None, not rooms)


class Resume(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = store_mod.Store(os.path.join(self.tmp.name, "p.sqlite"))
        rows = {} if land_drawn.STEP in manifest.STEP_CODE else {land_drawn.STEP: manifest.StepCode(("bake.far.land_drawn",), (), (), (), ())}
        for patch in (mock.patch.dict(os.environ, {pool_size.ENV: "1"}), mock.patch.dict(manifest.STEP_CODE, rows),
                      mock.patch.object(fl, "PLACE", geo.level(land_drawn.COARSE_TEXEL, 64, land_drawn.MAX_DRAWS, 16)),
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

    def draw(self, world, drawer, say=lambda line: None):
        reads, near = self.near(world)
        return built(reads, drawer, store=self.store, say=say, near=near)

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

    def test_the_log_names_every_digest_block(self):
        said = []
        self.draw(self.world, Drawer(), said.append)
        blocks = [re.search(r"the inputs of (\d+) (.+) digested in [0-9.]+ s$", line) for line in said]
        self.assertEqual([found.groups() for found in blocks if found],
                         [(str(len(fl.tiles_of(self.world.reads().land))), "far tiles"), ("3", "near tiles"), ("1", "miniatures")])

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
    def __init__(self, jobs, driver, feed):
        self.jobs, self.stopped, self.feed = jobs, False, feed
        self.ahead = self.pending = 0
        self.stale = set()
        with open(os.path.join(jobs, "jobs.json"), encoding="utf-8") as handle:
            self.left = json.load(handle)["tiles"]
        with open(os.path.join(jobs, "driver.json"), "w", encoding="utf-8") as handle:
            json.dump({"driver": driver}, handle)

    def poll(self):
        self.stopped = os.path.exists(os.path.join(self.jobs, "stop"))
        if self.stopped or not self.left:
            if not self.stopped:
                fl.publish(os.path.join(self.jobs, "waited.json"), b'{"input_wait_s": 12.34}')
            return 1 if self.stopped else 0
        self.ahead = max(self.ahead, sum(row["name"] in self.feed.given for row in self.left))
        self.pending = max(self.pending, len(self.feed.giving))
        live = {row.name for row in self.feed.left}
        self.stale.update(name for name in os.listdir(self.jobs) if name.startswith("cover_") and
                          name.removeprefix("cover_").removesuffix(".part").removesuffix(".bin") not in live)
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
        for patch in (mock.patch.dict(os.environ, {pool_size.ENV: "1", "GODOT_SLOT_DIR": os.path.join(self.tmp.name, "slots")}), mock.patch.object(fl, "machine_allows", return_value=True),
                      mock.patch.object(fl, "link_handed", return_value=None), mock.patch.object(fl, "POLL_S", 0.0),
                      mock.patch.object(fl.keyed_table, "hand", return_value=None), mock.patch.object(fl.keyed_table, "godot_parts", return_value=[])):
            patch.start()
            self.addCleanup(patch.stop)

    def run_on(self, driver, size=None):
        def start(command, cwd=None, env=None):
            self.runs.append(Drawing(next(part.split("=", 1)[1] for part in command if part.startswith("--jobs=")), driver, feed))
            return self.runs[-1]
        rows = [fl.Row(n, "row_%d" % n, {"name": "row_%d" % n}, size or len("row_%d" % n), lambda: b"given", bytes.upper, self.kept.append) for n in range(30)]
        feed = fl.Feed(os.path.join(self.tmp.name, "jobs"), rows, "planned")
        self.addCleanup(feed.close)
        with mock.patch.object(fl.subprocess, "Popen", start):
            return feed, fl.GodotDraw(self.tmp.name, {}, lambda line: None)(feed)

    def test_every_row_is_given_kept_and_cleared_while_the_drawing_runs(self):
        feed, (driver, failure) = self.run_on("planned")
        feed.finish()
        self.assertEqual((driver, failure, feed.left), ("planned", "", []))
        self.assertCountEqual(self.kept, [b"ROW_%d" % n for n in range(30)])
        self.assertFalse(self.runs[0].stale)
        self.assertLessEqual(self.runs[0].ahead, fl.AHEAD)
        self.assertLessEqual(self.runs[0].pending, 1 + fl.SPARE)
        self.assertEqual([name for name in os.listdir(feed.folder) if name.startswith(("cover_", "drawn_"))], [])

    def test_the_log_says_how_long_godot_waited_for_an_input(self):
        for waited, want in ((12.34, "waited 12.3 s of them for an input"), (None, "did not say how long it waited for an input")):
            said = []
            feed = fl.Feed(os.path.join(self.tmp.name, "told"), [], "planned")
            feed.waited = waited
            fl.draw_rows(lambda _feed: ("planned", ""), feed, said.append)
            self.assertTrue(any(line.endswith("Godot " + want) for line in said), said)
        feed, _ = self.run_on("planned")
        feed.finish()
        self.assertEqual(feed.waited, 12.34)

    def test_a_drawing_on_another_driver_is_stopped_and_nothing_of_it_kept(self):
        feed, (driver, failure) = self.run_on("other")
        self.assertTrue(self.runs[0].stopped)
        self.assertIsNone(feed.waited)
        self.assertEqual((driver, self.kept, len(feed.left)), ("other", [], 30))
        self.assertTrue(failure)

    def test_a_picture_of_the_wrong_size_stops_the_drawing(self):
        feed, (_, failure) = self.run_on("planned", size=1)
        self.assertTrue(self.runs[0].stopped)
        self.assertTrue(failure)
        self.assertEqual(self.kept, [])


class MiniatureBoxes(unittest.TestCase):
    def setUp(self):
        self.shown = np.random.default_rng(6).integers(0, 255, (40, 60, 4), np.uint8)

    def plain(self, footprint):
        laid = land_shown.with_miniature(self.shown, footprint, MINI_BOX)
        return laid, land_shown.changed(self.shown, laid)

    def assert_same(self, rect, ground="FOREST"):
        foot = land_shown.Footprint("space:a", rect, ground)
        laid, at = self.plain(foot)
        with mock.patch.object(land_shown, "own_box", lambda classes, _foot, _box: (slice(0, classes.shape[0]), slice(0, classes.shape[1]))):
            whole = fl.minis_of(self.shown, [foot], MINI_BOX)
        found = fl.minis_of(self.shown, [foot], MINI_BOX)
        self.assertEqual(len(found), 0 if at is None else 1, rect)
        for mini, other in zip(found, whole, strict=True):
            self.assertEqual((mini.space, mini.corner, mini.size, mini.at), (other.space, other.corner, other.size, other.at))
            self.assertEqual(mini.at, at)
            self.assertEqual({type(v) for v in mini.at + mini.corner + mini.size}, {int})
            self.assertEqual((mini.laid.dtype, mini.laid.shape), (other.laid.dtype, other.laid.shape))
            self.assertTrue(np.array_equal(mini.laid, laid[at[1]:at[3], at[0]:at[2]]) and np.array_equal(mini.laid, other.laid))
            self.assertTrue(mini.laid.flags.owndata and mini.laid.flags.writeable)
        return at

    def test_a_miniature_has_the_box_the_whole_map_gives_it(self):
        rng = np.random.default_rng(7)
        for _ in range(60):
            west, south = rng.uniform(-3.5, 24.0), rng.uniform(-5.5, 12.0)
            for ground in ("FOREST", "FIELD"):
                self.assertIsNotNone(self.assert_same((west, south, *rng.uniform(0.5, 4.0, 2)), ground))

    def test_at_the_maps_edges_and_corners(self):
        for west, x in ((-3.5, 0), (25.5, 60)):
            for south, y in ((-5.5, 40), (13.5, 0)):
                at = self.assert_same((west, south, 1.0, 1.0))
                self.assertIn(x, (at[0], at[2]))
                self.assertIn(y, (at[1], at[3]))

    def test_a_miniature_that_changes_nothing_has_no_box(self):
        self.shown[..., :3] = 0
        self.assertIsNone(self.assert_same((7.5, 7.5, 2.0, 2.0), "FIELD"))

    def test_nothing_moves_outside_its_own_box(self):
        foot = land_shown.Footprint("space:a", (7.5, 2.5, 2.0, 3.0), "FOREST")
        laid = land_shown.with_miniature(self.shown, foot, MINI_BOX)
        rows, cols = land_shown.own_box(self.shown, foot, MINI_BOX)
        laid[rows, cols] = self.shown[rows, cols]
        self.assertTrue(np.array_equal(laid, self.shown))
        self.assertLess((rows.stop - rows.start) * (cols.stop - cols.start), self.shown.shape[0] * self.shown.shape[1] // 2)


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
        known = (test_land_bind.binder_names() | set(land_inputs.PALETTE) | set(land_table.FAR_UNBOUND) | set(land_table.PLACE_DRAWN) | {"bake_pass"}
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
