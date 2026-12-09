---
id: "FIX.997"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---


# FIX.997 — Capture views per ticket: a record line for side, low and eye views (the plan only takes orbit views from above)
## Goal and scope

The shots retake round of 2026-12-07/08 (rt1: FIX.205, 582, 878, 890) took 35 pictures and answered none of the views the
retakes asked for: `views_for()` (tools/verify_tickets.py) plans orbit views (play, overview, close) and `side:<dir>`
eye views only for sides the user's words name; a record's `Capture views:` line understands only `far`. So a retake
that asks for "eye height from the cave mouth looking uphill" or "the low north-west camera" repeats the same plan and
comes back as a retake again. The console already has the cameras (`#cam eyes BEARING PITCH`, `#cam orbit BEARING PITCH
SIZE`, `#cam side DIR`, `#cam outside DIR`, `#cam way up|down`, `#cam prop KIND`, `#cam pose`).

Owned: tools/verify_tickets.py (VIEWS_LINE, views_for, plan_capture), tests/test_verify_tickets.py.

Fact and owner: none new (a capture's plan is the planner's).

## Acceptance

- A record line `Capture views: ROOM eyes BEARING [PITCH]`, `ROOM orbit BEARING PITCH SIZE`, `ROOM side DIR`, `ROOM outside DIR [DIST]`, `ROOM way up|down` (one view each, several lines allowed) adds exactly those views to the ticket's plan, named by their kind, beside or instead of the standard ones (`Capture only: yes` keeps only them).
- A `## Retake` section's `Missing view:` line is shown to the verifier as before; the plan names the view it was taken for.
- tests/test_verify_tickets.py plans a ticket with such lines and checks the view specs.

## Validation

tests/test_verify_tickets.py; one real capture of FIX.205's 8567 `eyes` view.

## Handoff / resume

Updated: 2026-12-08
Next action: a worker adds the line forms.
Blockers / unverified: none
