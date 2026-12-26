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
import time
import unittest
import unittest.mock
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
import part_cache  # noqa: E402

from bake import step_folders  # noqa: E402
from tests import part_cache_support as support  # noqa: E402

COPIED = ("tools/part_cache.py", "tools/test_cache.py", "tools/py_tests.sh", "tests/python_test_timeout.py", "tools/machine.sh", "tools/lib/machine.sh",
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
        self.env = support.bare_env(RAN_LOG=str(self.ran), TMPDIR=str(self.tmp), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), PYTHON_JOBS="2", NICE="0",
                                    TEST_RECORD="1", STRACE_LOG=str(self.tmp / "strace.log"))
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
        self.runs = self.ran.read_text().split()
        return sorted(set(self.runs))

    def traced(self):
        log = self.tmp / "strace.log"
        return len(log.read_text().split()) if log.exists() else 0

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
        self.write("other/note.txt", "a file nobody reads\n")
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

    def test_a_red_module_is_asked_again_on_the_same_tree_and_run_once_each_time(self):
        self.write("data/trees.txt", "RED\n")
        self.assertEqual(self.asked(code=1), ["both", "rooms", "trees"])
        self.assertEqual(self.runs.count("trees"), 1)
        self.assertEqual(self.asked(code=1), ["trees"])
        self.assertEqual(self.runs, ["trees"])
        self.assertIn("part: test_trees.py asked (its last run was red)\n", self.said)

    def test_a_cut_off_module_is_asked_again(self):
        self.module("trees", "data/trees.txt", "        import time; time.sleep(float(os.environ.get('SLEEPS', '0')))\n")
        self.asked("trees", code=1, SLEEPS="30", PY_TEST_TIMEOUT="1")
        self.assertEqual((self.tmp / "out1/killed.txt").read_text(), "test_trees.py 124\n")
        self.assertEqual(self.runs, ["trees"])
        self.assertEqual(self.asked("trees"), ["trees"])
        self.assertEqual(self.asked("trees"), [])

    def test_no_reuse_asks_every_module_and_traces_none(self):
        self.asked()
        called = self.traced()
        shutil.rmtree(self.repo / ".git/test-results")
        self.assertEqual(self.asked(PY_TEST_REUSE="0"), ["both", "rooms", "trees"])
        self.assertEqual(self.traced(), called)
        self.assertFalse((self.repo / ".git/test-results").exists())
        self.assertNotIn("part: ", self.said)

    def test_the_modules_that_need_a_real_strace_are_never_run_under_one(self):
        need = {p.name for p in (ROOT / "tests").glob("test_*.py") if '"strace is not installed")' in p.read_text() and p.name != "test_part_cache.py"}
        self.assertEqual(need, set(part_cache.RUNS_STRACE))

    def test_a_module_that_starts_strace_itself_runs_plain_and_is_never_held(self):
        self.module("quick_gate_cache", "data/rooms.txt")
        self.commit("a module that traces on its own")
        before = self.traced()
        for _ in range(2):
            self.assertEqual(self.asked("quick_gate_cache"), ["quick_gate_cache"])
        self.assertEqual(self.traced(), before)
        self.assertIn("part: test_quick_gate_cache.py asked (it runs strace itself)\n", self.said)
        self.assertNotIn("held from", self.said)
        self.assertFalse((self.repo / ".git/test-results").exists())

    def test_with_the_switch_off_strace_alone_records_and_holds_nothing(self):
        env = {"TEST_RECORD": ""}
        for _ in range(2):
            self.assertEqual(self.asked("trees", **env), ["trees"])
        self.assertEqual(self.traced(), 0)
        self.assertFalse((self.repo / ".git/test-results").exists())
        self.assertEqual(self.asked("trees", TEST_RECORD="0"), ["trees"])
        self.assertEqual(self.traced(), 0)

    def test_without_strace_even_an_identical_tree_cannot_prove_a_module(self):
        (self.tmp / "bin/strace").unlink()
        if shutil.which("strace", path=self.env["PATH"]):
            self.skipTest("a strace of the machine stands behind the removed one")
        self.write("tools/preflight.py", "print('test_rooms.py')\nprint('test_trees.py')\nprint('test_both.py')\n")
        self.commit("the tier rule")
        self.assertEqual(self.asked("rooms", "trees"), ["rooms", "trees"])
        self.assertEqual(self.asked("rooms", "trees"), ["rooms", "trees"])
        self.assertFalse((self.tmp / "out2/reused.txt").exists())
        self.assertEqual(self.asked("rooms", "trees", "both"), ["both", "rooms", "trees"])
        self.assertEqual(self.asked("rooms", PY_TEST_REUSE="0"), ["rooms"])
        self.write("data/rooms.txt", "changed\n")
        self.assertEqual(self.asked("rooms"), ["rooms"])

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

    def test_the_key_takes_in_the_jobs_and_the_shape_setting(self):
        self.asked("trees")
        for name in ("BAKE_JOBS", "SHAPE_LAND_ONLY"):
            self.assertEqual(self.asked("trees", **{name: "3"}), ["trees"], name)
            self.assertEqual(self.asked("trees", **{name: "3"}), [], name)
            self.assertEqual(self.asked("trees", **{name: "4"}), ["trees"], name)

    def test_the_key_takes_in_the_search_path_and_the_home_folder_but_not_the_temporary_folder(self):
        self.asked("trees")
        for name in ("PATH", "HOME"):
            other = f"{self.env[name]}:/elsewhere" if name == "PATH" else self.tmp.as_posix() + "/other-home"
            self.assertEqual(self.asked("trees", **{name: other}), ["trees"], name)
            self.assertEqual(self.asked("trees", **{name: other}), [], name)
        self.assertEqual(self.asked("trees", TMPDIR=self.tmp.as_posix() + "/other-temp"), [])

    def test_nothing_is_traced_or_held_unless_the_switch_is_on(self):
        del self.env["TEST_RECORD"]
        for _ in range(2):
            self.assertEqual(self.asked("trees"), ["trees"])
        self.assertEqual(self.traced(), 0)
        self.assertNotIn("part: ", self.said)
        self.env["TEST_RECORD"] = "0"
        self.assertEqual(self.asked("trees"), ["trees"])
        self.assertEqual(self.traced(), 0)
        self.env["TEST_RECORD"] = "1"
        self.asked("trees")
        self.assertGreater(self.traced(), 0)

    def test_the_tracer_keeps_the_exit_lines_that_end_a_trace(self):
        arguments = self.tmp / "strace.args"
        self.env["STRACE_ARGS"] = str(arguments)
        self.asked("trees")
        calls = [line.split() for line in arguments.read_text().splitlines()]
        self.assertTrue(calls)
        for words in calls:
            self.assertIn("-q", words)
            self.assertNotIn("-qq", words)
            self.assertIn("-y", words)
            self.assertIn("--kill-on-exit", words)

    def test_a_file_that_moves_while_the_module_runs_is_not_held(self):
        self.module("trees", "data/trees.txt", "        open('data/trees.txt', 'a').write('.')\n")
        self.asked("trees")
        self.assertIn("part: test_trees.py asked (data/trees.txt moved while it ran)", self.said)
        self.assertEqual(self.asked("trees"), ["trees"])


