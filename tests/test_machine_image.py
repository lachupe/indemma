"""The machine image (FEAT.750): a frozen set of tools that the bake neither reads nor is changed by.

    python3 -m unittest tests.test_machine_image
"""
# guards: tools/image/run.sh tools/image/start_check.py tools/image/fingerprint.json tools/image/apt.list bake/shared/manifest.py bake/release.sh tools/land.sh tools/land_package.sh
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IMAGE = ROOT / "tools" / "image"
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(IMAGE))

import start_check

from bake.shared import manifest


class TheBakeStaysApart(unittest.TestCase):
    def test_no_step_and_no_check_declares_a_file_of_the_image(self):
        for name in [*manifest.STEP_CODE, *manifest.TOOL_CODE]:
            inside = [path for path in manifest.declared_files(name) if "tools/image/" in str(path)]
            self.assertEqual(inside, [], name)

    def test_no_bake_file_names_the_image(self):
        named = subprocess.run(["git", "grep", "-lE", r"tools/image|tools\.image|indemma-machine", "--", "bake", "run.sh", "tools/lib", ":(glob)tools/land*", ":(glob)tools/bake*"],
                               cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(named.stdout, "")


class RunShell(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.workspace = Path(folder.name).resolve()
        self.shared = self.workspace / "shared"
        self.git("init", "-q", str(self.shared), cwd=self.workspace)
        self.git("-c", "user.name=t", "-c", "user.email=t@example.org", "commit", "-q", "--allow-empty", "-m", "first", cwd=self.shared)
        tools = self.workspace / "bin"
        tools.mkdir()
        (tools / "docker").write_text("#!/bin/sh\nprintf '%s\\n' \"$@\"\n")
        (tools / "docker").chmod(0o755)
        self.env = dict(os.environ, PATH="%s:%s" % (tools, os.environ["PATH"]))
        for name in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE"):
            self.env.pop(name, None)

    def git(self, *command, cwd):
        subprocess.run(["git", *command], cwd=cwd, check=True, capture_output=True)

    def worktree(self, name):
        folder = self.workspace / name
        self.git("worktree", "add", "-q", "--detach", str(folder), cwd=self.shared)
        (folder / "data" / "world").mkdir(parents=True)
        return folder

    def run_in(self, folder):
        return subprocess.run([str(IMAGE / "run.sh"), "tag", "true"], cwd=folder, env=self.env, capture_output=True, text=True)

    def writable(self, folder):
        done = self.run_in(folder)
        self.assertEqual(done.returncode, 0, done.stderr)
        words = done.stdout.splitlines()
        self.assertNotIn("--privileged", words)
        self.assertEqual([word for word in words if word.startswith(("--volume", "--mount=", "-v=", "--volumes-from"))], [])
        self.assertEqual([words[at + 1] for at, word in enumerate(words) if word == "--mount"], ["type=volume,dst=/tmp"])
        mounts = [words[at + 1].split(":") for at, word in enumerate(words) if word == "-v"]
        return {mount[1]: mount[2:] != ["ro"] for mount in mounts}

    def test_only_the_worktree_its_git_folder_and_the_images_own_folder_are_writable(self):
        folder = self.worktree("work")
        found = {path for path, open_ in self.writable(folder).items() if open_}
        self.assertEqual(found, {str(folder), str(self.shared / ".git"), str(self.workspace / "storage" / "machine-image")})

    def test_the_worktrees_baked_world_is_read_only(self):
        folder = self.worktree("work")
        self.assertIs(self.writable(folder)[str(folder / "data" / "world")], False)

    def test_the_gates_records_are_read_only(self):
        records = self.shared / ".git" / "gate-results"
        records.mkdir()
        self.assertIs(self.writable(self.worktree("work"))[str(records)], False)

    def test_the_shared_and_the_landing_checkout_are_refused(self):
        for folder in (self.shared, self.worktree("indemma-landing")):
            self.assertEqual(self.run_in(folder).returncode, 2, folder.name)


class NoKeys(unittest.TestCase):
    def test_no_package_that_makes_private_keys_when_it_is_installed(self):
        packages = (IMAGE / "apt.list").read_text().split()
        self.assertEqual([name for name in packages if name in {"openssh-server", "ssl-cert", "dropbear", "tinysshd"}], [])


class Licences(unittest.TestCase):
    def test_the_notice_names_where_every_download_comes_from(self):
        notice = (IMAGE / "NOTICE.md").read_text()
        urls = [word for line in (IMAGE / "Dockerfile").read_text().splitlines() if line.startswith("ADD ") for word in line.split() if "://" in word]
        self.assertTrue(urls)
        homes = {url: "/".join(url.split("/")[3:5]) if "github" in url else url for url in urls}
        self.assertEqual([url for url, home in homes.items() if home not in notice], [])


class StartCheck(unittest.TestCase):
    def test_a_moved_a_missing_and_a_new_number_are_named(self):
        self.assertEqual(start_check.differences({"a": "1", "b": "2", "c": "3"}, {"a": "1", "b": "9", "d": "4"}), ["b", "c", "d"])

    def test_the_record_covers_every_library(self):
        kinds = {name.split(".")[0] for name in json.loads((IMAGE / "fingerprint.json").read_text())}
        self.assertEqual(kinds, {"blas", "lapack", "numpy", "libm", "zlib", "gzip", "pillow"})


if __name__ == "__main__":
    unittest.main()
