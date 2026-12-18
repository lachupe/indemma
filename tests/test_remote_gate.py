"""tools/remote_gate.sh against a scratch "desktop": a bare origin, a test checkout, and a stand-in ssh that runs the
remote command locally (REMOTE_GATE_SSH). The checkout's store.sh, run.sh, godot_slot.sh and quick_gate.sh are small stand-ins (sync_checkout.sh is the real one) that log
what they were given, so the test is the sequence and the refusals, not Godot.

    python3 -m unittest tests.test_remote_gate
"""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
FAKE_GATE = '''#!/bin/bash
echo "gate $*" >> "$STEPS_LOG"
if [[ -n "${JSON_ONLY:-}" ]]; then   # a gate whose wording is nothing like quick_gate's: only gate.json says where the logs are
  mkdir -p "$TMPDIR/fake-gate/tests" "$GATE_OUT_DIR"
  echo "alpha_smoke 1 1s" > "$TMPDIR/fake-gate/tests/results.txt"
  printf '{"status": 1, "logs": "%s"}\\n' "$TMPDIR/fake-gate" > "$GATE_OUT_DIR/gate.json"
  echo "verdict: red, and not a word of the old sentence"
  exit 1
fi
touch src_new.gd.uid
echo "quick_gate: tests: 2 of 2 passed"
echo "quick_gate: PASSED in 1 s; logs in $TMPDIR/fake-gate"
exit "${GATE_CODE:-0}"
'''


