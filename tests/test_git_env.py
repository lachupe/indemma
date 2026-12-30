"""A test process never reaches the repository its caller's git variables name (FIX.2230).

    python3 -m unittest tests.test_git_env
"""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAKES_A_REPOSITORY = (
    "import subprocess, sys, tests\n"
    "subprocess.run(['git', 'init', '-q', '.'], cwd=sys.argv[1], check=True)\n"
    "subprocess.run(['git', 'config', 'user.name', 'throwaway'], cwd=sys.argv[1], check=True)\n")


def git(cwd: Path, *args: str) -> str:
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True).stdout


class GitEnv(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.named = Path(folder.name) / "named"
        self.throwaway = Path(folder.name) / "throwaway"
        self.named.mkdir()
        self.throwaway.mkdir()
        git(self.named, "init", "-q")
        self.config = self.named / ".git/config"
        self.before = self.config.read_bytes()

    def run_named(self, *command: str) -> None:
        env = {**os.environ, "GIT_DIR": str(self.named / ".git"), "GIT_WORK_TREE": str(self.throwaway)}
        done = subprocess.run([sys.executable, "-B", *command], cwd=ROOT, env=env, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_a_throwaway_repository_is_made_in_its_own_folder(self):
        self.run_named("-c", MAKES_A_REPOSITORY, str(self.throwaway))
        self.assertEqual(self.config.read_bytes(), self.before)
        self.assertEqual(git(self.throwaway, "config", "--local", "user.name").strip(), "throwaway")

    def test_a_module_that_writes_git_settings_leaves_the_named_repository(self):
        self.run_named("-m", "unittest", "tests.test_publish_pending")
        self.assertEqual(self.config.read_bytes(), self.before)

    def test_every_location_variable_of_git_is_dropped(self):
        names = [name for name in git(ROOT, "rev-parse", "--local-env-vars").split() if name.startswith("GIT_")]
        code = "import os, sys, tests\nsys.exit(' '.join(n for n in sys.argv[1:] if n in os.environ))"
        done = subprocess.run([sys.executable, "-B", "-c", code, *names], cwd=ROOT, capture_output=True, text=True,
                              env={**os.environ, **dict.fromkeys(names, "x")})
        self.assertEqual(done.stderr.strip(), "")


if __name__ == "__main__":
    unittest.main()
