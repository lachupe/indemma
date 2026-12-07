"""A bake of unchanged inputs reads its height windows back: world_bake.main() run twice on a small made-up map, each run in a scratch
folder of its own as bake/release.sh makes one, the three story passes in one process. The run is the bake's own up to the windows
(land_compile, hold_people, hold_front_stairs, read_stage, fit_stage with arda_cache.prepared, solve_stage, window_regions, Regions,
the store, the forked workers, the process's reads). Two things are small stand-ins: what an Arda entry holds (arda_cache.make and
make_pictures need the ME-DEM heightmap and the ME-GIS shapefiles) and a window's solve (it reads the prior through the real warp)."""
import json
import os
import pickle
import shutil
import sys
import tempfile
import unittest
from unittest import mock

from PIL import Image

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)
from bake import arda_cache, reads, solve_regions  # noqa: E402
from bake.store import ENV as STORE_ENV, Store  # noqa: E402
import world_bake  # noqa: E402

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
    with open(ctx.args.people) as handle:
        people = json.load(handle)
    return {"block": list(region), "people": people, "shifts": ctx.story_shifts,
            "rooms": sorted(i for i, room in ctx.rooms.items() if solve_regions.in_window(room, region))}


def write_json(path, value):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        json.dump(value, handle)


class WarmReadBack(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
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
        cls.real_window_regions, cls.real_main = world_bake.window_regions, world_bake.main
        for patch in (mock.patch.dict(os.environ, {"MUME_CACHE": os.path.join(home, "cache"), STORE_ENV: os.path.join(home, "pieces.sqlite"),
                                                   "SCRATCH": cls.scratch, "MUME_BAKE_ARDA_CACHE": "on"}),
                      mock.patch.object(arda_cache, "make", make), mock.patch.object(arda_cache, "make_pictures", make_pictures),
                      mock.patch.object(world_bake, "window_regions", cls.window_regions), mock.patch.object(world_bake, "main", cls.main),
                      mock.patch.object(world_bake, "log", lambda *a: None), mock.patch.object(arda_cache, "log", lambda *a: None)):
            patch.start()
            cls.addClassCleanup(patch.stop)
        cls.people = {"people": {}}
        cls.cold = cls.bake()
        cls.cold_pieces = cls.pieces()
        cls.people = {"people": {"mm:1": "dwarves"}}
        cls.first = cls.bake()
        cls.first_pieces = cls.pieces()
        cls.first_entries = cls.arda_entries()
        cls.second = cls.bake()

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
    def window_regions(cls, ctx, rooms, body):
        with mock.patch.object(world_bake, "solve_stage", solve_window):
            regions = cls.real_window_regions(ctx, rooms, body)
        if ctx.reads is not None:
            reads.stop(ctx.reads)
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
    def bake(cls):
        """One bake as a process of its own would run it: a new scratch folder, nothing held in memory, the reads from the start."""
        work = tempfile.mkdtemp(prefix="release-bake.", dir=cls.scratch)
        people, stairs, settle, spaces = (os.path.join(work, *name) for name in (
            ("people.json",), ("no_land", "front_stairs.json"), ("settle_input.json",), ("bake_input.json",)))
        write_json(people, cls.people)
        write_json(stairs, {})
        write_json(settle, {"natural": {}, "house_floors": {}, "deck_fronts": {}})
        write_json(spaces, {"spaces": {}, "positions": {}, "rects": {}})
        argv = ["--map", cls.map, "--arda", cls.arda, "--settle", settle, "--spaces", spaces, "--story-passes", str(len(PASSES)),
                "--edges", os.path.join(work, "edges.json.gz"), "--front-stairs", stairs, "--people", people, "--tile-pieces", "land",
                "--story-cache", "off", "--out", os.path.join(work, "land")]
        arda_cache._MEMORY.clear()
        cls.seen = []
        process_reads = reads.start()
        try:
            with mock.patch.object(world_bake, "PROCESS_READS", process_reads):
                code = world_bake.main(argv)
        finally:
            reads.stop(process_reads)
            shutil.rmtree(work)
        if code or [step for step, _, _ in cls.seen] != ["solve_regions.land." + name for name in PASSES]:
            raise AssertionError("the bake ended with %r after the passes %r" % (code, [step for step, _, _ in cls.seen]))
        return {step.rsplit(".", 1)[1]: (regions, results) for step, regions, results in cls.seen}

    @classmethod
    def arda_entries(cls):
        folder = arda_cache.cache_dir()
        return {name: os.stat(os.path.join(folder, name)).st_mtime_ns for name in sorted(os.listdir(folder))}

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

    def test_a_handed_file_with_other_content_solves_every_window_again(self):
        for name in PASSES:
            self.assertGreater(len(self.cold[name][0].blocks), 1, name)
            for regions, _ in (self.cold[name], self.first[name]):
                self.assertEqual(regions.solving, regions.blocks, name)

    def test_a_second_bake_of_the_same_inputs_reads_every_window_back(self):
        for name in PASSES:
            first, second = self.first[name], self.second[name]
            self.assertEqual(second[0].solving, [], name)
            self.assertEqual(sorted(second[0].reused), second[0].blocks, name)
            self.assertEqual(second[1], first[1], name)
        self.assertNotEqual(self.first["trial-b"][1], self.first["real"][1])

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
