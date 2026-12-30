"""FIX.791 step 5: whether a landing changed the rooms of the tickets it fixes (tools/room_changes.py). The prints are
made up (tools/room_fingerprint.gd writes them in a package); plain git in a scratch folder, no Godot.

    python3 -m unittest tests/test_room_changes.py
"""
import json
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import accept  # noqa: E402
import land_stages  # noqa: E402
import room_changes  # noqa: E402
from test_accept import write_record  # noqa: E402

accept.map_names = dict


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=True).stdout.strip()


class RoomChangesTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.out = self.root / "room-changes"

    def test_plan_reads_the_branches_trailers_and_the_tickets_rooms(self):
        origin = self.root / "origin.git"
        work = self.root / "work"
        git(self.root, "init", "-q", "--bare", "-b", "main", str(origin))
        git(self.root, "clone", "-q", str(origin), str(work))
        for key, value in (("user.email", "t@example.invalid"), ("user.name", "t")):
            git(work, "config", key, value)
        write_record(work, "MAPEDIT.1119", "mapedit", body="# rooms\n\nLiterally MOVE 8469 one WEST OF 8467\n")
        write_record(work, "MAPEDIT.2", "mapedit", body="Nothing numbered here.\n")
        path = work / "docs/tasks/backlog/mapedits/MAPEDIT.1119.md"
        path.write_text(path.read_text().replace("# MAPEDIT.1119 — Title of MAPEDIT.1119", "# MAPEDIT.1119 — move 8469 west of 8467"))
        git(work, "add", "-A"); git(work, "commit", "-qm", "records"); git(work, "push", "-q", "origin", "main")
        base = git(work, "rev-parse", "HEAD")
        git(work, "checkout", "-q", "-b", "fix/spring")
        git(work, "commit", "-q", "--allow-empty", "-m", "move\n\nFixes: MAPEDIT.1119, MAPEDIT.2")
        git(work, "push", "-q", "origin", "fix/spring")
        git(work, "checkout", "-q", "main")
        git(work, "fetch", "-q", "origin")
        planned = room_changes.plan(work, base, ["fix/spring"])
        self.assertEqual(planned, {"MAPEDIT.1119": ["8469", "8467"]}, "a ticket without a room is left out")

    def landings(self, body: str = "Room 8467.\n") -> tuple[Path, str]:
        work = self.root / "landings"
        work.mkdir()
        git(work, "init", "-q", "-b", "main")
        for key, value in (("user.email", "t@example.invalid"), ("user.name", "t")):
            git(work, "config", key, value)
        write_record(work, "FIX.7", "fix", body=body)
        git(work, "add", "-A")
        git(work, "commit", "-qm", "records")
        return work, git(work, "rev-parse", "HEAD")

    def reason(self, work: Path, base: str, *files: str) -> str:
        with mock.patch.object(land_stages, "not_baked", return_value=""):
            return land_stages.unjudged(work, base, "HEAD", "FIX.7", set(files))

    def test_a_changed_model_or_picture_gives_no_word(self):
        work, base = self.landings()
        self.assertIn("a model, a picture or a landmark", self.reason(work, base, "assets/house_parts/log-a.glb", "tools/log_houses.py"))
        self.assertIn("a model, a picture or a landmark", self.reason(work, base, "data/render/floor_tiles.json"))
        self.assertIn("a model, a picture or a landmark", self.reason(work, base, "data/render/material_kinds/standard_0.tres"))

    def test_a_cure_the_base_already_holds_gives_no_word(self):
        work, _ = self.landings()
        git(work, "commit", "-q", "--allow-empty", "-m", "cure\n\nFixes: FIX.7")
        self.assertIn("earlier landing", self.reason(work, git(work, "rev-parse", "HEAD"), "bake/edges/rule.py"))

    def commit(self, work: Path, message: str, hour: int, *args: str) -> str:
        at = f"2026-12-28T{hour:02d}:00:00+0000"
        with mock.patch.dict("os.environ", {"GIT_COMMITTER_DATE": at, "GIT_AUTHOR_DATE": at}):
            git(work, "commit", "-q", "--allow-empty", *args, "-m", message)
        return git(work, "rev-parse", "HEAD")

    def say(self, work: Path, heading: str, hour: int) -> None:
        path = next(work.rglob("FIX.7.md"))
        path.write_text(path.read_text() + f"\n{heading}\n\nNothing changed.\n")
        git(work, "add", "-A")
        self.commit(work, "a look", hour)

    def cure(self, work: Path, hour: int) -> str:
        return self.commit(work, "cure\n\nFixes: FIX.7", hour)

    def test_a_second_try_after_a_failed_look_is_judged(self):
        for heading in ("## Verification 2026-12-28: failed", "## Verification 2026-12-28: failed (the user)",
                        "## Acceptance 2026-12-28: broken", "## Reopened 2026-12-28: not drawn"):
            with self.subTest(heading):
                work, _ = self.landings()
                base = self.cure(work, 1)
                self.say(work, heading, 3)
                self.assertEqual(self.reason(work, base, "bake/edges/rule.py"), "")
                shutil.rmtree(work)

    def test_a_cure_in_the_landing_that_failed_is_judged_again(self):
        for note in ("## Verification 2026-12-28: failed\n\nThe landing {0} names it in a `Fixes:` trailer.",
                     "## Verification 2026-12-28: failed\n\nBake {0} did not hold these statements.", "## Verification {0} failed"):
            with self.subTest(note):
                work, _ = self.landings()
                landing = self.cure(work, 1)
                self.say(work, note.format(landing[:12]), 0)
                self.assertEqual(self.reason(work, git(work, "rev-parse", "HEAD"), "bake/edges/rule.py"), "")
                shutil.rmtree(work)

    def test_a_cure_the_failed_landing_did_not_hold_gives_no_word(self):
        work, first = self.landings()
        base = self.cure(work, 1)
        self.say(work, f"## Verification 2026-12-28: failed\n\nThe landing {first[:12]} names it in a `Fixes:` trailer.", 3)
        self.assertIn("earlier landing", self.reason(work, base, "bake/edges/rule.py"))

    def test_a_voided_failure_does_not_count(self):
        for void in ("## Note 2026-12-28: the failed verification above is void",
                     "## Closed 2026-12-28\n\nThe 'Verification 2026-12-28: failed' above is void. It baked nothing."):
            with self.subTest(void):
                work, _ = self.landings()
                base = self.cure(work, 1)
                self.say(work, "## Verification 2026-12-28: failed", 3)
                self.say(work, void, 4)
                self.assertIn("earlier landing", self.reason(work, base, "bake/edges/rule.py"))
                shutil.rmtree(work)

    def test_a_failure_not_committed_yet_counts(self):
        work, _ = self.landings()
        base = self.cure(work, 1)
        path = next(work.rglob("FIX.7.md"))
        path.write_text(path.read_text() + "\n## Verification 2026-12-28: failed\n")
        self.assertEqual(self.reason(work, base, "bake/edges/rule.py"), "")

    def test_a_moved_landmark_gives_no_word(self):
        work, base = self.landings()
        for path in ("data/landmarks.json", "data/overlays/landmarks_hand.json", "data/render/placed_models.json"):
            self.assertIn("a model, a picture or a landmark", self.reason(work, base, path, "bake/edges/rule.py"))

    def test_a_cure_under_a_former_id_gives_no_word(self):
        work, _ = self.landings()
        path = next(work.rglob("FIX.7.md"))
        text = path.read_text()
        path.write_text(text.replace("renamed_from: []", 'renamed_from: ["FIX.3"]'))
        base = self.commit(work, "cure\n\nFixes: FIX.3", 1, "-a")
        self.assertIn("earlier landing", self.reason(work, base, "bake/edges/rule.py"))

    def test_a_first_cure_that_changed_nothing_is_judged(self):
        work, _ = self.landings()
        git(work, "commit", "-q", "--allow-empty", "-m", "names FIX.7 in its text\n\nFixes: FIX.77")
        base = git(work, "rev-parse", "HEAD")
        self.assertEqual(self.reason(work, base, "bake/edges/rule.py"), "")
        rooms = room_changes.judge({"FIX.7": ["8467"]}, {"8467": ["same"]}, {"8467": ["same"]}, "abc", self.out,
                                   unjudged=lambda ident: self.reason(work, base, "bake/edges/rule.py"))
        self.assertEqual(rooms, {"FIX.7": False})

    def test_judge_per_room_and_only_what_landed(self):
        planned = {"MAPEDIT.1119": ["8469", "8467"], "MAPEDIT.1": ["11"], "MAPEDIT.9": ["99"], "MAPEDIT.3": ["3"]}
        before = {"8469": ["room 8469 at 457,-52"], "8467": ["room 8467"], "11": ["same"], "3": ["x"]}
        after = {"8469": ["room 8469 at 456,-53"], "8467": ["room 8467"], "11": ["same"], "3": ["y"]}
        result = room_changes.judge(planned, before, after, "abc123", self.out, landed={"MAPEDIT.1119", "MAPEDIT.1", "MAPEDIT.9"})
        self.assertEqual(result, {"MAPEDIT.1119": True, "MAPEDIT.1": False}, "MAPEDIT.9 printed nothing; MAPEDIT.3 did not land")
        self.assertEqual(json.loads((self.out / "MAPEDIT.1119.json").read_text()),
                         {"landed": "abc123", "changed": True, "rooms": {"8469": True, "8467": False}})
        self.assertIs(room_changes.changed("MAPEDIT.1", self.out), False)
        self.assertIsNone(room_changes.changed("MAPEDIT.9", self.out))
        self.assertIsNone(room_changes.changed("MAPEDIT.3", self.out))

    def test_prints_of_two_formats_give_no_word_and_never_changed(self):
        old = {"4": ["room 4"], "5": ["room 5"]}
        new = {"4": ["room 4", "entrance space:a from 4"], "5": ["room 5"], room_changes.FORMAT_KEY: "v2"}
        self.assertFalse(room_changes.comparable(old, new))
        room_changes.judge({"FIX.1": ["5"], "FIX.3": ["5"]}, old, dict(old), "abc", self.out)
        self.assertIs(room_changes.changed("FIX.1", self.out), False, "an older word stands before the formats differ")
        self.assertEqual(room_changes.judge({"FIX.1": ["4", "5"]}, old, new, "abc", self.out, landed={"FIX.1"}), {})
        self.assertIsNone(room_changes.changed("FIX.1", self.out), "no word leaves no older word standing")
        self.assertIs(room_changes.changed("FIX.3", self.out), False, "a ticket that did not land keeps its word")
        tied = {"FIX.2": {"root": "FIX.1", "tip": None, "rooms": ["5"]}}
        room_changes.judge_tied(tied, old, dict(old), "abc", self.out / "tied")
        self.assertTrue((self.out / "tied" / "FIX.2.json").exists())
        self.assertEqual(room_changes.judge_tied(tied, old, new, "abc", self.out / "tied"), {})
        self.assertFalse((self.out / "tied" / "FIX.2.json").exists(), "no word removes the older tied word too")
        again = dict(new)
        self.assertTrue(room_changes.comparable(new, again))
        self.assertEqual(room_changes.judge({"FIX.1": ["5"]}, new, again, "abc", self.out), {"FIX.1": False})
        self.assertEqual(room_changes.digest(new["5"]), room_changes.digest(old["5"]), "a room's digest does not carry the format")

    def test_a_room_in_one_print_only_changed(self):
        result = room_changes.judge({"MAPEDIT.4": ["4"]}, {}, {"4": ["new room"]}, "abc", self.out)
        self.assertEqual(result, {"MAPEDIT.4": True})



