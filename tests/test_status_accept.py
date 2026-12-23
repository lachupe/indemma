"""The acceptance view of the status page (tools/status_accept.py, FEAT.583): the cards, the pictures behind a lightbox,
what each click writes, and the server refusing every post that is not the page's own."""
import datetime
import http.client
import json
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import accept  # noqa: E402
import status  # noqa: E402
import status_accept  # noqa: E402
import status_board  # noqa: E402
import status_messages  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402
import task_index  # noqa: E402

NOW = status_store.moment("2026-12-12T12:00:00Z")
RECORD = """---
id: "FIX.9"
kind: "fix"
status: "open"
priority: "P1"
owner: "Caves"
stage: "user"
stage_note: "landed; the pictures are in keep"
---
# FIX.9 — the cave mouth

```json
{"description": "the cave mouth floats"}
```

## Verification 2026-12-11: passed
- <keep>/finds/after-pictures/FIX.9/a.webp
- <keep>/finds/after-pictures/FIX.9/b.webp
"""
QUESTION = """---
id: "FIX.7"
kind: "fix"
status: "needs-decision"
priority: "P2"
owner: "Neon"
---
# FIX.7 — torch colour

## Question for the user
- Which colour? I recommend warm orange.
"""


def accepted() -> dict:
    return {"tickets": [{"id": "FIX.9", "title": "FIX.9 — the cave mouth", "priority": "P1", "owner": "Caves", "request": "it floats",
                         "handoff": "landed", "pictures": [{"name": "finds/after-pictures/FIX.9/a.webp", "label": "after the fix"},
                                                           {"name": "finds/after-pictures/FIX.9/b.webp", "label": "after the fix"}]}],
            "questions": [{"id": "FIX.7", "title": "FIX.7 — torch", "owner": "Neon", "intro": "",
                           "items": [{"id": "FIX.7?1", "text": "Which colour? I recommend warm orange.", "recommended": "I recommend warm orange."}]}]}


class Recorder:
    def __init__(self):
        self.events, self.said = [], []

    def write(self, kind, fields, **_):
        event = {"kind": kind, "at": "2026-12-12T12:00:00Z", **fields}
        self.events.append(event)
        return event

    def messages(self):
        return [e for e in self.events if e["kind"] == "message"]


def failing(kind, fields, **_):
    return None


