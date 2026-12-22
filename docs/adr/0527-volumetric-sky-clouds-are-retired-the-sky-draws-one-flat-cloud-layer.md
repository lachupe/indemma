# 0527 — Volumetric sky clouds are retired; the sky draws one flat cloud layer
Status: accepted
Date: 2026-12-22   Decided by: the user (relayed by the session "Shader")
Tags: render, shaders, sky, graphics, perf   Tickets: FEAT.723, FEAT.378

## Evidence
- 2026-12-22, the user: "Are volumetric clouds even working? I didn't like the way they looked. Lets disable and retire
  volumentric clouds for now."
- 2026-12-22, the user, on the shaders in general: "make sure you eradicate silly, stupid, unnecessary and slow things out of
  our shaders."

## Context
FEAT.378 added a second sky shader (`sky_volumetric.gdshader`): the flat layer's pattern ray-marched through a slab in the
sky's half-resolution pass, with a 3D detail texture, chosen by Game > Graphics > Sky clouds (Flat or Volumetric, the Full
preset's word), a feature pair in `FeatureGroups.CHOICES` (ADR 0478 clause 3) and an eased hand-over to the flat layer.

## Decision
1. There is one sky shader, `sky.gdshader`, with the flat cloud layer. The ray-marched look, its shader, its 3D detail
   texture, its uniforms, its Graphics row, its preset word and its feature pair are gone.
2. The sky has no clouds setting: `sky_clouds` is not a Graphics key, not a preset row and not a `FeatureGroups` choice.
   A settings file that still holds `sky_clouds` (any word, "volumetric" included) is left as it is and read by nothing: the
   sky is flat, with no message to the player, and the file's preset still reads as before (an old Full stays Full).
3. The flat sky is the same program as before: its compiled SPIR-V is unchanged apart from one constant-true test that only
   the second shader needed.

## Why
The user did not like the look and asked to retire it; a choice with one value left is a setting that does nothing.

## Consequences
- Revises ADR 0478 in part: clause 3's table holds water and atmosphere only ("flat or volumetric clouds" is gone).
- FEAT.378 is superseded by FEAT.723 (retired by the user).
- The held set loses the clouds feature pair; nothing at start depended on it (no warmed kind needed `clouds_flat`).
- History stays: `docs/references/volumetric-clouds-2026-11-27.md` and `docs/perf/*` are records of what was.
- Bringing the look back is a new feature with the user's look, not a revert.

## Sources
FEAT.723, FEAT.378, ADR 0478, `src/runtime/world/shaders/sky.gdshader`, `src/runtime/render/sky_dome.gd`,
`src/runtime/render/feature_groups.gd`, `src/runtime/render/graphics_settings.gd`.
