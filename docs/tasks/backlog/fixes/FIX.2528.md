---
id: "FIX.2528"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Pull"
verification: {"visual": "Pictures of 4975 north, 13337 west, 9220 east, 7809 north: the door reads as its metal and no brighter than the wall"}
topic_plan: "self"
fast_check: "scripts_compile_smoke"
deep_check: "the pictures after landing"
stage: "handed-over"
branch: "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3"
worktree: "mume3d"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d", "branch": "integration/mapedit-bake-0102@6d5d9790390caac17fa577817455ec0b6c4cefd3", "started": "2027-01-02T01:26:06Z"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
review: {"reviewer": "indemma-reviewer (review round 0102, fresh read-only agent)", "model": "opus", "day": "2027-01-02", "sha": "c9fdca4fcca8", "verdict": "land", "remaining": "pictures of the iron doors 9220 east and 7809 north with the new tone; no test guards the values (no named check exists)", "source": "<storage>/topics/reviews-0102/review-2528-1063.md", "topic": {}, "recorded_by": "152358c2-323a-54a0-9d6f-df15eb9a95ad"}
---

# FIX.2528 — Metal doors of a plated leaf glow almost white in lamplight (4975 north, 13337 west)
## Goal and scope

Request: found by the picture check after the bake of 2027-01-01, not by the user.
Outcome: the plated metal doors are drawn in darker metal tones; the door model is unchanged.
Depends on: none
Constraints: runtime colours only, no bake

## Acceptance

- In rooms 4975 north, 13337 west, 9220 east and 7809 north the door is no brighter than the wall round it and reads as its metal.

## Validation

Capture rooms: 4975, 13337, 9220, 7809

Pictures on fix/metal-tones-0102: 4975 north (silver) and 13337 west (bronze) are good. 9220, 7809 and 5581 were not taken, the run was cut off.

## Decisions and evidence

Cause: METAL_TONES in src/runtime/rooms/way_looks/way_looks.gd were too light.

## Handoff / resume

Updated: 2027-01-02
Commit: c9fdca4fcc, inside integration/mapedit-bake-0102
Implemented: darker tones
Next action: land, then pictures of 9220 east, 7809 north and 5581 south
Blockers / unverified: the iron doors have no picture yet

## Found 2027-01-02

Pictures of the baked world: 4975 north (silver) is the brightest thing in a dim room and reads as white planks; 13337 west (bronze) is pale peach; 9220 east (iron) cream; 7809 north (iron, 'rusty, sunk into the kiln like an oven door') a clean light grey. The model is right, its tones are too light: METAL_TONES in src/runtime/rooms/way_looks/way_looks.gd. Runtime only, no bake. Pass: in these four rooms the door is darker than or as dark as the wall round it and reads as its metal. Pictures: storage/tmp/after-bake-0101/more2/door2-*.png

## Independent review 2027-01-02 · c9fdca4fcca8 · indemma-reviewer (review round 0102, fresh read-only agent)

- reviewer: indemma-reviewer (review round 0102, fresh read-only agent)
- model: opus
- day: 2027-01-02
- sha: c9fdca4fcca8
- verdict: land
- remaining: pictures of the iron doors 9220 east and 7809 north with the new tone; no test guards the values (no named check exists)
- source: <storage>/topics/reviews-0102/review-2528-1063.md
- recorded_by: 152358c2-323a-54a0-9d6f-df15eb9a95ad
