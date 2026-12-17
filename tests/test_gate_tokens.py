"""tools/lib/gate_tokens.sh without Godot: the quick gate's tokens (FIX.899) with `sleep` processes as the gates ahead,
a tokens directory and a godot-slots directory of their own.

    python3 -m unittest tests.test_gate_tokens
"""
import fcntl
import os
import shutil
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
TAKE = 'source tools/machine.sh; source tools/lib/gate_tokens.sh; gate_token_take; code=$?; echo "took $code"; ' \
       '[[ -e "$gate_token" ]] && echo "held"; gate_token_give; [[ -e "${gate_token:-/none}" ]] || echo "given"; exit $code'


def started(pid):
    stat = Path(f"/proc/{pid}/stat").read_text()
    return stat.rsplit(") ", 1)[1].split()[19]


class GateTokens(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="gate-tokens-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.tokens = self.tmp / "tokens"
        self.tokens.mkdir()
        self.slots = self.tmp / "slots"
        self.slots.mkdir()
        self.sleepers = []
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("GATE_", "GODOT_SLOT", "MUME_"))}
        self.env.update(GATE_TOKEN_DIR=str(self.tokens), GATE_TOKEN_POLL="0.05", GATE_TOKEN_WAIT="1",
                        GODOT_SLOT_DIR=str(self.slots), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"),
                        TMPDIR=str(self.tmp))

    def tearDown(self):
        for sleeper in self.sleepers:
            sleeper.kill()
            sleeper.wait()

    def gate_ahead(self, when=1):
        sleeper = subprocess.Popen(["sleep", "60"])
        self.sleepers.append(sleeper)
        token = self.tokens / f"{when:016d}{sleeper.pid:08d}"
        token.write_text(f"{sleeper.pid} {started(sleeper.pid)}\n")
        return sleeper, token

    def take(self, **env):
        done = subprocess.run(["bash", "-c", TAKE], cwd=REAL, env={**self.env, **env}, capture_output=True, text=True,
                              timeout=60)
        return done.returncode, done.stdout + done.stderr

    def test_a_token_while_fewer_gates_than_the_limit_run(self):
        self.gate_ahead()
        self.gate_ahead()
        code, said = self.take()
        self.assertEqual(code, 0, said)
        self.assertIn("held", said)
        self.assertIn("given", said)
        self.assertEqual(len(list(self.tokens.iterdir())), 2, "only the gates ahead keep theirs")

    def test_the_limit_waits_and_says_why(self):
        for _ in range(3):
            self.gate_ahead()
        code, said = self.take()
        self.assertEqual(code, 75, said)
        self.assertIn("waiting for a gate token: 3 gate(s) ahead, 3 at once", said)
        self.assertEqual(len(list(self.tokens.iterdir())), 3, "the waiter's token is gone")

    def test_the_machine_key_sets_the_limit(self):
        self.gate_ahead()
        (self.tmp / "machine.conf").write_text("GATE_TOKENS=1\n")
        code, said = self.take()
        self.assertEqual(code, 75, said)
        self.assertIn("1 gate(s) ahead, 1 at once", said)

    def test_first_come_first_served(self):
        self.gate_ahead()
        self.gate_ahead()
        self.gate_ahead(when=int(time.time() * 1e6) + 10**12)
        code, said = self.take()
        self.assertEqual(code, 0, "a later gate does not count against an earlier one: " + said)

    def test_gates_started_together_never_exceed_the_limit(self):
        (self.tmp / "machine.conf").write_text("GATE_TOKENS=1\n")
        inside = self.tmp / "inside"
        inside.mkdir()
        hold = ('source tools/machine.sh; source tools/lib/gate_tokens.sh; gate_token_take || exit $?; '
                f'touch "{inside}/$$"; n=$(ls "{inside}" | wc -l); (( n > 1 )) && echo overlap; sleep 0.1; '
                f'rm -f "{inside}/$$"; gate_token_give')
        gates = [subprocess.Popen(["bash", "-c", hold], cwd=REAL, env={**self.env, "GATE_TOKEN_WAIT": "60"},
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for _ in range(12)]
        said = [gate.communicate(timeout=120)[0] for gate in gates]
        self.assertEqual([gate.returncode for gate in gates], [0] * 12, said)
        self.assertFalse(any("overlap" in s for s in said), said)

    def test_a_waiter_takes_the_token_a_finished_gate_gives_back(self):
        first, _ = self.gate_ahead()
        for _ in range(2):
            self.gate_ahead()
        waiter = subprocess.Popen(["bash", "-c", TAKE], cwd=REAL, env={**self.env, "GATE_TOKEN_WAIT": "30"},
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        time.sleep(0.5)
        self.assertIsNone(waiter.poll())
        first.kill()
        first.wait()
        said, _ = waiter.communicate(timeout=30)
        self.assertEqual(waiter.returncode, 0, said)

    def test_a_killed_gates_token_no_longer_counts_and_is_removed(self):
        for _ in range(3):
            sleeper, token = self.gate_ahead()
        sleeper.kill()
        sleeper.wait()
        code, said = self.take()
        self.assertEqual(code, 0, said)
        self.assertFalse(token.exists())
        reused = self.tokens / f"{2:016d}{os.getpid():08d}"
        reused.write_text(f"{os.getpid()} 1\n")
        code, said = self.take()
        self.assertEqual(code, 0, "a pid whose start time differs is another process: " + said)
        self.assertFalse(reused.exists())

    def test_one_token_while_a_package_runs(self):
        self.gate_ahead()
        (self.slots / "package").write_text("1 1 s1217x\n")
        with open(self.slots / "package.live", "a") as mark:
            fcntl.flock(mark, fcntl.LOCK_EX)
            code, said = self.take()
            self.assertEqual(code, 75, said)
            self.assertIn("1 gate(s) ahead, 1 at once, a package runs", said)
        code, said = self.take()
        self.assertEqual(code, 0, said)


if __name__ == "__main__":
    unittest.main()
