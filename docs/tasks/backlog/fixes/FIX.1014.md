---
id: "FIX.1014"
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

# FIX.1014 — Guide dots turn the pages in the slide show and go back in the first walk
## Goal and scope

The dots under the guide's pages took a click only when the guide was opened from Game › Guide. In the slide show beside the start window there is no Back or Next, so a page could not be turned back; in the first walk the dots did nothing. The user, 2026-12-09: "The circles on the left side, the wizard, do not work, right? Cannot go back". Path: `src/runtime/hud/guide/guide.gd`.

Fact and owner: none

## Acceptance

- In the slide show a dot turns to its page and the page's time starts again.
- In the first walk a dot behind the current page goes back to it; a dot ahead does nothing, and nothing leaves the data question.
- From the menu any dot opens its page, as before.

## Validation

`tests/guide_smoke.gd`; quick gate.

## Decisions and evidence

No forward jump in the first walk: FEAT.442 has the user's rule that the first time one comes through all pages (Fable kept it).

## Handoff / resume

Updated: 2026-12-09
Commit: branch fix/start-screens
Implemented: `Guide.go_to` handles every mode; the dots take clicks in every mode.
Validation: the named tests and the quick gate on the branch
Next action: none
Blockers / unverified: no picture taken yet

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (daf96326e3 2026-12-09 Start screens: one profile name, details on top, guide dots that work); not re-verified by picture.
