"""The acceptance tool: rows from records, the Submit handler (no socket) and `apply` (done, broken, skip, twice)."""
from pathlib import Path
import datetime
import json
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import accept  # noqa: E402

accept.map_names = dict
import task_index  # noqa: E402

REQUEST = {"context": {"current_room": "11", "viewed_room": "22"}, "description": "the bridge is too low",
           "rooms": [{"map_id": "11", "name": "Somewhere Else"}, {"map_id": "22", "name": "Under the Bridge"}]}


def write_record(root: Path, ident: str, kind: str, status="open", stage=None, body=""):
    folder = {"mapedit": "mapedits", "fix": "fixes", "feature": "features"}[kind]
    front = {"id": ident, "kind": kind, "status": status, "priority": "P1", "renamed_from": [], "owner": "unassigned"}
    if stage:
        front.update({"stage": stage, "branch": "b@abc1234"})
    if stage in ("shots", "live", "user"):
        front["landed"] = "abc1234 2026-12-01"   # FIX.791: the landed stages carry a landing's evidence
    path = root / "docs/tasks/backlog" / folder / f"{ident}.md"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("---\n" + "".join(f"{k}: {json.dumps(v)}\n" for k, v in front.items()) + "---\n\n"
                    f"# {ident} — Title of {ident}\n\n{body}")
    return path


def approve(root: Path, ident: str, check=("props_smoke",), sha: str | None = None, **more) -> dict:
    row = next(r for r in task_index.load(root) if r["id"] == ident)
    review = {"reviewer": "fresh reviewer", "day": "2026-12-01", "sha": sha or str(row.get("landed") or "abc1234").split()[0],
              "verdict": "land", "check": list(check), "source": "reviews/one.md", **more}
    task_index.set_field(root, row, "review", review)
    if not row.get("implementers"):
        task_index.set_field(root, row, "implementers", ["builder"])
    return review


class Records(unittest.TestCase):
    def setUp(self):
        patcher = mock.patch("status_messages.notify")
        self.notify = patcher.start()
        self.addCleanup(patcher.stop)
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)
        block = "## Request\n\n```json\n" + json.dumps(REQUEST, indent=2) + "\n```\n"
        write_record(self.root, "MAPEDIT.1", "mapedit", stage="user", body=block)
        write_record(self.root, "FIX.2", "fix", stage="user")
        write_record(self.root, "FIX.3", "fix", stage="live")
        write_record(self.root, "FIX.4", "fix", status="done")

    def tearDown(self):
        self.dir.cleanup()

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)


