"""The one lock order (tools/package_locks.sh): a landing package takes the bake lock BEFORE it is a package, so that
a bake from outside that holds a lock and needs a Godot slot can never wait for the package while the package waits for the lock
(2026-11-14 and again 2026-11-15, on a worktree with the holder exception). `sleep` and `sh` stand in for Godot and the bake.

    python3 -m unittest tests.test_package_locks        (or tests/run_all.sh python_unittests)
"""
import fcntl
import os
import shutil
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent / "tools"
SLOT = str(TOOLS / "godot_slot.sh")
LOCKS = str(TOOLS / "package_locks.sh")


class PackageLocks(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="package-locks-test-"))
        self.slots = self.root / "slots"
        self.slots.mkdir()
        self.bake = self.root / "bake.lock"
        self.conf = self.root / "machine.conf"
        self.conf.write_text("GODOT_SLOTS=1\n")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GODOT_SLOT", "MUME_MACHINE", "STAGGER", "BAKE_LOCK"))}
        self.env.update(GODOT_SLOT_DIR=str(self.slots), MUME_MACHINE_CONF=str(self.conf), GODOT_SLOT_LOAD="100000",
                        GODOT_SLOT_MEM_GB="0", GODOT_SLOT_GB="0", STAGGER="0", GODOT_SLOT_POLL="0.1", GODOT_SLOT_WAIT="30",
                        BAKE_LOCK=str(self.bake), PACKAGE_LOCK_WAIT="30")
        self.started = []

    def tearDown(self):
        for p in self.started:
            if p.poll() is None:
                p.kill()
            p.wait()
            for s in (p.stdout, p.stderr):
                if s:
                    s.close()
        shutil.rmtree(self.root, ignore_errors=True)

    def start(self, *command, **env):
        p = subprocess.Popen(list(command), env={**self.env, **env}, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.started.append(p)
        return p

    def package(self, seconds="1"):
        return self.start(LOCKS, SLOT, "--package=pkg", "sleep", seconds)

    def lock_free(self, path):
        fd = os.open(path, os.O_RDWR | os.O_CREAT)
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return True
        except OSError:
            return False
        finally:
            os.close(fd)

    def test_a_package_does_not_go_live_while_a_bake_holds_the_lock_and_that_bake_gets_its_slot(self):
        bake = self.start("flock", str(self.bake), "sh", "-c", f"{SLOT} sleep 1; sleep 1; {SLOT} sleep 1")
        deadline = time.time() + 10
        while self.lock_free(self.bake):
            self.assertLess(time.time(), deadline, "the bake never took its lock")
            time.sleep(0.05)
        package = self.package()
        time.sleep(0.8)
        self.assertFalse((self.slots / "package").exists(), "the package went live while a bake held the lock")
        out, err = bake.communicate(timeout=30)
        self.assertEqual(bake.returncode, 0, err)
        out, err = package.communicate(timeout=30)
        self.assertEqual(package.returncode, 0, err)
        self.assertIn("waiting for the bake lock", err)

    def test_inside_the_package_the_lock_is_held_and_release_takes_none(self):
        script = f'echo "held=$BAKE_LOCK_HELD"; test -e "{self.slots}/package" && echo marked'
        package = self.start(LOCKS, SLOT, "--package=pkg", "sh", "-c", script)
        out, err = package.communicate(timeout=30)
        self.assertEqual(package.returncode, 0, err)
        self.assertIn("held=1", out)
        self.assertIn("marked", out)

    def test_an_outsider_cannot_take_the_lock_while_a_package_runs_and_gets_it_after(self):
        package = self.package("2")
        deadline = time.time() + 10
        while not (self.slots / "package").exists():
            self.assertLess(time.time(), deadline)
            time.sleep(0.05)
        self.assertFalse(self.lock_free(self.bake))
        package.communicate(timeout=30)
        self.assertTrue(self.lock_free(self.bake))

    def test_no_tool_takes_a_lock_nothing_else_holds(self):
        import re
        found = []
        for base in ("tools", "bake"):
            for here, _dirs, files in os.walk(TOOLS.parent / base):
                for name in files:
                    path = os.path.join(here, name)
                    if name.endswith((".sh", ".py")) and re.search(r"props-bake\.lock|PROPS_BAKE_LOCK", open(path, encoding="utf-8").read()):
                        found.append(os.path.relpath(path, TOOLS.parent))
        self.assertEqual(found, [], "the props bake is a release step under the bake lock: no props lock")


if __name__ == "__main__":
    unittest.main()
