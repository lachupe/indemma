---
id: "FIX.837"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e869397a2377 2026-12-03"
stage: "shots"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.837 on a main checkout with a Godot slot"
prove_by: "live_capture_smoke"
---

# FIX.837 — A pattern that does not compile prints a Godot ERROR beside its own named problem (live_capture.gd:230); show_error off where the caller reports

## Goal and scope

live_capture_smoke passed while printing `ERROR: 9: missing closing parenthesis` twice (gate 2026-12-03,
indemma-gate-1406425): the test feeds a wish-list pattern that does not compile on purpose, LiveCapture.pattern() names it
in its own problems list, and Godot's RegEx.compile printed its own ERROR on top. An expected, reported failure must not
look like a script error in the logs. Asked for by the coordinator.

## Acceptance

- Every RegEx.compile whose result is checked passes show_error=false: LiveCapture.pattern() and WordLists (the one owner
  of patterns, ARCH.25), which report the pattern in their own words; gag rules already did.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/merge-base-and-regex-noise
Implemented: live_capture.gd pattern(), word_lists.gd compiled() and its key list: compile(text, false)
Validation: live_capture_smoke without ERROR lines; quick_gate
Next action: land
Blockers / unverified: none