class RowsTest(Records):
    def test_stage_picks_active_tickets_at_that_stage(self):
        ids = [r["id"] for r in accept.build_rows([], "user", self.root)]
        self.assertEqual(ids, ["MAPEDIT.1", "FIX.2"])  # map edits first; done FIX.4 and live FIX.3 left out

    def test_room_is_the_viewed_room_with_its_own_name(self):
        row = accept.build_rows(["MAPEDIT.1"], None, self.root)[0]
        self.assertEqual((row["room"], row["room_name"], row["request"]), ("22", "Under the Bridge", "the bridge is too low"))

    def test_a_row_shows_the_request_picture_beside_the_passed_ones(self):
        # FIX.791 step 6: the player's view when asking beside the view the fix was passed on, both kept with the ticket
        from unittest import mock
        keep = self.root / "keep"
        (keep / "finds/request-pictures").mkdir(parents=True)
        (keep / "finds/request-pictures/MAPEDIT.1.webp").write_bytes(b"RIFF")
        (keep / "finds/after-pictures/MAPEDIT.1").mkdir(parents=True)
        for name in ("2026-12-01-22-close.png", "2026-12-02-22-close.png", "2026-12-02-22-overview.png"):
            (keep / "finds/after-pictures/MAPEDIT.1" / name).write_bytes(b"PNG")
        path = self.root / self.record("MAPEDIT.1")["path"]
        path.write_text(path.read_text() + "\n## Request picture\n\n<keep>/finds/request-pictures/MAPEDIT.1.webp (asked)\n"
                        "\n## Verification 2026-12-01: passed\n\n- <keep>/finds/after-pictures/MAPEDIT.1/2026-12-01-22-close.png\n"
                        "\n## Verification 2026-12-02: passed\n\n- <keep>/finds/after-pictures/MAPEDIT.1/2026-12-02-22-close.png\n"
                        "- <keep>/finds/after-pictures/MAPEDIT.1/2026-12-02-22-overview.png\n- <keep>/finds/after-pictures/MAPEDIT.1/gone.png\n")
        with mock.patch("bake.shared.paths.keep", lambda: str(keep)):
            rows = accept.build_rows(["MAPEDIT.1", "FIX.2"], None, self.root)
        files = accept.row_pictures(rows)
        row, bare = rows
        self.assertEqual(row["request_url"], "/ticket/MAPEDIT.1/request")
        self.assertEqual(row["after_urls"], ["/ticket/MAPEDIT.1/after/0", "/ticket/MAPEDIT.1/after/1"])  # the latest pass, files on this machine
        self.assertEqual(files["/ticket/MAPEDIT.1/after/1"].name, "2026-12-02-22-overview.png")
        self.assertEqual((bare["request_url"], bare["after_urls"]), ("", []))
        self.assertNotIn("request_picture", row)
        json.dumps(rows)   # the page embeds the rows as JSON

    def test_a_record_without_a_request_block_has_no_room(self):
        row = accept.build_rows(["FIX.3"], None, self.root)[0]
        self.assertEqual((row["room"], row["room_name"], row["request"]), ("", "", ""))

    def test_a_fix_shows_the_first_room_its_prose_names(self):
        write_record(self.root, "FIX.5", "fix", stage="user",
                     body="## Goal\n\nAfter FIX.497, 21 rooms and 1736 points; 14538 Rivulet near the Sirannon, then 119089.\n")
        row = accept.build_rows(["FIX.5"], None, self.root)[0]
        self.assertEqual((row["room"], row["room_name"]), ("14538", "Rivulet near the Sirannon"))

    def test_a_record_naming_its_capture_rooms_shows_the_first_of_them(self):
        write_record(self.root, "FIX.6", "fix", stage="user",
                     body="## Goal\n\nThe crack at Tharbad 11595 N.\n\nCapture rooms: 4321 7349\n\nCapture rooms: 11595 7349\n")
        row = accept.build_rows(["FIX.6"], None, self.root)[0]
        self.assertEqual(row["room"], "11595")
        self.assertEqual(accept.named_rooms("Capture rooms: 1 2\n"), ["1", "2"])

    def test_a_number_is_a_room_only_where_the_map_names_it_so(self):
        names = {"330": "Old Forest Road", "3162": "Dark Forest", "14538": "Rivulet near the Sirannon"}
        text = "330 M indices a frame; in the forest view (room 3162); 14538 Rivulet near the Sirannon; 99999 Nowhere"
        self.assertEqual(accept.rooms_in_text(text, names), ["3162", "14538"])
        self.assertTrue(accept.is_room("330", "Old", names))
        self.assertFalse(accept.is_room("330", "M", names))
        self.assertTrue(accept.is_room("123", "Anything", {}))   # no map at hand: nothing is checked

    def test_only_user_tickets_reach_the_page_no_flag_exists(self):
        from unittest import mock
        original = accept.build_rows
        asked = accept.build_questions
        with mock.patch.object(accept, "build_rows", lambda ids, stage: original(ids, stage, self.root)), \
                mock.patch.object(accept, "build_questions", lambda ids, storage: asked(ids, self.root, storage)), \
                mock.patch.object(accept, "serve", lambda rows, port, storage, questions=None: None):
            self.assertEqual(accept.main(["FIX.3"]), 1)                  # stage live: refused
            with self.assertRaises(SystemExit):                         # FIX.791: the switch is gone
                accept.main(["FIX.3", "--unchecked"])
            self.assertEqual(accept.main(["FIX.2"]), 0)                  # stage user

    def test_unknown_id_is_refused(self):
        with self.assertRaises(ValueError):
            accept.build_rows(["FIX.99"], None, self.root)

    def test_page_text_cannot_close_the_rows_block(self):
        rows = [{"id": "FIX.2", "request": "</script><b>x"}]
        page = accept.render_page(rows, "t")
        self.assertNotIn("</script><b>", page)
        self.assertNotIn("__ROWS__", page)