class Clicks(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.storage = Path(self.folder.name)
        self.rec = Recorder()

    def tearDown(self):
        self.folder.cleanup()

    def act(self, **data):
        return status_accept.act(data, accepted(), self.storage, write=self.rec.write)

    def test_submit_writes_an_answered_event_for_the_owner(self):
        code, _ = self.act(action="answer", ticket="FIX.7", qid="FIX.7?1", text="orange")
        self.assertEqual(code, 200)
        event = self.rec.events[0]
        self.assertEqual((event["kind"], event["ticket"], event["text"], event["actor"], event["to"]), ("answered", "FIX.7", "orange", "user", "Neon"))

    def test_submit_without_words_is_refused(self):
        self.assertEqual(self.act(action="answer", ticket="FIX.7", qid="FIX.7?1", text=" ")[0], 400)
        self.assertEqual(self.rec.events, [])

    def test_you_decide_is_delegated_and_tells_the_coordinator(self):
        self.assertEqual(self.act(action="delegate", ticket="FIX.7", qid="FIX.7?1")[0], 200)
        self.assertEqual(self.rec.events[0]["kind"], "delegated")
        self.assertEqual([m["to"] for m in self.rec.messages()], ["coordinator"])
        self.assertEqual(self.rec.messages()[0]["actor"], "user")

    def test_do_not_understand_is_a_talk_event_and_messages_the_asker_and_the_coordinator(self):
        self.assertEqual(self.act(action="talk", ticket="FIX.7", qid="FIX.7?1", text="what is warm?")[0], 200)
        self.assertEqual(self.rec.events[0]["kind"], "talk")
        self.assertEqual([m["to"] for m in self.rec.messages()], ["Neon", "coordinator"])
        self.assertIn("what is warm?", self.rec.messages()[0]["text"])

    def test_a_verdict_that_could_not_be_written_leaves_no_results_file(self):
        code, _ = status_accept.act({"action": "accept", "ticket": "FIX.9"}, accepted(), self.storage, write=failing)
        self.assertEqual(code, 500)
        self.assertEqual(list((self.storage / "acceptance").glob("*.json")), [])

    def test_two_results_in_one_minute_get_two_files(self):
        now = datetime.datetime(2026, 12, 12, 12, 0)
        paths = {accept.write_results(self.storage, now, [{"id": f"FIX.{n}"}], []) for n in range(3)}
        self.assertEqual(len(paths), 3)
        self.assertEqual(sorted(json.loads(p.read_text())["results"][0]["id"] for p in paths), ["FIX.0", "FIX.1", "FIX.2"])

    def test_fields_that_are_not_text_are_refused(self):
        self.assertEqual(self.act(action="answer", ticket=["FIX.7"], qid="FIX.7?1", text="x")[0], 400)
        self.assertEqual(self.rec.events, [])

    def test_accept_writes_a_done_result_for_accept_apply_and_a_verdict_event(self):
        code, _ = self.act(action="accept", ticket="FIX.9", text="looks right")
        self.assertEqual(code, 200)
        files = list((self.storage / "acceptance").glob("*.json"))
        self.assertEqual(len(files), 1)
        result = json.loads(files[0].read_text())["results"][0]
        self.assertEqual((result["id"], result["verdict"], result["comment"]), ("FIX.9", "done", "looks right"))
        self.assertEqual((self.rec.events[0]["kind"], self.rec.events[0]["verdict"]), ("verdict", "accepted"))

    def test_not_yet_needs_a_note_and_becomes_a_broken_result(self):
        self.assertEqual(self.act(action="notyet", ticket="FIX.9", text="")[0], 400)
        self.assertEqual(self.act(action="notyet", ticket="FIX.9", text="still floats")[0], 200)
        result = json.loads(next((self.storage / "acceptance").glob("*.json")).read_text())["results"][0]
        self.assertEqual(result["verdict"], "broken")

    def test_the_results_file_is_one_accept_apply_reads(self):
        self.act(action="notyet", ticket="FIX.9", text="still floats")
        data = json.loads(next((self.storage / "acceptance").glob("*.json")).read_text())
        self.assertEqual(data["schema"], 1)
        self.assertEqual(set(data["results"][0]), {"id", "title", "room", "room_name", "verdict", "comment"})
        self.assertIn(data["results"][0]["verdict"], accept.VERDICTS)

    def test_unknown_things_and_long_text_are_refused_and_write_nothing(self):
        for data in ({"action": "shell", "ticket": "FIX.9"}, {"action": "accept", "ticket": "FIX.1"},
                     {"action": "answer", "ticket": "FIX.7", "qid": "FIX.9?1", "text": "x"},
                     {"action": "answer", "ticket": "FIX.7", "qid": "FIX.7?1", "text": "x" * 5000}, "text", None):
            self.assertEqual(status_accept.act(data, accepted(), self.storage, write=self.rec.write)[0], 400)
        self.assertEqual(self.rec.events, [])


class Pictures(unittest.TestCase):
    def test_a_picture_name_must_be_a_kept_find_and_never_climbs(self):
        with tempfile.TemporaryDirectory() as folder:
            keep, cache = Path(folder) / "keep", Path(folder) / "cache"
            for bad in ("../x.webp", "finds/../../x.webp", "/etc/passwd", "finds/a.txt", "finds/a b.webp", "other/a.webp"):
                self.assertIsNone(status_accept.picture_bytes(bad, keep, cache, "host", run=mock.Mock(side_effect=AssertionError)))

    def test_a_local_picture_is_read_and_a_missing_one_is_fetched_over_ssh_once(self):
        with tempfile.TemporaryDirectory() as folder:
            keep, cache = Path(folder) / "keep", Path(folder) / "cache"
            (keep / "finds").mkdir(parents=True)
            (keep / "finds/a.webp").write_bytes(b"local")
            self.assertEqual(status_accept.picture_bytes("finds/a.webp", keep, cache), (b"local", "image/webp"))
            home = Path(folder) / "home"
            (home / "mume/mume3d").mkdir(parents=True)
            (home / "mume/keep/finds").mkdir(parents=True)
            (home / "mume/keep/finds/b.png").write_bytes(b"remote")
            calls = []

            def ssh(words, **named):
                calls.append(words)
                return subprocess.run(["sh", "-c", words[-1]], cwd=home, **named)

            self.assertEqual(status_accept.picture_bytes("finds/b.png", keep, cache, "arch", run=ssh), (b"remote", "image/png"))
            self.assertEqual(status_accept.picture_bytes("finds/b.png", keep, cache, "arch", run=ssh), (b"remote", "image/png"))
            self.assertEqual(len(calls), 1)
            self.assertIsNone(status_accept.picture_bytes("finds/c.png", keep, cache))

    def test_a_fetch_that_times_out_or_cannot_start_is_no_picture(self):
        with tempfile.TemporaryDirectory() as folder:
            keep, cache = Path(folder) / "keep", Path(folder) / "cache"
            for error in (subprocess.TimeoutExpired("ssh", 1), OSError("no ssh")):
                self.assertIsNone(status_accept.picture_bytes("finds/b.png", keep, cache, "arch", run=mock.Mock(side_effect=error)))

    def test_the_url_names_a_ticket_and_a_number_never_a_path(self):
        records = accepted()["tickets"]
        self.assertEqual(status_accept.picture_name(records, "FIX.9", "1"), "finds/after-pictures/FIX.9/b.webp")
        for ident, number in (("FIX.9", "2"), ("FIX.9", "-1"), ("FIX.9", "../x"), ("FIX.1", "0")):
            self.assertIsNone(status_accept.picture_name(records, ident, number))


class Thumbnails(unittest.TestCase):
    def test_a_thumbnail_is_a_small_jpeg_and_bytes_that_are_no_picture_stay_as_they_are(self):
        from PIL import Image
        import io
        made = io.BytesIO()
        Image.new("RGB", (1920, 1080), (40, 90, 160)).save(made, "PNG")
        data, kind = status_accept.thumbnail((made.getvalue(), "image/png"))
        self.assertEqual(kind, "image/jpeg")
        with Image.open(io.BytesIO(data)) as small:
            self.assertLessEqual(max(small.size), status_accept.THUMB_PIXELS)
        self.assertEqual(status_accept.thumbnail((b"IMG", "image/webp")), (b"IMG", "image/webp"))


class Collect(unittest.TestCase):
    def test_a_user_ticket_brings_its_pictures_and_a_question_its_recommendation(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, text in (("FIX.9.md", RECORD), ("FIX.7.md", QUESTION)):
                (root / name).write_text(text)
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            subprocess.run(["git", "-C", str(root), "add", "."], check=True)
            subprocess.run(["git", "-C", str(root), "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"], check=True)
            records = [{"id": "FIX.9", "path": "FIX.9.md", "title": "FIX.9 — the cave mouth", "status": "open", "priority": "P1", "owner": "Caves",
                        "stage": "user", "stage_note": "landed; the pictures are in keep", "pictures": status_board.pictures_of(RECORD),
                        "rooms": ["105752"]},
                       {"id": "FIX.7", "path": "FIX.7.md", "title": "FIX.7 — torch colour", "status": "needs-decision", "priority": "P2",
                        "owner": "Neon", "questions": 1}]
            found = status_accept.collect(root, records, ref="HEAD")
            nobody = status_accept.collect(root, [{**r, "owner": "unassigned"} for r in records], ref="HEAD")
            others = [{"id": "FIX.5", "title": "FIX.5 — waits on FIX.4", "status": "blocked", "priority": "P1", task_index.BLOCKED_FIELD: "FIX.4"},
                      {"id": "FIX.6", "title": "FIX.6 — yours", "status": "open", "priority": "P1", task_index.BLOCKED_FIELD: "user"}]
            mixed = status_accept.collect(root, records + others, ref="HEAD")
        self.assertEqual(sorted(q["id"] for q in mixed["questions"]), ["FIX.6", "FIX.7"])
        decided = status_board.waits_on_user(records + others)
        self.assertEqual(len(mixed["tickets"]) + len(mixed["questions"]), len({r["id"] for rows in decided.values() for r in rows}))
        self.assertEqual({one["owner"] for one in [*nobody["tickets"], *nobody["questions"]]}, {status_accept.COORDINATOR})
        ticket = found["tickets"][0]
        self.assertEqual([p["name"] for p in ticket["pictures"]], ["finds/after-pictures/FIX.9/a.webp", "finds/after-pictures/FIX.9/b.webp"])
        self.assertEqual(ticket["rooms"], ["105752"])
        self.assertEqual((ticket["request"], ticket["handoff"]), ("the cave mouth floats", "landed; the pictures are in keep"))
        item = found["questions"][0]["items"][0]
        self.assertEqual((item["id"], item["recommended"]), ("FIX.7?1", "I recommend warm orange."))


class Drawn(unittest.TestCase):
    def board(self, events=()):
        return {"main": "abc", "notes": [], "records": [], "branches": [], "machines": [], "events": list(events), "accept": accepted()}

    def test_thumbnails_group_by_ticket_with_a_lightbox_and_arrow_keys(self):
        text = status_page.page(self.board(), NOW, token="t0k")
        self.assertEqual(text.count('class="thumb"'), 2)
        self.assertIn('data-group="FIX.9"', text)
        self.assertIn('src="/pic/FIX.9/1?thumb&amp;v=', text)
        self.assertIn('data-full="/pic/FIX.9/1?v=', text)

    def test_the_buttons_are_there_with_a_token_and_missing_without(self):
        live = status_page.page(self.board(), NOW, token="t0k")
        for label in ("Accept", "Not yet", "You decide", "Submit", "Do not understand, let's talk"):
            self.assertIn(f">{label}<", live)
        self.assertIn("recommended:", live)
        self.assertIn('name="page-token" content="t0k"', live)
        still = status_page.page(self.board(), NOW)
        self.assertNotIn("data-act=", still)

    def test_a_click_already_made_shows_instead_of_the_buttons(self):
        events = [{"at": "2026-12-12T11:00:00Z", "machine": "m", "kind": "answered", "ticket": "FIX.7", "question": "FIX.7?1", "text": "orange"},
                  {"at": "2026-12-12T11:00:00Z", "machine": "m", "kind": "verdict", "ticket": "FIX.9", "verdict": "accepted"}]
        text = status_page.page(self.board(events), NOW, token="t")
        self.assertNotIn("data-act=", text)
        self.assertIn("answered", text)
        self.assertIn("accepted", text)

    def test_a_decided_ticket_leaves_the_list_to_look_at_and_the_counts_at_once(self):
        events = [{"at": "2026-12-12T11:00:00Z", "machine": "m", "kind": "verdict", "ticket": "FIX.9", "verdict": "accepted"}]
        before = status_page.page(self.board(), NOW, token="t")
        after = status_page.page(self.board(events), NOW, token="t")
        self.assertIn("To look at and accept: 1<", before)
        self.assertIn("To look at and accept: 0<", after)
        self.assertNotIn("You decided", before)
        self.assertIn("You decided: 1<", after)
        left = status_accept.pending(accepted(), events)
        self.assertEqual([t["id"] for t in left["tickets"]], [])
        self.assertEqual([t["id"] for t in left["decided"]], ["FIX.9"])

    def test_a_ticket_back_at_the_users_look_and_a_new_question_get_their_buttons_again(self):
        events = [{"at": "2026-12-12T10:00:00Z", "machine": "m", "kind": "answered", "ticket": "FIX.7", "question": "FIX.7?1",
                   "asked": "An older question?", "text": "orange"},
                  {"at": "2026-12-12T10:00:00Z", "machine": "m", "kind": "verdict", "ticket": "FIX.9", "verdict": "not yet"},
                  {"at": "2026-12-12T11:00:00Z", "machine": "m", "kind": "stage", "ticket": "FIX.9", "stage": "user"}]
        text = status_page.page(self.board(events), NOW, token="t")
        for action in ("accept", "notyet", "answer"):
            self.assertIn(f'data-act="{action}"', text)

    def test_words_are_text_never_markup(self):
        board = self.board()
        board["accept"]["tickets"][0]["title"] = "<img src=x onerror=alert(1)>"
        self.assertNotIn("<img src=x", status_page.page(board, NOW, token="t"))


class Served(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.rec = Recorder()
        seen = []
        self.seen = seen

        def act(data, accepted_now, write):
            seen.append(data)
            return status_accept.act(data, accepted_now, Path(self.folder.name), write=write)

        record = {"id": "FIX.9", "kind": "fix", "status": "open", "stage": "user", "priority": "P1", "title": "FIX.9 — the cave mouth",
                  "pictures": accepted()["tickets"][0]["pictures"][:1]}
        board = {"main": "a", "notes": [], "records": [record], "branches": [], "machines": [], "events": [], "accept": accepted()}
        pictures = lambda name: (b"IMG", "image/webp") if name.endswith("a.webp") else None
        self.source = status_page.Source(collect=lambda: board, act=act, pictures=pictures, writer=self.rec.write)
        self.server = status_page.server(self.source, "127.0.0.1", 0)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.port = self.server.server_address[1]

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()

    def post(self, body, headers=None, token=None):
        data = {"token": self.source.token if token is None else token, **body}
        head = {"Content-Type": "application/json", "Host": f"127.0.0.1:{self.port}", **(headers or {})}
        connection = http.client.HTTPConnection("127.0.0.1", self.port)
        connection.request("POST", "/act", json.dumps(data), head)
        reply = connection.getresponse()
        reply.read()
        return reply.status

    def test_a_post_with_the_token_writes_and_the_page_then_shows_it(self):
        self.assertEqual(self.post({"action": "answer", "ticket": "FIX.7", "qid": "FIX.7?1", "text": "orange"}), 200)
        self.assertEqual(self.rec.events[0]["kind"], "answered")
        connection = http.client.HTTPConnection("127.0.0.1", self.port)
        connection.request("GET", "/")
        self.assertIn("orange", connection.getresponse().read().decode())

    def test_a_verdict_is_answered_while_a_page_render_is_still_running(self):
        rendering, release = threading.Event(), threading.Event()
        drawn = status_page.page

        def slow(*args, **named):
            rendering.set()
            release.wait(20)
            return drawn(*args, **named)

        def get():
            connection = http.client.HTTPConnection("127.0.0.1", self.port, timeout=15)
            connection.request("GET", "/")
            connection.getresponse().read()

        with mock.patch.object(status_page, "page", slow):
            reader = threading.Thread(target=get)
            reader.start()
            self.assertTrue(rendering.wait(5))
            try:
                started = time.monotonic()
                self.assertEqual(self.post({"action": "accept", "ticket": "FIX.9", "qid": "", "text": ""}), 200)
                self.assertLess(time.monotonic() - started, 5)
                self.assertEqual(self.rec.events[0]["kind"], "verdict")
            finally:
                release.set()
                reader.join(15)

    def test_a_post_that_is_not_the_pages_own_is_refused(self):
        good = {"action": "answer", "ticket": "FIX.7", "qid": "FIX.7?1", "text": "x"}
        self.assertEqual(self.post(good, token="wrong"), 403)
        self.assertEqual(self.post(good, headers={"Origin": "http://evil.example"}), 403)
        self.assertEqual(self.post(good, headers={"Host": "evil.example"}), 403)
        self.assertEqual(self.post(good, headers={"Content-Type": "text/plain"}), 403)
        self.assertEqual(self.post(good, headers={"Origin": f"http://127.0.0.1:{self.port}"}), 200)
        self.assertEqual(len(self.rec.events), 1)

    def test_expired_page_is_distinct_from_an_unsafe_origin_and_neither_writes(self):
        for origin, expected in ((f"http://127.0.0.1:{self.port}", "expired-page"), ("https://other.invalid", None)):
            client = http.client.HTTPConnection("127.0.0.1", self.port)
            body = json.dumps(dict(token="old", action="notyet", ticket="FIX.9", text="Too high"))
            client.request("POST", "/act", body, {"Content-Type": "application/json", "Origin": origin})
            response = client.getresponse()
            self.assertEqual(response.status, 403)
            self.assertEqual(response.getheader("X-Board-Error"), expected)
            self.assertEqual(response.getheader("Content-Type"), "text/plain")
            self.assertIn(b"Not saved", response.read())
            client.close()
        self.assertFalse(self.rec.events)

    def test_only_known_pictures_are_served_by_ticket_and_number(self):
        def get(path):
            connection = http.client.HTTPConnection("127.0.0.1", self.port)
            connection.request("GET", path)
            reply = connection.getresponse()
            return reply.status, reply.read()
        self.assertEqual(get("/pic/FIX.9/0"), (200, b"IMG"))
        self.assertEqual(get("/pic/FIX.9/1")[0], 404)
        self.assertEqual(get("/pic/FIX.9/../../etc/passwd")[0], 404)
        self.assertEqual(get("/pic/FIX.1/0")[0], 404)

    def test_a_picture_named_by_its_version_is_kept_by_the_browser_and_a_stale_version_is_not_served(self):
        version = status_accept.version("finds/after-pictures/FIX.9/a.webp")
        for path, status, kept in ((f"/pic/FIX.9/0?v={version}", 200, True), (f"/pic/FIX.9/0?thumb&v={version}", 200, True),
                                   ("/pic/FIX.9/0", 200, False), ("/pic/FIX.9/0?v=000000000000", 404, False)):
            connection = http.client.HTTPConnection("127.0.0.1", self.port)
            connection.request("GET", path)
            reply = connection.getresponse()
            reply.read()
            connection.close()
            self.assertEqual(reply.status, status, path)
            if status == 200:
                self.assertEqual("immutable" in reply.getheader("Cache-Control"), kept, path)

    def test_the_server_listens_on_the_loopback_alone_by_default(self):
        self.assertEqual(status_page.BIND, "127.0.0.1")


class Answers(unittest.TestCase):
    def test_an_answer_reaches_the_owner_until_acknowledged_and_shows_in_the_inbox_line(self):
        event = {"at": "2026-12-12T11:59:00Z", "machine": "lap", "kind": "answered", "id": "abc123", "to": "Neon", "ticket": "FIX.7",
                 "question": "FIX.7?1", "text": "orange", "actor": "user"}
        who = {"session": "s-neon", "name": "Neon", "role": "", "machine": "arch"}
        found = status_messages.unread([event], who, NOW)
        self.assertEqual([m["id"] for m in status_messages.answers_of(found)], ["abc123"])
        self.assertIn("ANSWER FIX.7", status_messages.line(found[0]))
        ack = {"at": "2026-12-12T11:59:30Z", "machine": "arch", "kind": "ack", "of": ["abc123"], "session": "s-neon"}
        self.assertEqual(status_messages.unread([event, ack], who, NOW), [])

    def test_a_talk_event_is_no_message_of_its_own(self):
        talk = {"at": "2026-12-12T11:59:00Z", "machine": "lap", "kind": "talk", "ticket": "FIX.7", "text": "x"}
        self.assertEqual(status_messages.Messages([talk]).entries, [])


class Opening(unittest.TestCase):
    def test_open_prints_the_url_and_opens_no_window_without_browser(self):
        with mock.patch.object(status, "reachable", return_value=True), mock.patch.object(status.subprocess, "Popen") as popen:
            with mock.patch("builtins.print") as printed:
                self.assertEqual(status.open_page({}), 0)
        popen.assert_not_called()
        printed.assert_called_with("http://127.0.0.1:8583/")

    def test_open_with_browser_asks_xdg_open_once(self):
        with mock.patch.object(status, "reachable", return_value=True), mock.patch.object(status.subprocess, "Popen") as popen:
            with mock.patch("builtins.print"):
                status.open_page({"browser": True})
        self.assertEqual(popen.call_args[0][0], ["xdg-open", "http://127.0.0.1:8583/"])


if __name__ == "__main__":
    unittest.main()