class BakedSides(unittest.TestCase):
    """FIX.791 step 5b: a fix that changes only a room's baked sides (side_pieces.bin, a world layer the room print builds
    without) is a change: MAPEDIT.1322 on recs2 went from a side held for a gem with no piece to 9 pieces of hillside."""

    def bin_of(self, pieces, held):
        import numpy as np
        from bake.side_pieces import side_pieces_file
        head = {"schema": side_pieces_file.SCHEMA, "edges": ["116659:north|", "200:south|201:north"], "meshes": ["rock", "steep_hillside"],
                "held": held}
        rec = np.array([(0, 0x80, x, 10, 0, 0, 100, 100, (0, 0, 0), e, m) for m, x, e in pieces], dtype=side_pieces_file.RECORD)
        return head, rec

    def test_sides_command_reads_the_baked_pieces_without_a_python_path(self):
        with tempfile.TemporaryDirectory() as tmp:
            prints = Path(tmp) / "rooms.json"
            prints.write_text(json.dumps({"116659": ["room"]}))
            sides = Path(tmp) / "side_pieces.bin"
            head, rec = self.bin_of([(1, 200, 0)], {})
            header = json.dumps(head).encode()
            sides.write_bytes(b"SIDP" + struct.pack("<I", len(header)) + header + rec.tobytes())
            result = subprocess.run([sys.executable, "-I", str(ROOT / "tools/room_changes.py"), "sides",
                                     "--print", str(prints), "--bin", str(sides)], cwd=tmp, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("baked side 116659:north| pieces 1", json.loads(prints.read_text())["116659"][1])

    def test_a_sides_only_change_is_a_change(self):
        prints = {"116659": ["room 116659 terrain HILLS"], "200": ["room 200"]}
        before = {r: v + room_changes.side_lines(*self.bin_of([], {"116659:north|": "gem"}), {r}).get(r, []) for r, v in prints.items()}
        after_pieces = [(1, 1000 * n, 0) for n in range(9)]
        after = {r: v + room_changes.side_lines(*self.bin_of(after_pieces, {}), {r}).get(r, []) for r, v in prints.items()}
        self.assertNotEqual(before["116659"], after["116659"])
        self.assertEqual(before["200"], after["200"])   # its side is another key, unchanged
        with tempfile.TemporaryDirectory() as folder:
            result = room_changes.judge({"MAPEDIT.1322": ["116659"], "MAPEDIT.9": ["200"]}, before, after, "abc", Path(folder))
        self.assertEqual(result, {"MAPEDIT.1322": True, "MAPEDIT.9": False})

    def test_a_moved_piece_or_a_new_hold_is_a_change_and_the_same_bin_is_not(self):
        base = room_changes.side_lines(*self.bin_of([(1, 10, 0)], {}), {"116659"})
        self.assertEqual(base, room_changes.side_lines(*self.bin_of([(1, 10, 0)], {}), {"116659"}))
        self.assertNotEqual(base, room_changes.side_lines(*self.bin_of([(1, 11, 0)], {}), {"116659"}))
        self.assertNotEqual(base, room_changes.side_lines(*self.bin_of([(1, 10, 0)], {"116659:north|": "miniature"}), {"116659"}))

    def test_a_ring_or_lip_piece_counts_for_the_room_its_key_names(self):
        from bake.side_pieces import city_ring
        head, rec = self.bin_of([(1, 10, 0)], {})
        for key in (city_ring.ring_key("116659"), city_ring.ring_key("116659", 1, "course"), "lip:ledge/116659#0"):
            head["edges"] = [key]
            before = room_changes.side_lines(head, rec, {"116659", "200"})
            moved = rec.copy()
            moved["z"] -= 13
            after = room_changes.side_lines(head, moved, {"116659", "200"})
            self.assertEqual((list(before), list(after)), (["116659"], ["116659"]), key)
            self.assertNotEqual(before, after, key)

    def test_both_rooms_of_a_shared_side_see_it(self):
        lines = room_changes.side_lines(*self.bin_of([(0, 5, 1)], {}), {"200", "201"})
        self.assertEqual(lines["200"], lines["201"])

if __name__ == "__main__":
    unittest.main()
