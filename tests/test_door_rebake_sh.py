"""tools/door_rebake.sh's argument handling (FEAT.207 step 3; FEAT.516: the producer whole, then bake/edge_patch.py), by --dry-run,
without Godot.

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

    def test_commands_are_the_whole_producer_and_the_patch_of_the_difference(self):
        """FEAT.516 (ADR 0257 D8): the producer whole with the hand overlay into a scratch emit, then bake/edge_patch.py against the kept
        file into the machine's local layer; no rooms mode."""
        done = run("--rooms=12,mume:7", "--map=/m.xml", "--overlay=/o.json", "--dry-run")
        self.assertEqual(done.returncode, 0, done.stderr)
        godot, patch = done.stdout.strip().splitlines()
        self.assertIn("bake/steps/bake_edges.gd", godot)
        self.assertIn("--map=/m.xml", godot)
        self.assertIn("--overlay=/o.json", godot)
        self.assertIn("--emit=", godot)
        self.assertNotIn("--rooms", godot)
        self.assertNotIn("data/world", godot)
        self.assertIn("-m bake.edge_patch", patch)
        self.assertIn("--rooms=12,mume:7", patch)
        self.assertIn("data/world/edges.json.gz", patch.split()[3])
        self.assertTrue(patch.split()[5].endswith("/door_patch.json"), patch)
        self.assertNotIn("user://", patch)

    def test_out_and_base_are_passed_on(self):
        patch = run("--rooms=1", "--map=/m", "--out=/p.json", "--base=/e.gz", "--dry-run").stdout.strip().splitlines()[1]
        self.assertEqual(patch.split()[3:6][0], "/e.gz")
        self.assertEqual(patch.split()[5], "/p.json")


class DoorRebakeRefit(unittest.TestCase):
    """The entrances' refit hook (P2.2's python3 -m bake.side_compose refit), without Godot."""

    def test_the_cli_it_calls_exists(self):
        done = subprocess.run(["python3", "-m", "bake.side_compose", "refit", "--help"], capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_sides_argument_is_accepted(self):
        self.assertEqual(run("--rooms=1", "--map=/m", "--sides=/s.json", "--dry-run").returncode, 0)


if __name__ == "__main__":
    unittest.main()
