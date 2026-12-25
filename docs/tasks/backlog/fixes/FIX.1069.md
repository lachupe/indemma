---
id: "FIX.1069"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "945cc9a8-eb81-5f35-9327-70f9596533ec"
stage: "in-progress"
branch: "fix/1069-1225"
worktree: "mume3d-fix-1069"
assignment: {"session": "945cc9a8-eb81-5f35-9327-70f9596533ec", "name": "945cc9a8-eb81-5f35-9327-70f9596533ec", "machine": "archalpha", "worktree": "mume3d-fix-1069", "branch": "fix/1069-1225", "started": "2026-12-25T10:01:18Z"}
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
review: {"reviewer": "review-five-1225 sonnet reviewer", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "60f5407bed", "verdict": "land", "check": ["test_ground_owners.py"], "remaining": "bake, then drawn_ground_smoke green; a view of an unseen plate room", "source": "storage/verify-queue/review-five-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
---

# FIX.1069 — A world plate's permanent cut stands before its room is drawn: with discovery on (a room not seen) and while the window streams, the land is cut for seen:<room> plates with nothing drawn
## Goal and scope

Found by the Codex review of FIX.998 (its report review-terrain.md in the storage folder, the finding on bake/land_inputs.py:455). The bake
cuts the land for good under every world storey-0 plate whose room draws its own ground when seen (ground_owners `seen:<room>`):
whole cells leave the owned image (the land sinks 0.3 m there, land_vertex.gdshaderinc), partial plates go to land_inputs.bin
`plate_cuts`. The window draws such a room only once it is built: with discovery on, a room neither visited nor in sight is not
built (MapWindow.wants_build()), and while the window streams a room's floor comes after the land. In both, the land is cut with
nothing drawn in it (a void or a sunk patch). The record's own rule says the land owns a `seen:<room>` rect until the room is seen;
the cut ignores it.

Fact and owner: `land.owned_cells` (bake/land_inputs/land_inputs.py:owned_image) and `ground.owner`
(bake/ground_owners/ground_owners.py:compose). FIX.998 moved the rooms a house model may hide onto a cut that follows the drawn
floor (GroundTextures.left_to_land(), land_inputs.bin `held_rooms`); the same reader could take every plate (a permanent cut only
where the land never shows), but the far tiles draw rooms outside the window and need the permanent cuts there: the design is the
open part.

## Acceptance

- No point of the land is cut while the room that owns it is not drawn, with discovery on or off and while the window streams.
- One rule: the land's cut under a plate follows the record's `seen:<room>` condition, no second decider.

## Validation

tests/test_ground_owners.py (TheLandFollowsTheOwners, extended to plates with discovery on: today it checks held rooms only) and
tests/drawn_ground_smoke.gd with rooms not yet seen; a view of a plate room before discovery.

## Decisions and evidence

- Pre-existing (before FIX.998); kept out of that branch by the coordinator's brief.

## Handoff / resume

Updated: 2026-12-11 (CET)
Commit: none
Implemented: nothing (filed)
Validation: none
Next action: design where a plate's cut lives (the window's detail mask near the body, the permanent cut only for far tiles)
Blockers / unverified: whether the far tiles draw undiscovered rooms' plates at all (if not, the permanent cut has no reader there)

## Check 2026-12-17

Verdict: still real. bake/land_inputs/land_inputs.py plates_of() still cuts the land for good (owned image, `plate_cuts`) under every
world storey-0 `seen:<room>` plate, while the window builds a plate only once it is discovered and streamed in. Only the held
rooms (`floor:`) follow the drawn floor (GroundTextures.left_to_land()). No fix: where the cut lives is the open design below.

## Question

Where does a plate's cut live, given that the far tiles may draw rooms outside the window?
- A: near the body the window's detail mask follows the drawn floor for every plate (the held-room reader widened to plates); the
  permanent cut stays only in far tiles, and only if far tiles draw undiscovered plates.
- B: every plate becomes a held room (one reader, no permanent cut at all); far tiles show uncut land under plates they draw.
- C: keep the permanent cut and accept a void/sunk patch before discovery and while streaming.

Recommendation: A, after checking whether far tiles draw undiscovered rooms' plates; if they do not, A collapses into B.

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned.

## Independent review 2026-12-25 · 60f5407bed · review-five-1225 sonnet reviewer

- reviewer: review-five-1225 sonnet reviewer
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 60f5407bed
- verdict: land
- check: test_ground_owners.py
- remaining: bake, then drawn_ground_smoke green; a view of an unseen plate room
- source: storage/verify-queue/review-five-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec
