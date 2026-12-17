---
id: "FIX.749"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.749 — 14677 A Small Knoll: a black square stands in the land under the cliff; 14679 has rocks floating overhead (after the Crevice rework)
## Goal and scope

After the Crevice rework (MAPEDIT.1281-1283, landed in package 2, 11-30), the orbit picture of 14677 A Small Knoll
(storage/tmp/shots-rework1130/after-b02/r14677-orbit.png) shows a black square standing on the sand under the cliff,
north of the player, and the eye picture of 14679 Down a Steep Slope (after-b02/r14679-e180.png) shows two dark rocks
and a tree stump floating overhead. Both were in the before pictures too, so the rework did not make them. The black
square looks like a way-in's bare opening with no model or seat (B3).

## Acceptance

- No black square at 14677; whatever stands there is a seated way-in or nothing.
- No rock or prop floating over 14679's walk.

## Validation

tools/entrance_report.py (the mouth at 14677); pictures at 14677 (orbit) and 14679 (eyes 180).

Named checks: tests/test_entrance_report.py asserts that no way-in stands as a bare opening without a model or seat; a new test: test_no_floating_props_over_walk.py (to be written by the fix: no prop floats over a room's walk).

## Decisions and evidence

Seen by the Caves track, 2026-12-01. Block B3 (way-in seats) for the square; B11 (models on sockets) for the floating
props. The map edits themselves (squeeze, drop, door) are judged in the coordinator's verify step.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing; filed by the Caves track
Validation: none yet
Next action: run the entrance report for 14677's mouth and read the props over 14679 from the bake's props layer
Blockers / unverified: none

## Capture

Capture rooms: 14677, 14679
Look from the south at the cliff of 14677, and from the east from inside 14679.
