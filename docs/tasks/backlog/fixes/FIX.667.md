---
id: "FIX.667"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bbbdc294121d 2026-12-04"
closed: "2026-12-12"
---

# FIX.667 — Wall lamps of shell room 113517 Excavated Tunnel hang off the rock (props_smoke)
## Goal and scope

props_smoke is red on main 47c6e380a and on fix/batch-h before batch H: several lamps of room 113517 (Excavated Tunnel, a cave shell room) fail
`FAIL: lamp of room 113517 (Excavated Tunnel) hangs at its wall (a shell room: its back off the rock): -2.31 / -3.81 / -3.25, half 8.0`
(check_hung() in tests/props_smoke.gd: out = field.depth_at(middle) less half the model's depth along field.into(); expected in (-0.3, 0.35)).
The lamps sit 2.3 to 3.8 m on the room side of the rock. Until fixed, those lamps are report-only (`KNOWN FIX.667`) in tests/props_smoke.gd; any other lamp still fails.

Likely cause (read only, not fixed): CaveRoomField.on_wall() (src/runtime/ground/cave_room_field.gd) seats the slot from field.against_wall() and records slot["off_wall"] = depth_at(seat); the
lamp seat reads the room's (cell) wall rather than the shell rock, so in this tunnel the lamp is placed (or its off_wall back-off applied) against the wrong depth. Look at how MapProps.place()
consumes "off_wall" for kind lamp, and whether against_wall() finds the rock in a narrow, bent tunnel.

## Acceptance

- The lamps of room 113517 hang on the rock: the `hangs at its wall` check passes without the KNOWN exception.
- The KNOWN FIX.667 line in tests/props_smoke.gd is removed.

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: 2026-12-03 (CET)
Commit: branch fix/cave-hand-ways-wide (its FIX.667 commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: Cause: MapProps.arrange_along() (the words' "lamps" set along the walls) built its slots at the cell's wall and never seated them on the shell's rock; CaveRoomField.on_wall() also returned the cell-wall slot unchanged where its line found no hollow. The tunnel is ~6 units wide, so the cell's wall lies 2-4 units in the rock. Fix: PropSlots.wall_slot() the one wall-slot builder (wall_slots, toward_slots, arrange_along, on_nearest_wall), on_wall() returns {} where the rock fills the line. Facts row prop.wall_seat.
Validation: props_smoke (KNOWN line removed; check_sets_on_map() reads the rock in a shell room) in the branch's quick_gate.
Next action: land with the package; no bake needed.
Blockers / unverified: none

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.667/2026-12-07-113517-play-north.png
- <keep>/finds/after-pictures/FIX.667/2026-12-07-113517-play-south.png
- <keep>/finds/after-pictures/FIX.667/2026-12-07-113517-overview.png
- <keep>/finds/after-pictures/FIX.667/2026-12-07-113517-close.png

## Acceptance 2026-12-08: broken

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Now its some city or even victorian city lamps

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (bbbdc29412 2026-12-03 A wall slot in a cave shell's room stands on its rock or nowhere (FIX.); not re-verified by picture.

## Reconciled 2026-12-18 (Stabilize)

Stage cleared. The record was closed on the user's order of 2026-12-11 (done) but kept stage `fixing` on
fix/cave-hand-ways-wide. The lamp look the user called broken on 2026-12-08 ("Now its some city or even victorian city lamps") waits
as Question 1 of FIX.1008, not here.
