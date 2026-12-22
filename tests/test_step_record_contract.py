"""Every release step says how it is kept (PERF.91 B4, ADR 0314): a step with a Python entry is launched through bake/shared/step_record.py, which
begins its record before the entry's imports; a step that always runs says why; a step with neither is a pure Godot run kept by its static reach and
the files it is handed. A Python process a bake step starts goes through the same launcher, and nothing else begins a record."""
import ast
import os
import shlex
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402

GODOT_ONLY = ("4",)


SUBPROCESS = ("run", "Popen", "call", "check_call", "check_output")


def dry_run():
    """{tag: argv} of `release.sh --dry-run`, the first command of each step."""
    done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-push", "--map=/nowhere/map.xml"],
                          cwd=ROOT, capture_output=True, text=True, check=True)
    out, tag = {}, None
    for line in done.stdout.splitlines():
        if line.startswith("["):
            tag = line[1:line.index("]")]
        elif line.startswith("    nice -n") and tag is not None:
            out.setdefault(tag, shlex.split(line)[3:])
    return out


def lists_by_name(tree):
    """{name: [the lists assigned to it]} of a module: a command built in a variable before the call that starts it."""
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            out.setdefault(node.targets[0].id, []).append(node.value)
    return out


def python_head(first):
    while isinstance(first, ast.BinOp):
        first = first.left
    head = first.elts[0] if isinstance(first, ast.List) and first.elts else None
    return isinstance(head, ast.Attribute) and head.attr == "executable" or isinstance(head, ast.Constant) and str(head.value).startswith("python")


def python_child(node, assigned=None):
    if not (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr in SUBPROCESS and node.args):
        return False
    first = node.args[0]
    if isinstance(first, ast.Name):
        return any(python_head(value) for value in (assigned or {}).get(first.id, ()))
    return python_head(first)


def sources():
    for base in (os.path.join(ROOT, "bake"), os.path.join(ROOT, "tools")):
        for folder, dirs, files in os.walk(base):
            dirs[:] = [d for d in dirs if d != "__pycache__"]
            for name in files:
                if name.endswith(".py"):
                    path = os.path.join(folder, name)
                    with open(path, encoding="utf-8") as handle:
                        yield os.path.relpath(path, ROOT), ast.parse(handle.read())


class Contract(unittest.TestCase):
    def test_every_recorded_step_is_launched_through_step_record(self):
        commands = dry_run()
        missing = []
        for tag, code in recipe.RELEASE_STEPS.items():
            if not code.entry or tag not in commands:
                continue
            try:
                step_folders.launched(commands[tag], code.entry)
            except ValueError as error:
                missing.append("%s: %s" % (tag, error))
        self.assertEqual(missing, [])
        self.assertTrue([tag for tag, code in recipe.RELEASE_STEPS.items() if code.entry and tag in commands])

    def test_nothing_but_the_launcher_begins_a_record(self):
        found = []
        for name, tree in sources():
            if name == "bake/shared/step_record.py":
                continue
            for node in ast.walk(tree):
                if isinstance(node, ast.Attribute) and node.attr == "begin" and isinstance(node.value, ast.Name) and node.value.id == "step_record":
                    found.append("%s:%d" % (name, node.lineno))
        self.assertEqual(found, [], "a record begun inside an entry misses what its imports read")

    def test_a_python_process_a_bake_step_starts_goes_through_the_launcher(self):
        found = []
        for name, tree in sources():
            if not (name.startswith("bake/") or name in ("tools/world_bake.py", "tools/planes_faces_stage.py")) or name == "bake/recipe.py":
                continue
            assigned = lists_by_name(tree)
            found += ["%s:%d" % (name, node.lineno) for node in ast.walk(tree) if python_child(node, assigned)]
        self.assertEqual(found, [], "start it with bake/shared/step_record.py command(): its reads and code join the step's record")

    def test_every_step_records_always_runs_with_a_reason_or_is_a_godot_run(self):
        for tag, code in recipe.RELEASE_STEPS.items():
            if code.entry:
                self.assertFalse(code.always, tag)
            elif code.always:
                self.assertTrue(code.always.strip(), tag)
            else:
                self.assertIn(tag, GODOT_ONLY, "%s has no entry that records and no reason to always run" % tag)
                self.assertTrue(code.godot, tag)



