---
id: "FIX.1205"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "120520 shows no black triangles on the rock", "scenario": "the rock mesh rule check passes: every mesh of the drawer is closed and faces outward"}
topic_plan: "self"
fast_check: "rock meshes closed check"
deep_check: "capture of 120520 after landing"
implementers: ["60a59fa4", "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "9ede0b25-0325-42b0-b190-0bb62d02a354", "Laptop stabilization"]
landed: "4100114ff182 2026-12-20"
requests: ["4e62b9498f2905f0d842b017cd9fa0b9"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1205 — Black triangles on the rock models above Greenway: holes or back faces in the drawn rock
## Goal and scope

Request: request 4e62b9498f2905f0d842b017cd9fa0b9 (2026-12-16 22:18, the user's install), room 120520 Greenway: "what are this black triangles on the model in the upper part of the screenshot?". Picture: <keep>/finds/request-pictures/4e62b9498f2905f0d842b017cd9fa0b9.webp (a grey rock outcrop above the road with several black triangular holes in its faces).
Outcome: find which rock drawer leaves black triangles (holes, missing faces, back faces seen from inside, or a black material) and fix it at its source.
Depends on: none known.
Constraints: ADR 0212; a rule check on the drawer's meshes (closed, faces outward), not this room's state.

Fact and owner: to look up (tools/facts.py who) when work starts.

## Acceptance

- The drawer and the cause are named.
- A rule check fails on any open or inward-facing triangle the drawer makes.
- 120520 shows no black triangles.

## Validation

The rule check; a picture of 120520 after landing.

Named checks: a new test: test_rock_meshes_closed.py (to be written by the fix: the rock drawer's meshes are closed and every face points outward).

## Decisions and evidence

Filed 2026-12-17 by the Stabilization session (request intake). Duplicate check: "black triangles", "120520": no hit.

Cause named (2026-12-19): the cliff over 120519/120520 is drawn by the side stage (SideDraw layers Side_rock_v0..v2 = data/props/side_families.json family rock: m1121_boulder, m1121_rock_angular, m1121_rock_slab), stretched tall. The files are closed, manifold and wound outward, but 14, 41 and 66 of their faces carry vertex normals pointing into the rock: those draw black, and the stretch makes them large. Same fault in m1121_stones (7, and 93 open edges), m1121_scree (22, 25 open) and urgent_crest_overhang_crag (31, 93 open). Not cut (generated models are never decimated or remeshed): listed broken on docs/model-requests.md. The cliff band code (SideKindBands.cliff) and the Nature Kit rocks are sound.

User decision (2026-12-19, relayed by the Laptop stabilization session): the six broken rock models are repaired by a finishing pass on their shading, not generated again. The user's words: "Fix their shading". Never decimated, remeshed or cut; originals stay in keep/.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: claude/fix-1204-1205-greenway-e7ae5f @ 4100114ff1 (Fixes: FIX.1205; PLEASE LAND sent; gate 5 of 5, needs a bake)
Implemented: the six rock models' normals made again by tools/blender/meshy_finish.py --smooth --angle 60 (--weld for the three closed rocks; none for m1121_stones and urgent_crest_overhang_crag, where a weld joined touching parts); triangles unchanged, textures at their size; props pack pushed (store commit 73c2ca4a), data/store.json and data/asset-provenance.json recorded; ratchet inward faces at zero.
Validation: tests/side_rock_faces_smoke.gd passes on the test machine; before/after renders of the slab, angular rock and crest crag look the same apart from the shading.
Next action: after landing, capture 120520 from the south (orbit) and check the cliff for black triangles.
Blockers / unverified: the in-game picture of 120520; the open edges of m1121_stones, m1121_scree and urgent_crest_overhang_crag stay (geometry, not shading).

## Capture

Capture rooms: 120520
Look from the south at the rock in the upper part.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 4e62b9498f2905f0d842b017cd9fa0b9)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
