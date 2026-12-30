---
id: "FIX.2422"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2422 — Dum Khazdul ramp 97313: black at the far end under the vault, and a dashed line along the plinth
## Goal and scope

Request: found by the House kit session on 2026-12-30 in the pictures of the landed ramp (main 4018fb81e6, MAPEDIT.1626); no user report. High Worker asked for one ticket for both.
Outcome: two faults of the ramp 97313 are gone.
(a) From 97325 looking east, black shows at the far end of the ramp under the vault.
(b) A fine dashed line runs along the top of the plinth on both sides of the ramp (a seam, or two faces in one plane; not measured).
Depends on: (a) may be FIX.2405 (the vault of room 51 is not drawn); check that first.
Not here: the lanterns at the floor (branch mapedit/1625-ramp-lamps-1230) and the old wall stubs at 97325 (branch fix/dum-khazdul-ramp-mouth-1230).

## Acceptance

- From 97325 looking east, the ramp's far end shows stone or the next room, never black.
- From 97313, along the ramp in both directions, the plinth's top edge is one clean line.

## Validation

Capture rooms: 2
Pictures `97325:eyes:90`, `97313:eyes:335.9:0.04538`, `97313:eyes:206:0.12741`; a test for the cause once it is known.

## Decisions and evidence

- Before pictures: storage/topics/ramp-1230-shots/sheet-after.jpg, details after-crops.jpg.
- Cause of both unknown.

## Handoff / resume

Updated: 2026-12-30
Next action: when FIX.2405 is fixed, take the first picture again; then measure the plinth's top faces for (b).
