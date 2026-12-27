# preflight: change-only
"""A bake solves again only the height windows whose problem, solving code or files moved: heights_step.main() run on a small made-up map, each run in
a scratch folder of its own as bake/release.sh makes one, the two trial passes and the real one in one process. The run is the bake's own up to the windows and
through them (land_compile, read_stage, fit_stage with arda_cache.prepared, solve_stage, solve_prepare, window_solve, window_pieces,
Regions, the store, the forked workers, the process's reads), on a found layer of the test's own and hand layers in a folder of its own
(hand_layer_files.OVERLAYS). One thing is a small stand-in: what an Arda entry holds (arda_cache.make and make_pictures need the ME-DEM heightmap and
the ME-GIS shapefiles) is a slope."""
import copy
import json
import os
import pickle
import shutil
import sys
import tempfile
import types
import unittest
from contextlib import closing
from functools import partial
from unittest import mock

from PIL import Image

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
from bake.surface import land_world
from bake.inputs import sky, spaces
from bake.room_rules import settle_input
from bake.land import solve_regions
from bake.land import arda_cache
from bake.land import fit_stage, heights_step, land_stage, read_stage, solve_prepare, solve_stage
from bake.land.land_lay import SMALL_METRES
from bake.land.warp import DEM_LEFT, DEM_TOP
from bake.land.window_pieces import value_bytes
from bake.sockets import gem_nodes, socket_bed
from bake.shared import hand_layer_files
from bake.shared import code_ran, common, piece_runner, reads  # noqa: E402
from bake.shared.store import ENV as STORE_ENV, Store  # noqa: E402

ROOMS = 60
PASSES = ("trial-a", "trial-b", "real")
WORD_LISTS, RECIPE = "checkout/data/vocab/", "checkout/data/world/bake.json"
PREPARING = ("bake/sockets/", "bake/side_plan/", "bake/world_bake.py", "bake/land/heights_step.py", "bake/land/solve_prepare.py", "bake/land/solve_stage.py",
             "bake/land/solve_regions.py", "bake/land/window_pieces.py", "bake/inputs/spaces.py", "bake/shared/found_layer.py")


class WindowsBegun(Exception):
    pass


class Slope:
    def folds(self):
        return 0

    def scale(self, x, y):
        return 1.0

    def __call__(self, x, y):
        return (DEM_LEFT + (1000 + x) * SMALL_METRES) / 1000.0, (DEM_TOP - (1000 + y) * SMALL_METRES) / 1000.0


def make_pictures(recipe, dem_path, gis_root):
    return {"dem": 1}


def make(rooms, recipe, dem_path, gis_root, margin, pictures):
    small = Image.linear_gradient("L").resize((2000, 2000)).transpose(Image.Transpose.ROTATE_90)
    return {"fit_report": {"named": [], "curve_points": 0}, "grid": Slope(), "small": small}