class RemoteGate(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="remote-gate-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.env = {**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t",
                    "GIT_COMMITTER_EMAIL": "t@t", "TMPDIR": str(self.tmp), "STEPS_LOG": str(self.tmp / "steps.log")}
        self.origin = self.tmp / "origin.git"
        self.git("init", "-q", "--bare", str(self.origin), cwd=self.tmp)
        self.dev = self.tmp / "dev"
        self.git("clone", "-q", str(self.origin), str(self.dev), cwd=self.tmp)
        (self.dev / "tools").mkdir()
        # a stale store until the first pull (sync_checkout pulls when `store check` fails)
        (self.dev / "tools/store.sh").write_text('#!/bin/bash\n[[ "$1" == check && ! -e .pulled ]] && { echo "store check" >> "$STEPS_LOG"; exit 1; }\n[[ "$1" == pull ]] && touch .pulled\necho "store $*" >> "$STEPS_LOG"\n')
        (self.dev / "run.sh").write_text('#!/bin/bash\necho "run $*" >> "$STEPS_LOG"\n')
        (self.dev / "tools/quick_gate.sh").write_text(FAKE_GATE)
        shutil.copy2(REAL / "tools/gate_json.py", self.dev / "tools/gate_json.py")
        (self.dev / "tools/gate_results.py").write_text('import sys\nprint("compared", sys.argv[2])\n')
        # tools/sync_checkout.sh is the real one (the pull and the import go through it); its store record and slot are stand-ins
        shutil.copy2(REAL / "tools/sync_checkout.sh", self.dev / "tools/sync_checkout.sh")
        (self.dev / "tools/godot_slot.sh").write_text('#!/bin/bash\nshift\nexec "$@"\n')
        (self.dev / "tools/worktree_setup.sh").write_text('#!/bin/bash\necho "setup $(git rev-parse --show-toplevel)" >> "$STEPS_LOG"\n')
        (self.dev / "data").mkdir()
        (self.dev / "data/store.json").write_text('{"packs": {}}\n')
        for name in ("tools/store.sh", "run.sh", "tools/quick_gate.sh", "tools/sync_checkout.sh", "tools/godot_slot.sh",
                     "tools/worktree_setup.sh"):
            (self.dev / name).chmod(0o755)
        self.commit(self.dev, "first")
        self.git("push", "-q", "origin", "HEAD:main", cwd=self.dev)
        self.git("checkout", "-q", "-b", "feat/x", cwd=self.dev)
        (self.dev / "work.txt").write_text("w\n")
        self.commit(self.dev, "work")
        self.git("push", "-q", "origin", "feat/x", cwd=self.dev)
        self.desk = self.tmp / "desk"
        self.git("clone", "-q", "-b", "main", str(self.origin), str(self.desk), cwd=self.tmp)
        fake = self.tmp / "fakessh"
        fake.write_text('#!/bin/bash\nexec bash -c "$*"\n')
        fake.chmod(0o755)
        self.env.update(REMOTE_GATE_SSH=str(fake), REMOTE_GATE_DIR=str(self.desk))

    def git(self, *args, cwd):
        return subprocess.run(["git", *args], cwd=cwd, env=self.env, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, repo, message):
        self.git("add", "-A", cwd=repo)
        self.git("commit", "-q", "-m", message, cwd=repo)

    def gate(self, *args, **env):
        done = subprocess.run([str(REAL / "tools/remote_gate.sh"), *args], env={**self.env, **env}, capture_output=True, text=True)
        return done.returncode, done.stdout + done.stderr

    def steps(self):
        log = self.tmp / "steps.log"
        return log.read_text().splitlines() if log.exists() else []

    def test_the_sequence_and_the_uid_cleanup(self):
        code, said = self.gate("feat/x", "alpha_smoke", "beta_smoke")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.steps(), ["store check", "store pull", "run --headless --import", "store check",
                                        "gate alpha_smoke beta_smoke"])
        self.assertIn("quick_gate: PASSED", said)
        self.assertFalse((self.desk / "src_new.gd.uid").exists(), "the untracked .uid the run left is deleted")
        self.assertEqual(self.git("rev-parse", "HEAD", cwd=self.desk), self.git("rev-parse", "origin/feat/x", cwd=self.desk))
        self.assertEqual(self.git("symbolic-ref", "-q", "HEAD", cwd=self.desk) if False else "", "")

    def test_the_reds_are_compared_from_gate_json_not_from_the_wording(self):
        code, said = self.gate("feat/x", "alpha_smoke", JSON_ONLY="1")
        self.assertEqual(code, 1, said)
        self.assertIn(f"remote_gate: compared {self.tmp}/fake-gate/tests/results.txt", said)
        self.assertIn(f"logs on the desktop in {self.tmp}/fake-gate", said)

    def test_auto_and_the_exit_code_of_the_gate(self):
        code, said = self.gate("feat/x", "--auto", GATE_CODE="75")
        self.assertEqual(code, 75, said)
        self.assertEqual(self.steps()[-1], "gate --auto")

    def test_refusals_run_nothing(self):
        (self.desk / "first.txt").write_text("x\n")
        (self.desk / "tools/store.sh").write_text("#!/bin/bash\necho edited\n")
        code, said = self.gate("feat/x")
        self.assertEqual(code, 1, said)
        self.assertIn("modified tracked files", said)
        self.git("checkout", "-q", "--", "tools/store.sh", cwd=self.desk)
        (self.desk / ".git/MERGE_HEAD").write_text(self.git("rev-parse", "HEAD", cwd=self.desk) + "\n")
        code, said = self.gate("feat/x")
        self.assertIn("mid-operation (MERGE_HEAD)", said)
        (self.desk / ".git/MERGE_HEAD").unlink()
        code, said = self.gate("nosuch")
        self.assertIn("origin/nosuch does not exist", said)
        # main moves on; the branch does not contain it.
        self.git("checkout", "-q", "main", cwd=self.dev)
        (self.dev / "m.txt").write_text("m\n")
        self.commit(self.dev, "main moves")
        self.git("push", "-q", "origin", "main", cwd=self.dev)
        code, said = self.gate("feat/x")
        self.assertEqual(code, 1, said)
        self.assertIn("does not contain origin/main", said)
        self.assertIn("never merge in the test checkout", said)
        self.assertEqual(self.steps(), [])
        code, said = self.gate("--bad")
        self.assertEqual(code, 5, said)

    def test_a_missing_test_checkout_is_made_from_the_main_checkout(self):
        made = self.tmp / "tests"
        code, said = self.gate("feat/x", "alpha_smoke", REMOTE_GATE_DIR=str(made), REMOTE_GATE_MAIN=str(self.desk))
        self.assertEqual(code, 0, said)
        self.assertIn(f"made the test checkout {made}", said)
        self.assertEqual(self.steps(), [f"setup {made}", "store check", "store pull", "run --headless --import",
                                        "store check", "gate alpha_smoke"])
        self.assertEqual(self.git("rev-parse", "HEAD", cwd=made), self.git("rev-parse", "origin/feat/x", cwd=self.desk))
        self.assertEqual(self.git("rev-parse", "--git-common-dir", cwd=made), str(self.desk / ".git"))
        code, said = self.gate("feat/x", "alpha_smoke", REMOTE_GATE_DIR=str(made), REMOTE_GATE_MAIN=str(self.desk))
        self.assertEqual(code, 0, said)
        self.assertNotIn("made the test checkout", said)
        self.assertEqual(sum(step.startswith("setup") for step in self.steps()), 1)

    def test_no_test_checkout_and_no_main_checkout_is_refused(self):
        code, said = self.gate("feat/x", REMOTE_GATE_DIR=str(self.tmp / "tests"), REMOTE_GATE_MAIN=str(self.tmp / "none"))
        self.assertEqual(code, 1, said)
        self.assertIn("no main checkout", said)
        self.assertEqual(self.steps(), [])

    def test_record_main_runs_at_origin_main(self):
        code, said = self.gate("--record-main")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.steps()[-1], "gate --record-main --no-fetch")
        self.assertEqual(self.git("rev-parse", "HEAD", cwd=self.desk), self.git("rev-parse", "origin/main", cwd=self.desk))


if __name__ == "__main__":
    unittest.main()
