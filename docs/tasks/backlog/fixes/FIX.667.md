---
id: "FIX.667"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.667 — Wall lamps of shell room 113517 Excavated Tunnel hang off the rock (props_smoke)
## Goal and scope

props_smoke is red on main 47c6e380a and on fix/batch-h before batch H: several lamps of room 113517 (Excavated Tunnel, a cave shell room) fail
`FAIL: lamp of room 113517 (Excavated Tunnel) hangs at its wall (a shell room: its back off the rock): -2.31 / -3.81 / -3.25, half 8.0`
(check_hung() in tests/props_smoke.gd: out = field.depth_at(middle) less half the model's depth along field.into(); expected in (-0.3, 0.35)).
The lamps sit 2.3 to 3.8 m on the room side of the rock. Until fixed, those lamps are report-only (`KNOWN FIX.667`) in tests/props_smoke.gd; any other lamp still fails.

Likely cause (read only, not fixed): CaveRoomField.on_wall() (src/shared/map/cave_room_field.gd) seats the slot from field.against_wall() and records slot["off_wall"] = depth_at(seat); the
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

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
