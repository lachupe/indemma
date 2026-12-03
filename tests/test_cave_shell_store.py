"""The cave shell's task store (bake/cave_shell/step.py, bake/call_cache.py TaskStore; bake-speed 2026-12-03): a bake with the store writes the
bytes of a bake without it, cold and warm; a warm bake bakes no kept task again; and the key names every data file the step's modules read
when they are imported (a task cannot record those).

    python3 -m pytest tests/test_cave_shell_store.py
"""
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


def bake(folder, name, frames, **env):
    out = os.path.join(folder, name)
    os.makedirs(out)
    done = subprocess.run([sys.executable, "-m", "bake.cave_shell.step", "--out", out, "--frames", frames, "--edges", EDGES, "--jobs", "2"], cwd=ROOT, check=True,
                          capture_output=True, text=True, env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", PYTHONHASHSEED="0", **env))
    counts = re.search(r"(\d+) tasks read back from the store, (\d+) baked", done.stdout)
    WROTE[name] = set(os.listdir(out))
    return [open(os.path.join(out, file), "rb").read() for file in ("cave_shell.bin", "play_zones_cave.json")], counts and tuple(map(int, counts.groups()))


WROTE = {}      # {bake name: the files its step left in OUT}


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
        # SideBySide: the bake lays the side pieces while the step runs (step.start()), so the step writes only the files it names (step.writes())
        from bake.cave_shell import step
        for name, files in WROTE.items():
            self.assertLessEqual(files, set(step.writes()), name)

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
