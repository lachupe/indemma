"""FEAT.424/425: the releases Worker's own tests (services/releases-worker/test, node --test over a stand-in bucket)
run with the Python suite when node is on this machine; never the deployed Worker.

    python3 -m unittest tests.test_releases_worker        (or tests/run_all.sh python_unittests)
"""
# guards: services/releases-worker/src/index.js
import os
import shutil
import subprocess
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORKER = os.path.join(ROOT, "services", "releases-worker")


@unittest.skipUnless(shutil.which("node"), "no node")
class ReleasesWorkerTest(unittest.TestCase):
    def test_the_workers_own_tests_pass(self):
        tests = sorted(os.path.join("test", f) for f in os.listdir(os.path.join(WORKER, "test")) if f.endswith(".test.js"))
        result = subprocess.run(["node", "--test", *tests], cwd=WORKER, capture_output=True, text=True, timeout=120)
        self.assertEqual(result.returncode, 0, result.stdout[-3000:] + result.stderr[-2000:])


if __name__ == "__main__":
    unittest.main()