class SubmitTest(Records):
    NOW = datetime.datetime(2026, 11, 14, 15, 30)

    def post(self, results, token="tok", storage=None):
        rows = accept.build_rows(["MAPEDIT.1", "FIX.2", "FIX.3"], None, self.root)
        body = json.dumps({"token": token, "results": results}).encode()
        return accept.handle_post(body, rows, "tok", storage or self.root / "storage", self.NOW)

    def test_results_file_and_board_notification(self):
        status, _, path = self.post([{"id": "MAPEDIT.1", "verdict": "done"},
                                     {"id": "FIX.2", "verdict": "broken", "comment": "still floats"}])
        self.assertEqual(status, 200)
        self.assertEqual(path.name, "2026-11-14-1530.json")
        verdicts = {r["id"]: r["verdict"] for r in json.loads(path.read_text())["results"]}
        self.assertEqual(verdicts, {"MAPEDIT.1": "done", "FIX.2": "broken", "FIX.3": "skip"})  # unmarked: skip
        self.notify.assert_called_once_with("acceptance",
            f"ACCEPTANCE: 1 done, 1 broken, 1 skipped, 0 answers — <storage>/acceptance/{path.name}", root=accept.ROOT)

    def test_board_unavailable_keeps_the_verdict(self):
        self.notify.return_value = False
        status, _, path = self.post([])
        self.assertEqual(status, 200)
        self.assertTrue(path.is_file())

    def test_same_minute_gets_a_new_file(self):
        first, second = self.post([])[2], self.post([])[2]
        self.assertNotEqual(first, second)

    def test_refusals_write_nothing(self):
        for results, token in (([{"id": "FIX.2", "verdict": "broken", "comment": " "}], "tok"),
                               ([{"id": "FIX.99", "verdict": "done"}], "tok"),
                               ([{"id": "FIX.2", "verdict": "maybe"}], "tok"),
                               ([], "wrong")):
            status, _, path = self.post(results, token)
            self.assertEqual((status, path), (400, None))
        self.assertFalse((self.root / "storage/acceptance").exists() and
                         any((self.root / "storage/acceptance").iterdir()))


class ApplyTest(Records):
    def results(self, items, name="2026-11-14-1530.json"):
        path = self.root / name
        path.write_text(json.dumps({"created_at": "2026-11-14T15:30:00", "results": items}))
        return path

    def test_done_broken_skip_and_twice(self):
        file = self.results([{"id": "MAPEDIT.1", "verdict": "done", "comment": ""},
                             {"id": "FIX.2", "verdict": "broken", "comment": "line one\nline two"},
                             {"id": "FIX.3", "verdict": "skip", "comment": "later"}])
        before = (self.root / self.record("FIX.3")["path"]).read_text()
        changes = accept.apply(file, self.root)
        self.assertTrue(changes)
        done, broken = self.record("MAPEDIT.1"), self.record("FIX.2")
        self.assertEqual((done["status"], done.get("stage")), ("done", None))
        self.assertEqual((broken["status"], broken.get("stage")), ("open", None))
        text = (self.root / broken["path"]).read_text()
        self.assertIn("## Acceptance 2026-11-14: broken", text)
        self.assertIn("The user's words", text)
        self.assertIn("> line one\n> line two", text)
        self.assertEqual((self.root / self.record("FIX.3")["path"]).read_text(), before)
        self.assertEqual(task_index.problems(task_index.load(self.root), self.root), [])
        self.assertEqual(accept.apply(file, self.root), [])
        self.assertEqual((self.root / broken["path"]).read_text().count("## Acceptance"), 1)

    def test_a_done_with_a_comment_of_no_words_keeps_the_rest_of_the_file(self):
        for number, comment in enumerate(("👍", "<3 it", "")):
            with self.subTest(comment):
                write_record(self.root, "FIX.9", "fix", stage="user")
                write_record(self.root, "FIX.2", "fix", stage="user")
                file = self.results([{"id": "FIX.9", "verdict": "done", "comment": comment},
                                     {"id": "FIX.2", "verdict": "broken", "comment": f"no {number}"}], f"r{number}.json")
                accept.apply(file, self.root)
                self.assertEqual(self.record("FIX.9")["status"], "done")
                self.assertEqual(self.record("FIX.2")["status"], "open")

    def test_broken_without_comment_preserves_reason_once(self):
        file = self.results([{"id": "FIX.2", "verdict": "broken"}])
        self.assertTrue(accept.apply(file, self.root))
        row = self.record("FIX.2")
        self.assertNotIn("stage", row)
        self.assertIn("Rejected without comment", (self.root / row["path"]).read_text())
        self.assertEqual(accept.apply(file, self.root), [])

    def test_unknown_id_refuses_the_whole_file(self):
        file = self.results([{"id": "FIX.2", "verdict": "done"}, {"id": "FIX.99", "verdict": "done"}])
        with self.assertRaises(ValueError):
            accept.apply(file, self.root)
        self.assertEqual(self.record("FIX.2")["status"], "open")


