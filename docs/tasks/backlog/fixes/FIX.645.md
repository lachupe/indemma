---
id: "FIX.645"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "62ba87491e16 2026-12-09"
stage: "shots"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.645 — Cave entered up out of a river: cut its mouth seat into the bank's cliff face (12721)
## Goal and scope

Follow-up of FIX.636 (Fable's placement, point 2). A cave entered by a way up out of a river now draws CaveMouth's rock on the bank
side (BankMouth, s1125g), but at 12721 River Glanduin, whose words name "a black patch half way up the cliff side", the rock stands at
the cliff's foot, partly in the water: the land stage lays no mouth pocket for a vertical way. Lay a mouth seat in the bank's cliff
face at the bake's side and sill (mouth_seats.json `banks`, instance_rules.bank_of()), so the mouth is cut into the rock as a sideways
cave mouth is (ADR 0043), by rule for every such way.

## Acceptance

- At 12721 the mouth is set into the east cliff face at its sill, nothing past the bank line into the water; 4745 unchanged or better.
- By rule (bank rows of the bake), no per-room line.

## Validation

Capture 12721 and 4745 play and eyes after the landing bake; the mouth-seat tests the sideways seats have.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-12-03 (Europe)
Commit: fix/cave-mouths-wide
Implemented: the land stage seats the ways up out of a river (bake/mouth_land.py up_bank_mouths(), seated_mouths(): the edges' mouths and
these, one list for apply() and --verify): lay_bank() at mouth_floor() (the door's floor plus the bank row's sill), only where bank_face()
finds the bank standing INSET_HEIGHT over that floor behind the pocket; all or nothing (no face, or a pocket that does not hold: nothing
laid, the rock at the water as before, never in `unlaid`). mouth_choice: a seated bank way draws `pocket`. Game: CaveMouth.mouth_of() is
"bank" for a seated bank way, ModelFooting.mouth_floor() stands the inset at the sill. Fact row wayin.seat.
Validation: dry run of lay_all on the stored world (storage/caves/wide-lane4/probe/dry645.py): 12721:east seated [-1.5, 0], face_top 4.6,
verify's mouth_faults (1, []), rims whole, the water untouched; 4745 and 116348 lay nothing (no face, no plate): their rock unchanged.
tests/test_mouth_land.py UpBank, tests/test_wayin_drawn.py.
Next action: after the landing bake, capture 12721 and 4745 play and eyes.
Blockers / unverified: NEEDS BAKE; no footholds drawn from the water up to the inset's sill (the rock's BankMouth footholds are not drawn for the inset).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the bank's cliff face from the side: at night, 12721-close shows a door in a rock lobe on the east bank from above, at the water's edge, but not whether the mouth sits half way up the cliff or at its foot in the water; 12721-up shows the east face with no mouth in view
Missing view: 12721, daylight, eye height from the river looking east at the bank's cliff face, showing the mouth's sill against the face and the water line

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.645/2026-12-07-12721-play-north.png
- <keep>/finds/after-pictures/FIX.645/2026-12-07-12721-play-south.png
- <keep>/finds/after-pictures/FIX.645/2026-12-07-12721-up.png
- <keep>/finds/after-pictures/FIX.645/2026-12-07-12721-overview.png
- <keep>/finds/after-pictures/FIX.645/2026-12-07-12721-close.png

## Acceptance 2026-12-08: broken

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Hmm, draw an arrow up though, towards the cave entrance

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (62ba87491e 2026-12-09 Bug hunt 2026-12-09: the tickets the lanes finished); not re-verified by picture.
