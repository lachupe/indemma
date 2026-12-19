import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAMED = re.search(r"python3 -m (bake\.[\w.]+) judge found_flags", (ROOT / "tools/land_package.sh").read_text()).group(1)
from tests.status_support import ROOT as STATUS_ROOT

REAL = ("tools/land_package.sh", "tools/lib/machine.sh", "tools/lib/job.sh", "tools/lib/detach.sh", "tools/status_store.py")
REAL = tuple(dict.fromkeys((*REAL, *(str(path.relative_to(STATUS_ROOT)) for path in (STATUS_ROOT / "tools").glob("status*.py")))))
STORE_PATHS = """import os, sys
print({"storage": os.environ["STUB_STORAGE"], "map": os.environ["STUB_MAP"]}.get(sys.argv[1], ""))
"""
STEP = '#!/usr/bin/env bash\necho "{name}" >> "$CALLS"\n{body}\n'
STUBS = {
    "tools/status.py": 'import sys\nprint(" ".join(sys.argv[1:]))\n',
    "tools/sync_checkout.sh": STEP.format(name="sync", body=""),
    "tools/place_by_hand.py": 'import os\nopen(os.environ["CALLS"], "a").write("specs\\n")\n',
    "tools/godot_slot.sh": '#!/usr/bin/env bash\nexec "$@"\n',
    "run.sh": '#!/usr/bin/env bash\n[[ " $* " != *" run "* ]] || echo found >> "$CALLS"\necho "found: 0 flagged entries"\n',
    "tools/preflight.sh": STEP.format(name="preflight", body='[[ ! -e "$STUB_PREFLIGHT_RED" ]]'),
    "tools/land.sh": STEP.format(name="land", body='[[ ! -e "$STUB_LAND_RED" ]]'),
    "tools/publish_pending.sh": STEP.format(name="publish", body='echo "publish: nothing to send"'),
    "tools/worktree_setup.sh": "#!/usr/bin/env bash\n",
    "tools/land_stages.py": (
        'import os, sys\n'
        'if sys.argv[1:2] == ["mark"]:\n'
        '    sys.exit(0)\n'
        'branch = next(a.split("=", 1)[1] for a in sys.argv if a.startswith("--branch="))\n'
        'if branch in os.environ.get("STUB_UNTRAILED_ERROR", "").split():\n'
        '    print(f"untrailed crashed (stub: {branch})", file=sys.stderr)\n'
        '    sys.exit(1)\n'
        'if branch in os.environ.get("STUB_UNTRAILED", "").split():\n'
        '    print(f"the branch is handed over for FIX.5 (stub: {branch})")\n'
        '    sys.exit(3)\n'
    ),
    "bake/layout_py/__init__.py": "",
    "bake/layout_py/found_fresh.py": (
        'import os, sys\n'
        'if "--authoring-paths" in sys.argv:\n'
        '    if os.path.exists(os.environ.get("STUB_PATHS_RED", "")):\n'
        '        sys.exit(1)\n'
        '    if os.path.exists(os.environ.get("STUB_PATHS_EMPTY", "")):\n'
        '        sys.exit(0)\n'
        '    print("\\n".join(("data/overlays", "tools/place_by_hand", "tools/found_gd", "data/world/rule_settings.json")))\n'
        'else:\n'
        '    print("against the map: fresh")\n'
    ),
    "bake/layout_py/found_review.py": (
        'import os, sys\n'
        'if os.path.exists(os.environ.get("STUB_ACCEPT_RED", "")):\n'
        '    sys.exit(1)\n'
    ),
}
BANDS = 'import sys\nprint("ok:   " + sys.argv[-1].split("=", 1)[1])\n'



def git(cwd, *args):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True).stdout.strip()


