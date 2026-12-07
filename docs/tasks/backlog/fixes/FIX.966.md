---
id: "FIX.966"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f8388f1710ad 2026-12-07"
stage: "shots"
stage_note: "landed 2026-12-07, test-only: python3 tools/verify_tickets.py prove FIX.966 (no pictures)"
prove_by: "test_quick_gate.py"
---

# FIX.966 — tests/test_quick_gate.py takes 301 s alone, at the gate's 300 s limit: make the test fast (the limit stays)
## Goal and scope

`tests/test_quick_gate.py` (55 tests) takes 301.4 s run alone with `python3 -m unittest tests.test_quick_gate` on the laptop at load about 4.6 (2026-12-06), and `tools/py_tests.sh` kills a module at 300 s. Under any load the module times out, so `tools/quick_gate.sh` is red on every branch; branches are accepted on the timing-red precedent (nb1206r, FIX.959). Root cause to find: why the test is slow (sys time was 2m48s of 5m, so it likely runs real subprocesses, git or worktree work per test), not that the limit is low. The limit does not change without the user's word.

Fact and owner: none (a test's own speed).


## Acceptance

- `python3 -m unittest tests.test_quick_gate` finishes well under 300 s (aim: a minute) on a loaded laptop, with the same tests asserting the same rules.
- No change to the 300 s limit.

## Validation

Time the module alone and per test (`python3 -m unittest -v tests.test_quick_gate`), before and after; quick_gate plain.

## Decisions and evidence

Measured 2026-12-06 by the variants session: 55 tests, 301.4 s alone, user 1m58s, sys 2m48s, load average about 4.6. Gate logs showed `test_quick_gate.py timed out after 300 s` in three plain gates of fix/variants-1206; all other modules passed.

## Handoff / resume

Updated: 2026-12-07 CET (arch worker)
Commit: branch fix/quick-gate-test-fast
Implemented: two causes, both waits, not the tests' work:
- tools/verifier.sh run_part() looked for its tests' end every 2 s (`nap 2`), so every verifier pass of the module waited up
  to 2 s after tests that end in 0.1 s (and every real pass lost up to 2 s a part). It now checks for the end every 0.2 s
  and still reads the results about every 2 s.
- test_the_serial_tests_wait_for_a_quiet_head_and_no_longer_than_the_third held every fake test 3 s (ENGINE_SLEEP) to land a
  commit inside the map tier. The fake engine now holds only the map tier's test (ENGINE_HOLD_TEST) until the test
  releases it after its commit (ENGINE_HOLD, a file it removes), so the window is exact and costs no idle time.
Validation: arch, idle (load 1.0): module 84.3 s -> 47.2 s (54 tests, 6 skipped, same assertions); the serial test 30.8 s
-> 3.2 s, three runs alike; the slowest test now 4.0 s; tests.test_detach and tests.test_test_cache_inputs pass.
Laptop not measured (the 301 s was at load 4.6 there; the same 3.6x would give ~170 s).
Next action: land; time it once on the laptop under load.
Blockers / unverified: the laptop time.
