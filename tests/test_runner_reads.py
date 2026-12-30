"""Whose a read is (bake/shared/reads.py, ADR 0324): a read made by the runner (bake/folders.json `runner`) is the machinery's, no recording takes
it; a runner function that reads for its caller says so (code_ran.for_caller, reads.touch); a folder a run makes is its own with all under it.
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
          "read_json", "file_sha", "tree_sums", "code_sha", "file_stamp", "_stamp"}
CODE = "what code is: the files of a code key, a reach or a code set, held by value in the key"
OWN = "its own records, spools and settings"
MACHINERY = {
    "bake/shared/data_sums.py": {name: "the data sum recorder and cache validation" for name in ("_file_sha", "files_under", "holds", "list_sha", "read_sha")},
    "bake/shared/code_ran.py": dict({name: CODE for name in (
        "Run._join_spool", "Run.code", "Run.hand_up", "_close", "_differs", "_held", "_parsed", "_spool", "source_stamp", "_sum_of",
        "_guard_lines", "path_of", "runner_files", "sums")}, source_cache=OWN, _opened="the import data recorder: it looks only at a file its caller opened"),
    "bake/shared/manifest.py": {name: CODE for name in (
        "_accessors", "code_sha", "_gd_autoloads", "_gd_boot", "_gd_classes", "_kernel_names", "_parse",
        "_project_sha", "_strip_docstrings", "_gd_reach",
        "godot_file_sums", "kernels", "module_file", "shader_reach", "source_bytes")},
    "bake/shared/paths.py": {name: OWN for name in (
        "_start_time", "arda_pulled", "downloads", "has_arda", "has_store_repo", "main", "scratch_dir", "sibling_checkout", "sweep_dead_scratch",
        "user_config", "write_json")},
    "bake/shared/pool_size.py": {name: "the pool's memory rule: free memory, a worker's own and the measured peaks; no output follows them"
                                 for name in ("mem_available_mb", "worker_peak_mb", "_swapped_kb", "_peaks", "_change", "owed_mb", "in_test_run", "sizing")},
    "bake/shared/slot_charge.py": {name: "godot_slot.sh's ledger: its charges, records and the running holders' memory" for name in (
        "load", "update", "start_time", "largest_rss_gb", "private_gb_below", "pools", "holders", "live", "young", "meminfo_gb", "main")},
    "bake/shared/reads.py": {name: "the recorder itself: its frames are nobody's, the frame beyond decides" for name in (
        "Recording._take_spool", "Recording.add", "Recording.adopt", "Recording.moved", "Recording.reads", "_append", "_imports_from",
        "digest", "file_sha")},
    "bake/shared/step_record.py": dict({name: OWN for name in ("_append", "_children", "begin.write", "tool_file")},
                                       _seqs="the step's own bookkeeping: which piece kinds moved, no output follows it",
                                       _ask_row="a question's own record and its answer's sum: the runner asks it again (bake/step_asks.py)",
                                       **{name: CODE for name in ("entry_file", "main")}),
    "bake/shared/step_rows.py": {"read": "bake/folders.json: which code is whose"},
    "bake/shared/write_claims.py": {name: "the note of what a step's processes write: no output follows it" for name in ("_note", "Claims.__init__")},
    "bake/shared/store.py": {name: "the piece store and its spool" for name in ("KindRecord.note", "KindRecord.take", "Store.__init__")},
}


def _called(call):
    target = call.func
    return target.id if isinstance(target, ast.Name) else target.attr if isinstance(target, ast.Attribute) else ""


def _says(function):
    """Whether a function says its reads are its caller's: decorated code_ran.for_caller, or it names them (reads.touch, paths' _named)."""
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
        self.assertEqual(unheld, [], "a runner function reads a file: mark it code_ran.for_caller or reads.touch() when it reads for its caller, "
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

    def test_resource_measurements_are_no_data_of_memos_or_persistent_calls(self):
        from bake.shared import call_cache, pool_size
        from bake.shared.data_sums import SYSTEM

        @code_ran.memo()
        def measure():
            return pool_size.mem_available_mb(), pool_size.worker_peak_mb()

        with code_ran.step("resources") as run:
            _value, files, _code = call_cache.recorded(measure)
        self.assertFalse(any(path.startswith(SYSTEM) for path in run.data_sums()))
        self.assertFalse(any(path.startswith(SYSTEM) for path, _sha in files))

    def test_working_out_a_godot_step_s_code_is_no_read_and_its_sums_hold_the_reach(self):
        """The sums hold the step's code reach; the data file it names is no code (manifest.gd_data())."""
        self.project()
        with reads.recording() as recording:
            before = manifest.godot_file_sums(("bake/step.gd",), project=self.folder)
        self.assertEqual(self.names(recording), [])
        self.assertEqual(sorted(before), ["bake/step.gd", "project.godot", "src/helper.gd"])
        self.assertEqual(manifest.gd_data("bake/step.gd", root=self.folder), ["data/words.json"])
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

    def test_json_helpers_attribute_import_and_memo_data_to_their_caller(self):
        import importlib
        import uuid
        sys.path.insert(0, self.folder)
        self.addCleanup(sys.path.remove, self.folder)
        for suffix, reader in (("json", "paths.read_json"), ("json.gz", "paths.read_json"), ("json", "paths.file_stamp")):
            name = "caller_" + uuid.uuid4().hex
            table = self.write("data/" + name + "." + suffix, "{}")
            if suffix.endswith("gz"):
                import gzip
                with gzip.open(table, "wt") as handle:
                    handle.write("{}")
            module_path = self.write(name + ".py", "from bake.shared import paths, code_ran\n"
                                     "TABLE = " + reader + "(" + repr(table) + ")\n"
                                     "@code_ran.memo()\ndef load():\n    return " + reader + "(" + repr(table) + ")\n")
            module = importlib.import_module(name)
            self.addCleanup(sys.modules.pop, name, None)
            self.assertIn(table, code_ran.IMPORT_DATA[os.path.realpath(module_path)])
            module.load()
            with code_ran.Run("hit", root=self.folder, spooled=False, callers=False) as run:
                module.load()
            self.assertIn(table, run.data_sums())
            self.assertNotIn("data/" + name + "." + suffix, run.code())

    def test_a_memo_s_fill_reads_for_the_step_though_the_runner_calls_it(self):
        one = self.write("data/one.json", "{}")

        @code_ran.memo()
        def loaded(path):
            with open(path) as handle:
                return handle.read()

        with reads.recording() as recording:
            loaded(one)
        self.assertEqual(self.names(recording), ["p/data/one.json"])


if __name__ == "__main__":
    unittest.main()
