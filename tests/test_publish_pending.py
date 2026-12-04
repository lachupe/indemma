"""tools/publish_pending.sh (FIX.671), the step tools/land_package.sh --resume runs before its sync: a verified world whose store
push failed is pushed again and its record committed; a world that is not one bake, or whose inputs changed, is never sent; a push
that fails again stops with nothing committed. Run in a disposable repository with stand-in store and planner commands."""
# guards: tools/land_package.sh
import os
import shutil
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

STUB = """import os, sys
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
code = int(open(os.path.join(here, "codes", "%s")).read())
print("%s says %%d" %% code)
sys.exit(code)
"""


class PublishPending(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = self.tmp.name
        for folder in ("tools", "bake", "codes", "data"):
            os.makedirs(os.path.join(self.dir, folder))
        shutil.copy2(os.path.join(ROOT, "tools", "publish_pending.sh"), os.path.join(self.dir, "tools"))
        self.put("tools/store_check.py", STUB % ("pending", "world-pending"))
        self.put("bake/stale.py", STUB % ("stale", "stale"))
        self.put("tools/store_paths.py", "import sys\nsys.exit(1)\n")
        self.put("tools/store.sh", "#!/usr/bin/env bash\ncode=$(cat codes/push)\n(( code == 0 )) && echo '{\"world\": \"new\"}' > data/store.json\n"
                                   "echo \"push $*\"; exit $code\n", mode=0o755)
        # the release verify (FIX.852): records its words; passing, it stamps the world (world-pending then says 0)
        self.put("bake/release.sh", "#!/usr/bin/env bash\necho \"release $*\" >> codes/release-calls\ncode=$(cat codes/release)\n"
                                    "(( code == 0 )) && echo 0 > codes/pending\nexit $code\n", mode=0o755)
        self.put("data/store.json", '{"world": "old"}\n')
        for args in (("init", "-q"), ("config", "user.name", "t"), ("config", "commit.gpgsign", "false"), ("add", "-A"),
                     ("-c", "user.email=t@e", "commit", "-qm", "base")):
            subprocess.run(["git", *args], cwd=self.dir, check=True, capture_output=True)

    def put(self, rel, text, mode=None):
        with open(os.path.join(self.dir, rel), "w") as handle:
            handle.write(text)
        if mode:
            os.chmod(os.path.join(self.dir, rel), mode)

    def go(self, pending, stale=0, push=0, release=0):
        for name, code in (("pending", pending), ("stale", stale), ("push", push), ("release", release)):
            self.put("codes/" + name, str(code))
        done = subprocess.run([os.path.join(self.dir, "tools", "publish_pending.sh"), "s1"], cwd=self.dir, capture_output=True, text=True)
        log = subprocess.run(["git", "log", "--format=%s"], cwd=self.dir, capture_output=True, text=True).stdout.split("\n")
        return done.returncode, done.stdout + done.stderr, [line for line in log if line]

    def test_a_verified_world_is_pushed_again_and_recorded(self):
        code, out, log = self.go(pending=0)
        self.assertEqual(code, 0, out)
        self.assertIn("push --take-mine --only=world", out)
        self.assertIn("resumed push", log[0])

    def test_a_push_that_fails_again_stops_with_nothing_committed(self):
        code, out, log = self.go(pending=0, push=1)
        self.assertEqual(code, 1, out)
        self.assertEqual(log, ["base"])

    def test_a_mixed_world_or_a_changed_input_is_never_sent(self):
        for pending, stale in ((3, 0), (0, 1), (0, 3)):
            code, out, log = self.go(pending=pending, stale=stale)
            self.assertEqual(code, 0, out)
            self.assertNotIn("push --take-mine", out)
            self.assertIn("not sent", out)
            self.assertEqual(log, ["base"])

    def release_calls(self):
        path = os.path.join(self.dir, "codes", "release-calls")
        return open(path).read().splitlines() if os.path.exists(path) else []

    def test_an_unverified_fresh_world_is_verified_here_then_published(self):
        """FIX.852 (the doors package): a resume after a failed release verify, inputs unchanged, runs the verify itself and
        publishes the verified world; no hand-run release.sh."""
        code, out, log = self.go(pending=4)
        self.assertEqual(code, 0, out)
        calls = self.release_calls()
        self.assertEqual(len(calls), 1, calls)
        # the verify only: from step 10, no push, and (FIX.900) no keep folder that would push a release's keep out
        for word in ("--run", "--no-push", "--from=10", "--no-keep"):
            self.assertIn(word, calls[0].split())
        self.assertIn("the release verify here", out)
        self.assertIn("push --take-mine --only=world", out)
        self.assertIn("resumed push", log[0])

    def test_an_unverified_world_whose_verify_fails_again_stops_the_package(self):
        """FIX.686: a world no passed release verify stamped never goes on to land as a fresh world."""
        code, out, log = self.go(pending=4, release=1)
        self.assertEqual((code, log), (2, ["base"]), out)
        self.assertNotIn("push --take-mine", out)
        self.assertIn("stops", out)

    def test_a_release_that_did_not_run_its_verify_is_named_by_its_exit(self):
        """FIX.900: release.sh refused (75 beside a package, 5 usage) is not a failed verify; the stop names the code."""
        for refused in (5, 75):
            code, out, log = self.go(pending=4, release=refused)
            self.assertEqual((code, log), (2, ["base"]), out)
            self.assertIn("release.sh exit %d" % refused, out)
        code, out, _log = self.go(pending=4, release=1)
        self.assertNotIn("release.sh exit", out)

    def test_an_unverified_stale_world_is_left_to_the_landing_bake(self):
        """FIX.852: the fix branch changed an input: nothing verified or sent here; land.sh --bake bakes the stale stages
        and runs the verify (exit 0: the package goes on)."""
        code, out, log = self.go(pending=4, stale=1)
        self.assertEqual((code, log), (0, ["base"]), out)
        self.assertEqual(self.release_calls(), [])
        self.assertNotIn("push --take-mine", out)
        self.assertIn("land.sh --bake bakes the stale stages and verifies", out)

    def test_a_record_commit_that_fails_is_loud(self):
        """FIX.686 (review): a failing git commit of the record is an error (exit 3), not "unchanged"."""
        self.put(".git/hooks/pre-commit", "#!/bin/sh\nexit 1\n", mode=0o755)
        code, out, log = self.go(pending=0)
        self.assertEqual((code, log), (3, ["base"]), out)
        self.assertIn("commit of data/store.json failed", out)

    def test_a_recorded_world_sends_nothing(self):
        code, out, log = self.go(pending=1)
        self.assertEqual((code, log), (0, ["base"]))
        self.assertIn("nothing to send", out)


if __name__ == "__main__":
    unittest.main()
