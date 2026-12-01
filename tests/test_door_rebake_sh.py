"""tools/door_rebake.sh's argument handling (FEAT.207 step 3), by --dry-run, without Godot.

    python3 -m unittest tests.test_door_rebake_sh
"""
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools" / "door_rebake.sh"


def run(*args):
    return subprocess.run([str(TOOL), *args], capture_output=True, text=True, cwd=ROOT)


class DoorRebakeArguments(unittest.TestCase):
    def test_rooms_are_required(self):
        self.assertEqual(run("--dry-run").returncode, 2)

    def test_bad_room_list_is_refused(self):
        for rooms in ("a b", "1,,2", "1;rm", ",1"):
            self.assertEqual(run("--rooms=" + rooms, "--dry-run").returncode, 2, rooms)

    def test_unknown_argument_is_refused(self):
        self.assertEqual(run("--rooms=1", "--frob", "--dry-run").returncode, 2)

    def test_command_names_the_rooms_mode_and_the_local_patch(self):
        done = run("--rooms=12,mume:7", "--map=/m.xml", "--overlay=/o.json", "--dry-run")
        self.assertEqual(done.returncode, 0, done.stderr)
        line = done.stdout.strip()
        self.assertIn("bake/steps/bake_edges.gd", line)
        self.assertIn("--rooms=12,mume:7", line)
        self.assertIn("--map=/m.xml", line)
        self.assertIn("--overlay=/o.json", line)
        self.assertIn("--out=user://door_patch.json", line)
        self.assertNotIn("data/world", line)

    def test_out_and_base_are_passed_on(self):
        line = run("--rooms=1", "--map=/m", "--out=/p.json", "--base=/e.gz", "--dry-run").stdout
        self.assertIn("--out=/p.json", line)
        self.assertIn("--base=/e.gz", line)


class DoorRebakeRefit(unittest.TestCase):
    """The entrances' refit hook (P2.2's python3 -m bake.side_compose refit), without Godot."""

    def test_the_cli_it_calls_exists(self):
        done = subprocess.run(["python3", "-m", "bake.side_compose", "refit", "--help"], capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_sides_argument_is_accepted(self):
        self.assertEqual(run("--rooms=1", "--map=/m", "--sides=/s.json", "--dry-run").returncode, 0)


if __name__ == "__main__":
    unittest.main()
