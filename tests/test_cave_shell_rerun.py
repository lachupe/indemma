"""The cave shell step run again (PERF.78, FIX.1068; bake/cave_shell/step.py, bake/ways/shell_pieces.py): a second run on its own folder reads
every task back, writes the same bytes and puts no way piece again. A frame whose input changed: test_cave_shell_per_room.py.

    python3 -m unittest tests.test_cave_shell_rerun
"""
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edge_land import side_way_pieces  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.ways import shell_pieces, way_pieces, way_records  # noqa: E402
from tests import cave_shell_table  # noqa: E402


class Rerun(unittest.TestCase):
    def test_a_second_run_on_its_own_folder_reads_every_task_back_and_writes_the_same_bytes(self):
        with tempfile.TemporaryDirectory() as folder:
            table = cave_shell_table.Table(folder)
            pieces, given = os.path.join(folder, "pieces.sqlite"), cave_shell_table.ways()
            store = Store(pieces)
            self.addCleanup(store.close)
            with store.tx() as tx:
                way_pieces.put(tx, given["ends"])
                side_way_pieces.put(tx, way_records.sides(given))
                tx.set_step(way_pieces.BY, "ran")
            runs = []
            for _ in range(2):
                files, counts = table.bake("world", ways_store=pieces, MUME_CACHE=os.path.join(folder, "cache"))
                reader = store.reader()
                runs.append((files, {kind: reader.all_bytes(kind) for kind in shell_pieces.KINDS}, reader.seqs(shell_pieces.KINDS), counts))
        (*first, cold), (*second, warm) = runs
        for kind, made in first[1].items():
            self.assertEqual(bool(made), kind != shell_pieces.SLAB, kind)
        self.assertEqual(first, second)
        self.assertEqual(cold[0], 0)
        self.assertEqual(warm, (cold[1], 0))


if __name__ == "__main__":
    unittest.main()