class Key(Scratch):
    def key(self, name="python.test_trees.py"):
        return part_cache.Parts(self.repo, {}).fine_key(name, [("f", "data/link.txt")])

    def test_the_python_that_runs_it_is_in_the_key(self):
        before = self.key()
        with unittest.mock.patch.object(sys, "version", sys.version + " other"):
            self.assertNotEqual(self.key(), before)
        with unittest.mock.patch.object(sys, "executable", sys.executable + "3"):
            self.assertNotEqual(self.key(), before)
        self.assertEqual(self.key(), before)

    def test_a_link_that_points_elsewhere_and_a_changed_exec_bit_are_new_keys(self):
        (self.repo / "data/one.txt").write_text("same\n")
        (self.repo / "data/two.txt").write_text("same\n")
        os.symlink("one.txt", self.repo / "data/link.txt")
        before = self.key()
        os.unlink(self.repo / "data/link.txt")
        os.symlink("two.txt", self.repo / "data/link.txt")
        self.assertNotEqual(self.key(), before)
        os.unlink(self.repo / "data/link.txt")
        (self.repo / "data/link.txt").write_text("same\n")
        plain = self.key()
        (self.repo / "data/link.txt").chmod(0o755)
        self.assertNotEqual(self.key(), plain)


class OtherParts(Scratch):
    def setUp(self):
        super().setUp()
        self.write("tools/sides.py", "# reads: data/rooms.txt\n# lists: data\n# asks: data/late.txt\nimport os, sys\nprint('sides: held')\n"
                                     "sys.exit(int(os.environ.get('SIDES_CODE', '0')))\n")
        self.command = ("python3", "tools/sides.py")

    def test_a_part_is_held_with_its_output_until_a_read_a_listing_or_an_asked_path_moves(self):
        self.assertEqual(self.part(*self.command), ("preflight.sides asked", "sides: held\n"))
        self.write("other/note.txt", "a file nobody reads\n")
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


