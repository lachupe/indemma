import os
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = sorted([*ROOT.glob("tools/*.sh"), *ROOT.glob("tools/lib/*.sh"), *ROOT.glob("bake/*.sh"), ROOT / "run.sh"])
PIPE_INTO_QUIET_GREP = re.compile(r"(?<![|\\])\|\s*(?:e|f)?grep\b([^;&)]*)")
QUIET = re.compile(r"\s-[A-Za-z]*q|--quiet|--silent")


def code_lines(path):
    joined = re.sub(r"\\\n\s*", " ", path.read_text(encoding="utf-8"))
    joined = re.sub(r"\|\s*\n\s*", "| ", joined)
    return [line for line in joined.splitlines() if not line.lstrip().startswith("#")]


def pipes_into_quiet_grep(path):
    found = []
    for line in code_lines(path):
        for match in PIPE_INTO_QUIET_GREP.finditer(line):
            if QUIET.search(" " + match.group(1)):
                found.append(line.strip())
    return found


def bash(script, *args):
    return subprocess.run(["bash", "-c", script, "bash", *args], capture_output=True, text=True, cwd=ROOT, env=os.environ)


class NoPipeIntoQuietGrepTest(unittest.TestCase):
    def test_no_script_pipes_into_grep_q(self):
        for path in SCRIPTS:
            with self.subTest(script=str(path.relative_to(ROOT))):
                self.assertEqual(pipes_into_quiet_grep(path), [])

    def test_the_finder_sees_the_forms_it_forbids(self):
        scratch = ROOT / "tests" / "_pipe_probe.sh"
        try:
            for text in ("printf x | grep -q y\n", "git diff \\\n  | grep -q -v z\n", "a | grep -E 'p|q' --quiet\n", "a |\n grep -qxF b\n"):
                scratch.write_text(text)
                self.assertTrue(pipes_into_quiet_grep(scratch), text)
            for text in ("grep -q y <(printf x)\n", "a | grep y\n", "a || grep -q y f\n", "# a | grep -q y\n"):
                scratch.write_text(text)
                self.assertFalse(pipes_into_quiet_grep(scratch), text)
        finally:
            scratch.unlink(missing_ok=True)


class ListHoldsCodeTest(unittest.TestCase):
    PRELUDE = "set -uo pipefail; source tools/lib/path_lists.sh; "

    def holds(self, paths):
        return bash(self.PRELUDE + 'list_holds_code "$@"', *paths).returncode

    def test_small_lists(self):
        self.assertEqual(self.holds(["docs/a.txt", "README.md"]), 1)
        self.assertEqual(self.holds(["docs/a.txt", "src/a.gd"]), 0)
        self.assertEqual(self.holds([]), 0)

    def test_negation_and_exit_code_are_the_old_ones(self):
        out = bash(self.PRELUDE + 'moved=0; ! list_holds_code "$@" || moved=1; echo $moved', "a.md", "docs/x")
        self.assertEqual(out.stdout.strip(), "0")
        out = bash(self.PRELUDE + 'moved=0; ! list_holds_code "$@" || moved=1; echo $moved', "a.md", "tools/x.sh")
        self.assertEqual(out.stdout.strip(), "1")

    def test_thousands_of_paths_answer_as_ten_do(self):
        text = [f"docs/tasks/backlog/fixes/FIX.{n}.md" for n in range(6000)]
        for position in (0, 3000, 5999):
            with self.subTest(position=position):
                paths = list(text)
                paths.insert(position, "tools/land.sh")
                self.assertEqual(self.holds(paths), 0)
        self.assertEqual(self.holds(text), 1)

    def test_a_match_first_in_a_long_list_is_found_every_time(self):
        paths = ["bake/needs.py", *(f"docs/p{n}/{'x' * 80}.md" for n in range(20000))]
        script = self.PRELUDE + 'bad=0; for i in $(seq 40); do list_holds_code "$@" || bad=$((bad+1)); done; echo $bad'
        self.assertEqual(bash(script, *paths).stdout.strip(), "0")


class RepairedFormStillFailsOnNoMatchTest(unittest.TestCase):
    def test_no_match_fails_and_a_match_succeeds_over_thousands_of_lines(self):
        script = (
            "set -uo pipefail; list=(); for n in $(seq 8000); do list+=(\"docs/p$n.md\"); done; "
            "grep -q -E '^src/' <(printf '%s\\n' \"${list[@]}\"); echo no=$?; "
            "grep -q -x -E 'docs/p1\\.md' <(printf '%s\\n' \"${list[@]}\"); echo first=$?; "
            "grep -q . <(printf ''); echo empty=$?; "
            "grep -q . <(git -C . ls-files -- no/such/path); echo gitnone=$?"
        )
        out = bash(script).stdout.split()
        self.assertEqual(out, ["no=1", "first=0", "empty=1", "gitnone=1"])


class GuardTest(unittest.TestCase):
    def test_guard_says_75_for_a_game_running_from_the_directory_and_0_otherwise(self):
        import shutil
        import tempfile

        with tempfile.TemporaryDirectory() as tmp:
            here = Path(tmp, "checkout")
            there = Path(tmp, "other")
            here.mkdir()
            there.mkdir()
            game = Path(tmp, "Godot_test")
            shutil.copy2(shutil.which("python3"), game)
            wait = "import sys; print('up', flush=True); sys.stdin.read()"

            def guard(directory):
                return subprocess.run(["bash", "tools/sync_checkout.sh", f"--guard={directory}"], cwd=ROOT, capture_output=True, text=True)

            self.assertEqual(guard(here).returncode, 0)
            with subprocess.Popen([game, "-c", wait], cwd=here, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as running:
                running.stdout.readline()
                refused = guard(here)
                other = guard(there)
                running.stdin.close()
                running.wait(timeout=10)
            self.assertEqual(refused.returncode, 75, refused.stderr)
            self.assertIn("runs from this checkout", refused.stderr)
            self.assertEqual(other.returncode, 0)


if __name__ == "__main__":
    unittest.main()