class LandPackage(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="land-package-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.origin = self.tmp / "origin.git"
        git(self.tmp, "init", "-q", "--bare", "-b", "main", str(self.origin))
        self.home = self.tmp / "home"
        git(self.tmp, "clone", "-q", str(self.origin), str(self.home))
        git(self.home, "checkout", "-q", "-b", "main")
        for name in REAL:
            self.put(self.home, name, (ROOT / name).read_text())
        self.put(self.home, "tools/store_paths.py", STORE_PATHS)
        for name, text in STUBS.items():
            self.put(self.home, name, text)
        parts = NAMED.split(".")
        for depth in range(1, len(parts)):
            self.put(self.home, "/".join(parts[:depth]) + "/__init__.py", "")
        self.put(self.home, "/".join(parts) + ".py", BANDS)
        self.put(self.home, ".gitignore", "__pycache__/\n")
        self.commit(self.home, "landing tools")
        git(self.home, "push", "-q", "origin", "main")
        self.wt = self.tmp / "landing"
        git(self.home, "worktree", "add", "-q", "-b", "land-seat", str(self.wt), "origin/main")
        self.calls = self.tmp / "calls.log"
        self.storage = self.tmp / "storage"
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "GODOT_SLOT", "MUME_", "LAND_", "BAKE_"))}
        self.env.update(GODOT_SLOT_PACKAGE="1", ROLE="integrator", MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
                        JOBS_DIR=str(self.tmp / "jobs"), LAND_WORKTREE=str(self.wt), STUB_STORAGE=str(self.storage),
                        STUB_MAP=str(self.tmp / "map.xml"), CALLS=str(self.calls), STUB_PREFLIGHT_RED=str(self.tmp / "preflight-red"),
                        STUB_LAND_RED=str(self.tmp / "land-red"), STUB_ACCEPT_RED=str(self.tmp / "accept-red"),
                        STUB_PATHS_RED=str(self.tmp / "paths-red"), STUB_PATHS_EMPTY=str(self.tmp / "paths-empty"),
                        GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
                        GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")

    def put(self, repo, name, text):
        path = repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
        if name.endswith(".sh"):
            path.chmod(0o755)

    def commit(self, repo, message):
        git(repo, "add", "-A")
        git(repo, "commit", "-qm", message)

    def branch(self, name, **files):
        work = self.tmp / ("branch-" + name.replace("/", "-"))
        if not work.exists():
            git(self.home, "worktree", "add", "-q", "-b", name, str(work), "origin/main")
        for path, text in files.items():
            self.put(work, path, text)
        self.commit(work, "change on " + name)
        git(work, "push", "-q", "origin", name)
        return work

    def moving_branch(self):
        work = self.tmp / "branch-move"
        git(self.home, "worktree", "add", "-q", "-b", "feat/move", str(work), "origin/main")
        (work / "bake/moved").mkdir()
        git(work, "mv", "/".join(NAMED.split(".")) + ".py", "bake/moved/count_bands.py")
        self.put(work, "bake/moved/__init__.py", "")
        tool = work / "tools/land_package.sh"
        tool.write_text(tool.read_text().replace(f"python3 -m {NAMED} ", "python3 -m bake.moved.count_bands "))
        self.put(work, "data/overlays/edit.json", "{}\n")
        self.commit(work, "move count_bands")
        git(work, "push", "-q", "origin", "feat/move")

    def run_package(self, *args):
        self.calls.write_text("")
        done = subprocess.run(["bash", str(self.home / "tools/land_package.sh"), *args], cwd=self.home, env=self.env,
                              capture_output=True, text=True, timeout=120)
        return done, self.calls.read_text().split()

    def test_after_the_merge_the_merged_trees_own_tool_runs_every_step(self):
        self.moving_branch()
        done, calls = self.run_package("pkg", "--alone", "feat/move")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["sync", "specs", "found", "preflight", "land"])
        steps = (self.storage / "packages/pkg/steps.log").read_text()
        self.assertIn("ok:   found diff: 0 flagged entries", steps)
        self.assertIn("LANDED", steps)
        self.assertIn("notify package coordinator: package pkg ENDED, landed", done.stdout)

    def test_a_resume_starts_at_the_failed_phase_when_the_merge_brings_nothing(self):
        self.branch("feat/a", **{"data/overlays/a.json": "{}\n"})
        (self.tmp / "preflight-red").touch()
        done, calls = self.run_package("pkg", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, ["sync", "specs", "found", "preflight"])
        self.assertIn("notify package coordinator: package pkg ENDED, FAILED", done.stdout)
        self.assertEqual((self.storage / "packages/pkg/failed-phase").read_text().strip(), "preflight")
        (self.tmp / "preflight-red").unlink()
        done, calls = self.run_package("--resume", "pkg")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["preflight", "land"])

    def test_a_resume_whose_merge_brings_new_commits_runs_the_phases_again(self):
        self.branch("feat/a", **{"data/overlays/a.json": "{}\n"})
        (self.tmp / "land-red").touch()
        done, calls = self.run_package("pkg", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, ["sync", "specs", "found", "preflight", "land"])
        (self.tmp / "land-red").unlink()
        self.branch("feat/a", **{"data/overlays/a.json": '{"fixed": 1}\n'})
        done, calls = self.run_package("--resume", "pkg", "feat/a")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["publish", "sync", "specs", "found", "preflight", "land"])

    def test_a_resume_after_a_failed_landing_with_nothing_new_lands_only(self):
        self.branch("feat/a", **{"notes.md": "n\n"})
        (self.tmp / "land-red").touch()
        done, calls = self.run_package("pkg", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        (self.tmp / "land-red").unlink()
        done, calls = self.run_package("--resume", "pkg")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls, ["publish", "land"])
        steps = (self.storage / "packages/pkg/steps.log").read_text()
        self.assertEqual(steps.count("RESUME at "), 1, "the hand-over to the merged tree's tool is no new attempt")

    def test_a_branch_handed_over_without_its_trailer_is_dropped_before_its_merge_and_on_a_resume(self):
        """FIX.1189: tools/land_stages.py untrailed (its rule: tests/test_landing.py) refuses the branch; the package goes on."""
        self.branch("feat/bare", **{"data/overlays/bare.json": "{}\n"})
        self.branch("feat/a", **{"data/overlays/a.json": "{}\n"})
        self.env["STUB_UNTRAILED"] = "feat/bare"
        (self.tmp / "land-red").touch()
        done, calls = self.run_package("pkg", "--alone", "feat/bare", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        steps = (self.storage / "packages/pkg/steps.log").read_text()
        self.assertIn("DROPPED feat/bare: the branch is handed over for FIX.5 (stub: feat/bare)", steps)
        merged = git(self.wt, "log", "--format=%s", "land/pkg")
        self.assertIn("change on feat/a", merged)
        self.assertNotIn("change on feat/bare", merged)
        (self.tmp / "land-red").unlink()
        self.branch("feat/bare", **{"data/overlays/bare.json": '{"more": 1}\n'})
        done, calls = self.run_package("--resume", "pkg", "feat/bare")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertNotIn("change on feat/bare", git(self.wt, "log", "--format=%s", "land/pkg"))

    def test_moved_found_rule_or_rule_settings_triggers_phase_found(self):
        for rel in ("tools/found_gd/layout/example.gd", "data/world/rule_settings.json"):
            with self.subTest(rel=rel):
                branch = "feat/" + rel.replace("/", "-").replace(".", "-")
                self.branch(branch, **{rel: "changed\n"})
                done, calls = self.run_package("pkg-" + rel.split("/")[-1].split(".")[0], "--alone", branch)
                self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                self.assertIn("found", calls)

    def test_a_failed_found_accept_fails_the_landing(self):
        self.branch("feat/bad-accept", **{"data/overlays/a.json": "{}\n"})
        (self.tmp / "accept-red").touch()
        done, calls = self.run_package("pkg-bad-accept", "--alone", "feat/bad-accept")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual((self.storage / "packages/pkg-bad-accept/failed-phase").read_text().strip(), "found")
        self.assertNotIn("preflight", calls)

    def test_a_failed_or_empty_authoring_paths_fails_the_landing(self):
        self.branch("feat/bad-paths", **{"notes.md": "n\n"})
        for flag, pkg in (("paths-red", "pkg-paths-red"), ("paths-empty", "pkg-paths-empty")):
            with self.subTest(flag=flag):
                marker = self.tmp / flag
                marker.touch()
                try:
                    done, calls = self.run_package(pkg, "--alone", "feat/bad-paths")
                finally:
                    marker.unlink()
                self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
                self.assertEqual((self.storage / f"packages/{pkg}/failed-phase").read_text().strip(), "found")
                self.assertNotIn("preflight", calls)

    def test_origin_prefixed_branch_name_is_normalized_on_start_and_resume(self):
        self.branch("feat/a", **{"data/overlays/a.json": "{}\n"})
        (self.tmp / "land-red").touch()
        done, calls = self.run_package("pkg", "--alone", "origin/feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("change on feat/a", git(self.wt, "log", "--format=%s", "land/pkg"))
        (self.tmp / "land-red").unlink()
        self.branch("feat/fix", **{"data/overlays/fix.json": '{"ok": 1}\n'})
        done, calls = self.run_package("--resume", "pkg", "refs/remotes/origin/feat/fix")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("change on feat/fix", git(self.wt, "log", "--format=%s", "land/pkg"))
        self.assertEqual(calls, ["publish", "sync", "specs", "found", "preflight", "land"])

    def test_untrailed_unexpected_error_fails_fast_without_running_land(self):
        self.branch("feat/err", **{"notes.md": "e\n"})
        self.env["STUB_UNTRAILED_ERROR"] = "feat/err"
        done, calls = self.run_package("pkg-untrailed-err", "--alone", "feat/err")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-untrailed-err/steps.log").read_text()
        self.assertIn("feat/err: untrailed check failed (exit 1, trailers.log)", steps)
        self.assertNotIn("DROPPED", steps)

    def test_merge_error_without_conflicts_fails_fast_without_running_land(self):
        orphan = self.tmp / "branch-orphan"
        git(self.home, "worktree", "add", "-q", "--orphan", "-b", "feat/unrelated", str(orphan))
        self.put(orphan, "unrelated.txt", "orphan\n")
        self.commit(orphan, "unrelated root")
        git(orphan, "push", "-q", "origin", "feat/unrelated")
        done, calls = self.run_package("pkg-unrelated", "--alone", "feat/unrelated")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-unrelated/steps.log").read_text()
        self.assertIn("merge of origin/feat/unrelated failed without conflicts", steps)
        self.assertNotIn("DROPPED", steps)

    def test_nonexistent_branch_fails_fast_without_running_land(self):
        self.branch("feat/a", **{"notes.md": "a\n"})
        done, calls = self.run_package("pkg-missing", "--alone", "feat/a", "feat/does-not-exist")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-missing/steps.log").read_text()
        self.assertIn("branch origin/feat/does-not-exist does not exist", steps)
        self.assertNotIn("DROPPED", steps)

    def test_nonexistent_resume_branch_fails_fast_without_running_land(self):
        self.branch("feat/a", **{"notes.md": "a\n"})
        (self.tmp / "land-red").touch()
        done, _ = self.run_package("pkg-res-missing", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        (self.tmp / "land-red").unlink()
        done, calls = self.run_package("--resume", "pkg-res-missing", "feat/does-not-exist")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-res-missing/steps.log").read_text()
        self.assertIn("branch origin/feat/does-not-exist does not exist", steps)

    def test_conflicting_resume_branch_fails_fast_without_running_land(self):
        self.branch("feat/a", **{"shared.txt": "from-a\n"})
        (self.tmp / "land-red").touch()
        done, _ = self.run_package("pkg-res-conflict", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        (self.tmp / "land-red").unlink()
        self.branch("feat/conflict", **{"shared.txt": "from-conflict\n"})
        done, calls = self.run_package("--resume", "pkg-res-conflict", "feat/conflict")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-res-conflict/steps.log").read_text()
        self.assertIn("resume branch feat/conflict has unresolved conflicts in shared.txt", steps)

    def test_untrailed_unexpected_error_fails_fast_without_running_land(self):
        self.branch("feat/a", **{"notes.md": "a\n"})
        done, calls = self.run_package("pkg-untrailed-err", "--alone", "feat/a", STUB_UNTRAILED_ERROR="feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-untrailed-err/steps.log").read_text()
        self.assertIn("untrailed check failed (exit 1, trailers.log)", steps)
        self.assertNotIn("DROPPED", steps)

    def test_merge_error_without_conflicts_fails_fast(self):
        self.branch("feat/a", **{"notes.md": "a\n"})
        (self.wt / "notes.md").write_text("untracked blocker\n")
        done, calls = self.run_package("pkg-merge-err", "--alone", "feat/a")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        steps = (self.storage / "packages/pkg-merge-err/steps.log").read_text()
        self.assertIn("merge of origin/feat/a failed without conflicts (merge.log)", steps)
        self.assertNotIn("DROPPED", steps)


if __name__ == "__main__":
    unittest.main()
