"""A file a run writes before it reads it is its own output, not an input (bake/shared/reads.py, PERF.91 B4): reading it back is not a read."""
import importlib
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from unittest import mock  # noqa: E402

from bake.shared import paths, reads  # noqa: E402


class Created(unittest.TestCase):
    def test_an_output_read_back_is_no_read_and_an_input_rewritten_is(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            held = os.path.join(folder, "held.txt")
            made = os.path.join(folder, "made.txt")
            atomic = os.path.join(folder, "atomic.txt")
            with open(held, "w") as handle:
                handle.write("1")
            with reads.recording() as rec:
                with open(held) as handle:
                    handle.read()
                with open(made, "w") as handle:
                    handle.write("x")
                with open(made) as handle:
                    handle.read()
                with open(atomic + ".part", "w") as handle:
                    handle.write("y")
                os.replace(atomic + ".part", atomic)
                with open(atomic) as handle:
                    handle.read()
            names = {row[1] for row in rec.fingerprint({folder: "d"})}
        self.assertIn("d/held.txt", names)
        self.assertNotIn("d/made.txt", names)
        self.assertNotIn("d/atomic.txt", names)


if __name__ == "__main__":
    unittest.main()


class ImportListings(unittest.TestCase):
    def child_writes(self, path, text):
        import subprocess
        subprocess.run([sys.executable, "-c", "import sys; open(sys.argv[1], 'w').write(sys.argv[2])", path, text], check=True)

    def test_a_file_a_child_makes_and_the_step_then_reads_is_the_run_s_own(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            emit = os.path.join(folder, "emit.json")
            with reads.recording() as rec:
                self.assertFalse(os.path.exists(emit))
                self.child_writes(emit, "{}")
                with open(emit) as handle:
                    handle.read()
            printed = rec.fingerprint({folder: "d"})
        self.assertEqual([row for row in printed if row[1] == "d/emit.json"], [])
        self.assertEqual([row for row in printed if row[2] == reads.REWRITTEN], [])

    def test_an_input_there_at_the_first_look_and_rewritten_by_a_child_stays_rewritten(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            held = os.path.join(folder, "held.json")
            with open(held, "w") as handle:
                handle.write("1")
            with reads.recording() as rec:
                self.assertTrue(os.path.exists(held))
                with open(held) as handle:
                    handle.read()
                self.child_writes(held, "22")
            printed = rec.fingerprint({folder: "d"})
        self.assertIn(["f", "d/held.json", reads.REWRITTEN], printed)

    def test_a_file_made_and_removed_inside_the_run_leaves_no_read(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            emit = os.path.join(folder, "emit.json")
            with reads.recording() as rec:
                self.assertFalse(os.path.exists(emit))
                self.child_writes(emit, "{}")
                with open(emit) as handle:
                    handle.read()
                os.remove(emit)
            printed = rec.fingerprint({folder: "d"})
        self.assertEqual([row for row in printed if row[1] == "d/emit.json"], [])

    def test_an_input_absent_at_the_end_too_is_still_a_read(self):
        with tempfile.TemporaryDirectory() as folder:
            folder = os.path.realpath(folder)
            optional = os.path.join(folder, "optional.json")
            with reads.recording() as rec:
                self.assertFalse(os.path.exists(optional))
            printed = rec.fingerprint({folder: "d"})
        self.assertIn(["s", "d/optional.json", "none"], printed)

    def test_the_listing_of_a_namespace_packages_folder_is_no_read(self):
        with tempfile.TemporaryDirectory() as root:
            root = os.path.realpath(root)
            name = "nsfix_%d" % os.getpid()
            os.makedirs(os.path.join(root, name))
            with open(os.path.join(root, name, "leaf.py"), "w") as handle:
                handle.write("VALUE = 1\n")
            sys.path.insert(0, root)
            self.addCleanup(sys.path.remove, root)
            self.addCleanup(lambda: [sys.modules.pop(n) for n in list(sys.modules) if n.startswith(name)])
            importlib.import_module(name + ".leaf")
            self.assertTrue(reads.ignored(os.path.join(root, name), "l"))
            self.assertFalse(reads.ignored(os.path.join(root, name), "f"))


class StepNames(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.work = os.path.realpath(self.tmp.name)
        for tag in ("5", "7"):
            os.makedirs(os.path.join(self.work, tag, "in"))
            os.makedirs(os.path.join(self.work, tag, "tmp"))
            with open(os.path.join(self.work, tag, "in", "a.json"), "w") as handle:
                handle.write("1")
        self.cwd = os.getcwd()
        os.chdir(self.work)
        self.addCleanup(os.chdir, self.cwd)
        prior = os.environ.pop("BAKE_STEP_SCRATCH", None)
        self.addCleanup(lambda: os.environ.__setitem__("BAKE_STEP_SCRATCH", prior) if prior else os.environ.pop("BAKE_STEP_SCRATCH", None))

    def as_step(self, tag):
        os.environ["BAKE_STEP_SCRATCH"] = os.path.join(self.work, tag, "tmp")

    def kept_by_5(self):
        self.as_step("5")
        with reads.recording() as rec:
            with open(os.path.join(self.work, "5", "in", "a.json")) as handle:
                handle.read()
            os.stat(self.work)
        return reads.data_fingerprint(rec)

    def test_a_step_names_its_own_folder_and_a_later_step_checks_its_own(self):
        kept = self.kept_by_5()
        self.assertIn(["f", "step/in/a.json", reads.digest("f", os.path.join(self.work, "5", "in", "a.json"))], kept)
        self.assertEqual([row for row in kept if row[1].startswith(reads.STEP + "/..")], [])
        self.as_step("7")
        self.assertTrue(reads.unchanged(kept))
        with open(os.path.join(self.work, "7", "in", "a.json"), "w") as handle:
            handle.write("2")
        self.assertFalse(reads.unchanged(kept))

    def test_a_step_name_outside_a_step_is_no_match_even_for_an_absent_file(self):
        self.assertFalse(reads.unchanged([["f", "step/in/gone.json", "none"]]))

    def test_a_step_does_not_reuse_a_state_naming_another_steps_files(self):
        kept = [["f", os.path.join(self.work, "5", "in", "a.json"), reads.digest("f", os.path.join(self.work, "5", "in", "a.json"))]]
        self.as_step("7")
        self.assertFalse(reads.unchanged(kept))

    def kept(self, path):
        return [["f", path, reads.digest("f", path)]]

    def test_a_step_reuses_a_state_naming_a_committed_input_of_data_world_not_a_release_output(self):
        self.as_step("7")
        self.assertTrue(reads.unchanged(self.kept(os.path.join(reads.WORLD, "bake.json"))))
        self.assertFalse(reads.unchanged(self.kept(os.path.join(reads.WORLD, "world.json"))))

    def test_a_step_does_not_reuse_a_state_naming_another_runs_work_folder(self):
        with tempfile.TemporaryDirectory() as scratch:
            scratch = os.path.realpath(scratch)
            other = os.path.join(scratch, "release-bake.old", "5", "in")
            os.makedirs(other)
            with open(os.path.join(other, "a.json"), "w") as handle:
                handle.write("1")
            self.as_step("7")
            with mock.patch.object(paths, "machine_scratch", return_value=scratch):
                self.assertFalse(reads.unchanged(self.kept(os.path.join(other, "a.json"))))
