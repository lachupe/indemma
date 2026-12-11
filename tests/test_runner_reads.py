"""Whose a read is (bake/shared/reads.py, ADR 0324): a read made by the runner (bake/folders.json `runner`) is the machinery's, no recording takes
it; a runner function that reads for its caller says so (reads.for_caller, reads.touch); a folder a run makes is its own with all under it.
Every function of the runner that opens, stats or lists is held here to one of the kinds: a new one in none fails."""
import ast
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import code_ran, manifest, paths, reads  # noqa: E402

ACCESS = {"open", "stat", "lstat", "listdir", "scandir", "walk", "isfile", "isdir", "exists", "lexists", "getsize", "getmtime", "glob", "iglob",
          "read_json", "file_sha", "tree_sums", "_code_sha", "file_stamp", "_stamp"}
CODE = "what code is: the files of a code key, a reach or a code set, held by value in the key"
OWN = "its own records, spools and settings"
MACHINERY = {
    "bake/shared/code_ran.py": {name: CODE for name in (
        "Run._join_spool", "Run.code", "Run.hand_up", "_bindings", "_close", "_held", "_parsed", "_spool", "_stamp", "_sum_of", "changed_files",
        "path_of", "runner_files", "sums", "unchanged")},
    "bake/shared/manifest.py": {name: CODE for name in (
        "_code_sha", "_gd_autoloads", "_gd_boot", "_gd_classes", "_parse", "_project_sha", "_strip_docstrings", "code_key", "gd_files",
        "godot_file_sums", "kernels", "module_file", "native_builds", "shader_reach", "source_bytes")},
    "bake/shared/paths.py": {name: OWN for name in (
        "_start_time", "arda_pulled", "downloads", "has_arda", "has_store_repo", "main", "scratch_dir", "sibling_checkout", "sweep_dead_scratch",
        "user_config", "write_json")},
    "bake/shared/reads.py": {name: "the recorder itself: its frames are nobody's, the frame beyond decides" for name in (
        "Recording._take_spool", "Recording.add", "Recording.adopt", "Recording.made_folder", "Recording.reads", "_append", "_imports_from",
        "digest", "file_sha", "fingerprint")},
    "bake/shared/step_record.py": {name: OWN for name in ("_append", "_children", "begin.write", "tool_file")},
    "bake/shared/step_rows.py": {"read": "bake/folders.json: which code is whose"},
    "bake/shared/store.py": {name: "the piece store and its spool" for name in ("KindRecord.note", "KindRecord.take", "Store.__init__")},
}


def _called(call):
    target = call.func
    return target.id if isinstance(target, ast.Name) else target.attr if isinstance(target, ast.Attribute) else ""


def _says(function):
    """Whether a function says its reads are its caller's: decorated reads.for_caller, or it names them (reads.touch, paths' _named)."""
    for decorator in function.decorator_list:
        if isinstance(decorator, ast.Attribute) and decorator.attr == "for_caller":
            return True
    return any(isinstance(node, ast.Call) and _called(node) in ("touch", "_named") for node in ast.walk(function))


def accesses(path):
    """({function: it says its reads are its caller's} of the functions of `path` that open, stat or list a file)."""
    with open(path) as handle:
        tree = ast.parse(handle.read())
    out = {}

    def visit(node, scope, says):
        for child in ast.iter_child_nodes(node):
            inner, said = scope, says
            if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
                inner = child.name if scope == "" else scope + "." + child.name
                said = says or _says(child)
            elif isinstance(child, ast.ClassDef):
                inner = child.name
            if isinstance(child, ast.Call) and _called(child) in ACCESS and scope:
                out[scope] = says
            visit(child, inner, said)
    visit(tree, "", False)
    return out


class EveryRunnerRead(unittest.TestCase):
    def test_every_file_access_of_the_runner_is_the_machinery_s_by_name_or_said_to_be_the_caller_s(self):
        unheld, gone = [], []
        for path in sorted(code_ran.runner_files()):
            rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
            found = accesses(path)
            named = MACHINERY.get(rel, {})
            unheld += ["%s %s" % (rel, name) for name, says in sorted(found.items()) if not says and name not in named]
            gone += ["%s %s" % (rel, name) for name in sorted(named) if name not in found or found[name]]
        self.assertEqual(unheld, [], "a runner function reads a file: mark it reads.for_caller or reads.touch() when it reads for its caller, "
                                     "else name it in MACHINERY with why its read is nobody's input")
        self.assertEqual(gone, [], "MACHINERY names a function that reads no file any more, or that says its reads are its caller's")


