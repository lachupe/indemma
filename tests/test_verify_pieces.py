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
    """A look-ahead's verify, after a step crashed (BAKE.173): only a check that needs nothing of that step is judged."""

    def judge(self, checks, unwritten=()):
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            pieces = checks_module.Present(["gone.json"], unwritten, store=store)
            pieces.folder = os.path.abspath(self.folder)
            records, said = [], io.StringIO()
            with redirect_stdout(said):
                for name, fn in checks:
                    pieces.run(name, lambda fn=fn: fn(records), records)
            pieces.done()
            kept = store.reader().all(checks_module.STAGES[checks_module.RELEASE].kind)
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
    LAND_CHECKS: ClassVar = [("pits", ["a.json"]), ("doors", ["b.json", "?c.json", "hand"])]
    REST: ClassVar = [("masonry", ["a.json"])]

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
        rest, _pieces = self.staged("caves", self.REST)
        return judged + rest, back

    def test_the_release_reads_the_lands_verdicts_back_and_runs_none_of_them(self):
        land, _pieces = self.staged("land", self.LAND_CHECKS)
        rows, back = self.release()
        self.assertEqual(rows[:2], land)
        self.assertEqual((back.reused, back.ran), (["pits", "doors"], []))
        self.assertEqual(self.calls, {"pits": 1, "doors": 1, "masonry": 1})
        self.assertTrue(all(row["ok"] for row in rows))

    def test_a_release_without_the_lands_verdicts_fails(self):
        rows, _back = self.release()
        self.assertEqual([row["ok"] for row in rows], [False, False, True])
        self.assertNotIn("pits", self.calls)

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

    def test_the_last_step_made_anew_still_reads_the_verdicts_of_the_steps_that_stay_done(self):
        """Step 10's record names every stage's transformer, for it opens their verdicts; a cold start at 10 forgets its own only."""
        from bake import step_folders
        self.staged("land", self.LAND_CHECKS)
        done = {"10": {"transformers": [row.step for row in checks_module.STAGES.values()]}}
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.tmp, "store.sqlite")}), \
                mock.patch.object(step_folders, "_done_record", lambda _work, tag: done.get(tag)):
            step_folders.forget(self.tmp, "10", cold=True)
            self.assertEqual([row["ok"] for row in self.release()[0]], [True, True, True])
            step_folders.forget(self.tmp, "7y", cold=True)
            self.assertEqual([row["ok"] for row in self.release()[0]], [False, False, True])

    def test_a_stage_that_reads_nothing_outside_the_folder_is_reused(self):
        self.staged("caves", self.REST)
        _rows, again = self.staged("caves", self.REST)
        self.assertEqual((again.reused, again.ran), (["masonry"], []))


class DoorSecrets(Folder):
    KEY = "mume:1:east|mume:2:west"

    def edge(self, secret_a, secret_b):
        return {"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "kind": "opening", "door": {"face": "a"},
                "discovery": {"secret_a": secret_a, "secret_b": secret_b}}

    def judged(self, edge, *answers):
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            with store.tx() as tx:
                if edge:
                    tx.put("edge", self.KEY, edge, "test")
                    tx.put("door", "mume:1:east", {"secret": True}, "test")
                    tx.put("door", "mume:2:west", {"secret": False}, "test")
                    tx.put("edge_land", self.KEY, {"if": [{"record": row} for row in answers]}, "test")
            rows = []
            with redirect_stdout(io.StringIO()):
                for kind in (checks_module.Verdicts, checks_module.Judged):
                    pieces = kind(store=store, stage=checks_module.ROOMS)
                    rows.append(checks_module.verify_fine(self.folder, pieces=pieces))
                    pieces.done()
        self.assertEqual(rows[0], rows[1])
        return [row["ok"] for row in rows[0]]

    def test_a_door_is_secret_on_the_faces_its_edge_hides(self):
        self.assertEqual(self.judged(self.edge(True, False)), [True])

    def test_an_edge_that_hides_the_other_face_is_a_fault(self):
        self.assertEqual(self.judged(self.edge(True, True)), [False])

    def test_an_answer_of_the_land_is_held_to_it_too(self):
        self.assertEqual(self.judged(self.edge(True, False), self.edge(True, False), self.edge(False, False)), [False])

    def test_a_store_without_edges_is_noted(self):
        self.assertEqual(self.judged(None), [True])

    def test_an_edge_put_after_its_stage_leaves_the_verdict_behind(self):
        self.judged(self.edge(True, False))
        with contextlib.closing(Store(os.path.join(self.tmp, "store.sqlite"))) as store:
            with store.tx() as tx:
                tx.put("edge", self.KEY, dict(self.edge(True, False), why="moved"), "test")
            pieces = checks_module.Judged(store=store, stage=checks_module.ROOMS)
            with redirect_stdout(io.StringIO()):
                rows = checks_module.verify_fine(self.folder, pieces=pieces)
            pieces.done()
        self.assertEqual([row["ok"] for row in rows], [False])


