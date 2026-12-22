# preflight: change-only
"""A bake of unchanged inputs reads its height windows back: world_bake.main() run twice on a small made-up map, each run in a scratch
folder of its own as bake/release.sh makes one, the three story passes in one process. The run is the bake's own up to the windows
(land_compile, hold_people, read_stage, fit_stage with arda_cache.prepared, solve_stage, window_regions, Regions,
the store, the forked workers, the process's reads), on a found layer of the test's own (--found) and a readings layer in a folder of
its own (hand_layer_files.OVERLAYS). Two things are small stand-ins: what an Arda entry holds (arda_cache.make and make_pictures need the
ME-DEM heightmap and the ME-GIS shapefiles) and a window's solve (it reads the prior through the real warp): the stand-in reads the
hand's readings through the solve's own three readers and returns what they give the rooms of its window."""
import copy
import json
import os
import pickle
import shutil
import sys
import tempfile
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
from bake.inputs import sky
from bake.land import house_solve, water_falls
from bake.land import story
from bake.room_rules import settle_input
from bake.land import settle_rows, solve_regions
from bake.land import arda_cache
from bake.land import fit_stage, land_stage, read_stage, solve_stage, window_regions as window_regions_module
from bake.side_plan import side_hand
from bake.shared import hand_layer_files
from bake.shared import code_ran, reads  # noqa: E402
from bake.shared.store import ENV as STORE_ENV, Store  # noqa: E402
from bake import world_bake  # noqa: E402

ROOMS = 60
PASSES = ("trial-a", "trial-b", "real")


class WindowsBegun(Exception):
    pass


class FlatGrid:
    def folds(self):
        return 0

    def scale(self, x, y):
        return 1.0


def make_pictures(recipe, dem_path, gis_root):
    return {"dem": 1}


def make(rooms, recipe, dem_path, gis_root, margin, pictures):
    return {"fit_report": {"named": [], "curve_points": 0}, "grid": FlatGrid(), "small": Image.new("L", (4, 4))}


def solve_window(ctx, region):
    inside = {i for i, room in ctx.rooms.items() if solve_regions.in_window(room, region)}
    ids = world_bake.overlay_ids(ctx.rooms, ctx.args.map)
    overlays = hand_layer_files.OVERLAYS
    return {"block": list(region), "shifts": ctx.story_shifts, "rooms": sorted(inside),
            "spots": {i: [ctx.rooms[i]["x"], ctx.rooms[i]["y"]] for i in sorted(inside)},
            "elevation": [row for row in story.read_elevation_entries(overlays) if ids.get(row[1]) in inside],
            "story": story_of(ctx, region),
            "houses": sorted(house_solve.held(ctx.spaces or {}, set().union(*[s["rooms"] for s in (ctx.spaces or {}).values()]), set(),
                                              rooms=copy.deepcopy(ctx.rooms), ids=ids)[0] & inside),
            "falls": [f for f in water_falls.hand_falls(ctx.rooms, ids, path=os.path.join(overlays, "readings.json")) if f["top"] in inside],
            "cliffs": sorted(c for c in side_hand.sea_cliffs(ctx.args.map, overlays) if c[0] in inside)}


def story_of(ctx, region):
    settled = settle_rows.solve_part(getattr(ctx, "settle", None))
    told = story.story_begin(ctx.rooms, solve_regions.window_body(ctx.rooms, set(ctx.rooms), region), set(), ctx.args.statements,
                             decided=settled.get("decided"), fall_cells=settled.get("fall_cells") or [],
                             under_rivers=settled.get("under_rivers") or set())
    return {"statements": [[row["id"], row["held"], row["why"]] for row in told["statements"]], "unions": told["unions"],
            "falls": [group["cells"] for ids, group in settle_rows.fall_rows(settled, ctx.rooms)
                      if ids & {i for i in ctx.rooms if solve_regions.in_window(ctx.rooms[i], region)}]}


