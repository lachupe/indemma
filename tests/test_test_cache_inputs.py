"""Python harness cache invalidation; isolated repositories and no Godot."""
from tests.quick_gate_support import Scratch, test_cache
from tools.part_cache import Parts


class PythonInputs(Scratch):
    def keys(self):
        keys = test_cache.Keys(self.repo)
        self.assertEqual(keys.coarse(test_cache.PYTHON), "-")
        reads = [("d", "tools"), ("f", "tests/tiers.txt"), ("f", "tests/test_fine.py"),
                 *(("f", path) for path in sorted(test_cache.PROCESS_FILES))]
        python = Parts(self.repo, {}).fine_key("python.test_fine.py", reads)
        return python, keys.coarse("alpha_smoke")

    def test_tested_tool_changes_invalidate_python_only(self):
        before = self.keys()
        for path in ("tools/test_cache.py", "tools/pick_tests.py", "tools/quick_gate.sh",
                     "tools/verifier.sh", "tools/worktree_setup.sh"):
            with self.subTest(path=path):
                file = self.repo / path
                original = file.read_bytes()
                file.write_bytes(original + b"\n# cache mutation\n")
                changed = self.keys()
                self.assertNotEqual(before[0], changed[0])
                self.assertEqual(before[1], changed[1])
                self.git("add", path)
                self.git("commit", "-qm", "change tested tool")
                self.assertNotEqual(before[0], self.keys()[0])
                self.assertEqual(before[1], self.keys()[1])
                file.write_bytes(original)
                self.git("add", path)
                self.git("commit", "-qm", "restore tested tool")
                before = self.keys()

    def test_full_manifest_is_a_python_input(self):
        before = self.keys()
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("unused_smoke map\n")
        changed = self.keys()
        self.assertNotEqual(before[0], changed[0])
        self.assertEqual(before[1], changed[1])

    def test_new_tool_and_test_changes_are_inputs(self):
        before = self.keys()[0]
        (self.repo / "tools/new_tool.py").write_text("VALUE = 1\n")
        self.assertNotEqual(before, self.keys()[0])
        (self.repo / "tools/new_tool.py").unlink()
        (self.repo / "tests/test_fine.py").write_text("# changed test\n")
        self.assertNotEqual(before, self.keys()[0])

    def test_prose_and_unchanged_inputs_keep_cache(self):
        before = self.keys()
        self.assertEqual(before, self.keys())
        (self.repo / "docs").mkdir()
        (self.repo / "docs/task.md").write_text("A task changed.\n")
        self.assertEqual(before, self.keys())
        self.git("add", "docs/task.md")
        self.git("commit", "-qm", "documentation")
        self.assertEqual(before, self.keys())
