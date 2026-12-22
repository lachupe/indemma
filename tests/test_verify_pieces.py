"""A verify check's verdict is a piece of the store, reused only where every read it made is unchanged (bake/tools/verify.py Verdicts, FEAT.517).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed."

    python3 -m unittest tests.test_verify_pieces
"""
import contextlib
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from typing import ClassVar
from unittest import mock

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.shared import paths  # noqa: E402
from bake.tools import verify  # noqa: E402
from bake.verification import checks as checks_module  # noqa: E402
from bake.shared.store import Store  # noqa: E402


class Folder(unittest.TestCase):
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


class PresentOnly(Folder):
    """A look-ahead's last verify, after a step crashed (BAKE.173): only a check that needs nothing of that step is judged."""

    def judge(self, checks, unwritten=()):
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            pieces = checks_module.Present(["gone.json"], unwritten, store=store)
            pieces.folder = os.path.abspath(self.folder)
            records, said = [], io.StringIO()
            with redirect_stdout(said):
                for name, fn in checks:
                    pieces.run(name, lambda fn=fn: fn(records), records)
            pieces.done()
            kept = store.reader().all(checks_module.VERDICTS[checks_module.RELEASE])
        self.assertEqual(dict(kept), {})
        return records, said.getvalue(), pieces

    def test_a_check_that_opens_or_asks_for_a_missing_file_is_named_and_not_judged(self):
        records, said, pieces = self.judge([("whole", self.check("whole", ["a.json"])), ("opens", self.check("opens", ["a.json", "gone.json"])),
                                            ("asks", self.check("asks", ["b.json", "?gone.json"]))])
        self.assertEqual([row["check"] for row in records], ["whole"])
        self.assertEqual((pieces.ran, pieces.reused), (["whole"], ["opens", "asks"]))
        self.assertIn("asks: not judged, no step made gone.json", said)
        self.assertNotIn("FAIL", said)

    def test_a_check_of_an_unwritten_piece_kind_is_not_judged(self):
        def reads_pieces(records):
            with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
                store.reader().all("drawn")
            records.append({"check": "pieces", "ok": False, "count": 1, "line": ""})
        self.assertEqual(self.judge([("pieces", reads_pieces)], ["drawn"])[0], [])
        self.assertEqual([row["ok"] for row in self.judge([("pieces", reads_pieces)], ["other"])[0]], [False])

    def test_a_check_that_breaks_by_itself_fails_and_the_next_one_runs(self):
        def breaks(_records):
            raise KeyError("room")
        records, said, _pieces = self.judge([("breaks", breaks), ("whole", self.check("whole", ["a.json"]))])
        self.assertEqual([(row["check"], row["ok"]) for row in records], [("breaks", False), ("whole", True)])
        self.assertIn("FAIL: breaks: the check broke: KeyError", said)


