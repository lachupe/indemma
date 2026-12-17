---
id: "FIX.980"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.980 — Capture set-up for found and unfound secret exits: a profile line the capture console accepts
## Goal and scope

`#discovery on` in the capture console does nothing without a profile (the trap of FIX.569 is still there) and
tools/verify_capture.sh refuses an `@profile` line. The pictures of the secret doors on 2026-12-07 used a copy of the
script with `profile` allowed and two hand-written profile folders. A found/unfound set-up line is wanted: a record's
`Capture set-up:` line names it and the capture builds the profile.

Owned: tools/verify_capture.sh, tools/lib/capture_console.gd (#profile, #discovery), tools/verify_tickets.py (SETUP_LINE).
Fact and owner: none new.

## Acceptance

- A `Capture set-up: #discovery found` line (or the name chosen) draws the room's secret exits as found, and `unfound` as not found, with no hand-made profile folder.
- The planner accepts the line and resets it after the ticket's views.

## Validation

tests/test_verify_tickets.py; one real capture of FIX.979's rooms in both states.

## Handoff / resume

Updated: 2026-12-07
Next action: a worker adds the set-up.
Blockers / unverified: none