CASES = ("## Cases to check\n\n| room | name | way | case |\n|---|---|---|---|\n"
         "| 13815 | Vast Grasslands | 13815:north | the hill beyond is only 1.8 higher |\n"
         "| 6087 | Rocky Slope | 6087:east | a map oddity |\n\n## Handoff\n\n| room | x |\n|---|---|\n| 1 | not a case |\n")


class CasesTest(Records):
    def setUp(self):
        super().setUp()
        write_record(self.root, "FIX.6", "fix", status="parked", stage="fixing", body=CASES)

    def test_cases_are_rows_with_room_name_and_description(self):
        row = accept.build_rows(["FIX.6"], None, self.root)[0]
        self.assertEqual([(c["id"], c["room"], c["name"]) for c in row["cases"]],
                         [("FIX.6#1", "13815", "Vast Grasslands"), ("FIX.6#2", "6087", "Rocky Slope")])
        self.assertEqual(row["cases"][0]["description"], "way: 13815:north | the hill beyond is only 1.8 higher")
        self.assertEqual(accept.build_rows(["FIX.2"], None, self.root)[0]["cases"], [])

    def test_a_ticket_with_cases_opens_at_any_stage(self):
        from unittest import mock
        original = accept.build_rows
        asked = accept.build_questions
        with mock.patch.object(accept, "build_rows", lambda ids, stage: original(ids, stage, self.root)), \
                mock.patch.object(accept, "build_questions", lambda ids, storage: asked(ids, self.root, storage)), \
                mock.patch.object(accept, "serve", lambda rows, port, storage, questions=None: None):
            self.assertEqual(accept.main(["FIX.6"]), 0)

    def test_case_comments_reach_the_results_and_the_record_verbatim(self):
        rows = accept.build_rows(["FIX.6"], None, self.root)
        body = json.dumps({"token": "tok", "results": [],
                           "cases": [{"id": "FIX.6#2", "comment": "fine as it is\nleave it"},
                                     {"id": "FIX.6#1", "comment": " "}]}).encode()
        status, _, path = accept.handle_post(body, rows, "tok", self.root / "storage", datetime.datetime(2026, 11, 17, 9, 5))
        self.assertEqual(status, 200)
        result = json.loads(path.read_text())["results"][0]
        self.assertEqual((result["verdict"], result["cases"]),
                         ("skip", [{"room": "6087", "name": "Rocky Slope", "comment": "fine as it is\nleave it"}]))
        before = self.record("FIX.6")
        self.assertTrue(accept.apply(path, self.root))
        after = self.record("FIX.6")
        self.assertEqual((after["status"], after["stage"]), (before["status"], before["stage"]))
        text = (self.root / after["path"]).read_text()
        self.assertIn("## Acceptance 2026-11-17: cases", text)
        self.assertIn("> - 6087 Rocky Slope: fine as it is\n>   leave it", text)
        self.assertEqual(accept.apply(path, self.root), [])
        self.assertEqual((self.root / after["path"]).read_text().count("## Acceptance"), 1)

    def test_an_unknown_case_is_refused(self):
        rows = accept.build_rows(["FIX.6"], None, self.root)
        body = json.dumps({"token": "tok", "results": [], "cases": [{"id": "FIX.6#9", "comment": "x"}]}).encode()
        self.assertEqual(accept.handle_post(body, rows, "tok", self.root / "storage")[0], 400)


if __name__ == "__main__":
    unittest.main()


