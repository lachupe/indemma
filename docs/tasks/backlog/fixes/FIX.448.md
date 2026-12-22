---
id: "FIX.448"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/doors"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.448 — Door shapes do not match: grey leaves, square leaves in arched doorways, arched doorways in square openings

## Goal and scope

The user, 2026-11-11, on the retaken pictures (after FIX.392/397/401/406 were closed): doors still mismatch.
- Grey doors: a leaf with no material, the generic fallback.
- Square door leaves in arched doorways.
- Arched doorways in square openings.

The user's rule (bake decides the door's look): the bake chooses the leaf's shape to match its frame and opening. Nothing in the bake or the game falls back to a grey or generic leaf. This belongs with look-decisions step C (FEAT.217) and FIX.443 (door names and rr-6 exit kinds in the edge bake), and closes with them.

## Acceptance

- Every baked door record has a material and a leaf shape that matches its frame's shape (arched with arched, square with square). The bake's check counts zero mismatches and zero generic or grey leaves.
- The client has no fallback leaf: a door with no baked look is a bake error, not a grey leaf.
- Off-screen pictures of the rooms the user pointed at show matching shapes.

## Validation

`tools/preview_bake.sh --steps=edges,sides --then=door_look_smoke`, with the shape and material checks in door_look_smoke; then the gate; then off-screen captures.

## Decisions and evidence

Reported via the coordinator, 2026-11-11. The user named no rooms. Seen case: at room 2426, the front-wall arch holds a flat grey square leaf with a teal frame (~/mume/storage/verify-shots-1111/FIX.401-1.png). The other retaken shots: 112237 (hedge), 1589, 17163, 11270. Capture these before and after.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: on branch fix/443-door-names
Implemented: tools/door_shapes_check.py (+ tests/test_door_shapes.py) counts, over sides.json and edges.json.gz, leaves whose shape does not fit the frame (arched kit/pair leaf in a square frame, square plank/slab in an arched one) and grey or generic leaves (no material, unknown leaf). Preview bake: mismatches 2 before, 1 after (door-name reading), grey or generic 0 and 0. The client no longer hangs a fallback plank for a face with no baked leaf: DoorLeafDispatch.hang() reports a bake error and hangs nothing.
Validation: door_leaf_dispatch_smoke, quick_gate passed.
Next action: P2.2 applies storage-notes/followup/fix448-p22.diff (side_frame.fit_shape(): plank in an arched frame becomes the kit leaf, kit/pair in a square frame the plank or slab); the last mismatch, 1983 east, is a hand's stated plank in a kit doorway (decide whether it is allowed). 2426 north is a secret door (frame none, plank, found rock): the arch round it is not in the side plan, so the shape check does not see it; capture its front from outside to settle.
Blockers / unverified: the room 2426 case closes with FEAT.210, not here. 2426 is a miniature, and KitFace.of() skips rooms smaller than their cell, so no kit facts reach it and the front wall draws a flat grey leaf; FEAT.210 step 1 gives small rooms kit facts, so the bake then writes the wall, the arch and a fitted leaf. New Worker added 2426 north to FEAT.210's checks. To look at it from outside, capture its front: `tools/world_capture.gd --view=NAME:ROOM:outside:DIR` (e.g. `--view=front:2426:outside:north`; with preview_bake `--then=capture:2426` and CAPTURE_VIEWS=frontN).

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: bake/tools/door_shapes_check.py exists; FEAT.217/FIX.443 edges rewrite; none direct
