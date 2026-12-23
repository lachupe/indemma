# guards: tools/part_cache.py tools/py_tests.sh
"""What a resumed package holds and what it asks again (BAKE.171): a scratch repository with the real tools/part_cache.py and tools/py_tests.sh, and the
stand-in strace of tests/part_cache_support.py. The trace reader itself is held to the text strace writes.

    python3 -m unittest tests.test_part_cache
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
import part_cache  # noqa: E402
from tests import part_cache_support as support  # noqa: E402

COPIED = ("tools/part_cache.py", "tools/test_cache.py", "tools/py_tests.sh", "tools/python_test_timeout.py", "tools/machine.sh", "tools/lib/machine.sh",
          "tools/status_store.py", "tools/status_harnesses.py")
MODULE = """# reads: {reads}
import os, unittest
class T(unittest.TestCase):
    def test_it(self):
        with open(os.environ['RAN_LOG'], 'a') as log:
            log.write('{name}\\n')
        self.assertNotIn('RED', open('{first}').read())
"""


class Scratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(self.enterContext(tempfile.TemporaryDirectory(prefix="part-cache-test-")))
        self.repo = self.tmp / "repo"
        for name in COPIED:
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, self.repo / name)
        self.write("data/rooms.txt", "rooms\n")
        self.write("data/trees.txt", "trees\n")
        self.write(".gitignore", "__pycache__/\n")
        self.module("rooms", "data/rooms.txt")
        self.module("trees", "data/trees.txt")
        self.module("both", "data/rooms.txt data/trees.txt")
        self.ran = self.tmp / "ran.log"
        support.install(self.tmp / "bin")
        self.env = support.bare_env(RAN_LOG=str(self.ran), TMPDIR=str(self.tmp), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), PYTHON_JOBS="2", NICE="0")
        self.env["PATH"] = f"{self.tmp / 'bin'}:{self.env['PATH']}"
        self.outs = 0
        self.git("init", "-q", "-b", "main")
        self.commit("first")

    def write(self, name, text):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def module(self, name, reads, more=""):
        self.write(f"tests/test_{name}.py", MODULE.format(name=name, reads=reads, first=reads.split()[0]) + more)

    def git(self, *args):
        return support.git(self.repo, self.env, *args)

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def asked(self, *names, code=0, **env):
        self.ran.write_text("")
        self.outs += 1
        out = self.tmp / f"out{self.outs}"
        done = subprocess.run(["tools/py_tests.sh", str(out), *(f"test_{name}.py" for name in names or ("rooms", "trees", "both"))], cwd=self.repo,
                              env={**self.env, **env}, capture_output=True, text=True, timeout=120)
        self.assertEqual(done.returncode, code, done.stdout + done.stderr)
        self.said = done.stdout
        return sorted(set(self.ran.read_text().split()))

    def part(self, *command, code=0, own=""):
        self.outs += 1
        log, said = self.tmp / f"part{self.outs}.log", self.tmp / f"part{self.outs}.said"
        done = subprocess.run([sys.executable, "tools/part_cache.py", "run", "preflight.sides", f"--log={log}", f"--said={said}", *([f"--own={own}"] if own else []), "--", *command],
                              cwd=self.repo, env=self.env, capture_output=True, text=True, timeout=60)
        self.assertEqual(done.returncode, code, done.stdout + done.stderr)
        return said.read_text().strip(), log.read_text()


class Modules(Scratch):
    def test_after_a_repair_only_what_reads_the_changed_file_is_asked(self):
        self.assertEqual(self.asked(), ["both", "rooms", "trees"])
        self.write("docs/other.md", "a file nobody reads\n")
        self.commit("a repair elsewhere")
        self.assertEqual(self.asked(), [])
        self.write("data/trees.txt", "trees, one felled\n")
        self.commit("a repair")
        self.assertEqual(self.asked(), ["both", "trees"])
        self.assertEqual(self.asked(), [])

    def test_one_changed_test_file_after_the_bake_asks_it_and_what_reads_it(self):
        self.module("helped", "data/rooms.txt tests/test_trees.py")
        self.module("trees", "data/trees.txt", "        self.fail('red')\n")
        self.commit("the bake, and one red after it")
        self.assertEqual(self.asked("rooms", "trees", "both", "helped", code=1), ["both", "helped", "rooms", "trees"])
        self.module("trees", "data/trees.txt")
        self.commit("the repair touches the test alone")
        self.assertEqual(self.asked("rooms", "trees", "both", "helped"), ["helped", "trees"])
        self.assertRegex(self.said, r"part: test_rooms\.py held from \d\d:\d\d\n")
        self.assertRegex(self.said, r"part: test_trees\.py asked\n")
        self.assertRegex(self.said.splitlines()[-1], r"4 modules, 0 failed, .*; 2 asked, 2 held$")

    def test_a_red_module_is_asked_again_on_the_same_tree(self):
        self.write("data/trees.txt", "RED\n")
        self.assertEqual(self.asked(code=1), ["both", "rooms", "trees"])
        self.assertEqual(self.asked(code=1), ["trees"])
        self.assertIn("part: test_trees.py asked (red while strace recorded it, then run without: red)", self.said)

    def test_a_cut_off_module_is_asked_again(self):
        self.module("trees", "data/trees.txt", "        import time; time.sleep(float(os.environ.get('SLEEPS', '0')))\n")
        self.asked("trees", code=1, SLEEPS="30", PY_TEST_TIMEOUT="1")
        self.assertEqual((self.tmp / "out1/killed.txt").read_text(), "test_trees.py 124\n")
        self.assertEqual(self.asked("trees"), ["trees"])
        self.assertEqual(self.asked("trees"), [])

    def test_no_reuse_asks_every_module(self):
        self.asked()
        self.assertEqual(self.asked(PY_TEST_REUSE="0"), ["both", "rooms", "trees"])

    def test_a_module_whose_reads_are_not_recorded_is_asked_and_says_why(self):
        (self.tmp / "bin/strace").unlink()
        if shutil.which("strace", path=self.env["PATH"]):
            self.skipTest("a strace of the machine stands behind the removed one")
        for _ in range(2):
            self.assertEqual(self.asked("trees"), ["trees"])
            self.assertIn("part: test_trees.py asked (no strace here, so nothing says what it reads)", self.said)

    def test_a_module_that_reads_git_is_never_held(self):
        head = self.repo / ".git/HEAD"
        self.env["STRACE_ADDS"] = f'7 openat(AT_FDCWD, "{head}", O_RDONLY) = 3'
        for _ in range(2):
            self.assertEqual(self.asked("trees"), ["trees"])
            self.assertIn("part: test_trees.py asked (it reads git)", self.said)

    def test_a_pass_of_yesterday_is_asked_again(self):
        self.asked("trees")
        old = f"{datetime.now() - timedelta(hours=25):%Y-%m-%dT%H:%M:%S}"
        for entry in (self.repo / ".git/test-results").iterdir():
            if entry.suffix != ".out":
                entry.write_text(re.sub(r"when=\S+", f"when={old}", entry.read_text()))
        self.assertEqual(self.asked("trees"), ["trees"])

    def test_a_changed_runner_or_setting_asks_again(self):
        self.asked("trees")
        self.assertEqual(self.asked("trees", MUME_SOMETHING="1"), ["trees"])
        self.assertEqual(self.asked("trees"), [])
        self.write("tools/machine.sh", (self.repo / "tools/machine.sh").read_text() + "\n")
        self.assertEqual(self.asked("trees"), ["trees"])

    def test_a_file_that_moves_while_the_module_runs_is_not_held(self):
        self.module("trees", "data/trees.txt", "        open('data/trees.txt', 'a').write('.')\n")
        self.asked("trees")
        self.assertIn("part: test_trees.py asked (data/trees.txt moved while it ran)", self.said)
        self.assertEqual(self.asked("trees"), ["trees"])


class OtherParts(Scratch):
    def setUp(self):
        super().setUp()
        self.write("tools/sides.py", "# reads: data/rooms.txt\n# lists: data\n# asks: data/late.txt\nimport os, sys\nprint('sides: held')\n"
                                     "sys.exit(int(os.environ.get('SIDES_CODE', '0')))\n")
        self.command = ("python3", "tools/sides.py")

    def test_a_part_is_held_with_its_output_until_a_read_a_listing_or_an_asked_path_moves(self):
        self.assertEqual(self.part(*self.command), ("preflight.sides asked", "sides: held\n"))
        self.write("docs/other.md", "a file nobody reads\n")
        said, log = self.part(*self.command)
        self.assertRegex(said, r"^preflight\.sides held from \d\d:\d\d$")
        self.assertEqual(log, "sides: held\n")
        for name, text in (("data/rooms.txt", "moved\n"), ("data/late.txt", "came\n"), ("data/another.txt", "listed\n")):
            self.write(name, text)
            self.assertEqual(self.part(*self.command)[0], "preflight.sides asked", name)
            self.assertIn("held from", self.part(*self.command)[0], name)

    def test_a_red_part_and_one_that_passes_with_a_notice_are_asked_again(self):
        for code in (1, 3):
            self.env["SIDES_CODE"] = str(code)
            for _ in range(2):
                self.assertEqual(self.part(*self.command, code=code)[0], "preflight.sides asked")

    def test_another_command_is_another_part(self):
        self.part(*self.command)
        self.assertEqual(self.part(*self.command, "--map=other")[0], "preflight.sides asked")

    def test_its_own_folder_is_no_input_but_must_start_empty(self):
        own = self.tmp / "own"
        own.mkdir()
        self.part(*self.command, f"--scratch={own}", own=str(own))
        self.assertIn("held from", self.part(*self.command, f"--scratch={own}", own=str(own))[0])
        (own / "left").write_text("from an earlier attempt")
        self.assertEqual(self.part(*self.command, f"--scratch={own}", own=str(own))[0], "preflight.sides asked (its own folder is not empty)")


class Reader(unittest.TestCase):
    def read(self, text, own=()):
        return part_cache.Trace(Path("/repo"), ["/repo/.git", "/common/.git"], list(own)).read(text.strip() + "\n")

    def refused(self, text, why):
        with self.assertRaises(part_cache.Unproved) as refusal:
            self.read(text)
        self.assertIn(why, str(refusal.exception))

    def test_reads_listings_and_paths_asked_about(self):
        found = self.read("""
