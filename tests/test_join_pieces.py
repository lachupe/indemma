"""The planes join's objects as pieces (bake/planes/join_pieces.py, FEAT.517 round 2 worker A): a pass with its objects read back from the store
gives the bytes the plain pass gives, cold, warm, and after an edit (incremental == cold)."""
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from bake.planes import join_pieces
from bake.shared import piece_digest
from bake.water import banks  # noqa: E402
from bake.water import water_verdict as V  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from tests.step_codes import codes  # noqa: E402


def world(seed=3, rows=700, columns=90):
    """A river down the middle of a rough slope: land under its sheet on both banks (the bank rule raises it)."""
    rng = np.random.default_rng(seed)
    land = (rng.random((rows, columns)) * 0.4 + np.linspace(-0.6, 0.6, columns)[None, :]).astype(np.float32)
    final = np.zeros((rows, columns), np.int32)
    final[:, 40:48] = 1
    final[300:420, 40:48] = 2
    sheet = np.where(final > 0, np.where(final == 2, 0.4, 0.5), np.nan).astype(np.float32)
    held = np.zeros((rows, columns), bool)
    held[100:110, 30:38] = True
    return land, final, sheet, held


class JoinPiecesTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "pieces.sqlite")

    def tearDown(self):
        self.tmp.cleanup()

    def settle(self, land, final, sheet, held, step):
        out = land.copy()
        store = Store(self.path) if step else None
        with codes({step: "test"} if step else {}):
            pieces = join_pieces.Patches(step, "banks", store=store) if step else None
        report = banks.settle(out, final, sheet, held, gentle=[2], pieces=pieces)
        counts = pieces.done() if pieces else None
        if store:
            store.close()
        return out, report, counts

    def test_banks_cold_warm_and_edit(self):
        self.assertGreater(V.BAND, 0)
        land, final, sheet, held = world()
        plain, plain_rep, _ = self.settle(land, final, sheet, held, None)
        self.assertGreater(plain_rep["raised"], 0)
        cold, cold_rep, counts = self.settle(land, final, sheet, held, "planes.land.join")
        self.assertEqual(plain.tobytes(), cold.tobytes())
        self.assertEqual(plain_rep, cold_rep)
        self.assertTrue(counts.startswith("0/"))
        warm, warm_rep, counts = self.settle(land, final, sheet, held, "planes.land.join")
        self.assertEqual(plain.tobytes(), warm.tobytes())
        self.assertEqual(plain_rep, warm_rep)
        self.assertFalse(counts.startswith("0/"))
        edited = land.copy()
        edited[20:30, 50:60] -= 0.5
        inc, inc_rep, counts = self.settle(edited, final, sheet, held, "planes.land.join")
        os.remove(self.path)
        again, again_rep, _ = self.settle(edited, final, sheet, held, "planes.land.join")
        self.assertEqual(inc.tobytes(), again.tobytes())
        self.assertEqual(inc_rep, again_rep)
        self.assertNotEqual(inc.tobytes(), plain.tobytes())

    def pooled(self, run, step, workers):
        """`run(pieces)` with BAKE_PIECE_WORKERS=`workers` and the pass's pieces of `step` (None: no store): its bytes and the counts."""
        from unittest import mock
        store = Store(self.path) if step else None
        with codes({step: "test"} if step else {}):
            pieces = join_pieces.Patches(step, "pass", store=store) if step else None
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers)}):
            out = run(pieces)
        counts = pieces.done() if pieces else None
        if store:
            store.close()
        return out, counts

    def cold_warm_edit(self, run, edit):
        plain, _ = self.pooled(run, None, 1)
        cold, counts = self.pooled(run, "planes.land.join", 4)
        self.assertEqual(cold, plain)
        self.assertTrue(counts.startswith("0/"), counts)
        warm, counts = self.pooled(run, "planes.land.join", 4)
        self.assertEqual(warm, plain)
        kept, total = counts.split(" ")[0].split("/")
        self.assertEqual(kept, total, counts)
        edit()
        inc, counts = self.pooled(run, "planes.land.join", 4)
        self.assertNotEqual(counts.split(" ")[0].split("/")[0], total)
        os.remove(self.path)
        again, _ = self.pooled(run, None, 1)
        self.assertEqual(inc, again)

    def test_mouths_on_the_pool_cold_warm_and_edit(self):
        from tests.test_mouth_land import many_mouths
        from bake.planes import mouth_land as ml
        mouths, plates, fine, box, cores = many_mouths()
        land = [fine]

        def run(pieces):
            out = land[0].copy()
            rows, laid = ml.lay_all([dict(m) for m in mouths], plates, out, box, np.zeros(out.shape, bool), cores, [], pieces=pieces)
            return out.tobytes(), repr(rows), laid

        def edit():
            land[0] = land[0].copy()
            land[0][10:20, 10:30] += 0.75
        self.cold_warm_edit(run, edit)

    def test_ways_on_the_pool_cold_warm_and_edit(self):
        from tests.test_side_land import rough_ways
        from bake.side_pieces import side_land as sl
        f, ways = rough_ways()
        land = [f]

        def run(pieces):
            fine = sl.Fine(land[0].copy(), -2, 2)
            own = [dict(w) for w in ways]
            rep = sl.grade_all(fine, own, pieces)
            return fine.fine.tobytes(), repr(sorted(rep["by"].items())), rep["points"], repr(sorted(own, key=lambda w: w["key"]))

        def edit():
            land[0] = land[0].copy()
            land[0][30:50, 30:50] += 2.5
        self.cold_warm_edit(run, edit)

    def test_ways_warm_grade_nothing_and_an_edit_grades_only_the_ways_over_it(self):
        """Every walked way is a piece, the ones the walk rule passes too: nothing changed grades no way; land changed under a few rooms
        grades only the ways whose windows hold it, and the land is the bytes a cold pass on the edited land makes."""
        from unittest import mock
        from tests.test_side_land import rough_ways
        from bake.side_pieces import side_land as sl
        f, ways = rough_ways()

        def run(land, step, workers=1):
            fine = sl.Fine(land.copy(), -2, 2)
            own = [dict(w) for w in ways]
            with mock.patch.object(sl, "grade_patch", wraps=sl.grade_patch) as graded:
                out, _counts = self.pooled(lambda pieces: sl.grade_all(fine, own, pieces), step, workers)
            return fine.fine.tobytes(), repr(sorted(out["by"].items())), graded.call_count

        run(f, "planes.land.join", 4)
        warm, warm_by, graded = run(f, "planes.land.join")
        self.assertEqual(graded, 0)
        self.assertEqual((warm, warm_by), run(f, None)[:2])
        edited = f.copy()
        edited[30:38, 30:38] += 2.5
        inc, inc_by, graded = run(edited, "planes.land.join")
        self.assertGreater(graded, 0)
        self.assertLess(graded, len(ways) // 4)
        self.assertEqual((inc, inc_by), run(edited, None)[:2])

    def test_ways_handed_to_the_pool_past_the_warm_misses_equal_a_cold_pass_with_every_mask(self):
        """Past WARM_MISSES regraded ways the warm pass hands the rest to the pool: with water, sheet, held, loose, bank and owner masks and
        overlapping windows, the land, the ways and the whole report (flights and notches) are a cold pass's on the same land."""
        from unittest import mock
        from tests.test_side_land import rough_ways
        from bake.side_pieces import side_land as sl
        f, ways = rough_ways()
        shape = f.shape
        wet = np.zeros(shape, bool)
        wet[:, 50:56] = True
        sheet = np.where(wet, f + 0.4, np.nan).astype(np.float32)
        held = np.zeros(shape, bool)
        held[8:40:8, :] = True
        held[:, 20:24] = True
        loose = held.copy()
        loose[:, 20:22] = False
        bank = np.full(shape, np.nan, np.float32)
        bank[:, 46:50] = f[:, 46:50] + 1.0
        bank[:, 56:60] = f[:, 56:60] + 1.0
        owners = {}
        for w in ways:
            a, b = (int(v) for v in w["a"].split("."))
            j0, i0 = (2 - b) * 8, (a + 2) * 8
            owners[w["a"]] = (max(j0 - 2, 0), min(j0 + 10, shape[0]), max(i0 - 2, 0), min(i0 + 10, shape[1]))

        def run(land, step, workers):
            fine = sl.Fine(land.copy(), -2, 2, sheet=sheet, held=held, wet=wet, loose=loose, bank=bank, owners=owners)
            own = [dict(w, water=bool(i % 7 == 0)) for i, w in enumerate(ways)]
            with mock.patch.object(sl, "WARM_MISSES", 3), mock.patch.object(sl, "grade_patch", wraps=sl.grade_patch) as graded:
                rep, _counts = self.pooled(lambda pieces: sl.grade_all(fine, own, pieces), step, workers)
            return (fine.fine.tobytes(), repr(sorted(own, key=lambda w: w["key"])), repr({k: v for k, v in rep.items() if k != "by"}),
                    repr(sorted(rep["by"].items()))), graded.call_count

        cold, _ = run(f, None, 1)
        self.assertTrue("'steps': []" not in cold[2], "the fixture lays flights or notches")
        run(f, "planes.land.join", 4)
        warm, graded = run(f, "planes.land.join", 4)
        self.assertEqual(warm, cold)
        self.assertEqual(graded, 0)
        edited = f.copy()
        edited[10:90, 10:90] += np.linspace(0.0, 3.0, 80, dtype=np.float32)[None, :]
        handed, graded = run(edited, "planes.land.join", 4)
        self.assertGreater(graded, 3)
        self.assertEqual(handed, run(edited, None, 1)[0])

    def test_digest_tells_arrays_apart(self):
        a = np.zeros((2, 3), np.float32)
        self.assertNotEqual(piece_digest.digest(a), piece_digest.digest(a.reshape(3, 2)))
        self.assertNotEqual(piece_digest.digest(a), piece_digest.digest(a.astype(np.float64)))
        self.assertEqual(piece_digest.digest(a, None, {"k": 1}), piece_digest.digest(a.copy(), None, {"k": 1}))

    def test_base_read_only_under_the_same_code(self):
        store = Store(self.path)
        with codes({"planes.land": "c1", "planes.world": "c1", "planes.world2": "c2"}):
            p = join_pieces.Patches("planes.land.join", "x", store=store)
        p.put("k", b"d" * join_pieces.DIGEST, {"v": 1})
        p.done()
        with codes({"planes.land": "c1", "planes.world": "c1", "planes.world2": "c2"}):
            q = join_pieces.Patches("planes.world.join", "x", base="planes.land.join", store=store)
        self.assertEqual(q.get("k", b"d" * join_pieces.DIGEST), {"v": 1})
        self.assertIsNone(q.get("k", b"e" * join_pieces.DIGEST))
        q.done()
        with codes({"planes.land": "c1", "planes.world": "c1", "planes.world2": "c2"}):
            r = join_pieces.Patches("planes.world2.join", "x", base="planes.land.join", store=store)
        self.assertIsNone(r.get("k", b"d" * join_pieces.DIGEST))
        r.done()
        store.close()


if __name__ == "__main__":
    unittest.main()
