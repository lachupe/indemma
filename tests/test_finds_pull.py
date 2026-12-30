"""tools/finds.py: the Worker is the one queue (FEAT.279). A record is deleted there once it is stored (a find) or filed
or rejected (a request), never before its ticket exists; nothing on this machine remembers a cursor or verdicts.

Runs against a fake Worker (its own rules are services/requests-worker/test/), never the live one.
"""
import contextlib
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import finds
import mapedit_inbox
import task_index
from tests.records_support import AUTHOR, ledger_checkout

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_mapedit_inbox import request as mrequest


def record(seq, kind="request", **payload_changes):
    payload = mrequest(seq) if kind == "request" else {"key": "mob:orc", "command": "examine orc", "reply": "An orc."}
    payload.update(payload_changes)
    return {"seq": seq, "id": f"{seq:032x}", "install_id": "ab" * 16, "kind": kind, "created_at": "2026-11-06T10:00:00Z",
            "received_at": "2026-11-06T10:00:05Z", "character": "Idwar", "client_version": "0.9.0",
            "map_sha256": "a" * 64, "world_key": "w-1", "payload": payload}


class FakeWorker:
    """export pages by seq (two a page), done deletes; like services/requests-worker/src/index.js."""

    def __init__(self, records):
        self.records, self.calls = list(records), []

    def __call__(self, url, token, body=None):
        self.calls.append((url, body))
        if body is not None:
            found = [r["id"] for r in self.records if r["id"] in body["ids"]]
            self.records = [r for r in self.records if r["id"] not in body["ids"]]
            return {"deleted": found, "missing": [i for i in body["ids"] if i not in found]}
        after = int(url.split("after=")[1].split("&")[0])
        page = [r for r in self.records if r["seq"] > after][:2]
        return {"records": page, "next_after": page[-1]["seq"] if page else after}

    def ids(self):
        return [r["seq"] for r in self.records]