def write_json(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        json.dump(value, handle)


def found_layer(placements="P1", made="2026-12-01", room_one=(5, 0, 0), spaces=None):
    return {"found": {"rules": "R1", "made": made, "layers": {"layout_inputs": "L1", "rule_inputs": "R1", "placements": placements}},
            "bake": {"layers": "L1", "spaces": spaces or {}, "positions": {"1": list(room_one)}, "rects": {}, "paths": {}}}


class Fixture:
    @classmethod
    def start(cls):
        cls.home = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.home.cleanup)
        home = cls.home.name
        cls.arda, cls.map, cls.scratch = (os.path.join(home, name) for name in ("arda", "map", "scratch"))
        with open(os.path.join(ROOT, "data", "world", "bake.json")) as handle:
            sources = json.load(handle)["sources"]
        for path, data in ((os.path.join(cls.arda, sources["dem"]["path"]), b"dem"),
                           (os.path.join(cls.arda, sources["gis"]["path"], "Rivers.shp"), b"rivers")):
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as handle:
                handle.write(data)
        cls.write_map({})
        os.makedirs(cls.scratch)
        cls.overlays = os.path.join(home, "overlays")
        cls.readings = {"rooms": {}}
        cls.found = found_layer()
        cls.settle = {"natural": {}, "dry": {}, "house_floors": [], "deck_fronts": {}}
        write_json(os.path.join(cls.overlays, "readings.json"), cls.readings)
        cls.layout = {"rooms": {}, "spaces": {}}
        write_json(os.path.join(cls.overlays, "layout_hand.json"), cls.layout)
        cls.statements, cls.gems = [], []
        areas = os.path.join(home, "areas.json")
        write_json(areas, {"areas": []})
        write_json(os.path.join(cls.overlays, "heights_hand.json"), {"statements": cls.statements})
        shutil.copy(hand_layer_files.path_of("land"), os.path.join(cls.overlays, "land_hand.json"))
        reading_land = os.path.join(cls.overlays, "readings_land.json.gz")
        cls.real_begun, cls.real_main = staticmethod(solve_regions.begun), staticmethod(heights_step.main)
        for patch in (mock.patch.dict(os.environ, {"MUME_CACHE": os.path.join(home, "cache"), STORE_ENV: os.path.join(home, "pieces.sqlite"),
                                                   "SCRATCH": cls.scratch, "MUME_BAKE_ARDA_CACHE": "on"}),
                      mock.patch.object(land_world, "load", partial(land_world.load, readings_dir=cls.overlays)),
                      mock.patch.object(land_world, "load_land", partial(land_world.load_land, path=reading_land)),
                      mock.patch.object(land_world, "CEILINGS", os.path.join(cls.overlays, "readings_ceilings.json")),
                      mock.patch.object(land_world, "PLACES", os.path.join(cls.overlays, "readings_places.json")),
                      mock.patch.object(arda_cache, "make", make), mock.patch.object(arda_cache, "make_pictures", make_pictures),
                      mock.patch.object(solve_regions, "begun", cls.begun), mock.patch.object(heights_step, "trial", cls.trial),
                      mock.patch.object(heights_step, "log", lambda *a: None), mock.patch.object(solve_prepare, "_readings", lambda *a: None), mock.patch.object(solve_prepare, "PANDORA_AREAS", areas),
                      mock.patch.object(arda_cache, "log", return_value=None),
                      *(mock.patch.object(stage, "log", lambda *a: None) for stage in (read_stage, fit_stage, solve_stage, solve_prepare, land_stage, common)),
                      mock.patch.object(hand_layer_files, "OVERLAYS", cls.overlays),
                      mock.patch.object(gem_nodes, "socket_bed", types.SimpleNamespace(
                          bed_id=socket_bed.bed_id, gem_pieces=lambda: {}, resolve=lambda *a, **k: (copy.deepcopy(cls.gems), []))),
                      mock.patch.object(settle_input, "document", lambda *a, **k: copy.deepcopy(cls.settle))):
            patch.start()
            cls.addClassCleanup(patch.stop)


    @classmethod
    def write_map(cls, terrain, ways=()):
        """The rooms 1 to ROOMS on a line, 5 cells apart; `terrain` {room: terrain}, `ways` [(room, direction, room it leads to)] beside the line's own."""
        os.makedirs(os.path.join(cls.map, "rooms"), exist_ok=True)
        with open(os.path.join(cls.map, "map.txt"), "w") as handle:
            handle.write("type mmapper2xml\nversion 1.0.0\nposition 0 0 0\n")
        rooms = []
        for n in range(1, ROOMS + 1):
            exits = "".join("exit %s\n  to %d\n" % (way, to) for way, to in [("east", n + 1), ("west", n - 1), *((way, to) for one, way, to in ways if one == n)] if 1 <= to <= ROOMS)
            rooms.append("room mm:%d\nid %d\nname A field\narea the Fields\nterrain %s\ncoord %d 0 0\n%s"
                         % (n, n, terrain.get(n, "FIELD"), n * 5, exits))
        with open(os.path.join(cls.map, "rooms", "000.txt"), "w") as handle:
            handle.write("\n".join(rooms))

    @classmethod
    def begun(cls, ctx, rooms, body, prepare, completed):
        regions = cls.real_begun(ctx, rooms, body, prepare, completed)
        results = regions.take()
        regions.store.close()
        cls.seen.append((solve_regions.step_of(ctx.pass_name), regions, results))
        raise WindowsBegun()

    @classmethod
    def trial(cls, args, objects, settle, pass_name, shifts, initials):
        try:
            heights_step.solved(args, objects, settle, pass_name, shifts, initials)
        except WindowsBegun:
            return {"1": 0.25 * len(cls.seen)}
        raise AssertionError("the pass %s ended without its windows" % pass_name)

    @classmethod
    def main(cls, argv):
        try:
            return cls.real_main(argv)
        except WindowsBegun:
            return 0

    @classmethod
    def bake(cls, call_cache="off", passes=PASSES):
        """One bake as a process of its own would run it: a new scratch folder, nothing held in memory, the reads from the start."""
        work = tempfile.mkdtemp(prefix="release-bake.", dir=cls.scratch)
        found = os.path.join(work, "found.json")
        from bake.edges import edge_pieces
        from bake.people import transform_people
        from bake.shared import room_ids
        from bake.shared.store import Store, store_path
        store = Store(store_path())
        try:
            with store.tx() as tx:
                for key, val in (("order", []), ("kit_table", {}), ("models_inside", {}), ("houses", []), ("unplaced", []),
                                 ("meta", {"schema": 1, "rooms": 0, "sides_schema": 1})):
                    tx.put(edge_pieces.TABLE, key, val, "edges")
                tx.put(room_ids.KIND, "mm:1", {"map_id": 1}, "ingest")
                tx.set_step(transform_people.NAME, "ran")
        finally:
            store.close()
        write_json(found, cls.found)
        argv = ["--map", cls.map, "--arda", cls.arda, "--out", os.path.join(work, "land")]
        arda_cache._MEMORY.clear()
        cls.seen = []
        process_reads = reads.start()
        try:
            with mock.patch.object(sky, "stamp", partial(sky.stamp, found_path=found)), mock.patch.object(read_stage, "FOUND_PATH", found), \
                    mock.patch.object(spaces, "FOUND_PATH", found), mock.patch.dict(os.environ, {"MUME_BAKE_CALL_CACHE": call_cache}):
                code = cls.main(argv)
        finally:
            reads.stop(process_reads)
            shutil.rmtree(work)
        if code or [step for step, _, _ in cls.seen] != ["solve_regions.heights." + name for name in passes]:
            raise AssertionError("the bake ended with %r after the passes %r" % (code, [step for step, _, _ in cls.seen]))
        return {step.rsplit(".", 1)[1]: (regions, results) for step, regions, results in cls.seen}

    @classmethod
    def arda_entries(cls):
        folder = arda_cache.cache_dir()
        return {name: os.stat(os.path.join(folder, name)).st_mtime_ns for name in sorted(os.listdir(folder)) if name.endswith(".pkl")}

    @classmethod
    def pieces(cls):
        """{pass: {window: (its piece, the code set it names)}} of the store."""
        store, out = Store(os.environ[STORE_ENV]), {}
        try:
            tx = store.reader()
            for name in PASSES:
                step = "solve_regions.heights." + name
                kind = solve_regions.kind_of(step)
                held = {key: pickle.loads(tx.get_bytes(kind, key)) for key in tx.keys(kind)}
                out[name] = {key: (piece, code_ran.load(tx, step, piece["code_set"])) for key, piece in held.items()}
        finally:
            store.close()
        return out

    @classmethod
    def piece_bytes(cls):
        store = Store(os.environ[STORE_ENV])
        try:
            tx = store.reader()
            kinds = [kind for name in PASSES for kind in (solve_regions.kind_of("solve_regions.heights." + name), "solve_regions.heights.%s.code" % name)]
            return {(kind, key): tx.get_bytes(kind, key) for kind in kinds for key in tx.keys(kind)}
        finally:
            store.close()

    @classmethod
    def holding(cls, *rooms):
        blocks = cls.warm["real"][0].blocks
        return sorted({b for b in blocks for n in rooms if solve_regions.in_window({"x": 5 * n, "y": 0}, b)})

    @classmethod
    def holding_all(cls, *rooms):
        return sorted(set.intersection(*(set(cls.holding(room)) for room in rooms)))

    @classmethod
    def edited(cls, kept=True, **layers):
        """One bake with `layers` (found, layout, readings, statements, settle, gems) in place of the fixture's, on a copy of the kept store or an
        empty one: (its passes, its pieces' bytes)."""
        files = {"readings": "readings.json", "layout": "layout_hand.json", "statements": "heights_hand.json"}
        before = {name: getattr(cls, name) for name in layers}
        said = {name: {"statements": value} if name == "statements" else value for name, value in layers.items()}
        try:
            for name, value in layers.items():
                setattr(cls, name, value)
                if name in files:
                    write_json(os.path.join(cls.overlays, files[name]), said[name])
            with tempfile.TemporaryDirectory(dir=cls.home.name) as work:
                store = os.path.join(work, "pieces.sqlite")
                if kept:
                    with closing(Store(os.environ[STORE_ENV], create=False)) as baseline, closing(Store(store)) as snapshot:
                        baseline.db.backup(snapshot.db)
                with mock.patch.dict(os.environ, {STORE_ENV: store}):
                    return cls.bake(), cls.piece_bytes()
        finally:
            for name, value in before.items():
                setattr(cls, name, value)
                if name in files:
                    write_json(os.path.join(cls.overlays, files[name]), {"statements": value} if name == "statements" else value)