class WhoseRead(unittest.TestCase):
    def setUp(self):
        self.folder = os.path.realpath(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.folder, True)

    def write(self, rel, text):
        path = os.path.join(self.folder, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            handle.write(text)
        return path

    def project(self):
        self.write("project.godot", "[autoload]\n")
        self.write("bake/step.gd", 'extends Node\nvar words = "res://data/words.json"\nfunc run():\n\treturn Helper.new()\n')
        self.write("src/helper.gd", "class_name Helper\n")
        self.write("tests/other_smoke.gd", "extends Node\n")
        self.write("data/words.json", "{}")

    def names(self, recording):
        return sorted({row[1] for row in recording.fingerprint({self.folder: "p"})})

    def test_working_out_a_godot_step_s_code_is_no_read_and_its_sums_hold_the_reach(self):
        self.project()
        with reads.recording() as recording:
            before = manifest.godot_file_sums(("bake/step.gd",), project=self.folder)
        self.assertEqual(self.names(recording), [])
        self.assertEqual(sorted(before), ["bake/step.gd", "data/words.json", "project.godot", "src/helper.gd"])
        self.write("tests/other_smoke.gd", "extends Node\nvar changed = 1\n")
        self.assertEqual(manifest.godot_file_sums(("bake/step.gd",), project=self.folder), before)
        self.write("src/helper.gd", "class_name Helper\nvar changed = 1\n")
        self.assertNotEqual(manifest.godot_file_sums(("bake/step.gd",), project=self.folder), before)

    def test_a_sum_a_caller_asks_of_its_files_is_the_caller_s_read(self):
        one = self.write("data/one.json", "{}")
        with reads.recording() as recording:
            manifest.file_sha(one)
            manifest.tree_sums(os.path.join(self.folder, "data"))
            paths.read_json(one)
            paths.read_json(os.path.join(self.folder, "data", "none.json"), missing_ok=True)
        self.assertEqual([name for name in self.names(recording) if name.endswith(".json")], ["p/data/none.json", "p/data/one.json"])
        self.assertIn(["l", "p/data", reads.digest("l", os.path.join(self.folder, "data"))], recording.fingerprint({self.folder: "p"}))

    def test_a_memo_s_fill_reads_for_the_step_though_the_runner_calls_it(self):
        one = self.write("data/one.json", "{}")

        @code_ran.memo()
        def loaded(path):
            with open(path) as handle:
                return handle.read()

        with reads.recording() as recording:
            loaded(one)
        self.assertEqual(self.names(recording), ["p/data/one.json"])

    def test_a_folder_the_run_makes_is_its_own_with_all_under_it(self):
        held = self.write("held/in.txt", "1")
        with reads.recording() as recording:
            made = tempfile.mkdtemp(dir=self.folder)
            os.makedirs(os.path.join(self.folder, "held"), exist_ok=True)
            with open(held) as handle:
                handle.read()
            import subprocess
            subprocess.run([sys.executable, "-c", "import sys; open(sys.argv[1], 'w').write('x')", os.path.join(made, "child.bin")], check=True)
            with open(os.path.join(made, "child.bin")) as handle:
                handle.read()
            os.listdir(made)
            shutil.rmtree(made)
        printed = recording.fingerprint({self.folder: "p"})
        inside = "p/" + os.path.basename(made)
        self.assertEqual([row[1] for row in printed if row[1] == inside or row[1].startswith(inside + "/")], [])
        self.assertIn("p/held/in.txt", {row[1] for row in printed})
        self.assertEqual([row for row in printed if row[2] == reads.REWRITTEN], [])

    def test_a_folder_that_was_there_is_no_folder_the_run_made(self):
        held = self.write("held/in.txt", "1")
        with reads.recording() as recording:
            os.makedirs(os.path.join(self.folder, "held"), exist_ok=True)
            with open(held) as handle:
                handle.read()
            with open(held, "w") as handle:
                handle.write("2")
        self.assertIn(["f", "p/held/in.txt", reads.REWRITTEN], recording.fingerprint({self.folder: "p"}))


if __name__ == "__main__":
    unittest.main()
