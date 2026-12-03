---
id: "FIX.814"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "fe9b90e92cbe 2026-12-03"
stage: "shots"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.814 — test_bake_stale takes ~200 s and times out at py_tests.sh's 300 s whenever gates share the test machine
## Goal and scope

tests/test_bake_stale.py (36 tests) takes 195-228 s run alone on the test machine. Under py_tests.sh with PYTHON_JOBS=6 and
other gates beside it, it passes the 300 s per-module limit and the gate fails. On 2026-12-02 that happened twice in a row on
fix/doors-sides-794 (gates 4 and 5, every other test green). Each re-run of a gate on the shared machine costs about 20 minutes.

Goal: find why it takes ~200 s (a staleness check should be fast: it plans from manifests, it does not bake) and split or
speed it up. Owned paths: tests/test_bake_stale.py, and what it calls in bake/stale.py and bake/manifest.py if the time
is spent there.

Fact and owner: none (test speed; no fact is decided here)

## Acceptance

- test_bake_stale runs well under the 300 s limit with six Python jobs and another gate on the machine (target: under 60 s
  alone), with the same rules guarded.
- The limit is NOT raised (the Coordinator, 2026-12-02: "find why it takes 200 s ... not raise the limit").

## Validation

Time the module alone before and after (`python3 -m unittest tests.test_bake_stale`), then one tools/quick_gate.sh run while
another gate runs.

## Decisions and evidence

- 2026-12-02, Cities: alone, 195 s on fix/doors-sides-794 and 228 s on main plus fix/fence-height-s5 (one gate beside it).
  Gate logs: indemma-gate-1061002 and indemma-gate-1705043 in the storage scratch folder ("test_bake_stale.py timed out after 300 s").
  The same branch passed every test but gdlint in an earlier gate (indemma-gate-3978148), when the machine was quieter.
- Priority P1 and owner by the Coordinator (2026-12-02).

## Handoff / resume

Updated: 2026-12-03 (Coordinator, night)
Commit: fix/bake-stale-speed-814
Implemented: the time was the bake's own planners re-reading the same code, not the tests: code_stages.module_stages() walked
every bake module again on each plan() (5 walks, 30,760 edge parses per test), manifest._parse() parsed the same source again in
each copied tree, and gd_files() re-scanned every GDScript file for each of 50 Godot steps. Each is now kept: the walk with the
size and change time of every file it read, the parse and the GDScript scans by content. Nothing a test asserts changed; the
300 s limit is not raised.
Validation: tests/test_bake_stale.py alone 235 s -> 55 s (36 passed); test_code_stages, test_bake_manifest, test_godot_reach,
test_bake_inputs_contract, test_test_cache_inputs, test_stale_tools: 66 passed.
Next action: none (lands with land.sh --gate)
Blockers / unverified: none