def closed(text):
    lines = text.strip().splitlines()
    heads = [line.split()[0] for line in lines]
    ended = {head for head, line in zip(heads, lines, strict=True) if "+++" in line}
    last = dict(zip(heads, lines, strict=True))
    missing = [head for head in dict.fromkeys(heads) if head.isdigit() and head not in ended and not last[head].endswith("<unfinished ...>")]
    return "\n".join(lines + [f"{head} +++ exited with 0 +++" for head in missing]) + "\n"


class Reader(unittest.TestCase):
    def read(self, text, own=(), root="/repo", raw=False):
        return part_cache.Trace(Path(root), ["/repo/.git", "/common/.git"], list(own)).read(text.strip() + "\n" if raw else closed(text))

    def refused(self, text, why, root="/repo", raw=False):
        with self.assertRaises(part_cache.Unproved) as refusal:
            self.read(text, root=root, raw=raw)
        self.assertIn(why, str(refusal.exception))

    def test_a_trace_is_whole_only_with_every_exit_line(self):
        text = """
1 clone(child_stack=NULL, flags=SIGCHLD) = 2
2 openat(AT_FDCWD, "/repo/a.json", O_RDONLY) = 3
1 openat(AT_FDCWD, "/repo/b.json", O_RDONLY) = 4
1 +++ exited with 0 +++"""
        self.refused(text, "exit line", raw=True)
        self.assertIn(("f", "a.json"), self.read(text + "\n2 +++ exited with 0 +++", raw=True))

    def test_a_child_that_only_started_needs_its_exit_line_too(self):
        self.refused("1 clone(child_stack=NULL, flags=SIGCHLD) = 2\n1 +++ exited with 0 +++", "exit line", raw=True)

    def test_a_trace_cut_in_its_last_line_is_refused(self):
        with self.assertRaises(part_cache.Unproved) as refusal:
            part_cache.Trace(Path("/repo"), [], []).read('1 openat(AT_FDCWD, "/repo/a.json", O_RDONLY) = 3\n1 +++ exited with 0')
        self.assertIn("cut off", str(refusal.exception))

    def test_a_symlink_the_test_made_is_read_through(self):
        found = self.read("""
1 mkdir("/scratch/t", 0700) = 0
1 symlink("/repo/data", "/scratch/t/data") = 0
1 openat(AT_FDCWD, "/scratch/t/data/rev.json", O_RDONLY) = 3
1 newfstatat(AT_FDCWD, "/scratch/t/data/none.json", 0x7ffc, 0) = -1 ENOENT (No such file or directory)""")
        self.assertEqual(found, {("f", "data/rev.json"): True, ("f", "data/none.json"): False})

    def test_a_relative_symlink_the_test_made_is_read_through(self):
        found = self.read("""
1 mkdir("/scratch/t", 0700) = 0
1 chdir("/scratch/t") = 0
1 symlink("/repo/data", "link") = 0
1 openat(AT_FDCWD, "link/rev.json", O_RDONLY) = 3""")
        self.assertEqual(found, {("f", "data/rev.json"): True})

    def test_a_link_the_test_made_and_renamed_is_read_through_its_new_name(self):
        found = self.read("""
1 mkdir("/scratch/t", 0700) = 0
1 symlink("/repo/data", "/scratch/t.new") = 0
1 rename("/scratch/t.new", "/scratch/t/data") = 0
1 openat(AT_FDCWD, "/scratch/t/data/rev.json", O_RDONLY) = 3""")
        self.assertEqual(found, {("f", "data/rev.json"): True})

    def test_a_folder_holding_a_link_that_was_renamed_is_read_through_its_new_name(self):
        found = self.read("""
1 mkdir("/scratch/a", 0700) = 0
1 symlink("/repo/data", "/scratch/a/data") = 0
1 renameat2(AT_FDCWD, "/scratch/a", AT_FDCWD, "/scratch/b", 0) = 0
1 openat(AT_FDCWD, "/scratch/b/data/rev.json", O_RDONLY) = 3""")
        self.assertEqual(found, {("f", "data/rev.json"): True})

    def test_a_relative_link_renamed_into_another_folder_is_read_where_it_now_points(self):
        found = self.read("""
1 mkdir("/scratch/a", 0700) = 0
1 mkdir("/scratch/b", 0700) = 0
1 mkdir("/scratch/b/c", 0700) = 0
1 symlink("../../repo", "/scratch/a/l") = 0
1 rename("/scratch/a/l", "/scratch/b/c/l") = 0
1 openat(AT_FDCWD, "/scratch/b/c/l/rev.json", O_RDONLY) = 3""")
        self.assertEqual(found, {("f", "/scratch/repo/rev.json"): True})

    def test_a_renamed_link_that_was_not_made_by_the_test_or_swapped_paths_are_refused(self):
        self.refused('1 rename("/repo/data", "/scratch/x") = 0', "did not make")
        self.refused("""
1 mkdir("/scratch/a", 0700) = 0
1 mkdir("/scratch/b", 0700) = 0
1 renameat2(AT_FDCWD, "/scratch/a", AT_FDCWD, "/scratch/b", RENAME_EXCHANGE) = 0""", "swaps")

    def test_a_read_through_the_handles_of_a_process_is_refused(self):
        for path in ("/proc/self/cwd/data/x.json", "/proc/self/fd/5/x.json", "/proc/self/root/repo/x.json",
                     "/proc/thread-self/cwd/x.json", "/proc/self/cwd"):
            with self.subTest(path):
                self.refused(f'1 openat(AT_FDCWD, "{path}", O_RDONLY) = 3', "handle of a process")
        self.read('1 openat(AT_FDCWD, "/proc/self/fd", O_RDONLY|O_DIRECTORY) = 3')

    def test_a_link_loop_is_refused(self):
        self.refused("""
1 symlink("/scratch/b", "/scratch/a") = 0
1 symlink("/scratch/a", "/scratch/b") = 0
1 openat(AT_FDCWD, "/scratch/a/x", O_RDONLY) = 3""", "loop")

    def test_a_compiled_file_counts_as_a_read_of_the_source_beside_it(self):
        with tempfile.TemporaryDirectory(prefix="pyc-test-") as folder:
            (Path(folder) / "tools" / "__pycache__").mkdir(parents=True)
            (Path(folder) / "tools" / "helper.py").write_text("X = 1\n")
            found = self.read(f"""
1 openat(AT_FDCWD, "{folder}/tools/__pycache__/helper.cpython-312.pyc", O_RDONLY|O_CLOEXEC) = 3
1 openat(AT_FDCWD, "{folder}/tools/__pycache__", O_RDONLY|O_DIRECTORY) = 4""", root=folder)
            self.assertEqual(found, {("f", "tools/helper.py"): None})

    def test_a_compiled_file_with_a_platform_in_its_name_has_its_source(self):
        with tempfile.TemporaryDirectory(prefix="pyc-test-") as folder:
            (Path(folder) / "tools" / "__pycache__").mkdir(parents=True)
            (Path(folder) / "tools" / "_config__x86_64-linux-gnu.py").write_text("X = 1\n")
            text = f'1 openat(AT_FDCWD, "{folder}/tools/__pycache__/_config__x86_64-linux-gnu.cpython-314.pyc", O_RDONLY) = 3'
            self.assertEqual(self.read(text, root=folder), {("f", "tools/_config__x86_64-linux-gnu.py"): None})

    def test_the_mount_table_counts_by_what_it_says(self):
        found = self.read('1 openat(AT_FDCWD, "/proc/mounts", O_RDONLY) = 3')
        self.assertEqual(found, {("f", "/proc/mounts"): True})
        states = {subprocess.run([sys.executable, "-c", "import sys; sys.path.insert(0, 'tools'); import part_cache; from pathlib import Path; "
                                  "print(part_cache.Parts(Path('.').resolve(), {}).state('f', '/proc/mounts'))"],
                                 cwd=ROOT, capture_output=True, text=True, check=True).stdout for _ in range(2)}
        self.assertEqual(len(states), 1, "two processes read the same table")
        self.assertNotIn(" stat ", states.pop())

    def test_a_compiled_file_with_no_source_or_an_odd_name_is_asked_again(self):
        with tempfile.TemporaryDirectory(prefix="pyc-test-") as folder:
            (Path(folder) / "tools" / "__pycache__").mkdir(parents=True)
            (Path(folder) / "tools" / "helper.py").write_text("X = 1\n")
            for name in ("gone.cpython-312.pyc", "helper.pyc", "helper.cpython-312.pyc.99", "he.lper.cpython-312.pyc"):
                with self.subTest(name):
                    self.refused(f'1 openat(AT_FDCWD, "{folder}/tools/__pycache__/{name}", O_RDONLY) = 3', "compiled file", root=folder)

    def test_a_folder_that_gains_a_file_through_a_link_has_moved(self):
        with tempfile.TemporaryDirectory(prefix="moved-test-") as folder:
            root = Path(folder)
            (root / "real").mkdir()
            (root / "real" / "a.txt").write_text("a")
            os.symlink("real", root / "linked")
            time.sleep(0.1)
            began = time.time_ns()
            self.assertEqual(part_cache.moved(root, {("d", "linked"): True}, began), "")
            (root / "real" / "b.txt").write_text("b")
            self.assertEqual(part_cache.moved(root, {("d", "linked"): True}, began), "linked")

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

    def test_a_missing_file_no_list_can_name_counts_as_the_listing_of_its_folder(self):
        """Some Pythons ask for "python3.14\\n._pth" beside themselves at every start."""
        self.assertEqual(self.read(r'''1 openat(AT_FDCWD, "/usr/bin/python3.14\n._pth", O_RDONLY) = -1 ENOENT (No such file or directory)'''),
                         {("d", "/usr/bin"): None})
        self.refused(r'''1 openat(AT_FDCWD, "/usr/bin/odd\n.txt", O_RDONLY) = 3''', "a path no list can hold")

    def test_a_missing_target_behind_an_odd_named_link_is_refused(self):
        with tempfile.TemporaryDirectory(prefix="odd-test-") as folder:
            os.symlink("gone", folder + "/odd\n.txt")
            self.refused(rf'''1 openat(AT_FDCWD, "{folder}/odd\n.txt", O_RDONLY) = -1 ENOENT (No such file or directory)''', "a path no list can hold")

    def test_a_link_replaced_by_a_rename_is_no_longer_read_through(self):
        found = self.read("""
1 mkdir("/tmp/x", 0700) = 0
1 symlink("/repo/data", "/tmp/x/a") = 0
1 mkdir("/tmp/x/b", 0700) = 0
1 rename("/tmp/x/b", "/tmp/x/a") = 0
1 openat(AT_FDCWD, "/tmp/x/a/one.json", O_RDONLY) = -1 ENOENT (No such file or directory)""")
        self.assertEqual(found, {})

    def test_an_open_counts_for_the_file_the_kernel_names_whatever_way_led_there(self):
        self.assertIn(("f", "data/x.json"), self.read('1 openat(AT_FDCWD</repo>, "/srv/link/x", O_RDONLY) = 3</repo/data/x.json>'))
        self.assertEqual(self.read('1 openat(AT_FDCWD</repo>, "/repo/x", O_RDONLY) = 3</repo/x>'), {("f", "x"): True})
        for path in ("/dev/fd/5/x", "/proc/self/cwd/../x", "/proc/./self/cwd/x", "/proc/self/fd/5/../x"):
            with self.subTest(path):
                self.refused(f'1 openat(AT_FDCWD, "{path}", O_RDONLY) = -1 ENOENT (No such file or directory)', "a handle of a process")

    def test_a_reason_with_a_name_that_is_not_utf_8_can_be_said(self):
        with tempfile.TemporaryDirectory(prefix="said-test-") as folder:
            part_cache.say(folder + "/said", "x asked (\udcff)")
            self.assertEqual(Path(folder, "said").read_text(), "x asked (\\udcff)\n")

    @unittest.skipIf(step_folders.sandbox_reason(), "NO SANDBOX: " + step_folders.sandbox_reason())
    def test_the_mount_table_is_told_apart_by_a_mount(self):
        say = [sys.executable, "-c", "import sys; sys.path.insert(0, 'tools'); import part_cache; print(part_cache.mounts())"]
        box = ["bwrap", "--ro-bind", "/", "/", "--proc", "/proc", "--dev", "/dev"]
        found = [subprocess.run([*box, *more, *say], cwd=ROOT, capture_output=True, text=True, check=True).stdout
                 for more in ((), (), ("--tmpfs", "/mnt"))]
        self.assertEqual(found[0], found[1])
        self.assertNotEqual(found[0], found[2])

    def test_a_mount_made_while_the_part_runs_keeps_no_list(self):
        entries = {("f", part_cache.MOUNTS): True}
        with tempfile.TemporaryDirectory(prefix="mount-test-") as folder, unittest.mock.patch.object(part_cache, "Parts"), \
                unittest.mock.patch.object(part_cache, "mounts", return_value="after"), unittest.mock.patch.object(part_cache, "seal", return_value="key") as sealed, \
                unittest.mock.patch.object(part_cache, "cache_dir", return_value=Path(folder)):
            with self.assertRaisesRegex(part_cache.Unproved, "moved while it ran"):
                part_cache.keep(Path(folder), "preflight.x", "", entries, 1.0, time.time_ns(), b"", "before")
            sealed.assert_not_called()
            part_cache.keep(Path(folder), "preflight.x", "", entries, 1.0, time.time_ns(), b"", "after")
            sealed.assert_called_once()

    def test_an_empty_path_names_nothing_and_not_the_folder_it_is_asked_from(self):
        self.assertEqual(self.read("""1 stat("/repo", {st_mode=S_IFDIR|0775, st_size=4096, ...}) = 0
1 stat("", 0x7ffd) = -1 ENOENT (No such file or directory)"""), {("f", "."): True})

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
