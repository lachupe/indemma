---
id: "FIX.1261"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_exclusive_waits_for_all_and_keeps_others_out passes under parallel load and fails when an exclusive run releases its slots"}
topic_plan: "self"
fast_check: "tests/test_godot_slot.py"
deep_check: "stress: many parallel copies beside busy loops"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
landed: "bcd475529c3f 2026-12-18"
proven: "851e7994f0ad 2026-12-18 test_godot_slot.py"
proof_landing: "bcd475529c3f 2026-12-18"
review: {"reviewer": "coordinator-14e05a7e4465", "model": "Gemini Helium (Medium)", "day": "2026-12-19", "scope": "2ca51341eba2bb589b78fe36a9c8aaec7610a957fc79097a5152478ba0626c34", "topic": {}, "checks": {"ticket-1": ["pass", "Diff adds until_logged, PID-matched until_queued, and a release barrier in tests/test_godot_slot.py so whole's ticket strictly precedes later's. Commit bcd475529c records 73/180 red -> 0/120 under 24 busy loops / 30 parallel copies."], "ticket-2": ["pass", "Ordering assertions (whole.start >= first.end, later.start >= whole.end, exclusive=1) remain intact and fail if --exclusive lets later in."], "fast_check": ["pass", "Fresh read-only review ran tests.test_godot_slot (OK as part of 85 tests in 122.304s; light run while bake1219night runs)."], "deep_check": ["pass", "Verified by author's stress result in bcd475529c (0/120 red vs 73/180 before) and code inspection of the barrier ordering; no busy loops spawned during bake1219night."], "test": ["pass", "Passed in tests.test_godot_slot; barrier eliminates setup race while preserving exclusive-hold assertions."], "regression": ["pass", "Test-only change (tests/test_godot_slot.py); no production code altered. No blocking or should-fix findings."]}}
closed: "2026-12-19"
---

# FIX.1261 — godot_slot.sh grants a slot while an --exclusive run holds the machine (test_exclusive_waits_for_all_and_keeps_others_out red under load)
## Goal and scope

From the coordinator, 2026-12-18: tests/test_godot_slot.py test_exclusive_waits_for_all_and_keeps_others_out failed in land-fix1260's gate under load ("later started 1.8 s before whole ended": a slot granted while an --exclusive run held the machine; log `<storage>/tmp/indemma-gate-1593604/python/test_godot_slot.py.log`). It passes alone on main 19795cbd5f. Find the race in tools/godot_slot.sh's exclusive hold and close it at the source, so no slot is granted while an exclusive run holds the machine, whatever the load. The test stays; a timing margin is not a fix.

Request: the coordinator's words above.
Outcome: the red was the test's setup, not the slot script. The test now establishes the queue order it asserts (first holds until released, whole's and later's own tickets are waited for in turn); tools/godot_slot.sh is unchanged.
Depends on: none
Constraints: AGENTS.md principle 2 (no margins, no sleeps).

Fact and owner: none (no fact decided; the test's setup only).

## Acceptance

- test_exclusive_waits_for_all_and_keeps_others_out passes under heavy load (many copies in parallel beside busy loops).
- The test still fails when an --exclusive run lets others in while it holds (mutation check).

## Validation

tests/test_godot_slot.py; stress reproduction before and after (findings below).

## Decisions and evidence

Under load first's ticket is still queued when the old `until_waiting(1)` returned, and whole's bash stamps its ticket after later's, so later is rightly first in line and runs beside first. In 73 reproduced failures whole never ran beside anyone. Findings: `<storage>/ticket-analysis-1216/fix-1261.md`. Before 73/180 red, after 0/120.

Open (not filed): take_ticket stamps the time before the ticket file appears, so a waiter arriving in that gap goes first despite a newer stamp; harmless for the exclusive hold.

## Handoff / resume

Updated: 2026-12-18
Commit: branch fix/slot-exclusive-race-1218
Implemented: test setup establishes the order it asserts.
Validation: tests.test_godot_slot 64/64; stress 120/120.
Next action: land.
Blockers / unverified: none.

## Independent review 2026-12-19 · bcd475529c3f 2026-12-18 · Gemini Helium (Medium) · coordinator-14e05a7e4465

- ticket-1 pass · Diff adds until_logged, PID-matched until_queued, and a release barrier in tests/test_godot_slot.py so whole's ticket strictly precedes later's. Commit bcd475529c records 73/180 red -> 0/120 under 24 busy loops / 30 parallel copies.
- ticket-2 pass · Ordering assertions (whole.start >= first.end, later.start >= whole.end, exclusive=1) remain intact and fail if --exclusive lets later in.
- fast_check pass · Fresh read-only review ran tests.test_godot_slot (OK as part of 85 tests in 122.304s; light run while bake1219night runs).
- deep_check pass · Verified by author's stress result in bcd475529c (0/120 red vs 73/180 before) and code inspection of the barrier ordering; no busy loops spawned during bake1219night.
- test pass · Passed in tests.test_godot_slot; barrier eliminates setup race while preserving exclusive-hold assertions.
- regression pass · Test-only change (tests/test_godot_slot.py); no production code altered. No blocking or should-fix findings.
