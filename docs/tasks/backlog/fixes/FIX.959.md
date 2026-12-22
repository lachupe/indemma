---
id: "FIX.959"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-07"
---

# FIX.959 — test_bake_stale runs 220 s alone and times out at 300 s in loaded gates
## Goal and scope

tests/test_bake_stale.py takes about 220 s alone (49 tests) and hits py_tests.sh's 300 s module timeout whenever the test machine is loaded: on 2026-12-06 it failed eight gates in six worktrees (mume3d-snd535, -s0 twice, -snd, -bake39, -ps, -bm-cuts twice) at load average 11-16, each passing alone. A gate red that depends on the machine's load, not the tree.

Linked: Bake reshaping's worker A deletes bake/stale.py with this test; if that lands first, this ticket closes as superseded.

## Acceptance

- No gate fails on test_bake_stale's runtime: the module's work is cut (its per-test setup, the repeated stale.py plans) so it runs well inside the module limit under load, or it goes with stale.py.

## Validation

Run the module alone and time it; a quick_gate at load average over 10 passes.

## Decisions and evidence

- Timings: alone 219.9 s (2026-12-06, caves/straight-cuts-1206b); the timeouts are in <storage>/tmp/indemma-gate-*/ of the worktrees above.
- The timeout must not be raised: the cause is the module's cost.

## Handoff / resume

Updated: 2026-12-06 (Blue Mountains)
Commit: none
Implemented: nothing yet
Validation: none
Next action: none. Superseded 2026-12-07 (arch worker): bake/stale.py and tests/test_bake_stale.py were deleted in 6826788b6d
("A release bakes into its own folder; NEEDS BAKE has one answer (A1a)"), the case this ticket named.
Blockers / unverified: none
