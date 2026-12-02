"""FIX.791 step 5: whether a landing changed the rooms of the tickets it fixes (tools/room_changes.py). The prints are
made up (tools/room_fingerprint.gd writes them in a package); plain git in a scratch folder, no Godot.

    python3 -m unittest tests/test_room_changes.py
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import accept  # noqa: E402
import room_changes  # noqa: E402
from test_accept import write_record  # noqa: E402

accept._MAP_NAMES = {}   # no map read: a room number is not checked against it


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

    def test_a_room_in_one_print_only_changed(self):
        result = room_changes.judge({"MAPEDIT.4": ["4"]}, {}, {"4": ["new room"]}, "abc", self.out)
        self.assertEqual(result, {"MAPEDIT.4": True})


if __name__ == "__main__":
    unittest.main()
