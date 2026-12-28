"""A detached job holds none of its starter's locks (FIX.427: land.sh's landing-queue lock, fd 9, rode into sync_checkout.sh's
background import and deadlocked the landing queue for 40 min, 2026-11-09). tools/lib/detach.sh's detach() is the one way tools/
starts a detached job; this checks the rule on a real flock and forbids setsid/nohup in tools/ elsewhere.

    python3 -m unittest tests.test_detach
"""
import fcntl
import os
import re
import subprocess
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HELPER = os.path.join(ROOT, "tools", "lib", "detach.sh")
# Not detached jobs: a foreground process group the caller waits on and kills (headless_gpu_run.sh), the verifier's own
# runner (it closes its lock, 8>&-, and is waited on), and comments.
ALLOWED = {"tools/headless_gpu_run.sh", "tools/verifier.sh", "tools/lib/detach.sh"}
WAITED_ON = {("tools/land.sh", """setsid bash -c 'tools/store.sh upload-world' > "$store_upload_log" 2>&1 < /dev/null 8>&- 9>&- &""")}


class Detach(unittest.TestCase):
    def test_a_detached_job_does_not_hold_the_starters_lock(self):
        with tempfile.TemporaryDirectory() as scratch:
            lock, mark = os.path.join(scratch, "queue.lock"), os.path.join(scratch, "started")
            script = ('exec 9>>"$1"; flock -n 9 || exit 3; source "$2"; '
                      'detach bash -c \'touch "$0"; sleep 5\' "$3" > /dev/null 2>&1; exit 0')
            subprocess.run(["bash", "-c", script, "starter", lock, HELPER, mark], check=True, timeout=10)
            deadline = time.time() + 5
            while not os.path.exists(mark) and time.time() < deadline:
                time.sleep(0.05)
            self.assertTrue(os.path.exists(mark), "the detached job did not start")
            with open(lock, "a") as handle:  # the job still sleeps; its starter has exited
                try:
                    fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    self.fail("the detached job still holds the starter's lock (an inherited descriptor)")

    def test_a_detached_job_leaves_its_starters_cgroup(self):
        scope = subprocess.run(["bash", "-c", 'source "$1"; detach_scope', "probe", HELPER],
                               capture_output=True, text=True, check=True).stdout
        if not scope:
            self.skipTest("no lingering systemd user manager on this machine")
        with tempfile.TemporaryDirectory() as scratch:
            mark = os.path.join(scratch, "cgroup")
            script = 'source "$1"; detach bash -c \'cat /proc/self/cgroup > "$0.tmp"; mv "$0.tmp" "$0"; sleep 2\' "$2"'
            subprocess.run(["bash", "-c", script, "starter", HELPER, mark], check=True, timeout=10)
            deadline = time.time() + 5
            while not os.path.exists(mark) and time.time() < deadline:
                time.sleep(0.05)
            with open(mark) as job, open("/proc/self/cgroup") as starter:
                self.assertNotEqual(job.read(), starter.read(),
                                    "a restart of the starter's service would kill this job")

    def test_no_tool_detaches_by_hand(self):
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "tools")):
            for name in files:
                if not name.endswith(".sh"):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT)
                if rel in ALLOWED:
                    continue
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        code = line.split("#", 1)[0]
                        if re.search(r"\b(setsid|nohup)\b", code) and (rel, code.strip()) not in WAITED_ON:
                            found.append("%s:%d" % (rel, number))
        self.assertEqual(found, [], "start a detached job with tools/lib/detach.sh's detach()")


if __name__ == "__main__":
    unittest.main()
