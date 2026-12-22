---
id: "FIX.228"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.228"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.228 — The character is not visible in water rooms: the figure stands under the water surface

## Closing evidence

Closed 2026-10-29 as done: the user's 2026-10-16 look, "Swimming is fixed, fix. 228" (section below). Triage 2026-10-29 (critic-tickets D1-10).

## Goal and scope

The user, 2026-10-16, at the Gulf of Lhun (the River Mouth / Shallow Gulf water rooms): "character is still
'drowning' in the waters here, its not visible at all". In a water room the figure stands at the floor and the water
surface covers it. Wanted: the character (and others in the room) visible in water: standing in shallows with the
water at knee or waist height, swimming at the surface in deep water (the room's water depth), with a wading or
swimming pose if one exists (Y.16, the wading pose for A10, is an old needs-review record).

## Acceptance

- In every water room the player's figure and the room's other figures show above the surface (wading in
  shallows, swimming at the surface in deep water); nobody in the player's room is hidden.
- Ships and boats keep their own decks.

## Validation

A smoke placing figures in shallow and deep water rooms and checking the head and torso height against the
water surface; tools/quick_gate.sh with occupant/water smokes; the user's look.

## Decisions and evidence

Filed by the coordinator 2026-10-16. "Still" suggests an earlier report; see Y.16 and the water depth work
(water_depth_smoke).

2026-10-16, the cause. The library's swim clips float the drawn body at its origin's height, which is the surface.
RetargetedBody's HipMotion modifier carries the clip's dropped hips over to every retargeted body: the default figure,
the Meshy players, and the mobs built from the library. EntityView.SWIM_DEPTH then lowered the body a further 0.36 of
its height treading water (0.21 swimming along), which put the drawn head 0.4 to 0.5 under the water and left only the
ring. The depths had been measured on bones read outside the modifier pass: there a retargeted body's hips are at rest,
so the body read upright and its head 1.4 over where it was drawn. tests/water_depth_smoke.gd read the bones the same
way, so it passed while every swimmer was drawn under. The headless probes, the CPU occlusion test and the world
terrain's heights all said "visible". Only the off-screen capture showed it.

Off-screen captures (xvfb, the user's Mobile renderer, llvmpipe; allowed by the user through the coordinator; nothing
on the user's screen): /home/db/mume/storage/captures/fix228-water-2026-10-16/ (README there). With Ennor's body
(Black_Numenorean_Caster_Male_Meshy, 1.85), before: in Shallow Gulf 110683 and River Mouth 110714 only the ring shows,
in the play camera and in first person. The experiments: with the lowering undone and Swim_Idle playing, the head and
arms show at the surface; with the clip stopped, the whole body stands. After the fix: the figure treads water with
its head and shoulders out, and the first-person eyes are just over the water.

The drawn pose (read in Skeleton3D.skeleton_updated, after the modifiers), unlowered, over the surface. Swim_Idle:
Head bone +0.22 to +0.24, shoulders +0.11, chest at the surface, hips -0.31. Swim_Fwd: lying flat, +0.10 to +0.33.
The same on the default 1.70 body and the Meshy 1.85 one.

The fix:
- SWIM_DEPTH treading water +0.10 of the height (a lift: head +0.36 to +0.45, shoulders about +0.3, the water at the
  waist). Swimming along -0.08 (head +0.18 to +0.20, back at the surface). Under a bridge ("float") the same lift and
  half the lowering. At the bottom of the water ("dive") unchanged.
- FirstPersonView.eye_height(): swimming, the eyes are SWIM_EYE (0.32) over the water plus the body's lift; they stood
  at the standing eyes' height over the lowered feet, a metre over the drawn head. SWIM_ALONG removed.
- tools/water_depth_probe.gd: drawn_bones() reads the bones on skeleton_updated, and survey() measures with it.
  ground_audit_smoke's figure rows use the same survey.

Shallows ("" water: SHALLOW terrain, lone pools and creek runs, the painted bank) are walked on the floor as before:
the figure stands on the drawn water and shows whole. No wading clip exists (Y.16 stays a separate pose request).
Ships and boats are untouched: a deck is a bridge-like floor (room_water() "" on a bridge view), not water.

## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: branch claude/fix-228-229-panel-water (see the hand-over for the SHA)
Implemented: SWIM_DEPTH from the drawn pose; first-person eyes over the water; drawn-pose bones in the probe; smoke
  extended (the Gulf rooms 110683 and 110714, the user's Meshy body, a mob treading water in the room).
Validation: water_depth_smoke red on the old depths (every swimmer's head -0.35 to -0.50 under; the mob's too), green
  on the new; under_bridge_smoke and eye_height_smoke green; off-screen Mobile captures before/after (above).
Next action: the user's look in a restarted client (docs/revision.md, Offline).
Blockers / unverified: Forward+ and the Compatibility renderer not captured (only depths changed, no shader);
  live/online not run (MUME down); swimming mounts and animals without swim clips are unchanged (they stand on the floor).
Proposed TODO / changelog text: FIX.228: figures in deep water (the Gulf of Lhun, rivers, lakes) are visible again,
  treading water with head and shoulders out and swimming along at the surface. The library's swim clips already float
  the body at the waterline and the client sank it a third of its height further; the depth check read the bones
  before the retarget's hip motion and so missed it. Check: Shallow Gulf 110683, River Mouth 110714, standing, moving,
  first person.

### 2026-10-16 the user's look

The user: "Swimming is fixed, fix. 228". Done.
