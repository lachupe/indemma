import json
import os
import sys
import unittest
from pathlib import Path

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path[:0] = [os.path.join(ROOT, "tools"), TESTS]

import gate_results  # noqa: E402
import gate_retest  # noqa: E402
import test_gate_results  # noqa: E402
import test_landing  # noqa: E402


class LeftToPass(test_gate_results.GateRepository, unittest.TestCase):
    def record(self, head, when, name="", **fields):
        row = {"head": head, "branch": "main", "kind": "landing", "status": 1, "dirty": False, "recorded": when, "full_gate": True, "named": [], "phase": "",
               "reds": [], "passed": [], "shared_reds": [], "python_reds": [], "bad_checks": [], "checks_failed": False, **fields}
        path = gate_results.records() / f"{name or head}.json"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(row))

    def setUp(self):
        super().setUp()
        base = self.commit("src/base.gd", "0")
        test_gate_results.git(self.repo, "update-ref", "refs/remotes/origin/main", base)
        self.baked = self.commit("data/world/a.json", "1")
        self.record(self.baked, 10, reds=["a_smoke", "b_smoke"], python_reds=["test_c.py"], passed=["d_smoke"],
                    bad_checks=["python"], checks_failed=True)

    def test_the_failed_tests_alone_are_left_after_a_fix(self):
        head = self.commit("src/a.gd", "2")
        self.assertEqual(gate_retest.left(head)[1], {"a_smoke", "b_smoke", "test_c"})

    def test_what_passed_since_is_no_longer_left_and_a_new_red_is(self):
        head = self.commit("src/a.gd", "2")
        self.record(head, 20, full_gate=False, named=["a_smoke", "test_c"], passed=["a_smoke", "test_c.py"], reds=["e_smoke"])
        self.assertEqual(gate_retest.left(head)[1], {"b_smoke", "e_smoke"})

    def test_a_test_that_got_no_slot_is_left(self):
        head = self.commit("src/a.gd", "2")
        self.record(head, 20, reds=[], not_run=["f_smoke"])
        self.assertEqual(gate_retest.left(head)[1], {"f_smoke"})

    def test_a_pass_on_another_world_does_not_count(self):
        git = test_gate_results.git
        git(self.repo, "checkout", "-q", "-b", "fix", self.baked + "~1")
        fix = self.commit("src/fix.gd", "2")
        self.record(fix, 20, full_gate=False, named=["a_smoke"], passed=["a_smoke"])
        git(self.repo, "checkout", "-q", "main")
        git(self.repo, "merge", "-q", "-m", "m", "fix")
        self.assertIn("a_smoke", gate_retest.left(git(self.repo, "rev-parse", "HEAD"))[1])

    def test_a_merged_branchs_own_gate_is_not_the_packages(self):
        head = self.commit("src/a.gd", "2")
        self.record(head, 20, branch="fix/a", reds=[], passed=["d_smoke"])
        self.assertEqual(gate_retest.left(head)[1], {"a_smoke", "b_smoke", "test_c"})
        self.assertEqual(gate_retest.left(head, "land/new"), (None, set()))

    def test_a_later_gate_that_did_not_finish_still_names_its_failures(self):
        head = self.commit("src/a.gd", "2")
        self.record(head, 20, reds=["x_smoke"], bad_checks=["tests-incomplete"], checks_failed=True)
        self.assertEqual(gate_retest.left(head)[1], {"a_smoke", "b_smoke", "test_c", "x_smoke"})

    def test_two_named_runs_at_one_commit_both_count(self):
        head = self.commit("src/a.gd", "2")
        for when, name in enumerate(("a_smoke", "b_smoke", "test_c")):
            self.record(head, 20 + when, f"kept/{head}-{when}", full_gate=False, named=[name], passed=[name])
        self.assertEqual(gate_retest.left(head)[1], set())

    def test_another_world_asks_for_every_test(self):
        self.assertEqual(gate_retest.left(self.commit("data/world/a.json", "2")), (None, set()))

    def test_a_gate_that_did_not_finish_or_is_not_in_the_history_counts_for_nothing(self):
        for fields in ({"bad_checks": ["tests-incomplete"]}, {"bad_checks": ["python", "tests-incomplete"]}, {"status": 75}, {"dirty": True}, {"kind": "worker"}, {"python_reds": []},
                       {"bad_checks": []}, {"full_gate": False, "phase": "before"}):
            with self.subTest(fields=fields):
                self.record(**{"head": self.baked, "when": 10, "name": self.baked, "reds": ["a_smoke"], "bad_checks": ["python"], "python_reds": ["test_c.py"],
                               "checks_failed": True, **fields})
                self.assertEqual(gate_retest.left(self.baked), (None, set()))

    def test_a_check_every_gate_makes_again_does_not_void_the_record(self):
        for check in ("untracked-uid", "home-path"):
            with self.subTest(check=check):
                self.record(self.baked, 10, name=self.baked, reds=["a_smoke"], bad_checks=[check], checks_failed=True)
                self.assertEqual(gate_retest.left(self.baked)[1], {"a_smoke"})

    def test_a_gate_of_another_branch_counts_for_nothing(self):
        git = test_gate_results.git
        git(self.repo, "checkout", "-q", "--orphan", "other")
        self.assertEqual(gate_retest.left(self.commit("src/b.gd", "1")), (None, set()))

    def test_the_gate_after_a_bake_counts(self):
        self.record(self.baked, 10, full_gate=False, phase="after", reds=["a_smoke"])
        self.assertEqual(gate_retest.left(self.baked)[1], {"a_smoke"})

    def test_a_postponed_test_needs_a_ticket_and_the_compile_test_never_is(self):
        self.assertEqual(gate_retest.postponed("a_smoke:FIX.12,test_c.py:FIX.13"), {"a_smoke": "FIX.12", "test_c": "FIX.13"})
        for text in ("a_smoke", "a_smoke:later", "scripts_compile_smoke:FIX.1"):
            with self.subTest(text=text), self.assertRaises(SystemExit):
                gate_retest.postponed(text)


