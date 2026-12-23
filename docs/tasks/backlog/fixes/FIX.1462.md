---
id: "FIX.1462"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Fix 1483 1462 tests"
verification: {"test": "settled_rooms() runs without a script error and reports a room off its level"}
topic_plan: "self"
fast_check: "ground_audit_smoke on the placed world"
deep_check: "none: one test file"
implementers: ["831f49c8-e68b-4b24-ac67-fa1bd734af9f", "Fix 1483 1462 tests"]
stage: "in-progress"
branch: "fix/1483-1462-tests-1223"
worktree: "strange-mirzakhani-3ffbf4"
assignment: {"session": "831f49c8-e68b-4b24-ac67-fa1bd734af9f", "name": "Fix 1483 1462 tests", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "strange-mirzakhani-3ffbf4", "branch": "fix/1483-1462-tests-1223", "started": "2026-12-23T16:23:00Z"}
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
