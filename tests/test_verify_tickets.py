"""The screenshot check of landed tickets: tools/land_stages.py's choice, tools/verify_tickets.py's capture plan, judge brief
and `apply` of verdicts (pass -> user, fail -> fixing with the reason, twice, refusals). No Godot, no ssh.

    python3 -m unittest tests/test_verify_tickets.py
"""
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import land_stages  # noqa: E402
import task_index  # noqa: E402
import verify_tickets  # noqa: E402
import accept  # noqa: E402

accept._MAP_NAMES = {}   # no map read in the tests: a room number is not checked against it
from test_accept import write_record  # noqa: E402

REQUEST = {"context": {"current_room": "11", "viewed_room": "117141"},
           "description": "the tower should be smaller and sit more to the north, east wall missing",
           "rooms": [{"map_id": "117141", "name": "Black Tower"}]}


class Records(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.root = Path(self.dir.name)
        block = "## Request\n\n```json\n" + json.dumps(REQUEST, indent=2) + "\n```\n\n## Outcome 2026-11-14\n\nTower smaller.\n"
        write_record(self.root, "MAPEDIT.1", "mapedit", status="needs-verification", stage="shots", body=block)
        write_record(self.root, "FIX.2", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nAfter FIX.497 the pool 14538 Rivulet near the Sirannon is deep; 1736 points.\n")
        write_record(self.root, "FIX.3", "fix", status="done", stage="shots")
        self.out = self.root / "shots"

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)


class LandStagesTest(unittest.TestCase):
    def test_named_or_branch_carried_and_fixed_or_in_a_landing_stage(self):
        rows = [{"id": "FIX.1", "status": "needs-verification"},                       # named, fixed: moves
                {"id": "FIX.2", "status": "open"},                                     # named, open, no stage: stays
                {"id": "FIX.3", "status": "open", "stage": "package", "branch": "fix/three@abcdef1"},  # merged branch
                {"id": "FIX.4", "status": "needs-verification", "branch": "fix/four@1234567"},   # its sha landed
                {"id": "FIX.5", "status": "done"},                                     # named but done: stays
                {"id": "FIX.6", "status": "needs-verification", "branch": "fix/six@7654321"}]    # not landed: stays
        chosen = land_stages.landed(rows, {"FIX.1", "FIX.2", "FIX.5"}, {"fix/three"}, {"1234567890abcdef"})
        self.assertEqual([r["id"] for r in chosen], ["FIX.1", "FIX.3", "FIX.4"])

    def test_a_landing_never_moves_a_record_backwards(self):
        # FIX.585: a docs landing named FEAT.294-296 (stage user) and FIX.553 (user) and took them back to shots.
        rows = [{"id": "FIX.1", "status": "needs-verification", "stage": "user"},     # on the user's page: stays
                {"id": "FIX.2", "status": "needs-verification", "stage": "live"},     # past shots: stays
                {"id": "FIX.3", "status": "needs-verification", "stage": "shots"},    # already there: stays
                {"id": "FIX.4", "status": "needs-verification", "stage": "fixing"},   # before shots: moves
                {"id": "FIX.5", "status": "open", "stage": "baking"}]                 # landing stage: moves
        ids = {"FIX.1", "FIX.2", "FIX.3", "FIX.4", "FIX.5"}
        self.assertEqual([r["id"] for r in land_stages.landed(rows, ids, set(), set())], ["FIX.4", "FIX.5"])
        self.assertEqual([r["id"] for r in land_stages.landed(rows, ids, set(), set(), "user")], ["FIX.2", "FIX.3", "FIX.4", "FIX.5"])

    def test_ids_are_whole_ids_only(self):
        self.assertEqual(land_stages.IDS.findall("MAPEDIT.712-725 and FIX.509, not XFIX.1 or a.FIX.2"),
                         ["MAPEDIT.712", "FIX.509"])


class PlanTest(Records):
    def test_set_up_lines_around_a_tickets_views_and_undone_after(self):
        write_record(self.root, "FIX.4", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nThe innkeeper stands on the board at night.\n\nCapture room: 3926\n")
        write_record(self.root, "FEAT.5", "feature", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nA banner.\n\nCapture set-up: #hud show; #open program\nCapture set-up: #hud show; #open menu\nCapture rooms: 4951\n")
        index = verify_tickets.plan_capture(["FIX.4", "FEAT.5"], None, self.out, self.root)
        fix, feat = index["tickets"]
        self.assertEqual(fix["rooms"], ["3926"])
        self.assertEqual(fix["setup"], ["#mobs theory", "#hour 22"])          # from the words: innkeeper, night
        self.assertEqual(feat["setup"], ["#hud show", "#open program", "#hud show", "#open menu"])   # the record's own lines win
        views = (self.out / "views.txt").read_text().splitlines()
        first = views.index("@mobs theory")
        self.assertEqual(views[first + 1], "@hour 22")
        self.assertTrue(views[first + 2].startswith("FIX_4__3926-"))
        last = max(i for i, v in enumerate(views) if v.startswith("FIX_4__"))
        self.assertEqual(views[last + 1:last + 3], ["@mobs off", "@hour 12.5"])
        self.assertEqual(views[last + 3:last + 5], ["@hud show", "@open program"])
        self.assertTrue(views[last + 5].startswith("FEAT_5__4951-s1-play-"))    # two set-ups: two passes, numbered
        self.assertIn("@open menu", views)
        self.assertTrue(any(v.startswith("FEAT_5__4951-s2-close:") for v in views))
        self.assertIn("FEAT.5/4951-s2-close.png", feat["pictures"])
        self.assertEqual(views[-2:], ["@hud hide", "@close all"])
        self.assertEqual(views[0], "warmup:3926:orbit:0:1.1:120")
        self.assertIn("Set up for the pictures: #mobs theory, #hour 22", (self.out / "FIX.4/ticket.md").read_text())

    def test_rooms_words_sides_and_views(self):
        index = verify_tickets.plan_capture(["MAPEDIT.1", "FIX.2"], None, self.out, self.root)
        mapedit, fix = index["tickets"]
        self.assertEqual(mapedit["rooms"], ["117141", "11"])   # the viewed room first, then where the user stood
        self.assertEqual(mapedit["sides"], ["north", "east"])
        self.assertIn("Tower smaller.", mapedit["outcome"])
        self.assertEqual(fix["rooms"], ["14538"])          # from its prose; not 497 of FIX.497, not 1736 points
        self.assertEqual(fix["sides"], [])
        views = (self.out / "views.txt").read_text().splitlines()
        self.assertIn("MAPEDIT_1__117141-play-north:117141:orbit:0:0.7:46", views)
        self.assertIn("MAPEDIT_1__117141-side-east:117141:side:east", views)
        self.assertIn("FIX_2__14538-play-south:14538:orbit:180:0.7:46", views)
        self.assertTrue(any(v.startswith("MAPEDIT_1__117141-overview:") for v in views))
        self.assertTrue(any(v.startswith("MAPEDIT_1__117141-close:") for v in views))
        self.assertEqual(views[0], "warmup:117141:orbit:0:1.1:120")   # the run's black first picture is thrown away
        self.assertEqual(index["views"], len(views) - 1)
        ticket = (self.out / "MAPEDIT.1/ticket.md").read_text()
        self.assertIn("> the tower should be smaller", ticket)
        self.assertIn("MAPEDIT.1/117141-close.png", ticket)

    def test_stage_picks_active_tickets_and_unknown_ids_are_refused(self):
        index = verify_tickets.plan_capture([], "shots", self.out, self.root)
        self.assertEqual(sorted(t["id"] for t in index["tickets"]), ["FIX.2", "MAPEDIT.1"])   # done FIX.3 left out
        with self.assertRaises(ValueError):
            verify_tickets.plan_capture(["FIX.99"], None, self.out, self.root)

    def test_pictures_are_sorted_into_ticket_folders_and_judged(self):
        verify_tickets.plan_capture(["MAPEDIT.1"], None, self.out, self.root)
        raw = self.out / "raw"
        raw.mkdir()
        (raw / "MAPEDIT_1__117141-close.png").write_bytes(b"p" * verify_tickets.BLANK_BYTES)
        (raw / "MAPEDIT_1__117141-overview.png").write_bytes(b"black")     # blank: counts as missing
        (raw / "warmup.png").write_bytes(b"p")
        missing = verify_tickets.sort_pictures(self.out, raw)
        self.assertTrue((self.out / "MAPEDIT.1/117141-close.png").exists())
        self.assertNotIn("MAPEDIT.1/117141-close.png", missing)
        self.assertIn("MAPEDIT.1/117141-overview.png", missing)
        brief = verify_tickets.judge(self.out)
        self.assertIn(str(self.out / "MAPEDIT.1/117141-close.png"), brief)
        self.assertIn("Pass only if the room now matches the user's words", brief)
        self.assertIn("Missing or blank pictures", brief)
        self.assertNotIn(str(self.out / "MAPEDIT.1/117141-overview.png") + "\n", brief)
        self.assertIn("verdicts.json", brief)


class ApplyTest(Records):
    def verdicts(self, data):
        verify_tickets.plan_capture(["MAPEDIT.1", "FIX.2"], None, self.out, self.root)
        path = self.out / "verdicts.json"
        path.write_text(json.dumps(data))
        return path

    def test_pass_fail_and_twice(self):
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "tower at the north side"},
                              "FIX.2": {"verdict": "fail", "reason": "the pool is still deep\nsecond line",
                                        "look_at": "14538, the south bank"}})
        changes = verify_tickets.apply_verdicts(file, self.root, day="2026-11-14")
        self.assertTrue(changes)
        passed, failed = self.record("MAPEDIT.1"), self.record("FIX.2")
        self.assertEqual((passed["status"], passed["stage"]), ("needs-verification", "user"))
        self.assertIn("verified by shots 2026-11-14", passed["stage_note"])
        self.assertEqual((failed["status"], failed["stage"]), ("open", "fixing"))
        text = (self.root / failed["path"]).read_text()
        self.assertIn("## Verification 2026-11-14: failed", text)
        self.assertIn("> the pool is still deep\n> second line", text)
        self.assertIn("Look at: 14538, the south bank", text)
        self.assertIn("FIX.2/14538-close.png", text)
        self.assertEqual(task_index.problems(task_index.load(self.root), self.root), [])
        self.assertEqual(verify_tickets.apply_verdicts(file, self.root, day="2026-11-14"), [])
        self.assertEqual((self.root / failed["path"]).read_text().count("## Verification"), 1)

    def test_pictures_under_storage_are_written_without_the_machine_path(self):
        from unittest import mock
        with mock.patch.dict("os.environ", {"MUME_STORAGE": str(self.root)}):
            self.assertEqual(verify_tickets.storage_path(self.root / "shots/FIX.2/a.png"), "<storage>/shots/FIX.2/a.png")

    def test_unknown_id_or_verdict_refuses_the_whole_file(self):
        for data in ({"MAPEDIT.1": {"verdict": "pass"}, "FIX.99": {"verdict": "pass"}},
                     {"MAPEDIT.1": {"verdict": "pass"}, "FIX.2": {"verdict": "maybe"}}):
            with self.assertRaises(ValueError):
                verify_tickets.apply_verdicts(self.verdicts(data), self.root)
            self.assertEqual(self.record("MAPEDIT.1")["stage"], "shots")


class RoomPickerTest(unittest.TestCase):
    """FIX.683: a file:line number ("world_terrain.gdshader:646") is never a room, in the title picker or the prose one."""

    def test_a_file_line_number_is_no_room(self):
        text = "# FIX.1 \u2014 shader fails at world_terrain.gdshader:646 near room 8186\n\nbody\n"
        self.assertEqual(verify_tickets.rooms_of(text), ["8186"])
        prose = "The land shader (world_terrain.gdshader:646:12) fails; seen in room 14538 Rivulet."
        self.assertEqual(accept.rooms_in_text(prose), ["14538"])

    def test_a_verification_note_does_not_choose_the_rooms(self):
        text = ("# FIX.1 \u2014 shader fails at world_terrain.gdshader:646\n\n## Goal and scope\n\nSeen in room 14538 Rivulet.\n\n"
                "## Verification 2026-11-28: failed\n\n> The pictures show room 646, not the land.\n")
        row = {"id": "FIX.1", "kind": "fix", "title": "shader fails at world_terrain.gdshader:646", "status": "open", "path": "x"}
        self.assertEqual(verify_tickets.ticket_brief(row, text)["rooms"], ["14538"])


if __name__ == "__main__":
    unittest.main()
