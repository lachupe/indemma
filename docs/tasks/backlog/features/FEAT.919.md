---
id: "FEAT.919"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2bd47-5ffd-7e30-b947-3a9dff311031"
verification: {"scenario": "Inspect the joined layout and return through the western fork and Crossroads in the game client"}
topic_plan: "docs/plan/moria-junctions.md"
fast_check: "Validate input, endpoints, ordinary play isolation and route geometry"
deep_check: "Arch game-client run against the reviewed placement and normal camera plus independent review"
stage: "handed-over"
branch: "trial/moria-m2-game@169d2ba9eada94432b8a6a2392016b786b07b9ce"
worktree: "mume3d-moria-m2-game"
stage_note: "Added required ticket trailer only, identical tree to reviewed bc57159289. New gate pending."
assignment: {"session": "01a2bd47-5ffd-7e30-b947-3a9dff311031", "name": "01a2bd47-5ffd-7e30-b947-3a9dff311031", "machine": "archalpha", "worktree": "mume3d-moria-m2-game", "branch": "trial/moria-m2-game@169d2ba9eada94432b8a6a2392016b786b07b9ce", "started": "2026-12-31T00:39:07Z"}
implementers: ["01a2bd47-5ffd-7e30-b947-3a9dff311031", "Moria High", "fbdfa4e3-8abc-564f-85d9-4c97289bfa3b"]
review: {"reviewer": "rv2f-FEAT.919-bc57159289", "model": "claude-opus-5-6", "day": "2026-12-31", "sha": "169d2ba9eada", "verdict": "land", "check": ["test_placement_walk.py", "placement_walk_smoke"], "source": "storage/moria-m2/review/rv2f.md on identical tree bc57159289, trailer-only tip. Conditions in game/{camera-review.md,camera.log,gate3.log,handover4.log}, earlier rv2e and rv1g", "topic": {}, "recorded_by": "01a2bd47-5ffd-7e30-b947-3a9dff311031"}
---

# FEAT.919 — Moria M2 | inspect the joined backbone and difficult junctions in the game client
## Goal and scope

The user on 30 December asked “Go on with M2. Let Claude work on the 95 misplaced rooms and check the remaining 39 in parallel. I want to get the backbone and difficult junctions landed for checking in the actual game.”

Open the joined candidate in the client for offline inspection, with its private data provided explicitly. Follow ADR 0583. Existing room.hand_position remains owned by tools/place_by_hand.py. The development tool must not write map facts.

## Acceptance

- Inspect the backbone, western fork and Crossroads in one frame at game scale with the normal camera. Follow real exits and return. Distinguish proposed floors, incomplete connections and blocked routes.
- Preserve the ramp landing, 8-cell drift and existing topology. No invented exits, change to ordinary play, public inclusion of hidden study data or new wall kit use.
- Fail clearly on invalid or incompatible inputs. Keep the tool outside the exported release. Do not use the running package as a test environment.

## Validation

Check input handling and route geometry offline. On Arch run the client in a slot against the reviewed branch and the exact joined data. Verify arrivals and returns and check actual logs. Require independent review and the landing gate.

## Decisions and evidence

M1 inspection build a487fb64bb on the private study branch is the baseline. M2 is a separate inspection step before changing production placement. Coordinator requires a base after bake1230e lands.

## Handoff / resume

30 December. Assigned to Moria High for implementation. Moria Crossroads consolidates the separate placement checks and reviews before handing over.

## Independent review 2026-12-31 · 169d2ba9eada · rv2f-FEAT.919-bc57159289

- reviewer: rv2f-FEAT.919-bc57159289
- model: claude-opus-5-6
- day: 2026-12-31
- sha: 169d2ba9eada
- verdict: land
- check: test_placement_walk.py, placement_walk_smoke
- source: storage/moria-m2/review/rv2f.md on identical tree bc57159289, trailer-only tip. Conditions in game/{camera-review.md,camera.log,gate3.log,handover4.log}, earlier rv2e and rv1g
- recorded_by: 01a2bd47-5ffd-7e30-b947-3a9dff311031