class WarmReadBack(Fixture, unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.cold = cls.bake()
        cls.cold_bytes, cls.cold_pieces = cls.piece_bytes(), cls.pieces()
        cls.entries = cls.arda_entries()
        cls.warm = cls.bake()

    def test_the_first_bake_solves_every_window_and_the_second_none(self):
        for name in PASSES:
            cold, warm = self.cold[name], self.warm[name]
            self.assertGreater(len(cold[0].blocks), 2, name)
            self.assertEqual(cold[0].solving, cold[0].blocks, name)
            self.assertEqual(cold[0].initial_reused, [] if name == PASSES[0] else cold[0].blocks, name)
            self.assertEqual(warm[0].initial_reused, [], name)
            self.assertEqual(cold[0].initials, {})
            self.assertEqual((warm[0].solving, warm[0].reused), ([], cold[0].blocks), name)

    def test_a_window_read_back_gives_what_its_solve_gave(self):
        for name in PASSES:
            for block, payload in self.cold[name][1].items():
                self.assertEqual(value_bytes(self.warm[name][1][block]), value_bytes(payload), (name, block))

    def test_a_bake_that_solves_nothing_moves_no_piece(self):
        self.assertEqual(self.piece_bytes(), self.cold_bytes)

    def test_a_read_of_arda_from_its_cache_leaves_the_entry_as_it_was(self):
        self.assertEqual(len(self.entries), 2)
        self.assertEqual(self.arda_entries(), self.entries)

    def test_the_files_of_a_solve_are_word_lists_and_the_recipe(self):
        for name in PASSES:
            for window, (piece, _code) in self.cold_pieces[name].items():
                named = {row[1] for row in piece["reads"]}
                self.assertIn(WORD_LISTS + "terrain_kinds.json", named, (name, window))
                self.assertEqual([one for one in named if not one.startswith(WORD_LISTS) and one != RECIPE], [], (name, window))
                self.assertNotIn(reads.REWRITTEN, [row[2] for row in piece["reads"]], (name, window))

    def test_the_code_of_a_solve_is_what_ran_inside_it(self):
        for name in PASSES:
            for window, (_piece, code) in self.cold_pieces[name].items():
                self.assertLessEqual({"bake/land/window_solve.py", "bake/land/room_heights.py", "bake/land/story.py"}, code.keys(), (name, window))
                self.assertEqual([path for path in code if path.startswith(PREPARING)], [], (name, window))

    def test_an_edited_room_solves_its_windows_again_and_no_other(self):
        self.addCleanup(self.write_map, {})
        self.write_map({1: "HILLS"})
        edited, _pieces = self.edited()
        for name in PASSES:
            self.assertEqual(edited[name][0].solving, self.holding(1), name)
            self.assertTrue(all("rooms" in why.split(", ") for why in edited[name][0].why.values()), edited[name][0].why)

    def test_other_code_of_the_solve_solves_every_window(self):
        with mock.patch.object(code_ran, "changed_files", lambda recorded, *a, **k: ["bake/land/story.py"] if "bake/land/story.py" in recorded else []):
            edited, _pieces = self.edited()
        for name in PASSES:
            self.assertEqual(edited[name][0].solving, edited[name][0].blocks, name)
            self.assertEqual(set(edited[name][0].why.values()), {"code bake/land/story.py"}, name)


class Replay(Fixture, unittest.TestCase):
    """PERF.79: a bake of unchanged inputs runs no solve. The cold bake's story passes solve their windows in forked workers and the story
    cache keeps their shifts; the next bake of the same inputs skips both passes (the cache) and reads the real pass's windows back."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.cold = cls.bake(call_cache="on")
        cls.warm = cls.bake(call_cache="on", passes=("real",))

    def test_the_cold_bake_solves_and_the_replay_solves_nothing(self):
        self.assertEqual(self.cold["real"][0].solving, self.cold["real"][0].blocks)
        regions, results = self.warm["real"]
        self.assertEqual((regions.solving, regions.reused), ([], regions.blocks))
        self.assertEqual(value_bytes(list(results.values())), value_bytes(list(self.cold["real"][1].values())))


class KeyedByValue(Fixture, unittest.TestCase):
    """A window is solved again only where a value its solve takes changed: a hand entry that moves no height (a room's `materials`, a layout's
    `wall_kit`) and a found refresh that rewrites only found.json's header read every window back; a statement, a settle floor, a sea cliff, a
    room moved in found.json's `bake`, a space and a gem's bed solve the windows that hold them and no other."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.bake()
        cls.warm = cls.bake()

    @staticmethod
    def entry(room, **fields):
        return {"rooms": {"mm:%d" % room: dict(fields, curated=True, note="test")}}

    @staticmethod
    def space(*rooms, front="19 east"):
        return {"space:test": {"rooms": list(rooms), "front": front, "footprint": [], "portals": []}}

    def assert_solving(self, edited, expected, moved=None):
        self.assertGreater(len(self.warm["real"][0].blocks), len(expected))
        for name in PASSES:
            regions = edited[0][name][0]
            self.assertEqual(regions.blocks, self.warm[name][0].blocks, name)
            self.assertEqual(regions.solving, expected, name)
            self.assertEqual(regions.reused, [b for b in regions.blocks if b not in expected], name)
            for why in regions.why.values():
                self.assertTrue(why, name)
                if moved is not None:
                    self.assertIn(moved, why.split(", "), name)

    def test_nothing_changed_reads_every_window_back(self):
        self.assert_solving(self.edited(), [])

    def test_a_materials_entry_reads_every_window_back(self):
        self.assert_solving(self.edited(readings=self.entry(38, materials={"floor": "cobbles", "evidence": "test"})), [])

    def test_a_found_refresh_of_the_header_only_reads_every_window_back(self):
        self.assert_solving(self.edited(found=found_layer(placements="P2", made="2026-12-07")), [])

    def test_a_layout_entry_that_moves_no_height_reads_every_window_back(self):
        self.assert_solving(self.edited(layout=dict(self.entry(38, wall_kit="timber"), spaces={})), [])

    @staticmethod
    def above(upper, lower):
        return {"id": "HS.1", "kind": "above", "rooms": [upper, lower], "by_at_least": 3.0, "reason": "test", "author": "test", "made": "2026-12-22"}

    def test_a_statement_solves_the_windows_that_stand_its_rooms(self):
        self.assertEqual(self.holding(39), self.holding(40))
        self.assert_solving(self.edited(statements=[self.above("39", "40")]), self.holding(39), "story.statement_edges")

    def test_a_statement_over_a_windows_edge_solves_the_window_that_stands_both_rooms(self):
        both = self.holding_all(38, 39)
        self.assertEqual(len(both), 1)
        self.assert_solving(self.edited(statements=[self.above("38", "39")]), both, "story.statement_edges")

    def test_a_statement_no_solve_can_keep_reads_every_window_back(self):
        self.assert_solving(self.edited(statements=[self.above("39", "999")]), [])

    def test_a_settle_floor_of_one_room_solves_the_windows_holding_it(self):
        self.assert_solving(self.edited(settle=dict(self.settle, bridges=["38"])), self.holding(38), "story.settle_floors")

    def test_a_sea_cliff_solves_the_windows_holding_its_room(self):
        self.assert_solving(self.edited(readings=self.entry(60, side_kinds={"north": {"kind": "sea_edge", "cliff": True}})), self.holding(60), "sea_cliffs")

    def test_a_room_moved_in_founds_bake_solves_the_windows_holding_it(self):
        self.assert_solving(self.edited(found=found_layer(room_one=(7, 0, 0))), self.holding(1), "rooms")

    def test_a_space_solves_the_windows_holding_its_rooms(self):
        self.assert_solving(self.edited(found=found_layer(spaces=self.space("20"))), self.holding(20), "stood")

    def test_an_edit_on_the_kept_store_leaves_the_cold_bakes_windows_and_pieces(self):
        moved = found_layer()
        moved["bake"]["positions"]["60"] = [301, 0, 0]
        kept, cold = self.edited(found=moved), self.edited(kept=False, found=moved)
        self.assert_solving(kept, self.holding(60), "rooms")
        for name in PASSES:
            self.assertEqual(cold[0][name][0].reused, [], name)
            self.assertEqual(kept[0][name][0].initial_reused, [] if name == PASSES[0] else self.holding(60), name)
            for block, payload in cold[0][name][1].items():
                self.assertEqual(value_bytes(kept[0][name][1][block]), value_bytes(payload), (name, block))
        self.assertEqual(kept[1], cold[1])


class MovedBed(Fixture, unittest.TestCase):
    """A gem whose space is entered from room 19: its bed is a room of the solve in the windows that hold 19."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.found = found_layer(spaces=KeyedByValue.space("20"))
        cls.gems = [cls.gem(96, 0)]
        cls.bake()
        cls.warm = cls.bake()

    assert_solving = KeyedByValue.assert_solving

    @staticmethod
    def gem(x, y):
        return {"id": "gem.test", "gem": "instance_front", "piece": None, "space": "space:test", "rooms": {"19": "away"}, "cells": [(x, y)],
                "exits": [{"room": "19", "direction": "east", "main": True}]}

    def test_a_moved_bed_solves_the_windows_that_hold_it_and_no_other(self):
        bed = socket_bed.bed_id("gem.test")
        for block, payload in self.warm["real"][1].items():
            self.assertEqual(bed in payload["neighbours"], block in self.holding(19), block)
        kept, cold = self.edited(gems=[self.gem(96, 1)]), self.edited(kept=False, gems=[self.gem(96, 1)])
        self.assert_solving(kept, self.holding(19), "rooms")
        self.assertEqual(kept[1], cold[1])

    def test_one_worker_for_all_windows_gives_what_a_worker_for_each_gives(self):
        bed, runs = socket_bed.bed_id("gem.test"), []
        for workers in (1, len(self.warm["real"][0].blocks)):
            with mock.patch.object(piece_runner, "workers_for", mock.Mock(return_value=workers)):
                runs.append(self.edited(kept=False))
        one, each = runs
        for name in PASSES:
            for block, payload in one[0][name][1].items():
                self.assertEqual(bed in payload["rh_height"], block in self.holding(19), (name, block))
                self.assertEqual(value_bytes(payload), value_bytes(each[0][name][1][block]), (name, block))
        self.assertEqual(one[1], each[1])


class StoryAcrossWindows(Fixture, unittest.TestCase):
    """What the hand and the settle say of two rooms reaches the windows that stand both: rooms 38 and 39 lie on either side of the first window's edge,
    joined here by a way up as well. A level statement joins room 5 to room 50, which the first window does not stand."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.write_map({}, ways=((38, "up", 39), (39, "down", 38)))
        cls.statements = [{"id": "HS.1", "kind": "level", "rooms": ["5", "50"], "anchor": "5", "reason": "test", "author": "test", "made": "2026-12-22"}]
        write_json(os.path.join(cls.overlays, "heights_hand.json"), {"statements": cls.statements})
        cls.bake()
        cls.warm = cls.bake()

    assert_solving = KeyedByValue.assert_solving
    entry = staticmethod(KeyedByValue.entry)

    def story(self, edited, block):
        return edited[0]["real"][1][block]["story"]

    def test_a_hand_waterfall_solves_the_windows_that_stand_its_top_and_its_foot(self):
        for top, side, foot in ((1, "east", 2), (39, "west", 38)):
            windows = self.holding_all(top, foot)
            edited = self.edited(readings=self.entry(top, waterfall={"origin": "hand", "role": "top", "side": side}))
            self.assert_solving(edited, windows, "story.water_fall_edges")
            for block in windows:
                self.assertIn(["fall", str(top), str(foot)], [row[:3] for row in self.story(edited, block)["guarantees"]])

    def test_a_river_under_a_deck_solves_the_window_its_statement_reaches(self):
        self.assertTrue(set(self.holding(5)).isdisjoint(self.holding(50)))
        edited = self.edited(settle=dict(self.settle, under=[["50", "49", "48", "51"]]))
        self.assert_solving(edited, self.holding(5), "story.unions")
        self.assertEqual(self.story(edited, self.holding(5)[0])["held_why"].get("5"), "anchor")

    def test_an_elevation_step_solves_the_window_that_stands_its_way(self):
        windows = self.holding_all(38, 39)
        edited = self.edited(readings=self.entry(39, elevation=8))
        self.assert_solving(edited, windows, "story.needs")
        for block in windows:
            before, after = (run["real"][1][block]["height"] for run in (self.warm, edited[0]))
            self.assertGreater(after["39"] - after["38"], before["39"] - before["38"])


class HouseLines(Fixture, unittest.TestCase):
    """The layout's house lines reach a window as the rooms its solve stands: a mill space of rooms 20 and 21, its line naming 20. An edit of `rooms`,
    `house_join` or `house_apart` solves the windows holding those rooms; `house_under` moves neither room here and solves none."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.found = found_layer(spaces={"space:mill": {"rooms": ["20", "21"], "front": "19 east", "footprint": [], "portals": []}})
        cls.layout = {"rooms": {}, "spaces": {"space:mill": {"house_model": "mill", "rooms": ["mm:20"]}}}
        write_json(os.path.join(cls.overlays, "layout_hand.json"), cls.layout)
        cls.bake()
        cls.warm = cls.bake()

    assert_solving = KeyedByValue.assert_solving

    def line(self, **fields):
        return {"rooms": {}, "spaces": {"space:mill": dict(self.layout["spaces"]["space:mill"], **fields)}}

    def houses(self, edited):
        return sorted({room for payload in edited["real"][1].values() for room in ("20", "21") if room in payload["neighbours"]})

    def test_the_line_holds_its_room(self):
        self.assertEqual(self.houses(self.warm), ["20"])

    def test_an_edit_of_what_the_line_holds(self):
        for fields, houses in (({"rooms": ["mm:21"]}, ["21"]), ({"house_join": ["mm:21"]}, ["20", "21"]), ({"house_apart": True}, [])):
            edited = self.edited(layout=self.line(**fields))
            self.assert_solving(edited, self.holding(20, 21), "stood")
            self.assertEqual(self.houses(edited[0]), houses, fields)

    def test_an_edit_that_moves_no_room(self):
        self.assert_solving(self.edited(layout=self.line(house_under=True)), [])


class HandedNames(unittest.TestCase):
    """A read goes by the handed path it is, lies under or lies above, so the same files handed in another folder are the same reads."""

    def folder(self, text):
        home = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, home, True)
        write_json(os.path.join(home, "out", "inner", "kept.json"), text)
        return home

    def read(self, home):
        with reads.recording() as rec:
            with open(os.path.join(home, "out", "inner", "kept.json")) as handle:
                handle.read()
            os.stat(os.path.join(home, "out", "inner"))
            os.stat(home)
            os.listdir(os.path.join(home, "out"))
        return rec.fingerprint({os.path.join(home, "out"): "arg:out"})

    def test_the_same_files_in_another_folder_are_unchanged(self):
        one, other = self.folder("a"), self.folder("a")
        kept = self.read(one)
        self.assertEqual(sorted(name for _, name, _ in kept), ["arg:out", "arg:out/..", "arg:out/inner", "arg:out/inner/kept.json"])
        self.assertEqual(kept, self.read(other))
        self.assertTrue(reads.unchanged(kept, {"arg:out": os.path.join(other, "out")}))

    def test_other_content_under_the_handed_folder_is_a_change(self):
        kept = self.read(self.folder("a"))
        self.assertFalse(reads.unchanged(kept, {"arg:out": os.path.join(self.folder("b"), "out")}))

    def test_a_handed_path_no_longer_handed_is_a_change(self):
        kept = self.read(self.folder("a"))
        self.assertFalse(reads.unchanged(kept, {"arg:out": None}))
        self.assertFalse(reads.unchanged(kept, {}))


if __name__ == "__main__":
    unittest.main()
