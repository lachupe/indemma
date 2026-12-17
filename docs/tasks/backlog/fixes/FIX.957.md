---
id: "FIX.957"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.957 — Open sides of model-building rooms whose kit pieces stand on another floor (storeys, cellars, towers)
## Goal and scope

Found while building FIX.951 slice B (2026-12-06): `tools/side_closers_census.py` on main's baked files counts 31 open sides of
rooms under a building model. Nearly all are `own_off_line`: the room's own kit pieces exist but stand at another floor than
the room is drawn at (storeys, cellars 6169 and 9175, towers 17767-17769 and 14410); also 18761 S held as `stretch` and 18548 E
partly closed. Not the held-"model"-unseen class FIX.951 removed. Find the one owner of the floor a model room's kit pieces
stand at and make it agree with the room's drawn floor.

Fact and owner: find with `tools/facts.py who` (side pieces' floor vs the room's drawn floor); a new row if none.

## Acceptance

- Every side of a room under a building model is closed at the room's own floor, by a rule the side bake proves (T0-style).

## Validation

Rule test, quick_gate, a coordinator bake, side_closers_census shows no own_off_line on model rooms; views 6169:eyes:0,
9175:eyes:0, 17768:eyes:0, 14410:eyes:0.

Named checks: tests/test_side_closers_census.py asserts that no side of a room under a building model is open with its own kit pieces off the room's floor (own_off_line count 0).

## Decisions and evidence

Census notes: <storage>/tmp/951/worker-b.md.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the owner of the pieces' floor
Blockers / unverified: none

## Capture

Capture rooms: 6169, 9175, 17768, 14410
Look from the south from inside the room.
