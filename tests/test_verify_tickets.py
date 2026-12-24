"""The screenshot check of landed tickets: tools/land_stages.py's choice, tools/verify_tickets.py's capture plan, judge brief
and `apply` of verdicts (pass -> user, fail -> open backlog with the reason, twice, refusals). No Godot, no ssh.

    python3 -m unittest tests/test_verify_tickets.py
"""
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import land_stages  # noqa: E402
import request_cameras  # noqa: E402
import task_index  # noqa: E402
import verify_tickets  # noqa: E402
import accept  # noqa: E402

accept.map_names = dict
from test_accept import approve, write_record  # noqa: E402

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
        write_record(self.root, "FIX.3", "fix", status="done")
        self.out = self.root / "shots"
        from unittest import mock
        storage = mock.patch.dict("os.environ", {"MUME_STORAGE": str(self.root / "storage")})   # no real room-changes/
        storage.start()
        self.addCleanup(storage.stop)
        import finds  # a pass keeps its pictures under keep/: here a scratch folder, never the machine's keep/
        kept = mock.patch.object(finds, "after_dir", lambda: self.root / "keep/finds/after-pictures")
        kept.start()
        self.addCleanup(kept.stop)

    def record(self, ident):
        return next(r for r in task_index.load(self.root) if r["id"] == ident)