class QuestionsTest(Records):
    """The questions section: a record with `## Question for the user` is listed, one without is not; answers are
    saved by Submit and `apply` moves each answered question out of the section into an `## Answer` section."""

    def setUp(self):
        super().setUp()
        write_record(self.root, "MAPEDIT.5", "mapedit", body="Notes.\n\n## Question for the user\n\n"
                     "Should Small Landing 118302 be drawn smaller?\n\nPictures: <storage>/q/a.png, docs/none.png\n")
        write_record(self.root, "FEAT.6", "feature", body="## Question for the user\n\nTaste calls:\n\n"
                     "- Colours: keep,\n  or plain text?\n- Longer or shorter?\n\n## Handoff / resume\n\nNext: x\n")
        write_record(self.root, "FEAT.7", "feature", status="done", body="## Question for the user\n\nOld one?\n")
        write_record(self.root, "FIX.8", "fix", body="Question: a loose question in prose?\n")
        (self.root / "storage/q").mkdir(parents=True)
        (self.root / "storage/q/a.png").write_bytes(b"png")

    def questions(self, ids=()):
        return accept.build_questions(list(ids), self.root, self.root / "storage")

    def test_a_record_with_the_marker_is_listed_one_without_is_not(self):
        listed = {q["id"]: q for q in self.questions()}
        self.assertEqual(set(listed), {"MAPEDIT.5", "FEAT.6"})  # FIX.8 has no marker, FEAT.7 is done
        self.assertEqual([i["text"] for i in listed["MAPEDIT.5"]["items"]], ["Should Small Landing 118302 be drawn smaller?"])
        self.assertEqual([i["text"] for i in listed["FEAT.6"]["items"]], ["Colours: keep, or plain text?", "Longer or shorter?"])
        self.assertEqual(listed["FEAT.6"]["intro"], "Taste calls:")
        pictures = listed["MAPEDIT.5"]["pictures"]
        self.assertEqual([bool(p["url"]) for p in pictures], [True, False])  # only a file on this machine is served
        self.assertEqual(list(accept.picture_files(self.questions(), self.root / "storage").values()),
                         [self.root / "storage/q/a.png"])
        self.assertEqual([q["id"] for q in self.questions(["FEAT.6", "FIX.2"])], ["FEAT.6"])

    def test_a_question_names_its_rooms_from_the_map(self):
        names = {"118302": "Small Landing", "599": "Somewhere"}
        self.assertEqual(accept.question_rooms("Small Landing 118302 at (599,-74), room 2026?", names), ["118302"])

    def test_answers_are_saved_and_applied_once(self):
        questions = self.questions()
        body = json.dumps({"token": "tok", "results": [], "answers": [
            {"id": "FEAT.6?1", "answer": "keep\nthe colours"}, {"id": "FEAT.6?2", "answer": " "},
            {"id": "MAPEDIT.5?1", "answer": "right as it is"}]}).encode()
        status, page, path = accept.handle_post(body, [], "tok", self.root / "storage",
                                                datetime.datetime(2026, 12, 1, 9, 0), questions=questions)
        self.assertEqual(status, 200)
        saved = json.loads(path.read_text())["answers"]
        self.assertEqual([a["id"] for a in saved], ["FEAT.6", "MAPEDIT.5"])  # the empty answer is no answer
        self.assertTrue(accept.apply(path, self.root))
        feat = (self.root / self.record("FEAT.6")["path"]).read_text()
        self.assertIn("## Answer 2026-12-01\n\nThe question: Colours: keep, or plain text?", feat)
        self.assertIn("> keep\n> the colours", feat)
        self.assertIn("## Question for the user\n\nTaste calls:\n\n- Longer or shorter?\n\n## Handoff", feat)
        self.assertEqual({q["id"] for q in self.questions()}, {"FEAT.6"})  # MAPEDIT.5's only question was answered
        self.assertEqual(self.record("MAPEDIT.5")["status"], "open")
        self.assertEqual(accept.apply(path, self.root), [])
        self.assertEqual(task_index.problems(task_index.load(self.root), self.root), [])

    def test_an_unknown_question_is_refused(self):
        body = json.dumps({"token": "tok", "results": [], "answers": [{"id": "FEAT.6?9", "answer": "x"}]}).encode()
        status, _, path = accept.handle_post(body, [], "tok", self.root / "storage", questions=self.questions())
        self.assertEqual((status, path), (400, None))

    def test_a_named_ticket_with_a_question_needs_no_stage(self):
        from unittest import mock
        asked, seen = accept.build_questions, []
        with mock.patch.object(accept, "build_questions", lambda ids, storage: asked(ids, self.root, storage)), \
                mock.patch.object(accept, "serve", lambda rows, port, storage, questions=None: seen.append((rows, questions))):
            self.assertEqual(accept.main(["FEAT.6"]), 0)   # no stage, yet not refused: it holds a question
            self.assertEqual(accept.main(["--questions"]), 0)
        self.assertEqual([(r, [q["id"] for q in qs]) for r, qs in seen], [([], ["FEAT.6"]), ([], ["MAPEDIT.5", "FEAT.6"])])

    def test_the_page_carries_the_questions(self):
        page = accept.render_page([], "tok", questions=self.questions())
        self.assertIn('"questions": [{"id": "MAPEDIT.5"', page)
