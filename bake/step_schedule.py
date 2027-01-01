"""release.sh's steps, each started as soon as all it waits for has ended well (step_folders.waits_for(), AFTER), at most BAKE_STEPS of machine.conf at once.

release.sh hands its steps and left-out lines over on stdin, words that end in NUL, in the recipe's order: `step TAG TITLE LINE N WORD...`
(LINE: the command as bash quotes it, N: the number of its words) and `say LINE`. Each step runs as `bake.step_folders run`. What a
step prints is one block: the blocks come in the order the steps started, the oldest as it is printed, a later one whole after it. With 1 at once
that is the plain order.

A step that fails ends the run: no other starts, those that run get SIGTERM and are waited for. A stop (SIGTERM) goes to each running step,
a second one too. With more than 1 at once the steps are told so by a ledger (bake/steps_beside.py), and a step of AFTER
also waits for the later one named there: both want most of the memory, and a pool keeps the size it got at its start. RESULTS in the work folder
holds afterwards the tag and title of the step the run ended at and a line for each step's wall time. release.sh runs it as
`python3 -m bake.step_schedule`.

Exit: 0 every step ran, 1 a step failed or some wait for each other, 75 its Godot got no slot, 143 stopped."""
from __future__ import annotations

import argparse
import os
import selectors
import signal
import subprocess
import sys
import time
from collections import deque

from bake import step_folders, steps_beside
from bake.shared import paths
from bake.shared.dirty import die_with_parent

RESULTS = "schedule.txt"
LEDGER = "steps-running.jsonl"
OUT, ERR = 1, 2
NO_SLOT, STOPPED = 75, 143
AFTER = {"8f": "8t"}


class Block:
    """What one step, or one left-out line, prints: whole lines, each with the stream it goes to."""

    def __init__(self):
        self.lines = deque()
        self.closed = False

    def put(self, stream, text):
        self.lines.append((stream, os.fsencode(text) + b"\n"))


class Printer:
    """The blocks in the order they were opened: the first one's lines go out as they come, the others' wait for their turn."""

    def __init__(self):
        self.blocks = deque()

    def open(self):
        self.blocks.append(Block())
        return self.blocks[-1]

    def flush(self):
        while self.blocks:
            head = self.blocks[0]
            while head.lines:
                stream, line = head.lines.popleft()
                while line:
                    line = line[os.write(stream, line):]
            if not head.closed:
                return
            self.blocks.popleft()


class Step:
    """One step of the plan."""

    def __init__(self, tag, title, line, words):
        self.tag, self.title, self.line, self.words = tag, title, line, words
        self.child = self.block = self.code = self.wall = None
        self.stops = 0
        self.ended = self.told = False
        self.rest = {}

    def label(self):
        return "[%s] %s" % (self.tag, self.title)


def read_plan(data):
    """[Step or a left-out line, ...] of release.sh's words."""
    words = deque(os.fsdecode(word) for word in data.split(b"\0")[:-1])
    plan = []
    while words:
        if words.popleft() == "say":
            plan.append(words.popleft())
            continue
        tag, title, line, count = (words.popleft() for _ in range(4))
        plan.append(Step(tag, title, line, [words.popleft() for _ in range(int(count))]))
    return plan