class LandStagesTest(unittest.TestCase):
    def test_active_records_a_trailer_names(self):
        rows = [{"id": "FIX.1", "status": "needs-verification"},   # named: moves
                {"id": "FIX.2", "status": "open"},                 # named, open: moves (becomes needs-verification)
                {"id": "FIX.5", "status": "done"},                 # named but done: stays
                {"id": "FIX.6", "status": "needs-verification"}]   # not named: stays
        chosen = land_stages.landed(rows, {"FIX.1": "a" * 40, "FIX.2": "b" * 40, "FIX.5": "c" * 40})
        self.assertEqual([r["id"] for r in chosen], ["FIX.1", "FIX.2"])

    def test_a_landing_never_moves_a_record_backwards(self):
        # FIX.585: a landing that names a ticket at stage user or live does not take it back to shots.
        self.assertFalse(land_stages.before("user", "shots"))
        self.assertFalse(land_stages.before("live", "shots"))
        self.assertFalse(land_stages.before("shots", "shots"))
        self.assertTrue(land_stages.before("fixing", "shots"))
        self.assertTrue(land_stages.before("", "shots"))

    def test_landings_come_from_the_landed_field_only(self):
        # FIX.791: the old landings() read commit messages, so the commit that filed a ticket "landed" it.
        rows = [{"id": "FIX.1", "landed": "abc1234def56 2026-12-02"}, {"id": "FIX.2"}, {"id": "FIX.3", "landed": "x y"}]
        self.assertEqual(verify_tickets.landings(rows), {"FIX.1": {"last": "abc1234def56", "last_day": "2026-12-02"}})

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
        self.assertEqual(views[:2], ["@hour 12.5", "warmup:3926:orbit:0:1.1:120"])
        self.assertIn("Set up for the pictures: #mobs theory, #hour 22", (self.out / "FIX.4/ticket.md").read_text())

    def test_a_discovery_set_up_draws_the_tickets_views_and_is_turned_off_after(self):
        write_record(self.root, "FIX.6", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nA door.\n\nCapture set-up: #discovery found\nCapture set-up: #discovery unfound\nCapture rooms: 10991\n")
        index = verify_tickets.plan_capture(["FIX.6"], None, self.out, self.root)
        self.assertEqual(index["tickets"][0]["setup"], ["#discovery found", "#discovery unfound"])
        views = (self.out / "views.txt").read_text().splitlines()
        found, unfound = views.index("@discovery found"), views.index("@discovery unfound")
        self.assertTrue(views[found + 1].startswith("FIX_6__10991-s1-"))
        self.assertTrue(views[unfound + 1].startswith("FIX_6__10991-s2-"))
        last = max(i for i, v in enumerate(views) if v.startswith("FIX_6__"))
        self.assertEqual(views[last + 1], "@discovery off")

    def test_the_players_recorded_camera_is_the_first_view_of_the_viewed_room(self):
        camera = {"position": [3481.07, 14.26, 1200.4], "heading_degrees": 0, "looking_down_degrees": 45.8, "fov_degrees": 40}
        write_record(self.root, "MAPEDIT.9", "mapedit", status="needs-verification", stage="shots", body="```json\n" + json.dumps(
            {"context": {"viewed_room": "117079"}, "picture": {"camera": camera}}) + "\n```\n")
        index = verify_tickets.plan_capture(["MAPEDIT.9"], None, self.out, self.root)
        self.assertEqual(index["tickets"][0]["pictures"][0], "MAPEDIT.9/117079-player.png")
        self.assertIn("MAPEDIT_9__117079-player:117079:pose:3481.07:14.26:1200.4:0:45.8", (self.out / "views.txt").read_text())
        for broken in (None, {}, {"position": [1, 2], "heading_degrees": 0, "looking_down_degrees": 1},
                       {"position": [1, 2, 3], "heading_degrees": "x", "looking_down_degrees": 1}):
            self.assertEqual(request_cameras.player_pose(broken), "")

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
        self.assertEqual(views[:2], ["@hour 12.5", "warmup:117141:orbit:0:1.1:120"])
        self.assertEqual(index["views"], len(views) - 2)
        ticket = (self.out / "MAPEDIT.1/ticket.md").read_text()
        self.assertIn("> the tower should be smaller", ticket)
        self.assertIn("MAPEDIT.1/117141-close.png", ticket)

    def test_a_count_in_the_title_is_no_room(self):
        # FIX.833: "(649 exits with none of their own)" planned pictures of room 649; a title's number needs a room context
        self.assertEqual(verify_tickets.rooms_of("# FIX.9 — One way records (649 exits with none of their own)\n"), [])
        self.assertEqual(verify_tickets.rooms_of("# FIX.9 — test_x takes ~200 s; 266 lines held\n"), [])
        self.assertEqual(verify_tickets.rooms_of("# FIX.9 — The pool in room 649 is deep\n"), ["649"])
        self.assertEqual(verify_tickets.rooms_of("# FIX.9 — 5245 south: a level step\n"), ["5245"])
        names = {n: "Place" for n in ("5060", "1200", "1893", "1740", "105752", "105754", "8995", "8746", "8747", "105603", "14677")}
        for title in ("PERF.9 — Idle at 50-60 % of an RTX 5060 Ti", "never taken up within 1200 frames",
                      "the door's seat (475 of 1893 leaf ways)", "rebuilds the index of all 1740 shipped rules"):
            self.assertEqual(verify_tickets.rooms_of(f"# FIX.9 — {title}\n", names), [])
        for title, rooms in (("Log jam (105752, 105754)", ["105752", "105754"]), ("8995 east: a step", ["8995"]),
                             ("from 8746 east to 8747", ["8746", "8747"]), ("Natural Staircase 105603", ["105603"]),
                             ("14677 A Small Knoll", ["14677"]), ("A goblin in 8995 stands there", ["8995"])):
            self.assertEqual(verify_tickets.rooms_of(f"# FIX.9 — {title}\n", names), rooms)
        names.update({n: "Place" for n in ("5110", "5109", "5111")})
        for title, rooms in (("Bridges (5110,5109)", ["5110", "5109"]), ("5110,5109,5111 drawn twice", ["5110", "5109", "5111"]),
                             ("(5110,5109,3762)", []), ("worst at 3762,1191", []), ("1,191 cut quads", []),
                             ("N 5110: a step", ["5110"]), ("NE 5110 stands open", ["5110"]), ("SW of 5110", ["5110"]),
                             ("MUME 5110 is drawn", ["5110"]), ("UP 5110 reaches", ["5110"]), ("an RTX 5110 Ti", []),
                             ("within 1200 frames", []), ("about 5110 and over 5109", ["5110", "5109"]),
                             ("some 5110 rooms", ["5110"]), ("2313 > 5110 items", []), ("5110 -> 5111", ["5110", "5111"]),
                             ("5110 => 5111", ["5110", "5111"]), ("5110\u21925111", ["5110", "5111"]), ("a drop > 5111", []),
                             ("a drop >= 5111", []), ("ROOM 5110 is drawn", ["5110"]), ("after 5110 frames", []),
                             ("takes 5110 ms", []), ("uses 5110 MB", []), ("at 5110 px", []), ("5110 % of it", []),
                             ("5110 rooms east", ["5110"]), ("5110 s: a step", [])):
            self.assertEqual(verify_tickets.rooms_of(f"# FIX.9 — {title}\n", names), rooms)
        path = write_record(self.root, "FIX.7", "fix", status="needs-verification", stage="shots",
                            body="## Goal and scope\n\nEvery exit, 649 exits in all.\n\nCapture rooms: 1234 5678\n")
        path.write_text(path.read_text().replace("Title of FIX.7", "One way records (649 exits with none of their own)"))
        brief = verify_tickets.plan_capture(["FIX.7"], None, self.out, self.root)["tickets"][0]
        self.assertEqual(brief["rooms"], ["1234", "5678"])   # the record's Capture rooms line

    def test_the_kept_request_picture_is_in_the_brief(self):
        # FIX.791 step 5: the verifier sets the room after the fix beside the player's picture of it before.
        from unittest import mock
        keep = self.root / "keep"
        (keep / "finds/request-pictures").mkdir(parents=True)
        (keep / "finds/request-pictures/MAPEDIT.1.webp").write_bytes(b"RIFF....WEBP")
        path = self.root / self.record("MAPEDIT.1")["path"]
        path.write_text(path.read_text() + "\n## Request picture\n\n<keep>/finds/request-pictures/MAPEDIT.1.webp (the "
                        "player's view when asking)\n")
        with mock.patch.dict("os.environ", {"MUME_KEEP": str(keep)}):
            from bake.shared import paths
            with mock.patch.object(paths, "keep", lambda: str(keep)):
                verify_tickets.plan_capture(["MAPEDIT.1", "FIX.2"], None, self.out, self.root)
        brief = verify_tickets.judge(self.out)
        self.assertIn("The player's picture when asking (the room BEFORE the fix", brief)
        self.assertIn(str(keep / "finds/request-pictures/MAPEDIT.1.webp"), brief)
        self.assertEqual(brief.count("The player's picture when asking"), 1, "FIX.2 has none")

    def test_stage_picks_active_tickets_and_unknown_ids_are_refused(self):
        index = verify_tickets.plan_capture([], "shots", self.out, self.root)
        self.assertEqual(sorted(t["id"] for t in index["tickets"]), ["FIX.2", "MAPEDIT.1"])   # done FIX.3 left out
        with self.assertRaises(ValueError):
            verify_tickets.plan_capture(["FIX.99"], None, self.out, self.root)

    def test_a_records_view_lines_are_its_own_views_and_only_keeps_them(self):
        lines = ("Capture views: 8567 eyes 200 -0.2\nCapture views: 8567 orbit 315 0.4 20\nCapture views: 8567 side west\n"
                 "Capture views: 8567 outside north 12\nCapture views: 8568 way up\n")
        write_record(self.root, "FIX.6", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nThe cave mouth.\n\nCapture room: 8567\n" + lines
                          + "\n## Retake 2026-12-08\n\nMissing view: eye height from the cave mouth uphill\n")
        write_record(self.root, "FIX.7", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nThe cave mouth.\n\nCapture room: 8567\nCapture only: yes\n" + lines)
        own = ["8567-eyes-200--0.2:8567:eyes:200:-0.2", "8567-orbit-315-0.4-20:8567:orbit:315:0.4:20",
               "8567-side-west:8567:side:west", "8567-outside-north-12:8567:outside:north:12", "8568-way-up:8568:way:up"]
        index = verify_tickets.plan_capture(["FIX.6", "FIX.7"], None, self.out, self.root)
        views = (self.out / "views.txt").read_text().splitlines()
        beside = [v for v in views if v.startswith("FIX_6__")]
        self.assertEqual(beside[:5], ["FIX_6__" + v for v in own])
        self.assertIn("FIX_6__8567-overview:8567:orbit:0:1.1:120", beside)
        self.assertEqual([v for v in views if v.startswith("FIX_7__")], ["FIX_7__" + v for v in own])
        self.assertEqual(index["tickets"][1]["pictures"][0], "FIX.7/8567-eyes-200--0.2.png")
        self.assertIn("taken for it: 8567-eyes-200--0.2, 8567-orbit-315-0.4-20", verify_tickets.judge(self.out))
        write_record(self.root, "FIX.8", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nThe cave.\n\nCapture room: 8567\nCapture views: 8567 side uphill\n")
        with self.assertRaises(ValueError):
            verify_tickets.plan_capture(["FIX.8"], None, self.out, self.root)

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
        self.shoot("MAPEDIT.1")
        path = self.out / "verdicts.json"
        path.write_text(json.dumps(data))
        return path

    def shoot(self, ident):
        index = json.loads((self.out / "index.json").read_text())
        index["head"] = "abc1234"
        (self.out / "index.json").write_text(json.dumps(index))
        for name in next(t for t in index["tickets"] if t["id"] == ident)["pictures"]:
            (self.out / name).parent.mkdir(parents=True, exist_ok=True)
            (self.out / name).write_bytes(b"p" * verify_tickets.BLANK_BYTES)

    def test_pass_fail_and_twice(self):
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "tower at the north side"},
                              "FIX.2": {"verdict": "fail", "reason": "the pool is still deep\nsecond line",
                                        "look_at": "14538, the south bank"}})
        changes = verify_tickets.apply_verdicts(file, self.root, day="2026-11-14")
        self.assertTrue(changes)
        passed, failed = self.record("MAPEDIT.1"), self.record("FIX.2")
        self.assertEqual((passed["status"], passed["stage"]), ("needs-verification", "live"))
        self.assertEqual(passed["visual_proof"]["landed"], passed["landed"])
        self.assertEqual((failed["status"], failed.get("stage")), ("open", None))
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

    def test_night_in_a_process_phrase_sets_no_hour(self):
        for words in ("the night plan's 1891 N", "from last night", "after the night run", "the night's taste calls"):
            self.assertEqual(verify_tickets.setups_of("", words), [[]], words)
        for words in ("too dark at night", "the night sky", "the gate at dusk"):
            self.assertEqual(verify_tickets.setups_of("", words), [["#hour 22"]], words)

    def test_the_judge_is_given_the_newest_check_of_a_ticket(self):
        write_record(self.root, "FIX.6", "fix", status="needs-verification", stage="shots",
                     body="## Goal and scope\n\nNo door at 6919 west.\n\nCapture room: 6919\n\n"
                          "## State 2026-12-10\n\nOld state.\n\n## Checked 2026-12-19\n\nThe door seen is the next one.\n")
        folder = self.root / "storage/room-changes"
        folder.mkdir(parents=True)
        (folder / "FIX.6.json").write_text(json.dumps({"landed": "abc", "changed": False, "rooms": {"6919": False}}))
        verify_tickets.plan_capture(["FIX.6"], None, self.out, self.root)
        brief = verify_tickets.judge(self.out)
        for text in (brief, (self.out / "FIX.6/ticket.md").read_text()):
            self.assertIn("> The door seen is the next one.", text)
            self.assertNotIn("Old state.", text)
        self.assertIn("so a pass is refused", brief)
        self.assertNotIn("fail, 'unchanged room'", brief)

    def test_an_unchanged_room_cannot_pass(self):
        # FIX.791 step 5: the landing printed MAPEDIT.1's rooms before and after and they were the same.
        folder = self.root / "storage/room-changes"
        folder.mkdir(parents=True)
        (folder / "MAPEDIT.1.json").write_text(json.dumps({"landed": "abc", "changed": False, "rooms": {"117141": False}}))
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "looks right"}})
        self.assertIn("Its rooms did NOT change", verify_tickets.judge(self.out))
        changes = verify_tickets.apply_verdicts(file, self.root, day="2026-12-02")
        self.assertEqual(changes, ["MAPEDIT.1: pass REFUSED, unchanged room: cannot pass (tools/room_changes.py show MAPEDIT.1)"])
        self.assertEqual(self.record("MAPEDIT.1")["stage"], "shots")
        (folder / "MAPEDIT.1.json").write_text(json.dumps({"landed": "abd", "changed": True, "rooms": {"117141": True}}))
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "looks right"}})
        self.assertIn("visual check passed", verify_tickets.apply_verdicts(file, self.root, day="2026-12-02")[0])

    def test_a_pass_keeps_its_pictures_with_the_ticket(self):
        # FIX.791 step 6: the acceptance page shows the request picture beside the pictures the verifier passed it on
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "looks right"}})
        index = json.loads((self.out / "index.json").read_text())
        shot = next(t for t in index["tickets"] if t["id"] == "MAPEDIT.1")["pictures"][0]
        changes = verify_tickets.apply_verdicts(file, self.root, day="2026-12-02")
        self.assertIn("visual check passed", changes[0])
        name = Path(shot).name
        self.assertEqual((self.root / "keep/finds/after-pictures/MAPEDIT.1" / f"2026-12-02-{name}").read_bytes(),
                         b"p" * verify_tickets.BLANK_BYTES)
        text = (self.root / self.record("MAPEDIT.1")["path"]).read_text()
        self.assertIn(f"## Verification 2026-12-02: passed", text)
        self.assertIn(f"- <keep>/finds/after-pictures/MAPEDIT.1/2026-12-02-{name}", text)

    def test_unknown_id_or_verdict_refuses_the_whole_file(self):
        for data in ({"MAPEDIT.1": {"verdict": "pass"}, "FIX.99": {"verdict": "pass"}},
                     {"MAPEDIT.1": {"verdict": "pass"}, "FIX.2": {"verdict": "maybe"}}):
            with self.assertRaises(ValueError):
                verify_tickets.apply_verdicts(self.verdicts(data), self.root)
            self.assertEqual(self.record("MAPEDIT.1")["stage"], "shots")


    def test_a_pass_answers_every_ask_of_the_words(self):
        # FIX.791 step 5: MAPEDIT.1263 passed on its visible ask ("Room moved, but the slope is missing").
        words = "this room should be 1w, then the exit down may be a slope or stair going D E"
        self.assertEqual(verify_tickets.clauses_of(words),
                         ["this room should be 1w", "the exit down may be a slope or stair going D E"])
        self.assertEqual(len(verify_tickets.clauses_of(REQUEST["description"])), 1)   # a comma list is one ask
        request = {**REQUEST, "description": words, "rooms": [{"map_id": "119261", "name": "Hill"}]}
        write_record(self.root, "MAPEDIT.4", "mapedit", status="needs-verification", stage="shots",
                     body="## Request\n\n```json\n" + json.dumps(request, indent=2) + "\n```\n")
        verify_tickets.plan_capture(["MAPEDIT.4"], None, self.out, self.root)
        index = json.loads((self.out / "index.json").read_text())
        (self.out / "index.json").write_text(json.dumps({**index, "head": "abc1234"}))
        brief = verify_tickets.judge(self.out)
        self.assertIn("1. this room should be 1w\n2. the exit down may be a slope", brief)
        path = self.out / "verdicts.json"
        for answers in (None, ["yes: one west (overview)"], ["yes: one west", "no: the way down is a ladder"]):
            path.write_text(json.dumps({"MAPEDIT.4": {"verdict": "pass", "reason": "room moved",
                                                      **({"clauses": answers} if answers else {})}}))
            changes = verify_tickets.apply_verdicts(path, self.root, day="2026-12-04")
            self.assertEqual(len(changes), 1)
            self.assertTrue(changes[0].startswith("MAPEDIT.4: pass REFUSED, ask(s) not answered yes in `clauses`"))
            self.assertIn("2 'the exit down", changes[0])
            self.assertEqual(self.record("MAPEDIT.4")["stage"], "shots")
        path.write_text(json.dumps({"MAPEDIT.4": {"verdict": "pass", "reason": "both",
                                                  "clauses": ["yes: one west", "yes: a slope down east (4-down)"]}}))
        self.assertIn("missing or blank", verify_tickets.apply_verdicts(path, self.root, day="2026-12-04")[0])
        self.assertNotIn("visual_proof", self.record("MAPEDIT.4"))
        self.shoot("MAPEDIT.4")
        self.assertIn("visual check passed", verify_tickets.apply_verdicts(path, self.root, day="2026-12-04")[0])

    def test_pictures_of_an_older_landing_or_another_request_prove_nothing(self):
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "yes"}})
        row = self.record("MAPEDIT.1")
        path, index = self.root / row["path"], self.out / "index.json"
        text, shot = path.read_text(), index.read_text()
        for change in (lambda: task_index.set_landed(self.root, row, "bbbbbbb 2026-12-20"),
                       lambda: path.write_text(text + "\n## Request 2\n\nAnd a roof.\n"),
                       lambda: index.write_text(json.dumps({**json.loads(shot), "head": None}))):
            change()
            self.assertIn("stale", verify_tickets.apply_verdicts(file, self.root, day="2026-12-20")[0])
            self.assertNotIn("visual_proof", self.record("MAPEDIT.1"))
            path.write_text(text)
            index.write_text(shot)
        self.assertIn("visual check passed", verify_tickets.apply_verdicts(file, self.root, day="2026-12-20")[0])

    def test_a_late_verdict_on_a_planned_ticket_at_the_user_is_refused(self):
        file = self.verdicts({})
        row = self.record("MAPEDIT.1")
        task_index.set_field(self.root, row, "verification", {"visual": "The tower is smaller"})
        task_index.set_field(self.root, row, "stage", "user")
        text = (self.root / row["path"]).read_text()
        for verdict in ("retake", "fail", "pass"):
            with self.subTest(verdict):
                file.write_text(json.dumps({"MAPEDIT.1": {"verdict": verdict, "reason": "no", "look_at": "east"}}))
                self.assertIn("REFUSED", verify_tickets.apply_verdicts(file, self.root, day="2026-12-02")[0])
                self.assertEqual((self.root / row["path"]).read_text(), text)

    def test_pictures_that_passed_before_the_review_close_the_ticket_with_it(self):
        path = self.root / self.record("MAPEDIT.1")["path"]
        path.write_text(path.read_text() + '\n```json\n{"context": {"viewed_room": "117141"}, "picture": {"camera": {"position": [1, 2, 3], "heading_degrees": 0, "looking_down_degrees": 30}}}\n```\n')
        file = self.verdicts({"MAPEDIT.1": {"verdict": "pass", "reason": "yes"}})
        verify_tickets.apply_verdicts(file, self.root, day="2026-12-02")
        self.assertEqual(self.record("MAPEDIT.1")["stage"], "live")
        approve(self.root, "MAPEDIT.1", landed=self.record("MAPEDIT.1")["landed"])
        task_index.set_status(self.root, self.record("MAPEDIT.1"), "done")