class Queue(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patch = mock.patch.dict("os.environ", AUTHOR)
        patch.start()
        self.addCleanup(patch.stop)
        self.root = ledger_checkout(Path(self.tmp.name), "repo")
        self.out = Path(self.tmp.name) / "keep"
        self.fake = FakeWorker([record(1), record(2, "examine"), record(3), record(4, "look")])
        self.worker = finds.Worker("http://w", "t", fetch=self.fake)

    def test_run_reports_stored_apart_from_map_requests(self):
        report = record(5, summary={"frames": 5}, slowest=[])
        report["payload"]["kind"] = "run_report"
        self.fake.records.append(report)
        self.assertEqual([r["seq"] for r in finds.waiting(self.worker, self.root)], [1, 3])
        summary = finds.pull(self.worker, self.out, self.root, keep_pictures=False)
        self.assertEqual(summary["run_reports"], 1)
        self.assertEqual(self.fake.ids(), [1, 3])
        saved = next((self.out / "run-reports" / "records").glob("*.jsonl"))
        self.assertEqual(json.loads(saved.read_text())["payload"], report["payload"])

    def test_a_run_reports_frame_records_are_stored_before_it_is_deleted(self):
        import datetime
        import gzip
        now = datetime.datetime.now(datetime.timezone.utc)
        packed = gzip.compress(b'{"file":"frames.jsonl"}\n{"frame":1}\n')
        attached, coming, lost = (record(seq, summary={}, slowest=[], telemetry={"format": "gzip", "bytes": len(packed)}) for seq in (5, 6, 7))
        for report in (attached, coming, lost):
            report["payload"]["kind"] = "run_report"
            report["received_at"] = now.isoformat()
        attached["picture"] = len(packed)
        lost["received_at"] = (now - datetime.timedelta(days=2)).isoformat().replace("+00:00", "Z")
        self.fake.records = [attached, coming, lost]
        self.worker.fetch_bytes = lambda url, token: packed if attached["id"] in url and attached in self.fake.records else None
        summary = finds.pull(self.worker, self.out, self.root, keep_pictures=False)
        self.assertEqual((summary["run_reports"], summary["telemetry"], summary["telemetry_named"]), (2, 1, 2))
        self.assertEqual(self.fake.ids(), [6])
        kept = list((self.out / "run-reports" / "telemetry").iterdir())
        self.assertEqual([path.name for path in kept], [f"{attached['id']}.jsonl.gz"])
        self.assertEqual(kept[0].read_bytes(), packed)

    def logged(self):
        return [json.loads(line) for f in sorted((self.out / "records").glob("*.jsonl")) for line in f.read_text().splitlines()]

    def run_main(self, *args):
        return finds.main(["--out", str(self.out), *args], worker=self.worker, root=self.root)

    def test_a_credit_name_the_player_chose_goes_into_the_ticket_and_a_bad_one_is_dropped(self):
        for seq, name in ((5, "Frodo of the Shire"), (6, "<b>x</b>"), (7, "x" * 41), (8, 12)):
            self.fake.records.append(record(seq, credit_name=name))
        self.assertEqual(self.run_main("accept", ",".join(f"{n:032x}" for n in (5, 6, 7, 8)), "--write"), 0)
        rows = {row["request_id"]: row for row in task_index.load(self.root)}
        self.assertEqual(rows[f"{5:032x}"]["credit_name"], "Frodo of the Shire")
        for seq in (6, 7, 8):
            self.assertNotIn("credit_name", rows[f"{seq:032x}"])
            self.assertNotIn("credit_name", (self.root / rows[f"{seq:032x}"]["path"]).read_text())
        self.assertNotIn("credit_name", rows.get(f"{1:032x}", {}))

    def test_a_contact_is_kept_in_keep_and_the_public_ticket_has_only_the_reporters_tag(self):
        self.fake.records.append(record(5, contact="frodo@shire.example"))
        finds.accept(self.worker, finds.chosen(self.worker, f"{5:032x}", self.root), self.out, True, self.root)
        row = next(r for r in task_index.load(self.root) if r.get("request_id") == f"{5:032x}")
        self.assertEqual(row["reporter"], "ab" * 4)
        text = (self.root / row["path"]).read_text()
        self.assertNotIn("frodo@shire", text)
        self.assertNotIn("Idwar", text)
        kept = json.loads((self.out / "contacts.json").read_text())
        self.assertEqual((kept["ab" * 4]["contact"], kept["ab" * 4]["character"]), ("frodo@shire.example", "Idwar"))

    def test_an_older_request_handled_later_or_a_broken_file_never_loses_the_newest_contact(self):
        newer = {**record(6, contact="new"), "received_at": "2026-11-08T10:00:00Z"}
        finds.log(self.out, [newer], "filed")
        (self.out / "contacts.json").write_text("{broken")
        finds.log(self.out, [record(5, contact="old")], "rejected")
        self.assertEqual(json.loads((self.out / "contacts.json").read_text())["ab" * 4]["contact"], "new")

    def test_a_contact_the_player_took_back_is_dropped_past_a_broken_line(self):
        finds.log(self.out, [record(5, contact="old")], "rejected")
        self.assertIn("ab" * 4, json.loads((self.out / "contacts.json").read_text()))
        (self.out / "records" / "2026-11-01.jsonl").write_text('{"half\n')
        finds.log(self.out, [{**record(6), "received_at": "2026-11-08T10:00:00Z"}], "rejected")
        self.assertEqual(json.loads((self.out / "contacts.json").read_text()), {})

    def test_review_shows_the_reporter_and_the_contact(self):
        self.fake.records.append(record(5, contact="frodo@shire.example"))
        said = io.StringIO()
        with contextlib.redirect_stdout(said):
            finds.main(["--out", str(self.out), "review"], self.worker, self.root)
        self.assertIn("reporter Idwar (install abababab)  contact frodo@shire.example", said.getvalue())

    def test_pull_stores_finds_deletes_them_and_leaves_requests_waiting(self):
        summary = finds.pull(self.worker, self.out, self.root)
        self.assertEqual(summary["finds"], {"examine": 1, "look": 1})
        self.assertEqual(summary["waiting"], 2)
        self.assertEqual(self.fake.ids(), [1, 3])
        self.assertEqual([(r["seq"], r["verdict"]) for r in self.logged()], [(2, "stored"), (4, "stored")])
        self.assertFalse((self.out / "cursor.json").exists() or (self.out / "reviewed.json").exists())
        again = finds.pull(self.worker, self.out, self.root)
        self.assertEqual((again["finds"], again["waiting"]), ({}, 2))
        self.assertEqual(len(self.logged()), 2)

    def test_accept_write_files_then_deletes_and_no_other_machine_sees_it(self):
        ident = f"{1:032x}"
        self.assertEqual(self.run_main("accept", ident), 0)
        self.assertEqual(self.fake.ids(), [1, 2, 3, 4])
        self.assertEqual(task_index.load(self.root), [])
        self.assertEqual(self.run_main("accept", ident, "--write"), 0)
        self.assertEqual(self.fake.ids(), [2, 3, 4])
        row = task_index.load(self.root)[0]
        self.assertEqual(row["request_id"], ident)
        ticket = (self.root / row["path"]).read_text()
        self.assertNotIn("Idwar", ticket)
        self.assertNotIn("ab" * 16, ticket)
        self.assertIn('"install": "abababab"', ticket)
        self.assertEqual([(r["seq"], r["verdict"], r["ticket"]) for r in self.logged()], [(1, "filed", row["id"])])
        other = finds.Worker("http://w", "t", fetch=self.fake)
        self.assertEqual([r["seq"] for r in finds.waiting(other, self.root)], [3])

    def test_a_failed_ticket_write_deletes_nothing(self):
        with mock.patch.object(mapedit_inbox, "atomic_write", side_effect=OSError("disk full")):
            self.assertEqual(self.run_main("accept", f"{3:032x}", "--write"), 1)
        self.assertEqual(self.fake.ids(), [1, 2, 3, 4])
        self.assertFalse((self.out / "records").exists())

    def test_a_request_filed_elsewhere_is_deleted_by_the_next_pull(self):
        mapedit_inbox.import_requests(self.root, [finds.as_mrequest(record(3))], write=True)
        summary = finds.pull(self.worker, self.out, self.root)
        self.assertEqual((summary["already_filed"], summary["waiting"]), (1, 1))
        self.assertEqual(self.fake.ids(), [1])

    def test_reject_deletes_with_the_reason_kept_in_keep(self):
        self.run_main("reject", f"{3:032x}", "--reason=spam")
        self.assertEqual(self.fake.ids(), [1, 2, 4])
        self.assertEqual([(r["seq"], r["verdict"], r["reason"]) for r in self.logged()], [(3, "rejected", "spam")])
        with self.assertRaises(SystemExit):
            self.run_main("accept", f"{3:032x}", "--write")

    def test_an_invalid_request_is_refused_and_stays(self):
        self.fake.records.append(record(5, rooms=[]))
        with self.assertRaisesRegex(SystemExit, "cannot file"):
            self.run_main("accept", f"{5:032x}", "--write")
        self.assertIn(5, self.fake.ids())

    def test_a_ticket_names_the_projects_paths(self):
        changed = record(6, context={**mrequest(6)["context"], "overlay_path": "/srv/someone/indemma/data/overlays/fixture-overlay.json"})
        self.assertEqual(finds.as_mrequest(changed)["context"]["overlay_path"], "data/overlays/fixture-overlay.json")


WEBP = b"RIFF\x10\x00\x00\x00WEBPVP8 " + b"\x00" * 64


class Pictures(unittest.TestCase):
    """FEAT.363: a request's picture is fetched only where pictures are kept, read into the ticket at accept --write
    (a stubbed model call here: no credit spent), deleted after 30 days, and needed by nothing afterwards."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        patch = mock.patch.dict("os.environ", AUTHOR)
        patch.start()
        self.addCleanup(patch.stop)
        self.root = ledger_checkout(Path(self.tmp.name), "repo")
        self.out = Path(self.tmp.name) / "keep"
        self.shots = Path(self.tmp.name) / "storage" / "request-shots"
        with_picture = record(1, picture={"format": "webp", "width": 1920, "height": 1080, "bytes": len(WEBP),
                                          "camera": {"heading_degrees": 90.0}})
        with_picture["picture"] = len(WEBP)
        self.fake = FakeWorker([with_picture, record(2, "examine"), record(3)])
        self.served = {f"{1:032x}": WEBP}
        self.asked = []

        def fetch_bytes(url, token):
            self.asked.append(url)
            return self.served.get(url.rsplit("/", 1)[1])
        self.worker = finds.Worker("http://w", "t", fetch=self.fake, fetch_bytes=fetch_bytes)
        self.readings = []

    def reader(self, request, path):
        self.readings.append((request["request_id"], path.read_bytes()))
        return {"text": "View: looking east over the room.\n# A heading of its own\nThe north wall is missing.",
                "model": "stub-model", "usage": {}, "dollars": 0.0}

    def test_pull_downloads_pictures_only_where_they_are_kept_and_sweeps_old_ones(self):
        summary = finds.pull(self.worker, self.out, self.root, shots=self.shots, keep_pictures=False)
        self.assertEqual((summary["pictures"], summary["pictures_fetched"]), (1, 0))
        self.assertFalse(self.shots.exists())
        old = self.shots / ("f" * 32 + ".webp")
        self.shots.mkdir(parents=True)
        old.write_bytes(WEBP)
        long_ago = os.path.getmtime(old) - (finds.SHOT_DAYS + 1) * 86400
        os.utime(old, (long_ago, long_ago))
        summary = finds.pull(self.worker, self.out, self.root, shots=self.shots, keep_pictures=True)
        self.assertEqual((summary["pictures_fetched"], summary["pictures_swept"]), (1, 1))
        self.assertEqual(sorted(p.name for p in self.shots.iterdir()), [f"{1:032x}.webp"])
        finds.pull(self.worker, self.out, self.root, shots=self.shots, keep_pictures=True)
        self.assertEqual(len(self.asked), 1, "a picture already here is not fetched again")

    def test_the_sweep_never_takes_a_waiting_requests_picture(self):
        # FIX.791: the user's 12-01 requests wait on the Worker longer than the sweep's days; their pictures must stay.
        self.shots.mkdir(parents=True)
        waiting, gone = self.shots / f"{1:032x}.webp", self.shots / ("e" * 32 + ".webp")
        for path in (waiting, gone):
            path.write_bytes(WEBP)
            long_ago = os.path.getmtime(path) - (finds.SHOT_DAYS + 1) * 86400
            os.utime(path, (long_ago, long_ago))
        summary = finds.pull(self.worker, self.out, self.root, shots=self.shots, keep_pictures=True)
        self.assertEqual(summary["pictures_swept"], 1)
        self.assertTrue(waiting.exists(), "request 1 still waits: its picture stays")
        self.assertFalse(gone.exists())

    def test_accept_write_reads_the_picture_into_the_ticket_then_the_worker_deletes_it(self):
        ident = f"{1:032x}"
        records = finds.chosen(self.worker, ident, self.root)
        finds.accept(self.worker, records, self.out, False, self.root, shots=self.shots, keep_pictures=True, reader=self.reader)
        self.assertEqual(self.readings, [], "a preview spends nothing on the picture")
        kept = Path(self.tmp.name) / "keep-request-pictures"
        finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=True, reader=self.reader,
                     kept=kept)
        self.assertEqual(self.readings, [(ident, WEBP)])
        row = task_index.load(self.root)[0]
        ticket = (self.root / row["path"]).read_text()
        self.assertIn("## What the picture shows\n\nView: looking east over the room.", ticket)
        self.assertIn("**A heading of its own**", ticket)
        self.assertNotIn("request-shots", ticket, "the scratch copy is never named")
        # FIX.791 step 5: the picture stays with its ticket, in keep/, named by the ticket's id.
        self.assertIn(f"## Request picture\n\n<keep>/finds/request-pictures/{row['id']}.webp", ticket)
        self.assertEqual((kept / f"{row['id']}.webp").read_bytes(), WEBP)
        self.assertNotIn(1, self.fake.ids())

    def test_tickets_filed_before_get_their_picture_kept_once(self):
        ident = f"{1:032x}"
        records = finds.chosen(self.worker, ident, self.root)
        finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=True, reader=self.reader,
                     kept=Path(self.tmp.name) / "elsewhere")
        row = task_index.load(self.root)[0]
        path = self.root / row["path"]
        path.write_text(path.read_text().split("\n## Request picture")[0])     # as filed before FIX.791
        kept = Path(self.tmp.name) / "keep-request-pictures"
        self.assertEqual(finds.keep_filed_pictures(self.root, self.shots, kept), [row["id"]])
        self.assertEqual((kept / f"{row['id']}.webp").read_bytes(), WEBP)
        self.assertEqual(path.read_text().count("## Request picture"), 1)
        self.assertEqual(finds.keep_filed_pictures(self.root, self.shots, kept), [], "a second run changes nothing")

    def test_nothing_is_filed_where_a_picture_cannot_be_read(self):
        ident = f"{1:032x}"
        records = finds.chosen(self.worker, ident, self.root)
        with self.assertRaisesRegex(SystemExit, "machine that keeps the pictures"):
            finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=False, reader=self.reader)

        def broken(request, path):
            raise ValueError("no API key")
        with self.assertRaisesRegex(SystemExit, "could not be read"):
            finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=True, reader=broken)
        self.served.clear()
        (self.shots / f"{ident}.webp").unlink()
        with self.assertRaisesRegex(SystemExit, "sent none"):
            finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=True, reader=self.reader)
        self.assertEqual(task_index.load(self.root), [])
        self.assertIn(1, self.fake.ids())

    def test_a_request_without_a_picture_needs_no_reader(self):
        records = finds.chosen(self.worker, f"{3:032x}", self.root)
        finds.accept(self.worker, records, self.out, True, self.root, shots=self.shots, keep_pictures=False, reader=self.reader)
        self.assertEqual(self.readings, [])
        self.assertNotIn("What the picture shows", (self.root / task_index.load(self.root)[0]["path"]).read_text())

    def test_the_reader_sends_picture_words_and_context_through_the_projects_model_path(self):
        import request_picture_reader as reader
        sent = []

        def call(method, path, body):
            sent.append((method, path, body))
            return {"content": [{"type": "text", "text": "The east wall is grey."}], "stop_reason": "end_turn",
                    "model": reader.MODEL, "usage": {"input_tokens": 2000, "output_tokens": 300}}
        picture = Path(self.tmp.name) / "shot.webp"
        picture.write_bytes(WEBP)
        request = finds.as_mrequest(self.fake.records[0])
        reading = reader.read(request, picture, call=call)
        method, path, body = sent[0]
        self.assertEqual((method, path, body["model"]), ("POST", "/v1/messages", reader.MODEL))
        content = body["messages"][0]["content"]
        self.assertEqual((content[0]["type"], content[0]["source"]["media_type"]), ("image", "image/webp"))
        self.assertIn(json.dumps(request["description"]), content[1]["text"])
        self.assertIn('"heading_degrees": 90.0', content[1]["text"])
        self.assertEqual(reading["text"], "The east wall is grey.")
        with self.assertRaises(ValueError):
            reader.read(request, picture, call=lambda *a: {"content": [], "stop_reason": "refusal"})


class OneIntake(unittest.TestCase):
    def test_no_local_mapedit_inbox_is_written_or_read(self):
        """FEAT.280: mrequest only uploads; the old local inbox has no writer or reader left in the tree."""
        old = "mapedit_requests/" + "inbox"
        users = [str(path.relative_to(ROOT)) for folder in ("src", "tools", "bake") for path in (ROOT / folder).rglob("*")
                 if path.suffix in (".gd", ".py", ".sh") and old in path.read_text(errors="ignore")]
        self.assertEqual(users, [])


if __name__ == "__main__":
    unittest.main()
