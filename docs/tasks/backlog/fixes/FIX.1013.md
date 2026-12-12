---
id: "FIX.1013"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "daf96326e3e9 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1013 — Start-up details draw above the start windows and stand beside the one in the middle
## Goal and scope

With the Start-up details open during start, the panel drew under the start window standing in the middle of the screen. The user, 2026-12-09, with a picture: "Shader details should show up on top and in this case on the right side". Path: `src/runtime/hud/loading_panel.gd`.

Fact and owner: none (the details panel places itself; `LoadingPanel.place`)

## Acceptance

- The details draw above every window.
- Where a window covers the middle, the details stand to its right when they fit there, else to its left, else in the middle.
- With no window there they stand in the middle, as before, and still only grow while open.

## Validation

`tests/startup_monitor_smoke.gd`; quick gate. A picture of the start screen with the details open.

## Decisions and evidence

The cause: the details are a top-level control, so they did not take the loading line's z and drew in tree order under the popup windows. They have their own z now. The unused `beside_of` and its two setters are deleted. Right first because the guide's slides stand on the left (Fable's reading of "in this case").

## Handoff / resume

Updated: 2026-12-09
Commit: branch fix/start-screens
Implemented: `LoadingPanel.DETAILS_Z`, `details_corner`, `windows_under`.
Validation: the named tests and the quick gate on the branch
Next action: none
Blockers / unverified: no picture taken yet

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (daf96326e3 2026-12-09 Start screens: one profile name, details on top, guide dots that work); not re-verified by picture.