class QueueTest(Records):
    """FIX.791 step 10: each landing queues its own Fixes: tickets; capture --queue takes the oldest landing's tickets
    still at shots (tens, not the stage); a ticket at shots for more than three landings is a debt."""

    def test_the_oldest_landing_with_tickets_left_comes_first(self):
        import land_stages
        folder = self.root / "queue"
        land_stages.queue_landing(["MAPEDIT.1", "FIX.3"], "a" * 40, "2026-12-01", folder)   # FIX.3 is done
        land_stages.queue_landing(["FIX.2"], "b" * 40, "2026-12-02", folder)
        land_stages.queue_landing(["FIX.9"], "c" * 40, "2026-11-30", folder)               # no such ticket at shots
        path, ids = verify_tickets.next_landing(self.root, folder)
        self.assertEqual((path.name, ids), ("2026-12-01-aaaaaaaaaaaa.json", ["MAPEDIT.1"]))
        self.assertEqual(json.loads((folder / "2026-11-30-cccccccccccc.json").read_text())["captured"], "nothing left at shots")
        verify_tickets.mark_captured(path, self.root / "shots-1")
        path, ids = verify_tickets.next_landing(self.root, folder)
        self.assertEqual((path.name, ids), ("2026-12-02-bbbbbbbbbbbb.json", ["FIX.2"]))
        self.assertEqual([p.name for p in verify_tickets.waiting_landings(folder)], ["2026-12-02-bbbbbbbbbbbb.json"])

    def test_a_landing_that_fixed_nothing_queues_nothing(self):
        import land_stages
        self.assertIsNone(land_stages.queue_landing([], "a" * 40, "2026-12-01", self.root / "queue"))

    def test_a_ticket_at_shots_past_three_landings_is_a_debt(self):
        from unittest import mock
        path = self.root / self.record("FIX.2")["path"]
        text = path.read_text()
        text = re.sub(r'(?m)^landed: .*\n', "", text).replace('stage: "shots"', 'landed: "def5678 2026-11-28"\nstage: "shots"')
        path.write_text(text)
        with mock.patch.object(verify_tickets, "landings_since", lambda root, sha, ref="origin/main": 5 if sha == "def5678" else 0):
            self.assertEqual(verify_tickets.debt(self.root), [("FIX.2", 5)])
        with mock.patch.object(verify_tickets, "landings_since", lambda root, sha, ref="origin/main": 3):
            self.assertEqual(verify_tickets.debt(self.root), [])

    def test_landings_are_counted_by_land_shs_commit(self):
        repo = self.root / "repo"
        repo.mkdir()
        run = lambda *a: subprocess.run(["git", "-C", str(repo), *a], check=True, capture_output=True, text=True)
        run("init", "-q", "-b", "main")
        run("-c", "user.email=t@t", "-c", "user.name=t", "commit", "-q", "--allow-empty", "-m", "fix")
        first = run("rev-parse", "HEAD").stdout.strip()
        for subject in ("Pipeline: landed tickets to shots (FIX.1)", "other work", "Pipeline: landed tickets to shots (FIX.2)"):
            run("-c", "user.email=t@t", "-c", "user.name=t", "commit", "-q", "--allow-empty", "-m", subject)
        self.assertEqual(verify_tickets.landings_since(repo, first, "HEAD"), 2)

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
