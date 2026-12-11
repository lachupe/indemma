"""A verify check's verdict is a piece of the store, reused only where every read it made is unchanged (bake/tools/verify.py Verdicts, FEAT.517).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed."

    python3 -m unittest tests.test_verify_pieces
"""
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from contextlib import closing, redirect_stdout
from unittest import mock

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.tools import verify  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.water import water_verdict  # noqa: E402


class Verdicts(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="verify-pieces-")
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.folder = os.path.join(self.tmp, "world")
        os.makedirs(self.folder)
        self.outside = os.path.join(self.tmp, "hand.json")
        self.write("a.json", {"n": 1})
        self.write("b.json", {"n": 2})
        with open(self.outside, "w") as handle:
            json.dump({"limit": 3}, handle)
        self.calls = {}

    def write(self, name, value):
        with open(os.path.join(self.folder, name), "w") as handle:
            json.dump(value, handle)

    def check(self, name, reads):
        """A check that reads `reads` (files of the folder; "?x": only asks whether x exists; "hand": the outside file) and records a sum."""
        def fn(records):
            self.calls[name] = self.calls.get(name, 0) + 1
            total = 0
            for r in reads:
                if r == "hand":
                    with open(self.outside) as handle:
                        total += json.load(handle)["limit"]
                elif r.startswith("?"):
                    total += 100 * os.path.exists(os.path.join(self.folder, r[1:]))
                else:
                    with open(os.path.join(self.folder, r)) as handle:
                        total += json.load(handle)["n"]
            print("sum %d" % total)
            records.append({"check": name, "ok": total < 50, "count": total, "line": "sum %d" % total})
        return fn

    def verify(self, checks):
        store = Store(os.path.join(self.tmp, "store.sqlite"))
        p = verify.Verdicts(store=store)
        p.folder = os.path.abspath(self.folder)
        records = []
        out = io.StringIO()
        with redirect_stdout(out):
            for name, reads in checks:
                fn = self.check(name, reads)
                p.run(name, lambda fn=fn: fn(records), records)
        p.done()
        store.close()
        return records, out.getvalue(), p

    CHECKS = [("first", ["a.json"]), ("second", ["b.json", "hand"]), ("third", ["?c.json"])]

    def test_unchanged_reads_give_the_verdict_back_as_it_was(self):
        rec1, out1, p1 = self.verify(self.CHECKS)
        rec2, out2, p2 = self.verify(self.CHECKS)
        self.assertEqual(p1.ran, ["first", "second", "third"])
        self.assertEqual(p2.reused, ["first", "second", "third"])
        self.assertEqual((rec2, out2), (rec1, out1))
        self.assertEqual(self.calls, {"first": 1, "second": 1, "third": 1})

    def test_a_changed_file_runs_the_checks_that_read_it_only(self):
        self.verify(self.CHECKS)
        self.write("b.json", {"n": 20})
        rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.ran, ["second"])
        self.assertEqual(rec[1]["count"], 23)

    def test_a_file_asked_about_that_appears_runs_the_check(self):
        self.verify(self.CHECKS)
        self.write("c.json", {"n": 0})
        rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.ran, ["third"])
        self.assertEqual(rec[2]["count"], 100)

    def test_a_changed_outside_file_runs_every_check(self):
        self.verify(self.CHECKS)
        with open(self.outside, "w") as handle:
            json.dump({"limit": 4}, handle)
        _rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.ran, ["first", "second", "third"])

    def test_a_copy_of_the_folder_reuses_the_verdicts(self):
        self.verify(self.CHECKS)
        copy = os.path.join(self.tmp, "copy")
        shutil.copytree(self.folder, copy)
        self.folder = copy
        _rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.reused, ["first", "second", "third"])

    def test_the_same_records_as_the_check_run_whole(self):
        rec, _out, _p = self.verify(self.CHECKS)
        whole = []
        with redirect_stdout(io.StringIO()):
            for name, reads in self.CHECKS:
                self.check(name, reads)(whole)
        self.assertEqual(rec, verify._plain(whole))

    def test_the_verifier_commits_a_water_window_and_its_code_set(self):
        self.write("world.json", {"surface": {"water": "water.bin"}})
        for name in ("water.json", "water.bin", "surface.json", "heights.json"):
            self.write(name, {})
        labels = np.zeros((16, 16), dtype=np.int64)
        labels[4:12, 4:8] = 1
        labels[4:12, 8:12] = 2
        doc = {"reaches": [{"id": 1, "level": 1.0}, {"id": 2, "level": 0.9}],
               "steps": [{"upper": 1, "lower": 2, "drop": 0.1, "fall": False}]}
        world = {"land": np.where(labels, 0.0, 2.0), "labels": labels, "box": {"west": 0, "north": 0},
                 "plates": {}, "levels": np.array([np.nan, 1.0, 0.9]), "heights": {"rooms": {}}, "doc": doc}

        with closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            verdicts = verify.Verdicts(store=store, quiet=True)
            run = verdicts.run

            def water_only(name, fn, records, code=""):
                if name == "water_verdict":
                    run(name, fn, records, code)

            with mock.patch.object(verdicts, "run", water_only), mock.patch.object(water_verdict, "load", return_value=world):
                verify.verify_fine(self.folder, quiet=True, pieces=verdicts)
                verdicts.done()
            reader = store.reader()
            self.assertEqual(len(reader.keys("verify.sheet.window")), 1)
            self.assertTrue(reader.keys("verify.sheet.code"))


if __name__ == "__main__":
    unittest.main()
