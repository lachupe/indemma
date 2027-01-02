---
id: "FIX.2551"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bugs-rock"
verification: {"visual": "No black faces in the walls beside the door of 34065"}
topic_plan: "self"
fast_check: "pressed_piece_light_smoke"
deep_check: "picture of room 34065 west"
implementers: ["75624235-bf03-4a6b-bbab-62597aee6bd6", "bugs-rock"]
stage: "in-progress"
branch: "fix/rock-nobake-0102"
worktree: "mume3d-rock-0102"
assignment: {"session": "75624235-bf03-4a6b-bbab-62597aee6bd6", "name": "bugs-rock", "machine": "archalpha", "worktree": "mume3d-rock-0102", "branch": "fix/rock-nobake-0102", "started": "2027-01-02T09:41:46Z"}
---

# FIX.2551 — Pieces pressed flat are lit with wrong normals: black faces beside the door of 34065
## Goal and scope

Request: a line of FIX.2533, seen in the pictures of 2027-01-02: "34065 west: black torn gaps between the wall rocks beside the door".
Outcome: every drawn piece that is pressed flat or stretched is lit as its real faces stand; no black faces beside the door of 34065.
Exclusions: the pieces' models, places and heights stay; the black seams at 5110 have another cause.
Constraints: one correction in the shared vertex stage, no second path per drawer.

Cause: the gaps are faces, not holes. The walls of 34065 (house_parts/dwarven/hewn-wall) are drawn as instances pressed to half
their depth. For an instance of a MultiMesh the engine turns the normal with the instance's own matrix instead of its inverse
transpose, so a piece pressed along its depth gets normals swung sideways, and a face slanting away from the lamp goes black.
Measured in a project of two nodes, depth pressed to 0.25: alone (0.53, 0, 0.86), as an instance (1.0, 0, -0.05), with the
correction (0.53, 0, 0.86), in Forward+ and the same pattern in Compatibility.

Fact and owner: none; the vertex stage of src/runtime/world/shaders/palette.gdshaderinc, which every kit and rock piece uses.

## Acceptance

- A pressed or stretched piece drawn as one of many is lit as the same piece drawn alone, in the rock and in the palette material.
- The walls beside the door of 34065 show no black faces; pieces of even scale look as before.

## Validation

pressed_piece_light_smoke (capture tier). A picture of 34065 west before and after.

Capture rooms: 34065

## Handoff / resume

Updated: 2027-01-02
Branch: fix/rock-nobake-0102. No bake.
