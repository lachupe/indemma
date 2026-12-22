"""The cave shell's task store (bake/cave_shell/step.py, bake/shared/call_cache.py TaskStore; bake-speed 2026-12-03) on a made-up map: a bake
writes the same bytes with the store or without, cold or warm, in turn or in a pool, its frames whole or cut in tasks (PERF.48 A1+A2); a warm
bake bakes no kept task again; and every kept task's data key holds the data files the modules of its code set read when they are imported (a
task cannot record those), its code set none of them (ADR 0357).

    python3 -m unittest tests.test_cave_shell_store
"""
import glob
import json
import os
import pickle
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests import cave_shell_table  # noqa: E402

IMPORT_READS = """import builtins, json, os, sys
seen, opened = [], builtins.open
def watch(file, mode='r', *rest, **more):
    if isinstance(file, (str, bytes, os.PathLike)):
        seen.append((os.path.abspath(os.fsdecode(file)), os.path.realpath(sys._getframe(1).f_code.co_filename)))
    return opened(file, mode, *rest, **more)
builtins.open = watch
from bake.cave_shell import step
from bake.shared import code_ran
runner = code_ran.runner_files()
root = os.path.realpath(os.getcwd()) + os.sep
read = sorted({p[len(root):] for p, by in seen if p.startswith(root) and by not in runner and not p.endswith(('.py', '.pyc', '.so'))})
held = {m[len(root):]: sorted(d[len(root):] for d in data if d.startswith(root)) for m, data in code_ran.IMPORT_DATA.items() if m.startswith(root)}
print(json.dumps({'read': read, 'held': held}))
"""


class Store(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(folder.cleanup)
        cls.table = table = cave_shell_table.Table(folder.name)
        turn, pool = (os.path.join(folder.name, name) for name in ("kept-in-turn", "kept-in-pool"))
        cls.plain, cls.none = table.bake("off", jobs=1, MUME_CACHE=turn, MUME_BAKE_CALL_CACHE="off")
        cls.runs = {name: table.bake(name, jobs=jobs, MUME_CACHE=cache) for name, jobs, cache in (
            ("turn, cold", 1, turn), ("pool, warm from turn", 2, turn), ("pool, cold", 2, pool), ("turn, warm from pool", 1, pool))}
        cls.entries = {name: sorted(glob.glob(os.path.join(cache, "bake-tasks", "cave-shell", "*.pkl"))) for name, cache in (("turn", turn), ("pool", pool))}

    def test_every_bake_writes_the_bytes_of_whole_frames_in_turn_with_no_store(self):
        self.assertIsNone(self.none)
        for name, (made, _counts) in self.runs.items():
            self.assertEqual(made, self.plain, name)

    def test_a_warm_bake_bakes_nothing_again_whether_a_pool_or_a_bake_in_turn_kept_the_tasks(self):
        for cold, warm in (("turn, cold", "pool, warm from turn"), ("pool, cold", "turn, warm from pool")):
            read, baked = self.runs[cold][1]
            self.assertEqual(read, 0, cold)
            self.assertGreater(baked, 0, cold)
            self.assertEqual(self.runs[warm][1], (baked, 0), warm)
        self.assertEqual(*([os.path.basename(path) for path in paths] for paths in self.entries.values()))

    def test_every_kept_task_holds_the_data_files_the_steps_modules_read_when_imported(self):
        """The data key a task keeps holds what each module of its code set read when imported (code_ran.IMPORT_DATA), its code set none of it
        (ADR 0357), and the recorder misses no read the import made."""
        probed = json.loads(self.table.python(IMPORT_READS).splitlines()[-1])
        read, held = set(probed["read"]), {module: set(data) for module, data in probed["held"].items()}
        self.assertTrue(read)
        self.assertEqual(read - set().union(*held.values()), set())
        for path in self.entries["turn"] + self.entries["pool"]:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
            files = {os.path.relpath(os.path.realpath(os.path.join(ROOT, file)), os.path.realpath(ROOT)).replace(os.sep, "/") for file, _sha in entry["files"]}
            wanted = set().union(*(held.get(module, set()) for module in entry["code"]))
            self.assertEqual(wanted - files, set(), os.path.basename(path))
            self.assertEqual(read & set(entry["code"]), set(), os.path.basename(path))


if __name__ == "__main__":
    unittest.main()
