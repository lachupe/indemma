"""The verifier without Godot: the real tools/verifier.sh in a scratch repository (tests/quick_gate_support.py).

    python3 -m unittest tests.test_quick_gate_verifier
"""
# reads: world
import fcntl
import shutil
import subprocess
import time
import unittest
from pathlib import Path

from tests.quick_gate_support import TIERS, Scratch


class Verifier(Scratch):
    def verifier(self, *args, **env):
        done = self.run_in("tools/verifier.sh", *args, **env)
        return done.returncode, done.stdout + done.stderr

    def status(self):
        return (self.repo / ".git/verifier/status").read_text()

    def test_green_then_the_landing_that_broke_a_test_is_named(self):
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        # Nothing red, and the one map test was not run: never a bare GREEN.
        self.assertIn("result: PARTIAL: fast 5 of 5, map 0 of 1, serial tests with their tiers (the map budget of 900 s)",
                      self.status())
        self.assertIn("not run this head: 1 tests", self.status())
        self.assertEqual((self.repo / ".git/verifier/runs" / self.git("rev-parse", "--short", "HEAD") / "not-run.txt")
                         .read_text().split(), ["gamma_smoke"])
        self.assertIn("alpha_smoke", self.engine_ran())
        # Four landings; the second breaks beta_smoke, and it stays broken.
        heads = []
        for i, change in enumerate(("src/one.gd", "tests/beta_smoke.gd", "src/three.gd", "src/four.gd")):
            (self.repo / change).write_text("# FAIL\n" if change.endswith("beta_smoke.gd") else f"# {i}\n")
            heads.append(self.commit(f"landing {i}"))
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("result: RED", status)
        self.assertIn("beta_smoke: broken by the landing", status)
        self.assertIn("landing 1", status)
        self.assertEqual((self.repo / ".git/verifier/red/beta_smoke").read_text().strip(), heads[1])
        reports = list((self.repo / ".git/verifier/reports").glob("*-beta_smoke.md"))
        self.assertEqual(len(reports), 1)
        report = reports[0].read_text()
        self.assertIn(heads[1], report)
        self.assertIn("reverted and landed nothing", report)
        # Nothing in the repository moved, and the worktree is back at the head.
        self.assertEqual(self.git("rev-parse", "main"), heads[3])
        self.assertEqual(self.git("rev-parse", "HEAD", cwd=self.tmp / "verifier-wt"), heads[3])
        self.assertEqual(self.git("status", "--porcelain"), "")
        # Still red at the next head: named again, not searched again; green again: forgotten.
        (self.repo / "src/five.gd").write_text("# 5\n")
        self.commit("landing 4")
        self.engine_ran()
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertIn("still red since the landing", self.status())
        self.assertEqual(self.engine_ran().count("beta_smoke"), 1)
        (self.repo / "tests/beta_smoke.gd").write_text("# mended\n")
        self.commit("landing 5")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/beta_smoke").exists())
        self.assertEqual(self.git("rev-parse", "HEAD"), (self.repo / ".git/verifier/last-green").read_text().strip())

    def config(self, text):
        folder = self.repo / ".git/verifier"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "config").write_text(text)

    def red(self, name):
        return (self.repo / ".git/verifier/red" / name).read_text().split()

    def test_the_whole_map_tier_by_the_config(self):
        self.config("# the desktop\njobs = 3\nmap = whole   # every map test\nstagger = 0\nnonsense = 1\nserial_every = many\n")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        status = self.status()
        self.assertIn("result: GREEN: fast 4 of 4, map 1 of 1, serial 1 of 1", status)
        self.assertIn("settings: jobs 3, map whole, serial idle (every 3), stagger 0, 1 slot(s) left free", status)
        self.assertNotIn("not run this head", status)
        self.assertEqual(sorted(set(self.engine_ran())), ["alpha_smoke", "beta_smoke", "gamma_smoke", "scripts_compile_smoke", "timed_smoke"])
        head = self.git("rev-parse", "HEAD")
        self.assertEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), head)
        self.assertIn("serial_every=many is not understood", said)
        # An option replaces the file's line; the status says what holds now.
        code, said = self.verifier("--status", "--map=budget", "--jobs=1")
        self.assertIn("settings now: jobs 1, map budget (900 s), serial with", said)
        code, said = self.verifier("--status")
        self.assertIn("settings now: jobs 3, map whole", said)
        # A map test no landing touches goes red (its file is no input of the picker's graph for src/): the whole
        # tier finds it, names the landing, and the report is one file.
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 0")
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        broke = self.commit("landing 1")
        (self.repo / "src/two.gd").write_text("# 2\n")
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("result: RED: fast 4 of 4, map 1 of 1, serial 1 of 1", status)
        self.assertIn("gamma_smoke: broken by the landing", status)
        self.assertEqual(self.red("gamma_smoke"), [broke])
        reports = list((self.repo / ".git/verifier/reports").glob("*-gamma_smoke.md"))
        self.assertEqual(len(reports), 1, "the report written when it was red twice is the one the search wrote again")
        self.assertIn(broke, reports[0].read_text())
        log = (self.repo / ".git/verifier/verifier.log").read_text()
        self.assertIn("gamma_smoke: RED TWICE at", log)
        self.assertLess(log.index("gamma_smoke: RED TWICE at"), log.index("gamma_smoke: broken by the landing"))
        self.assertNotEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), self.git("rev-parse", "HEAD"))

    def test_a_test_red_before_the_landings_is_remembered_and_run_again(self):
        # gamma is red at the first head already; in the budget mode nothing picks it there.
        (self.repo / "tests/gamma_smoke.gd").write_text("# FAIL\n")
        first = self.commit("gamma red from the start")
        code, said = self.verifier("--once", "--base=HEAD")
        self.assertEqual(code, 0, said)
        self.assertIn("result: PARTIAL", self.status())
        # The whole tier at the next head: red there, red at the last head verified, so not searched, and REMEMBERED.
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 0")
        code, said = self.verifier("--once", "--map=whole", "--serial=never")
        self.assertEqual(code, 1, said)
        status = self.status()
        self.assertIn("already red at the last head verified", status)
        self.assertIn("serial 1 not run this head (serial = never)", status)
        self.assertEqual(self.red("gamma_smoke"), ["before", first])
        # Back in the budget mode, a landing that picks no map test: gamma is run all the same, and said still red.
        (self.repo / "src/two.gd").write_text("# 2\n")
        self.commit("landing 1")
        self.engine_ran()
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertEqual(self.engine_ran().count("gamma_smoke"), 1, "run once, not searched again")
        self.assertIn("gamma_smoke: still red; it was red before the landings looked at", self.status())
        self.assertIn("result: RED: fast 5 of 5, map 1 of 1", self.status())
        code, said = self.verifier("--status")
        self.assertIn("gamma_smoke: red before the landings looked at", said)
        # Mended: forgotten.
        (self.repo / "tests/gamma_smoke.gd").write_text("# mended\n")
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/gamma_smoke").exists())

    def test_a_red_test_not_searched_is_searched_at_the_next_head(self):
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        base = self.git("rev-parse", "HEAD")
        (self.repo / "tests/beta_smoke.gd").write_text("# FAIL\n")
        broke = self.commit("landing 0")
        code, said = self.verifier("--once", "--bisects=0")
        self.assertEqual(code, 1, said)
        self.assertIn("beta_smoke: red; not run again nor searched", self.status())
        self.assertEqual(self.red("beta_smoke")[:3], ["unknown", broke, base])
        (self.repo / "src/one.gd").write_text("# 1\n")
        self.commit("landing 1")
        code, said = self.verifier("--once")
        self.assertEqual(code, 1, said)
        self.assertIn("beta_smoke: broken by the landing", self.status())
        self.assertEqual(self.red("beta_smoke"), [broke], "searched from the base it had when it went red")
        # A test that left the tree is forgotten.
        self.git("rm", "-q", "tests/beta_smoke.gd")
        (self.repo / "tests/tiers.txt").write_text(TIERS.replace("beta_smoke fast\n", ""))
        self.commit("landing 2")
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)
        self.assertFalse((self.repo / ".git/verifier/red/beta_smoke").exists())

    def test_the_serial_tests_wait_for_a_quiet_head_and_no_longer_than_the_third(self):
        self.config("jobs = 2\nmap = whole\nserial_every = 2\n")
        heads_dir = self.repo / ".git/verifier/heads"
        seen = self.repo / ".git/verifier/last-seen"
        status = self.repo / ".git/verifier/status"
        release = self.tmp / "release"
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo,
                                env={**self.env, "ENGINE_HOLD": str(release), "ENGINE_HOLD_TEST": "gamma_smoke"},
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            deadline = time.time() + 100

            def wait_for(what, condition, releasing=False):
                while not condition():
                    self.assertLess(time.time(), deadline, what)
                    self.assertIsNone(loop.poll(), "the loop ended")
                    if releasing:
                        release.touch()
                    time.sleep(0.05)

            def in_the_map_tier(sha):
                text = status.read_text() if status.exists() else ""
                return sha[:7] in text and "phase: the whole map tier" in text

            heads = [self.git("rev-parse", "HEAD")]
            # A landing arrives while each of the first two heads is in its map tier.
            for i in range(2):
                wait_for(f"head {i} never reached its map tier", lambda: in_the_map_tier(heads[-1]))
                (self.repo / f"src/more{i}.gd").write_text(f"# {i}\n")
                heads.append(self.commit(f"landing {i}"))
                release.touch()
            wait_for("the last head was never verified", lambda: seen.exists() and seen.read_text().strip() == heads[-1],
                     releasing=True)
            said = [(heads_dir / f"{h[:7]}.txt").read_text() for h in heads]
            self.assertIn("serial 1 not run this head (a newer head waited; 1 head(s) without)", said[0])
            self.assertIn("result: GREEN: fast 4 of 4, map 1 of 1, serial 1 not run", said[0])
            self.assertIn("serial 1 of 1", said[1], "the second head in a row runs them whatever waits")
            self.assertIn("serial 1 of 1", said[2], "and a head nothing waits behind runs them")
            self.assertEqual((self.repo / ".git/verifier/last-whole").read_text().strip(), heads[-1])
        finally:
            loop.terminate()
            try:
                loop.wait(timeout=20)
            except subprocess.TimeoutExpired:
                loop.kill()
                loop.wait()

    def test_first_starts_first(self):
        (self.repo / ".git/test-durations").write_text("gamma_smoke 100\ndelta_smoke 50\nomega_smoke 10\n")
        for name in ("delta_smoke", "omega_smoke"):
            (self.repo / "tests" / f"{name}.gd").write_text(f"# {name}\n")
        (self.repo / "tests/tiers.txt").write_text(TIERS + "delta_smoke map\nomega_smoke map\n")
        done, results = self.run_all("--first=omega_smoke,missing_smoke,delta_smoke", "gamma_smoke", "delta_smoke", "omega_smoke")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(self.engine_log.read_text().split(), ["omega_smoke", "delta_smoke", "gamma_smoke"])
        self.engine_log.unlink()
        (self.repo / ".git/test-durations").write_text("gamma_smoke 100\ndelta_smoke 50\nomega_smoke 10\n")
        done, results = self.run_all("--no-cache", "gamma_smoke", "delta_smoke", "omega_smoke")
        self.assertEqual(self.engine_log.read_text().split(), ["gamma_smoke", "delta_smoke", "omega_smoke"])

    def test_one_instance_and_status(self):
        lock = self.repo / ".git/verifier/lock"
        lock.parent.mkdir(parents=True)
        with open(lock, "a") as held:
            fcntl.flock(held, fcntl.LOCK_EX)
            code, said = self.verifier("--once")
            self.assertEqual(code, 2, said)
            self.assertIn("already running", said)
            code, said = self.verifier("--status")
            self.assertEqual(code, 0)
            self.assertIn("verifier: running", said)
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertIn("nothing verified yet", said)

    @unittest.skipUnless(shutil.which("strace"), "strace is not installed")
    def test_it_records_the_lists_of_what_it_ran(self):
        code, said = self.verifier("--once", VERIFIER_RECORD_BUDGET="600")
        self.assertEqual(code, 0, said)
        self.assertIn("lists: 3 of 3 tests without a trusted list traced; now fine-keyed: 3; failed under the tracer: none",
                      self.status())
        # A landing that touches nothing a test opened: the whole head is CACHED, and nothing is traced again.
        self.engine_ran()
        (self.repo / "src/thing.gd").write_text("# changed\n")
        self.commit("a landing outside every list")
        code, said = self.verifier("--once", VERIFIER_RECORD_BUDGET="600")
        self.assertEqual(code, 0, said)
        self.assertEqual([n for n in self.engine_ran() if n != "timed_smoke"], [])
        self.assertNotIn("lists:", self.status())

    def test_the_loop_stops_at_once_and_starts_again(self):
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo, env=self.env,
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            status = self.repo / ".git/verifier/status"
            deadline = time.time() + 60
            while not (status.exists() and "state: idle" in status.read_text()):
                self.assertLess(time.time(), deadline, "the loop never verified the head")
                time.sleep(0.1)
            self.assertIn("result: PARTIAL", status.read_text())
            code, said = self.verifier("--once")
            self.assertEqual(code, 2, said)
            # A new head is picked up by the loop without anyone asking.
            (self.repo / "src/more.gd").write_text("# more\n")
            head = self.commit("a landing")
            seen = self.repo / ".git/verifier/last-seen"
            while seen.read_text().strip() != head:
                self.assertLess(time.time(), deadline, "the loop never saw the new head")
                time.sleep(0.1)
            loop.terminate()
            self.assertEqual(loop.wait(timeout=20), 143)
        finally:
            if loop.poll() is None:
                loop.kill()
                loop.wait()
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertIn("state: stopped", said)
        code, said = self.verifier("--once")
        self.assertEqual(code, 0, said)


    def test_the_nightly_tier_once_a_day_at_the_last_head_when_idle(self):
        (self.repo / "tests/perf_smoke.gd").write_text("# perf_smoke\n")
        with (self.repo / "tests/tiers.txt").open("a") as file:
            file.write("perf_smoke nightly idle\n")
        head = self.commit("a nightly tier")
        # No Godot of anyone else's counts here: the machine's own would make the scratch wait.
        bin_dir = self.tmp / "bin"
        (bin_dir / "ps").write_text("#!/bin/sh\nexit 0\n")
        (bin_dir / "ps").chmod(0o755)
        self.config("nightly_hour = 0\nnightly_load = 100000\n")
        loop = subprocess.Popen(["tools/verifier.sh", "--poll=1"], cwd=self.repo, env={**self.env, "TEST_IDLE_WAIT": "0"},
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        last = self.repo / ".git/verifier/nightly/last"
        try:
            deadline = time.time() + 90
            while not last.exists():
                if time.time() > deadline:
                    log = self.repo / ".git/verifier/verifier.log"
                    runs = "".join(f.read_text() for f in (self.repo / ".git/verifier/nightly").glob("*.log"))
                    self.fail("the nightly tier never ran: " + (log.read_text()[-3000:] if log.exists() else "no log") + runs)
                time.sleep(0.2)
            time.sleep(3)
        finally:
            loop.terminate()
            loop.wait(timeout=20)
        words = last.read_text().split()
        self.assertEqual(words[1:3], [head, "0"], last.read_text())
        self.assertIn("1 of 1 passed", last.read_text())
        # Once a day: the loop kept going and did not run it again.
        self.assertEqual(self.engine_ran().count("perf_smoke"), 1)
        code, said = self.verifier("--status")
        self.assertIn("nightly: " + words[0], said)
        self.assertIn("nightly from 0:00", said)

    def test_stopped_in_the_middle_of_a_test_it_takes_the_test_with_it(self):
        loop = subprocess.Popen(["tools/verifier.sh", "--tests=gamma_smoke"], cwd=self.repo,
                                env={**self.env, "ENGINE_SLEEP": "300"}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        marker = Path(str(self.engine_log) + ".pid")
        try:
            deadline = time.time() + 60
            while not (marker.exists() and marker.read_text().strip()):
                self.assertLess(time.time(), deadline, "the test never started")
                time.sleep(0.1)
            engine = int(marker.read_text())
            loop.terminate()
            self.assertEqual(loop.wait(timeout=20), 143)
            for _ in range(100):
                if not Path(f"/proc/{engine}").exists():
                    break
                time.sleep(0.1)
            self.assertFalse(Path(f"/proc/{engine}").exists(), "the test's process outlived the verifier")
        finally:
            if loop.poll() is None:
                loop.kill()
                loop.wait()
        code, said = self.verifier("--status")
        self.assertIn("verifier: not running", said)
        self.assertFalse((self.repo / ".git/verifier/last-seen").exists(), "a head cut short must not count")



if __name__ == "__main__":
    unittest.main()
