"""tools/handover_check.py in a scratch repository (a bare origin, a branch, made-up gate records and claims).

    python3 -m unittest tests.test_handover_check
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tests.status_support import copy_status_tools
from tests.test_task_index import write_record

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import status_store  # noqa: E402


class Handover(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="handover-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.env = {**status_store.scratch_env(os.environ, self.tmp), "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                    "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t", "MUME_GATE_STORAGE": str(self.tmp / "store")}
        self.repo = self.tmp / "repo"
        (self.repo / "tools").mkdir(parents=True)
        for name in ("handover_check.py", "gate_results.py", "uid_check.py", "records.py", "status_store.py", "landing_kind.py"):
            shutil.copy2(REAL / "tools" / name, self.repo / "tools" / name)
        copy_status_tools(self.repo / "tools")
        (self.repo / "bake" / "shared").mkdir(parents=True)
        for name in ("__init__.py", "shared/__init__.py", "shared/paths.py", "shared/code_ran.py"):
            shutil.copy2(REAL / "bake" / name, self.repo / "bake" / name)
        (self.repo / "tools/pick_tests.py").write_text("def rule_code_files(root):\n    return set()\n")
        (self.repo / "bake/bake_inputs.py").write_text("def trigger_paths():\n    return {'data/world/'}\n\n\ndef godot_reach():\n    return set()\n\n\n"
                                                      "def kind_of_path(path, triggers, reach):\n    return 'bake' if path.startswith('data/world/') else 'not'\n")
        (self.repo / "bake/needs.py").write_text("def path_asks_for_bake(path):\n    return True\n")
        (self.repo / "tools/store.sh").write_text("#!/bin/sh\nexit ${STORE_CODE:-0}\n")
        (self.repo / "tools/store.sh").chmod(0o755)
        self.git("init", "-q", "-b", "main")
        self.git("init", "-q", "--bare", str(self.tmp / "origin.git"), cwd=self.tmp)
        self.git("remote", "add", "origin", str(self.tmp / "origin.git"))
        self.commit("first")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "-b", "feat/x")
        (self.repo / "work.txt").write_text("work\n")
        self.commit("work")

    def git(self, *args, cwd=None):
        return subprocess.run(["git", *args], cwd=cwd or self.repo, env=self.env, capture_output=True, text=True,
                              check=True).stdout.strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def record(self, **fields):
        head = self.git("rev-parse", "HEAD")
        body = {"head": head, "kind": "code", "status": 0, "line": "tests: 4 of 4 passed; PASSED in 20 s", "dirty": False,
                "main": "x", "main_known": True, "full_gate": True, "reds": [], "new_reds": [], "shared_reds": []}
        body.update(fields)
        folder = self.repo / ".git/gate-results"
        folder.mkdir(exist_ok=True)
        (folder / f"{head}.json").write_text(json.dumps(body))

    def check(self, *args):
        done = subprocess.run([sys.executable, "tools/handover_check.py", *args], cwd=self.repo, env=self.env,
                              capture_output=True, text=True)
        return done.returncode, done.stdout + done.stderr

    def test_a_good_handover_prints_the_done_line(self):
        self.record(shared_reds=["redhorn_pass_smoke"], reds=["redhorn_pass_smoke"])
        code, said = self.check("--what=fix the thing", "--left=a look in the editor")
        self.assertEqual(code, 0, said)
        sha = self.git("rev-parse", "HEAD")
        self.assertIn(f"PLEASE LAND feat/x @ {sha} (fix the thing); gate tests: 4 of 4 passed; PASSED in 20 s; reds shared with main: "
                      "redhorn_pass_smoke. LANDING: runtime code only. Left: a look in the editor.", said)

    def test_the_done_line_names_a_bake_branch_and_its_window(self):
        (self.repo / "data/world").mkdir(parents=True)
        (self.repo / "data/world/rooms.json").write_text("{}\n")
        self.commit("bake input")
        self.record()
        code, said = self.check()
        self.assertEqual(code, 0, said)
        self.assertRegex(said, r"LANDING: needs bake; bake window (13|22):00 (today|tomorrow)\.")

    def test_each_refusal(self):
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("no gate record for HEAD", said)
        self.record(new_reds=["a_smoke"], reds=["a_smoke"])
        self.assertIn("red(s) main does not share: a_smoke", self.check()[1])
        self.record(status=1)
        self.assertIn("did not pass", self.check()[1])
        self.record(dirty=True)
        self.assertIn("dirty tree", self.check()[1])
        self.record(reds=["a_smoke"], main_known=False)
        self.assertIn("no stored result of main", self.check()[1])
        self.record()
        (self.repo / "work.txt").write_text("changed\n")
        self.assertIn("tracked files are modified", self.check()[1])
        self.git("checkout", "-q", "--", "work.txt")
        self.assertEqual(self.check()[0], 0)
        claims = self.repo / ".git/claims"
        claims.mkdir()
        (claims / "feat__x").write_text("# branch: feat/x\nsrc/a.gd\n")
        self.assertIn("still holds file claims", self.check()[1])
        claims.joinpath("feat__x").unlink()
        self.assertEqual(self.check()[0], 0)
        code, said = subprocess.run([sys.executable, "tools/handover_check.py"], cwd=self.repo,
                                    env={**self.env, "STORE_CODE": "1"}, capture_output=True, text=True).returncode, ""
        self.assertEqual(code, 1)

    def test_handover_reads_the_record_written_against_main(self):
        results = self.tmp / "results.txt"
        results.write_text("a_smoke 1 1s\n")
        command = [sys.executable, "tools/gate_results.py"]
        for main_results, expected in ((None, 1), ("b_smoke 1 1s\n", 1), ("a_smoke 1 1s\n", 0)):
            with self.subTest(main_results=main_results):
                if main_results:
                    main = self.tmp / "main.txt"
                    main.write_text(main_results)
                    subprocess.run([*command, "main-put", str(main), "--sha=origin/main"],
                                   cwd=self.repo, env=self.env, check=True, capture_output=True)
                subprocess.run([*command, "record", str(results), "--status=1", "--checks-failed=0"],
                               cwd=self.repo, env=self.env, check=True, capture_output=True)
                code, said = self.check("--no-fetch")
                self.assertEqual(code, expected, said)
        self.assertIn("reds shared with main: a_smoke", said)

    def test_handover_refuses_a_passing_partial_record(self):
        self.record(full_gate=False, named=["a_smoke"])
        code, said = self.check("--no-fetch")
        self.assertEqual(code, 1, said)
        self.assertIn("the record is not a full gate", said)

    def test_a_new_script_needs_its_uid_committed(self):
        (self.repo / "tools/new_tool.gd").write_text("extends Node\n")
        self.commit("script without .uid")
        self.record()
        code, said = self.check("--no-fetch")
        self.assertEqual(code, 1, said)
        self.assertIn("git add tools/new_tool.gd.uid", said)
        (self.repo / "tools/new_tool.gd.uid").write_text("uid://x\n")
        self.commit("the .uid")
        self.record()
        self.assertEqual(self.check("--no-fetch")[0], 0)

    def test_main_ahead_is_refused_and_the_import_must_follow_a_merge_of_assets(self):
        self.record()
        self.git("checkout", "-q", "main")
        for i in range(6):
            (self.repo / f"m{i}.txt").write_text("m\n")
            self.commit(f"main {i}")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "feat/x")
        code, said = self.check()
        self.assertEqual(code, 0, said)
        self.assertIn("6 behind main, merges cleanly", said)
        code, said = self.check("--max-behind-clean=5")
        self.assertEqual(code, 1, said)
        self.assertIn("6 commits ahead", said)
        self.git("checkout", "-q", "main")
        (self.repo / "assets").mkdir()
        (self.repo / "assets/model.glb").write_text("glb\n")
        self.commit("main adds a model")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "feat/x")
        self.git("merge", "-q", "--no-edit", "origin/main")
        self.record()
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("import is older than the merge", said)
        (self.repo / ".godot").mkdir()
        (self.repo / ".godot/imported").mkdir()
        code, said = self.check()
        self.assertEqual(code, 0, said)

    def test_a_conflict_with_main_is_refused_and_named(self):
        self.record()
        self.git("checkout", "-q", "main")
        (self.repo / "work.txt").write_text("main's own\n")
        self.commit("main touches the same file")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "feat/x")
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("conflicts with origin/main in work.txt", said)

    def test_a_record_main_changed_and_the_branch_removed_is_no_refusal(self):
        record = self.repo / "docs/plan/goals.md"
        self.git("checkout", "-q", "main")
        record.parent.mkdir(parents=True, exist_ok=True)
        record.write_text("goals\n")
        self.git("add", "-f", str(record))
        self.commit("main holds a record")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "feat/x")
        self.git("merge", "-q", "--no-edit", "origin/main")
        self.git("rm", "-q", str(record))
        self.git("commit", "-q", "-m", "the records leave the branch")
        self.git("checkout", "-q", "main")
        record.parent.mkdir(parents=True, exist_ok=True)
        record.write_text("goals changed on main\n")
        self.git("add", "-f", str(record))
        self.commit("main changes the record")
        self.git("push", "-q", "origin", "main")
        self.git("checkout", "-q", "feat/x")
        self.record()
        code, said = self.check()
        self.assertEqual(code, 0, said)

    def test_a_branch_carrying_records_is_refused(self):
        record = self.repo / "docs" / "tasks" / "backlog" / "fixes" / "FIX.1.md"
        record.parent.mkdir(parents=True, exist_ok=True)
        record.write_text("---\nid: FIX.1\n---\nthe branch's note\n")
        self.git("add", "-f", str(record))
        self.git("commit", "-q", "-m", "a record on the branch")
        self.record()
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("the branch carries records (docs/tasks/backlog/fixes/FIX.1.md)", said)

    def test_a_branch_inside_this_one_and_a_pending_bake_are_said(self):
        self.git("checkout", "-q", "-b", "fix/doors", "main")
        (self.repo / "doors.txt").write_text("doors\n")
        self.commit("doors")
        self.git("push", "-q", "origin", "fix/doors")
        self.git("checkout", "-q", "feat/x")
        self.git("merge", "-q", "--no-edit", "fix/doors")
        self.record(needs_bake="bake data/world: stale from land", bake_reds=["entrances_smoke"], reds=["entrances_smoke"])
        code, said = self.check()
        self.assertEqual(code, 0, said)
        self.assertIn("CONTAINS fix/doors", said)
        self.assertIn("NEEDS BAKE (bake data/world: stale from land); waiting for the package's bake: entrances_smoke", said)

    def test_a_needs_bake_red_in_a_test_main_lacks_is_the_branchs_own(self):
        (self.repo / "tests").mkdir()
        (self.repo / "tests/ways_climb_smoke.gd").write_text("extends SceneTree\n")
        (self.repo / "tests/ways_climb_smoke.gd.uid").write_text("uid://w\n")
        self.commit("the branch adds a map-tier smoke")
        for main_known in (True, False):
            self.record(needs_bake="bake data/world: stale from land", bake_reds=["ways_climb_smoke"],
                        reds=["ways_climb_smoke"], own_reds=["ways_climb_smoke"], new_reds=["ways_climb_smoke"] if main_known else [], main_known=main_known)
            code, said = self.check("--no-fetch")
            self.assertEqual(code, 0, said)
            self.assertNotIn("beyond main's", said)
            self.assertIn("the branch's own new test(s), red until the bake (main does not have them yet): ways_climb_smoke", said)
        self.record(reds=["ways_climb_smoke"], new_reds=["ways_climb_smoke"])
        self.assertIn("red(s) main does not share: ways_climb_smoke", self.check("--no-fetch")[1])
        self.record(needs_bake="stale", bake_reds=["other_smoke"], reds=["other_smoke"], main_known=False)
        self.assertIn("no stored result of main at the branch base for: other_smoke", self.check("--no-fetch")[1])


    def test_a_branch_its_record_hands_over_needs_a_fixes_or_root_trailer_naming_the_ticket(self):
        """FIX.1189: a ticket at stage gate whose branch carried its id in the subject only landed and stayed at gate."""
        for name in ("land_stages.py", "task_index.py", "verification_routes.py", "request_cameras.py", "indemma_libs.py", "trailers.py"):
            shutil.copy2(REAL / "tools" / name, self.repo / "tools" / name)
        record = write_record(self.repo, "FIX.5", "Handed over on feat/x")
        record.write_text(record.read_text().replace('area: "fix"', 'area: "fix"\nstage: "gate"\nbranch: "feat/x"', 1))
        self.record()
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("handed over for FIX.5", said)
        for trailer in ("Fixes: FIX.5", "Root: FIX.5"):
            self.git("commit", "-q", "--amend", "-m", f"FIX.5 work\n\nChangelog: Work (FIX.5)\n{trailer}")
            self.record()
            code, said = self.check()
            self.assertEqual(code, 0, said)

if __name__ == "__main__":
    unittest.main()
