# guards: tools/py_tests.sh tests/python_test_timeout.py tools/python_test_timeout.py
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import status_store  # noqa: E402


class PythonTestTimeout(unittest.TestCase):
    def setUp(self):
        scratch = self.enterContext(tempfile.TemporaryDirectory())
        self.repo = Path(scratch)
        for name in ("tools/py_tests.sh", "tests/python_test_timeout.py", "tools/python_test_timeout.py", "tools/machine.sh", "tools/lib/machine.sh",
                     "tools/status_store.py", "tools/status_harnesses.py", "tools/part_cache.py", "tools/test_cache.py"):
            path = self.repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, path)
        self.tests = self.repo / "tests"
        self.out = self.repo / "out"
        slot = self.repo / "tools/godot_slot.sh"
        slot.write_text('#!/bin/sh\nsleep "$FAKE_SLOT_WAIT"\nexec timeout "$GODOT_SLOT_TIMEOUT" "$@"\n')
        slot.chmod(0o755)

    def run_module(self, lines, slot_wait="0"):
        (self.tests / "test_example.py").write_text(lines)
        env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        env.update(GIT_CEILING_DIRECTORIES=str(self.repo.parent), MUME_MACHINE_CONF=str(self.repo / "machine.conf"),
                   SCRATCH=str(self.repo), PYTHON_JOBS="1", PY_TEST_TIMEOUT="1", NICE="0", FAKE_SLOT_WAIT=slot_wait,
                   GODOT_SLOT_TIMEOUT="")
        return subprocess.run(["tools/py_tests.sh", str(self.out), "test_example.py"], cwd=self.repo, env=env,
                              capture_output=True, text=True, timeout=15)

    def test_board_and_actor_are_local_to_each_fixture(self):
        inherited = dict.fromkeys(status_store.BOARD_ENV, "parent")
        with patch.dict(os.environ, inherited):
            done = self.run_module(f"""import os
import unittest

class Example(unittest.TestCase):
    def test_parent_context(self):
        self.assertFalse(set({list(inherited)!r}).intersection(os.environ))
""")
        self.assertEqual(done.returncode, 0, (self.out / "test_example.py.log").read_text())

    def test_waiting_for_a_slot_does_not_spend_the_modules_timeout(self):
        done = self.run_module("""# runs: godot
import unittest
from tools.python_test_timeout import run_godot

class Example(unittest.TestCase):
    def test_slot_command(self):
        run_godot(["tools/godot_slot.sh", "true"], check=True)
""", slot_wait="2")
        log = (self.out / "test_example.py.log").read_text()
        self.assertEqual(done.returncode, 0, log)
        self.assertIn("Ran 1 test", log)

    def test_python_hang_after_the_slot_call_is_still_a_timeout(self):
        done = self.run_module("""# runs: godot
import time
import unittest
from tools.python_test_timeout import run_godot

class Example(unittest.TestCase):
    def test_python_hang(self):
        run_godot(["tools/godot_slot.sh", "echo", "slot command finished"], check=True)
        time.sleep(20)
""", slot_wait="2")
        log = (self.out / "test_example.py.log").read_text()
        self.assertEqual(done.returncode, 1, log)
        self.assertIn("slot command finished", log)
        self.assertEqual((self.out / "killed.txt").read_text(), "test_example.py 124\n")

    def test_a_slotted_command_has_its_own_run_timeout(self):
        done = self.run_module("""# runs: godot
import unittest
from tools.python_test_timeout import run_godot

class Example(unittest.TestCase):
    def test_slot_command(self):
        self.assertEqual(run_godot(["tools/godot_slot.sh", "sleep", "20"]).returncode, 124)
""")
        log = (self.out / "test_example.py.log").read_text()
        self.assertEqual(done.returncode, 0, log)
        self.assertIn("Ran 1 test", log)
