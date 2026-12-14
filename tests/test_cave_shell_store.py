"""The cave shell's task store (bake/cave_shell/step.py, bake/shared/call_cache.py TaskStore; bake-speed 2026-12-03): a bake with the store writes the
bytes of a bake without it, cold and warm; a warm bake bakes no kept task again; and every kept task's data key holds the data files the
modules of its code set read when they are imported (a task cannot record those), its code set none of them (ADR 0357).

    python3 -m pytest tests/test_cave_shell_store.py
"""
# reads: world
import glob
import json
import os
import pickle
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests.test_cave_shell_identity import EDGES, SMALL  # noqa: E402


def bake(folder, name, frames, jobs="2", edges=EDGES, **env):
    out = os.path.join(folder, name)
    os.makedirs(out)
    done = subprocess.run([sys.executable, "-m", "bake.cave_shell.step", "--out", out, "--frames", frames, "--edges", edges, "--jobs", jobs], cwd=ROOT, check=True,
                          capture_output=True, text=True, env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", PYTHONHASHSEED="0", **env))
    counts = re.search(r"(\d+) tasks read back from the store, (\d+) baked", done.stdout)
    return [open(os.path.join(out, file), "rb").read() for file in ("cave_shell.bin", "play_zones_cave.json")], counts and tuple(map(int, counts.groups()))


class Store(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
    def test_the_store_writes_the_bytes_of_no_store_and_a_warm_bake_bakes_nothing_again(self):
        with tempfile.TemporaryDirectory() as d:
            frames = os.path.join(d, "frames.json")
            with open(frames, "w") as handle:
                json.dump([SMALL], handle)
            cache = os.path.join(d, "cache")
            plain, none = bake(d, "off", frames, MUME_CACHE=cache, MUME_BAKE_CALL_CACHE="off")
            cold, first = bake(d, "cold", frames, MUME_CACHE=cache)
            warm, second = bake(d, "warm", frames, MUME_CACHE=cache)
        self.assertIsNone(none)
        self.assertEqual(plain, cold)
        self.assertEqual(plain, warm)
        self.assertEqual(first[0], 0)
        self.assertGreater(first[1], 0)
        self.assertEqual(second, (first[1], 0))

    @unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
    def test_a_bake_in_turn_and_a_bake_in_a_pool_keep_their_tasks_under_the_same_keys(self):
        """The pool is lowered by free memory, to one process on a busy machine (step.workers()): what a bake in turn kept, a bake in a pool
        reads back, and the other way round."""
        with tempfile.TemporaryDirectory() as d:
            frames = os.path.join(d, "frames.json")
            with open(frames, "w") as handle:
                json.dump([SMALL], handle)
            one, two = os.path.join(d, "one"), os.path.join(d, "two")
            turn, first = bake(d, "turn", frames, "1", MUME_CACHE=one)
            pool, second = bake(d, "pool", frames, "2", MUME_CACHE=one)
            pool2, third = bake(d, "pool2", frames, "2", MUME_CACHE=two)
            turn2, fourth = bake(d, "turn2", frames, "1", MUME_CACHE=two)
        self.assertEqual(turn, pool)
        self.assertEqual(pool2, turn2)
        self.assertEqual(second, (first[1], 0))
        self.assertEqual(fourth, (third[1], 0))

    @unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
    def test_every_kept_task_holds_the_data_files_the_steps_modules_read_when_imported(self):
        """A task cannot record what its modules read when they were imported: the data key it keeps holds what each module of its code set
        read (code_ran.IMPORT_DATA), its code set none of it (ADR 0357), and the recorder misses no read the import made."""
        probe = ("import builtins, json, os, sys\n"
                 "seen, opened = [], builtins.open\n"
                 "def watch(file, mode='r', *rest, **more):\n"
                 "    if isinstance(file, (str, bytes, os.PathLike)):\n"
                 "        seen.append((os.path.abspath(os.fsdecode(file)), os.path.realpath(sys._getframe(1).f_code.co_filename)))\n"
                 "    return opened(file, mode, *rest, **more)\n"
                 "builtins.open = watch\n"
                 "from bake.cave_shell import step\n"
                 "from bake.shared import code_ran\n"
                 "runner = code_ran.runner_files()\n"
                 "root = os.path.realpath(os.getcwd()) + os.sep\n"
                 "read = sorted({p[len(root):] for p, by in seen if p.startswith(root) and by not in runner and not p.endswith(('.py', '.pyc', '.so'))})\n"
                 "held = {m[len(root):]: sorted(d[len(root):] for d in data if d.startswith(root)) for m, data in code_ran.IMPORT_DATA.items() if m.startswith(root)}\n"
                 "print(json.dumps({'read': read, 'held': held}))\n")
        done = subprocess.run([sys.executable, "-c", probe], cwd=ROOT, check=True, capture_output=True, text=True, env=dict(os.environ, OMP_NUM_THREADS="1"))
        probed = json.loads(done.stdout.splitlines()[-1])
        read, held = set(probed["read"]), {module: set(data) for module, data in probed["held"].items()}
        self.assertTrue(read)
        self.assertEqual(read - set().union(*held.values()), set())
        with tempfile.TemporaryDirectory() as d:
            frames = os.path.join(d, "frames.json")
            with open(frames, "w") as handle:
                json.dump([SMALL], handle)
            cache = os.path.join(d, "cache")
            bake(d, "cold", frames, MUME_CACHE=cache)
            entries = glob.glob(os.path.join(cache, "bake-tasks", "cave-shell", "*.pkl"))
            self.assertTrue(entries)
            for path in entries:
                with open(path, "rb") as handle:
                    entry = pickle.load(handle)
                files = {os.path.relpath(os.path.realpath(file), os.path.realpath(ROOT)).replace(os.sep, "/") for file, _sha in entry["files"]}
                wanted = set().union(*(held.get(module, set()) for module in entry["code"]))
                self.assertEqual(wanted - files, set(), os.path.basename(path))
                self.assertEqual(read & set(entry["code"]), set(), os.path.basename(path))

if __name__ == "__main__":
    unittest.main()
