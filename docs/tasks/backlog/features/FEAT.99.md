---
id: "FEAT.99"
kind: "feature"
status: "open"
priority: "P2"
area: "bodies"
legacy_id: "FEAT.99"
owner: "unassigned"
---

# FEAT.99 — Wire the animation library into the game: pools, phases, stable variety
## Goal and scope

Play `data/animations/library.json` (FEAT.98) instead of the fixed rows of `EntityView.ACTION_CLIPS`: each
MUME event picks its category, style (WeaponKinds), race and sex, phase (once, or start -> loop -> finish / fail /
interrupt) and draws a clip by hash(figure, category, phase, event count). Bake the unbaked KayKit
Character Animations 1.1 clips the library names (dodges, tools, skeleton and spawn clips) onto the library rig,
as `kaykit_bow` is. Owned paths: `src/runtime/bodies/entity_view.gd` (ACTION_CLIPS/POSE_CLIPS), `src/runtime/bodies/body_actions.gd`,
a new loader beside them, `tools/bake_animation_packs.gd`, `data/animation_packs.json`.

## Acceptance

- A fight on the same log plays the same clips twice; two fighters of one kind do not swing in unison.
- Casting shows enter, loop, then the release by target kind, a backfire or an interrupt.
- Dwarves fight with the dwarf set; KayKit plays only where the policy allows.
- Every category keeps the current fallbacks where a body lacks a clip.

## Validation

`animation_smoke`, `grip_hold_smoke`, `animation_lab_smoke`; the lab's demo battle on a dwarf, an orc and a Meshy
body (off-screen, on request).

## Decisions and evidence

Depends on: FEAT.98. KayKit (user, 2026-10-23): unarmed mobs only; players never play a KayKit clip.