1 execve("/usr/bin/python3", ["python3"], 0x7ff /* 3 vars */) = 0
1 openat(AT_FDCWD</repo>, "tests/test_a.py", O_RDONLY|O_CLOEXEC) = 3</repo/tests/test_a.py>
1 openat(AT_FDCWD</repo>, "/repo/data", O_RDONLY|O_NONBLOCK|O_CLOEXEC|O_DIRECTORY) = 3</repo/data>
1 openat(3</repo/data>, "one.json", O_RDONLY) = 4</repo/data/one.json>
1 newfstatat(AT_FDCWD</repo>, "/repo/data/none.json", 0x7ffc, 0) = -1 ENOENT (No such file or directory)
1 readlink("/repo/link", 0x7ffc, 1023) = -1 EINVAL (Invalid argument)
1 +++ exited with 0 +++""")
        self.assertEqual(found, {("f", "/usr/bin/python3"): True, ("f", "tests/test_a.py"): True, ("d", "data"): True, ("f", "data/one.json"): True,
                                 ("f", "data/none.json"): False, ("f", "link"): None})

    def test_a_child_keeps_the_folder_it_started_in(self):
        found = self.read("""
1 execve("/bin/sh", ["sh"], 0x7ff /* 3 vars */) = 0
1 chdir("data") = 0
1 vfork( <unfinished ...>
2 openat(AT_FDCWD, "one.json", O_RDONLY) = 3
1 <... vfork resumed>) = 2
2 chdir("/repo/tests") = 0
1 openat(AT_FDCWD, "two.json", O_RDONLY) = 3""")
        self.assertIn(("f", "data/one.json"), found)
        self.assertIn(("f", "data/two.json"), found)

    def test_a_call_two_processes_interleave_is_read_whole(self):
        found = self.read("""