def write_json(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        json.dump(value, handle)


def found_layer(placements="P1", made="2026-12-01", room_one=(5, 0, 0)):
    return {"found": {"rules": "R1", "made": made, "layers": {"layout_inputs": "L1", "rule_inputs": "R1", "placements": placements}},
            "bake": {"layers": "L1", "spaces": {}, "positions": {"1": list(room_one)}, "rects": {}, "paths": {}}}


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
        cls.settle = {"natural": {}, "house_floors": [], "deck_fronts": {}}
        write_json(os.path.join(cls.overlays, "readings.json"), cls.readings)
        cls.layout = {"rooms": {}, "spaces": {}}
        write_json(os.path.join(cls.overlays, "layout_hand.json"), cls.layout)
        shutil.copy(hand_layer_files.path_of("land"), os.path.join(cls.overlays, "land_hand.json"))
        reading_land = os.path.join(cls.overlays, "readings_land.json.gz")
        cls.real_window_regions, cls.real_main = window_regions_module.window_regions, world_bake.main
        for patch in (mock.patch.dict(os.environ, {"MUME_CACHE": os.path.join(home, "cache"), STORE_ENV: os.path.join(home, "pieces.sqlite"),
                                                   "SCRATCH": cls.scratch, "MUME_BAKE_ARDA_CACHE": "on"}),
                      mock.patch.object(land_world, "load", partial(land_world.load, readings_dir=cls.overlays)),
                      mock.patch.object(land_world, "load_land", partial(land_world.load_land, path=reading_land)),
                      mock.patch.object(land_world, "CEILINGS", os.path.join(cls.overlays, "readings_ceilings.json")),
                      mock.patch.object(land_world, "PLACES", os.path.join(cls.overlays, "readings_places.json")),
                      mock.patch.object(arda_cache, "make", make), mock.patch.object(arda_cache, "make_pictures", make_pictures),
                      mock.patch.object(solve_stage, "window_regions", cls.window_regions), mock.patch.object(world_bake, "main", cls.main),
                      mock.patch.object(world_bake, "log", lambda *a: None), mock.patch.object(arda_cache, "log", lambda *a: None),
                      *(mock.patch.object(stage, "log", lambda *a: None) for stage in (read_stage, fit_stage, solve_stage, land_stage)),
                      mock.patch.object(hand_layer_files, "OVERLAYS", cls.overlays),
                      mock.patch.object(settle_input, "document", lambda *a, **k: copy.deepcopy(cls.settle))):
            patch.start()
            cls.addClassCleanup(patch.stop)


    @classmethod
    def write_map(cls, terrain):
        os.makedirs(os.path.join(cls.map, "rooms"), exist_ok=True)
        with open(os.path.join(cls.map, "map.txt"), "w") as handle:
            handle.write("type mmapper2xml\nversion 1.0.0\nposition 0 0 0\n")
        rooms = []
        for n in range(1, ROOMS + 1):
            exits = "".join("exit %s\n  to %d\n" % (way, to) for way, to in (("east", n + 1), ("west", n - 1)) if 1 <= to <= ROOMS)
            rooms.append("room mm:%d\nid %d\nname A field\narea the Fields\nterrain %s\ncoord %d 0 0\n%s"
                         % (n, n, terrain.get(n, "FIELD"), n * 5, exits))
        with open(os.path.join(cls.map, "rooms", "000.txt"), "w") as handle:
            handle.write("\n".join(rooms))

    @classmethod
    def window_regions(cls, ctx, rooms, body, solve):
        regions = cls.real_window_regions(ctx, rooms, body, solve_window)
        cls.recording_after_windows.append(ctx.reads in reads._ACTIVE)
        results = regions.take()
        regions.store.close()
        if ctx.args.story_shifts_out:
            write_json(ctx.args.story_shifts_out, {"shifts": {"1": 0.25 * (1 + len(cls.seen))}})
        cls.seen.append((solve_regions.step_of(ctx.args), regions, results))
        raise WindowsBegun()

    @classmethod
    def main(cls, argv=None):
        try:
            return cls.real_main(argv)
        except WindowsBegun:
            return 0

    @classmethod
    def bake(cls, story_cache="off", passes=PASSES, extra=()):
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
        argv = ["--map", cls.map, "--arda", cls.arda, "--found", found, "--story-passes", str(len(PASSES)),
                "--tile-pieces",
                "--readings", "off", "--story-cache", story_cache, "--out", os.path.join(work, "land"), *extra]
        arda_cache._MEMORY.clear()
        cls.seen = []
        cls.recording_after_windows = []
        process_reads = reads.start()
        try:
            with (mock.patch.object(world_bake, "PROCESS_READS", process_reads),
                  mock.patch.object(sky, "stamp", partial(sky.stamp, found_path=found))):
                code = world_bake.main(argv)
        finally:
            reads.stop(process_reads)
            shutil.rmtree(work)
        if code or [step for step, _, _ in cls.seen] != ["solve_regions.land." + name for name in passes]:
            raise AssertionError("the bake ended with %r after the passes %r" % (code, [step for step, _, _ in cls.seen]))
        return {step.rsplit(".", 1)[1]: (regions, results) for step, regions, results in cls.seen}

    @classmethod
    def arda_entries(cls):
        folder = arda_cache.cache_dir()
        return {name: os.stat(os.path.join(folder, name)).st_mtime_ns for name in sorted(os.listdir(folder)) if name.endswith(".pkl")}

    @classmethod
    def pieces(cls):
        store, out = Store(os.environ[STORE_ENV]), {}
        try:
            with store.tx() as tx:
                for name in PASSES:
                    kind = solve_regions.kind_of("solve_regions.land." + name)
                    out[name] = [pickle.loads(tx.get_bytes(kind, key)) for key in tx.keys(kind)]
        finally:
            store.close()
        return out


class WarmReadBack(Fixture, unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.cold = cls.bake()
        cls.cold_pieces = cls.pieces()
        cls.first = cls.bake()
        cls.first_pieces = cls.pieces()
        cls.first_entries = cls.arda_entries()
        cls.second = cls.bake()

    def test_a_second_bake_of_the_same_inputs_reads_every_window_back(self):
        for name in PASSES:
            first, second = self.first[name], self.second[name]
            self.assertEqual(second[0].solving, [], name)
            self.assertEqual(sorted(second[0].reused), second[0].blocks, name)
            self.assertEqual(second[1], first[1], name)
        self.assertNotEqual(self.first["trial-b"][1], self.first["real"][1])

    def test_the_process_recording_runs_on_after_the_windows(self):
        self.bake()
        self.assertEqual(self.recording_after_windows, [True] * len(PASSES))

    def test_a_read_of_arda_from_its_cache_leaves_the_entry_as_it_was(self):
        self.assertEqual(len(self.first_entries), 2)
        self.assertEqual(self.arda_entries(), self.first_entries)

    def test_no_kept_read_is_of_the_runs_scratch_of_ardas_cache_or_of_a_file_the_run_wrote_again(self):
        gone = (self.scratch, arda_cache.cache_dir())
        for name in PASSES:
            for pieces in (self.cold_pieces[name], self.first_pieces[name]):
                self.assertEqual(len(pieces), len(self.first[name][0].blocks), name)
                for piece in pieces:
                    self.assertTrue(piece["reads"], name)
                    self.assertEqual([read for read in piece["reads"] if read[1].startswith(gone) or read[2] == reads.REWRITTEN], [], name)

    def test_an_edited_room_solves_its_windows_again_and_no_other(self):
        self.addCleanup(self.write_map, {})
        self.write_map({1: "HILLS"})
        edited = self.bake()
        for name in PASSES:
            solving, blocks = edited[name][0].solving, edited[name][0].blocks
            self.assertEqual(blocks, self.first[name][0].blocks, name)
            self.assertIn(blocks[0], solving, name)
            self.assertNotIn(blocks[-1], solving, name)


class Replay(Fixture, unittest.TestCase):
    """PERF.79: a bake of unchanged inputs runs no solve. The cold bake's story passes solve their windows in forked workers and the story
    cache keeps their shifts; the next bake of the same inputs skips both passes (the cache) and reads the real pass's windows back."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.cold = cls.bake(story_cache="")
        cls.warm = cls.bake(story_cache="", passes=("real",))

    def test_the_cold_bake_solves_and_the_replay_solves_nothing(self):
        self.assertEqual(self.cold["real"][0].solving, self.cold["real"][0].blocks)
        regions, results = self.warm["real"]
        self.assertEqual((regions.solving, sorted(regions.reused)), ([], regions.blocks))
        self.assertEqual(results, self.cold["real"][1])

    def test_a_window_piece_names_the_code_set_its_solve_ran(self):
        held = self.pieces()
        store = Store(os.environ[STORE_ENV])
        try:
            with store.tx() as tx:
                for name in ("trial-a", "trial-b"):
                    step = "solve_regions.land." + name
                    for piece in held[name]:
                        recorded = code_ran.load(tx, step, piece["code_set"])
                        self.assertTrue(recorded, name)
                        self.assertTrue([f for f in recorded if f.endswith("solve_regions.py")], name)
        finally:
            store.close()


class KeyedByValue(Fixture, unittest.TestCase):
    """A window is solved again only when a value its solve takes changed: a hand entry that moves no height (a room's `materials`, a
    layout's `wall_kit`) and a found refresh that rewrites only found.json's header read every window back; an `elevation` (the readings' or
    the layout's), a hand `waterfall`, a sea cliff's `side_kinds` or a room's position in found.json's `bake` solves the windows holding that
    room, and no other, as does a settle row of one room (its storey, a settle floor), a second room moved in found.json's `bake` and a space
    (the windows holding its rooms or a room with a way into them). The house lines: HouseLines."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.bake()
        cls.warm = cls.bake()

    def holding(self, *rooms):
        blocks = self.warm["real"][0].blocks
        return sorted({b for b in blocks for n in rooms if solve_regions.in_window({"x": 5 * n, "y": 0}, b)})

    def solving_after(self, readings=None, found=None, layout=None, settle=None):
        kept_readings, kept_found, kept_layout, kept_settle = (copy.deepcopy(type(self).readings), copy.deepcopy(type(self).found),
                                                               copy.deepcopy(type(self).layout), copy.deepcopy(type(self).settle))
        if settle is not None:
            type(self).settle = settle
        if readings is not None:
            write_json(os.path.join(self.overlays, "readings.json"), readings)
        if layout is not None:
            write_json(os.path.join(self.overlays, "layout_hand.json"), layout)
        if found is not None:
            type(self).found = found
        try:
            with tempfile.TemporaryDirectory(dir=self.home.name) as work:
                store = os.path.join(work, "pieces.sqlite")
                with closing(Store(os.environ[STORE_ENV], create=False)) as baseline, closing(Store(store)) as snapshot:
                    baseline.db.backup(snapshot.db)
                with mock.patch.dict(os.environ, {STORE_ENV: store}):
                    edited = self.bake()
        finally:
            write_json(os.path.join(self.overlays, "readings.json"), kept_readings)
            write_json(os.path.join(self.overlays, "layout_hand.json"), kept_layout)
            type(self).found = kept_found
            type(self).settle = kept_settle
        for name in PASSES:
            self.assertEqual(edited[name][0].blocks, self.warm[name][0].blocks, name)
        return edited

    def entry(self, room, **fields):
        return {"rooms": {"mm:%d" % room: dict(fields, curated=True, note="test")}}

    def assert_solving(self, edited, expected):
        self.assertGreater(len(self.warm["real"][0].blocks), len(expected))
        for name in PASSES:
            self.assertEqual(edited[name][0].solving, expected, name)
            self.assertEqual(sorted(edited[name][0].reused), sorted(set(edited[name][0].blocks) - set(expected)), name)

    def test_nothing_changed_reads_every_window_back(self):
        self.assert_solving(self.solving_after(), [])

    def test_a_materials_entry_reads_every_window_back(self):
        edited = self.solving_after(readings=self.entry(38, materials={"floor": "cobbles", "evidence": "test"}))
        self.assert_solving(edited, [])
        for name in PASSES:
            self.assertEqual(edited[name][1], self.warm[name][1], name)

    def test_a_found_refresh_of_the_header_only_reads_every_window_back(self):
        self.assert_solving(self.solving_after(found=found_layer(placements="P2", made="2026-12-07")), [])

    def test_an_elevation_entry_solves_the_windows_holding_its_room(self):
        self.assertEqual(len(self.holding(38)), 2)
        edited = self.solving_after(readings=self.entry(38, elevation=2))
        self.assert_solving(edited, self.holding(38))
        self.assertIn(["readings.json", "mm:38", 2.0], [list(row) for row in edited["real"][1][self.holding(38)[0]]["elevation"]])

    def test_a_layout_elevation_solves_the_windows_holding_its_room(self):
        edited = self.solving_after(layout=dict(self.entry(38, elevation=2), spaces={}))
        self.assert_solving(edited, self.holding(38))
        self.assertIn(["layout_hand.json", "mm:38", 2.0], [list(row) for row in edited["real"][1][self.holding(38)[0]]["elevation"]])

    def test_a_layout_entry_that_moves_no_height_reads_every_window_back(self):
        edited = self.solving_after(layout=dict(self.entry(38, wall_kit="timber"), spaces={}))
        self.assert_solving(edited, [])

    def test_a_settle_floor_of_one_room_solves_the_windows_holding_it(self):
        edited = self.solving_after(settle=dict(self.settle, bridges=["38"]))
        self.assert_solving(edited, self.holding(38))

    def test_a_storey_decision_of_one_room_solves_the_windows_holding_it(self):
        decided = {"storeys": {"38": {"storey": 1, "was": 0}}, "dropped": [], "squeezed": [], "occupied": []}
        edited = self.solving_after(settle=dict(self.settle, storeys=decided))
        self.assert_solving(edited, self.holding(38))

    def test_a_second_room_moved_in_founds_bake_solves_only_its_windows(self):
        found = found_layer()
        found["bake"]["positions"]["60"] = [301, 0, 0]
        edited = self.solving_after(found=found)
        self.assert_solving(edited, self.holding(60))

    def test_a_space_solves_the_windows_holding_its_rooms_or_a_way_into_them(self):
        found = found_layer()
        found["bake"]["spaces"] = {"space:test": {"rooms": ["20"], "front": "19 east", "footprint": [], "portals": []}}
        edited = self.solving_after(found=found)
        self.assert_solving(edited, self.holding(19, 20, 21))

    def test_a_hand_waterfall_solves_the_windows_holding_its_top_and_the_rooms_beside_it(self):
        edited = self.solving_after(readings=self.entry(1, waterfall={"origin": "hand", "role": "top", "side": "east"}))
        self.assert_solving(edited, self.holding(1, 2))
        self.assertEqual(edited["real"][1][self.holding(1)[0]]["falls"], [{"top": "1", "foot": "2", "side": "east"}])

    def test_a_waterfall_foot_outside_a_window_solves_the_window_holding_its_top(self):
        top = self.entry(38, waterfall={"origin": "hand", "role": "top", "side": "north"})
        both = {"rooms": dict(top["rooms"], **self.entry(39, waterfall={"origin": "hand", "role": "foot"})["rooms"])}
        self.addCleanup(self.with_readings, copy.deepcopy(type(self).readings))
        self.with_readings(top)
        window = self.holding(38)[0]
        self.assertNotIn(window, self.holding(39))
        edited = self.solving_after(readings=both)
        for name in PASSES:
            self.assertIn(window, edited[name][0].solving, name)
        self.assertEqual(edited["real"][1][window]["falls"], [{"top": "38", "foot": "39", "side": "north"}])

    def with_readings(self, readings):
        type(self).readings = readings
        write_json(os.path.join(self.overlays, "readings.json"), readings)
        self.bake()

    def test_a_sea_cliff_solves_the_windows_holding_its_room(self):
        edited = self.solving_after(readings=self.entry(60, side_kinds={"north": {"kind": "sea_edge", "cliff": True}}))
        self.assert_solving(edited, self.holding(60))
        self.assertEqual(edited["real"][1][self.holding(60)[-1]]["cliffs"], [("60", "north")])

    def test_a_room_moved_in_founds_bake_solves_the_windows_holding_it(self):
        edited = self.solving_after(found=found_layer(room_one=(7, 0, 0)))
        self.assert_solving(edited, self.holding(1))
        self.assertEqual(edited["real"][1][self.holding(1)[0]]["spots"]["1"], [7, 0])


class HouseLines(Fixture, unittest.TestCase):
    """The layout's house lines reach every window whole (house_solve.lines()): a mill space of rooms 20 and 21, its line naming 20; an edit
    of `rooms`, `house_join` or `house_apart` changes the rooms the solve holds and solves every window, one of `house_under` solves every window."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.found["bake"]["spaces"] = {"space:mill": {"rooms": ["20", "21"], "front": "19 east", "footprint": [], "portals": []}}
        cls.layout = {"rooms": {}, "spaces": {"space:mill": {"house_model": "mill", "rooms": ["mm:20"]}}}
        write_json(os.path.join(cls.overlays, "layout_hand.json"), cls.layout)
        cls.bake()
        cls.warm = cls.bake()

    solving_after = KeyedByValue.solving_after

    def line(self, **fields):
        return {"rooms": {}, "spaces": {"space:mill": dict(self.layout["spaces"]["space:mill"], **fields)}}

    def houses(self, edited):
        return sorted({room for result in edited["real"][1].values() for room in result["houses"]})

    def assert_every_window(self, edited):
        for name in PASSES:
            self.assertEqual(edited[name][0].solving, edited[name][0].blocks, name)

    def test_the_line_holds_its_room(self):
        self.assertEqual(self.houses(self.warm), ["20"])

    def test_an_edit_of_the_lines_rooms(self):
        edited = self.solving_after(layout=self.line(rooms=["mm:21"]))
        self.assert_every_window(edited)
        self.assertEqual(self.houses(edited), ["21"])

    def test_an_edit_of_house_join(self):
        edited = self.solving_after(layout=self.line(house_join=["mm:21"]))
        self.assert_every_window(edited)
        self.assertEqual(self.houses(edited), ["20", "21"])

    def test_an_edit_of_house_apart(self):
        edited = self.solving_after(layout=self.line(house_apart=True))
        self.assert_every_window(edited)
        self.assertEqual(self.houses(edited), [])

    def test_an_edit_of_house_under(self):
        edited = self.solving_after(layout=self.line(house_under=True))
        self.assert_every_window(edited)
        self.assertEqual(self.houses(edited), ["20"])


class SettleAcrossWindows(Fixture, unittest.TestCase):
    """The settle a window's story takes beyond its own rooms: a hand statement joining room 5 (the first window's alone) to room 50 (not in
    it) is the keeper's in the first window only while 50 is a river under a deck (story.river_under_kept()); a chasm at room 39, outside
    the first window, names room 38 inside it."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        write_json(os.path.join(cls.overlays, "heights_hand.json"), {"statements": [
            {"id": "HS.1", "kind": "level", "rooms": ["5", "50"], "anchor": "5", "reason": "test", "author": "test", "made": "2026-12-14"}]})
        cls.bake()
        cls.warm = cls.bake()

    solving_after = KeyedByValue.solving_after

    def first(self, edited):
        block = self.warm["real"][0].blocks[0]
        self.assertFalse(solve_regions.in_window({"x": 250, "y": 0}, block))
        self.assertFalse(solve_regions.in_window({"x": 195, "y": 0}, block))
        return block, edited["real"][1][block]["story"]

    def test_a_river_under_a_deck_outside_the_window_solves_the_window_its_statement_reaches(self):
        block, before = self.first(self.warm)
        edited = self.solving_after(settle=dict(self.settle, under=[["50", "49", "48", "51"]]))
        for name in PASSES:
            self.assertIn(block, edited[name][0].solving, name)
        _block, after = self.first(edited)
        self.assertEqual(before["statements"], [["HS.1", False, "not on the land of the world frame"]])
        self.assertEqual(after["statements"], [["HS.1", True, story.RIVER_UNDER_KEPT]])
        self.assertEqual(after["unions"], [["5", "50"]])

    def test_a_chasm_outside_the_window_solves_the_window_holding_a_room_it_names(self):
        block, before = self.first(self.warm)
        edited = self.solving_after(settle=dict(self.settle, fall_cells=["39"]))
        for name in PASSES:
            self.assertIn(block, edited[name][0].solving, name)
        self.assertEqual((before["falls"], self.first(edited)[1]["falls"]), ([], [["39"]]))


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
