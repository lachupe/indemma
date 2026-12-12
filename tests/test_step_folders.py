"""One folder a release step (bake/step_folders.py): every step declares what it reads and writes, its command names only its own folder,
the runner fails a step that writes or reads outside it, a done step is not run again, and a moved work folder still resolves."""
import ast
import contextlib
import fcntl
import io
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.shared import manifest  # noqa: E402

UNCHECKED = ("1", "1s", "12")
GODOT_EMPTIES_ITS_LAND = ("4",)
WORK = "/nowhere/work"


def dry_run():
    """{tag: [argv, ...]} of `release.sh --dry-run --work=WORK`."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-push", "--work=" + WORK, "--map=/nowhere/map"],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    out, tag = {}, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            tag = line[1:line.index("]")]
        elif line.startswith("    nice -n") and tag is not None:
            out.setdefault(tag, []).append(shlex.split(line)[3:])
    return out


class Declared(unittest.TestCase):
    """Static: the recipe's reads and writes, and the commands release.sh prints."""

    @classmethod
    def setUpClass(cls):
        cls.commands = dry_run()

    def test_every_checked_step_declares_its_reads_and_writes(self):
        bare = [tag for tag, code in recipe.RELEASE_STEPS.items() if tag not in UNCHECKED and not (code.reads or code.writes)]
        self.assertEqual(bare, [], "these steps declare no reads and no writes (bake/recipe.py Code.reads, Code.writes)")

    def test_reads_name_earlier_steps_and_their_declared_outputs(self):
        problems = []
        for tag in recipe.RELEASE_STEPS:
            try:
                step_folders.links(tag)
            except step_folders.Broke as error:
                problems.append(str(error))
        self.assertEqual(problems, [])

    def test_every_release_output_has_one_last_writer_and_the_place_step_links_it(self):
        steps = [tag for tag in recipe.RELEASE_STEPS if tag != "11"]
        last = {}
        for tag in steps:
            for name in step_folders.file_writes(tag):
                last[name] = tag
        missing = sorted(name for name in manifest.OUTPUTS if name not in last)
        self.assertEqual(missing, [], "release outputs no step writes")
        placed = step_folders.links("11")
        wrong = sorted("%s from %s, its last writer is %s" % (name, placed.get(name), last[name]) for name in manifest.OUTPUTS
                       if placed.get(name) != last[name])
        self.assertEqual(wrong, [])

    def test_every_path_under_the_work_folder_is_the_steps_own(self):
        problems = []
        for tag, commands in self.commands.items():
            for words in commands:
                for word in words:
                    for value in (word, word.partition("=")[2]):
                        if value.startswith(WORK + "/") and not value.startswith("%s/%s/" % (WORK, tag)) and value != "%s/%s" % (WORK, tag):
                            problems.append("%s: %s" % (tag, word))
        self.assertEqual(sorted(set(problems)), [])

    def test_every_godot_run_reads_the_land_from_its_own_in(self):
        problems = []
        for tag, commands in self.commands.items():
            for words in commands:
                if not any(word.endswith("run.sh") for word in words) or tag in GODOT_EMPTIES_ITS_LAND:
                    continue
                fine = [word for word in words if word.startswith("MUME_WORLD_FINE=")]
                if not fine or not fine[0].partition("=")[2].startswith("%s/%s/in" % (WORK, tag)):
                    problems.append(tag)
        self.assertEqual(problems, [])