class Schedule:
    """One run of a plan."""

    def __init__(self, plan, work, nice="0", manual_from=None, at_once=1):
        self.plan, self.work, self.nice, self.manual_from, self.at_once = plan, work, nice, manual_from, at_once
        self.steps = [item for item in plan if isinstance(item, Step)]
        tags = {step.tag for step in self.steps}
        self.waits = {step.tag: step_folders.waits_for(step.tag) & tags for step in self.steps}
        for tag, first in AFTER.items():
            if at_once > 1 and {tag, first} <= tags:
                self.waits[tag] = self.waits[tag] | {first}
        self.printer = Printer()
        self.selector = selectors.DefaultSelector()
        self.running, self.started = [], []
        self.failed, self.no_slot = None, ""
        self.stops, self.said = 0, 0
        self.ledger = os.path.join(work, LEDGER) if at_once > 1 else ""

    def _stop(self, *_):
        self.stops += 1

    def run(self):
        results = os.path.join(self.work, RESULTS)
        for left in (results, os.path.join(self.work, LEDGER)):
            if os.path.exists(left):
                os.remove(left)
        waker, wake = os.pipe()
        os.set_blocking(waker, False)
        os.set_blocking(wake, False)
        signal.signal(signal.SIGTERM, self._stop)
        signal.signal(signal.SIGHUP, lambda *_: None)
        signal.set_wakeup_fd(wake)
        self.selector.register(waker, selectors.EVENT_READ, None)
        while True:
            self._start_ready()
            self.printer.flush()
            if not self.running:
                break
            self._pass_stops()
            for key, _ in self.selector.select():
                if key.data is None:
                    os.read(waker, 4096)
                else:
                    self._read(key.fd, *key.data)
        if self.no_slot:
            self.printer.open().put(ERR, "release.sh: NO SLOT for step %s: %s" % (self.failed.tag, self.no_slot))
            self.printer.flush()
        if self.ledger and os.path.exists(self.ledger):
            os.remove(self.ledger)
        self._write_results(results)
        stuck = [step.tag for step in self.steps if step.child is None]
        if stuck and self.failed is None and not self.stops:
            self.printer.open().put(ERR, "release.sh: these steps wait for each other and never ran: %s" % " ".join(stuck))
            self.printer.flush()
            return 1
        if self.stops:
            return STOPPED
        return 0 if self.failed is None else NO_SLOT if self.no_slot else 1

    def _write_results(self, path):
        stopped = [step for step in self.started if step.told]
        at = self.failed or (stopped or self.started[-1:] or [None])[0]
        lines = ["%s\t%s" % (at.tag, at.title) if at else "\t"]
        lines += ["%s: %d s" % (step.label(), step.wall) for step in self.steps if step.ended]
        with open(path, "w") as handle:
            handle.write("".join(line + "\n" for line in lines))

    def _start_ready(self):
        while not self.stops and self.failed is None:
            self._say_left_out()
            well = {step.tag for step in self.steps if step.ended}
            ready = [step for step in self.steps if step.child is None and self.waits[step.tag] <= well]
            if not ready or len(self.running) >= self.at_once:
                return
            self._start(ready[0])

    def _say_left_out(self):
        """The left-out lines whose every earlier step has started."""
        for at in range(self.said, len(self.plan)):
            item = self.plan[at]
            if isinstance(item, Step):
                if item.child is None:
                    return
            else:
                block = self.printer.open()
                block.put(OUT, item)
                block.closed = True
            self.said = at + 1

    def _start(self, step):
        step.block = self.printer.open()
        step.block.put(OUT, step.label())
        step.block.put(OUT, "    nice -n %s %s" % (self.nice, step.line))
        self.printer.flush()
        step.began = int(time.time())
        step.beside = bool(self.running)
        step.godot = step_folders.uses_godot(step_folders._code(step.tag), step.words)
        env = dict(os.environ)
        env.pop(steps_beside.ENV, None)
        if self.ledger:
            steps_beside.note(self.ledger, start=step.tag, godot=step.godot)
            env[steps_beside.ENV] = self.ledger
        for other in self.running:
            other.beside = True
        scheduler = os.getpid()
        command = ["nice", "-n", self.nice, "python3", "-m", "bake.step_folders", "run", step.tag, "--work=" + self.work]
        command += ["--manual-from=" + self.manual_from] if self.manual_from is not None else []
        step.child = subprocess.Popen([*command, "--", *step.words], env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                      pass_fds=step_folders.lock_fds(), preexec_fn=lambda: die_with_parent(signal.SIGTERM, scheduler))
        self.running.append(step)
        self.started.append(step)
        for stream, pipe in ((OUT, step.child.stdout), (ERR, step.child.stderr)):
            step.rest[stream] = b""
            self.selector.register(pipe, selectors.EVENT_READ, (step, stream, pipe))

    def _pass_stops(self):
        for step in self.running:
            while step.stops < self.stops:
                step.stops += 1
                self._tell(step)

    def _tell(self, step):
        if step.child.poll() is None:
            step.child.send_signal(signal.SIGTERM)
            step.told = True

    def _read(self, fd, step, stream, pipe):
        data = os.read(fd, 65536)
        *lines, step.rest[stream] = (step.rest[stream] + data).split(b"\n")
        if not data:
            lines = [step.rest.pop(stream)]
            lines = lines if lines[0] else []
            self.selector.unregister(pipe)
            pipe.close()
        for line in lines:
            step.block.put(stream, ("    " if stream == OUT else "") + os.fsdecode(line))
        if not step.rest:
            self._ended(step)

    def _ended(self, step):
        code = step.child.wait()
        step.code = code if code >= 0 else 128 - code
        step.wall = int(time.time()) - step.began
        self.running.remove(step)
        if self.ledger:
            steps_beside.note(self.ledger, end=step.tag, code=step.code)
        if self.stops or (step.told and step.code):
            step.told = True
            step.block.put(ERR, "    STOPPED (exit %d); what it finished is in the store" % step.code)
        elif step.code:
            self._fail(step)
        else:
            step.ended = True
            step.told = False
        step.block.closed = True

    def _fail(self, step):
        step.block.put(ERR, "    FAILED (exit %d after %d s)" % (step.code, step.wall))
        for line in step_folders.failure_report(os.path.join(step_folders.folder(self.work, step.tag), step_folders.LOG)):
            step.block.put(ERR, "      " + line)
        if self.failed is not None:
            return
        self.failed = step
        if step.godot or not step.beside:
            asked = subprocess.run(["tools/godot_slot.sh", "--refusal=%d" % step.began], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            self.no_slot = os.fsdecode(asked.stdout).rstrip("\n").split("\t", 1)[-1]
        for other in self.running:
            self._tell(other)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--work", required=True)
    parser.add_argument("--nice", default="0")
    parser.add_argument("--manual-from", default=None)
    parser.add_argument("--parent", type=int, required=True, help="release.sh's process: the steps stop when it ends")
    args = parser.parse_args(argv)
    die_with_parent(signal.SIGTERM, args.parent)
    plan = read_plan(sys.stdin.buffer.read())
    return Schedule(plan, os.path.abspath(args.work), args.nice, args.manual_from, int(paths.machine("BAKE_STEPS", "1"))).run()


if __name__ == "__main__":
    sys.exit(main())
