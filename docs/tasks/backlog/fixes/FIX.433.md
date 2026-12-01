---
id: "FIX.433"
kind: "fix"
status: "open"
priority: "P3"
area: "ui/offline"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 17678601c (2026-11-10) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.433 — Offline door opening feels slow: check the leaf's animation speed
## Goal and scope

FIX.421: "opening works, but maybe a bit slow". Check the door leaf's opening animation speed (DoorState / the leaf's swing).

## Acceptance

- Opening a door offline takes no longer than it would feel natural (a half to one second), the same online.

## Validation

door_state smoke; by eye.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md).

## Handoff / resume

Updated: 2026-11-10
Commit: see branch fix/392-433-door-leaf
Measured: every hung leaf swung in 0.4 s, eased in and out (a literal 0.4 in RoomDoors.hang_leaf(), not the constant); a DELAYED
door's 2.2 s (a literal too). Opening was immediate after the command; nothing else waits.
Implemented: one timing, Door.SWING_SECONDS = 0.5 (moved from MapRoomView), which hang_leaf() now reads (DELAYED doors read
Door.DELAYED_SWING_SECONDS, unchanged at 2.2: MUME's flag for a heavy mechanism); the swing eases out (moves at once, settles) instead
of in-and-out, which spent its first tenth of a second barely moving.
Validation: door_leaf_dispatch_smoke checks Door.SWING_SECONDS within 0.5-0.8 and every growth leaf takes it; doors_smoke,
outdoor_doors_smoke, door_state_smoke; quick_gate, handover_check.
Next action: land; the user judges the feel in game.
Blockers / unverified: the feel by eye; whether the user's slow door was a DELAYED one (2.2 s left as it is).
