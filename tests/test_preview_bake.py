"""tools/preview_bake.sh without Godot (FEAT.222): the arguments, the planned commands and output layout of a dry run, the refusals
(never data/world, the checkout, the store), and --verify refusing an output with no stamp or an old one.

    python3 -m unittest tests.test_preview_bake
"""
import fcntl
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
import map_import  # noqa: E402


class PreviewBake(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="preview-test-"))
        self.map = self.use("<map/>\n")
        self.slots = self.tmp / "slots"
        self.slots.mkdir()
        clean = {k: v for k, v in os.environ.items() if not k.startswith(("GODOT_SLOT", "BAKE_LOCK", "LANDING_QUEUE", "MUME_RUN_RECORDS"))}
        self.env = dict(clean, SCRATCH=str(self.tmp / "scratch"), GODOT_SLOT_DIR=str(self.slots), JOBS_DIR=str(self.tmp / "jobs"),
                        BAKE_LOCK=str(self.tmp / "bake.lock"), PREVIEW_PACKAGE_WAIT="0", MUME_RUN_RECORDS_DIR=str(self.tmp / "run-records"))
        self.addCleanup(lambda: subprocess.run(["rm", "-rf", str(self.tmp)]))

    def use(self, xml):
        (self.tmp / "map.xml").write_text(xml)
        self.map = Path(map_import.fresh_seed(str(self.tmp / "map.xml")))
        return self.map

    def run_tool(self, *args):
        done = subprocess.run([str(ROOT / "tools/preview_bake.sh"), f"--map={self.map}", *args], cwd=ROOT, env=self.env,
                              capture_output=True, text=True)
        return done.returncode, done.stdout + done.stderr

    def test_dry_run_prints_the_commands_the_layout_and_writes_nothing(self):
        out = self.tmp / "out"
        code, said = self.run_tool("--steps=edges,sides", "--then=side_draw", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        for part in ("bake.step_folders try 3 ", f"{out}/edges.json.gz", "bake.side_pieces.side_compose", "bake.side_pieces.side_pieces", f"{out}/side_pieces.bin",
                     "tests/side_draw_smoke.gd", f"MUME_WORLD_FINE={out}", "preview.stamp", "DRY RUN"):
            self.assertIn(part, said)
        self.assertFalse(out.exists(), "a dry run writes nothing")

    def test_the_edge_step_never_runs_before_the_people_and_layout_steps(self):
        out = self.tmp / "o"
        code, said = self.run_tool("--steps=edges", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        order = [said.index(part) for part in (
            "bake.step_folders try 2p ",
            "bake.step_folders try props ",
            "bake.step_folders try 3l ",
            "bake.step_folders try 3 ",
            "bake.edge_land.land_cells_step ",
            "bake.edge_land.side_banks ",
            "bake.shared.land_surface_pieces ",
            "bake.edge_land.transform_edge_land ",
            "bake.edge_land.answered_edges ",
        )]
        self.assertEqual(order, sorted(order), said)
        store_lines = [line for line in said.splitlines() if "python3 -m bake." in line and "coarse_bodies" not in line]
        self.assertEqual(len(store_lines), 9, said)
        for line in store_lines:
            self.assertIn(f"{out}/store/pieces.sqlite", line)
            self.assertNotIn(f"{out}/pieces.sqlite", line)

    def test_preview_store_directory_is_disjoint_from_steps_and_logs(self):
        out = self.tmp / "preview-out"
        code, said = self.run_tool("--steps=edges,sides", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn(f"MUME_BAKE_STORE={out}/store/pieces.sqlite", said)
        self.assertIn(f"--work={out}/steps", said)
        self.assertNotIn(f"{out}/pieces.sqlite", said)

    def test_land_is_the_whole_trial_bake_without_its_verify(self):
        out = self.tmp / "out"
        code, said = self.run_tool("--steps=land", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("bake/release.sh --run", said)
        self.assertIn("--no-verify", said)
        self.assertNotIn("bake.step_folders try 3 ", said, "land includes the edges")

    def test_the_default_output_is_one_per_worktree_in_the_scratch(self):
        code, said = self.run_tool("--steps=sides", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn(f"{self.tmp}/scratch/preview-{ROOT.name}", said)

    def test_verify_alone_plans_no_bake_and_the_map_tier(self):
        code, said = self.run_tool("--verify", f"--out={self.tmp / 'o'}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("bake: none", said)
        self.assertIn("tests/run_all.sh --tier=map", said)
        self.assertNotIn("bake.step_folders try 3 ", said)

    def test_a_capture_is_planned_with_the_scratch_folder(self):
        out = self.tmp / "o"
        code, said = self.run_tool("--no-bake", f"--then=capture:8186:{self.tmp / 'pics'}", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("render_capture_set.sh", said)
        self.assertIn(f"MUME_WORLD_FINE={out}", said)
        self.assertIn(str(self.tmp / "pics"), said)

    def test_a_capture_without_rooms_takes_the_areas_rooms_and_the_output_folder(self):
        self.use('<map><room id="8186" name="a"><area>Bree</area><coord x="0" y="0" z="0"/></room>'
                 '<room id="7625" name="b"><area>Bree</area><coord x="1" y="0" z="0"/></room></map>\n')
        out = self.tmp / "o"
        code, said = self.run_tool("--no-bake", "--area=Bree", "--then=capture", f"--out={out}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn(f"{out}/capture forward_plus 7625\\,8186", said)

    def test_rooms_are_refused_and_the_edge_step_is_whole(self):
        """FEAT.516: the edge step's rooms mode and tools/edges_merge.py are gone; the step is whole-map, the marks carried by coarse_bodies."""
        code, said = self.run_tool("--steps=edges,sides", "--rooms=8186", f"--out={self.tmp / 'o'}", "--dry-run")
        self.assertEqual(code, 2, said)
        code, said = self.run_tool("--steps=edges,sides", f"--out={self.tmp / 'o'}", "--dry-run")
        self.assertEqual(code, 0, said)
        for part in ("bake.step_folders try 3 ", "bake.coarse_plan.coarse_bodies carry", "bake.side_pieces.side_pieces"):
            self.assertIn(part, said)
        for part in ("--rooms", "--whole", "edges_merge"):
            self.assertNotIn(part, said)

    def test_an_area_is_its_rooms(self):
        self.use('<map><room id="5" name="a"><area>the Old Forest</area><coord x="0" y="0" z="0"/></room>'
                 '<room id="6" name="b"><area>Bree</area><coord x="1" y="0" z="0"/></room></map>\n')
        code, said = self.run_tool("--no-bake", "--area=old forest", "--then=capture", f"--out={self.tmp / 'o'}", "--dry-run")
        self.assertEqual(code, 0, said)
        self.assertIn("forward_plus 5", said)
        code, said = self.run_tool("--steps=edges", "--area=Nowhere", "--dry-run")
        self.assertEqual(code, 2, said)

    def test_usage_errors(self):
        for args in (["--bogus"], ["--steps=props"], ["--steps=nonsense"], ["--steps=edges", "--stale"], ["--then=no_such_thing", "--no-bake"],
                     ["--rooms=1", "--area=x"], ["--rooms=a;b"], ["--then=capture", "--no-bake"], ["--test=side_draw"]):
            code, said = self.run_tool(*args, "--dry-run")
            self.assertEqual(code, 2, f"{args}: {said}")

    def test_it_never_writes_data_world_or_the_checkout(self):
        for out in (ROOT / "data/world", ROOT / "data/world/x", ROOT / "tools/x", ROOT / "bake/x"):
            code, said = self.run_tool("--steps=edges", f"--out={out}", "--dry-run")
            self.assertEqual(code, 5, f"{out}: {said}")
            self.assertIn("refused", said)

    def test_verify_refuses_an_output_without_a_stamp_or_older_than_the_head(self):
        out = self.tmp / "o"
        out.mkdir()
        code, said = self.run_tool("--verify", f"--out={out}")
        self.assertEqual(code, 5, said)
        self.assertIn("no preview output", said)
        (out / "preview.stamp").write_text("head=0000000000000000000000000000000000000000\nstate=x\nsteps=sides\n")
        code, said = self.run_tool("--verify", f"--out={out}")
        self.assertEqual(code, 5, said)
        self.assertIn("baked at 0000000", said)
        head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
        (out / "preview.stamp").write_text(f"head={head}\nstate=x\nsteps=sides\n")
        code, said = self.run_tool("--verify", f"--out={out}")
        self.assertEqual(code, 5, said)
        self.assertIn("tracked files changed since the bake", said)
        self.assertEqual({p.name for p in out.iterdir()}, {"preview.stamp", "logs", "store"}, "refused before data/world is linked")

    def hold_package(self):
        live = open(self.slots / "package.live", "a")
        self.addCleanup(live.close)
        fcntl.flock(live, fcntl.LOCK_EX)

    def test_a_running_package_is_yielded_to(self):
        self.hold_package()
        (self.slots / "package").write_text(f"{os.getpid()} {self.proc_start()} testpkg\n")
        code, said = self.run_tool("--steps=sides", f"--out={self.tmp / 'o'}")
        self.assertEqual(code, 75, said)
        self.assertIn("packages first", said)

    def test_a_running_package_is_waited_for_with_nothing_locked(self):
        self.hold_package()
        (self.slots / "package").write_text(f"{os.getpid()} {self.proc_start()} testpkg\n")
        self.env["PREVIEW_PACKAGE_WAIT"] = "1"
        code, said = self.run_tool("--steps=sides", f"--out={self.tmp / 'o'}")
        self.assertEqual(code, 75, said)
        self.assertIn("waiting for its end", said)
        self.assertIn("still runs after 1 s", said)
        self.assertFalse((self.tmp / "jobs").exists(), "no job record before the package is gone")

    def test_a_package_waiting_for_the_bake_lock_goes_first(self):
        # the marker tools/package_locks.sh writes beside the lock BAKE_LOCK names: here the scratch's, so the machine's queue is never read
        (self.tmp / "package-waiting").write_text(f"{os.getpid()} {self.proc_start()} testpkg-waiting\n")
        code, said = self.run_tool("--steps=sides", f"--out={self.tmp / 'o'}")
        self.assertEqual(code, 75, said)
        self.assertIn("refused, a landing package waits for the bake lock (testpkg-waiting)", said)

    @staticmethod
    def proc_start():
        return Path(f"/proc/{os.getpid()}/stat").read_text().rsplit(")", 1)[1].split()[19]


if __name__ == "__main__":
    unittest.main()
