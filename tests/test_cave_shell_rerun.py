"""The cave shell step run again (PERF.78, FIX.1068; bake/cave_shell/step.py, bake/ways/shell_pieces.py): a frame whose input changed
bakes its own tasks again and no other frame's, and a second run on its own folder reads every task back, writes the same bytes and puts no way piece again.

    python3 -m pytest tests/test_cave_shell_rerun.py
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
from tests.test_cave_shell_store import bake  # noqa: E402

OTHER = "space:a-dank-grotto"
GIVEN = os.path.join(os.path.dirname(EDGES), "ways.json.gz")
SEATED = "space:a-dark-tunnel-2"


class Rerun(unittest.TestCase):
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

    @unittest.skipUnless(os.path.exists(EDGES) and os.path.exists(GIVEN), "no baked edge table and way records (data/world)")
    def test_a_second_run_on_its_own_folder_reads_every_task_back_and_writes_the_same_bytes(self):
        import shutil
        with tempfile.TemporaryDirectory() as d:
            out = os.path.join(d, "world")
            os.makedirs(out)
            edges = os.path.join(out, "edges.json.gz")
            shutil.copyfile(EDGES, edges)
            from bake.shared.store import Store
            from bake.ways import shell_pieces, way_pieces, way_records
            pieces = os.path.join(d, "pieces.sqlite")
            given = way_records.read(GIVEN)
            seed = Store(pieces)
            try:
                with seed.tx() as tx:
                    way_pieces.put(tx, given["ends"], way_records.sides(given), {})
                    tx.set_step(way_pieces.BY, "ran")
            finally:
                seed.close()
            frames = os.path.join(d, "frames.json")
            with open(frames, "w") as handle:
                json.dump([SMALL, SEATED], handle)
            runs = []
            for _ in range(2):
                done = subprocess.run([sys.executable, "-m", "bake.cave_shell.step", "--out", out, "--frames", frames, "--edges", edges,
                                       "--ways-store", pieces, "--jobs", "2"], cwd=ROOT, check=True, capture_output=True, text=True,
                                      env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1", PYTHONHASHSEED="0",
                                               MUME_CACHE=os.path.join(d, "cache")))
                counts = re.search(r"(\d+) tasks read back from the store, (\d+) baked", done.stdout)
                files = [open(os.path.join(out, name), "rb").read() for name in ("cave_shell.bin", "play_zones_cave.json")]
                store = Store(pieces)
                tx = store.reader()
                files.append({kind: tx.all_bytes(kind) for kind in shell_pieces.KINDS})
                files.append(max(tx.seqs(shell_pieces.KINDS).values()))
                store.close()
                runs.append((files,
                             tuple(map(int, counts.groups()))))
        (first, cold), (second, warm) = runs
        self.assertEqual(first, second)
        self.assertEqual(warm, (cold[1], 0))


if __name__ == "__main__":
    unittest.main()
