"""Two release steps at once (bake/step_schedule.py), on a made-up recipe of four steps in a stub checkout: what waits for what, whole blocks of
lines, a write beside a running step, a failure beside one, a step that waits for a later one, a resume, and one at once as the plain order.

    python3 -m unittest tests.test_step_schedule"""
import fcntl
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders, step_schedule  # noqa: E402
from bake.shared import pool_size  # noqa: E402
from tests.test_bake_recipe import STUB_TAGS, StubRelease  # noqa: E402

RECIPE = """from collections import namedtuple
Code = namedtuple("Code", %r, defaults=%r)
TRANSFORMERS = {}
RELEASE_STEPS = {
    "a": Code(writes=("one.txt",)),
    "b": Code(entry="bake.made_up", writes=("two.txt",)),
    "c": Code(reads=(("a", "one.txt"),), writes=("three.txt",)),
    "d": Code(reads=(("b", "two.txt"), ("c", "three.txt")), writes=("four.txt",)),
}
""" % (recipe.Code._fields, tuple(recipe.Code()))
MADE_UP = """import os, sys, time
def seen(path):
    until = time.time() + 20
    while not os.path.exists(path):
        if time.time() > until:
            sys.exit("never saw " + path)
        time.sleep(0.01)
for word in sys.argv[1:]:
    what, _, path = word.partition("=")
    if what == "seen":
        seen(path)
    elif what == "fail":
        sys.exit(3)
    elif what == "say":
        print(path)
    else:
        with open(path, "w") as handle:
            handle.write("made")
"""
SEEN = "for _ in $(seq 2000); do [ -e %s ] && break; sleep 0.01; done; [ -e %s ] || exit 9; "
NOT_STUBBED = ("1", "1s", "1m", "1r", "1t", "props")


class Schedule(StubRelease):
    def build(self, tmp):
        super().build(tmp)
        self.work = os.path.join(self.tmp, "run", "work")
        os.makedirs(self.work)
        os.makedirs(os.path.join(self.project, "data", "world"))
        Path(self.project, "bake/recipe.py").write_text(RECIPE)
        Path(self.project, "bake/made_up.py").write_text(MADE_UP)
        self.commands = {
            "a": self.shell("echo a >> $STUB_TRACE; echo 1 > %s" % self.out("a", "one.txt")),
            "b": self.python("write=" + self.out("b", "two.txt")),
            "c": self.shell("echo c >> $STUB_TRACE; cat %s/c/in/one.txt > %s" % (self.work, self.out("c", "three.txt"))),
            "d": self.shell("echo d >> $STUB_TRACE; echo 4 > %s" % self.out("d", "four.txt")),
        }

    def out(self, tag, name):
        return os.path.join(self.work, tag, "out", name)

    def shell(self, script):
        return ["bash", "-c", script]

    def python(self, *words):
        return ["python3", "-m", "bake.made_up", *words]

    def go(self, at_once, **commands):
        words = []
        for tag, command in {**self.commands, **commands}.items():
            words += ["step", tag, "the step " + tag, "run " + tag, str(len(command)), *command]
            words += ["say", "[-] left out"] if tag == "c" else []
        env = {**os.environ, "BAKE_LOCK": os.path.join(self.tmp, "bake.lock"), "BAKE_LOCK_HELD": "1", "MUME_STORAGE": self.storage,
               "SCRATCH": self.scratch, "STUB_TRACE": self.trace, "MUME_CACHE": os.path.join(self.tmp, "cache"),
               "MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite")}
        Path(self.project, "tools/machine.sh").write_text("echo SCRATCH=$SCRATCH\necho BAKE_STEPS=%d\n" % at_once)
        Path(self.trace).write_text("")
        done = subprocess.run([sys.executable, "-m", "bake.step_schedule", "--work=" + self.work, "--parent=%d" % os.getpid()],
                              cwd=self.project, env=env, input="".join(word + "\0" for word in words), capture_output=True, text=True, timeout=60)
        self.said = done.stdout + done.stderr
        return done

    def ended_at(self):
        return Path(self.work, "schedule.txt").read_text().splitlines()[0].split("\t")[0]

    def heads(self, done):
        return re.findall(r"^\[(.)\]", done.stdout, re.M)

    def test_two_that_read_nothing_of_each_other_overlap_and_a_reader_waits(self):
        done = self.go(2, a=self.shell("echo 1 > %s; " % self.out("a", "one.txt") + SEEN % ((self.out("b", "two.txt"),) * 2)),
                       b=self.python("write=" + self.out("b", "two.txt"), "seen=" + os.path.join(self.work, "c", "done.json")))
        self.assertEqual(done.returncode, 0, self.said)
        self.assertEqual(self.traced(), ["c", "d"])
        self.assertEqual(self.heads(done), ["a", "b", "c", "-", "d"])
        blocks = re.split(r"^(?=\[)", done.stdout, flags=re.M)[1:]
        for block in blocks:
            if not block.startswith("[-]"):
                self.assertIn("run " + block[1], block)
                self.assertEqual(len(re.findall(r"^    ran in", block, re.M)), 1, done.stdout)

    def test_a_write_outside_beside_a_running_step_is_its_writers_fault(self):
        stray = os.path.join(self.project, "data", "world", "stray.txt")
        done = self.go(2, a=self.shell("echo 1 > %s; " % self.out("a", "one.txt") + SEEN % ((self.out("b", "two.txt"),) * 2)),
                       b=self.python("write=" + stray, "write=" + self.out("b", "two.txt"), "seen=" + os.path.join(self.work, "a", "done.json")))
        self.assertEqual(done.returncode, 1, self.said)
        self.assertEqual(self.ended_at(), "b")
        self.assertIn(stray, done.stderr)
        self.assertEqual(done.stderr.count("FAILED"), 1, self.said)
        self.assertTrue(os.path.exists(os.path.join(self.work, "a", "done.json")))
        self.assertFalse(os.path.exists(os.path.join(self.work, "b", "done.json")))

    def test_a_failure_stops_the_other_and_starts_nothing(self):
        done = self.go(2, a=self.shell("echo 1 > %s; exec sleep 50" % self.out("a", "one.txt")),
                       b=self.python("seen=" + self.out("a", "one.txt"), "fail"))
        self.assertEqual(done.returncode, 1, self.said)
        self.assertEqual(self.ended_at(), "b")
        self.assertIn("FAILED (exit 3", done.stderr)
        self.assertIn("STOPPED", done.stderr)
        self.assertEqual(self.heads(done), ["a", "b"])
        self.assertEqual(self.traced(), [])

    def test_a_resume_keeps_what_is_done(self):
        good = self.commands["d"]
        self.assertEqual(self.go(2, d=self.shell("exit 4")).returncode, 1, self.said)
        self.assertEqual(sorted(self.traced()), ["a", "c"])
        self.assertEqual(self.go(2, d=good).returncode, 0, self.said)
        self.assertEqual(self.traced(), ["d"])
        self.assertEqual(self.said.count("done in this folder, not run"), 3, self.said)

    def test_one_at_once_is_the_plain_order_with_its_lines(self):
        done = self.go(1)
        self.assertEqual(done.returncode, 0, self.said)
        lines = [re.sub(r"[0-9.]+ s", "N s", re.sub(r"runs: .*", "runs", line)) for line in done.stdout.splitlines()]
        told = {tag: ["[%s] the step %s" % (tag, tag), "    nice -n 0 run " + tag, "    runs", "    ran in N s, checked in N s"] for tag in "abcd"}
        self.assertEqual(lines, told["a"] + told["b"] + told["c"] + ["[-] left out"] + told["d"])
        self.assertEqual(done.stderr, "")
        self.assertFalse(os.path.exists(os.path.join(self.work, "steps-running.jsonl")))


