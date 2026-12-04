---
id: "FIX.861"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "f073ad3c069f 2026-12-04"
stage: "shots"
branch: "fix/gate-towers"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.861 — Bree's West Gate towers gone: FenceDoors.build_gate_towers() was cut with the old leaf drawers (FIX.794 slice 2c)
## Goal and scope

Found by Cities, 2026-12-03: town_sides_smoke on main, "The West Gate's two towers ... (towers 0)". FenceDoors.build_gate_towers() was
deleted in 729d101cf (WIP FIX.794 slice 2c, WayObject the one side drawer: old leaf/cover drawers cut), which landed with doors. Its
caller was DoorLeafDispatch ("field_gate", "palisade_gate": `if ring >= 2`). Bree's West Gate (117094 west, door.palisade 2) and the
other ring gate stood without towers.

Fix at the source: the towers are the gate's frame. WaySides.frame_of() (the owner of a side's row, facts.json way.side) names frame
"gate_towers" (piece outpost_watchtower_low) for a palisade gate of ring >= GATE_TOWERS_FROM (2); WayObject.frame_node(), the gate's one
drawer, draws them once (the hinge face), each on its room's ground, kept through every open/shut/found redraw. Forbid: no "GateTower"
built in src/runtime outside way_object.gd.

## Acceptance

- Every palisade gate with door.palisade 2 or 3 draws two timber towers beside it; a field's gate none.
- The towers carry their opaque material (FIX.318), drawn once, not twice from both rooms.

## Validation

way_sides_smoke (frame by ring), town_sides_smoke (the West Gate's two towers). Needs the bake (the rows are baked).

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 117094 (Bree's West Gate: its two towers on the west side)
