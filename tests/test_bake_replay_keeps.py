"""PERF.79: a bake of unchanged inputs replays what it kept. The release's kept states (the stamp, the surface before the notch, the
constraints) live beside the checkout's piece store and outlive the release; the reads a kept result is checked by name a file beside a
handed one by the handed name, and leave out the memos' own folders and the import system's listings.

    python3 -m unittest tests.test_bake_replay_keeps
"""
import argparse
import os
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)
from bake import constraints_cache, paths, reads, recipe, surface_resume, tile_keep  # noqa: E402
from bake.store import ENV as STORE_ENV  # noqa: E402


def args(**more):
    values = {"tile_pieces": "land", "story_shifts_only": False}
    values.update(more)
    return argparse.Namespace(**values)


class Keeps(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        store = os.path.join(self.tmp.name, "store", "pieces.sqlite")
        patch = mock.patch.dict(os.environ, {STORE_ENV: store, "MUME_CACHE": os.path.join(self.tmp.name, "cache"),
                                             "SCRATCH": os.path.join(self.tmp.name, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)
        self.store = store

    def test_the_keeps_live_beside_the_store_not_in_a_scratch_folder(self):
        keep = surface_resume.keep_dir()
        self.assertEqual(os.path.dirname(keep), os.path.dirname(self.store))
        self.assertFalse(keep.startswith(paths.scratch(create=False) + os.sep))

    def test_a_release_pass_keeps_and_a_story_pass_or_another_tier_does_not(self):
        self.assertEqual(tile_keep.resume_of(args()), surface_resume.keep_dir())
        self.assertEqual(tile_keep.resume_of(args(tile_pieces="world")), surface_resume.keep_dir())
        self.assertIsNone(tile_keep.resume_of(args(story_shifts_only=True)))
        self.assertIsNone(tile_keep.resume_of(args(tile_pieces=None)))

    def test_no_release_recipe_names_a_keep_folder(self):
        for tier in ("release-land", "release-world"):
            argv = recipe.command(tier, "map", "out", settle="s", census="c", arda="a", ledges="l", snapshot_run="r")
            self.assertNotIn("--surface-resume", argv, tier)
            self.assertIn("--tile-pieces", argv, tier)

    def test_a_state_kept_by_one_release_is_read_by_the_next(self):
        parts = surface_resume.key_parts("fine stamp", {"rooms": {"1": 2.0}}, code=())
        key = surface_resume.key_of_parts(parts)
        surface_resume.save(os.path.join(tile_keep.resume_of(args()), "stamp"), key, {"state": 1}, parts)
        said = []
        self.assertEqual(surface_resume.load(os.path.join(tile_keep.resume_of(args(tile_pieces="world")), "stamp"), key, parts, said.append),
                         {"state": 1})
        self.assertEqual(said, [])

    def test_the_constraints_keep_stage_ones_entry_beside_the_paints(self):
        folder = os.path.join(surface_resume.keep_dir(), "constraints")
        keys = []
        for sockets in ("stage 1", "the paint"):
            parts = surface_resume.key_parts("constraints", {"sockets": sockets}, code=())
            keys.append(surface_resume.key_of_parts(parts))
            surface_resume.save(folder, keys[-1], {"sockets": sockets}, parts, keep=constraints_cache.KEEP)
        self.assertEqual([surface_resume.load(folder, key) for key in keys], [{"sockets": "stage 1"}, {"sockets": "the paint"}])


class Reads(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = os.path.realpath(self.tmp.name)
        patch = mock.patch.dict(os.environ, {STORE_ENV: os.path.join(self.home, "store", "pieces.sqlite"),
                                             "MUME_CACHE": os.path.join(self.home, "cache"), "SCRATCH": os.path.join(self.home, "scratch")})
        patch.start()
        self.addCleanup(patch.stop)

    def run_folder(self, name):
        work = os.path.join(self.home, "scratch", name, "inputs")
        os.makedirs(work)
        for file, data in (("rooms.json.gz", "rooms"), ("rooms.var", "twin")):
            with open(os.path.join(work, file), "w") as handle:
                handle.write(data)
        return os.path.join(work, "rooms.json.gz"), os.path.join(work, "rooms.var")

    def test_a_twin_beside_a_handed_file_is_named_by_it_and_holds_in_the_next_run(self):
        handed, twin = self.run_folder("release-bake.A")
        with reads.recording() as rec:
            with open(twin) as handle:
                handle.read()
        printed = rec.fingerprint({handed: "arg:rooms"})
        self.assertEqual([name for _, name, _ in printed], ["arg:rooms/../rooms.var"])
        again, _ = self.run_folder("release-bake.B")
        self.assertTrue(reads.unchanged(printed, {"arg:rooms": again}))

    def test_the_memos_and_the_store_are_no_reads(self):
        entry = os.path.join(paths.cache(), "bake-story", "k.parts.json")
        os.makedirs(os.path.dirname(entry))
        with open(entry, "w") as handle:
            handle.write("{}")
        kept = os.path.join(surface_resume.keep_dir(), "stamp")
        os.makedirs(kept)
        with reads.recording() as rec:
            os.listdir(os.path.dirname(entry))
            with open(entry) as handle:
                handle.read()
            os.listdir(kept)
        self.assertEqual(rec.fingerprint(), [])

    def test_an_import_folders_listing_is_no_read(self):
        package = os.path.join(self.home, "pkg")
        os.makedirs(package)
        open(os.path.join(package, "__init__.py"), "w").close()
        data = os.path.join(self.home, "data")
        os.makedirs(data)
        with reads.recording() as rec:
            os.listdir(package)
            os.listdir(data)
        self.assertEqual([name for _, name, _ in rec.fingerprint()], [data])


if __name__ == "__main__":
    unittest.main()
