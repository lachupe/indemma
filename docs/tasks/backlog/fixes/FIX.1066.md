---
id: "FIX.1066"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a68996f6e0ce 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1066 — Treading water, the default body's head dips under the water's clearance; the water smoke measured swimmers against the bed
## Goal and scope

A figure treading water keeps its head and shoulders over the water for the whole treading clip, on every body, and
the water smoke and the ground audit measure swimmers against the water's surface, not the carved bed.

Found 2026-12-11 while unblocking water_depth_smoke (red on 9e61949508, fixed on main by 9e93399609): since the bake
carves water beds, `tools/water_depth_probe.gd` measured every swimmer's head against the drawn ground (the bed), so
"head over the water" passed by 1.2 to 4.9 m whatever the figure did. Measured against the water, the default body
treading water in River Mouth (110714) had its head +0.24 over it, under the 0.3 the rule (FIX.228) asks.

Owned paths: src/runtime/bodies/entity_view.gd (SWIM_DEPTH, settle_in_water), tools/water_depth_probe.gd,
tools/figures_ground_probe.gd (survey_surface, audit class f), tests/water_depth_smoke.gd.

Fact and owner: new: figure.swim_depth -> src/runtime/bodies/entity_view.gd:settle_in_water. The water's surface the
figure is measured from: GroundField.surface() `water_y` (src/runtime/rooms/ground_field.gd).

## Acceptance

- water_depth_smoke: in 4989, 5375, 110683 and 110714, the default and the Meshy body, and a mob in 110683, the head
  (neck bone) is at least 0.3 and the shoulders 0.2 over the water's surface at the lowest point of the treading clip;
  swimming along the head at least 0.05.
- ground_audit_smoke class f measures swimmers against the same surface (one reader: survey_surface()).
- Runtime only: no bake input.

## Validation

water_depth_smoke and ground_audit_smoke run alone on the map tier; under_bridge_smoke (reads SWIM_DEPTH).

## Decisions and evidence

- Cause: SWIM_DEPTH treading lift 0.10 of the height was tuned (FIX.228) from one-frame bone reads. Swim_Idle bobs:
  over its 3.33 s cycle the default 1.70 body's head stands 0.088 to 0.192 over its origin unlowered (the Meshy 1.85
  body 0.169 to 0.284), so lifted 0.17 the default head dipped to +0.258 for a third of the cycle. The probe read one
  frame at a random phase and against the bed, so neither showed it.
- Fix: the probe reads the lowest head, shoulders and hips over the playing clip for a swimmer, and measures it from
  GroundField's water surface; treading (swim_idle, float_idle) lifts 0.15 of the height: default head 0.343 to
  0.447, shoulders 0.285 to 0.389; Meshy head 0.447 to 0.562. Swimming along unchanged (head min 0.177 / 0.125).
- The share of height stays the rule (no per-room or per-body number); the worst of the two bodies sets it.
- River Mouth (110714) is drawn at room scale 0.707: the whole figure, its clearance included, is 0.707 of full size
  (0.343 x 0.707 = 0.243). The clearance is a rule of the body, so the checks read it in the body's measure:
  (bone - water) / the figure's drawn scale (figures_ground_probe.over_surface()).
- Measuring against the water showed a regression of 9e93399609 (settle_player): in a river under a bridge (98125
  under 111275) the player was stood on the bridge's deck 0.50 over the water. On arrival the river's view is not
  built yet, so GroundField.stand_y() from the water's height found the bridge's level room and its deck; once the
  river was built the deck stayed the nearest to that height. settle_player now stands the player by the arrival's
  own rule, Walker.on_drawn_ground(point, the room) (handed in by Navigator.place_people() as stand_player), which
  takes only the body's own room's ground and leaves the figure where it is until that room is built.
- Findings: water-depth-red.md in the storage folder, tmp/hunt.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/water-depth-red
Implemented: probe surface and cycle-lowest bones in the body's measure; treading lift 0.15; settle_player by
on_drawn_ground; facts row figure.swim_depth
Validation: on 3ab46dc9cf + this branch, run alone: water_depth_smoke OK (94 checks), ground_audit_smoke OK
(10 checks). under_bridge_smoke red on two stairs/ladder checks, the same two on 3ab46dc9cf without this branch
(not this ticket).
Next action: gate and land with the next package
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a68996f6e0 2026-12-11 Swimmers keep their heads out, measured against the water in the body'); not re-verified by picture.