class Table(unittest.TestCase):
    def test_every_check_stands_in_one_stage(self):
        names = [name for row in checks_module.STAGES.values() for name in row.checks]
        self.assertEqual(sorted(names), sorted(set(names)))
        for stage, row in checks_module.STAGES.items():
            self.assertTrue(row.checks, stage)
            self.assertEqual({checks_module.stage_of(name) for name in row.checks}, {stage})

    def test_a_check_no_stage_names_is_an_error(self):
        with self.assertRaises(ValueError):
            checks_module.stage_of("a check nobody placed")

    def test_a_check_in_two_stages_is_an_error(self):
        twice = {**checks_module.STAGES, "again": checks_module.Stage("9y", "again", "verify.again", ("masonry",))}
        with mock.patch.object(checks_module, "STAGES", twice), self.assertRaises(ValueError):
            checks_module.stage_of("masonry")

    def test_each_stage_has_a_step_a_kind_and_a_store_name_of_its_own(self):
        rows = checks_module.STAGES.values()
        for column in ("tag", "kind", "step"):
            self.assertEqual(len({getattr(row, column) for row in rows}), len(rows), column)


class Asked:
    """The stand-in of Verdicts: what a stage asks for, nothing judged."""

    def __init__(self, stage, store=None):
        self.stage, self.asked, self.d = stage, [], mock.Mock()

    def run(self, name, fn, records, code=""):
        self.asked.append(name)

    def args(self, **named):
        pass

    def done(self):
        pass


class TheChecksOfAStage(Folder):
    def asked(self, stage):
        self.write("world.json", {"surface": {"x": 1}})
        pieces = Asked(stage)
        with mock.patch.object(checks_module, "pieces_code", return_value=""):
            checks_module._verify_fine(self.folder, pieces)
        return pieces.asked

    def test_each_stage_asks_for_its_row_and_nothing_else(self):
        for stage, row in checks_module.STAGES.items():
            with self.subTest(stage=stage):
                self.assertEqual(sorted(self.asked(stage)), sorted(row.checks))

    def test_the_release_fails_on_every_check_the_earlier_stages_left_no_verdict_of(self):
        self.write("world.json", {"surface": {"x": 1}})
        said = io.StringIO()
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.tmp, "store.sqlite")}), redirect_stdout(said), \
                mock.patch.object(checks_module, "verify_far_levels", lambda folder, expect: expect(True, "far levels")):
            self.assertFalse(verify.verify(self.folder, stage="release"))
        for stage, row in checks_module.STAGES.items():
            for name in row.checks if stage != checks_module.RELEASE else ():
                self.assertIn("FAIL: %s: no verdict of the %s verify" % (name, stage), said.getvalue())

    def test_a_row_no_check_answers_is_an_error(self):
        caves = checks_module.STAGES[checks_module.CAVES]
        more = {**checks_module.STAGES, checks_module.CAVES: caves._replace(checks=(*caves.checks, "nobody"))}
        with mock.patch.object(checks_module, "STAGES", more), self.assertRaises(ValueError):
            self.asked(checks_module.CAVES)