GATE = r'''#!/usr/bin/env bash
names=(); for a in "$@"; do [[ "$a" == -* ]] || names+=("$a"); done
echo "names: ${names[*]}" >> "$GATE_CALLS"
: > results.stub
for n in ${names[*]:-a_smoke b_smoke c_smoke}; do
  code=0; [[ " ${STUB_REDS:-} " != *" $n "* ]] || code=1
  echo "$n $code 1s" >> "$GATE_CALLS.results"
done
status=0; grep -q ' 1 1s' "$GATE_CALLS.results" && status=1
python3 tools/gate_results.py record --kind=landing --status=$status --checks-failed=0 --named="${names[*]}" --results="$GATE_CALLS.results" > /dev/null
rm -f "$GATE_CALLS.results" results.stub
exit $status
'''


class LandsWithTheSingleTests(test_landing.LandBase):
    def test_the_failed_test_alone_runs_again_and_it_lands(self):
        wt = self.worktree("retest")
        self.commit(wt, "gate", tools__quick_gate_dot_sh=GATE)
        calls = Path(self.tmp.name, "gate-calls")
        env = {"GATE_CALLS": str(calls)}
        before = test_landing.git(self.scratch.origin, "rev-parse", "main").stdout
        self.assertEqual(self.land(wt, "--gate", "--retest", STUB_REDS="b_smoke", **env).returncode, 1)
        self.assertEqual(calls.read_text(), "names: \n")
        self.commit(wt, "the fix", feature_dot_txt="x")
        again = self.land(wt, "--gate", "--retest", STUB_REDS="b_smoke", **env)
        self.assertEqual(again.returncode, 1, again.stdout + again.stderr)
        self.assertEqual(test_landing.git(self.scratch.origin, "rev-parse", "main").stdout, before)
        self.commit(wt, "the better fix", feature_dot_txt="y")
        done = self.land(wt, "--gate", "--retest", **env)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(calls.read_text(), "names: \nnames: scripts_compile_smoke b_smoke\nnames: scripts_compile_smoke b_smoke\n")
        self.assertNotEqual(test_landing.git(self.scratch.origin, "rev-parse", "main").stdout, before)

    def test_a_postponed_red_lands_named_and_without_a_run(self):
        wt = self.worktree("postpone")
        self.commit(wt, "gate", tools__quick_gate_dot_sh=GATE)
        calls = Path(self.tmp.name, "gate-calls")
        self.assertEqual(self.land(wt, "--gate", "--retest", STUB_REDS="b_smoke", GATE_CALLS=str(calls)).returncode, 1)
        refused = self.land(wt, "--gate", "--retest", "--postpone=a_smoke:FIX.1", GATE_CALLS=str(calls))
        self.assertEqual(refused.returncode, 5, refused.stdout + refused.stderr)
        done = self.land(wt, "--gate", "--retest", "--postpone=b_smoke:FIX.1", GATE_CALLS=str(calls))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("POSTPONED: b_smoke is red and lands so, ticket FIX.1", done.stdout + done.stderr)
        self.assertEqual(calls.read_text(), "names: \nnames: scripts_compile_smoke\n")

    def test_the_gate_of_a_landing_already_on_main_counts_for_nothing(self):
        first = self.worktree("first")
        self.commit(first, "gate", tools__quick_gate_dot_sh=GATE)
        calls = Path(self.tmp.name, "gate-calls")
        self.assertEqual(self.land(first, "--gate", GATE_CALLS=str(calls)).returncode, 0)
        test_landing.git(self.main, "fetch", "-q", "origin")
        wt = self.worktree("second")
        test_landing.git(wt, "merge", "-q", "origin/main")
        self.commit(wt, "own", feature_dot_txt="x")
        calls.unlink()
        self.assertEqual(self.land(wt, "--gate", "--retest", GATE_CALLS=str(calls)).returncode, 0)
        self.assertEqual(calls.read_text(), "names: \n")


if __name__ == "__main__":
    unittest.main()
