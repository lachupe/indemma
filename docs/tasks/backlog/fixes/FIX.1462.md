---
id: "FIX.1462"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "FIX.1483, 1462: gaps in tests, broken ground smoke"
verification: {"test": "settled_rooms() runs without a script error and reports a room off its level"}
topic_plan: "self"
fast_check: "ground_audit_smoke on the placed world"
deep_check: "none: one test file"
review: {"reviewer": "Fresh Opus reviewer for FIX.1483 and FIX.1462", "model": "opus", "day": "2026-12-23", "sha": "63cdd82a6712", "verdict": "land", "check": ["ground_audit_smoke"], "source": "reviewer's two reports to the session Fix 1483 1462 tests, 2026-12-23 (first a hold at 4bc7da4bfa, met)", "topic": {}, "recorded_by": "831f49c8-e68b-4b24-ac67-fa1bd734af9f"}
implementers: ["831f49c8-e68b-4b24-ac67-fa1bd734af9f", "FIX.1483, 1462: gaps in tests, broken ground smoke", "Fix 1483 1462 tests"]
stage: "handed-over"
branch: "fix/1483-1462-tests-1223@63cdd82a6712f581ae076b15a88dd73f26342e1d"
worktree: "strange-mirzakhani-3ffbf4"
stage_note: "gate passed, review land; needs the bake after tonight's"
assignment: {"session": "831f49c8-e68b-4b24-ac67-fa1bd734af9f", "name": "FIX.1483, 1462: gaps in tests, broken ground smoke", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "strange-mirzakhani-3ffbf4", "branch": "fix/1483-1462-tests-1223@63cdd82a6712f581ae076b15a88dd73f26342e1d", "started": "2026-12-23T17:43:48Z"}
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

## Independent review 2026-12-23 · 63cdd82a6712 · Fresh Opus reviewer for FIX.1483 and FIX.1462

- reviewer: Fresh Opus reviewer for FIX.1483 and FIX.1462
- model: opus
- day: 2026-12-23
- sha: 63cdd82a6712
- verdict: land
- check: ground_audit_smoke
- source: reviewer's two reports to the session Fix 1483 1462 tests, 2026-12-23 (first a hold at 4bc7da4bfa, met)
- recorded_by: 831f49c8-e68b-4b24-ac67-fa1bd734af9f

## Note 2026-12-23

Cause: MapLayout._surface held the settled heights until the bake took them over; the rooms heights.json lists (rooms, fixed), without realised miniatures, take its place. Only --settled reached the line, so the default run was green. Second cause: GroundHeight.ground_under() answered 0 where the record has no g, which the bake leaves out when it equals the floor; it falls back to the floor now, as land_layout.py does. Branch fix/1483-1462-tests-1223 @ 63cdd82a67: 7 smokes green on the rented machine; with the old 0 planted ground_audit_smoke is red. The default run now calls settled_rooms() and moves one room's land by 1.0. No bake.

## Note 2026-12-23

Correction: the landing does need a bake. ground_height.gd is an input of steps 8g and 8t (gate at 63cdd82a67), so they run again; no code under bake/ or src/shared calls ground_under(), so their output is expected to stay the same (by reading, not baked). Handed over for the bake after tonight's.

## Note 2026-12-23

Precisely: no GDScript the bake runs from bake/ or src/shared calls GroundHeight.ground_under(). The Python bake has functions of the same name (ground_choice.py, land_layout.py, space_elevation.py), which this branch does not touch and which already fall back to the floor.