class Runner(unittest.TestCase):
    """A made-up recipe of three steps with shell commands, in a work folder of its own and a piece store of its own."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.work = os.path.join(self.tmp, "run", "work")
        os.makedirs(self.work)
        self.counter = os.path.join(self.tmp, "counter")
        self.sums = {"a": {"a.sh": "1"}, "b": {"b.sh": "1"}, "c": {"c.sh": "1"}}
        self.steps = {
            "a": recipe.Code(writes=("one.txt",)),
            "b": recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",)),
            "c": recipe.Code(reads=(("a", "*.txt"), ("b", "two.txt")), writes=("three.txt",)),
        }
        env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
        env.update({"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"), "BAKE_LOCK": os.path.join(self.tmp, "bake.lock")})
        patches = [mock.patch.dict(os.environ, env, clear=True),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(step_folders, "step_sums", side_effect=lambda tag, python=True: dict(self.sums[tag]))]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)

    def writable(self):
        if os.path.isdir(self.tmp):
            subprocess.run(["chmod", "-R", "u+w", self.tmp], check=False)

    def command(self, tag, script=None):
        own = os.path.join(self.work, tag)
        standard = {
            "a": "echo a >> %s; echo one > %s/out/one.txt" % (self.counter, own),
            "b": "echo b >> %s; cat %s/in/one.txt > %s/out/two.txt" % (self.counter, own, own),
            "c": "echo c >> %s; cat %s/in/one.txt %s/in/two.txt > %s/out/three.txt" % (self.counter, own, own, own),
        }
        return ["bash", "-c", script if script is not None else standard[tag]]

    def run_all(self, **scripts):
        codes = {}
        for tag in self.steps:
            codes[tag] = step_folders.run(tag, self.work, self.command(tag, scripts.get(tag)))
            if codes[tag]:
                break
        return codes

    def ran(self):
        if not os.path.exists(self.counter):
            return []
        with open(self.counter) as handle:
            ran = handle.read().split()
        os.remove(self.counter)
        return ran

    def log(self, tag):
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            return handle.read()

    def test_three_steps_run_and_each_reads_through_its_links(self):
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), ["a", "b", "c"])
        link = os.path.join(self.work, "c", "in", "two.txt")
        self.assertTrue(os.path.islink(link))
        self.assertFalse(os.path.isabs(os.readlink(link)))
        self.assertFalse(os.path.exists(os.path.join(self.work, "c", "tmp")))
        with open(os.path.join(self.work, "c", "out", "three.txt")) as handle:
            self.assertEqual(handle.read(), "one\none\n")

    def test_a_step_that_writes_into_another_steps_folder_fails_naming_the_file(self):
        stray = os.path.join(self.work, "a", "stray.txt")
        codes = self.run_all(b="cat %s/b/in/one.txt > %s/b/out/two.txt; echo x > %s" % (self.work, self.work, stray))
        self.assertEqual(codes["b"], 1)
        self.assertIn(stray, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_step_that_leaves_an_undeclared_name_fails(self):
        codes = self.run_all(a="echo one > %s/a/out/one.txt; echo x > %s/a/out/extra.txt" % (self.work, self.work))
        self.assertEqual(codes["a"], 1)
        self.assertIn("extra.txt", self.log("a"))

    def test_a_step_that_misses_a_declared_output_fails(self):
        codes = self.run_all(a="true")
        self.assertEqual(codes["a"], 1)
        self.assertIn("one.txt", self.log("a"))

    def test_a_step_cannot_write_into_its_in(self):
        codes = self.run_all(b="echo x > %s/b/in/new.txt && cat %s/b/in/one.txt > %s/b/out/two.txt" % (self.work, self.work, self.work))
        self.assertNotEqual(codes["b"], 0)
        codes = self.run_all(b="echo x > %s/b/in/one.txt; cat %s/b/in/one.txt > %s/b/out/two.txt" % (self.work, self.work, self.work))
        with open(os.path.join(self.work, "a", "out", "one.txt")) as handle:
            self.assertEqual(handle.read(), "one\n")

    def test_a_step_that_writes_under_data_fails(self):
        target = os.path.join(manifest.PROJECT, "data", "step-folders-test-%d.txt" % os.getpid())
        self.addCleanup(lambda: os.path.exists(target) and os.remove(target))
        codes = self.run_all(a="echo one > %s/a/out/one.txt; echo x > %s" % (self.work, target))
        self.assertEqual(codes["a"], 1)
        self.assertIn(target, self.log("a"))

    def test_a_python_step_that_reads_another_steps_file_it_does_not_declare_fails(self):
        module = os.path.join(self.tmp, "code", "foldtest", "reader.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        with open(module, "w") as handle:
            handle.write("import sys\nopen(sys.argv[1]).read()\nopen(sys.argv[2], 'w').write('x')\n")
        self.run_all()
        self.steps["c"] = recipe.Code(reads=(("b", "two.txt"),), writes=("three.txt",), entry="foldtest.reader")
        with mock.patch.dict(os.environ, {"PYTHONPATH": os.path.dirname(os.path.dirname(module))}):
            code = step_folders.run("c", self.work, [sys.executable, "-m", "foldtest.reader", os.path.join(self.work, "a", "out", "one.txt"),
                                                     os.path.join(self.work, "c", "out", "three.txt")])
        self.assertEqual(code, 1)
        self.assertIn("work/a/out/one.txt", self.log("c"))
        with mock.patch.dict(os.environ, {"PYTHONPATH": os.path.dirname(os.path.dirname(module))}):
            code = step_folders.run("c", self.work, [sys.executable, "-m", "foldtest.reader", os.path.join(self.work, "c", "in", "two.txt"),
                                                     os.path.join(self.work, "c", "out", "three.txt")])
        self.assertEqual(code, 0, self.log("c"))

    def test_a_done_step_is_not_run_again_and_a_removed_one_is(self):
        self.run_all()
        self.ran()
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), [])
        self.assertEqual(step_folders.forget(self.work, "b"), ["b", "c"])
        self.run_all()
        self.assertEqual(self.ran(), ["b", "c"])

    def test_a_changed_code_sum_runs_the_step_and_every_step_reading_what_changed(self):
        self.run_all()
        self.ran()
        self.sums["a"]["a.sh"] = "2"
        self.run_all(a="echo a >> %s; echo another > %s/a/out/one.txt" % (self.counter, self.work))
        self.assertEqual(self.ran(), ["a", "b", "c"])

    def test_a_step_that_makes_the_same_output_again_leaves_the_later_steps_done(self):
        self.run_all()
        self.ran()
        self.sums["a"]["a.sh"] = "2"
        self.run_all()
        self.assertEqual(self.ran(), ["a"])

    def test_manual_takes_the_steps_before_its_start_as_they_are(self):
        self.run_all()
        self.ran()
        self.sums["a"]["a.sh"] = "2"
        step_folders.forget(self.work, "c")
        for tag in self.steps:
            step_folders.run(tag, self.work, self.command(tag), manual_from="c")
        self.assertEqual(self.ran(), ["c"])

    def test_a_moved_work_folder_runs_nothing_and_every_link_resolves(self):
        self.run_all()
        self.ran()
        moved = os.path.join(self.tmp, "elsewhere", "work")
        os.makedirs(os.path.dirname(moved))
        shutil.move(self.work, moved)
        self.work = moved
        self.assertEqual(self.run_all(), {"a": 0, "b": 0, "c": 0})
        self.assertEqual(self.ran(), [])
        for tag in self.steps:
            for name in os.listdir(os.path.join(moved, tag, "in")):
                self.assertTrue(os.path.exists(os.path.join(moved, tag, "in", name)), (tag, name))

    def test_a_first_try_links_the_files_of_a_kept_old_layout_run(self):
        kept = os.path.join(self.tmp, "kept")
        os.makedirs(os.path.join(kept, "inputs", "no_land"))
        with open(os.path.join(kept, "inputs", "no_land", "one.txt"), "w") as handle:
            handle.write("old\n")
        code = step_folders.run("b", self.work, self.command("b"), from_run=kept)
        self.assertEqual(code, 0, self.log("b"))
        with open(os.path.join(self.work, "b", "out", "two.txt")) as handle:
            self.assertEqual(handle.read(), "old\n")

    def test_a_step_that_writes_an_undeclared_piece_kind_fails(self):
        writer = os.path.join(self.tmp, "writer.py")
        with open(writer, "w") as handle:
            handle.write("from bake.shared import paths, store\nheld = store.Store(paths.bake_store())\n"
                         "with held.tx() as tx:\n    tx.put('stray_kind', 'k', 1, 'stray')\n")
        codes = self.run_all(a="echo one > %s/a/out/one.txt; PYTHONPATH=%s %s %s" % (self.work, ROOT, sys.executable, writer))
        self.assertEqual(codes["a"], 1)
        self.assertIn("stray_kind", self.log("a"))


class TryAll(Runner):
    def run_try_all(self, start=None, stop=None, scripts=None):
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            code = step_folders.try_all(self.work, lambda tag: self.command(tag, (scripts or {}).get(tag)), start, stop)
        return code, said.getvalue()

    def test_the_steps_run_in_recipe_order_and_a_second_pass_keeps_them(self):
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, ["a", "b", "c"]))
        self.assertEqual([line.split(",")[0] for line in said.splitlines() if line.startswith("step ")],
                         ["step a: passed", "step b: passed", "step c: passed"])
        self.assertIn("1 files", said)
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, []))
        self.assertEqual(said.count("done, kept"), 3)

    def test_a_deleted_step_runs_again_and_the_steps_around_it_stay_kept_when_it_makes_the_same_bytes(self):
        self.run_try_all()
        self.ran()
        step_folders.remove(self.work, "b")
        code, said = self.run_try_all()
        self.assertEqual((code, self.ran()), (0, ["b"]))
        self.assertIn("step a: done, kept", said)
        self.assertIn("step c: done, kept", said)

    def test_it_stops_at_the_first_failure_and_prints_the_checks_message(self):
        code, said = self.run_try_all(scripts={"b": "echo b >> %s; echo x > %s/out/stray.txt" % (self.counter, os.path.join(self.work, "b"))})
        self.assertEqual(code, 1)
        self.assertEqual(self.ran(), ["a", "b"])
        self.assertIn("step b: failed", said)
        self.assertIn("stray.txt", said)
        self.assertNotIn("step c", said)

    def test_from_and_to_bound_the_steps(self):
        self.run_try_all(stop="b")
        self.assertEqual(self.ran(), ["a", "b"])
        code, said = self.run_try_all(start="b")
        self.assertEqual((code, self.ran()), (0, ["c"]))
        self.assertNotIn("step a", said)

    def test_a_step_without_reads_and_writes_stops_it(self):
        self.steps["b"] = recipe.Code()
        code, said = self.run_try_all()
        self.assertEqual(code, 1)
        self.assertIn("not converted: b", said)
        self.assertEqual(self.ran(), ["a"])


class Glob(unittest.TestCase):
    def test_a_read_glob_matches_the_producers_declared_writes(self):
        steps = {"a": recipe.Code(writes=("x.bin", "y.bin", "z.json")), "b": recipe.Code(reads=(("a", "*.bin"), ("a", "z.json")))}
        with mock.patch.object(recipe, "RELEASE_STEPS", steps):
            self.assertEqual(step_folders.links("b"), {"x.bin": "a", "y.bin": "a", "z.json": "a"})


def release_output_paths(path):
    """[line, ...] where the module at `path` names a release output of data/world as a path: a whitespace-free literal ending 'data/world/<name>' or a join of
    'data/world' (or 'data', 'world') with <name>, <name> in manifest.OUTPUTS."""
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    names = sorted(manifest.OUTPUTS, key=len, reverse=True)
    pattern = re.compile(r"\S*data/world/(%s)" % "|".join(re.escape(name) for name in names))
    hits = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str) and pattern.fullmatch(node.value):
            hits.add(node.lineno)
        if isinstance(node, ast.Call):
            parts = [a.value if isinstance(a, ast.Constant) and isinstance(a.value, str) else None for a in node.args]
            for at, part in enumerate(parts):
                if part is None:
                    continue
                after = None
                if part.rstrip("/").endswith("data/world") and at + 1 < len(parts):
                    after = parts[at + 1]
                elif part == "world" and at >= 1 and parts[at - 1] is not None and parts[at - 1].rstrip("/").endswith("data") and at + 1 < len(parts):
                    after = parts[at + 1]
                if after in manifest.OUTPUTS:
                    hits.add(node.lineno)
    return sorted(hits)


def python_modules():
    found = [os.path.join(ROOT, "tools", "world_bake.py")]
    for folder, _dirs, files in os.walk(os.path.join(ROOT, "bake")):
        found += [os.path.join(folder, name) for name in files if name.endswith(".py")]
    return sorted(found)


ALLOWLIST = {
    "bake/cave_shell/step.py:418": "step 6c falls back to the last release's edges when --edges is absent",
}


class NoGuessedReleasePaths(unittest.TestCase):
    def test_no_module_names_a_release_output_of_data_world_as_a_path(self):
        hits = {}
        for path in python_modules():
            for line in release_output_paths(path):
                hits["%s:%d" % (os.path.relpath(path, ROOT), line)] = True
        fresh = sorted(set(hits) - set(ALLOWLIST))
        self.assertEqual(fresh, [], "a step can fall back to the last release instead of its in/: read the file from in/")
        stale = sorted(set(ALLOWLIST) - set(hits))
        self.assertEqual(stale, [], "allowlisted lines that no longer name a release output: delete them from ALLOWLIST")


class GodotDetection(unittest.TestCase):
    def test_detects_run_sh_commands_and_godot_file_declaration(self):
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["env", "MUME_WORLD_FINE=x", "./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(), ["tools/godot_slot.sh", "./run.sh", "--headless"]))
        self.assertTrue(step_folders.uses_godot(recipe.Code(files=(recipe.GODOT_RUN,)), ["python3", "-m", "bake.far.far_levels"]))
        self.assertFalse(step_folders.uses_godot(recipe.Code(entry="bake.edges.transform_edges"), ["python3", "-m", "bake.edges.transform_edges"]))
        self.assertFalse(step_folders.uses_godot(recipe.Code(), ["bash", "-c", "echo ./run.sh"]))

    def test_missing_bwrap_fails_loudly(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            os.makedirs(work)
            steps = {"a": recipe.Code(writes=("one.txt",), files=(recipe.GODOT_RUN,))}
            with mock.patch.object(recipe, "RELEASE_STEPS", steps), \
                    mock.patch.object(step_folders, "step_sums", return_value={"a.sh": "1"}), \
                    mock.patch.object(shutil, "which", return_value=None):
                code = step_folders.run("a", work, ["./run.sh"])
            self.assertEqual(code, 1)
            with open(os.path.join(work, "a", step_folders.LOG)) as handle:
                self.assertIn("bwrap", handle.read())
            self.assertFalse(os.path.exists(os.path.join(work, "a", step_folders.DONE)))

    @unittest.skipUnless(shutil.which("bwrap"), "bwrap is not installed")
    def test_isolated_binds_gpu_devices_and_slot_folder_when_present(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            slots = os.path.join(tmp, "slots")
            os.makedirs(slots)
            for sub in ("in", "out", "tmp"):
                os.makedirs(os.path.join(work, "a", sub))
            env = dict(os.environ, GODOT_SLOT_DIR=slots)
            wrapped = step_folders.isolated("a", work, ["./run.sh"], recipe.Code(files=(recipe.GODOT_RUN,)), env=env)
            pairs = list(zip(wrapped, wrapped[1:], wrapped[2:]))
            self.assertIn(("--bind", os.path.realpath(slots), os.path.realpath(slots)), pairs)
            if os.path.exists("/dev/dri"):
                self.assertIn(("--dev-bind", "/dev/dri", "/dev/dri"), pairs)

    @unittest.skipUnless(shutil.which("bwrap"), "bwrap is not installed")
    def test_isolated_does_not_create_missing_host_folders(self):
        with tempfile.TemporaryDirectory() as tmp:
            work = os.path.join(tmp, "work")
            for sub in ("in", "out", "tmp"):
                os.makedirs(os.path.join(work, "a", sub))
            missing = {
                "XDG_DATA_HOME": os.path.join(tmp, "no-data"),
                "XDG_CACHE_HOME": os.path.join(tmp, "no-cache"),
                "XDG_CONFIG_HOME": os.path.join(tmp, "no-config"),
                "INDEMMA_TOOL_LOGS": os.path.join(tmp, "no-logs"),
                "GODOT_SLOT_DIR": os.path.join(tmp, "no-slots"),
                "MUME_CACHE": os.path.join(tmp, "no-mume-cache"),
            }
            env = dict(os.environ, **missing)
            step_folders.isolated("a", work, ["./run.sh"], recipe.Code(files=(recipe.GODOT_RUN,), entry="bake.demo"), env=env)
            for path in missing.values():
                self.assertFalse(os.path.exists(path), path)


@unittest.skipUnless(shutil.which("bwrap"), "bwrap is not installed")
class GodotReads(unittest.TestCase):
    """A Godot step (a run.sh command or Code.files naming run.sh) runs under bwrap: its own in/ and declared sources stay reachable,
    sibling checkouts, another step's out/ and data/world release outputs fail loudly, /tmp writes stay off the host, and stray files beside
    the store fail check()."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.root = os.path.join(self.tmp, "root")
        self.project = os.path.join(self.root, "checkout")
        self.sibling = os.path.join(self.root, "sibling")
        self.work = os.path.join(self.root, "storage", "work")
        self.store_dir = os.path.join(self.root, "storage", "bake-store")
        self.cache_dir = os.path.join(self.root, "storage", "cache")
        self.map_dir = os.path.join(self.root, "maps")
        self.arda_dir = os.path.join(self.root, "arda")
        self.world = os.path.join(self.project, "data", "world")
        for folder in (self.project, self.sibling, self.work, self.store_dir, self.map_dir, self.arda_dir, self.world):
            os.makedirs(folder)
        with open(os.path.join(self.world, "people.json"), "w") as handle:
            handle.write('{"release": true}\n')
        with open(os.path.join(self.world, "bake.json"), "w") as handle:
            handle.write('{"input": true}\n')
        with open(os.path.join(self.sibling, "secret.json"), "w") as handle:
            handle.write('{"sibling": true}\n')
        with open(os.path.join(self.map_dir, "map.txt"), "w") as handle:
            handle.write("map-data\n")
        with open(os.path.join(self.arda_dir, "dem.txt"), "w") as handle:
            handle.write("arda-data\n")
        self.sums = {"a": {"a.sh": "1"}, "b": {"b.sh": "1"}}
        self.steps = {
            "a": recipe.Code(writes=("one.txt", "secret.txt")),
            "b": recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",)),
        }
        patches = [mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.store_dir, "pieces.sqlite"),
                                                "MUME_CACHE": self.cache_dir,
                                                "MUME_MAP": self.map_dir}),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(manifest, "PROJECT", self.project),
                   mock.patch.object(step_folders, "WORLD", self.world),
                   mock.patch.object(step_folders.paths, "arda", return_value=self.arda_dir),
                   mock.patch.object(step_folders, "step_sums", side_effect=lambda tag, python=True: dict(self.sums[tag]))]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)
        self.run_sh = os.path.join(self.project, "run.sh")
        with open(self.run_sh, "w") as handle:
            handle.write("#!/usr/bin/env bash\nset -e\nexec bash -c \"$1\"\n")
        os.chmod(self.run_sh, 0o755)
        self.assertEqual(step_folders.run("a", self.work, ["bash", "-c",
            "echo one > %s/a/out/one.txt; echo secret > %s/a/out/secret.txt" % (self.work, self.work)]), 0)

    def writable(self):
        if os.path.isdir(self.tmp):
            subprocess.run(["chmod", "-R", "u+w", self.tmp], check=False)

    def log(self, tag):
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            return handle.read()

    def test_a_run_sh_script_reading_its_own_in_and_declared_sources_passes(self):
        script = "cat %s/b/in/one.txt %s/bake.json %s/map.txt %s/dem.txt > %s/b/out/two.txt" % (
            self.work, self.world, self.map_dir, self.arda_dir, self.work)
        code = step_folders.run("b", self.work, ["env", "MUME_WORLD_FINE=%s/b/in" % self.work, self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.work, "b", step_folders.DONE)))
        with open(os.path.join(self.work, "b", "out", "two.txt")) as handle:
            self.assertEqual(handle.read(), 'one\n{"input": true}\nmap-data\narda-data\n')

    def test_a_run_sh_script_reading_a_sibling_folder_of_the_checkout_fails_naming_the_file(self):
        sibling_file = os.path.join(self.sibling, "secret.json")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (sibling_file, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(sibling_file, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_run_sh_script_reading_another_steps_out_fails_naming_the_file(self):
        secret = os.path.join(self.work, "a", "out", "secret.txt")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (secret, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(secret, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_run_sh_script_reading_a_data_world_release_output_fails_naming_the_file(self):
        release_out = os.path.join(self.world, "people.json")
        code = step_folders.run("b", self.work, [self.run_sh, "cat %s > %s/b/out/two.txt" % (release_out, self.work)])
        self.assertNotEqual(code, 0)
        self.assertIn(release_out, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))

    def test_a_write_to_system_temp_does_not_reach_the_host(self):
        marker = os.path.join(os.sep, "tmp", "step-folders-bwrap-%d.txt" % os.getpid())
        self.addCleanup(lambda: os.path.exists(marker) and os.remove(marker))
        script = "echo escape > %s && test -f %s && cat %s/b/in/one.txt > %s/b/out/two.txt" % (marker, marker, self.work, self.work)
        code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertFalse(os.path.exists(marker))

    def test_a_godot_step_cannot_write_into_its_in_or_another_steps_folder(self):
        code = step_folders.run("b", self.work, [self.run_sh, "echo x > %s/b/in/new.txt" % self.work])
        self.assertNotEqual(code, 0)
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))
        stray = os.path.join(self.work, "a", "stray.txt")
        code = step_folders.run("b", self.work, [self.run_sh, "echo x > %s" % stray])
        self.assertNotEqual(code, 0)
        self.assertFalse(os.path.exists(stray))

    def test_a_python_step_declaring_godot_run_isolates_its_child_and_catches_stray_store_files(self):
        module = os.path.join(self.project, "code", "foldtest", "godot_caller.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        with open(module, "w") as handle:
            handle.write(
                "import os, subprocess, sys\n"
                "from bake.shared import paths, store\n"
                "subprocess.run(['cat', sys.argv[1]], check=True)\n"
                "with open(sys.argv[2], 'w') as out:\n"
                "    out.write(open(sys.argv[3]).read())\n"
                "held = store.Store(paths.bake_store())\n"
                "try:\n"
                "    with held.tx() as tx:\n"
                "        tx.put('demo', 'k', 1, 'demo')\n"
                "finally:\n"
                "    held.close()\n"
                "if len(sys.argv) > 4:\n"
                "    with open(sys.argv[4], 'w') as extra:\n"
                "        extra.write('stray')\n"
            )
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt", ("store", "demo")),
                                      files=(recipe.GODOT_RUN,), entry="foldtest.godot_caller")
        py_path = os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT
        own_in = os.path.join(self.work, "b", "in", "one.txt")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        secret = os.path.join(self.work, "a", "out", "secret.txt")
        release_out = os.path.join(self.world, "people.json")
        sibling_file = os.path.join(self.sibling, "secret.json")
        store_stray = os.path.join(self.store_dir, "stray.txt")
        for blocked in (secret, release_out, sibling_file):
            with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
                code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", blocked, own_out, own_in])
            self.assertNotEqual(code, 0)
            self.assertIn(blocked, self.log("b"))
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", own_in, own_out, own_in, store_stray])
        self.assertEqual(code, 1)
        self.assertIn(store_stray, self.log("b"))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", step_folders.DONE)))
        os.remove(store_stray)
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.godot_caller", own_in, own_out, own_in])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.work, "b", step_folders.DONE)))

    def test_cold_native_and_call_caches_work_under_bwrap_and_stray_files_fail_check(self):
        module = os.path.join(self.project, "code", "foldtest", "cold_cache.py")
        os.makedirs(os.path.dirname(module))
        open(os.path.join(os.path.dirname(module), "__init__.py"), "w").close()
        src = os.path.join(self.project, "code", "foldtest", "tiny.c")
        with open(src, "w") as handle:
            handle.write("int add_one(int x) { return x + 1; }\n")
        with open(module, "w") as handle:
            handle.write(
                "import ctypes, os, sys\n"
                "from bake.shared import call_cache, native_cache\n"
                "so = native_cache.library('tiny_b6', [sys.argv[1]], kind='c')\n"
                "assert so and ctypes.CDLL(so).add_one(41) == 42, (so, native_cache.status('tiny_b6'))\n"
                "def compute():\n"
                "    with open(sys.argv[2], 'w') as out:\n"
                "        out.write(open(sys.argv[3]).read())\n"
                "    return 42\n"
                "assert call_cache.kept('b6_demo', ['k'], [sys.argv[3]], [sys.argv[2]], compute) == 42\n"
                "if len(sys.argv) > 4:\n"
                "    with open(sys.argv[4], 'w') as stray:\n"
                "        stray.write('nope')\n"
            )
        self.steps["b"] = recipe.Code(reads=(("a", "one.txt"),), writes=("two.txt",),
                                      files=(recipe.GODOT_RUN,), entry="foldtest.cold_cache")
        py_path = os.path.dirname(os.path.dirname(module)) + os.pathsep + ROOT
        own_in = os.path.join(self.work, "b", "in", "one.txt")
        own_out = os.path.join(self.work, "b", "out", "two.txt")
        self.assertFalse(os.path.exists(self.cache_dir))
        with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_BAKE_CALL_CACHE": "on"}):
            code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.cold_cache", src, own_out, own_in])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(any(name.endswith(".so") for name in os.listdir(os.path.join(self.cache_dir, "native"))))
        self.assertTrue(any(name.endswith(".pkl") for name in os.listdir(os.path.join(self.cache_dir, "bake-calls", "b6_demo"))))
        for stray in (os.path.join(self.cache_dir, "native", "stray.txt"),
                      os.path.join(self.cache_dir, "bake-calls", "stray.json"),
                      os.path.join(self.cache_dir, "bake-calls", "b6_demo", "people.json")):
            step_folders.remove(self.work, "b")
            with mock.patch.dict(os.environ, {"PYTHONPATH": py_path, "MUME_BAKE_CALL_CACHE": "on"}):
                code = step_folders.run("b", self.work, [sys.executable, "-m", "foldtest.cold_cache", src, own_out, own_in, stray])
            self.assertEqual(code, 1, stray)
            self.assertIn(stray, self.log("b"))
            os.remove(stray)

    def test_cold_dot_godot_is_writable_and_stray_files_in_it_fail_check(self):
        dot_godot = os.path.join(self.project, ".godot")
        self.assertFalse(os.path.exists(dot_godot))
        script = (
            "touch %s/import.lock && echo ok > %s/global_script_class_cache.cfg && "
            "mkdir -p %s/imported && echo x > %s/imported/a.ctex && "
            "cat %s/b/in/one.txt > %s/b/out/two.txt"
        ) % (dot_godot, dot_godot, dot_godot, dot_godot, self.work, self.work)
        code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(dot_godot, "global_script_class_cache.cfg")))
        stray = os.path.join(dot_godot, "people.json")
        step_folders.remove(self.work, "b")
        code = step_folders.run("b", self.work, [self.run_sh, "echo leak > %s && cat %s/b/in/one.txt > %s/b/out/two.txt" % (stray, self.work, self.work)])
        self.assertEqual(code, 1)
        self.assertIn(stray, self.log("b"))

    def test_real_cold_godot_import_and_class_name_run_passes_under_bwrap(self):
        engine = step_folders.paths.machine("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
        if not engine or not os.path.isfile(engine):
            self.skipTest("no Godot binary configured")
        with open(os.path.join(self.project, "project.godot"), "w") as handle:
            handle.write('config_version=5\n[application]\nconfig/name="b6cold"\n')
        with open(os.path.join(self.project, "demo.gd"), "w") as handle:
            handle.write("class_name B6ColdDemo\nextends RefCounted\n")
        with open(os.path.join(self.project, "probe.gd"), "w") as handle:
            handle.write(
                "extends SceneTree\n"
                "func _initialize() -> void:\n"
                "\tvar d := B6ColdDemo.new()\n"
                "\tvar out := OS.get_cmdline_user_args()[0]\n"
                "\tvar f := FileAccess.open(out, FileAccess.WRITE)\n"
                "\tf.store_string('ok:' + str(d != null) + '\\n')\n"
                "\tf.close()\n"
                "\tquit(0)\n"
            )
        script = (
            "%s --headless --path %s --import && "
            "%s --headless --path %s --script %s/probe.gd -- %s/b/out/two.txt"
        ) % (shlex.quote(engine), shlex.quote(self.project), shlex.quote(engine), shlex.quote(self.project),
             shlex.quote(self.project), shlex.quote(self.work))
        cold_home = os.path.join(self.tmp, "empty-home")
        os.makedirs(cold_home)
        env = {k: v for k, v in os.environ.items() if k not in ("XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME", "INDEMMA_TOOL_LOGS", "GODOT_SLOT_DIR")}
        env["HOME"] = cold_home
        with mock.patch.dict(os.environ, env, clear=True):
            code = step_folders.run("b", self.work, [self.run_sh, script])
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.project, ".godot", "global_script_class_cache.cfg")))
        with open(os.path.join(self.work, "b", "out", "two.txt")) as handle:
            self.assertEqual(handle.read(), "ok:true\n")
        self.assertEqual(os.listdir(cold_home), [])


