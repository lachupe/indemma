import json
import os
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import request_cameras as cameras
import task_index
import verification_routes as routes
import verify_tickets

from tests.test_accept import write_record
from tests.test_closing_rule import Ground

ONE, TWO, BARE = "a" * 32, "b" * 32, "c" * 32


def request(room="11", x=1.0, camera=True):
    picture = {"camera": {"position": [x, 2, 3], "heading_degrees": 45, "looking_down_degrees": 30}} if camera else {}
    return {"context": {"viewed_room": room}, "picture": picture, "description": "The door flickers"}


def block(asked):
    return "\n```json\n" + json.dumps(asked) + "\n```\n"


class RequestCameras(Ground):
    def setUp(self):
        super().setUp()
        self.finds = Path(os.environ["MUME_STORAGE"]).parent / "finds"
        self.enterContext(mock.patch.object(cameras, "finds_dir", return_value=self.finds))

    def keep(self, **requests):
        self.finds.mkdir(exist_ok=True)
        (self.finds / "one.jsonl").write_text("".join(json.dumps({"id": i, "kind": "request", "payload": p}) + "\n"
                                                      for i, p in requests.items()) + "half a li")

    def ready(self, ident="FIX.1", extra="", title="", **fields):
        write_record(self.root, ident, "fix", body=f"## Acceptance\n\n- The door opens.\n{extra}")
        path = self.root / self.get(ident)["path"]
        if title:
            path.write_text(path.read_text().replace(f"Title of {ident}", title))
        for field, value in fields.items():
            task_index.set_field(self.root, self.get(ident), field, value)
        self.work(ident)
        self.review(ident)
        return self.move(ident)

    def test_a_camera_in_each_place_waits_for_its_picture_at_landing_and_after(self):
        self.keep(**{ONE: request(), TWO: request("12")})
        write_record(self.root, "MAPEDIT.5", "mapedit", body=block(request("13")))
        write_record(self.root, "FIX.6", "fix")
        task_index.set_field(self.root, self.get("FIX.6"), "requests", [TWO])
        for number, (extra, fields, room) in enumerate(((block(request("10")), {}, "10"), ("", {"requests": [ONE]}, "11"),
                                                        ("", {"request_id": ONE}, "11"), ("", {"requests": ["MAPEDIT.5"]}, "13"),
                                                        ("", {"requests": ["FIX.6"]}, "12")), 11):
            with self.subTest(fields):
                ident = f"FIX.{number}"
                row = self.ready(ident, extra, **fields)
                self.assertEqual((row["status"], row["stage"]), ("needs-verification", "shots"))
                stored = cameras.request_cameras(self.root, row, (self.root / row["path"]).read_text())
                self.assertEqual(([c.room for c in stored.cameras], stored.unclear), ([room], []))
                self.assertEqual(self.gaps(ident), [routes.PICTURES])
                self.refused(ident)
                task_index.set_field(self.root, row, "visual_proof", {"landed": row["landed"], "pictures": ["a.png"],
                                                                      "cameras": [stored.cameras[0].key]})
                task_index.set_status(self.root, self.get(ident), "done")

    def test_a_request_without_a_camera_asks_for_no_picture(self):
        self.keep(**{BARE: request(camera=False)})
        self.assertEqual(self.ready("FIX.1", requests=[BARE])["status"], "done")
        self.assertEqual(self.ready("FIX.2", f"\nSeen in request {BARE}.\n")["status"], "done")

    def test_a_find_that_cannot_be_read_is_unknown_and_blocks(self):
        for number, prepare in enumerate((lambda: None, lambda: self.keep(**{TWO: request()})), 1):
            prepare()
            for ident, fields, extra in ((f"FIX.{number}1", {"requests": [ONE]}, ""), (f"FIX.{number}2", {}, f"\nFrom request {ONE}.\n")):
                with self.subTest(ident):
                    row = self.ready(ident, extra, **fields)
                    self.assertEqual((row["status"], row["stage"]), ("needs-verification", "live"))
                    self.assertIn("camera un", row["stage_note"])
                    self.assertEqual(len(self.gaps(ident)), 1)
                    self.refused(ident)

    def test_a_filed_ticket_answers_for_its_request_where_the_finds_cannot_be_read(self):
        write_record(self.root, "MAPEDIT.5", "mapedit", body=block(request("13")))
        task_index.set_field(self.root, self.get("MAPEDIT.5"), "request_id", ONE)
        self.assertEqual(self.ready(requests=[ONE])["stage"], "shots")

    def test_a_request_only_named_in_the_text_is_unclear_until_somebody_says_whose_it_is(self):
        self.keep(**{ONE: request()})
        write_record(self.root, "MAPEDIT.5", "mapedit", body=block(request("13")))
        for number, (extra, title) in enumerate(((f"\nThe class: request {ONE}.\n", ""), (f"\nThe class (Kizdin, request {ONE[:8]}).\n", ""),
                                                 (f"\n<keep>/finds/request-pictures/{ONE}.webp\n", ""),
                                                 ("\n<keep>/finds/request-pictures/MAPEDIT.5.webp\n", ""),
                                                 ("\n## Goal and scope\n\nRequest: MAPEDIT.5, the user\nOutcome: x\n", ""),
                                                 ("", "The sea (MAPEDIT.5)")), 11):
            with self.subTest(extra or title):
                ident = f"FIX.{number}"
                row = self.ready(ident, extra, title)
                self.assertEqual(row["stage"], "live")
                gap, = self.gaps(ident)
                self.assertIn("camera unclear", gap)
                self.refused(ident)
                task_index.set_field(self.root, row, "requests", [])
                task_index.set_status(self.root, self.get(ident), "done")
        self.assertEqual(self.ready("FIX.30", "\nSee MAPEDIT.5 for the same wall.\n")["status"], "done")
        self.assertIn("camera unclear", self.gaps_of("FIX.31", "\n<keep>/finds/request-pictures/FIX.31.webp\n"))

    def gaps_of(self, ident, extra):
        self.ready(ident, extra)
        return " ".join(self.gaps(ident))

    def test_two_cameras_need_two_pictures_and_the_capture_takes_both(self):
        self.keep(**{ONE: request(), TWO: request(x=9.0)})
        row = self.ready(requests=[ONE, TWO, ONE])
        task_index.set_field(self.root, row, "verification", {"scenario": "The door opens"})
        out = self.root.parent / "out"
        index = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        views = (out / "views.txt").read_text()
        self.assertIn(":11:pose:1:2:3:45:30", views)
        self.assertIn(":11:pose:9:2:3:45:30", views)
        asked = index["tickets"][0]["cameras"]
        self.assertEqual(len({name for c in asked for name in c["pictures"]}), 2)
        for covered, left in (([], 1), ([asked[0]["key"]], 1), ([c["key"] for c in asked], 0)):
            task_index.set_field(self.root, row, "visual_proof", {"landed": row["landed"], "pictures": ["a.png"], "cameras": covered})
            self.assertEqual(self.gaps().count(routes.PICTURES), left)

    def test_a_pass_covers_only_the_cameras_that_were_drawn(self):
        self.keep(**{ONE: request(), TWO: request("12", 9.0)})
        row = self.ready(requests=[ONE, TWO])
        out = self.root.parent / "out"
        index = verify_tickets.plan_capture(["FIX.1"], None, out, self.root)
        index["head"] = row["landed"].split()[0]
        (out / "index.json").write_text(json.dumps(index))
        second = index["tickets"][0]["cameras"][1]["pictures"][0]
        for name in index["tickets"][0]["pictures"]:
            if name != second:
                (out / name).write_bytes(b"x" * verify_tickets.BLANK_BYTES)
        verdicts = out / "verdicts.json"
        verdicts.write_text(json.dumps({"FIX.1": {"verdict": "pass", "reason": "yes"}}))
        with mock.patch("finds.after_dir", return_value=self.root.parent / "kept"):
            verify_tickets.apply_verdicts(verdicts, self.root)
            self.assertEqual(self.get()["stage"], "shots")
            (out / second).write_bytes(b"x" * verify_tickets.BLANK_BYTES)
            verify_tickets.apply_verdicts(verdicts, self.root)
        self.assertEqual(self.get()["status"], "done")

    def test_a_proof_from_before_covers_the_records_own_camera_only(self):
        self.keep(**{ONE: request()})
        own, linked = self.ready("FIX.1", block(request("10"))), self.ready("FIX.2", requests=[ONE])
        for row in (own, linked):
            task_index.set_field(self.root, row, "visual_proof", {"landed": row["landed"], "pictures": ["a.png"]})
        self.assertEqual((self.gaps("FIX.1"), self.gaps("FIX.2")), ([], [routes.PICTURES]))

    def test_the_link_names_a_request_or_a_ticket_that_exists(self):
        self.ready()
        rows = task_index.load(self.root)
        self.assertEqual(task_index.own_requests([f"{ONE}, FIX.1", ONE], rows), [ONE, "FIX.1"])
        self.assertEqual(task_index.own_requests(["none"], rows), [])
        for wrong in ("FIX.99", ONE[:8], "none " + ONE):
            with self.subTest(wrong), self.assertRaises(ValueError):
                task_index.own_requests([wrong], rows)


if __name__ == "__main__":
    unittest.main()
