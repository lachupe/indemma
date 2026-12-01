---
id: "FIX.728"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/handover-new-test-reds"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.728 — handover_check refuses a NEEDS BAKE branch whose only red is a test main does not have yet
## Goal and scope

`tools/handover_check.py` refused a NEEDS BAKE branch whose only red was a test the branch itself adds (ways_climb_smoke on
fix/ways-stack-716a, 2026-11-30): main has no result for a test it does not have, so the red was called "beyond main's"
(not on main, or uncomparable when main's result is not stored). Owned path: tools/handover_check.py and its test.

## Acceptance

- When the gate says NEEDS BAKE, a red in a test whose file is on the branch and not on origin/main is the branch's own
  expected red: no refusal, and the done line names it plainly.
- Without NEEDS BAKE, or for a test main already has, reds are judged against main as before.
- A test.

## Validation

`python3 -m unittest tests.test_handover_check` (the new test fails on origin/main's handover_check.py); quick_gate.

## Decisions and evidence

A test is "new to main" by its file (tests/NAME.gd or tests/NAME.py, `tests.` and `@method` dropped) on HEAD and not on
origin/main. Decided by the laptop session, 2026-11-30, on the coordinator's brief.

## Handoff / resume

Updated: 2026-11-30 CET
Implemented: tests_new_to_main() and the own-red rule in check_gate; the done line's note.
Validation: tests.test_handover_check 8 OK.
Next action: land (tooling, no bake).
Blockers / unverified: none