class BakeLock(unittest.TestCase):
    """try and try-all take the same bake lock release.sh takes (<storage>/bake.lock or BAKE_LOCK) and fail fast if held."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.work = os.path.join(self.tmp, "work")
        os.makedirs(self.work)
        self.lock = os.path.join(self.tmp, "bake.lock")
        self.steps = {"a": recipe.Code(writes=("one.txt",))}
        env = {k: v for k, v in os.environ.items() if k != "BAKE_LOCK_HELD"}
        env.update({"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"), "BAKE_LOCK": self.lock})
        patches = [mock.patch.dict(os.environ, env, clear=True),
                   mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
                   mock.patch.object(step_folders, "step_sums", return_value={"a.sh": "1"})]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)

    def writable(self):
        if os.path.isdir(self.tmp):
            subprocess.run(["chmod", "-R", "u+w", self.tmp], check=False)

    def _is_locked(self):
        with open(self.lock, "a") as probe:
            try:
                fcntl.flock(probe.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                return True
            fcntl.flock(probe.fileno(), fcntl.LOCK_UN)
            return False

    def test_try_fails_fast_when_bake_lock_is_held(self):
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            said = io.StringIO()
            with mock.patch.object(step_folders, "_begin", side_effect=AssertionError("must not begin while locked")), \
                    contextlib.redirect_stdout(said):
                code = step_folders.try_step("a", self.work)
        self.assertNotEqual(code, 0)
        self.assertIn(self.lock, said.getvalue())

    def test_try_all_fails_fast_when_bake_lock_is_held(self):
        ran = []
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            said = io.StringIO()
            with contextlib.redirect_stdout(said):
                code = step_folders.try_all(self.work, lambda tag: ran.append(tag) or ["true"])
            self.assertNotEqual(code, 0)
            self.assertIn(self.lock, said.getvalue())
            self.assertEqual(ran, [])
            cli_said = io.StringIO()
            with mock.patch.object(step_folders, "_begin", side_effect=AssertionError("must not begin while locked")), \
                    contextlib.redirect_stdout(cli_said):
                cli_code = step_folders.main(["try-all", "--work=" + self.work])
            self.assertNotEqual(cli_code, 0)
            self.assertIn(self.lock, cli_said.getvalue())

    def test_try_and_try_all_hold_the_bake_lock_while_running_and_release_it(self):
        seen = []

        def cmd(tag):
            seen.append((tag, self._is_locked(), os.environ.get("BAKE_LOCK_HELD")))
            return ["bash", "-c", "echo one > %s/%s/out/one.txt" % (self.work, tag)]

        code = step_folders.try_all(self.work, cmd)
        self.assertEqual(code, 0)
        self.assertEqual(seen, [("a", True, "1")])
        self.assertFalse(self._is_locked())
        self.assertNotIn("BAKE_LOCK_HELD", os.environ)
        step_folders.remove(self.work, "a")
        seen.clear()
        with mock.patch.object(step_folders, "_begin"), \
                mock.patch.object(step_folders, "release_command", side_effect=lambda tag, w, m: cmd(tag)):
            code = step_folders.try_step("a", self.work)
        self.assertEqual(code, 0)
        self.assertEqual(seen, [("a", True, "1")])
        self.assertFalse(self._is_locked())
        self.assertNotIn("BAKE_LOCK_HELD", os.environ)

    def test_try_honours_bake_lock_held_from_outer_caller(self):
        with open(self.lock, "a") as holder:
            fcntl.flock(holder.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            with mock.patch.dict(os.environ, {"BAKE_LOCK_HELD": "1"}):
                code = step_folders.try_all(self.work, lambda tag: ["bash", "-c", "echo one > %s/%s/out/one.txt" % (self.work, tag)])
        self.assertEqual(code, 0)


if __name__ == "__main__":
    unittest.main()
