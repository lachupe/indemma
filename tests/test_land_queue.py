import fcntl
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REAL_FILES = (
    "tools/land.sh",
    "tools/land_package.sh",
    "tools/landing_queue.py",
    "tools/machine_lease.py",
    "tools/bake_candidates.py",
    "tools/package_locks.sh",
    "tools/godot_slot.sh",
    "tools/lib/peak_rss.py",
    "tools/machine.sh",
    "tools/lib/machine.sh",
    "tools/lib/disk_floor.sh",
    "tools/lib/land_turns.sh",
    "tools/lib/conflict_resolvers.sh",
    "tools/lib/path_lists.sh",
    "tools/lib/stale_tools.sh",
    "tools/lib/job.sh",
    "tools/lib/detach.sh",
    "tools/package_status.py",
    "tools/gate_results.py",
    "tools/gate_retest.py",
    "tools/changelog_add.py",
    "tools/changelog_roll.py",
    "tools/merge_allowlist.py",
    "tools/worktree_remove.py",
    "tools/trailers.py",
    "bake/__init__.py",
    "bake/shared/__init__.py",
    "bake/shared/paths.py",
    "bake/shared/code_ran.py",
)
REAL_FILES = tuple(dict.fromkeys((*REAL_FILES, *(str(p.relative_to(ROOT)) for p in (ROOT / "tools").glob("status*.py")))))

STUBS = {
    "tools/status.py": 'import os, sys\nif sys.argv[1] == "notify":\n    open(os.environ["NOTICES"], "a").write(" ".join(sys.argv[2:]) + "\\n")\n',
    "tools/sync_checkout.sh": "#!/usr/bin/env bash\nexit 0\n",
    "tools/place_by_hand.py": "import sys\n",
    "tools/store.sh": "#!/usr/bin/env bash\nexit 0\n",
    "tools/preflight.sh": "#!/usr/bin/env bash\nexit 0\n",
    "tools/preflight.py": "import sys\n",
    "tools/publish_pending.sh": '#!/usr/bin/env bash\necho "publish: nothing to send"\n',
    "tools/worktree_setup.sh": "#!/usr/bin/env bash\nexit 0\n",
    "tools/land_stages.py": "import sys\n",
    "tools/records.py": 'import sys\nif sys.argv[1:2] == ["carry"]:\n    print("carried 0 record paths")\n',
    "tools/store_paths.py": (
        'import os, sys\n'
        'key = sys.argv[1] if len(sys.argv) > 1 else ""\n'
        'if key == "storage":\n'
        '    print(os.environ["STUB_STORAGE"])\n'
        'elif key == "map":\n'
        '    print(os.environ["STUB_MAP"])\n'
        'elif key == "sibling":\n'
        '    print(os.environ["LAND_WORKTREE"])\n'
    ),
    "run.sh": '#!/usr/bin/env bash\necho "found: 0 flagged entries"\n',
    "bake/layout_py/__init__.py": "",
    "bake/layout_py/found_fresh.py": 'import sys\nif "--authoring-paths" in sys.argv:\n    print("data/overlays")\n',
    "bake/layout_py/found_review.py": "",
    "bake/shared/count_bands.py": 'import sys\nprint("ok:   " + sys.argv[-1].split("=", 1)[1])\n',
    "tools/quick_gate.sh": (
        '#!/usr/bin/env bash\n'
        'br="$(git symbolic-ref --short -q HEAD | tr / -)"\n'
        'echo "start:$br" >> "$EVENT_LOG"\n'
        'while [[ -e "$HOLD_DIR/$br" ]]; do sleep 0.05; done\n'
        'status=0\n'
        '[[ -e "$FAIL_DIR/$br" ]] && status=1\n'
        'if [[ -n "${STUB_NEEDS_SLOT:-}" ]]; then GODOT_SLOT_WAIT=0 GODOT_SLOT_KEY=tests/x.gd tools/godot_slot.sh true || status=$?; fi\n'
        'python3 tools/gate_results.py record --kind=stub --status="$status" --line="stub gate" '
        '--checks-failed=0 --named="" --phase="${GATE_PHASE:-}" > /dev/null || exit 1\n'
        'echo "end:$br" >> "$EVENT_LOG"\n'
        'exit "$status"\n'
    ),
}


