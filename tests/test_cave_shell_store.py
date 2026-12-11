"""The cave shell's task store (bake/cave_shell/step.py, bake/shared/call_cache.py TaskStore; bake-speed 2026-12-03): a bake with the store writes the
bytes of a bake without it, cold and warm; a warm bake bakes no kept task again; a frame whose input changed bakes its own tasks again and
no other frame's (PERF.78); and the key names every data file the step's modules read when they are imported (a task cannot record those).

    python3 -m pytest tests/test_cave_shell_store.py
"""
# reads: world
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests.test_cave_shell_identity import EDGES, SMALL  # noqa: E402


OTHER = "space:a-dank-grotto"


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
    def test_a_changed_frame_bakes_its_own_tasks_again_and_reads_the_others_back(self):
        import gzip
        with tempfile.TemporaryDirectory() as d:
            with gzip.open(EDGES, "rt") as handle:
                table = json.load(handle)
            edges = os.path.join(d, "edges.json.gz")
            with gzip.open(edges, "wt") as handle:
                json.dump(table, handle)
            frames = os.path.join(d, "frames.json")
            with open(frames, "w") as handle:
                json.dump([SMALL, OTHER], handle)
            alone = os.path.join(d, "alone.json")
            with open(alone, "w") as handle:
                json.dump([OTHER], handle)
            cache = os.path.join(d, "cache")
            _, first = bake(d, "cold", frames, MUME_CACHE=cache, edges=edges)
            room = sorted(table["frames"][OTHER]["rooms"])[0]
            table["frames"][OTHER]["rooms"][room][5] = float(table["frames"][OTHER]["rooms"][room][5]) + 0.5
            with gzip.open(edges, "wt") as handle:
                json.dump(table, handle)
            _, second = bake(d, "changed", frames, MUME_CACHE=cache, edges=edges)
            _, own = bake(d, "alone", alone, MUME_CACHE=os.path.join(d, "fresh"), edges=edges)
        self.assertEqual(own[0], 0)
        self.assertEqual(second, (first[1] - own[1], own[1]))

    def test_the_key_names_every_data_file_the_steps_modules_read_when_imported(self):
        probe = ("import builtins, os, sys\n"
                 "seen, opened = [], builtins.open\n"
                 "def watch(file, mode='r', *rest, **more):\n"
                 "    if isinstance(file, (str, bytes, os.PathLike)): seen.append(os.path.abspath(os.fsdecode(file)))\n"
                 "    return opened(file, mode, *rest, **more)\n"
                 "builtins.open = watch\n"
                 "from bake.cave_shell import step\n"
                 "root = os.getcwd() + os.sep\n"
                 "print('\\n'.join(sorted({p[len(root):] for p in seen if p.startswith(root) and not p.endswith(('.py', '.pyc', '.so'))})))\n"
                 "print('KEY ' + ' '.join(step.IMPORT_READS))\n")
        done = subprocess.run([sys.executable, "-c", probe], cwd=ROOT, check=True, capture_output=True, text=True, env=dict(os.environ, OMP_NUM_THREADS="1"))
        lines = done.stdout.strip().splitlines()
        named = set(lines[-1].split()[1:])
        self.assertEqual(set(lines[:-1]) - named, set(), "the cave shell's imports read data files its task store's key does not name (step.IMPORT_READS)")


if __name__ == "__main__":
    unittest.main()
