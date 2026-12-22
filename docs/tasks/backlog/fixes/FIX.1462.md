---
id: "FIX.1462"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "settled_rooms() runs without a script error and reports a room off its level"}
topic_plan: "self"
fast_check: "ground_audit_smoke on the placed world"
deep_check: "none: one test file"
---

# FIX.1462 — tests/ground_audit_smoke.gd reads layout._surface, which MapLayout does not have

## Goal and scope

Source: found by the declared-type search of PERF.168, 2026-12-22. Read, not run.

`tests/ground_audit_smoke.gd`, `settled_rooms()` (line 100 on main 4d94045b67, line 98 on perf/168-room-table-packed) asks `layout._surface.has(id)`. `MapLayout` declares no `_surface`, on main neither, so the line should fail as soon as a world with land reaches a room of the open ground (called at line 147).
Outcome: the audit asks a member that exists and gives a true answer. Find out first what `_surface` told, and whether the smoke ran green without reaching this line.
Fact and owner: none changes.

## Acceptance

- `ground_audit_smoke` runs through `settled_rooms()` on a world with land without a script error.
- A room whose land is moved off its level by more than 0.02 is reported.

## Validation

Fast: ground_audit_smoke on the placed world. Deep: none needed, one test file.

## Handoff / resume

Updated: 2026-12-22
Next action: pick up
Blockers / unverified: the failure was not seen in a run
