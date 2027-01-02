"""FIX.1455: the verify's rim check replayed over the tiles the last bake stored, against its world, with no bake. MUME_BAKE_STORE names
another store.

    python3 -m unittest tests.test_rim_level_replay
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import planes_keep, rim_level  # noqa: E402
from bake.shared import paths, store  # noqa: E402
from bake.verification import checks  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")


@unittest.skipUnless(os.path.isfile(paths.bake_store()) and os.path.isfile(os.path.join(WORLD, "planes_faces.json")),
                     "no baked world with its store")
class Replay(unittest.TestCase):
    def test_the_stored_tiles_of_the_last_bake_pass_the_check(self):
        with open(os.path.join(WORLD, "planes_faces.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["tiles"]
        held_store = store.Store(paths.bake_store(), create=False)
        records = []
        for row in rows:
            data = held_store.reader().get_bytes("planes.land.tile", planes_keep.tile_key(row["cells"]))
            if "failed" not in row:
                self.assertIsNotNone(data, "no stored tile %s: the store is not this world's" % row["cells"])
                records.append(planes_keep.outcome_of(data)[1].get("rim_level"))
        held_store.close()
        got = rim_level.gather(records)
        if got is None:
            self.skipTest("the stored tiles were solved before the rim rule left a record: nothing is proven")
        w = checks._World(WORLD)
        self.assertEqual(rim_level.judge(got, w.fine(), w.wet())[1], [])


if __name__ == "__main__":
    unittest.main()