class Verdicts(Folder):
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

    CHECKS: ClassVar = [("first", ["a.json"]), ("second", ["b.json", "hand"]), ("third", ["?c.json"])]

    def test_unchanged_reads_give_the_verdict_back_as_it_was(self):
        rec1, out1, p1 = self.verify(self.CHECKS)
        rec2, out2, p2 = self.verify(self.CHECKS)
        self.assertEqual(p1.ran, ["first", "second", "third"])
        self.assertEqual(p2.reused, ["first", "second", "third"])
        self.assertEqual((rec2, out2), (rec1, out1))
        self.assertEqual(self.calls, {"first": 1, "second": 1, "third": 1})

    def test_a_linked_read_uses_the_producer_sum_and_an_unlinked_read_still_checks_the_file(self):
        from bake.shared import step_record
        store = Store(os.path.join(self.tmp, "store.sqlite"))
        self.addCleanup(store.close)
        with mock.patch.object(step_record, "input_sums", return_value={"a.json": "producer"}):
            p = verify.Verdicts(store=store)
            p.folder = self.folder
            with mock.patch.object(verify.reads, "digest", return_value="file") as digest:
                self.assertEqual(p.digest("f", "@a.json"), "producer")
                digest.assert_not_called()
                self.assertEqual(p.digest("f", "@b.json"), "file")
                digest.assert_called_once_with("f", os.path.join(self.folder, "b.json"))
            p.done()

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

    def in_step(self):
        work = os.path.join(self.tmp, "work")
        own = os.path.join(work, "10", "in")
        shutil.copytree(self.folder, own)
        self.folder = own
        return self.as_step(os.path.join(work, "10", "tmp"))

    @contextlib.contextmanager
    def as_step(self, scratch):
        with mock.patch.dict(os.environ, {"BAKE_STEP_SCRATCH": scratch}), \
                mock.patch.object(paths, "machine_scratch", lambda: os.path.join(self.tmp, "scratch")):
            yield

    def test_a_step_does_not_reuse_a_verdict_that_read_another_steps_file(self):
        step = self.in_step()
        other = os.path.join(self.tmp, "work", "5", "out", "hand.json")
        os.makedirs(os.path.dirname(other))
        shutil.copy(self.outside, other)
        self.outside = other
        self.verify(self.CHECKS)
        with step:
            _rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.ran, ["first", "second", "third"])

    def test_a_step_reuses_a_verdict_that_read_outside_the_work_folder(self):
        step = self.in_step()
        self.verify(self.CHECKS)
        with step:
            _rec, _out, p = self.verify(self.CHECKS)
        self.assertEqual(p.reused, ["first", "second", "third"])

    def test_the_same_records_as_the_check_run_whole(self):
        rec, _out, _p = self.verify(self.CHECKS)
        whole = []
        with redirect_stdout(io.StringIO()):
            for name, reads in self.CHECKS:
                self.check(name, reads)(whole)
        self.assertEqual(rec, verify._plain(whole))


class SheetRecord(Folder):
    RULES = "bake/verification/world_rules.py"

    def judged(self, asked, more=0):
        from bake.land.land_pieces import StepPieces
        from bake.shared import code_ran
        from bake.verification import world_rules
        from bake.water.water_verdict import WindowSheets
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            pieces = checks_module.Verdicts(store=store, quiet=True, stage=checks_module.LAND)
            pieces.folder = os.path.abspath(self.folder)
            sheets = WindowSheets(StepPieces(checks_module.SHEET_STEP, store=store))
            sheets.counts["asked"] = asked
            records = []

            def fn():
                world_rules.off_model_faults([])
                self.check("rules", ["a.json", "hand"])(records)
                records[-1]["count"] += more

            pieces.run("rules", fn, records)
            with redirect_stdout(io.StringIO()):
                checks_module.end_sheets(pieces, sheets)
            self.assertIs(code_ran.current(), pieces.d.run)
            pieces.done()
            self.assertEqual(len(records), 1)
            return pieces, records[0]["count"]

    def test_an_edit_of_a_rule_that_ran_beside_the_sheets_runs_its_check_again(self):
        from bake.shared import code_ran
        for asked in (0, 1):
            with self.subTest(asked=asked):
                if asked:
                    os.remove(os.path.join(self.tmp, "store.sqlite"))
                first, count = self.judged(asked)
                self.assertEqual((first.ran, count), (["rules"], 4))
                again, count = self.judged(asked)
                self.assertEqual((again.reused, count), (["rules"], 4))
                with mock.patch.object(code_ran, "unchanged", lambda recorded, *_a, **_k: self.RULES not in recorded):
                    edited, count = self.judged(asked, more=7)
                self.assertEqual((edited.ran, count), (["rules"], 11))
                kept, count = self.judged(asked)
                self.assertEqual((kept.reused, count), (["rules"], 11))


