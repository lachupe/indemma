"""Durable mapedit intake: identity, full context, atomic retry and bounded import.

Exercises tools/mapedit_inbox.py (the ticket writer behind tools/finds.py) with tiny synthetic inputs, never live requests.
"""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import mapedit_inbox as inbox
import task_index


def request(number=1):
    return {"schema_version": 1, "request_id": f"{number:032x}",
            "created_at": "2026-10-12T12:34:56Z",
            "description": 'Move  this room closer; keep "the door".\nMake a miniature?',
            "map": {"source": "fixture.xml", "name": "fixture.xml", "sha256": "a" * 64},
            "rooms": [{"key": "mume:101", "map_id": "1", "name": "Room 1",
                       "mmapper_cell": [1, 0, 0],
                       "authored": {"frame": "village", "centre": [1.25, 2.5], "storey": 0, "size": [2, 2]},
                       "display": {"frame": "world", "position": [10.5, 0, 12.5]}}],
            "context": {"selection": "viewed", "viewed_room": "1", "current_room": "2",
                        "selected_space": "village", "overlay_path": "fixture-overlay.json"}}


class Intake(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def test_paths_are_the_projects_never_a_machines(self):
        self.assertEqual(inbox.repo_path("/srv/someone/indemma/data/overlays/fixture-overlay.json"), "data/overlays/fixture-overlay.json")
        self.assertEqual(inbox.repo_path("res://data/overlays/x.json"), "data/overlays/x.json")
        self.assertEqual(inbox.repo_path("user://overlay.json"), "user://overlay.json")
        self.assertEqual(inbox.repo_path("/tmp/elsewhere/mine.json"), "mine.json")

    def test_preview_leaves_no_tickets_indexes_or_lock(self):
        planned = inbox.import_requests(self.root, [request()])
        self.assertEqual(planned, [(request()["request_id"], "MAPEDIT.1")])
        self.assertEqual(list(self.root.iterdir()), [])

    def test_import_preserves_context_and_is_idempotent(self):
        value = request()
        imported = inbox.import_requests(self.root, [value], write=True)
        self.assertEqual(imported[0][1], "MAPEDIT.1")
        row = task_index.load(self.root)[0]
        ticket = (self.root / row["path"]).read_text()
        self.assertEqual(json.loads(ticket.split("```json\n")[1].split("\n```", 1)[0]), value)
        self.assertEqual(row["request_id"], value["request_id"])
        self.assertEqual(row["status"], "open")
        before = ticket
        self.assertEqual(inbox.import_requests(self.root, [value], write=True), [])
        self.assertEqual((self.root / row["path"]).read_text(), before)
        rows = task_index.load(self.root)
        for path, expected in {**task_index.indexes(rows), **task_index.local_indexes(rows)}.items():
            self.assertEqual((self.root / path).read_text(), expected)
        self.assertFalse((self.root / "docs/tasks/backlog/index.json").exists())

    def test_number_follows_existing_records_and_duplicates_only_import_once(self):
        path = self.root / "docs/tasks/backlog/mapedits/MAPEDIT.28.md"
        inbox.atomic_write(path, inbox.markdown(request(28), "MAPEDIT.28"), exclusive=True)
        result = inbox.import_requests(self.root, [request(), request(), request(2)], write=True)
        self.assertEqual([pair[1] for pair in result], ["MAPEDIT.29", "MAPEDIT.30"])

    def test_a_fresh_request_on_a_room_in_flight_follows_its_ticket(self):
        # FIX.791 step 6: the new ticket names the older one (`follows:`), the older closes as superseded, never as done
        path = self.root / "docs/tasks/backlog/mapedits/MAPEDIT.28.md"
        inbox.atomic_write(path, inbox.markdown(request(28), "MAPEDIT.28"), exclusive=True)
        other = request(27)
        other["context"] = {**other["context"], "viewed_room": "9"}
        inbox.atomic_write(path.with_name("MAPEDIT.27.md"), inbox.markdown(other, "MAPEDIT.27"), exclusive=True)
        for ident in ("MAPEDIT.28", "MAPEDIT.27"):
            row = next(r for r in task_index.load(self.root) if r["id"] == ident)
            file = self.root / row["path"]
            file.write_text(file.read_text().replace("<Refine the request into observable outcomes before work.>", "Door remains usable"))
            for key, value in (("topic_plan", "self"), ("fast_check", "Door check"), ("deep_check", "Walk the exit")):
                task_index.set_field(self.root, row, key, value)
            with mock.patch.dict("os.environ", {"INDEMMA_SESSION_ID": "builder"}):
                task_index.set_stage(self.root, next(r for r in task_index.load(self.root) if r["id"] == ident), "fixing")
        result = inbox.import_requests(self.root, [request(2)], write=True)   # room 1 again
        self.assertEqual(result[0][1], "MAPEDIT.29")
        rows = {r["id"]: r for r in task_index.load(self.root)}
        self.assertEqual(rows["MAPEDIT.29"]["follows"], "MAPEDIT.28")
        self.assertEqual((rows["MAPEDIT.28"]["status"], rows["MAPEDIT.28"]["superseded_by"]), ("superseded", "MAPEDIT.29"))
        self.assertNotIn("stage", rows["MAPEDIT.28"])
        self.assertEqual((rows["MAPEDIT.27"]["status"], rows["MAPEDIT.27"]["stage"]), ("open", "fixing"))   # another room

    def test_a_request_on_a_room_with_no_ticket_in_flight_follows_nothing(self):
        path = self.root / "docs/tasks/backlog/mapedits/MAPEDIT.28.md"
        inbox.atomic_write(path, inbox.markdown(request(28), "MAPEDIT.28"), exclusive=True)   # open, no stage
        inbox.import_requests(self.root, [request(2)], write=True)
        rows = {r["id"]: r for r in task_index.load(self.root)}
        self.assertNotIn("follows", rows["MAPEDIT.29"])
        self.assertEqual(rows["MAPEDIT.28"]["status"], "open")

    def test_invalid_batch_does_not_partially_import(self):
        bad = request(2)
        bad["schema_version"] = True
        with self.assertRaises(ValueError):
            inbox.import_requests(self.root, [request(), bad], write=True)
        self.assertFalse((self.root / "docs").exists())
        changed = request()
        changed["description"] = "different"
        with self.assertRaisesRegex(ValueError, "conflicting copies"):
            inbox.import_requests(self.root, [request(), changed], write=True)
        self.assertFalse((self.root / "docs").exists())

    def test_invalid_requests_are_refused(self):
        for field, value in [("description", " "), ("description", "x" * 4097),
                             ("created_at", "2026-10-12"), ("rooms", []),
                             ("map", {"source": "f", "name": "f", "sha256": "invalid"})]:
            with self.subTest(field=field, value=str(value)[:30]):
                bad = request()
                bad[field] = value
                with self.assertRaises(ValueError):
                    inbox.validate(bad)

    def test_incomplete_and_nonfinite_geometry_is_rejected(self):
        for field, value in [("position", [1, float("nan"), 3]), ("position", [1, 2]), ("frame", None)]:
            with self.subTest(field=field):
                bad = request()
                bad["rooms"][0]["display"][field] = value
                with self.assertRaises(ValueError):
                    inbox.validate(bad)
        bad = request()
        bad["rooms"][0]["mmapper_cell"] = [1, True, 3]
        with self.assertRaises(ValueError):
            inbox.validate(bad)
        bad = request()
        del bad["context"]["overlay_path"]
        with self.assertRaises(ValueError):
            inbox.validate(bad)

    def test_index_failure_can_retry_without_duplicate_or_request_loss(self):
        real_write = inbox.atomic_write
        def fail_index(path, text, **kwargs):
            if path.name == "TODO.md":
                raise OSError("interrupted index")
            real_write(path, text, **kwargs)
        with mock.patch.object(inbox, "atomic_write", side_effect=fail_index):
            with self.assertRaisesRegex(OSError, "interrupted index"):
                inbox.import_requests(self.root, [request()], write=True)
        self.assertEqual(len(task_index.load(self.root)), 1)
        self.assertEqual(inbox.import_requests(self.root, [request()], write=True), [])
        self.assertTrue((self.root / "TODO.md").exists())

    def test_atomic_exclusive_write_never_replaces_ticket(self):
        path = self.root / "ticket.md"
        inbox.atomic_write(path, "original", exclusive=True)
        with self.assertRaises(FileExistsError):
            inbox.atomic_write(path, "replacement", exclusive=True)
        self.assertEqual(path.read_text(), "original")
        self.assertFalse(list(self.root.glob(".mapedit-*")))


if __name__ == "__main__":
    unittest.main()