1 clone(child_stack=NULL, flags=SIGCHLD) = 2
1 openat(AT_FDCWD, "a.json", O_RDONLY <unfinished ...>
2 openat(AT_FDCWD, "b.json", O_RDONLY) = 3
1 <... openat resumed>) = -1 ENOENT (No such file or directory)""")
        self.assertEqual(found, {("f", "a.json"): False, ("f", "b.json"): True})

    def test_what_it_made_itself_is_no_input(self):
        self.assertEqual(self.read("""
1 mkdir("/scratch/x", 0700) = 0
1 openat(AT_FDCWD, "/scratch/x/a", O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC, 0666) = 3
1 openat(AT_FDCWD, "/scratch/x/a", O_RDONLY) = 3
1 unlink("/scratch/x/a") = 0
1 rmdir("/scratch/x") = 0"""), {})

    def test_what_no_list_can_prove_is_refused(self):
        for text, why in (('1 openat(AT_FDCWD, "/common/.git/HEAD", O_RDONLY) = 3', "it reads git"),
                          ('1 connect(3, {sa_family=AF_INET, sin_port=htons(443), sin_addr=inet_addr("1.2.3.4")}, 16) = 0', "the network"),
                          ('1 openat(AT_FDCWD, "/proc/99/stat", O_RDONLY) = 3', "it watches the machine"),
                          ("1 kill(99, 0) = 0", "it watches other processes"),
                          ('1 openat(AT_FDCWD, "/repo/data/a", O_WRONLY|O_APPEND) = 3', "a file it did not make"),
                          ('1 unlink("/repo/data/a") = 0', "a file it did not make"),
                          ("1 io_uring_enter(3) = 0", "does not follow"),
                          ('1 openat(AT_FDCWD, "a.json", O_RDONLY <unfinished ...>', "ends inside openat"),
                          ("nonsense", "not a call"),
                          ('1 stat("a", 0x1) = 0\n1 stat("a", 0x1) = -1 ENOENT (No such file or directory)', "came or went")):
            with self.subTest(text):
                self.refused(text, why)


if __name__ == "__main__":
    unittest.main()