class ParallelWorkers(Folder):
    def _write_gz(self, name, value):
        import gzip
        with gzip.open(os.path.join(self.folder, name), "wt", encoding="utf-8") as handle:
            json.dump(value, handle)

    def _setup_world(self):
        self.write("world.json", {"box": {"west": 0, "east": 1, "south": 0, "north": 1}, "surface": {"document": "surface.json"}})
        self.write("heights.json", {"rooms": {"1": {"floor": 5.0}}, "overlaps": []})
        self.write("surface.json", {"plates": {"1": {"c": [0.0, 0.0], "f": 5.0}}})
        self.write("landform_groups.json", {"canyons": [], "crest": [], "summit": []})
        self._write_gz("room_land.json.gz", {"rooms": {"1": {"summit_sides": ["n"]}}})
        self.write("water.json", {"reaches": [{"id": 1, "level": 1.0}], "rooms": {}})
        self._write_gz("edges.json.gz", {"edges": [{"key": "1:east|2:west", "a": "1", "b": "2", "dir_a": "east", "dir_b": "west"}]})

    def _run_world_checks(self, store_path, workers):
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers)}), \
                contextlib.closing(Store(store_path)) as store:
            pieces = checks_module.Verdicts(store=store, stage=checks_module.LAND)
            pieces.folder = os.path.abspath(self.folder)
            w = checks_module._World(self.folder)
            records, out = [], io.StringIO()

            def emit(name, val):
                print("%s=%s" % (name, val))
                records.append({"check": name, "ok": True, "count": val, "line": "%s=%s" % (name, val)})

            scheduled = [
                ("summit_floors", lambda: emit("summit_floors", len((w.landform().rows.get("1") or {}).get("summit_sides") or ())), lambda: "c1"),
                ("held", lambda: emit("held", len(w.surface()["plates"])), lambda: "c2"),
                ("guarantees", lambda: emit("guarantees", int(w.heights()["rooms"]["1"]["floor"])), lambda: "c3"),
                ("water_verdict", lambda: emit("water_verdict", len(w.water()["reaches"])), lambda: "c4"),
                ("edge_table", lambda: emit("edge_table", len(w.edges()["edges"])), lambda: "c5"),
                ("seats", lambda: emit("seats", len(w.surface()["plates"]) + len(w.edges()["edges"])), lambda: "c6"),
            ]
            with redirect_stdout(out):
                checks_module._run_scheduled(self.folder, w, pieces, scheduled, records)
            pieces.done()
            raw = dict(sorted(store.reader().all_bytes(checks_module.STAGES[checks_module.LAND].kind).items()))
        return records, out.getvalue(), pieces.ran, pieces.reused, raw

    def test_one_and_four_workers_match_byte_for_byte_and_invalidate_every_shared_read(self):
        self._setup_world()
        s1 = os.path.join(self.tmp, "w1.sqlite")
        s4 = os.path.join(self.tmp, "w4.sqlite")
        one = self._run_world_checks(s1, 1)
        four = self._run_world_checks(s4, 4)
        self.assertEqual(four[:4], one[:4])
        self.assertEqual(four[4], one[4])
        mutations = [
            ("room_land.json.gz", lambda: self._write_gz("room_land.json.gz", {"rooms": {"1": {"summit_sides": ["n", "s"]}}}), ["summit_floors"]),
            ("landform_groups.json", lambda: self.write("landform_groups.json", {"canyons": [], "crest": [], "summit": [{"rooms": ["1"]}]}), ["summit_floors"]),
            ("surface.json", lambda: self.write("surface.json", {"plates": {"1": {"c": [0.0, 0.0], "f": 5.0}, "2": {"c": [1.0, 0.0], "f": 5.0}}}), ["held", "seats"]),
            ("heights.json", lambda: self.write("heights.json", {"rooms": {"1": {"floor": 7.0}}, "overlaps": []}), ["guarantees"]),
            ("water.json", lambda: self.write("water.json", {"reaches": [{"id": 1, "level": 2.0}, {"id": 2, "level": 3.0}], "rooms": {}}), ["water_verdict"]),
            ("edges.json.gz", lambda: self._write_gz("edges.json.gz", {"edges": []}), ["edge_table", "seats"]),
        ]
        for label, mutate, expected in mutations:
            with self.subTest(changed=label):
                mutate()
                r1 = self._run_world_checks(s1, 1)
                r4 = self._run_world_checks(s4, 4)
                self.assertEqual(r1[2], expected)
                self.assertEqual(r4[2], expected)
                self.assertEqual(r4[:4], r1[:4])

    def test_worker_crash_keeps_finished_output_and_records_and_names_crashed_check(self):
        self._setup_world()
        store_path = os.path.join(self.tmp, "crash.sqlite")
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": "4"}), \
                contextlib.closing(Store(store_path)) as store:
            pieces = checks_module.Verdicts(store=store, stage=checks_module.LAND)
            pieces.folder = os.path.abspath(self.folder)
            w = checks_module._World(self.folder)
            records, out = [], io.StringIO()

            def ok_check(name):
                print("ok:   %s passed" % name)
                records.append({"check": name, "ok": True, "count": 0, "line": "%s passed" % name})

            def fail_check():
                print("FAIL: doors failed")
                records.append({"check": "doors", "ok": False, "count": 1, "line": "doors failed"})

            def crash_check():
                raise ValueError("boom in pits")

            scheduled = [
                ("fine_file", lambda: ok_check("fine_file"), lambda: ""),
                ("doors", fail_check, lambda: ""),
                ("pits", crash_check, lambda: ""),
                ("seats", lambda: ok_check("seats"), lambda: ""),
            ]
            with redirect_stdout(out), self.assertRaises(RuntimeError) as raised:
                checks_module._run_scheduled(self.folder, w, pieces, scheduled, records)
            pieces.done()
        said = out.getvalue()
        self.assertIn("pits", str(raised.exception))
        self.assertIn("ok:   fine_file passed", said)
        self.assertIn("FAIL: doors failed", said)
        self.assertIn("ok:   seats passed", said)
        self.assertIn("FAIL: pits: the check crashed:", said)
        self.assertEqual([(r["check"], r["ok"]) for r in records], [("fine_file", True), ("doors", False), ("seats", True)])


if __name__ == "__main__":
    unittest.main()
