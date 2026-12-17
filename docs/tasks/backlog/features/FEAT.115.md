---
id: "FEAT.115"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.115"
owner: "unassigned"
---

# FEAT.115 — Retire the allowlisted height reads (height_source 69, placement_y 55) into src/ground
## Goal and scope

Follow-up of FEAT.55 (closed 2026-10-25). `src/ground/` (GroundHeight) is the one client owner of height, enforced by
tests/architecture_smoke.gd, but tests/architecture_allowlist.json still allows 69 old `height_source` reads
(src/runtime/rooms/map_terrain.gd 20, tools/terrain_faults_probe.gd 8, src/runtime/rooms/room_plans.gd 6, and others) and 55 `placement_y` writes.
Move each into src/ground (or delete it) and lower the allowlist counts.

## Acceptance

- The allowlist's `height_source` count falls from 69 and `placement_y` from 55, towards 0; each removal lowers tests/architecture_allowlist.json.
- No change to the drawn land (the world's heights stay the bake's).

## Validation

`tests/architecture_smoke.gd` via `tools/quick_gate.sh architecture_smoke` plus the tests of each file moved.

## Decisions and evidence

Evidence: docs/tasks/archive/height-field/SPEC.md section 5; docs/current/editor-and-map-edits.md "Heights of the world (FEAT.81)". Source: the user's decision of 2026-10-25 to close FEAT.55 and open this one.

## Handoff / resume

Updated: 2026-10-25
Commit: none
Implemented: nothing; record opened by the records wrap-up.
Validation: none
Next action: pick up when outdoor doors or the height owner is next worked.
Blockers / unverified: none
Proposed TODO / changelog text: none
