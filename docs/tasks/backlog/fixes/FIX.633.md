---
id: "FIX.633"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
stage_note: "verified 2026-12-02: its smoke passes on main (UI Fixes' --no-cache triage, storage/tmp/reds-triage); test-red ticket, user to close"
proven: "2ee3a12a30ec 2026-12-02 side_draw_smoke"
---

# FIX.633 — side_draw_smoke red on main: Invalid access to 'fields' in is_deathtrap
## Goal and scope

tests/side_draw_smoke fails with 8 script errors, 'Invalid access to fields' at map_presentation.gd is_deathtrap called from check_lips (side_draw_smoke.gd:331). Same on main 9f529a0bc. Fix the test's room record or the function's null case.

Found in the showcase captures of 2026-11-24 (off-screen; pictures under storage and keep/showcase/images).

## Acceptance

- The fault is gone in an off-screen capture of the named rooms, fixed at its cause (no per-room hand line).

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

2026-11-25: ff9b13423 (death traps: no detail) made MapCatalogue.drawn() ask MapPresentation.is_deathtrap(), which read
`rooms[id]["fields"]` unguarded; side_draw_smoke's catalogue has bare `{}` room records. is_deathtrap now reads a record with no
fields as no deathtrap; nothing per room.

## Handoff / resume

Updated: 2026-11-25 CET (Special Objects session)
Commit: fix/pictures-a
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: is_deathtrap tolerates a record with no fields
Validation: side_draw_smoke in the quick gate of fix/pictures-a
Next action: none
Blockers / unverified: <explicit, or none>