class After(unittest.TestCase):
    def test_steps_that_wait_for_each_other_are_a_failure(self):
        with tempfile.TemporaryDirectory() as work:
            script = ("import sys; from bake import step_schedule as s; s.AFTER = {'8f': '8n'}; "
                      "sys.exit(s.Schedule([s.Step(t, t, t, ['false']) for t in ('8f', '8n')], sys.argv[1], at_once=2).run())")
            done = subprocess.run([sys.executable, "-c", script, work], cwd=ROOT, capture_output=True, text=True, timeout=30)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("never ran: 8f 8n", done.stderr)

    def waits(self, at_once, left_out=()):
        plan = [step_schedule.Step(tag, tag, tag, [tag]) for tag in step_folders.order() if tag not in left_out]
        return step_schedule.Schedule(plan, "", at_once=at_once).waits

    def test_a_step_of_after_waits_for_the_later_one_only_beside_others(self):
        for tag, first in step_schedule.AFTER.items():
            self.assertNotIn(first, self.waits(1)[tag])
            self.assertEqual(self.waits(2)[tag], self.waits(1)[tag] | {first})
            self.assertEqual(self.waits(2, left_out=(first,))[tag], self.waits(1)[tag])

    def test_every_step_can_still_start(self):
        waits, ended = self.waits(2), set()
        while ready := {tag for tag in waits if tag not in ended and waits[tag] <= ended}:
            ended |= ready
        self.assertEqual(ended, set(waits))


class WholeRelease(StubRelease):
    def test_release_sh_runs_every_step_once_with_two_at_once(self):
        machine = Path(self.project, "tools/machine.sh")
        machine.write_text(machine.read_text() + "[[ \"${1:-}\" != --export ]] || echo BAKE_STEPS=2\n")
        done = self.release()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        ran = self.traced()
        self.assertEqual(sorted(ran), sorted(tag for tag in STUB_TAGS if tag not in NOT_STUBBED))
        self.assertLess(ran.index("8t"), ran.index("8f"))


class Sizing(unittest.TestCase):
    def test_no_other_pool_is_sized_and_no_godot_admitted_before_the_first_has_promised(self):
        with (tempfile.TemporaryDirectory() as folder, mock.patch.dict(os.environ, {"GODOT_SLOT_DIR": folder}),
              open(os.path.join(folder, "start.lock"), "a") as other):
            with pool_size.sizing():
                self.assertRaises(BlockingIOError, fcntl.flock, other, fcntl.LOCK_EX | fcntl.LOCK_NB)
            fcntl.flock(other, fcntl.LOCK_EX | fcntl.LOCK_NB)


if __name__ == "__main__":
    unittest.main()