def git(cwd, *args):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True).stdout.strip()


def wait_until(predicate, timeout=30.0, what="condition"):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.05)
    raise AssertionError(f"timed out waiting for {what}")


class LandingScratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="land-queue-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.origin = self.tmp / "origin.git"
        git(self.tmp, "init", "-q", "--bare", "-b", "main", str(self.origin))
        self.home = self.tmp / "home"
        git(self.tmp, "clone", "-q", str(self.origin), str(self.home))
        git(self.home, "checkout", "-q", "-b", "main")
        for rel in REAL_FILES:
            dest = self.home / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / rel, dest)
            if rel.endswith(".sh"):
                dest.chmod(0o755)
        for rel, body in STUBS.items():
            dest = self.home / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_text(body)
            if rel.endswith(".sh"):
                dest.chmod(0o755)
        (self.home / "CHANGELOG.md").write_text("# Changelog\n\n")
        (self.home / ".gitignore").write_text("__pycache__/\n")
        git(self.home, "add", "-A")
        git(self.home, "commit", "-qm", "base")
        git(self.home, "push", "-q", "origin", "main")

        self.storage = self.tmp / "storage"
        self.storage.mkdir()
        self.wt = self.tmp / "landing-wt"
        git(self.home, "worktree", "add", "-q", "-b", "land-seat", str(self.wt), "origin/main")
        self.hold_dir = self.tmp / "hold"
        self.hold_dir.mkdir()
        self.fail_dir = self.tmp / "fail"
        self.fail_dir.mkdir()
        self.event_log = self.tmp / "events.log"
        self.event_log.write_text("")
        self.turn_dir = self.home / ".git/landing-turns"
        self.slots_dir = self.home / ".git/godot-slots"

        self.env = {
            k: v for k, v in os.environ.items()
            if not k.startswith(("GIT_", "GODOT_SLOT", "MUME_", "LAND_", "BAKE_", "GATE_"))
        }
        self.env.update(
            ROLE="integrator",
            MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
            MUME_GATE_STORAGE=str(self.tmp / "gate-store"),
            MUME_STATUS_DIR=str(self.tmp / "status"),
            SCRATCH=str(self.tmp / "scratch"),
            JOBS_DIR=str(self.tmp / "jobs"),
            LAND_WORKTREE=str(self.wt),
            STUB_STORAGE=str(self.storage),
            STUB_MAP=str(self.tmp / "map.xml"),
            BAKE_LOCK=str(self.storage / "bake.lock"),
            GODOT_SLOT_DIR=str(self.slots_dir),
            GODOT_SLOT_POLL="0.05",
            GODOT_SLOT_GB="0",
            LAND_TURN_DIR=str(self.turn_dir),
            LAND_TURN_POLL="0.05",
            WORKTREE_READY_SKIP="1",
            LAND_EMAIL="t@t",
            EVENT_LOG=str(self.event_log),
            NOTICES=str(self.tmp / "notices"),
            HOLD_DIR=str(self.hold_dir),
            FAIL_DIR=str(self.fail_dir),
            GIT_AUTHOR_NAME="t",
            GIT_AUTHOR_EMAIL="t@t",
            GIT_COMMITTER_NAME="t",
            GIT_COMMITTER_EMAIL="t@t",
        )
        self.procs = []

    def tearDown(self):
        for p in self.procs:
            if p.poll() is None:
                p.kill()
                p.wait(timeout=5)
            for stream in (p.stdout, p.stderr):
                if stream is not None:
                    stream.close()

    def make_branch(self, name, filename):
        work = self.tmp / ("wt-" + name.replace("/", "-"))
        git(self.home, "fetch", "-q", "origin")
        git(self.home, "worktree", "add", "-q", "-b", name, str(work), "origin/main")
        (work / filename).write_text(name + "\n")
        git(work, "add", filename)
        git(work, "commit", "-qm", f"{name}\n\nChangelog: {name}")
        git(work, "push", "-q", "origin", name)
        return work

    def events(self):
        return [line for line in self.event_log.read_text().splitlines() if line]

    def tickets(self, kind):
        if not self.turn_dir.exists():
            return []
        return sorted(p.name for p in self.turn_dir.glob(f"*-{kind}-*"))

    def start_landing(self, wt, *extra_args):
        p = subprocess.Popen(
            ["bash", "tools/land.sh", "--session=test", "--gate", "--after-package=2", *extra_args],
            cwd=wt,
            env=self.env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        self.procs.append(p)
        return p

    def start_package(self, *args):
        p = subprocess.Popen(
            ["bash", str(self.home / "tools/land_package.sh"), *args],
            cwd=self.home,
            env=self.env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        self.procs.append(p)
        return p

    def queue_package(self, *args):
        done = subprocess.run(
            [sys.executable, str(self.home / "tools/landing_queue.py"),
             f"--queue={self.storage / 'landing-queue.txt'}", *args],
            cwd=self.home,
            env=self.env,
            capture_output=True,
            text=True,
        )
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        return done.stdout.splitlines()

    def memory(self, gb):
        fresh = self.tmp / "meminfo.new"
        fresh.write_text(f"MemTotal:       31457280 kB\nMemAvailable:   {int(gb * 1048576)} kB\n")
        fresh.rename(self.tmp / "meminfo")

    def needs_a_slot(self, gb, poll="0.2"):
        (self.tmp / "no-zones").mkdir()
        self.memory(gb)
        self.env.update(STUB_NEEDS_SLOT="1", GODOT_SLOT_MEMINFO=str(self.tmp / "meminfo"), GODOT_SLOT_MEM_GB="6", GODOT_SLOT_LOAD="0",
                        GODOT_SLOT_THERMAL_DIR=str(self.tmp / "no-zones"), GODOT_SLOT_PRESSURE=str(self.tmp / "none"), GODOT_SLOT_PLAYER="0",
                        LANDING_HOLD_POLL=poll)

    def queued(self):
        return [line for line in self.queue_package("show") if not line.startswith("landing_queue: ")]

    def notices(self):
        path = self.tmp / "notices"
        return path.read_text().splitlines() if path.exists() else []

    def steps(self, name):
        log = self.storage / "packages" / name / "steps.log"
        return log.read_text() if log.exists() else ""

    def ended(self, process, code):
        out, err = process.communicate(timeout=120)
        self.assertEqual(process.returncode, code, out + err)


class LandQueueOrderTest(LandingScratch):
    def test_package_queued_after_waiting_gate_landings_waits_for_both(self):
        self.make_branch("feat/p1", "p1.txt")
        self.make_branch("feat/p2", "p2.txt")
        wt_a = self.make_branch("fix/a", "a.txt")
        wt_b = self.make_branch("fix/b", "b.txt")

        (self.hold_dir / "land-p1").touch()
        p1 = self.start_package("p1", "--alone", "feat/p1")
        wait_until(lambda: "start:land-p1" in self.events(), what="p1 live")

        land_a = self.start_landing(wt_a)
        wait_until(lambda: len(self.tickets("land")) == 1, what="landing A ticket")
        land_b = self.start_landing(wt_b)
        wait_until(lambda: len(self.tickets("land")) == 2, what="landing B ticket")
        p2 = self.start_package("p2", "--alone", "feat/p2")
        wait_until(lambda: len(self.tickets("pkg")) == 1, what="package p2 ticket")

        (self.hold_dir / "land-p1").unlink()
        for proc in (p1, land_a, land_b, p2):
            out, err = proc.communicate(timeout=60)
            land_log = ""
            for pkg in ("p1", "p2"):
                lp = self.storage / "packages" / pkg / "land.log"
                if lp.exists():
                    land_log += f"\n--- {pkg} land.log ---\n" + lp.read_text()
            self.assertEqual(proc.returncode, 0, out + err + land_log)

        ev = self.events()
        self.assertLess(ev.index("end:fix-a"), ev.index("start:land-p2"), ev)
        self.assertLess(ev.index("end:fix-b"), ev.index("start:land-p2"), ev)

    def test_package_from_landing_queue_file_yields_to_older_gate_landings_and_precedes_newer(self):
        self.make_branch("feat/p1", "p1.txt")
        self.make_branch("feat/p2", "p2.txt")
        wt_a = self.make_branch("fix/a", "a.txt")
        wt_b = self.make_branch("fix/b", "b.txt")
        wt_c = self.make_branch("fix/c", "c.txt")

        (self.hold_dir / "land-p1").touch()
        p1 = self.start_package("p1", "--alone", "feat/p1")
        wait_until(lambda: "start:land-p1" in self.events(), what="p1 live")

        land_a = self.start_landing(wt_a)
        wait_until(lambda: len(self.tickets("land")) == 1, what="landing A ticket")
        land_b = self.start_landing(wt_b)
        wait_until(lambda: len(self.tickets("land")) == 2, what="landing B ticket")

        self.queue_package("add", "p2", "--alone", "feat/p2")
        time.sleep(0.05)

        land_c = self.start_landing(wt_c)
        wait_until(lambda: len(self.tickets("land")) == 3, what="landing C ticket")

        (self.hold_dir / "land-p1").unlink()
        for proc in (p1, land_a, land_b, land_c):
            out, err = proc.communicate(timeout=60)
            self.assertEqual(proc.returncode, 0, out + err)
        wait_until(lambda: "end:land-p2" in self.events(), what="p2 finished")

        ev = self.events()
        self.assertLess(ev.index("end:fix-a"), ev.index("start:land-p2"), ev)
        self.assertLess(ev.index("end:fix-b"), ev.index("start:land-p2"), ev)
        self.assertLess(ev.index("end:land-p2"), ev.index("start:fix-c"), ev)

    def test_gate_landing_queued_after_package_waits_for_that_package(self):
        self.make_branch("feat/p1", "p1.txt")
        self.make_branch("feat/p2", "p2.txt")
        wt_a = self.make_branch("fix/a", "a.txt")

        (self.hold_dir / "land-p1").touch()
        p1 = self.start_package("p1", "--alone", "feat/p1")
        wait_until(lambda: "start:land-p1" in self.events(), what="p1 live")

        self.queue_package("add", "p2", "--alone", "feat/p2")
        time.sleep(0.05)

        land_a = self.start_landing(wt_a)
        wait_until(lambda: len(self.tickets("land")) == 1, what="landing A ticket")

        (self.hold_dir / "land-p1").unlink()
        for proc in (p1, land_a):
            out, err = proc.communicate(timeout=60)
            self.assertEqual(proc.returncode, 0, out + err)
        wait_until(lambda: "end:land-p2" in self.events(), what="p2 finished")

        ev = self.events()
        self.assertLess(ev.index("end:land-p2"), ev.index("start:fix-a"), ev)

    def test_failed_or_killed_gate_landing_does_not_block_queued_package(self):
        self.make_branch("feat/p1", "p1.txt")
        self.make_branch("feat/p2", "p2.txt")
        wt_a = self.make_branch("fix/a", "a.txt")
        wt_b = self.make_branch("fix/b", "b.txt")

        (self.hold_dir / "land-p1").touch()
        (self.fail_dir / "fix-a").touch()
        p1 = self.start_package("p1", "--alone", "feat/p1")
        wait_until(lambda: "start:land-p1" in self.events(), what="p1 live")

        land_a = self.start_landing(wt_a)
        wait_until(lambda: len(self.tickets("land")) == 1, what="landing A ticket")
        land_b = self.start_landing(wt_b)
        wait_until(lambda: len(self.tickets("land")) == 2, what="landing B ticket")
        p2 = self.start_package("p2", "--alone", "feat/p2")
        wait_until(lambda: len(self.tickets("pkg")) == 1, what="package p2 ticket")

        os.kill(land_b.pid, signal.SIGKILL)
        land_b.wait(timeout=10)
        (self.hold_dir / "land-p1").unlink()

        out1, err1 = p1.communicate(timeout=60)
        self.assertEqual(p1.returncode, 0, out1 + err1)
        out_a, err_a = land_a.communicate(timeout=60)
        self.assertEqual(land_a.returncode, 1, out_a + err_a)
        out2, err2 = p2.communicate(timeout=60)
        self.assertEqual(p2.returncode, 0, out2 + err2)

        ev = self.events()
        self.assertLess(ev.index("end:fix-a"), ev.index("start:land-p2"), ev)

    def test_a_package_without_a_slot_holds_the_queue_and_all_land_once_there_is_room(self):
        for name in "abc":
            self.make_branch("fix/" + name, name + ".txt")
        (self.storage / "landing-queue.txt").write_text("pb --alone fix/b\npc --alone fix/c\n")
        self.needs_a_slot(2)
        self.ended(self.start_package("pa", "--alone", "fix/a"), 75)
        self.assertEqual(self.queued(), ["--resume pa", "pb --alone fix/b", "pc --alone fix/c"])
        self.assertIn("under 6 GB of memory available", self.steps("pa"))
        self.assertNotIn("FAILED", self.steps("pa"))
        time.sleep(1.5)
        self.assertEqual(self.steps("pb") + self.steps("pc"), "")
        self.assertIn("HELD since", self.queue_package("show")[0])
        said = [line for line in self.notices() if "NO SLOT" in line]
        self.assertEqual(len(said), 1, self.notices())
        self.assertIn("start --now", said[0])
        self.memory(12)
        wait_until(lambda: "LANDED" in self.steps("pc"), 120, "pc landed")
        for name in ("pa", "pb"):
            self.assertIn("LANDED", self.steps(name))
        wait_until(lambda: not (self.storage / "landing-queue.hold").exists(), what="the hold's record is gone")
        self.assertEqual(self.queued(), [])
        self.assertEqual([line for line in self.notices() if "NO SLOT" in line], said)

    def test_a_red_package_starts_the_next_as_before(self):
        for name in "ab":
            self.make_branch("fix/" + name, name + ".txt")
        self.queue_package("add", "--no-start", "pb", "--alone", "--sides-probe=warn:two words * [ab]", "fix/b")
        (self.fail_dir / "land-pa").touch()
        self.ended(self.start_package("pa", "--alone", "fix/a"), 1)
        self.assertIn("FAILED: land.sh exit 1", self.steps("pa"))
        wait_until(lambda: "LANDED" in self.steps("pb"), 120, "pb landed")
        self.assertFalse((self.storage / "landing-queue.hold").exists())

    def test_a_held_package_resumed_by_hand_runs_once_and_its_end_starts_the_next(self):
        for name in "ab":
            self.make_branch("fix/" + name, name + ".txt")
        (self.storage / "landing-queue.txt").write_text("pb --alone fix/b\n")
        self.needs_a_slot(2, poll="600")
        self.ended(self.start_package("pa", "--alone", "fix/a"), 75)
        self.memory(12)
        self.ended(self.start_package("--resume", "pa"), 0)
        wait_until(lambda: "LANDED" in self.steps("pb"), 120, "pb landed")
        self.assertEqual(self.steps("pa").count("RESUME at"), 1)
        self.assertEqual(self.queued(), [])

    def test_branches_added_to_a_held_line_land_with_the_package_started_by_hand(self):
        for name in "ab":
            self.make_branch("fix/" + name, name + ".txt")
        self.env.update(PACKAGE_LOCK_WAIT="1", LANDING_HOLD_POLL="600")
        with open(self.storage / "bake.lock", "a") as bake:
            fcntl.flock(bake, fcntl.LOCK_EX)
            self.ended(self.start_package("pa", "fix/a"), 75)
        self.queue_package("add", "other", "fix/b")
        self.assertEqual(self.queued(), ["pa fix/a fix/b"])
        self.ended(self.start_package("pa", "fix/a"), 0)
        self.assertIn("merged fix/b", self.steps("pa"))
        self.assertEqual(self.queued(), [])

    def test_a_shared_checkout_with_an_older_queue_tool_starts_nothing_and_the_notice_says_how_to_go_on(self):
        for name in "ab":
            self.make_branch("fix/" + name, name + ".txt")
        (self.storage / "landing-queue.txt").write_text("pb --alone fix/b\n")
        older = self.home / "tools/landing_queue.py"
        older.write_text(older.read_text().replace(', "hold", "began", "watch")', ")"))
        self.needs_a_slot(2)
        self.ended(self.start_package("pa", "--alone", "fix/a"), 75)
        time.sleep(1)
        self.assertEqual(self.queued(), ["pb --alone fix/b"])
        self.assertEqual(self.steps("pb"), "")
        said = [line for line in self.notices() if "NO SLOT" in line]
        self.assertEqual(len(said), 1, self.notices())
        self.assertIn("could not be held", said[0])
        self.assertIn("tools/land_package.sh --resume pa", said[0])

    def test_a_package_whose_wait_for_the_bake_lock_ran_out_is_back_first_and_lands_once_it_is_free(self):
        for name in "ab":
            self.make_branch("fix/" + name, name + ".txt")
        (self.storage / "landing-queue.txt").write_text("pa --alone fix/a\npb --alone fix/b\n")
        self.env.update(PACKAGE_LOCK_WAIT="1", LANDING_HOLD_POLL="0.2")
        with open(self.storage / "bake.lock", "a") as bake:
            fcntl.flock(bake, fcntl.LOCK_EX)
            self.queue_package("start")
            wait_until(lambda: (self.storage / "landing-queue.hold").exists(), 60, "the hold")
            wait_until(lambda: self.notices(), what="the notice")
            time.sleep(1)
            self.assertEqual(self.queued(), ["pa --alone fix/a", "pb --alone fix/b"])
            self.assertEqual(len(self.notices()), 1)
            self.assertIn("pa did NOT START: the bake lock was not free within 1 s", self.notices()[0])
            self.assertEqual(self.steps("pa") + self.steps("pb"), "")
        wait_until(lambda: "LANDED" in self.steps("pb"), 120, "pb landed")
        self.assertIn("LANDED", self.steps("pa"))

    def test_landing_queue_pop_preserves_enqueue_time_across_batching(self):
        queue = self.tmp / "q.txt"
        env = {**self.env, "LANDING_QUEUE_STATUS": "true"}
        run = lambda *args: subprocess.run(
            [sys.executable, str(ROOT / "tools/landing_queue.py"), f"--queue={queue}", *args],
            capture_output=True, text=True, env=env, check=True,
        ).stdout.splitlines()

        run("add", "m1", "fix/a")
        time.sleep(0.02)
        run("add", "alone1", "--alone", "feat/big")
        time.sleep(0.02)
        run("add", "m2", "fix/b")

        first = run("pop")[0]
        second = run("pop")[0]
        ts1, rest1 = first.split(" ", 1)
        ts2, rest2 = second.split(" ", 1)
        self.assertEqual(rest1, "m1 fix/a fix/b")
        self.assertEqual(rest2, "alone1 --alone feat/big")
        self.assertLess(int(ts1), int(ts2))
        self.assertEqual(run("pop"), [])
        self.assertFalse(Path(str(queue) + ".times.json").exists())


if __name__ == "__main__":
    unittest.main()