class Reexec(unittest.TestCase):
    def test_verify_keeps_its_record_across_its_thread_reexec(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            os.makedirs(os.path.join(folder, "world"))
            env = {k: v for k, v in os.environ.items() if k not in ("OMP_NUM_THREADS", "PYTHONHASHSEED")}
            env.update(MUME_STEP_RECORD=os.path.join(folder, "record.json"), BAKE_STEP_SCRATCH=os.path.join(folder, "tmp"))
            subprocess.run([sys.executable, "-m", "bake.shared.step_record", "bake.tools.verify", os.path.join(folder, "world")],
                           cwd=ROOT, env=env, capture_output=True, timeout=300)
            self.assertTrue(os.path.isfile(os.path.join(folder, "record.json")))

    def test_a_runner_module_run_as_a_steps_entry_records_its_own_reads(self):
        import json
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            release = os.path.join(folder, "in")
            os.makedirs(release)
            env = dict(os.environ, MUME_STEP_RECORD=os.path.join(folder, "record.json"), BAKE_STEP_SCRATCH=os.path.join(folder, "tmp"),
                       MUME_STEP_NAMES=json.dumps({folder: "work"}))
            env.pop("MUME_STEP_PARENT", None)
            subprocess.run([sys.executable, "-m", "bake.shared.step_record", "bake.bake_inputs", "release", release, "--out=" + os.path.join(folder, "out")],
                           cwd=ROOT, env=env, capture_output=True, timeout=300)
            with open(os.path.join(folder, "record.json")) as handle:
                record = json.load(handle)
            self.assertIn("bake/bake_inputs.py", record["code"])

    def test_a_hand_layer_a_child_takes_from_a_kept_result_is_in_the_step_s_record(self):
        import json
        import tempfile
        layer = "data/overlays/places_envelopes.json"
        with tempfile.TemporaryDirectory() as folder:
            package = os.path.join(folder, "madeup")
            os.makedirs(package)
            for name, text in (("__init__", ""),
                               ("top", "import subprocess\nfrom bake.shared import step_record\nsubprocess.run(step_record.command('madeup.kid'), check=True)\n"),
                               ("kid", "from bake.shared import call_cache\nLAYER = %r\n\n\ndef made():\n    with open(LAYER) as handle:\n        return len(handle.read())\n\n\n"
                                       "if __name__ == '__main__':\n    call_cache.kept('madeup', [], [LAYER], [], made)\n" % os.path.join(ROOT, layer))):
                with open(os.path.join(package, name + ".py"), "w") as handle:
                    handle.write(text)
            env = dict(os.environ, MUME_STEP_RECORD=os.path.join(folder, "record.json"), MUME_STEP_NAMES=json.dumps({os.path.join(ROOT, "data"): "data"}),
                       MUME_CACHE=os.path.join(folder, "cache"), MUME_BAKE_STORE=os.path.join(folder, "none.sqlite"), PYTHONPATH=folder + os.pathsep + ROOT)
            for name in ("MUME_STEP_PARENT", "MUME_BAKE_CALL_CACHE"):
                env.pop(name, None)
            records = []
            for _run in range(2):
                subprocess.run([sys.executable, "-m", "bake.shared.step_record", "madeup.top"], cwd=ROOT, env=env, capture_output=True, timeout=300, check=True)
                with open(env["MUME_STEP_RECORD"]) as handle:
                    records.append(json.load(handle))
                os.remove(env["MUME_STEP_RECORD"])
                os.remove(env["MUME_STEP_RECORD"] + ".children")
        self.assertIn(layer, [row[1] for row in records[0]["reads"]])
        self.assertNotIn(layer, [row[1] for row in records[1]["reads"]])
        self.assertEqual(records[1]["layers"], [layer])


if __name__ == "__main__":
    unittest.main()
