---
id: "FIX.966"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-06
Commit: fix/quickgate-test-slow-1206
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: ticket only
Validation: measurements above
Next action: per-test timing of tests/test_quick_gate.py, then cut the slow part
Blockers / unverified: none