class Stages(Folder):
    LAND_CHECKS: ClassVar = [("floors", ["a.json"]), ("doors", ["b.json", "?c.json", "hand"])]
    REST: ClassVar = [("support", ["a.json"])]

    def staged(self, stage, checks, judged=False):
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            pieces = (checks_module.Judged if judged else checks_module.Verdicts)(store=store, stage=stage)
            pieces.folder = os.path.abspath(self.folder)
            records = []
            with redirect_stdout(io.StringIO()):
                for name, reads in checks:
                    fn = self.check(name, reads)
                    pieces.run(name, lambda fn=fn: fn(records), records)
            pieces.done()
        return records, pieces

    def release(self):
        judged, back = self.staged("land", self.LAND_CHECKS, judged=True)
        rest, _pieces = self.staged("release", self.REST)
        return judged + rest, back

    def test_the_release_reads_the_lands_verdicts_back_and_runs_none_of_them(self):
        land, _pieces = self.staged("land", self.LAND_CHECKS)
        rows, back = self.release()
        self.assertEqual(rows[:2], land)
        self.assertEqual((back.reused, back.ran), (["floors", "doors"], []))
        self.assertEqual(self.calls, {"floors": 1, "doors": 1, "support": 1})
        self.assertTrue(all(row["ok"] for row in rows))

    def test_a_release_without_the_lands_verdicts_fails(self):
        rows, _back = self.release()
        self.assertEqual([row["ok"] for row in rows], [False, False, True])
        self.assertNotIn("floors", self.calls)

    def test_a_file_changed_after_the_lands_verify_fails_the_checks_that_read_it(self):
        self.staged("land", self.LAND_CHECKS)
        self.write("b.json", {"n": 3})
        self.assertEqual([row["ok"] for row in self.release()[0]], [True, False, True])

    def test_a_file_the_lands_verify_missed_and_the_release_holds_fails(self):
        self.staged("land", self.LAND_CHECKS)
        self.write("c.json", {"n": 0})
        self.assertEqual([row["ok"] for row in self.release()[0]], [True, False, True])

    def test_a_found_layer_stamped_anew_keeps_the_lands_verdicts_and_a_moved_view_fails_them(self):
        """The runner wakes a verify by the found layer's view, so its verdicts may hold no more of the file than that."""
        from bake.shared import found_layer
        path = os.path.join(self.tmp, "data", "overlays", "found.json")
        os.makedirs(os.path.dirname(path))
        doc = {"found": {"time": "one"}, "bake": {"n": 1}}

        def write():
            with open(path, "w") as handle:
                json.dump(doc, handle)

        def judge(judged):
            with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
                pieces = (checks_module.Judged if judged else checks_module.Verdicts)(store=store, stage="land")
                pieces.folder = os.path.abspath(self.folder)
                records = []
                with redirect_stdout(io.StringIO()):
                    pieces.run("letters", lambda: records.append({"check": "letters", "ok": bool(os.path.getsize(path) and found_layer.load(path)), "count": 0, "line": ""}), records)
                pieces.done()
            return [row["ok"] for row in records]
        write()
        self.assertEqual(judge(False), [True])
        view = found_layer.sum_of(path)
        doc["found"]["time"] = "another, longer"
        write()
        self.assertEqual(found_layer.sum_of(path), view)
        self.assertEqual(judge(True), [True])
        doc["bake"]["n"] = 2
        write()
        self.assertNotEqual(found_layer.sum_of(path), view)
        self.assertEqual(judge(True), [False])

    def test_a_failed_land_verdict_fails_the_release_too(self):
        self.write("a.json", {"n": 60})
        land, _pieces = self.staged("land", self.LAND_CHECKS)
        self.assertEqual([row["ok"] for row in land], [False, True])
        self.assertFalse(self.release()[0][0]["ok"])

    def test_the_lands_verdicts_and_the_releases_are_two_kinds(self):
        self.assertEqual(len(set(checks_module.VERDICTS.values())), len(checks_module.STAGES))
        self.assertEqual(len(set(checks_module.STEPS.values())), len(checks_module.STAGES))
        self.assertEqual({checks_module.stage_of(name) for name in checks_module.RELEASE_CHECKS}, {checks_module.RELEASE})


if __name__ == "__main__":
    unittest.main()
