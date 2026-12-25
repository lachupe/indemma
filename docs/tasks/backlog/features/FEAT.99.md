---
id: "FEAT.99"
kind: "feature"
status: "done"
priority: "P2"
area: "bodies"
legacy_id: "FEAT.99"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
